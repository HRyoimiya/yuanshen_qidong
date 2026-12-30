# 原神启动 · yuanshen_qidong

在 Ubuntu 上运行的 QQ 原神助手。NapCat 通过 OneBot 11 WebSocket 接收群聊和私聊消息，Miao-Yunzai 将指令交给插件处理，Chrome 渲染图片。Redis 保存缓存，SQLite 和本地文件保存业务数据。

## 使用方式

群聊、私聊均可直接发送带 `#` 的指令。群内无需 @ 机器人。建议在私聊中登录和绑定，登录二维码和 Cookie 不要发到群里。

| 指令 | 在本项目中的作用 |
| --- | --- |
| `#扫码登录` | 通过逍遥插件绑定米游社账号 |
| `#uid` | 查询已绑定的游戏账号 |
| `#更新面板` | 从米游社刷新原神角色面板，需要有效的登录状态 |
| `#米游社更新面板` | 使用插件配置的公开展柜服务，需要在游戏内公开角色详情 |
| `#雷神面板`、`#雷神伤害` | 查看对应角色的面板和伤害计算 |
| `#面板帮助`、`#喵喵帮助` | 查看可用功能 |
| `#锅巴登录` | 主人登录后台，建议仅在私聊使用 |

两条原神面板更新指令在适配层交换了数据来源，其他游戏的指令保持原样。上游插件菜单可能仍显示原始含义。外部服务可用性、QQ 登录状态和插件权限都会影响实际结果。

## 源码布局

| 路径 | 内容 |
| --- | --- |
| [Miao-Yunzai/local.mjs](Miao-Yunzai/local.mjs) | NapCat 连接、重连、消息分发、模拟会话测试 |
| [Miao-Yunzai/onebot-message.mjs](Miao-Yunzai/onebot-message.mjs) | 消息转换、面板指令映射、回复与合并转发 |
| [Miao-Yunzai/plugins](Miao-Yunzai/plugins) | genshin、喵喵、锅巴、逍遥等插件源码 |
| [deploy](deploy) | systemd 服务、NapCat 启动脚本、配置初始化及部署工具 |
| [tools](tools) | 消息路由测试、图片与字体清单及恢复工具 |

仓库包含云端使用的框架、插件源代码和依赖锁文件。NapCat、Node.js、Redis 和浏览器按运行依赖安装。项目未收录生产账号、个人配置、会话、数据库、缓存或日志。GitHub 源码不能替代加密的数据备份。

## 服务器维护

私有数据集中在 `/opt/yuanshen/private/`，与源码工作区分开。目录用途、权限和迁移步骤见[私有数据](deploy/README.md#私有数据)。

维护工作区为 `/opt/yuanshen/source`，运行目录为 `/opt/yuanshen/app`。在服务器的维护工作区修改和提交，运行中的机器人不会因为推送而自动重启。

```bash
cd /opt/yuanshen/source
export PATH=/opt/yuanshen/node/bin:$PATH
git pull --ff-only
node --test tools/adapter.test.mjs
git status --short
# 按实际修改选择文件，核对暂存区后再提交
git add -- Miao-Yunzai/onebot-message.mjs
git diff --cached
git commit -m "调整消息处理"
git push origin main
```

确认要上线后执行 `bash deploy/publish.sh`。它先测试，再将当前提交中的 Miao-Yunzai 文件覆盖到运行目录并重启云崽。该脚本用于日常代码更新，不会清空数据、自动删除旧文件、升级依赖或替换系统服务。涉及这些变更时请先备份并单独处理。恢复旧版本可用 `git revert` 后重新部署。

```bash
systemctl is-active ys-bot ys-redis docker
docker ps --filter name=ys-napcat
bash deploy/ys-status.sh
```

管理后台只监听本机。需要远程查看时，通过 SSH 建立端口转发，将客户端的 50831、6099 分别转发到服务器回环地址的同名端口。不要在公网暴露 OneBot、Redis 或管理后台。

## 从零部署

详见 [Linux 部署与验证](deploy/README.md)。首次安装时运行 `python3 tools/restore-assets.py`，从固定版本恢复 8,791 个大型图片、字体等资源，按文件验证 Git 对象 ID。也可以通过 `--from-dir` 从已有安装目录恢复。请遵守上游项目和相关素材各自的使用条款。

## 参考文献与上游项目

以下链接记录了框架、插件和运行组件的来源。框架及插件目录保留上游许可证。锅巴的 [listen.js](Miao-Yunzai/plugins/guoba-plugin/server/helper/listen.js) 已修改为仅监听回环地址，包括端口重试路径。

1. [Yoimiya-Kokomi 与贡献者，Miao-Yunzai](https://github.com/yoimiya-kokomi/Miao-Yunzai/tree/171cf1be6ef4f3900b4e2be452f3015974296cc6)，机器人框架及内置 genshin 插件。[许可证](Miao-Yunzai/LICENSE)
2. [Yoimiya 与贡献者，miao-plugin](https://github.com/yoimiya-kokomi/miao-plugin/tree/8ba68eb2623e24d6fd782611be32211ecc6ce623)，角色数据、面板和伤害计算。[许可证](Miao-Yunzai/plugins/miao-plugin/LICENSE)
3. [ctrlcvs 与贡献者，xiaoyao-cvs-plugin](https://github.com/ctrlcvs/xiaoyao-cvs-plugin/tree/99384392b8d1a777de8ffed342eed10f416e997a)，扫码登录、图鉴和体力功能。[许可证](Miao-Yunzai/plugins/xiaoyao-cvs-plugin/LICENSE)
4. [Guoba-Yunzai，guoba-plugin](https://github.com/guoba-yunzai/guoba-plugin/tree/d5867edaf084d2c69d3006e06cf5f68ca9a2fad0)，后台管理界面。[许可证](Miao-Yunzai/plugins/guoba-plugin/LICENSE)
5. [NapCatQQ v4.18.42 发布归档](https://github.com/XingYunStar/NapCatQQ/releases/tag/v4.18.42)，QQ 消息接入。非官方组件，使用前应评估账号和第三方归档风险。
6. [OneBot 11](https://github.com/botuniverse/onebot-11)，消息事件和接口规范。
7. [Node.js](https://github.com/nodejs/node)、[pnpm](https://github.com/pnpm/pnpm)、[Redis](https://github.com/redis/redis)、[SQLite](https://www.sqlite.org/)、[Puppeteer](https://github.com/puppeteer/puppeteer)、[ws](https://github.com/websockets/ws)，运行时、依赖管理、数据存储、图片渲染和通信。

项目整合代码按 [GPL-3.0](LICENSE) 发布。第三方代码与素材保留各自的版权和许可声明。本项目与游戏及 QQ 官方无隶属关系。
