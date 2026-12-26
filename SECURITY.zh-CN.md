# 安全政策

其他语言：[English](SECURITY.md) · [Español](SECURITY.es.md) · [Русский](SECURITY.ru.md)。如译文与英文版不一致，以英文版为准。

## 适用范围

本文档涵盖本仓库开发的组件（`kyanite-init`、`kpkg`、x86_64 镜像的启动和安装脚本、rootfs 与镜像的构建流程），以及 Kyanite 集成第三方组件的方式。上游项目（Brush、uutils coreutils、glibc、Alpine 内核和固件、Debian 软件包）的漏洞请报告给相应项目；如果 Kyanite 包含受影响的版本，也请告诉我们。

## 报告漏洞

请**不要**为安全问题创建公开 issue。

请使用 GitHub 的私密报告：进入仓库的 **Security** 标签页，选择 **Report a vulnerability**。请提供：

- 问题描述及其影响
- 复现步骤或概念验证
- 受影响的版本、架构和环境（例如 Android 上的 proot，或虚拟机中的 x86_64 可启动镜像）

这是唯一的报告渠道，不承诺响应或修复时间。

## 安全目标

- init、包管理器、Shell 和核心工具使用内存安全的 Rust 实现，缩小基础系统的攻击面。
- 保持基础系统精简，便于审计。
- 谨慎安装软件包：校验下载内容、限制解压行为、安装时不执行任意代码。
- 对进入系统的一切进行认证：软件源元数据（OpenPGP）和基础系统更新（Ed25519）。

## 安全审计

整个代码仓库已使用 Claude Opus 5.5 和 ChatGPT 6.1（Terra 与 Sol）在高推理强度下完成审计，发现的漏洞均已修复。本次审计由 AI 辅助完成。

## 威胁模型

Kyanite 运行在两类环境中，安全特性差别很大。

**在 `proot`（如 Termux）或容器中运行 rootfs。**需要注意：

- `proot` 是基于 `ptrace` 的兼容层，不是安全边界。Kyanite 不会在 rootfs 与宿主用户的其他数据之间增加隔离。
- rootfs 内的“root”用户不是宿主上的真正 root。
- Kyanite 的防护着眼于安装内容的完整性，以及减少基础系统中的内存安全缺陷。

**x86_64 可启动镜像（虚拟机和真机）。**Kyanite 运行自己的内核，但镜像尚未加固：

- 包含 KyaniteAuth 的镜像从 `login` 开始，普通用户可以使用 `sudo`。尚无普通用户的 Live 系统会自动以 `root` 进入，因此能接触控制台的人拥有完全控制权。
- 不支持 Secure Boot：引导程序和内核未签名。
- 内核、initramfs、内核模块和固件来自 Alpine，不在 `kpkg` 管理的文件之内。
- 磁盘未加密。
- Wi-Fi（硬件镜像）：`wpa_supplicant` 以 root 运行，没有沙箱。它来自 Alpine，带有自己的库，`kpkg upgrade` 不会更新它。已保存网络位于 `/etc/kyanite/wifi.conf`（仅 root 可读），密码以明文存放在未加密的磁盘上。系统会自动连接已保存网络，因此冒用同名的接入点可能吸引连接。

使用 Rust 能消除整类内存安全缺陷，但并不代表程序没有漏洞：逻辑错误、`unsafe` 代码块和依赖项依然重要。

## kpkg 的防护措施

软件包索引：

- 用 rootfs 中的 Debian 归档密钥环对 `InRelease` 做 OpenPGP 校验。校验失败即拒绝：没有密钥环或签名无效时，不使用镜像源的任何内容。只解析签名过的文本，从不解析原始文件。
- 签名的 `Release` 必须与请求的版本代号一致、未过期（`Valid-Until`），且不早于上次接受的版本（防重放和回滚）。
- `Packages.xz` 按签名 release 中的大小和哈希校验；解压有限制，恶意索引无法耗尽内存或磁盘。
- 索引中的包名、版本、文件名和哈希在使用前都经过验证。文件必须位于 `pool/` 下且不得包含 `..`。
- 对稳定版本，`<codename>-security` 是必需的：如无法获取并校验，`kpkg update` 会失败，而不是悄悄丢掉安全更新（`--no-security` 可明确停用）。取 `stable`、`stable-updates` 和 `stable-security` 中的最高版本。
- OpenPGP 校验器是一个小型专用实现（RSA 密钥及 SHA-256/384/512 签名，即 Debian 所用）；RSA 运算本身由 `rsa` crate 完成。

