#!/bin/sh
# 应用 DPDK 端口工作模式：生成 /etc/config/network + 防火墙 wan 区 + DPDK 绑定列表
# 模式: none(未分配) | dhcp | static | pppoe | dpdk

. /lib/functions.sh

NET=/etc/config/network
DPDK_PCIS=""
WAN_IFS=""

pci_to_ifname() {
	local pci="$1" n
	for n in /sys/bus/pci/devices/$pci/net/*; do
		[ -d "$n" ] || continue
		basename "$n"
		return 0
	done
	echo ''
}

apply_port() {
	local cfg="$1"
	local pci mode ifname ipaddr netmask gateway dns username password
	config_get pci "$cfg" pci
	config_get mode "$cfg" mode
	[ -n "$pci" ] || return
	case "$mode" in
	dpdk)
		DPDK_PCIS="${DPDK_PCIS}${DPDK_PCIS:+ }$pci"
		;;
	dhcp)
		ifname=$(pci_to_ifname "$pci")
		[ -z "$ifname" ] && return
		cat >> "$NET" <<EOF

config interface 'wan_$ifname'
	option device '$ifname'
	option proto 'dhcp'
EOF
		WAN_IFS="${WAN_IFS}${WAN_IFS:+ }wan_$ifname"
		;;
	static)
		ifname=$(pci_to_ifname "$pci")
		config_get ipaddr "$cfg" ipaddr
		config_get netmask "$cfg" netmask
		config_get gateway "$cfg" gateway
		config_get dns "$cfg" dns
		[ -z "$ifname" ] && return
		[ -n "$ipaddr" ] || return
		cat >> "$NET" <<EOF

config interface 'wan_$ifname'
	option device '$ifname'
	option proto 'static'
	option ipaddr '$ipaddr'
	option netmask '${netmask:-255.255.255.0}'
	option gateway '$gateway'
EOF
		[ -n "$dns" ] && echo "	list dns '$dns'" >> "$NET"
		WAN_IFS="${WAN_IFS}${WAN_IFS:+ }wan_$ifname"
		;;
	pppoe)
		ifname=$(pci_to_ifname "$pci")
		config_get username "$cfg" username
		config_get password "$cfg" password
		[ -z "$ifname" ] && return
		cat >> "$NET" <<EOF

config interface 'wan_$ifname'
	option device '$ifname'
	option proto 'pppoe'
	option username '$username'
	option password '$password'
	option ipv6 'auto'
EOF
		WAN_IFS="${WAN_IFS}${WAN_IFS:+ }wan_$ifname"
		;;
	esac
}

# 1) 基础 network（管理口 eth0 始终保留）
cat > "$NET" <<'EOF'
config interface 'loopback'
	option device 'lo'
	option proto 'static'
	option ipaddr '127.0.0.1'
	option netmask '255.0.0.0'

config globals 'globals'
	option ula_prefix 'fd12:3456::/48'
	option packet_steering '1'

config device
	option name 'br-lan'
	option type 'bridge'
	list ports 'eth0'

config interface 'lan'
	option device 'br-lan'
	option proto 'static'
	option ipaddr '192.168.1.1'
	option netmask '255.255.255.0'
	option ip6assign '60'
EOF

# 2) 遍历 port 段
config_load dpdk
config_foreach apply_port port

# 3) 更新 DPDK 绑定列表
uci -q set dpdk.global.bind_ports="$DPDK_PCIS"
uci -q commit dpdk

# 4) 防火墙 wan 区加入生成的 WAN 接口
if [ -n "$WAN_IFS" ]; then
	config_load firewall
	update_wan_zone() {
		local cfg="$1" name w
		config_get name "$cfg" name
		[ "$name" = "wan" ] || return 0
		uci -q delete "firewall.$cfg.network" 2>/dev/null
		uci -q add_list "firewall.$cfg.network"='wan'
		for w in $WAN_IFS; do
			uci -q add_list "firewall.$cfg.network"="$w"
		done
	}
	config_foreach update_wan_zone zone
fi
uci -q commit firewall

# 5) 重载服务
/etc/init.d/dpdk restart >/dev/null 2>&1 || true
sleep 2
/etc/init.d/network reload >/dev/null 2>&1 || true

exit 0
