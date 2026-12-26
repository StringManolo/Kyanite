# 浏览器演示版（UnkernelKyanite）

一个功能非常有限的 Kyanite 演示版，在浏览器中运行，无需安装。[立即试用](https://unkernel-kyanite.netlify.app)。

## 工作原理

浏览器运行一个编译为 WebAssembly 的真实 Linux 内核（[UnkernelKyanite](https://github.com/StringManolo/UnkernelKyanite)），配有基于最新发布版构建的 AArch64 Kyanite rootfs。网络流量经 WebSocket 发送到 Cloudflare Worker，由它建立 TCP 连接。

## 与 Kyanite 的区别

- 唯一的用户是 `root`。
- init 系统是 BusyBox，而不是 `kyanite-init`；Shell 仍是 Brush。
- 不要指望文件会被保留：重要内容请导出。

## 网络限制

- 仅支持 TCP：没有 UDP，也就没有 HTTP/3。
- 端口 80、443、8080 和 8443。
- 私有地址和 Cloudflare 的 IP 地址被屏蔽。
- 每个标签页：48 个连接、512 MB、一小时。
- 每个 IP 每天（UTC）：300 MB、60 次会话。

## 隐私

所有流量都经过中继。它不是 VPN。请使用 HTTPS，不要在演示版中输入机密信息。

## 更多信息

- [如何构建镜像](https://github.com/StringManolo/UnkernelKyanite/blob/main/guest/distro/kyanite/README.md)
- [Cloudflare Workers 限制](https://developers.cloudflare.com/workers/platform/limits/)