软件包下载：

- 每个 `.deb` 以流方式下载并限制大小（以签名索引声明为准），写入临时文件，SHA256 与索引一致后才移入缓存。不一致时中止操作并发出安全警告。

解压：

- 路径经过规范化且必须位于目标根目录内；检查符号链接解析，防止现有链接把写入引到根目录之外。
- 拒绝目标超出根目录的符号链接。
- 按条目和按软件包限制大小，防范解压炸弹。
- 从不设置 setuid、setgid 和 sticky 位。
- 文件先解压到临时位置，再以原子重命名提交。
- 不加 `--force` 时，不覆盖属于其他软件包或无归属的文件。

运行：

- 不执行任何维护脚本（`preinst`、`postinst`、`prerm`、`postrm`）。
- `flock()` 锁防止并发运行的 `kpkg` 损坏数据库；`kpkg` 崩溃或被终止时内核会释放它。
- 软件包不能写入钩子目录（`/usr/share/kpkg/hooks`、`/etc/kpkg/hooks.d`）和软件包数据库（`/var/lib/kpkg`）。
- `kpkg audit` 将每个已安装文件与安装时记录的 SHA256 比对，报告被修改（`M`）或删除（`D`）的文件。

钩子：

- 软件包的专门配置由声明式钩子完成，从不运行软件包脚本。钩子只能使用一组封闭的操作，且限于目标根目录内（路径规范化、检查链接目标；不允许 setuid/setgid/sticky；从不删除目录）。钩子目录与其他 root 所有的配置同等受信任。

内核更新（x86_64 可启动镜像）：

- 内核清单用 Kyanite 发布密钥签名并首先校验；随后内核包按签名的 SHA256 核对，并用与软件包相同的受限解压方式解开。
- 只安装更新的内核。旧内核保留，并有自己的 GRUB 菜单项。

基础系统更新：

- `kpkg update` 只针对 `vX.Y.Z` 标签提供更新；开发版从不更新。
- 发布版校验和用 Ed25519 签名；`kpkg` 先用 `/etc/kpkg/kyanite-release.pub` 中的密钥验证签名（多个密钥便于轮换），再验证压缩包的 SHA256，然后才解压。拒绝降级。
- 压缩包用与软件包相同的受限方式解压到同一文件系统上的暂存目录，每个文件在替换目标前再按清单核对。
- 文件以原子方式替换，版本标记最后写入，中断的更新会在下次 `kpkg upgrade` 时继续。你修改过的文件不会被覆盖（新版本另存为 `<文件>.kyanite-new`），属于 `kpkg` 软件包的文件会跳过。

## 构建流程与镜像

rootfs（`build-rootfs.yml`）：

- GitHub Actions 固定到提交 SHA，由 Dependabot 提出更新。
- 只有 `vX.Y.Z` 发布标签才生成校验和的 Ed25519 签名。其他构建的压缩包既不签名，也不能用于更新。

可启动镜像（`build-image.yml`，手动触发）：

- 基于最新发布的 x86_64 rootfs 构建，而非当前提交。流程检查其 `.sha256`，但不验证 Ed25519 签名；缺少 `.sha256` 时只打印警告并继续。
- 内核、initramfs、模块和固件用 Alpine 的 `apk` 安装，由它用 Alpine 签名密钥校验。Kyanite 不锁定也不审查这些软件包。
- 发布的镜像文件（`.img`、`.vdi`、`.vmdk`、`.iso`）目前没有自己的校验和或签名。

## `kvi` 的 AI 补全

