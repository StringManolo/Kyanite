# UnkernelKyanite

UnkernelKyanite 可以在网页浏览器中运行 Kyanite。用户无需在主机上安装传统 Linux 系统，就能通过浏览器使用 Kyanite 环境。但这并不等同于原生安装：浏览器、WebAssembly/runtime 层以及网络中继都会带来额外限制。

## 工作原理

从整体上看，该环境由以下部分组成：

1. **浏览器**：下载并运行 Web 应用，同时承载 Kyanite 运行环境。
2. **Kyanite 环境**：运行在浏览器的执行环境中（例如，在相应构建使用 WebAssembly 时通过 WebAssembly 运行）。
3. **Wisp 连接**：通过 WebSocket 将浏览器发出的受支持网络数据流传输到中继服务。
4. **Cloudflare Worker**：与目标服务器建立出站 TCP 连接，并转发其数据。

浏览器端运行时、文件系统实现和数据持久化行为，取决于 UnkernelKyanite 前端的具体构建。不要将浏览器存储视为永久磁盘，也不要认为浏览器中的程序拥有与普通 Linux 主机相同的权限。

## 互联网连接

Wisp 中继提供**出站 TCP** 连接。浏览器通过 WebSocket 连接 Worker；Worker 再与目标地址建立 TCP 连接。

当前中继有意设置了以下限制：

- 只有列在 `ALLOWED_ORIGINS` 中的来源可以使用中继。
- `ALLOWED_PORTS` 只允许目标端口 `80`、`443`、`8080` 和 `8443`。
- 私有地址、loopback 地址以及其他未获允许的目标都会被阻止。
- 不支持 UDP。
- 每个浏览器标签页的限制：48 条数据流、传输 512 MB、最长一小时（`MAX_STREAMS`、`MAX_SESSION_MB`、`MAX_SESSION_SECONDS`）。
- 每个客户端 IP 的每日限制：300 MB 和 60 个会话，按 UTC 日期统计（`IP_DAILY_MB`、`IP_DAILY_SESSIONS`）。中继使用 Durable Object 进行统计。
- 超过中继限制时，WebSocket 会被关闭，页面会提示当前会话属于 **DEMO**。

这些是本项目配置的应用层限制，与 Cloudflare 平台本身的配额相互独立。

### 托管在 Cloudflare 上的目标服务

Cloudflare Workers 的出站 TCP Socket API 会阻止连接到 Cloudflare IP 地址段。这是平台的安全限制，并非 Kyanite 的 DNS 设置。

因此，如果目标域名解析到被阻止的 Cloudflare 地址，就可能无法通过此中继访问。使用 Cloudflare 代理的服务通常会受到影响，但不能据此断言所有使用 Cloudflare 的域名在任何情况下都会失败：实际目标 IP 和连接路径都会影响结果。某些服务也可能提供不经过 Cloudflare 的端点。

不得利用此中继绕过 Cloudflare 的网络限制。如果平台阻止了某个目标，请使用托管在被阻止地址段之外的合法服务端点，或改用其他网络路径。

### 仅支持 TCP 带来的影响

由于中继不提供 UDP：

- 基于 UDP 的应用和协议无法通过此连接工作。
- QUIC 和 HTTP/3 无法以 QUIC/UDP 的方式通过此中继传输。如果目标服务器支持基于 TCP 的协议，应用可能会回退到 HTTP/2 或 HTTP/1.1。
- 必须使用 UDP（而不仅仅是可选支持 UDP）的应用不兼容。
- 当目标地址、端口、来源策略以及 Cloudflare 网络限制均允许时，基于 TCP 的 HTTP 和 HTTPS 可以正常工作。

Cloudflare 还说明，出站 TCP 端口 25 会被阻止。本项目当前允许的端口列表本身也不包含该端口。

## 限制

这里存在多个相互独立的限制层。不要将某一层的限制误认为另一层的限制。

### 项目自身的 Wisp 限制

