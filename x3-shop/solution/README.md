x3 Shop
=======

Description
-----------
A hardware shop (`https://<shop>`), its product-photo CDN (plain `http://<cdn>`), a DNS server and an
admin bot. The bot logs in to the shop as `administrator` and then visits any URL. The flag is the
administrator's API key, returned by `GET /api/account`.

The bot's Chrome runs with HTTPS-Only mode forced on (`HttpsOnlyMode: force_enabled`) and refuses any
non-GET request to `http://` URLs.

Solution
--------
1. **Command injection in the DNS server.** Unknown names are resolved by running
   `dig ... A {name}` through `/bin/sh`, so a query for `$(command)` executes it. Spaces are written
   as `${IFS}` and every label must stay under 64 characters.

2. **Taking over DNS.** Upload a script in base64 chunks (`$(echo${IFS}<chunk>>>/tmp/b)`), decode it
   and run it. It binds UDP port 53 with `SO_REUSEADDR`, which dnslib's own server also uses, so the
   newest socket receives the queries. It answers the CDN hostname with the DNS container's own IP,
   forwards everything else, and serves its own page on port 80. From now on the bot's
   `http://<cdn>` is the attacker's page.

3. **The CORS bug.** `/api/account` reflects the CDN origin with
   `Access-Control-Allow-Credentials: true` for **both** `https://` and `http://`, and the session
   cookie is `SameSite=None`. Any script running on `http://<cdn>` can read the administrator's API
   key.

4. **Getting the bot onto `http://<cdn>`.** HTTPS-Only mode upgrades a plain navigation to
   `https://<cdn>`, which fails and shows an interstitial. An iframe from an HTTPS page is blocked as
   mixed content. The bypass is a back/forward navigation: HTTPS upgrades are not re-checked for a
   history navigation whose upgrade already failed, and a redirect during it is followed as-is.
   1. The exploit page (HTTPS) opens a popup on its own `/a`.
   2. The popup navigates to `http://<cdn>/view/1`. The upgrade fails.
   3. The popup navigates to `/c`, which tells the server to make `/a` a 302 to `http://<cdn>/view/1`
      and then calls `history.go(-2)`.
   4. The back navigation to `/a` follows the redirect to `http://<cdn>/view/1` without an upgrade, and
      the attacker's CDN page loads.

5. **The leak.** That page fetches `https://<shop>/api/account` with credentials and sends the
   response to the attacker.

Running it
----------
`solve.py` (run in Docker by `run.sh`) does all of the above: it gets command execution through the
DNS port, starts the takeover, serves the exploit pages on port 8080, sends the bot and prints the
flag.

The bot only accepts HTTPS pages, so port 8080 has to be reachable through a public HTTPS URL (for
example a tunnel), passed as the first argument.

Remote, with the addresses the platform shows:

```sh
./run.sh https://<your-https-tunnel> https://<bot-host>:1337 <dns-host>:<dns-port> <shop-host>:1337 <cdn-host>:<cdn-port> bridge
```

Locally, against `source/docker-compose.yml` (the defaults point at its compose network):

```sh
./run.sh https://<your-https-tunnel>
```
