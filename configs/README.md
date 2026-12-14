# configs/

`seed.config` 是 OpenWrt 的 `.config` **种子片段**（不是完整配置）。

`build.sh` 会把它复制到源码根目录的 `.config`，然后执行 `make defconfig`
把它展开为完整配置（未显式声明的项保持 FanchmWrt 默认）。

## 关键项

- `CONFIG_TARGET_x86_64=y` / `CONFIG_TARGET_x86_64_Generic=y` —— x86/64 目标
- `CONFIG_TARGET_ROOTFS_PARTSIZE=6144` —— **根分区 6 GiB**
- `CONFIG_TARGET_KERNEL_PARTSIZE=32` —— 引导分区 32 MiB
- `CONFIG_TARGET_IMAGES_GZIP=y` + `CONFIG_GRUB_EFI_IMAGES=y` —— 生成 `.img.gz`
- `CONFIG_PACKAGE_dpdk=y` / `CONFIG_PACKAGE_numactl=y` / `CONFIG_PACKAGE_luci-app-dpdk=y`

## 自定义

如需增删软件包，直接编辑本文件；凡是不存在的包名会在 `defconfig` 阶段被安全忽略
（不会报错）。若想精确控制，可在源码树里运行 `make menuconfig` 手动微调。
