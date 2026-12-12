# 源代码书面要约（Source Code Written Offer）

本要约由屿汀操作系统 Lite 版（Yuting OS Lite）项目发布者（个人开发者）发出。
本声明依据 GNU General Public License v2 第 3(b) 条 / v3 第 6 条提供。

**发行方**：Yuting OS Lite 项目发布者
**获取网址**：https://github.com/yaozjcode/yuting-os-lite（主仓库）｜https://gitee.com/yaozjcode/yuting-os-lite（镜像仓库，与标准版分开维护）
**声明有效期**：自发行之日起至少三年内有效
**适用产品**：Yuting OS Lite 1.0.3（屿汀操作系统 Lite 版，i386 / amd64 双架构）
**发行日期**：2026-12-12

## 1. 适用范围

任何通过本镜像、镜像分发渠道或二进制副本取得本软件的人，均有权依据本要约索取对应源代码，不限于注册用户、购买者或特定地区。

## 2. 有效期

本要约自上述发行日期起至少三年内有效；在此期间发行方持续履行提供义务，不因镜像下架或仓库迁移而终止。

## 3. 提供内容

对应源代码（Corresponding Source），包括：

1. 镜像内全部 GPL / LGPL / AGPL 许可证组件在该版本下对应的完整源码；
2. 编译与安装所需的脚本、配置文件及构建说明（含本 Lite 版全部构建脚本、Calamares 配置与 i386 live-boot 修复）；
3. 本项目对 Debian 官方软件包所作修改的补丁（如有；当前为空）；
4. 本项目自研源码与构建脚本（见仓库根目录 `LICENSE`）。

## 4. 覆盖组件

镜像内的自由软件组件包括但不限于：Linux 内核（i386 为 686-pae、amd64 通用）、glibc、systemd、coreutils、bash、LXQt 桌面环境及其依赖，以及中文字体等。完整逐包清单及许可证按镜像内 `/usr/share/doc/<包名>/copyright` 查证。

## 5. 获取方式

发行之日起，可通过下列公开渠道免费取得，任一项失效时发行方保证其余途径可用：

- 从上述"获取网址"所列 GitHub 源码仓库或其 Release 归档直接下载完整源码（含构建脚本）；
- 未修改的上游 Debian 组件，按其精确版本从 `https://snapshot.debian.org/` 下载对应源码包（`deb-src` 同名同版本）。

上述渠道对任何持有本镜像或二进制副本的人开放，不要求注册、购买或特定地区；自发行之日起至少三年内持续有效。

## 6. 费用

通过上述网络渠道获取源代码不收取任何费用，亦不为源码本身收取任何许可费用。

## 7. 版本对应

Debian 组件的源码取自 snapshot.debian.org 上与镜像内二进制包一致的具体版本，不以滚动更新的最新版代替；逐包版本对照以镜像内 `/usr/share/doc/<包名>/copyright` 为准。

## 8. 发行信息

发行日期：2026-12-12
