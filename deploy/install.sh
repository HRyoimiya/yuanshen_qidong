#!/usr/bin/env bash
# First install only. The original checkout can live anywhere.
set -Eeuo pipefail
umask 022
trap 'echo "安装在第 $LINENO 行中断，请先查看上方错误。" >&2' ERR
cd "$(dirname "$0")/.."
root=/opt/yuanshen
app=$root/app
fail() { echo "$*" >&2; exit 1; }
[[ $EUID == 0 ]] || fail '请使用 sudo bash deploy/install.sh'
. /etc/os-release
[[ $ID == ubuntu && $VERSION_ID == 24.04 && $(uname -m) == x86_64 ]] || fail '自动安装仅支持 Ubuntu 24.04 x86_64'
[[ ! -e $root && ! -L $root ]] || fail '已存在安装目录，为保护原数据已退出。请参阅 deploy/README.md。'
if id yuanshen &>/dev/null; then fail '已存在 yuanshen 系统用户，请使用全新环境。'; fi
for unit in ys-redis ys-bot; do
  if systemctl cat "$unit.service" &>/dev/null; then fail "已存在服务 $unit"; fi
done
if ss -lntH | grep -E ':(3001|6099|16389|50831)[[:space:]]'; then fail '上列端口已被占用'; fi
read -rp '管理员 QQ 号（自己的账号）: ' owner
read -rp '机器人 QQ 号（收发消息的小号）: ' ACCOUNT
[[ $owner =~ ^[1-9][0-9]{4,14}$ && $ACCOUNT =~ ^[1-9][0-9]{4,14}$ && $ACCOUNT != "$owner" ]] || fail '请填写两个不同的 QQ 号'
export ACCOUNT
export DEBIAN_FRONTEND=noninteractive
apt-get update
packages=(ca-certificates curl xz-utils make g++ python3 python3-pil libsqlite3-dev fonts-noto-cjk libnss3 libatk-bridge2.0-0 libasound2t64 libgbm1 libxcomposite1 libxdamage1 libxfixes3 libxrandr2 libxkbcommon0 libcups2t64 libgtk-3-0 libdrm2 libxss1 libxtst6 libnotify4 libsecret-1-0)
if ! command -v docker >/dev/null; then packages+=(docker.io); fi
apt-get install -y --no-install-recommends "${packages[@]}"
systemctl enable --now docker
docker info >/dev/null
if docker inspect ys-napcat &>/dev/null || docker network inspect ys-net &>/dev/null; then fail '已存在同名 Docker 容器或网络'; fi
work=$(mktemp -d)
trap 'rm -rf -- "$work"' EXIT
get() { curl -fLsS --retry 3 --connect-timeout 25 "$1" -o "$work/$2"; }
echo '正在下载运行环境和 NapCat 镜像…'
archive=napcat-docker-v4.18.42-amd64.tar
get "https://github.com/XingYunStar/NapCatQQ/releases/download/v4.18.42/$archive" "$archive"
echo "85e3fd02b58fd836a0177734b6ff77a896000bcfcf209b3b200d7e8b8452df7c  $work/$archive" | sha256sum -c -
docker load -i "$work/$archive"
nodefile=node-v24.22.3-linux-x64.tar.xz
get "https://nodejs.org/dist/v24.22.3/$nodefile" "$nodefile"
get https://nodejs.org/dist/v24.22.3/SHASUMS256.txt SHASUMS256.txt
(cd "$work"; grep "  $nodefile$" SHASUMS256.txt | sha256sum -c -)
get https://dl.google.com/linux/direct/google-chrome-stable_current_amd64.deb chrome.deb
get https://download.redis.io/releases/redis-8.12.2.tar.gz redis.tar.gz
# Use an exported Git tree. Local credentials and untracked files stay out.
git -c safe.directory="$PWD" archive HEAD Miao-Yunzai tools > "$work/source.tar"
install -d -m 711 "$root"
install -d -m 755 "$root/node"
tar xJf "$work/$nodefile" -C "$root/node" --strip-components=1
export PATH="$root/node/bin:$PATH"
npm install -g pnpm@9.15.9 --ignore-scripts
dpkg-deb -x "$work/chrome.deb" "$root/chrome"
chmod -R a+rX "$root/chrome"
tar xzf "$work/redis.tar.gz" -C "$root"
make -C "$root/redis-8.12.2" -j2 OPTIMIZATION=-O2 redis-server
useradd -m -d "$root/home" -s /usr/sbin/nologin yuanshen
install -d -m 700 "$app" "$root/nap"
tar xf "$work/source.tar" -C "$app"
docker network create ys-net >/dev/null
gateway=$(docker network inspect ys-net --format '{{(index .IPAM.Config 0).Gateway}}')
python3 deploy/init.py --owner "$owner" --gateway "$gateway"
chown -R yuanshen:yuanshen "$app" "$root/store"
chown -R 1000:1000 "$root/nap/config" "$root/nap/qq"
install -m 700 deploy/start.sh "$root/nap/start.sh"
asbot() { runuser -u yuanshen -- env PATH="$PATH" HOME="$root/home" "$@"; }
echo '正在恢复角色图片和字体…'
asbot python3 "$app/tools/restore-assets.py"
(
  cd "$app/Miao-Yunzai"
  asbot pnpm install --prod --ignore-scripts --frozen-lockfile --registry=https://registry.npmjs.org
  cd node_modules/sqlite3
  asbot node ../node-gyp/bin/node-gyp.js rebuild --nodedir="$root/node" --sqlite=/usr --napi_build_version=6 -j 2
)
install -m 644 deploy/ys-{redis,bot}.service /etc/systemd/system/
systemctl daemon-reload
systemctl enable --now ys-redis
(cd "$app/Miao-Yunzai"; asbot node local.mjs --test-bot)
systemctl stop ys-redis
python3 deploy/private-store.py
systemctl start ys-redis
bash deploy/run-napcat.sh
systemctl enable --now ys-bot
echo '已启动。请用机器人 QQ 扫描以下二维码。'
bash deploy/qr.sh
