#!/bin/sh
# FanchmWrt DPDK 端口绑定助手（busybox ash 兼容）
# 用法: dpdk-bind.sh {list|status|bind <pci>|unbind <pci>}

SYS=/sys/bus/pci/devices

list_devices() {
	for d in "$SYS"/*; do
		[ -d "$d" ] || continue
		class=$(cat "$d/class" 2>/dev/null || echo '')
		case "$class" in
		0x020000) ;;
		*) continue ;;
		esac
		pci=$(basename "$d")
		vendor=$(cat "$d/vendor" 2>/dev/null | sed 's/^0x//')
		device=$(cat "$d/device" 2>/dev/null | sed 's/^0x//')
		drv=$(readlink "$d/driver" 2>/dev/null | xargs basename 2>/dev/null || echo none)
		# 接口名（如 eth0 / eth1）
		ifname='-'
		for n in "$d"/net/*; do
			[ -d "$n" ] || continue
			ifname=$(basename "$n")
			break
		done
		printf '%s %s %s:%s %s\n' "$ifname" "$pci" "$vendor" "$device" "$drv"
	done
}

do_bind() {
	local pci="$1" vendor device cur
	[ -d "$SYS/$pci" ] || { echo "no such pci device: $pci"; return 1; }
	modprobe vfio-pci 2>/dev/null || true
	echo 1 > /sys/module/vfio/parameters/enable_unsafe_noiommu_mode 2>/dev/null || true
	vendor=$(cat "$SYS/$pci/vendor" 2>/dev/null | sed 's/^0x//')
	device=$(cat "$SYS/$pci/device" 2>/dev/null | sed 's/^0x//')
	cur=$(readlink "$SYS/$pci/driver" 2>/dev/null | xargs basename 2>/dev/null || echo '')
	[ "$cur" = "vfio-pci" ] && { echo "$pci already bound to vfio-pci"; return 0; }
	echo "$vendor $device" > /sys/bus/pci/drivers/vfio-pci/new_id 2>/dev/null || true
	if [ -n "$cur" ] && [ "$cur" != "none" ]; then
		echo "$pci" > "$SYS/$pci/driver/unbind" 2>/dev/null || true
	fi
	echo "$pci" > /sys/bus/pci/drivers/vfio-pci/bind 2>/dev/null || {
		echo "bind $pci failed"; return 1
	}
	echo "bound $pci -> vfio-pci"
}

do_unbind() {
	local pci="$1" cur
	[ -d "$SYS/$pci" ] || { echo "no such pci device: $pci"; return 1; }
	cur=$(readlink "$SYS/$pci/driver" 2>/dev/null | xargs basename 2>/dev/null || echo '')
	if [ "$cur" = "vfio-pci" ]; then
		echo "$pci" > "$SYS/$pci/driver/unbind" 2>/dev/null || true
	fi
	echo 1 > "$SYS/$pci/remove" 2>/dev/null || true
	echo 1 > /sys/bus/pci/rescan 2>/dev/null || true
	echo "unbound $pci (re-probed to kernel driver)"
}

status() {
	local found=0 d pci vendor device drv
	echo "== DPDK 绑定状态 =="
	for d in "$SYS"/*; do
		[ -d "$d" ] || continue
		drv=$(readlink "$d/driver" 2>/dev/null | xargs basename 2>/dev/null || echo none)
		[ "$drv" = "vfio-pci" ] || continue
		pci=$(basename "$d")
		vendor=$(cat "$d/vendor" 2>/dev/null | sed 's/^0x//')
		device=$(cat "$d/device" 2>/dev/null | sed 's/^0x//')
		printf '  %s  %s:%s  vfio-pci\n' "$pci" "$vendor" "$device"
		found=1
	done
	[ "$found" = "0" ] && echo "  (无端口绑定到 DPDK)"
	echo "== Hugepages =="
	awk '/HugePages_Total|HugePages_Free|Hugepagesize/{print "  "$0}' /proc/meminfo 2>/dev/null
}

case "${1:-}" in
	list) list_devices ;;
	status) status ;;
	bind) do_bind "$2" ;;
	unbind) do_unbind "$2" ;;
	*) echo "usage: $0 {list|status|bind <pci>|unbind <pci>}"; exit 1 ;;
esac
