#!/usr/bin/env bash
# 编译前环境检查：快速失败并给出明确提示（避免跑了几小时才发现缺依赖）
set -euo pipefail

fail() { echo "[preflight] FAIL: $*" >&2; exit 1; }
warn() { echo "[preflight] WARN: $*" >&2; }
ok()   { echo "[preflight] OK:   $*"; }

# 必备工具
for t in git make gcc g++ python3; do
	command -v "$t" >/dev/null 2>&1 || fail "缺少 $t，请先运行 scripts/setup-host.sh"
done
ok "git/make/gcc/g++/python3"

# DPDK 编译需要 pyelftools
python3 -c 'import elftools' >/dev/null 2>&1 || \
	fail "缺少 python3-pyelftools（sudo apt install python3-pyelftools）"
ok "python3 pyelftools"

# 磁盘空间（源码 + 编译约需 40GB）
if command -v df >/dev/null 2>&1; then
	FREE_KB=$(df -Pk . 2>/dev/null | awk 'NR==2{print $4}')
	if [ -n "$FREE_KB" ] && [ "$FREE_KB" -gt 0 ] 2>/dev/null; then
		FREE_GB=$(( FREE_KB / 1024 / 1024 ))
		if [ "$FREE_GB" -lt 40 ]; then
			warn "磁盘可用空间约 ${FREE_GB}GB（建议 >= 40GB）"
		else
			ok "磁盘可用空间约 ${FREE_GB}GB"
		fi
	fi
fi

# 内存（不足时可加 swap）
if command -v free >/dev/null 2>&1; then
	MEM_GB=$(free -g 2>/dev/null | awk '/^Mem:/{print $2}')
	[ -n "$MEM_GB" ] && [ "$MEM_GB" -lt 8 ] 2>/dev/null && \
		warn "内存约 ${MEM_GB}GB（建议 >= 8GB，可加 swap）"
	[ -n "$MEM_GB" ] && [ "$MEM_GB" -ge 8 ] 2>/dev/null && ok "内存约 ${MEM_GB}GB"
fi

NCPU=$(nproc 2>/dev/null || echo 1)
ok "CPU 核心数 ${NCPU}"

echo "[preflight] 通过。开始编译：make build"
exit 0
