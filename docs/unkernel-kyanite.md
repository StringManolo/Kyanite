# UnkernelKyanite

UnkernelKyanite runs Kyanite in a web browser. It provides a browser-based way to use the Kyanite environment without installing a conventional Linux system on the host. It is not equivalent to a native installation: the browser, the WebAssembly/runtime layer, and the network relay impose additional restrictions.

## How it works

At a high level, the environment consists of:

1. **The browser**, which downloads and runs the web application and hosts the Kyanite runtime.
2. **The Kyanite environment**, running inside the browser's execution environment (for example, through WebAssembly, where used by the build).
3. **The Wisp connection**, which carries supported network streams from the browser to the relay over WebSocket.
4. **The Cloudflare Worker**, which opens outbound TCP connections to destination servers and relays their data.

The exact browser-side runtime, filesystem implementation, and persistence behavior depend on the UnkernelKyanite frontend build. Do not assume that browser storage is a permanent disk or that browser execution has the same privileges as a normal Linux host.

## Inside the image

The browser runs a real Linux kernel compiled to WebAssembly ([Unkernel](https://github.com/StringManolo/UnkernelKyanite)), with an AArch64 Kyanite root filesystem.

- The image (EROFS) is built from the latest Kyanite release. The build checks its SHA256 checksum and Ed25519 signature; a release without them is used with a warning.
- PID 1 is `kw-init` (BusyBox init), not `kyanite-init`. `/bin/sh` still hands scripts and interactive shells to Brush.
- The only user is `root`.
- The workflow `generate-unkernel-rootfs.yml` runs manually and every Monday. `deploy-web.yml` publishes the web page to Netlify.

See the [image documentation](https://github.com/StringManolo/UnkernelKyanite/blob/main/guest/distro/kyanite/README.md) to build it yourself.

## Internet access

The Wisp relay provides outbound **TCP** connectivity. The browser connects to the Worker using WebSocket; the Worker opens the destination TCP connection.

The current relay is deliberately restricted:

- Only origins listed in `ALLOWED_ORIGINS` may use it.
- Only destination ports `80`, `443`, `8080`, and `8443` are allowed by `ALLOWED_PORTS`.
- Private, loopback, and otherwise disallowed destinations are blocked.
- UDP is not supported.
- Per-tab limits are 48 streams, 512 MB transferred, and one hour (`MAX_STREAMS`, `MAX_SESSION_MB`, `MAX_SESSION_SECONDS`).
- Per-client-IP daily limits are 300 MB and 60 sessions, measured by UTC day (`IP_DAILY_MB`, `IP_DAILY_SESSIONS`). The relay uses a Durable Object for this accounting.
- When a relay limit is exceeded, the WebSocket is closed and the page reports that the session is a **DEMO**.

These are application-level limits configured by this project. They are separate from Cloudflare's platform quotas.

### Destinations hosted on Cloudflare

Cloudflare Workers' outbound TCP socket API blocks connections to Cloudflare IP ranges. This is a platform security restriction, not a Kyanite DNS setting.

As a result, a destination that resolves to a blocked Cloudflare address may be unreachable through this relay. This commonly affects services proxied through Cloudflare, but it is not accurate to say that every domain using Cloudflare must fail in every circumstance: the actual destination IP and connection path matter. A service may also have non-Cloudflare endpoints.

The relay must not be used to bypass Cloudflare's network restrictions. If a destination is blocked by the platform, use a legitimate endpoint hosted outside the blocked ranges or another network path.

### TCP-only consequences

Because the relay does not provide UDP:

- UDP-based applications and protocols will not work through this connection.
- QUIC and HTTP/3 cannot be carried as QUIC/UDP through this relay. Applications may fall back to TCP-based HTTP/2 or HTTP/1.1 when the destination supports it.
- Applications that require UDP rather than merely supporting it are incompatible.
- TCP-based HTTP and HTTPS can work when the destination, port, origin policy, and Cloudflare network restrictions permit them.

Cloudflare also documents that outbound TCP port 25 is blocked. The project's current allowed-port list already excludes it.

## Limits

There are several independent layers of limits. A limit in one layer should not be mistaken for a limit in another.

### Project Wisp limits

| Limit | Current project setting |
| --- | ---: |
| Streams per tab | 48 |
| Data transferred per tab | 512 MB |
| Session duration | 1 hour |
| Data transferred per client IP per UTC day | 300 MB |
| Sessions per client IP per UTC day | 60 |
| Destination ports | 80, 443, 8080, 8443 |
| Transport | TCP only |

The values above are taken from `wisp-worker/README.md` and its named configuration variables. If the Worker configuration changes, update this table too.

### Cloudflare Workers Free

Cloudflare changes its product limits over time. The following figures are the published Workers Free limits checked when this document was updated; consult the official limits page before relying on them operationally.

| Resource | Published Free limit | What it means here |
| --- | ---: | --- |
| Worker requests | 100,000 per day | WebSocket connection establishment counts as a request. WebSocket messages routed through a Worker do not each count as Worker requests under the Workers pricing rules. |
| CPU time | 10 ms per invocation | CPU execution is limited; waiting for network I/O is not CPU time. |
| Memory | 128 MB | A Worker isolate has a finite memory budget. |
| Simultaneous outbound connections | 6 per request | This is a platform limit per Worker request/invocation, not the same thing as the project's 48-stream per-tab setting. |
| Subrequests | 50 per request | Applies to Worker subrequests; it is distinct from outbound TCP sockets. |
| Worker script size | 64 MiB | Deployment/script-size constraint. |

Cloudflare's request-body limit for a Free zone is currently 100 MB, but that is an HTTP request-body limit. It does **not** mean that a Wisp TCP stream or a browser file is limited to 100 MB.

### Cloudflare Durable Objects Free

The relay uses a Durable Object for per-IP accounting, according to the Wisp Worker README. Cloudflare's published Free allowance for Durable Objects currently includes:

| Resource | Published Free allowance |
| --- | ---: |
| Requests | 100,000 per day |
| Compute duration | 13,000 GB-s per day |

The exact Durable Object usage depends on how the Worker accesses the object. Durable Object request accounting is not interchangeable with Workers request accounting. Exceeding a Free allowance can cause further operations of that type to fail until the daily allowance resets at 00:00 UTC.

### WebSocket message size

Cloudflare Workers currently accepts WebSocket messages up to **32 MiB (33,554,432 bytes)**. A message larger than this is closed with WebSocket close code `1009`.

This is a **single WebSocket message/frame limit**, not a universal maximum file size. A file-transfer implementation that splits data into smaller messages may transfer a larger total amount, subject to the relay's transfer quotas, browser memory/storage, and the application protocol. Conversely, an implementation that tries to send one large message can hit this limit even when the total session quota has not been reached.

### Browser performance

There is no single browser-imposed speed cap that applies to all UnkernelKyanite sessions. Actual performance depends on:

- The device's CPU, memory, thermal state, and power mode.
- Browser implementation and version.
- WebAssembly/runtime performance and the application's memory use.
- The host's network connection.
- WebSocket overhead and the extra network round trip to the relay.
- The distance and load of the Cloudflare location and destination server.
- The destination server and the protocol being used.

A browser tab may be throttled, suspended, discarded, or disconnected by the browser or operating system, especially on mobile devices or when running in the background. Therefore, long-running jobs and latency-sensitive workloads should not be expected to behave like processes on a dedicated Linux machine.

The relay does not promise a fixed throughput, latency, or bandwidth guarantee.

### Files, uploads, and browser storage

There is no universal maximum file size imposed by the browser's File API. However, practical limits still exist:

- A browser can only access local files that the user selects or explicitly grants access to; a web page does not get unrestricted access to the host filesystem.
- Large files may require substantial memory if the application reads them entirely into memory instead of streaming or processing them in chunks.
- Browser storage quotas vary by browser, device, available disk space, origin, and storage API. Stored data may be subject to eviction unless the browser grants persistent storage.
- The browser-side virtual filesystem may impose its own limits. Those limits depend on the actual UnkernelKyanite filesystem implementation and build configuration.
- If file contents are sent through the Wisp WebSocket, the 32 MiB per-message limit applies to each message, not necessarily to the whole file.
- The project's 512 MB per-tab and 300 MB per-IP daily Wisp transfer limits can restrict network transfers independently of local file size.

**No fixed maximum virtual-disk size or maximum individual file size is documented here**, because it cannot be derived from the Wisp Worker README alone. It must be verified against the browser frontend's filesystem implementation and configuration. Do not interpret the 32 MiB WebSocket message limit as a 32 MiB maximum file size.

Browser storage is not a substitute for a backup. Export important files before clearing site data, changing browsers, or losing access to the device.

## Security and privacy considerations

- The relay is an intermediary: it handles the network traffic that passes through it. Do not treat it as a private VPN or an end-to-end encrypted tunnel to every destination.
- HTTPS remains important. For HTTPS destinations, TLS should be established by the client/application with the destination; the relay transports the TCP bytes. Plain HTTP traffic is not protected by TLS.
- The Worker can observe connection metadata required to relay traffic, such as destination information and transfer volume. The exact visibility of application content depends on whether the application protocol encrypts it.
- The allowlist, destination-port restrictions, and private-address blocking reduce the relay's exposure, but they do not make arbitrary untrusted code safe.
- Do not store secrets in a browser environment unless you understand the browser storage and threat model.
- Browser extensions, compromised devices, malicious pages, and browser vulnerabilities remain outside Kyanite's control.

## Compatibility summary

| Feature | Status |
| --- | --- |
| TCP connections to permitted destinations and ports | Supported, subject to platform restrictions |
| HTTP/HTTPS over TCP | Supported when destination is reachable |
| UDP | Not supported |
| QUIC / HTTP/3 over UDP | Not supported through this relay |
| Private and loopback IP destinations | Blocked |
| Cloudflare IP destinations | Blocked by Workers outbound TCP restrictions |
| SMTP on port 25 | Blocked by Cloudflare; also not in the relay's allowed ports |
| Arbitrarily large single WebSocket message | Not supported; 32 MiB maximum |
| Arbitrarily large files | No universal browser API cap, but application, storage, memory, and relay quotas apply |
| Guaranteed native-Linux performance | Not provided |

## References

Official Cloudflare documentation:

- [Workers platform limits](https://developers.cloudflare.com/workers/platform/limits/)
- [Workers pricing](https://developers.cloudflare.com/workers/platform/pricing/)
- [Durable Objects pricing](https://developers.cloudflare.com/durable-objects/platform/pricing/)
- [Workers WebSockets](https://developers.cloudflare.com/workers/runtime-apis/websockets/)
- [Workers TCP sockets](https://developers.cloudflare.com/workers/runtime-apis/tcp-sockets/)

Browser storage background:

- [MDN: IndexedDB API and storage limits](https://developer.mozilla.org/en-US/docs/Web/API/IndexedDB_API#storage_limits)

## Keeping this document accurate

The relay-specific numbers in this document come from the project's `wisp-worker/README.md`. The Cloudflare figures are external platform quotas and may change. The browser filesystem and storage limits must be checked against the exact frontend implementation and target browsers before advertising a concrete maximum.
