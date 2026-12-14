# FanchmWrt × DPDK 编译环境（Ubuntu 22.04）
FROM ubuntu:22.04

ENV DEBIAN_FRONTEND=noninteractive
ENV TZ=Asia/Shanghai

# 编译依赖
RUN apt-get update && apt-get install -y --no-install-recommends \
	build-essential clang flex bison g++ gawk \
	gcc-multilib g++-multilib gettext git libncurses-dev libssl-dev \
	python3 python3-setuptools python3-dev python3-pyelftools rsync subversion swig unzip \
	zlib1g-dev file wget xz-utils squashfs-tools util-linux time tzdata \
	&& rm -rf /var/lib/apt/lists/*

WORKDIR /work
COPY . /work

ENV JOBS=${JOBS:-4}

CMD ["bash", "scripts/build.sh"]
