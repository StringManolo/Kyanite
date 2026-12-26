# 版本发布

Kyanite 通过 GitHub Releases 发布各架构的 rootfs 压缩包。

## 版本标签

发布标签格式为 `vX.Y.Z`：

```sh
git tag -a v0.1.0 -m "Kyanite 0.1.0"
git push origin v0.1.0
```

推送此类标签会触发发布流程。其他格式不参与自动更新。

## 发布文件

每个架构包含：

- `kyanite-rootfs-<arch>.tar.xz`
- `kyanite-rootfs-<arch>.tar.xz.sha256`
- `kyanite-rootfs-<arch>.tar.xz.sha256.sig`

`.sig` 是 `.sha256` 文件的 Ed25519 签名。

## 签名密钥

公钥位于：

```text
rootfs-overlay/etc/kpkg/kyanite-release.pub
```

私钥保存在 GitHub 仓库机密中：

```text
KYANITE_SIGNING_KEY
```

切勿提交或公开私钥。

用户如何验证见[验证发布文件](../../SECURITY.zh-CN.md#验证发布文件)。

## Changelog

如果某次发布需要普通文件更新之外的操作（例如替换预装软件包），请在以下文件中为新版本添加一节：

```text
rootfs-overlay/usr/kyanite/CHANGELOG
```

其中描述更新程序在这些过渡中可执行的操作。

## 开发版

非发布标签的提交用 `git describe` 标识：

```text
v0.1.0-3-g1a2b3c4
```

开发版不参与自动更新，更新程序只考虑 `vX.Y.Z` 标签。

## x86_64 镜像

由手动工作流 `build-image.yml` 基于最新发布的 x86_64 rootfs 构建，发布在 [`qemuTest` 发布页](https://github.com/StringManolo/Kyanite/releases/tag/qemuTest)；`dev/realease-virt-and-hw-images-on-tag.sh` 用于触发构建。

## Android 应用

应用有独立的仓库和发布流程：

- [KyaniteAndroid Releases](https://github.com/StringManolo/KyaniteAndroid/releases)
- [下载最新 APK](https://github.com/StringManolo/KyaniteAndroid/releases/latest/download/Kyanite.apk)
