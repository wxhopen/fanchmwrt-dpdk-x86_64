# 刷写与首次启动

## 刷写 IMG.GZ

解压得到 `.img`：

```bash
gzip -d openwrt-x86-64-generic-squashfs-combined-efi.img.gz
```

写入目标磁盘（U 盘 / SSD / 电子盘）：

- **Linux**：

  ```bash
  # 确认盘符（务必选对！）
  lsblk
  sudo dd if=openwrt-...-combined-efi.img of=/dev/sdX bs=4M conv=fsync status=progress
  ```

- **Windows**：用 [balenaEtcher](https://www.balenaetcher.net/) 或 Rufus（选 dd 写入）。

> 目标盘至少 8GB（根分区已是 6GB）。写入会清空该磁盘全部数据。

## 首次启动

1. 网线连接 **ETH0**（管理口）与电脑；
2. 电脑网卡手动设置静态 IP：`192.168.1.10` / 掩码 `255.255.255.0`；
3. 浏览器打开 **`http://192.168.1.1`**（或 `https://192.168.1.1`）；
4. 登录：用户名 `root`，密码 `password`（可在编译时用 `ROOT_PASSWORD` 修改）；
5. **首次登录后请立即到 系统 → 管理权 修改密码**。

> 若无法登录，检查是否插在 ETH0，或见 `docs/07-troubleshooting.md`。

## 其他端口自定义

登录 LuCI 后：

- **网络 → 接口**：把 `eth1` 等配置成 `WAN`（PPPoE/DHCP）、新增 LAN、或桥接；
- **网络 → DPDK**：把不需要内核协议栈的数据口绑定给 DPDK（见 `docs/06-dpdk-igc.md`）。
