#!/bin/bash
set -eu
cd /app
if [ ! -f napcat/napcat.mjs ]; then
  unzip -qo NapCat.Shell.zip -x 'config/*' -d napcat
fi
chown napcat:napcat /app /app/.config
chown -R napcat:napcat /app/napcat
export HOME=/app DISPLAY=:1 NAPCAT_DISABLE_BYPASS=1
gosu napcat Xvfb :1 -nolisten tcp -screen 0 1080x760x16 +extension GLX +render >/dev/null 2>&1 &
sleep 2
cd /app/napcat
exec gosu napcat /opt/QQ/qq --no-sandbox -q "$ACCOUNT"
