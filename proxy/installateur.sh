#!/bin/bash
# Installe le service secours M3U (dépôt rcharda/ubuntu-server) sur un VPS Ubuntu/Debian neuf.
# Usage : sudo bash installer-secours-m3u.run mon-domaine.duckdns.org
set -e
D="$1"
# Pour un nouveau Northflank : bash installer-secours-m3u.run --extraire  (crée le dossier secours/)
if [ "$D" = "--extraire" ]; then
  mkdir -p secours
  sed -n '/^__ARCHIVE__$/,$p' "$0" | tail -n +2 | base64 -d | tar xz -C secours
  echo "Fichiers extraits dans le dossier secours/"; exit 0
fi
[ "$(id -u)" = 0 ] || { echo "Lancez avec sudo"; exit 1; }
[ -n "$D" ] || { echo "Indiquez le domaine : sudo bash $0 mon-domaine.duckdns.org"; exit 1; }
apt-get update
apt-get install -y docker.io nginx certbot python3-certbot-nginx curl openssl
systemctl enable --now docker nginx
mkdir -p /opt/secours-m3u
sed -n '/^__ARCHIVE__$/,$p' "$0" | tail -n +2 | base64 -d | tar xz -C /opt/secours-m3u
cd /opt/secours-m3u
docker build -t secours-m3u .
[ -f ttyd.env ] || (umask 077; printf 'TTYD_USER=admin\nTTYD_PASSWORD=%s\n' "$(openssl rand -hex 16)" > ttyd.env)
docker rm -f secours-m3u 2>/dev/null || true
# Ports ouverts en local seulement : le public passe par nginx en HTTPS
docker run -d --name secours-m3u --restart always --env-file ttyd.env -p 127.0.0.1:8899:8899 secours-m3u
cat > /etc/nginx/sites-available/secours-m3u <<NG
server {
    listen 80;
    server_name $D;
    location / {
        proxy_pass http://127.0.0.1:8899;
        proxy_set_header Host \$host;
        proxy_set_header X-Forwarded-Proto \$scheme;
        proxy_buffering off;
        proxy_read_timeout 3600s;
    }
}
NG
ln -sf /etc/nginx/sites-available/secours-m3u /etc/nginx/sites-enabled/secours-m3u
nginx -t && systemctl reload nginx
certbot --nginx -d "$D" --non-interactive --agree-tos --register-unsafely-without-email --redirect
sleep 5
curl -fsS -o /dev/null "https://$D/countries" && echo "OK : ajoutez https://$D dans le superadmin, type Liste M3U" || echo "Le service ne répond pas encore : sudo docker logs secours-m3u"
exit 0
__ARCHIVE__
