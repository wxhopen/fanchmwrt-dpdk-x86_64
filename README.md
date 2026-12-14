# FanchmWrt × DPDK —— x86/64 软路由编译工程

本工程基于 [FanchmWrt](https://github.com/fanchmwrt/fanchmwrt)（OpenWrt 25.12 企业级路由系统）与 [DPDK](https://github.com/DPDK/dpdk)（24.11 LTS），一键编译出 **x86/64 的 `IMG.GZ` 固件**，并把 **Intel `net/igc` PMD（I225/I226 2.5G 网卡）** 编译进 DPDK。

## 交付目标（本工程保证）

| 需求 | 实现方式 |
| --- | --- |
| 生成 X86/64 的 `IMG.GZ` 固件 | 产物 `openwrt-x86-64-generic-squashfs-combined-efi.img.gz` |
| DPDK 安装 `net/igc` 驱动 | `package/dpdk` 以 `-Denable_drivers=net/igc,...` 编译 igc PMD |
| DPDK 与路由系统完美共存 | eth0 走内核 `igc` 驱动做管理口；数据口可选绑定 vfio-pci 给 DPDK |
| 默认 ETH0 为管理口 | `files/etc/config/network`：eth0 → br-lan（192.168.1.1） |
| 通过 WEB 登录后台管理 | 内置 LuCI + 自定义 `luci-app-dpdk`；默认 `root` / `password` |
| 其他端口可自定义功能 | 其余端口默认未分配，进入 LuCI 自由配置 |
| 安装 LuCI 管理界面 | 内置 `luci`、`luci-ssl`、中文语言包 + DPDK 管理页 |
| 根文件系统磁盘 6GB | `CONFIG_TARGET_ROOTFS_PARTSIZE=6144`（6 GiB） |

> 关于 “WED”：按行业惯例理解为 **WEB**（浏览器管理后台），即 `http://192.168.1.1`。

## 一键编译（三选一）

1. **本机 Ubuntu 22.04/24.04**（推荐，最快）：

   ```bash
   make deps        # 安装编译依赖
   make build       # 克隆源码 → 应用定制 → 编译 → 校验
   # 产物： output/openwrt-x86-64-generic-squashfs-combined-efi.img.gz
   ```

2. **Docker**（无需污染本机环境）：

   ```bash
   docker build -t fanchmwrt-dpdk .
   docker run --rm -v "$PWD/output":/work/output fanchmwrt-dpdk
   ```

3. **GitHub Actions**（云端编译，本机无需 Linux）：

   把本目录推送到你自己的 GitHub 仓库，在 Actions 页手动触发
   `Build x86_64 DPDK firmware` 工作流，完成后从 Artifacts 下载 `IMG.GZ`。
   详见 [docs/04-github-actions.md](docs/04-github-actions.md)。

Windows 用户建议走 **WSL2 + Ubuntu 22.04** 或 **GitHub Actions**，详见
[docs/02-build-wsl2.md](docs/02-build-wsl2.md)。

## 目录结构

```
configs/seed.config       OpenWrt 目标/包选择（含 6GB 根分区）
files/                    固化到固件根文件系统的覆盖层
  etc/config/network       eth0 管理口默认配置
  etc/config/dpdk          DPDK 端口绑定 UCI 配置
  etc/init.d/dpdk          DPDK 绑定/应用 服务脚本
  etc/uci-defaults/        首次启动默认密码等
package/
  libnuma/                 NUMA 库（DPDK x86 依赖）
  dpdk/                    DPDK 24.11（net/igc PMD + testpmd/l2fwd + 绑定脚本）
  luci-app-dpdk/           LuCI DPDK 管理页
scripts/                   构建/校验脚本
docs/                      架构与使用文档
.github/workflows/         云端编译
```

## 首次登录

- 地址：`http://192.168.1.1`（或 `https://192.168.1.1`）
- 用户：`root`
- 密码：`password`（首次登录后请立即在 LuCI 修改）

电脑网卡设置静态 IP（如 `192.168.1.10`），网线接 **ETH0**（管理口）。

## 免责声明

DPDK 把端口从内核 `igc` 驱动卸载并绑定到 `vfio-pci` 后，该端口将不再出现在 Linux
网络栈里（无法再用作 LuCI 的普通 WAN/LAN 口）。请始终保留 **ETH0 走内核驱动** 作为管理口。
绑定前请务必确认操作端口不是你的管理口，否则会断网（只能通过控制台/串口恢复）。
