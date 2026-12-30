#!/bin/bash
# Only deploy committed source. Never follow runtime symlinks or remove local state.
set -euo pipefail
cd "$(dirname "$0")/.."
export PATH="/opt/yuanshen/node/bin:$PATH"
git diff --quiet HEAD -- Miao-Yunzai || { echo "Commit changes before deploying."; exit 1; }
node --test tools/adapter.test.mjs
node --check Miao-Yunzai/local.mjs
git archive HEAD Miao-Yunzai | runuser -u yuanshen -- tar --no-same-owner --no-same-permissions \
  --exclude='Miao-Yunzai/config/config' --exclude='Miao-Yunzai/plugins/*/config/.gitignore' \
  --exclude='Miao-Yunzai/plugins/xiaoyao-cvs-plugin/config' \
  --exclude='Miao-Yunzai/plugins/guoba-plugin/config' --exclude='Miao-Yunzai/plugins/genshin/config' \
  -xf - -C /opt/yuanshen/app
systemctl restart ys-bot
sleep 6
systemctl is-active ys-bot
bash deploy/ys-status.sh
