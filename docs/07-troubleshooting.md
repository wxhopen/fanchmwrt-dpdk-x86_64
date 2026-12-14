# 常见问题排查

## 编译期

### 找不到 `meson` / `ninja`
OpenWrt 会自动编译自带的 `tools/meson`、`tools/ninja`（`tools/Makefile` 里为 `tools-y`）。
确保本机有 `python3`（`sudo apt install python3`）。

### DPDK 编译报缺少 `numa.h` / `libnuma`
本工程自带 `package/numactl`，DPDK 依赖它。确认 `.config` 里
`CONFIG_PACKAGE_numactl=y`，并已 `./scripts/feeds install -a`。

### 6GB 根分区没生效
`make defconfig` 后确认：

```bash
grep CONFIG_TARGET_ROOTFS_PARTSIZE .config   # 应为 6144
```

若被覆盖，直接在源码树 `make menuconfig` → Target Images → Root filesystem
partition size 改为 `6144`。

### 下载源码失败 / 网络慢
- 换网络或代理；OpenWrt 源码很大，可用国内镜像加速；
- GitHub Actions 云端编译可绕开本机网络问题。

## 启动 / 使用期

### 无法打开 192.168.1.1
1. 确认插的是 **ETH0**；
2. 电脑静态 IP `192.168.1.10`；
3. 试试 `http://`（非 https）与清浏览器缓存；
4. 接显示器和键盘进控制台：`ip addr` 看 `br-lan`/`eth0` 是否有 IP，`ifup lan` 重载。

### 默认密码不对
FanchmWrt 官方默认即为 `root` / `password`。若你在编译时改了 `ROOT_PASSWORD`，
用你设置的值。仍不行就进控制台 `passwd root` 重设。

### 绑错端口导致断网
如果误把管理口绑给 DPDK，只能通过 **显示器+键盘控制台** 或 **串口** 恢复：

```bash
/etc/init.d/dpdk stop                # 解绑并归还内核驱动
uci set dpdk.global.enabled=0 && uci commit
reboot
```

### DPDK 应用启动失败
- 检查大页：`cat /proc/meminfo | grep Huge`
- 检查端口是否绑成功：`/usr/libexec/dpdk-bind.sh status`
- 手动前台运行看报错：`dpdk-testpmd -l 0-1 -n 2 -- -i`

### 端口绑给 vfio-pci 后在 LuCI 看不到
这是正常现象——DPDK 端口对 Linux 协议栈不可见。要恢复成普通网口，执行
`/usr/libexec/dpdk-bind.sh unbind <pci>`。
