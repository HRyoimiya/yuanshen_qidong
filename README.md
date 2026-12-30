# 原神启动 · Yuanshen Qidong

把原神角色面板、伤害计算和日常查询带到 QQ 群聊与私聊。基于 [Miao-Yunzai](https://github.com/yoimiya-kokomi/Miao-Yunzai) 和 [NapCat](https://github.com/XingYunStar/NapCatQQ)，整合喵喵、逍遥与锅巴插件。

[快速开始](#快速开始) · [常用指令](#常用指令) · [常见问题](#常见问题) · [部署与维护](deploy/README.md) · [致谢](#致谢)

在群里直接发送 `#雷神面板` 就能查看角色属性、武器和圣遗物，无需 @ 机器人。想知道换一件圣遗物能提升多少伤害？更新角色数据后，用 `#雷神伤害` 查看计算结果。角色名可以换成你想查询的角色。

## 快速开始

自动安装面向全新的 **Ubuntu 24.04 x86_64** 服务器，需要 sudo 权限、可访问 GitHub 和 npm 的网络，以及两个 QQ 账号。建议至少准备 2 核 CPU、2 GB 内存和 15 GB 可用空间。多人同时生成图片时建议增加内存。

> NapCat 是非官方 QQ 客户端适配工具。请了解账号风险，使用独立小号运行机器人。

### 1. 克隆并安装

```bash
sudo apt update
sudo apt install -y git
git clone --depth 1 https://github.com/HRyoimiya/yuanshen_qidong.git
cd yuanshen_qidong
sudo bash deploy/install.sh
```

按提示依次输入两个 QQ 号。

| 提示 | 填什么 |
| --- | --- |
| 管理员 QQ 号 | 你平时用来发指令的账号 |
| 机器人 QQ 号 | 用来接收消息、回复图片的小号 |

脚本会安装 Docker 和运行依赖，下载角色图片与字体，生成独立配置，测试消息收发并设置开机启动。首次下载和编译需要一些时间。已有实例请看[更新与维护](deploy/README.md)，不要重复安装。

### 2. 扫码登录 QQ

用**机器人小号**扫描终端里的二维码，在手机上确认登录。然后运行：

```bash
sudo bash deploy/ys-status.sh
```

看到 `online true good true` 后，用自己的 QQ 私聊机器人发送 `#面板帮助`。收到帮助图，就说明消息链路已经打通了。想在群里使用，把机器人邀请进群即可。

### 3. 查询自己的第一个角色

用自己的 QQ **私聊**机器人，依次发送以下消息。每一步等机器人回复后再继续。

| 发送 | 接下来做什么 |
| --- | --- |
| `#扫码登录` | 用米游社 App 扫码，确认绑定自己的游戏账号 |
| `#uid` | 确认当前选择的原神 UID |
| `#更新面板` | 等待机器人返回角色列表 |
| `#雷神面板` | 把“雷神”换成列表中已有的角色 |

第一次扫码是让机器人登录 QQ，第二次是绑定个人米游社账号。每位玩家各自绑定一次即可。请勿转发登录二维码。

## 常用指令

| 功能 | 示例 |
| --- | --- |
| 查询角色 | `#角色`、`#练度统计`、`#五星列表` |
| 查看面板 | `#雷神面板`、`#雷神伤害`、`#雷神圣遗物` |
| 日常查询 | `#体力`、`#今日素材`、`#原石统计` |
| 深境螺旋 | `#深渊`、`#深渊十二层` |
| 查看更多 | `#喵喵帮助`、`#面板帮助`、`#记录帮助` |

**本项目调整了两条原神指令的数据来源。** `#更新面板` 默认走米游社。为了兼容原有指令，`#米游社更新面板` 则查询游戏内公开展柜。星铁指令保持上游行为。

## 常见问题

**不绑定米游社也能查面板吗？**

可以尝试公开展柜。在原神里展示角色并开启“显示角色详情”，发送 `#绑定123456789`（替换成自己的 UID），再发 `#米游社更新面板`。公开服务可能有缓存或暂时不可用。

**QQ 二维码过期了怎么办？**

等待 NapCat 刷新后，在仓库目录运行 `sudo bash deploy/qr.sh`。如果二维码换行，请先拉宽终端窗口。

**帮助图能收到，但更新面板失败怎么办？**

先用 `#uid` 确认账号。若登录已失效，私聊发送 `#扫码登录` 重新绑定，再用 `#更新面板`。更多排查步骤见[部署文档](deploy/README.md)。

## 更新日志

- **2026-12-30** 完成 Linux 云端迁移，新增 Ubuntu 一键安装和终端扫码登录，群聊支持免 @ 查询，`#更新面板` 默认使用米游社数据。

## 参与贡献

欢迎提交 [Issue](https://github.com/HRyoimiya/yuanshen_qidong/issues) 或 Pull Request。反馈问题时请附上系统版本、触发指令、预期结果和脱敏后的错误信息。修改消息适配逻辑后，可以使用 Node.js 24 执行 `node --test tools/adapter.test.mjs`。

## 致谢

感谢以下开源项目及其贡献者。

| 项目 | 在这里提供的能力 |
| --- | --- |
| [Miao-Yunzai](https://github.com/yoimiya-kokomi/Miao-Yunzai) | 机器人框架和内置原神查询 |
| [miao-plugin](https://github.com/yoimiya-kokomi/miao-plugin) | 角色面板、圣遗物评分与伤害计算 |
| [xiaoyao-cvs-plugin](https://github.com/ctrlcvs/xiaoyao-cvs-plugin) | 米游社扫码登录、图鉴与体力查询 |
| [Guoba-Plugin](https://github.com/guoba-yunzai/guoba-plugin) | 可视化管理后台 |
| [NapCatQQ](https://github.com/XingYunStar/NapCatQQ/releases/tag/v4.18.42) · [OneBot 11](https://github.com/botuniverse/onebot-11) | QQ 消息接入与通信协议 |

## 许可证

项目采用 [GPL-3.0](LICENSE)。各上游组件和素材保留原有版权及许可，详见[组件版本与许可](deploy/UPSTREAM.md)。本项目与原神及 QQ 官方无隶属关系。
