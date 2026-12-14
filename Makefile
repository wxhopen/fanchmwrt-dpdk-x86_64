SHELL := /bin/bash
.ONESHELL:
ROOT := $(CURDIR)
OUT := $(ROOT)/output
LOG := $(ROOT)/logs

.PHONY: deps preflight build verify clean docker docker-run ci-check help

help:
	@echo "FanchmWrt x DPDK x86/64 build kit"
	@echo ""
	@echo "  make deps       安装宿主机编译依赖 (Ubuntu/Debian, 需 root)"
	@echo "  make preflight  编译前环境检查"
	@echo "  make build      克隆源码 -> 应用定制 -> 编译 -> 校验 (生成 IMG.GZ)"
	@echo "  make verify     仅校验 output/ 下已编译的镜像"
	@echo "  make docker     构建 Docker 镜像"
	@echo "  make docker-run 用 Docker 编译并输出到 output/"
	@echo "  make clean      删除源码树与产物 (保留脚本与配置)"
	@echo ""
	@echo "环境变量:"
	@echo "  FANCHMWRT_REF   源码分支 (默认 fanchmwrt-25.12.6)"
	@echo "  ROOT_PASSWORD   默认 root 密码 (默认 password)"
	@echo "  JOBS            并行编译线程 (默认 nproc)"

deps:
	bash scripts/setup-host.sh

preflight:
	bash scripts/preflight.sh

build: preflight
	bash scripts/build.sh

verify:
	bash scripts/verify-image.sh

docker:
	docker build -t fanchmwrt-dpdk:latest .

docker-run: docker
	mkdir -p $(OUT)
	docker run --rm -v "$(OUT)":/work/output -e ROOT_PASSWORD="$(ROOT_PASSWORD)" fanchmwrt-dpdk:latest

ci-check:
	bash -n scripts/*.sh && echo "bash syntax OK"

clean:
	rm -rf $(ROOT)/src $(ROOT)/output $(ROOT)/logs
	@echo "已清理 src/ output/ logs/"
