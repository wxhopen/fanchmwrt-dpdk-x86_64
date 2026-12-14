# 用 GitHub Actions 云端编译（无需本机 Linux）

这是**最省事**的方式：在 GitHub 云端编译，直接下载 `IMG.GZ`。

## 1. 把工程推到 GitHub

```bash
# 在工程根目录初始化并推送（替换成你的账号/仓库名）
git init
git add .
git commit -m "FanchmWrt x DPDK x86/64 build kit"
git branch -M main
git remote add origin https://github.com/<你的账号>/fanchmwrt-dpdk.git
git push -u origin main
```

## 2. 触发编译

1. 打开你的 GitHub 仓库 → **Actions** 页；
2. 左侧选择 **“Build x86_64 DPDK firmware”**；
3. 点 **Run workflow** → 可改默认密码 → **Run workflow**。

## 3. 下载固件

编译完成后（约 2-4 小时，受 GitHub 免费额度限制），进入该次运行，
在 **Artifacts** 里下载 `fanchmwrt-dpdk-x86_64-img.gz`。

## 说明

- 免费 runner 磁盘约 14GB，工作流已用 `free-disk-space` 清理到足够空间；
- Artifact 默认保留 7 天，请及时下载；
- 如需长期保存，可把 `upload-artifact` 换成 `softprops/action-gh-release`
  发布到 Release。

## 打 tag 自动发布到 Release

工程里已内置 `.github/workflows/release.yml`：当你推送 `v*` 标签时，
会自动编译并把 `output/*.img.gz` 作为附件发布到 GitHub Release，得到稳定下载链接：

```bash
git tag v1.0.0
git push origin v1.0.0
```

到仓库 **Releases** 页即可看到带附件的发布。
