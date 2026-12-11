FROM nginx:alpine

COPY ./site/ /usr/share/nginx/html/
COPY ./flag.htpasswd /etc/nginx/flag.htpasswd
COPY nginx.conf /etc/nginx/conf.d/default.conf

COPY 10-flag.envsh /docker-entrypoint.d/10-flag.envsh
RUN chmod +x /docker-entrypoint.d/10-flag.envsh