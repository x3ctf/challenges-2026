FROM python:3.12-slim
RUN pip install --no-cache-dir numpy==2.1.3 pwntools
# Allow specifying a target so that you can test against dynamic instances without having to rebuild the image
ENV HOST=127.0.0.1 PORT=1337
WORKDIR /solution
COPY exploit.py .
CMD ["python3", "exploit.py"]
