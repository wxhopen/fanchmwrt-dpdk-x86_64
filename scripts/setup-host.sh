#!/usr/bin/env bash
# 安装宿主机编译依赖（Ubuntu / Debian）
set -euo pipefail

if [ "$(id -u)" -ne 0 ]; then
	SUDO="sudo"
else
	SUDO=""
fi

echo ">> apt-get update"
$SUDO apt-get update

echo ">> apt-get install build dependencies"
$SUDO apt-get install -y --no-install-recommends \
	build-essential clang flex bison g++ gawk \
	gcc-multilib g++-multilib gettext git libncurses-dev libssl-dev \
	python3 python3-setuptools python3-dev python3-pyelftools rsync subversion swig unzip \
	zlib1g-dev file wget xz-utils squashfs-tools util-linux time

echo ">> done. 可用 make build 开始编译。"
