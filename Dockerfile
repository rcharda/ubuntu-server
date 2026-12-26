FROM ubuntu:24.04

RUN apt-get update \
 && apt-get install -y --no-install-recommends ttyd bash ca-certificates curl git nano \
 && rm -rf /var/lib/apt/lists/*

EXPOSE 7681

# Terminal web protégé : définir TTYD_USER et TTYD_PASSWORD dans Northflank
CMD ["bash", "-c", "exec ttyd -W -p 7681 -c \"${TTYD_USER:?TTYD_USER manquant}:${TTYD_PASSWORD:?TTYD_PASSWORD manquant}\" bash"]
