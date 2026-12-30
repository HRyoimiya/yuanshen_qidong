#!/bin/bash
set -euo pipefail
cd /opt/yuanshen
: "${ACCOUNT:?Set ACCOUNT to the bot QQ number}"
[[ "$ACCOUNT" =~ ^[1-9][0-9]{4,14}$ ]]
docker network inspect ys-net >/dev/null
docker run -d --name ys-napcat --network ys-net --restart unless-stopped \
  --init --ulimit core=0 --log-opt max-size=8m --log-opt max-file=3 --shm-size=192m \
  -p 127.0.0.1:3001:3001 -p 127.0.0.1:6099:6099 -e ACCOUNT="$ACCOUNT" -e TZ=Asia/Shanghai \
  -v "$PWD/nap/config:/app/napcat/config" -v "$PWD/nap/qq:/app/.config/QQ" \
  -v "$PWD/nap/start.sh:/ys-start.sh:ro" --entrypoint /bin/bash \
  mlikiowa/napcat-docker:v4.18.42 /ys-start.sh
