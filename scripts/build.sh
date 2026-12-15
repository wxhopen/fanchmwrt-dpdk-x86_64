#!/usr/bin/env bash
# FanchmWrt × DPDK x86/64 一键编译脚本
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
SRC="$ROOT/src"
OUT="$ROOT/output"
LOG="$ROOT/logs"

FANCHMWRT_REPO="${FANCHMWRT_REPO:-https://github.com/fanchmwrt/fanchmwrt.git}"
FANCHMWRT_REF="${FANCHMWRT_REF:-fanchmwrt-25.12.6}"
ROOT_PASSWORD="${ROOT_PASSWORD:-password}"
JOBS="${JOBS:-$(nproc 2>/dev/null || echo 4)}"

mkdir -p "$SRC" "$OUT" "$LOG"

log() { echo "[$(date '+%H:%M:%S')] $*" | tee -a "$LOG/build.log"; }

# 0) 编译前环境检查（快速失败）
"$ROOT/scripts/preflight.sh" | tee -a "$LOG/build.log"

# 1) 克隆源码
if [ ! -d "$SRC/.git" ]; then
	log "cloning fanchmwrt ($FANCHMWRT_REF) ..."
	git clone --depth 1 --branch "$FANCHMWRT_REF" "$FANCHMWRT_REPO" "$SRC" \
		2>&1 | tee -a "$LOG/build.log"
else
	log "源码树已存在，跳过 clone"
fi

cd "$SRC"

# 2) 应用定制
log "应用定制 ..."

# 2a. files 覆盖层（网络/DPDK 配置/init/uci-defaults）
rm -rf "$SRC/files"
cp -r "$ROOT/files" "$SRC/files"
# 确保脚本具备可执行权限（Windows/版本库可能丢失 x 位）
chmod +x "$SRC/files/etc/init.d/dpdk" \
	"$SRC/files/etc/uci-defaults/99-fanchm-dpdk-defaults" 2>/dev/null || true

# 2b. 本地包（numactl / dpdk / luci-app-dpdk / suricata-console）
for p in numactl dpdk luci-app-dpdk suricata-console; do
	rm -rf "$SRC/package/$p"
	cp -r "$ROOT/package/$p" "$SRC/package/$p"
done

# 2c. 内核配置：VFIO + HUGETLBFS（DPDK 运行时所需）
# 注意：内核 6.12 下开启 VFIO 会引入一批“新符号”，syncconfig 会逐个交互式询问，
# 非交互构建会因 EOF 失败。这里把 VFIO 全部子项一次性写死，避免询问。
KCONF="$SRC/target/linux/x86/64/config-6.12"
if ! grep -q '^CONFIG_VFIO=y' "$KCONF" 2>/dev/null; then
	cat >> "$KCONF" <<'EOF'

# ---- FanchmWrt DPDK (added): VFIO + HUGETLBFS ----
CONFIG_VFIO=y
CONFIG_VFIO_GROUP=y
CONFIG_VFIO_CONTAINER=y
# CONFIG_VFIO_DEVICE_CDEV is not set
# CONFIG_VFIO_DEBUGFS is not set
CONFIG_VFIO_IOMMU_TYPE1=y
CONFIG_VFIO_NOIOMMU=y
# CONFIG_VFIO_MDEV is not set
CONFIG_VFIO_PCI=y
# CONFIG_VFIO_PCI_VGA is not set
# CONFIG_VFIO_PCI_IGD is not set
# CONFIG_VFIO_PCI_ZDEV_KVM is not set
# CONFIG_MLX5_VFIO_PCI is not set
# CONFIG_HISI_ACC_VFIO_PCI is not set
# CONFIG_PDS_VFIO_PCI is not set
# CONFIG_VIRTIO_VFIO_PCI is not set
# CONFIG_NVGRACE_GPU_VFIO_PCI is not set
# CONFIG_QAT_VFIO_PCI is not set
CONFIG_HUGETLBFS=y
CONFIG_HUGETLB_PAGE=y
EOF
	log "已向内核配置追加 VFIO / HUGETLBFS（含全部子项答案）"
else
	log "内核 VFIO 已存在，跳过"
fi

