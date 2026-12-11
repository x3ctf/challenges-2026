import crypto from 'node:crypto';
import dns from 'node:dns/promises';
import http from 'node:http';
import net from 'node:net';
import tls from 'node:tls';

const HOP_BY_HOP = new Set(['connection', 'keep-alive', 'proxy-connection', 'proxy-authorization', 'transfer-encoding', 'upgrade']);

const portOf = url => Number(url.port || (url.protocol === 'https:' ? 443 : 80));

export function createNetwork({shop, cdn, webHost, dnsHost, dnsPort}) {
  const shopPort = portOf(shop);
  const cdnPort = portOf(cdn);

  async function lookup(hostname) {
    if (net.isIP(hostname)) return hostname;
    const resolver = new dns.Resolver({timeout: 3000, tries: 1});
    resolver.setServers([`${(await dns.lookup(dnsHost, {family: 4})).address}:${dnsPort}`]);
    const [address] = await resolver.resolve4(hostname);
    return address;
  }

  async function route(rawHost, port) {
    const hostname = rawHost.toLowerCase().replace(/^\[|\]$/g, '').replace(/\.$/, '');
    if (hostname === shop.hostname && port === shopPort) {
      return {address: (await dns.lookup(webHost, {family: 4})).address, port: 443};
    }
    const address = await lookup(hostname);
    return {address, port: hostname === cdn.hostname && port === cdnPort ? 80 : port};
  }

  function startProxy() {
    const server = http.createServer(async (req, res) => {
      try {
        const target = new URL(req.url);
        if (target.protocol !== 'http:') throw new Error('unsupported scheme');
        const port = Number(target.port || 80);
        if (target.hostname === shop.hostname && port === shopPort) {
          res.writeHead(301, {Location: `${shop.origin}${target.pathname}${target.search}`});
          return res.end();
        }
        const {address, port: upstreamPort} = await route(target.hostname, port);
        const headers = Object.fromEntries(Object.entries(req.headers).filter(([name]) => !HOP_BY_HOP.has(name)));
        const upstream = http.request({
          host: address,
          port: upstreamPort,
          method: req.method,
          path: target.pathname + target.search,
          headers,
          setHost: false,
        }, response => {
          const responseHeaders = Object.fromEntries(Object.entries(response.headers).filter(([name]) => !HOP_BY_HOP.has(name)));
          res.writeHead(response.statusCode, responseHeaders);
          response.pipe(res);
        });
        upstream.on('error', () => { if (!res.headersSent) res.writeHead(502); res.end(); });
        req.pipe(upstream);
      } catch {
        if (!res.headersSent) res.writeHead(502);
        res.end();
      }
    });

    server.on('connect', async (req, client, head) => {
      client.on('error', () => {});
      try {
        const target = new URL(`http://${req.url}`);
        const {address, port} = await route(target.hostname, Number(target.port || 443));
        const upstream = net.connect(port, address);
        let connected = false;
        upstream.once('connect', () => {
          connected = true;
          client.write('HTTP/1.1 200 Connection Established\r\n\r\n');
          if (head.length) upstream.write(head);
          upstream.pipe(client);
          client.pipe(upstream);
        });
        upstream.on('error', () => {
          if (connected) client.destroy();
          else client.end('HTTP/1.1 502 Bad Gateway\r\n\r\n');
        });
        client.on('close', () => upstream.destroy());
      } catch {
        client.end('HTTP/1.1 502 Bad Gateway\r\n\r\n');
      }
    });

    return new Promise(resolveListen => {
      server.listen(0, '127.0.0.1', () => resolveListen({server, port: server.address().port}));
    });
  }

  function shopSpki() {
    return new Promise((resolveSpki, reject) => {
      const socket = tls.connect({host: webHost, port: 443, servername: shop.hostname, rejectUnauthorized: false}, () => {
        const der = socket.getPeerX509Certificate().publicKey.export({type: 'spki', format: 'der'});
        socket.end();
        resolveSpki(crypto.createHash('sha256').update(der).digest('base64'));
      });
      socket.setTimeout(5000, () => socket.destroy(new Error('timed out reading the shop certificate')));
      socket.on('error', reject);
    });
  }

  return {startProxy, shopSpki};
}
