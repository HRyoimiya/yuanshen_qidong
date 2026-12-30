# Linux 部署与验证

本目录记录 Ubuntu 24.04 x86_64 上的部署方式。以下初始化步骤仅适用于新服务器。已有服务器更新源码请参见[日常维护](README.md#更新代码)。不要用全新配置覆盖已绑定的账号。

## 1. 环境与目录

准备 Docker、Git、Python 3、Node.js 24、pnpm 9.15.9、Redis 8.12.2、Chrome 或 Chromium、中文字体、编译工具、SQLite 开发包和 node-gyp 需要的 Python 环境。云端版本的服务文件采用以下位置，请按实际安装位置调整。

| 路径 | 用途 |
| --- | --- |
| /opt/yuanshen/source | 由维护账号操作的 Git 工作区 |
| /opt/yuanshen/node/bin/node | Node.js 可执行文件 |
| /opt/yuanshen/redis-8.12.2/src/redis-server | Redis 服务端 |
| /opt/yuanshen/chrome/opt/google/chrome/chrome | 浏览器 |
| /opt/yuanshen/app | 运行代码、配置和用户数据 |
| /opt/yuanshen/nap | QQ 登录数据、NapCat 配置及容器启动脚本 |
| /opt/yuanshen/store | Redis 持久化目录 |

用维护账号克隆代码到上述 source 目录。下列管理命令需有服务器管理权限。将实际的维护账号与运行账号分离，不要把 GitHub 写入凭据交给机器人。

```bash
set -eu
cd /opt/yuanshen/source
id yuanshen >/dev/null 2>&1 || useradd -m -d /opt/yuanshen/home -s /usr/sbin/nologin yuanshen
install -d -m 700 /opt/yuanshen/app /opt/yuanshen/nap
git archive HEAD Miao-Yunzai | tar -xf - -C /opt/yuanshen/app
# 恢复到运行目录。也可以将下面的工具放在临时目录中运行。
cp -r tools /opt/yuanshen/app/
python3 /opt/yuanshen/app/tools/restore-assets.py
python3 /opt/yuanshen/app/tools/restore-assets.py --verify
docker network inspect ys-net >/dev/null 2>&1 || docker network create ys-net
gateway=$(docker network inspect ys-net --format '{{(index .IPAM.Config 0).Gateway}}')
read -rp '管理员 QQ 号: ' owner
python3 deploy/init.py --owner "$owner" --gateway "$gateway"
install -m 700 deploy/start.sh /opt/yuanshen/nap/start.sh
chown -R yuanshen:yuanshen /opt/yuanshen/app /opt/yuanshen/store
chown -R 1000:1000 /opt/yuanshen/nap/{config,qq}
```

初始化工具会随机生成 OneBot 和管理后台令牌。机器人的 QQ 小号、管理员账号是不同的角色。OneBot 需使用数组消息格式，服务在容器内部监听，宿主机只向回环地址映射端口。账号专属的 onebot11 配置如已存在，需要与 app/private.json 中的令牌一致。

## 2. 依赖与验证

确保 pnpm 和 Node.js 在运行用户的 PATH 上。按锁文件安装生产依赖。若 sqlite3 没有可用的预编译版本，请安装编译工具和匹配的 Node.js 头文件后重新构建。

```bash
export PATH="/opt/yuanshen/node/bin:$PATH"
cd /opt/yuanshen/app/Miao-Yunzai
runuser -u yuanshen -- env PATH="$PATH" PUPPETEER_SKIP_DOWNLOAD=true pnpm install --prod --frozen-lockfile
runuser -u yuanshen -- env PATH="$PATH" node -e "require('sqlite3')"
cd /opt/yuanshen/source
node --test tools/adapter.test.mjs
install -m 644 deploy/ys-{bot,redis}.service /etc/systemd/system/
systemctl daemon-reload
systemctl enable --now ys-redis
cd /opt/yuanshen/app/Miao-Yunzai
runuser -u yuanshen -- env PATH="$PATH" node local.mjs --test-bot
```

模拟测试会启动框架、插件和本地模拟消息服务器，在 app/logs 下产生四张帮助图。测试期间不要同时启动正式云崽。若从旧安装恢复数据，应先停止相关服务，单独迁移 SQLite、Redis、账号数据与私有配置，核验权限和版本后再启动。

## 3. QQ 接入

使用 [组件清单](UPSTREAM.md) 中的 NapCat Linux amd64 镜像归档。已验证的文件名为 `napcat-docker-v4.18.42-amd64.tar`。在归档所在目录执行以下命令。

```bash
echo '85e3fd02b58fd836a0177734b6ff77a896000bcfcf209b3b200d7e8b8452df7c  napcat-docker-v4.18.42-amd64.tar' | sha256sum -c -
docker load -i napcat-docker-v4.18.42-amd64.tar
cd /opt/yuanshen/source
read -rp '机器人 QQ 小号: ' ACCOUNT
export ACCOUNT
bash deploy/run-napcat.sh
```

通过 SSH 访问 NapCat 的本机管理页并使用机器人小号扫码。确认登录后再启动云崽。

```bash
cd /opt/yuanshen/source
bash deploy/ys-status.sh
systemctl enable --now ys-bot
systemctl is-active ys-bot ys-redis docker
```

后台登录链接、配置文件、二维码和日志均可能包含敏感信息。不要上传这些文件。Git 部署密钥应仅授权指定仓库，并保存在维护账号的 SSH 目录中。
## 私有数据

运行数据集中在 Git 目录外的 `/opt/yuanshen/private/`。线上原有路径通过符号链接访问，更新代码时不能覆盖这些链接。

| 子目录 | 内容 |
| --- | --- |
| `bot/` | OneBot 凭据、管理员和 Redis 连接配置、日志、临时文件 |
| `bot/data/` | SQLite、角色面板、用户绑定和其他业务数据 |
| `bot/plugins/` | 插件生成的配置、授权及运行数据 |
| `bot/redis/` | Redis AOF 与 RDB |
| `napcat/` | NapCat 配置、后台令牌和 QQ 登录状态 |
| `archive/` | 初次迁移的配置和数据副本，仅在存在时保留 |

新安装首次启动并生成配置后，可执行以下步骤。已有安装先做独立的加密备份，确认运行目录与本项目一致。工具只移动列出的既有文件，遇到冲突会停止。以后新增私有配置时应同时检查存储映射和忽略规则。

```bash
cd /opt/yuanshen/source
python3 deploy/private-store.py --check
systemctl stop ys-bot
systemctl stop ys-redis
python3 deploy/private-store.py
systemctl start ys-redis
systemctl start ys-bot
bash deploy/ys-status.sh
```

备份运行数据时建议停服或使用一致性快照，保留用户、权限和符号链接。SSH 私钥由维护账号管理，系统日志和 Docker 日志由系统管理，均不应提交。不要将 private 目录或整个安装目录复制到源码工作区。
