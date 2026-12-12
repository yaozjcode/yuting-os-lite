# 屿汀 OS Lite

> 让十几年前的老机器重新焕发生机。

屿汀 OS Lite 是 [屿汀 OS](https://github.com/yaozjcode/yuting-os) 的轻量级分支，专为老旧计算机设计。

## 特点

- **LXQt 轻量桌面**：开始菜单 + 任务栏，接近 Windows 的开箱体验，内存占用远低于标准版
- **双架构**：提供 32 位（i386）与 64 位（amd64）两个 ISO，覆盖从奔腾时代到现代机器
- **体积精简**：移除 Firefox、Thunderbird、LibreOffice、GIMP 等重型应用与冗余字体
- **中文开箱**：简体中文界面与输入法
- **可靠安装**：沿用标准版已验证的 Calamares 安装器（中文向导 + UEFI 引导修复）

## 下载

| 架构 | 文件名 | 说明 |
|---|---|---|
| 32 位 | `yuting-1.0.3-lite-i386.iso` | 老机器首选，兼容 32/64 位 CPU，BIOS 引导 |
| 64 位 | `yuting-1.0.3-lite-amd64.iso` | 64 位机器，BIOS + UEFI 双引导 |

## 最低配置

- CPU：支持 PAE 的 x86 处理器（约 2006 年后）
- 内存：1GB（推荐 2GB）
- 硬盘：8GB
- 显示：1024×768

## 构建

本仓库使用 Debian live-build 风格的构建流程，实际构建脚本见 `build-scripts/` 目录。

```bash
# 64 位：从标准版系统派生精简 + LXQt
bash build-scripts/build-lite-amd64-iso.sh
# 32 位：debootstrap i386 基础系统 + LXQt
bash build-scripts/build-lite-i386-iso.sh
```

## 登录说明

进入 Live 系统后：

- **64 位版**：自动进入 LXQt 桌面，无需登录。
- **32 位版**：会停在命令行登录提示（`login:`），这是为了兼容超老机器的显卡（部分老显卡无法驱动图形登录器）。请按：

```text
login: user
Password: live
```

登录后会自动进入 LXQt 桌面。若未自动进入，手动执行 `startx /usr/bin/startlxqt`。

> 安装到硬盘后，Calamares 图形安装器会让你设置自己的用户名和密码，之后正常开机即为图形登录界面。

## 校验

每个 ISO 都有对应的 `.sha256` 文件：

```bash
sha256sum -c yuting-1.0.3-lite-<arch>.iso.sha256
```

## 许可

基于 Debian GNU/Linux，遵循 GPL 等自由软件许可证。源码要约见 `SOURCES-OFFER.md`。

**免责声明**：本软件按"原样"提供，风险由用户自行承担。
