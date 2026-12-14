# 架构说明：DPDK 与路由系统如何共存

## 数据面划分

本固件把网卡分成两类，各自使用不同驱动，互不冲突：

| 端口 | 驱动 | 用途 |
| --- | --- | --- |
| **ETH0** | 内核 `igc`（Intel I225/I226） | 管理口，桥接到 `br-lan`，LuCI 地址 `192.168.1.1` |
| **ETH1..N** | 默认内核驱动（igc/igb/r8169…），**可选**绑定 `vfio-pci` 交给 DPDK | 自定义：可做 WAN/LAN，或 DPDK 数据面（l2fwd/testpmd/自研应用） |

> **默认网络如何落定**：OpenWrt x86 在构建时会用 `board.d` 自动分配端口（最后一个口做 WAN、
> 其余做 LAN）。本工程在 `files/etc/uci-defaults/99-fanchm-dpdk-defaults` 里于**首次启动**时
> 强制把 `eth0 → br-lan → lan(192.168.1.1)`，并清空其余端口的预分配，从而保证 “eth0 管理口、
> 其余端口留给你自定义” 的确定性结果。

**关键点**：一个物理网卡在同一时刻只能被一个驱动占用。DPDK 把端口从内核驱动卸载、
绑定到 `vfio-pci` 后，该端口就不再出现在 Linux 网络栈里，LuCI 的“接口”里也看不到它。
所以：

- **永远不要把 ETH0（管理口）绑给 DPDK**，否则会立刻失去 WEB 管理入口；
- 需要 DPDK 加速的端口才绑定，其余端口继续用内核协议栈 + 防火墙/NAT。

## 运行要素

- **VFIO**：内核已开启 `CONFIG_VFIO / VFIO_PCI / VFIO_NOIOMMU / VFIO_IOMMU_TYPE1`
  （由 `build.sh` 追加到 `target/linux/x86/64/config-6.12`）。
- **大页（Hugepages）**：内核已开启 `CONFIG_HUGETLBFS / HUGETLB_PAGE`；
  `/etc/init.d/dpdk` 启动时 `sysctl vm.nr_hugepages=<N>` 并挂载 `/mnt/huge`。
- **libnuma**：`numactl` 包提供 `libnuma`，供 DPDK x86 NUMA-aware 内存分配。
- **igc PMD**：DPDK 24.11 以 `-Denable_drivers=net/igc,...` 编译，
  支持 Intel I225-V / I226-V 等 Foxville 系列 2.5G 网卡。

## 端口绑定流程

`/etc/init.d/dpdk` 读取 `/etc/config/dpdk`，顺序执行：

1. `sysctl -w vm.nr_hugepages=<N>` + 挂载 `hugetlbfs`；
2. 对 `bind_ports` 里每个 PCI 地址调用 `/usr/libexec/dpdk-bind.sh bind <pci>`
   （卸载当前驱动 → 注册到 `vfio-pci` → 绑定）；
3. 若 `app=l2fwd` 或 `testpmd`，以后台方式启动对应应用。

解除绑定：`dpdk-bind.sh unbind <pci>`（remove + rescan，让内核 `igc` 重新接管）。
