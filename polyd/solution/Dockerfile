FROM sagemath/sagemath:10.6

RUN sage -pip install --no-cache-dir pycryptodome==3.23.0

WORKDIR /home/sage
COPY --chown=sage:sage solve.sage output.txt exploit.sh ./
CMD [ "sh", "exploit.sh" ]
