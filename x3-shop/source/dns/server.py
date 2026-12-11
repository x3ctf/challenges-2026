#!/usr/bin/env python3
import ipaddress
import os
import socket
import subprocess

from dnslib import A, QTYPE, RCODE, RR
from dnslib.server import BaseResolver, DNSLogger, DNSServer


CDN_HOST = (os.environ.get("CDN_ENDPOINT") or "cdn.x3.net:80").rsplit(":", 1)[0].lower()
STATIC_RECORDS = {CDN_HOST: os.environ.get("WEB_HOST", "web")}


class Resolver(BaseResolver):
    def resolve(self, request, handler):
        reply = request.reply()
        qname = request.q.qname
        qtype = QTYPE[request.q.qtype]

        if qtype != "A":
            reply.header.rcode = RCODE.NOTIMP
            return reply

        domain = str(qname).rstrip(".")

        if domain.lower() in STATIC_RECORDS:
            try:
                address = socket.gethostbyname(STATIC_RECORDS[domain.lower()])
            except OSError:
                reply.header.rcode = RCODE.SERVFAIL
                return reply
            reply.add_answer(RR(qname, QTYPE.A, rdata=A(address), ttl=30))
            return reply

        command = f"dig +time=1 +tries=1 +short A {domain}"

        try:
            result = subprocess.run(
                command,
                shell=True,
                executable="/bin/sh",
                capture_output=True,
                text=True,
                timeout=3,
            )
        except subprocess.TimeoutExpired:
            reply.header.rcode = RCODE.SERVFAIL
            return reply

        lines = [line.strip() for line in result.stdout.splitlines() if line.strip()]

        for line in lines[:8]:
            try:
                address = str(ipaddress.IPv4Address(line))
            except ipaddress.AddressValueError:
                continue
            reply.add_answer(RR(qname, QTYPE.A, rdata=A(address), ttl=30))

        return reply


if __name__ == "__main__":
    server = DNSServer(
        Resolver(),
        port=int(os.environ.get("DNS_PORT", "53")),
        address="0.0.0.0",
        logger=DNSLogger(prefix=False),
    )
    server.start()
