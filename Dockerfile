# Étape 1 : Node 24 et les dépendances du proxy
FROM node:24-bookworm-slim AS proxy
WORKDIR /app
COPY proxy/package.json ./
RUN npm install --omit=dev --no-audit --no-fund
COPY proxy/index.js proxy/paquet.js proxy/installateur.sh ./

# Étape 2 : le terminal Ubuntu, avec le proxy dedans
FROM ubuntu:24.04

RUN apt-get update \
 && apt-get install -y --no-install-recommends ttyd bash ca-certificates curl git nano \
 && rm -rf /var/lib/apt/lists/*

COPY --from=proxy /usr/local/bin/node /usr/local/bin/node
COPY --from=proxy /app /opt/mybox-proxy
COPY start.sh /usr/local/bin/start.sh
COPY Dockerfile /opt/mybox-proxy/Dockerfile

# 7681 : terminal web ; 8899 : proxy M3U
EXPOSE 7681 8899

CMD ["bash", "/usr/local/bin/start.sh"]
