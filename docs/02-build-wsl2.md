# 在 Windows (WSL2) 上编译

本机是 Windows 也能编译：用 WSL2 + Ubuntu 22.04 即可，编译速度接近原生 Linux。

## 1. 安装 WSL2 + Ubuntu

以管理员身份打开 PowerShell：

```powershell
wsl --install -d Ubuntu-22.04
```

按提示重启后，进入 Ubuntu，设置用户名/密码。

> 若已安装过 WSL 但未启用虚拟化，先 `wsl --install` 会自动处理。
> 建议分配至少 8GB 内存、4 核（编辑 `%UserProfile%\.wslconfig`）：
>
> ```ini
> [wsl2]
> memory=12GB
> processors=6
> swap=16GB
> ```

## 2. 把工程放进 WSL

工程在 Windows 路径下也可直接编译，但强烈建议放进 Linux 文件系统（ext4）以提速：

```bash
# 在 Ubuntu 里
cd ~
git clone <你的工程地址或直接拷贝> fanchmwrt-dpdk-x86_64
cd fanchmwrt-dpdk-x86_64
```

## 3. 安装依赖并编译

```bash
make deps      # 安装编译依赖（会要求输入密码）
make build     # 克隆源码 -> 定制 -> 编译（约 1-3 小时）
```

产物：

```
output/openwrt-x86-64-generic-squashfs-combined-efi.img.gz
```

## 4. 把产物拷回 Windows

```bash
cp output/*.img.gz /mnt/c/Users/<你的用户名>/Downloads/
```

然后用 [balenaEtcher](https://www.balenaetcher.net/) 或
[Rufus](https://rufus.ie/)（dd 模式）写入 U 盘/硬盘。

> 磁盘空间：完整编译约需 25-40GB，请确认 WSL 虚拟磁盘所在分区足够。
