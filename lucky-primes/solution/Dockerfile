FROM sagemath/sagemath:10.6

RUN sage -pip install --no-cache-dir pycryptodome

WORKDIR /home/sage/solution
COPY solve.sage output.txt exploit.sh ./
ENTRYPOINT [ "sh", "/home/sage/solution/exploit.sh" ]
