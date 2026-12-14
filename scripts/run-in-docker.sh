#!/usr/bin/env bash
# 用 Docker 一键编译（需已安装 Docker）
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

docker build -t fanchmwrt-dpdk:latest "$ROOT"
mkdir -p "$ROOT/output"
docker run --rm \
	-v "$ROOT/output":/work/output \
	-e ROOT_PASSWORD="${ROOT_PASSWORD:-password}" \
	fanchmwrt-dpdk:latest

echo "产物在：$ROOT/output/"
