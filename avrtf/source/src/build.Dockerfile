FROM docker.io/library/python:latest@sha256:e4bc83a3314d078d651f06c8440e9a03ba892ee2f6577437f174abd8731fb343 AS cjs1_templater

ADD --chmod=0755 --checksum=sha256:c125df9762b0c7233459087bb840c0e5dbfc4d9690ee227f1ed8994f4d51d2e0 \
    https://raw.githubusercontent.com/reproducible-containers/repro-sources-list.sh/v0.1.4/repro-sources-list.sh \
    /usr/local/bin/repro-sources-list.sh
RUN repro-sources-list.sh

RUN pip install requests

RUN pip install --no-cache-dir platformio \
 && apt-get update && apt-get install -y --no-install-recommends git apache2-utils \
 && rm -rf /var/lib/apt/lists/*

# Optional: pre-install the AVR toolchain so builds don't download it every run
RUN pio pkg install -g --platform atmelavr

RUN git clone https://github.com/pfalstad/circuitjs1.git

WORKDIR /circuitjs1/

RUN git checkout 8ac55f22a03606579b822b3dccd4dc10de1ddc5b

COPY sim.patch .

RUN git apply sim.patch

WORKDIR /

COPY scripts/generate_firmware.py scripts/generate_circuit.py circuit.txt password.txt .
COPY ./firmware ./firmware

RUN python3 generate_firmware.py

WORKDIR /firmware

RUN pio run

RUN cp .pio/build/uno/firmware.hex /circuitjs1/ts/avr/firmware.hex

WORKDIR /

RUN python3 generate_circuit.py

RUN htpasswd -bc flag.htpasswd avrtf $(cat password.txt)

FROM docker.io/library/node:22@sha256:7c400d78797d8cbe3f6bb21d2227b86af4cd24b0014cc9f62ff989cc16de988e AS cjs1_builder

COPY --from=cjs1_templater /circuitjs1 /circuitjs1

WORKDIR /circuitjs1/ts

RUN npm install && npm run build

FROM scratch

COPY --from=cjs1_builder /circuitjs1/ts/dist /site/

COPY --from=cjs1_templater /scrambled_password.py /flag.htpasswd /