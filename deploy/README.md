# Linux 部署与维护

首次安装请从[快速开始](../README.md#快速开始)进入。本页说明安装脚本做了什么，以及如何更新和诊断已运行的机器人。

## 安装前检查

- 自动安装只支持 Ubuntu 24.04 x86_64，使用 systemd 管理云崽和 Redis，Docker 运行 NapCat。
- 请在全新环境运行。脚本需使用 sudo，创建独立系统用户、Docker 网络、服务和运行目录，并启用开机启动。脚本会检查已有实例与端口冲突。
- 安装需要从 GitHub、npm、Node.js、Redis 和 Google 下载依赖。国内网络若出现超时，请先检查对应下载地址能否访问。
- 下载阶段会保存镜像及压缩包。确保系统临时目录和安装分区有可用空间。若编译时出现 `Killed`，请检查内存和交换空间。

安装脚本只导出当前提交中的源码。角色图片与字体按 [assets.json](../tools/assets.json) 的上游提交恢复，并校验文件内容。NapCat 的 Linux 镜像按 SHA-256 校验。详细版本和源码出处见[组件版本与许可](UPSTREAM.md)。

## 常用操作

在克隆目录下运行：

```bash
sudo systemctl is-active ys-redis ys-bot docker
sudo docker ps -a --filter name=ys-napcat
sudo bash deploy/ys-status.sh
```

| 现象 | 检查方法 |
| --- | --- |
| 看不到二维码 | 先确认容器处于运行状态。运行 `sudo bash deploy/qr.sh`，已在线时不会再次显示二维码 |
| QQ 在线但没有回复 | 查看 `sudo journalctl -u ys-bot -n 60 --no-pager`，确认有 OneBot 连接记录 |
| 有文字回复但无法生成图片 | 检查浏览器路径、中文字体和可用内存。运行 `sudo python3 /opt/yuanshen/app/tools/restore-assets.py --verify` 检查资源 |
| 安装中断 | 先保留错误输出。若已创建安装目录，脚本会阻止覆盖。根据下方手动安装流程从失败步骤继续，勿删除已有数据 |

日志可能包含账号、登录链接或验证码，提交 Issue 前请脱敏。

## 更新代码

从 Git 仓库更新后，先查看变更范围。下面的发布脚本仅用于不涉及依赖、资源清单、数据库结构或系统服务变更的代码更新。它会覆盖已跟踪的代码文件并重启云崽，不自动删除旧文件。

```bash
git pull --ff-only
git log -1 --oneline
sudo bash deploy/publish.sh
```

更新前单独备份运行数据。仓库工作区与运行目录彼此独立。推送到 GitHub 不会自动上线。更换资源版本、增加依赖或修改服务文件时，请参照手动流程同步变更。

## 管理后台

锅巴和 NapCat 的管理端口只绑定本机。远程管理可以在自己的电脑上建立 SSH 隧道，替换下方的服务器登录名和主机名。

```bash
ssh -N -L 50831:127.0.0.1:50831 -L 6099:127.0.0.1:6099 user@example.org
```

连接期间打开 [锅巴](http://127.0.0.1:50831/) 或 [NapCat](http://127.0.0.1:6099/)。用管理员账号私聊发送 `#锅巴登录`。请勿公开转发后台登录链接，也不要直接向公网开放管理、OneBot 或 Redis 端口。

## 手动部署与数据管理

如需定制目录、迁移已有账号或自行配置系统服务，请阅读[手动安装与数据管理](MANUAL.md)。
