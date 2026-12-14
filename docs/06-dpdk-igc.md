# DPDK / net-igc 使用指南

## 支持网卡

`net/igc` PMD 支持 Intel **I225-V / I226-V / I225-IT** 等 Foxville 系列
（多为软路由/迷你主机上的 2.5G 网口）。对应内核驱动名为 `igc`。

## 通过 LuCI 绑定端口

1. 登录 LuCI → **网络 → DPDK**；
2. 在 **状态** 页查看当前网卡列表与已绑定端口；
3. 在 **全局设置** 里：
   - 勾选「开机启用」；
   - 填「绑定端口」：空格分隔的 PCI 地址（在状态页网卡列表里查看），
     例如 `0000:02:00.0 0000:03:00.0`；
   - 选择 DPDK 应用（`仅绑定端口` / `l2fwd` / `testpmd`）；
4. 保存后到 **系统 → 启动项** 重启 `dpdk` 服务（或直接重启路由器）。

> **切记**：不要绑定管理口 ETH0 对应的 PCI 地址。

## 命令行操作（SSH）

```bash
# 查看网卡列表
/usr/libexec/dpdk-bind.sh list

# 查看绑定状态与大页
/usr/libexec/dpdk-bind.sh status

# 手动绑定 / 解绑
/usr/libexec/dpdk-bind.sh bind   0000:02:00.0
/usr/libexec/dpdk-bind.sh unbind 0000:02:00.0

# 启动/停止 DPDK 服务
/etc/init.d/dpdk start
/etc/init.d/dpdk status
```

## 验证 igc PMD 已编译进 DPDK

```bash
# 列出 DPDK 里是否包含 igc PMD
ls /usr/lib/librte_net_igc.so*
strings /usr/lib/librte_net_igc.so* | grep -i 'I225\|I226' | head
```

## testpmd 快速验证转发

```bash
# 先把某两个数据口绑定到 vfio-pci，然后：
dpdk-testpmd -l 0-1 -n 2 -- -i
# 进入交互式：show port info all / start
```

## 注意事项

- 绑定到 `vfio-pci` 的端口对 Linux/LuCI 不可见，无法再作为普通 WAN/LAN；
- 无 IOMMU 模式（默认）通过 `enable_unsafe_noiommu_mode` 实现，兼容性最好；
  若主板支持 VT-d/IOMMU，可在 GRUB 加 `intel_iommu=on iommu=pt` 后改用有 IOMMU 模式；
- 大页数量 `hugepages` 需按内存设置（512 个 2MB = 1GB）。
