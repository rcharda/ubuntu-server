#!/usr/bin/env bash
# Démarre le proxy M3U (relancé s'il plante), puis le terminal web.
# Clé facultative : variable ACCESS_KEY dans Northflank (absente = lien direct).
(
  cd /opt/mybox-proxy || exit 1
  while true; do
    node --max-old-space-size=256 index.js --http-port 8899
    sleep 3
  done
) &

# Terminal web protégé : définir TTYD_USER et TTYD_PASSWORD dans Northflank
exec ttyd -W -p 7681 -c "${TTYD_USER:?TTYD_USER manquant}:${TTYD_PASSWORD:?TTYD_PASSWORD manquant}" bash
