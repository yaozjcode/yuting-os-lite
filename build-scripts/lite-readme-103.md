# 屿汀 OS Lite 1.0.3

屿汀 OS Lite 是屿汀 OS 的轻量级分支，基于 Debian GNU/Linux，面向老旧计算机设计——十几年前的机器也能流畅运行。

## 版本与架构

- 版本：1.0.3
- 架构：i386（32 位）、amd64（64 位）
- 桌面环境：LXQt（开始菜单 + 任务栏，接近 Windows 的开箱体验）

## 最低配置

- CPU：支持 PAE 的 x86 处理器（约 2006 年后）
- 内存：1 GB（推荐 2 GB）
- 硬盘：8 GB
- 显示：1024×768

## 启动与登录

- **64 位版**：Live 启动后自动进入 LXQt 桌面，无需登录。
- **32 位版**：为兼容老显卡，Live 启动后停在命令行。出现 `login:` 时输入：

```text
login: user
Password: live
```

登录后执行 `startx` 进入 LXQt 桌面。若未自动进入，执行 `startx /usr/bin/startlxqt`。

安装到硬盘时，Calamares 图形安装器会让你设置自己的用户名和密码，之后正常开机即为图形登录界面。

## 安装

启动菜单选择 "Install Yuting OS Lite (Graphical)"，按中文向导完成安装。安装器已包含 UEFI 引导修复。

## 许可与源码

- 内核与基础系统来自 Debian 官方软件包，各遵循其原始许可证（GPL/LGPL 等）；逐包事实来源为镜像内 `/usr/share/doc/<包名>/copyright`。
- 本项目自研脚本与配置采用 MIT 许可证（SPDX-License-Identifier: MIT）。
- 源码仓库：https://github.com/yaozjcode/yuting-os-lite
- 对应的完整源码书面要约（SOURCES-OFFER）见源码仓库与下载页。

本软件按"原样"提供，不提供任何担保，使用风险由用户自行承担。
