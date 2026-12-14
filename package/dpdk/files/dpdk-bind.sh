#!/bin/sh
# FanchmWrt DPDK 端口绑定助手（busybox ash 兼容）
# 用法: dpdk-bind.sh {list|status|cache|bind <pci>|unbind <pci>}

SYS=/sys/bus/pci/devices
MACFILE=/etc/dpdk-macs

# 判断是否为 10G 光口（按 PCI 设备 ID + 驱动兜底）
is_xe() {
	local dev="${1##*:}"
	local drv="$2"
	case "$dev" in
		# Intel 10G：82599/X520/X550(ixgbe)、X710/XL710(i40e)
		10fb|1557|151c|1563|1560|15ad|15ac|154c|154d|1572|1583|158a|158b|15ff|1592|1593|1584|1585|15ce) return 0 ;;
	esac
	[ "$drv" = "ixgbe" ] || [ "$drv" = "i40e" ] && return 0
	return 1
}

# 采集所有内核态网卡 MAC 到缓存（绑定前调用，供 vfio 态查询）
cache_macs() {
	mkdir -p "$(dirname "$MACFILE")" 2>/dev/null
	: > "$MACFILE" 2>/dev/null
	for d in "$SYS"/*; do
		[ -d "$d" ] || continue
		class=$(cat "$d/class" 2>/dev/null || echo '')
		case "$class" in
		0x020000) ;;
		*) continue ;;
		esac
		pci=$(basename "$d")
		for n in "$d"/net/*; do
			[ -d "$n" ] || continue
			ifname=$(basename "$n")
			mac=$(cat "/sys/class/net/$ifname/address" 2>/dev/null || echo '')
			[ -n "$mac" ] && [ "$mac" != "00:00:00:00:00:00" ] && echo "$pci $mac" >> "$MACFILE"
			break
		done
	done
}

# 输出每个网卡端口：ifname pci mac vendor:device driver state speed type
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
		vd="$vendor:$device"
		ifname='-'
		for n in "$d"/net/*; do
			[ -d "$n" ] || continue
			ifname=$(basename "$n")
			break
		done
		mac='-'
		state='down'
		speed='-'
		if [ "$ifname" != "-" ]; then
			mac=$(cat "/sys/class/net/$ifname/address" 2>/dev/null || echo '-')
			carrier=$(cat "/sys/class/net/$ifname/carrier" 2>/dev/null || echo 0)
			[ "$carrier" = "1" ] && state='up'
			speed=$(cat "/sys/class/net/$ifname/speed" 2>/dev/null || echo '-')
			[ -z "$speed" ] && speed='-'
		elif [ "$drv" = "vfio-pci" ]; then
			state='dpdk'
			mac=$(grep "^$pci " "$MACFILE" 2>/dev/null | head -n1 | awk '{print $2}')
			[ -z "$mac" ] && mac='-'
		fi
		if is_xe "$vd" "$drv"; then ptype='xe'; else ptype='eth'; fi
		printf '%s %s %s %s %s %s %s %s\n' "$ifname" "$pci" "$mac" "$vd" "$drv" "$state" "$speed" "$ptype"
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
	cache_macs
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
	cache) cache_macs ;;
	bind) do_bind "$2" ;;
	unbind) do_unbind "$2" ;;
	*) echo "usage: $0 {list|status|cache|bind <pci>|unbind <pci>}"; exit 1 ;;
esac
