-- FanchmWrt LuCI controller for DPDK
module("luci.controller.dpdk", package.seeall)

function index()
	entry({"admin", "network", "dpdk"}, cbi("dpdk"), _("DPDK"), 70).dependent = false
	entry({"admin", "network", "dpdk", "status"}, template("dpdk/status"), _("状态"), 10).leaf = true
end
