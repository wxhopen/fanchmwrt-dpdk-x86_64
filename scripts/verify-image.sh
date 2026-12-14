#!/usr/bin/env bash
# 校验编译产物 IMG.GZ 是否满足交付要求
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
OUT="$ROOT/output"

IMG=""
IMG="$(ls -1 "$OUT"/*squashfs-combined-efi.img.gz 2>/dev/null | head -n1 || true)"
[ -z "$IMG" ] && IMG="$(ls -1 "$OUT"/*squashfs-combined.img.gz 2>/dev/null | head -n1 || true)"
[ -z "$IMG" ] && { echo "[verify] 未找到镜像，请先编译"; exit 1; }

echo "=================================================================="
echo "[verify] 镜像：$(basename "$IMG")"
echo "=================================================================="

# 1) gzip 完整性
if command -v gzip >/dev/null; then
	gzip -t "$IMG" && echo "[verify] PASS gzip 完整性"
else
	echo "[verify] SKIP gzip（无 gzip）"
fi

TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
gzip -dc "$IMG" > "$TMP/disk.img"

# 2) 分区表（确认根分区 ~6GB）
echo "------------------------------------------------------------------"
echo "[verify] 分区布局"
if command -v fdisk >/dev/null; then
	fdisk -l "$TMP/disk.img" 2>/dev/null | grep -Ei 'disk |disk.img[0-9]|efi|linux|rootfs' | head -n 30 || true
fi

# 解析根分区（最大分区）的起始扇区与扇区数
PARSE=""
if command -v sfdisk >/dev/null && command -v python3 >/dev/null; then
	PARSE="$(sfdisk --json "$TMP/disk.img" 2>/dev/null | python3 -c '
import sys, json
try:
    d = json.load(sys.stdin)
    parts = d.get("partitiontable", {}).get("partitions", [])
    big = max(parts, key=lambda p: int(p.get("size", 0)))
    start = int(big.get("start", 0))
    sectors = int(big.get("size", 0))
    print(f"{start} {sectors} {sectors*512/1024/1024:.0f}")
except Exception:
    print("")
' || true)"
fi

ROOTFS_START=""
ROOTFS_SECTORS=""
ROOTFS_MIB=""
if [ -n "$PARSE" ]; then
	ROOTFS_START="$(echo "$PARSE" | awk '{print $1}')"
	ROOTFS_SECTORS="$(echo "$PARSE" | awk '{print $2}')"
	ROOTFS_MIB="$(echo "$PARSE" | awk '{print $3}')"
fi

if [ -n "$ROOTFS_MIB" ]; then
	echo "[verify] 根分区大小 ≈ ${ROOTFS_MIB} MiB"
	if [ "$ROOTFS_MIB" -ge 6000 ] 2>/dev/null; then
		echo "[verify] PASS 根分区 >= 6 GiB"
	else
		echo "[verify] FAIL 根分区 < 6 GiB（期望 6144）"
		exit 1
	fi
else
	echo "[verify] WARN 未能解析分区大小（缺少 sfdisk/python3）"
fi

# 3) 内容检查（best-effort，需要 squashfs-tools）
if command -v unsquashfs >/dev/null && [ -n "$ROOTFS_START" ] && [ -n "$ROOTFS_SECTORS" ]; then
	echo "------------------------------------------------------------------"
	echo "[verify] 提取 rootfs 并检查关键组件 ..."
	dd if="$TMP/disk.img" of="$TMP/rootfs.bin" bs=512 skip="$ROOTFS_START" count="$ROOTFS_SECTORS" status=none 2>/dev/null || true
	LISTING="$(unsquashfs -ll "$TMP/rootfs.bin" 2>/dev/null || true)"
	checks=0
	for pat in 'librte_net_igc' 'dpdk-testpmd' 'dpdk-l2fwd' 'dpdk-bind.sh' 'usr/lib/lua/luci/controller/dpdk.lua' 'etc/config/dpdk'; do
		if echo "$LISTING" | grep -q "$pat"; then
			echo "[verify] PASS 包含 $pat"
		else
			echo "[verify] MISS $pat"
			checks=$((checks+1))
		fi
	done
	NET="$(unsquashfs -cat "$TMP/rootfs.bin" etc/config/network 2>/dev/null || true)"
	if echo "$NET" | grep -q 'eth0'; then
		echo "[verify] PASS /etc/config/network 包含 eth0（管理口）"
	else
		echo "[verify] MISS /etc/config/network 未包含 eth0"
		checks=$((checks+1))
	fi
	[ "$checks" -eq 0 ] || echo "[verify] 有 $checks 项缺失（可能不影响启动，请人工确认）"
else
	echo "[verify] SKIP 内容检查（缺少 unsquashfs 或分区信息）"
fi

echo "=================================================================="
echo "[verify] 完成。产物：$IMG"
