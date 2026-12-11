# When choosing the base image, especially for pwn challenges, make sure that you pin your image tag
# with a sha hash - that is the only way to ensure that the environment will be the same for the player
# locally and remote (even if some time passes between challenge development and challenge release)
FROM alpine:3.20@sha256:beefdbd8a1da6d2915566fde36db9db0b524eb737fc57cd1367effd16dc0d06d
RUN apk add python3 py3-flask py3-flask-sqlalchemy py3-psycopg2
WORKDIR /app
COPY app.py .
ENTRYPOINT [ "python3", "/app/app.py" ]