| 限制项 | 项目当前设置 |
| --- | ---: |
| 每个标签页的数据流数量 | 48 |
| 每个标签页传输的数据量 | 512 MB |
| 会话时长 | 1 小时 |
| 每个客户端 IP 每个 UTC 日传输的数据量 | 300 MB |
| 每个客户端 IP 每个 UTC 日的会话数 | 60 |
| 目标端口 | 80、443、8080、8443 |
| 传输协议 | 仅 TCP |

以上数值来自 `wisp-worker/README.md` 及其中列出的配置变量。如果 Worker 配置发生变化，也应同步更新此表。

### Cloudflare Workers Free

Cloudflare 会不时调整产品限制。以下数据是在更新本文档时查阅到的 Workers Free 已公布限制；在实际部署前，请查看官方限制页面确认。

| 资源 | 已公布的 Free 限制 | 对本项目的含义 |
| --- | ---: | --- |
| Worker 请求数 | 每天 100,000 次 | 建立 WebSocket 连接会计为一次请求。按照 Workers 的计费规则，经 Worker 转发的 WebSocket 消息不会逐条计为 Worker 请求。 |
| CPU 时间 | 每次调用 10 ms | CPU 执行时间受到限制；等待网络 I/O 不计入 CPU 时间。 |
| 内存 | 128 MB | 每个 Worker isolate 都有固定的内存预算。 |
| 同时建立的出站连接 | 每次请求 6 个 | 这是平台对每次 Worker 请求/调用的限制，不等同于项目设置的每个标签页 48 条数据流。 |
| 子请求 | 每次请求 50 个 | 适用于 Worker 子请求，与出站 TCP Socket 不同。 |
| Worker 脚本大小 | 64 MiB | 部署时的脚本大小限制。 |

Cloudflare Free 区域当前的请求正文大小限制为 100 MB，但这是 HTTP 请求正文的限制。它**并不**意味着 Wisp TCP 数据流或浏览器文件的大小上限是 100 MB。

### Cloudflare Durable Objects Free

根据 Wisp Worker README，中继使用 Durable Object 按 IP 统计用量。Cloudflare 当前公布的 Durable Objects Free 配额包括：

| 资源 | 已公布的 Free 配额 |
| --- | ---: |
| 请求数 | 每天 100,000 次 |
| 计算时长 | 每天 13,000 GB-s |

Durable Object 的实际用量取决于 Worker 如何访问该对象。Durable Objects 的请求计数不能与 Workers 的请求计数混为一谈。超过 Free 配额后，相应类型的后续操作可能会失败，直到每日配额在 UTC 00:00 重置。

### WebSocket 消息大小

Cloudflare Workers 当前接受的 WebSocket 消息最大为 **32 MiB（33,554,432 字节）**。超过此大小的消息会导致连接以 WebSocket 关闭代码 `1009` 关闭。

这是对**单条 WebSocket 消息/帧**的限制，并非通用的文件大小上限。如果文件传输实现将数据拆分为较小的消息，就可能传输更大的总数据量，但仍受中继传输配额、浏览器内存/存储以及应用协议的限制。反过来，如果实现尝试发送一条很大的消息，即使会话总配额尚未用完，也可能触及此限制。

### 浏览器性能

浏览器并不存在适用于所有 UnkernelKyanite 会话的统一速度上限。实际性能取决于：

- 设备的 CPU、内存、温度和电源模式。
- 浏览器的实现方式和版本。
- WebAssembly/runtime 的性能以及应用程序的内存使用情况。
- 主机的网络连接。
- WebSocket 开销以及到中继服务所增加的网络往返。
- Cloudflare 接入点与目标服务器的距离和负载。
- 目标服务器以及所使用的协议。

浏览器或操作系统可能会降低标签页的运行优先级、暂停或丢弃标签页，或者断开连接；在移动设备上或标签页处于后台时尤其如此。因此，不应期待长时间运行的任务或对延迟敏感的工作负载能够像专用 Linux 机器上的进程一样运行。

中继不保证固定的吞吐量、延迟或带宽。

### 文件、上传和浏览器存储

浏览器的 File API 没有规定通用的最大文件大小。不过，实际使用仍然存在限制：

