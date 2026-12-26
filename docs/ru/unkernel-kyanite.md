# Демо в браузере (UnkernelKyanite)

Сильно урезанная демоверсия Kyanite, которая работает в браузере без какой-либо установки. [Попробовать](https://unkernel-kyanite.netlify.app).

## Как это работает

В браузере выполняется настоящее ядро Linux, скомпилированное в WebAssembly ([UnkernelKyanite](https://github.com/StringManolo/UnkernelKyanite)), с rootfs Kyanite для AArch64 из последнего релиза. Сетевой трафик идёт по WebSocket в Cloudflare Worker, а тот открывает TCP-соединение.

## Чем отличается от Kyanite

- Единственный пользователь — `root`.
- Система инициализации — BusyBox, а не `kyanite-init`. Оболочка та же, Brush.
- Не рассчитывайте, что файлы сохранятся: экспортируйте всё важное.

## Сетевые ограничения

- Только TCP: нет UDP, а значит и HTTP/3.
- Порты 80, 443, 8080 и 8443.
- Частные адреса и IP-адреса Cloudflare заблокированы.
- На вкладку: 48 соединений, 512 МБ и один час.
- На IP-адрес в сутки (UTC): 300 МБ и 60 сеансов.

## Приватность

Весь трафик проходит через ретранслятор. Это не VPN. Используйте HTTPS и не вводите в демо секретные данные.

## Подробнее

- [Как собрать образ](https://github.com/StringManolo/UnkernelKyanite/blob/main/guest/distro/kyanite/README.md)
- [Ограничения Cloudflare Workers](https://developers.cloudflare.com/workers/platform/limits/)
