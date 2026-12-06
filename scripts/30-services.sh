#!/usr/bin/env bash
# Lays out folders, copies the website, configures nginx and the kiwix-serve service.
set -euo pipefail
source "$(dirname "$0")/common.sh"

log "Setting up folders and website"
WEB="$OFFLINE_ROOT/www"
mkdir -p "$OFFLINE_ROOT"/zim "$OFFLINE_ROOT"/maps "$OFFLINE_ROOT"/docs "$OFFLINE_ROOT"/apps "$WEB"
cp "$HERE/www/index.html" "$HERE/www/map.html" "$HERE/www/dino.html" "$WEB/"
cp -n "$HERE/www/info.html" "$WEB/"          # keep your edits on re-run
cp -r "$HERE/content/docs/." "$OFFLINE_ROOT/docs/"
[[ -f "$OFFLINE_ROOT/library.xml" ]] || echo '<?xml version="1.0" encoding="UTF-8"?><library version="20110515"/>' > "$OFFLINE_ROOT/library.xml"
chmod -R a+rX "$OFFLINE_ROOT"

log "Configuring nginx"
sed "s|@ROOT@|$OFFLINE_ROOT|g; s|@IP@|$HUB_IP|g" "$HERE/nginx/hub.conf.in" > /etc/nginx/sites-available/hub
ln -sf /etc/nginx/sites-available/hub /etc/nginx/sites-enabled/hub
rm -f /etc/nginx/sites-enabled/default
nginx -t

log "Configuring kiwix-serve"
cat > /etc/systemd/system/kiwix-serve.service <<UNIT
[Unit]
Description=Kiwix offline content server
After=network.target
RequiresMountsFor=$OFFLINE_ROOT

[Service]
User=www-data
ExecStart=/usr/bin/kiwix-serve --library --address=127.0.0.1 --port=8080 --urlRootLocation=/kiwix $OFFLINE_ROOT/library.xml
Restart=on-failure

[Install]
WantedBy=multi-user.target
UNIT
systemctl daemon-reload
systemctl enable --now kiwix-serve nginx
systemctl restart nginx
