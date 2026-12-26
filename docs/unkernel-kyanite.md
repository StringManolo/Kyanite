# Browser demo (UnkernelKyanite)

A very limited demo of Kyanite that runs in your browser, with nothing to install. [Try it](https://unkernel-kyanite.netlify.app).

## How it works

The browser runs a real Linux kernel compiled to WebAssembly ([UnkernelKyanite](https://github.com/StringManolo/UnkernelKyanite)) with an AArch64 Kyanite root filesystem, built from the latest release. Network traffic goes over a WebSocket to a Cloudflare Worker, which opens the TCP connection.

## What is different from Kyanite

- The only user is `root`.
- The init system is BusyBox, not `kyanite-init`. The shell is still Brush.
- Do not rely on your files being kept: export anything important.

## Network limits

- TCP only: no UDP, and therefore no HTTP/3.
- Ports 80, 443, 8080 and 8443.
- Private addresses and Cloudflare IP addresses are blocked.
- Per tab: 48 connections, 512 MB and one hour.
- Per IP address and day (UTC): 300 MB and 60 sessions.

## Privacy

All traffic goes through the relay. It is not a VPN. Use HTTPS, and do not type secrets into the demo.

## More information

- [Building the image](https://github.com/StringManolo/UnkernelKyanite/blob/main/guest/distro/kyanite/README.md)
- [Cloudflare Workers limits](https://developers.cloudflare.com/workers/platform/limits/)
