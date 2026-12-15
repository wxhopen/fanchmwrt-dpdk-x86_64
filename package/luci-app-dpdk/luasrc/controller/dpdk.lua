-- FanchmWrt LuCI controller for DPDK
module("luci.controller.dpdk", package.seeall)

function index()
	entry({"admin", "network", "dpdk"}, template("dpdk/ports"), _("DPDK"), 70).dependent = false
	entry({"admin", "network", "dpdk", "status"}, template("dpdk/status"), _("状态"), 10).leaf = true
	entry({"admin", "network", "dpdk", "config"}, cbi("dpdk"), _("设置"), 20).leaf = true
	entry({"admin", "network", "dpdk", "save"}, call("action_save")).leaf = true
end

-- 严格校验 PCI 地址格式，防止命令注入
local function valid_pci(s)
	return s ~= nil and s:match("^%x%x%x%x:%x%x:%x%x%.%x$") ~= nil
end

-- 收集当前所有网卡的 PCI 列表，顺序与 ports.htm 一致（先 ETH 组再 XE 组，各自按 PCI 排序）
local function list_pcis()
	local eth, xe = {}, {}
	for line in luci.sys.exec("/usr/libexec/dpdk-bind.sh list 2>/dev/null"):gmatch("[^\r\n]+") do
		local pci, ptype = line:match("^%S+%s+(%S+)%s+%S+%s+%S+%s+%S+%s+%S+%s+%S+%s+(%S+)$")
		if pci then
			if ptype == "xe" then xe[#xe + 1] = pci else eth[#eth + 1] = pci end
		end
	end
	table.sort(eth)
	table.sort(xe)
	for _, p in ipairs(xe) do eth[#eth + 1] = p end
	return eth
end

function action_save()
	local uci = luci.model.uci.cursor()

	-- 删除旧 port 段
	local del = {}
	uci:foreach("dpdk", "port", function(s) del[#del + 1] = s[".name"] end)
	for _, n in ipairs(del) do uci:delete("dpdk", n) end

	-- 写入新的 port 段
	local pcis = list_pcis()
	for i, pci in ipairs(pcis) do
		if valid_pci(pci) then
			local mode = luci.http.formvalue("mode_" .. i) or "none"
			local s = uci:add("dpdk", "port")
			uci:set("dpdk", s, "pci", pci)
			uci:set("dpdk", s, "mode", mode)
			if mode == "static" then
				uci:set("dpdk", s, "ipaddr", luci.http.formvalue("ipaddr_" .. i) or "")
				uci:set("dpdk", s, "netmask", luci.http.formvalue("netmask_" .. i) or "255.255.255.0")
				uci:set("dpdk", s, "gateway", luci.http.formvalue("gateway_" .. i) or "")
				uci:set("dpdk", s, "dns", luci.http.formvalue("dns_" .. i) or "")
			elseif mode == "pppoe" then
				uci:set("dpdk", s, "username", luci.http.formvalue("username_" .. i) or "")
				uci:set("dpdk", s, "password", luci.http.formvalue("password_" .. i) or "")
			end
		end
	end
	uci:commit("dpdk")

	-- 应用：生成 network/防火墙/DPDK 绑定并重载
	luci.sys.call("/usr/libexec/dpdk-apply.sh >/dev/null 2>&1")

	luci.http.redirect(luci.dispatcher.build_url("admin", "network", "dpdk"))
end
