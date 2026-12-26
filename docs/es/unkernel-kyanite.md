# Demo del navegador (UnkernelKyanite)

Una demo muy limitada de Kyanite que se ejecuta en el navegador, sin instalar nada. [Pruébala](https://unkernel-kyanite.netlify.app).

## Cómo funciona

El navegador ejecuta un kernel Linux real compilado a WebAssembly ([UnkernelKyanite](https://github.com/StringManolo/UnkernelKyanite)) con un rootfs Kyanite para AArch64, generado a partir de la última release. El tráfico de red viaja por WebSocket hasta un Worker de Cloudflare, que abre la conexión TCP.

## En qué se diferencia de Kyanite

- El único usuario es `root`.
- El sistema de inicio es BusyBox, no `kyanite-init`. La shell sigue siendo Brush.
- No cuentes con que tus archivos se conserven: exporta lo importante.

## Límites de red

- Solo TCP: no hay UDP ni, por tanto, HTTP/3.
- Puertos 80, 443, 8080 y 8443.
- Las direcciones privadas y las IP de Cloudflare están bloqueadas.
- Por pestaña: 48 conexiones, 512 MB y una hora.
- Por IP y día (UTC): 300 MB y 60 sesiones.

## Privacidad

Todo el tráfico pasa por el retransmisor. No es una VPN. Usa HTTPS y no escribas secretos en la demo.

## Más información

- [Cómo generar la imagen](https://github.com/StringManolo/UnkernelKyanite/blob/main/guest/distro/kyanite/README.md)
- [Límites de Cloudflare Workers](https://developers.cloudflare.com/workers/platform/limits/)
