FROM python:3.12-slim
RUN apt-get update && apt-get install -y --no-install-recommends socat && rm -rf /var/lib/apt/lists/* \
 && pip install --no-cache-dir numpy==2.1.3 \
 && useradd -r -u 1000 ctf
WORKDIR /app
COPY chall.py /app/
RUN chmod 444 /app/chall.py
USER ctf
EXPOSE 1337
CMD ["socat", "-T200", "TCP-LISTEN:1337,reuseaddr,fork", "EXEC:python3 /app/chall.py,stderr"]