rootfs 将 `kvi` 配置为使用本项目运行的补全服务（`kvi-ai.netlify.app`），以及由 `.bashrc` 导出的免费公共密钥。自动建议默认关闭（`ai_auto=off`）。当你请求补全或开启建议时，正在编辑的文件中的文本会发送到该服务。如需换用其他提供商，请编辑 `~/.kvi/config`。

## 已知不足

以下是记录在路线图中的已知缺口。

| 不足 | 影响 | 状态 |
|---|---|---|
| 不支持 Secure Boot | 引导程序和内核未签名，启动链无法防篡改 | 未解决 |
| 可启动镜像的磁盘未加密 | 能物理接触磁盘的人可读取内容 | 未解决 |
| `wpa_supplicant` 及其库（musl、OpenSSL）来自 Alpine，`kpkg upgrade` 不更新 | Wi-Fi 相关安全修复需要新镜像 | 未解决 |
| Wi-Fi 密码明文存于 `/etc/kyanite/wifi.conf`（仅 root 可读） | 能访问磁盘的人可读取（磁盘未加密） | 未解决 |
| 自动连接已保存网络，包括开放网络 | 同名的恶意接入点可能吸引连接 | 有意设计 |
| 发布的镜像没有校验和或签名 | 无法认证下载的镜像 | 未解决 |
| `build-image.yml` 只验证 rootfs 的 SHA256，缺失时仅警告 | 被篡改的 rootfs 可能进入镜像 | 未解决 |
| `--mirror` 接受 `http://` 地址 | 元数据有签名，网络攻击者无法伪造软件包，但能看到你下载什么并扣留更新（过时索引只能靠 `Valid-Until` 和日期检查发现）。建议用 HTTPS | 未解决 |
| 不检查密钥过期与吊销 | 泄露或停用的 Debian 密钥仍受信任，直到 rootfs 中的密钥环更新 | 未解决 |
| 基础更新签名密钥存于 GitHub Actions 机密 | 攻陷仓库工作流或机密的人可签署恶意版本 | 未解决 |
| 首次安装信任下载的 rootfs | `/etc/kpkg/kyanite-release.pub` 和 Debian 密钥环是 rootfs 的一部分，首次下载依靠 HTTPS 和 `.sha256`/`.sig` 文件 | 有意设计 |
| 基础更新没有自动回滚 | 更新可重复、可续传，但有问题的版本只能靠新版本修复 | 未解决 |
| 只有带钩子的软件包会被配置 | 其他需要设置的软件包可能未配置 | 未解决 |
| 不执行维护脚本 | 本身不是漏洞，但软件包可能未配置 | 有意设计 |
| 信任 `/etc/kpkg/assume-installed` | 能写该文件的人可让 `kpkg` 跳过依赖 | 有意设计 |
| 预装组件（静态链接的 musl 二进制、`libc6`、`kvi` 等）不随 `kpkg upgrade` 更新 | 修复需要新的签名 rootfs 版本 | 已缓解（基础更新），但须发布版本 |

## 支持的版本

Kyanite 尚未到 1.0。安全修复应用于 `main` 分支并随下一版本发布；旧版本不打补丁。

## 验证发布文件

每个发布的 rootfs 压缩包都有对应的 `.sha256` 文件及该文件的 Ed25519 签名：

```sh
sha256sum -c kyanite-rootfs-<arch>.tar.xz.sha256

# 用 rootfs-overlay/etc/kpkg/kyanite-release.pub 中的公钥验证签名
PUBHEX=<64 个十六进制字符的公钥>
printf '302a300506032b6570032100%s' "$PUBHEX" | xxd -r -p > release.pub.der
openssl pkeyutl -verify -pubin -inkey release.pub.der -keyform DER -rawin \
  -in kyanite-rootfs-<arch>.tar.xz.sha256 -sigfile kyanite-rootfs-<arch>.tar.xz.sha256.sig
```

`.sha256` 用于发现损坏，签名用于认证来源。`kpkg upgrade` 在应用基础更新前会自动完成这两项检查。

可启动镜像文件尚未签名（见上文已知不足）。
