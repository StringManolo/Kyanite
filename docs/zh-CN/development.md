# 开发指南

介绍 Kyanite 的源码结构和构建流程。确切的命令和依赖版本以 GitHub Actions 工作流为准。

## 构建流程

定义在：

```text
.github/workflows/build-rootfs.yml
```

构建目标：

- `aarch64-unknown-linux-musl`
- `x86_64-unknown-linux-musl`
- `armv7-unknown-linux-musleabihf`

大致步骤：

1. 用 `git describe --tags --always` 计算版本号。
2. 用 Cargo 构建 Kyanite init 和 `kpkg`。
3. 为 musl 目标构建 Brush 和 uutils coreutils。
4. 获取并测试 Debian 密钥环。
5. 组装 rootfs，加入最新的 `uutils-extra`。
6. 加入 [KyaniteAuth](https://github.com/StringManolo/KyaniteAuth)（固定版本，校验签名和校验和）和 glibc（`tools/`）。
7. 覆盖 `rootfs-overlay/`。
8. 预先生成缺失命令提示（`tools/generate-command-hints.sh`）。
9. 生成基础系统清单。
10. 打包并计算 SHA256。
11. 正式发布版对校验和签名。

在推送到 `main`、打 `vX.Y.Z` 标签和手动触发时运行。

## 本地构建要求

- Rust 工具链
- 所需的 Rust musl 目标
- `musl-tools`
- 交叉编译 aarch64 需要 `gcc-aarch64-linux-gnu`
- 交叉编译 armv7 需要 `gcc-arm-linux-gnueabihf`

其他依赖请查看工作流。

## rootfs 覆盖层

`rootfs-overlay/` 中的内容会复制进生成的 rootfs，包括配置和 Shell 环境文件。

修改时请检查路径、权限，以及对基础清单和更新机制的影响。

## 测试改动

请使用一次性的 rootfs。

改动包管理器时，测试安装、升级、卸载、修复、配置和审计。改动基础系统更新时，未修改和用户修改过的文件都要测试。

## GitHub Actions

Actions 固定到提交 SHA（可借助 `dev/pin-actions.py`），由 Dependabot 提出更新。

## 版本标识

构建使用 `git describe --tags --always`。发布标签之后的提交可能标为 `v0.1.0-3-g1a2b3c4`；没有标签时版本号可能是提交哈希。

只有 `vX.Y.Z` 标签参与自动更新。

## 相关文档

- [架构说明](architecture.md)
- [包管理器](kpkg.md)
- [软件包钩子](package-hooks.md)
- [版本发布](releases.md)
- [路线图](roadmap.md)