- 浏览器只能访问用户主动选择或明确授权访问的本地文件；网页不能不受限制地访问主机文件系统。
- 如果应用将大文件完整读入内存，而不是采用流式传输或分块处理，就可能需要大量内存。
- 浏览器存储配额取决于浏览器、设备、可用磁盘空间、来源以及所使用的存储 API。如果浏览器没有授予持久化存储权限，已保存的数据可能会被自动清理。
- 浏览器端的虚拟文件系统也可能有自己的限制，具体取决于 UnkernelKyanite 实际使用的文件系统实现和构建配置。
- 如果文件内容通过 Wisp WebSocket 发送，32 MiB 的限制适用于每条消息，不一定适用于整个文件。
- 项目的 Wisp 传输限制——每个标签页 512 MB、每个 IP 每天 300 MB——可能独立于本地文件大小限制网络传输。

**本文没有记录固定的虚拟磁盘最大容量或单个文件最大大小**，因为仅凭 Wisp Worker README 无法推导出这些数值。必须检查浏览器前端的实际文件系统实现及其配置。不要把 WebSocket 单条消息 32 MiB 的限制误解为文件最大只能有 32 MiB。

浏览器存储不能替代备份。在清除网站数据、更换浏览器或失去设备访问权限之前，请先导出重要文件。

## 安全与隐私注意事项

- 中继是一个中间环节：所有经过它的网络流量都会由它处理。不要将其视为私有 VPN，也不要认为它能为到所有目标的连接提供端到端加密。
- HTTPS 仍然非常重要。访问 HTTPS 目标时，客户端/应用应与目标服务器建立 TLS；中继只负责传输 TCP 字节。普通 HTTP 流量不受 TLS 保护。
- Worker 可以看到转发流量所需的连接元数据，例如目标信息和传输量。它能否看到应用内容，取决于应用协议是否进行了加密。
- 来源白名单、目标端口限制以及对私有地址的阻止可以降低中继的暴露面，但不能因此认为运行任意不可信代码就是安全的。
- 除非你了解浏览器存储机制和威胁模型，否则不要在浏览器环境中保存秘密信息。
- 浏览器扩展、已被入侵的设备、恶意网页以及浏览器漏洞均不在 Kyanite 的控制范围内。

## 兼容性概览

| 功能 | 状态 |
| --- | --- |
| 连接到允许的目标地址和端口的 TCP 连接 | 支持，但受平台限制 |
| 基于 TCP 的 HTTP/HTTPS | 目标地址可访问时支持 |
| UDP | 不支持 |
| 基于 UDP 的 QUIC / HTTP/3 | 无法通过此中继使用 |
| 私有 IP 地址和 loopback 地址 | 已阻止 |
| Cloudflare IP 地址 | 受 Workers 出站 TCP 限制而被阻止 |
| 25 端口上的 SMTP | 被 Cloudflare 阻止，且不在中继允许的端口列表中 |
| 任意大小的单条 WebSocket 消息 | 不支持；最大 32 MiB |
| 任意大小的文件 | 浏览器 API 没有统一上限，但仍受应用、存储、内存和中继配额限制 |
| 保证达到原生 Linux 性能 | 不提供 |

## 参考资料

Cloudflare 官方文档：

- [Workers 平台限制](https://developers.cloudflare.com/workers/platform/limits/)
- [Workers 定价](https://developers.cloudflare.com/workers/platform/pricing/)
- [Durable Objects 定价](https://developers.cloudflare.com/durable-objects/platform/pricing/)
- [Workers WebSocket](https://developers.cloudflare.com/workers/runtime-apis/websockets/)
- [Workers TCP Socket](https://developers.cloudflare.com/workers/runtime-apis/tcp-sockets/)

浏览器存储相关资料：

- [MDN：IndexedDB API 与存储限制](https://developer.mozilla.org/en-US/docs/Web/API/IndexedDB_API#storage_limits)

## 如何保持本文档准确

本文中与中继有关的数值来自 `wisp-worker/README.md`。Cloudflare 的数据属于外部平台配额，可能随时调整。在公布具体上限之前，必须针对实际使用的前端实现和目标浏览器，核实浏览器文件系统及存储限制。
