# 用 Docker 编译

不需要在本机安装任何编译依赖，只需 Docker。

## 1. 构建并运行

```bash
# 在工程根目录
docker build -t fanchmwrt-dpdk .
mkdir -p output
docker run --rm -v "$PWD/output":/work/output fanchmwrt-dpdk
```

或直接用封装脚本：

```bash
bash scripts/run-in-docker.sh
```

## 2. 产物

```bash
output/openwrt-x86-64-generic-squashfs-combined-efi.img.gz
```

## 3. 调优

- 编译线程：`docker run -e JOBS=8 ...`（默认 4）
- 默认密码：`-e ROOT_PASSWORD=你的密码`
- 源码分支：`-e FANCHMWRT_REF=fanchmwrt-25.12.6`

> 注意：Docker 构建会下载大量源码，首次构建需要较好的网络。
> 若公司/学校网络受限，优先用 GitHub Actions（见 04）。
