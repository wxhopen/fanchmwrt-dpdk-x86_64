-- FanchmWrt LuCI CBI model for DPDK 设置 (/etc/config/dpdk)
m = Map("dpdk", translate("DPDK 设置"),
	translate("配置 DPDK 大页与运行应用。端口绑定请到“端口绑定”页操作。"))

s = m:section(NamedSection, "global", "dpdk", translate("全局设置"))

en = s:option(Flag, "enabled", translate("开机启用"),
	translate("开机时自动分配大页、绑定端口并启动应用"))
en.rmempty = false

o = s:option(Value, "hugepages", translate("2MB 大页数量"))
o.datatype = "uinteger"
o.default = "512"
o.rmempty = false

o = s:option(ListValue, "app", translate("DPDK 应用"))
o:value("none", translate("仅绑定端口"))
o:value("l2fwd", "l2fwd")
o:value("testpmd", "testpmd")
o.default = "none"

o = s:option(Value, "testpmd_args", translate("testpmd 附加参数"))
o.rmempty = true

return m