# 2c2. 内核配置：Docker（dockerd 运行时所需）
if ! grep -q '^CONFIG_USER_NS=y' "$KCONF" 2>/dev/null; then
	cat >> "$KCONF" <<'EOF'

# ---- Docker (dockerd) ----
CONFIG_NAMESPACES=y
CONFIG_USER_NS=y
CONFIG_CGROUPS=y
CONFIG_MEMCG=y
CONFIG_CGROUP_SCHED=y
CONFIG_CGROUP_FREEZER=y
CONFIG_CGROUP_DEVICE=y
CONFIG_CGROUP_CPUACCT=y
CONFIG_CPUSETS=y
CONFIG_VETH=y
CONFIG_BRIDGE=y
CONFIG_BRIDGE_NETFILTER=y
CONFIG_POSIX_MQUEUE=y
CONFIG_DEVPTS_MULTIPLE_INSTANCES=y
CONFIG_OVERLAY_FS=y
EOF
	log "已向内核配置追加 Docker 所需项"
else
	log "内核 USER_NS 已存在，跳过 Docker 配置"
fi

# 2d. 注入默认 root 密码
sed -i "s|@ROOT_PASSWORD@|$ROOT_PASSWORD|g" \
	"$SRC/files/etc/uci-defaults/99-fanchm-dpdk-defaults"

# 2e. 确保 host python3 存在（meson 交叉文件引用 $(STAGING_DIR_HOST)/bin/python3，DPDK 需要）
mkdir -p "$SRC/staging_dir/host/bin"
if [ ! -e "$SRC/staging_dir/host/bin/python3" ]; then
	ln -sf "$(command -v python3)" "$SRC/staging_dir/host/bin/python3"
	log "已创建 host python3 软链接 -> $(command -v python3)"
fi

# 3) 更新并安装 feeds（luci 等）
if [ ! -d "$SRC/package/feeds/luci" ]; then
	log "feeds update -a ..."
	./scripts/feeds update -a 2>&1 | tee -a "$LOG/build.log"
	log "feeds install -a ..."
	./scripts/feeds install -a 2>&1 | tee -a "$LOG/build.log"
else
	log "feeds 已安装，跳过"
fi

# 4) 写入种子配置并展开
cp "$ROOT/configs/seed.config" "$SRC/.config"
log "make defconfig ..."
make defconfig 2>&1 | tee -a "$LOG/build.log"

# 5) 关键项校验
if ! grep -q '^CONFIG_TARGET_x86_64=y' "$SRC/.config"; then
	log "ERROR: x86_64 目标未生效"
	exit 1
fi
if ! grep -q '^CONFIG_TARGET_ROOTFS_PARTSIZE=6144' "$SRC/.config"; then
	log "WARN: 6GB 根分区未生效，请检查 configs/seed.config"
fi
log "目标: x86_64 | 根分区: $(grep '^CONFIG_TARGET_ROOTFS_PARTSIZE=' "$SRC/.config")"

# 6) 编译（1-3 小时）
log "开始编译，并行度 $JOBS ..."
if ! make -j"$JOBS" 2>&1 | tee -a "$LOG/build.log"; then
	log "构建失败，用 V=s 单线程重跑失败包以捕获详细错误 ..."
	make -j1 V=s package/suricata-console/compile 2>&1 | tee -a "$LOG/build.log" || true
	log "构建失败，详见上方日志"
	exit 1
fi

# 7) 收集产物
log "收集产物 ..."
IMG=""
IMG="$(ls -1 "$SRC"/bin/targets/x86/64/*squashfs-combined-efi.img.gz 2>/dev/null | head -n1 || true)"
[ -z "$IMG" ] && IMG="$(ls -1 "$SRC"/bin/targets/x86/64/*squashfs-combined.img.gz 2>/dev/null | head -n1 || true)"
if [ -z "$IMG" ]; then
	log "ERROR: 未找到 combined .img.gz，编译可能失败"
	exit 1
fi
cp -f "$IMG" "$OUT/"
log "完成：$OUT/$(basename "$IMG")"

# 8) 校验
"$ROOT/scripts/verify-image.sh" || log "校验脚本报告问题（见上方输出）"
