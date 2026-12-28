# Étape 1 : Node 24 et les dépendances du proxy
FROM node:24-bookworm-slim AS proxy
WORKDIR /app
COPY proxy/package.json ./
RUN npm install --omit=dev --no-audit --no-fund
COPY proxy/ ./
# liste des fichiers venant du dépôt : ce sont eux que l'installateur emballera
RUN find . -type f -not -path '*/node_modules/*' -not -name '.*' | sed 's#^./##' > /app/.fichiers
# dépendances des services ajoutés dans proxy/services/
RUN for d in services/*/; do [ -f "$d/package.json" ] && (cd "$d" && npm install --omit=dev --no-audit --no-fund) || true; done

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
