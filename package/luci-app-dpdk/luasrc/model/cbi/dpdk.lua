-- FanchmWrt LuCI CBI model for DPDK (/etc/config/dpdk)
m = Map("dpdk", translate("DPDK"),
	translate("配置 DPDK 端口绑定。管理口 ETH0 切勿绑定，否则会断网。"))

s = m:section(NamedSection, "global", "dpdk", translate("全局设置"))

en = s:option(Flag, "enabled", translate("开机启用"),
	translate("开机时自动分配大页、绑定端口并启动应用"))
en.rmempty = false

o = s:option(Value, "hugepages", translate("2MB 大页数量"))
o.datatype = "uinteger"
o.default = "512"
o.rmempty = false

o = s:option(Value, "bind_ports", translate("绑定端口 (PCI 地址)"),
	translate("空格分隔，例如：0000:02:00.0 0000:03:00.0。留空表示不绑定。"))
o.rmempty = true

o = s:option(ListValue, "app", translate("DPDK 应用"))
o:value("none", translate("仅绑定端口"))
o:value("l2fwd", "l2fwd")
o:value("testpmd", "testpmd")
o.default = "none"

o = s:option(Value, "testpmd_args", translate("testpmd 附加参数"))
o.rmempty = true

return m
