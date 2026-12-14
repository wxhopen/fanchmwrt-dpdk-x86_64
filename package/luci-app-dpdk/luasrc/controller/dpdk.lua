-- FanchmWrt LuCI controller for DPDK
module("luci.controller.dpdk", package.seeall)

function index()
	entry({"admin", "network", "dpdk"}, template("dpdk/ports"), _("DPDK"), 70).dependent = false
	entry({"admin", "network", "dpdk", "status"}, template("dpdk/status"), _("状态"), 10).leaf = true
	entry({"admin", "network", "dpdk", "config"}, cbi("dpdk"), _("设置"), 20).leaf = true
	entry({"admin", "network", "dpdk", "bind"}, call("action_bind")).leaf = true
	entry({"admin", "network", "dpdk", "unbind"}, call("action_unbind")).leaf = true
	entry({"admin", "network", "dpdk", "save"}, call("action_save")).leaf = true
end

-- 严格校验 PCI 地址格式，防止命令注入
local function valid_pci(s)
	return s ~= nil and s:match("^%x%x%x%x:%x%x:%x%x%.%x$") ~= nil
end

function action_bind()
	local pci = luci.http.formvalue("pci")
	if valid_pci(pci) then
		luci.sys.call("/usr/libexec/dpdk-bind.sh bind " .. pci .. " >/dev/null 2>&1")
	end
	luci.http.redirect(luci.dispatcher.build_url("admin", "network", "dpdk"))
end

function action_unbind()
	local pci = luci.http.formvalue("pci")
	if valid_pci(pci) then
		luci.sys.call("/usr/libexec/dpdk-bind.sh unbind " .. pci .. " >/dev/null 2>&1")
	end
	luci.http.redirect(luci.dispatcher.build_url("admin", "network", "dpdk"))
end

function action_save()
	local binds = luci.http.formvaluetable("bind")
	local uci = luci.model.uci.cursor()
	uci:set("dpdk", "global", "bind_ports", table.concat(binds, " "))
	uci:commit("dpdk")
	luci.http.redirect(luci.dispatcher.build_url("admin", "network", "dpdk"))
end
