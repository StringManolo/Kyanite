# UnkernelKyanite

UnkernelKyanite ejecuta Kyanite en un navegador web. Permite utilizar el entorno Kyanite desde el navegador sin instalar un sistema Linux convencional en el equipo anfitrión. No equivale a una instalación nativa: el navegador, la capa de WebAssembly/runtime y el relay de red imponen restricciones adicionales.

## Cómo funciona

A grandes rasgos, el entorno consta de:

1. **El navegador**, que descarga y ejecuta la aplicación web y aloja el runtime de Kyanite.
2. **El entorno Kyanite**, que se ejecuta dentro del entorno de ejecución del navegador (por ejemplo, mediante WebAssembly, cuando la compilación lo utiliza).
3. **La conexión Wisp**, que transporta los flujos de red compatibles desde el navegador hasta el relay mediante WebSocket.
4. **El Cloudflare Worker**, que abre conexiones TCP salientes con los servidores de destino y retransmite sus datos.

El runtime del lado del navegador, la implementación del sistema de archivos y el comportamiento de persistencia exactos dependen de la compilación del frontend de UnkernelKyanite. No des por hecho que el almacenamiento del navegador sea un disco permanente ni que la ejecución en el navegador tenga los mismos privilegios que un equipo Linux convencional.

## Acceso a Internet

El relay Wisp proporciona conectividad TCP **saliente**. El navegador se conecta al Worker mediante WebSocket; el Worker abre la conexión TCP con el destino.

El relay actual tiene restricciones deliberadas:

- Solo pueden utilizarlo los orígenes incluidos en `ALLOWED_ORIGINS`.
- `ALLOWED_PORTS` solo permite los puertos de destino `80`, `443`, `8080` y `8443`.
- Se bloquean los destinos privados, de loopback y cualquier otro destino no permitido.
- UDP no está soportado.
- Límites por pestaña: 48 flujos, 512 MB transferidos y una hora (`MAX_STREAMS`, `MAX_SESSION_MB`, `MAX_SESSION_SECONDS`).
- Límites diarios por IP del cliente: 300 MB y 60 sesiones, calculados por día UTC (`IP_DAILY_MB`, `IP_DAILY_SESSIONS`). El relay utiliza un Durable Object para contabilizarlos.
- Cuando se supera un límite del relay, se cierra el WebSocket y la página indica que la sesión es una **DEMO**.

Estos son límites de aplicación configurados por este proyecto. Son independientes de las cuotas de la plataforma Cloudflare.

### Destinos alojados en Cloudflare

La API de sockets TCP salientes de Cloudflare Workers bloquea las conexiones a rangos de IP de Cloudflare. Se trata de una restricción de seguridad de la plataforma, no de un ajuste DNS de Kyanite.

Por tanto, un destino que resuelva a una dirección de Cloudflare bloqueada puede resultar inaccesible a través de este relay. Esto afecta habitualmente a servicios cuyo tráfico pasa por el proxy de Cloudflare, pero no sería correcto afirmar que todos los dominios que utilizan Cloudflare tienen que fallar en cualquier circunstancia: importan la IP de destino real y la ruta de conexión. Un servicio también puede disponer de endpoints que no estén en Cloudflare.

No se debe utilizar el relay para eludir las restricciones de red de Cloudflare. Si la plataforma bloquea un destino, utiliza un endpoint legítimo alojado fuera de los rangos bloqueados u otra ruta de red.

### Consecuencias de usar únicamente TCP

Como el relay no proporciona UDP:

- Las aplicaciones y protocolos basados en UDP no funcionarán a través de esta conexión.
- QUIC y HTTP/3 no pueden transportarse como QUIC/UDP a través de este relay. Las aplicaciones pueden recurrir a HTTP/2 o HTTP/1.1 sobre TCP si el destino lo permite.
- Las aplicaciones que necesitan UDP, en lugar de limitarse a admitirlo, son incompatibles.
- HTTP y HTTPS sobre TCP pueden funcionar si lo permiten el destino, el puerto, la política de orígenes y las restricciones de red de Cloudflare.

Cloudflare también documenta que bloquea el puerto TCP 25 saliente. La lista actual de puertos permitidos del proyecto ya lo excluye.

## Límites

Existen varias capas de límites independientes. No debe confundirse un límite de una capa con el de otra.

### Límites Wisp del proyecto

| Límite | Configuración actual del proyecto |
| --- | ---: |
| Flujos por pestaña | 48 |
| Datos transferidos por pestaña | 512 MB |
| Duración de la sesión | 1 hora |
| Datos transferidos por IP de cliente y día UTC | 300 MB |
| Sesiones por IP de cliente y día UTC | 60 |
| Puertos de destino | 80, 443, 8080, 8443 |
| Transporte | Solo TCP |

Los valores anteriores proceden de `wisp-worker/README.md` y de las variables de configuración que allí se indican. Si cambia la configuración del Worker, actualiza también esta tabla.

### Cloudflare Workers Free

Cloudflare modifica sus límites de producto con el tiempo. Las siguientes cifras son los límites publicados para Workers Free comprobados al actualizar este documento; consulta la página oficial de límites antes de depender de ellos en producción.

| Recurso | Límite Free publicado | Qué significa aquí |
| --- | ---: | --- |
| Solicitudes al Worker | 100.000 al día | El establecimiento de una conexión WebSocket cuenta como solicitud. Según las reglas de precios de Workers, los mensajes WebSocket retransmitidos por un Worker no cuentan cada uno como solicitudes independientes. |
| Tiempo de CPU | 10 ms por invocación | La ejecución de CPU está limitada; esperar a operaciones de red no consume tiempo de CPU. |
| Memoria | 128 MB | Cada isolate del Worker dispone de un presupuesto de memoria finito. |
| Conexiones salientes simultáneas | 6 por solicitud | Es un límite de plataforma por solicitud/invocación del Worker, no equivale a los 48 flujos por pestaña configurados por el proyecto. |
| Subsolicitudes | 50 por solicitud | Se aplica a las subsolicitudes del Worker; es distinto de los sockets TCP salientes. |
| Tamaño del script Worker | 64 MiB | Restricción del tamaño del script al desplegarlo. |

El límite actual del cuerpo de las solicitudes para una zona Free de Cloudflare es de 100 MB, pero se trata de un límite para cuerpos de solicitudes HTTP. **No** significa que un flujo TCP Wisp o un archivo del navegador estén limitados a 100 MB.

### Cloudflare Durable Objects Free

Según el README del Worker Wisp, el relay utiliza un Durable Object para contabilizar el uso por IP. La cuota Free publicada por Cloudflare para Durable Objects incluye actualmente:

| Recurso | Cuota Free publicada |
| --- | ---: |
| Solicitudes | 100.000 al día |
| Duración de cómputo | 13.000 GB-s al día |

El uso exacto de Durable Objects depende de cómo acceda el Worker al objeto. El cómputo de solicitudes de Durable Objects no es intercambiable con el de solicitudes de Workers. Si se supera una cuota Free, las operaciones de ese tipo pueden dejar de funcionar hasta que la cuota diaria se restablezca a las 00:00 UTC.

### Tamaño de los mensajes WebSocket

Cloudflare Workers acepta actualmente mensajes WebSocket de hasta **32 MiB (33.554.432 bytes)**. Si un mensaje supera ese tamaño, la conexión se cierra con el código WebSocket `1009`.

Este es un límite para **un único mensaje/trama WebSocket**, no un tamaño máximo universal de archivo. Una implementación de transferencia que divida los datos en mensajes más pequeños puede transferir un total mayor, sujeto a las cuotas de transferencia del relay, la memoria y el almacenamiento del navegador y el protocolo de la aplicación. Por el contrario, una implementación que intente enviar un único mensaje grande puede alcanzar este límite aunque todavía no haya agotado la cuota total de la sesión.

### Rendimiento del navegador

No existe un límite de velocidad único impuesto por el navegador que se aplique a todas las sesiones de UnkernelKyanite. El rendimiento real depende de:

- La CPU, la memoria, la temperatura y el modo de energía del dispositivo.
- La implementación y la versión del navegador.
- El rendimiento de WebAssembly/runtime y el uso de memoria de la aplicación.
- La conexión de red del equipo anfitrión.
- La sobrecarga de WebSocket y el salto de red adicional hasta el relay.
- La distancia y la carga del punto de presencia de Cloudflare y del servidor de destino.
- El servidor de destino y el protocolo utilizado.

El navegador o el sistema operativo pueden ralentizar, suspender, descartar o desconectar una pestaña, especialmente en dispositivos móviles o cuando se ejecuta en segundo plano. Por tanto, no debe esperarse que los trabajos de larga duración y las cargas sensibles a la latencia se comporten como procesos en una máquina Linux dedicada.

El relay no garantiza un rendimiento, una latencia ni un ancho de banda determinados.

### Archivos, cargas y almacenamiento del navegador

La API File del navegador no impone un tamaño máximo universal para los archivos. Sin embargo, existen límites prácticos:

- El navegador solo puede acceder a los archivos locales que el usuario seleccione o cuyo acceso conceda explícitamente; una página web no obtiene acceso irrestricto al sistema de archivos del equipo anfitrión.
- Los archivos grandes pueden requerir mucha memoria si la aplicación los lee enteros en memoria en lugar de transmitirlos o procesarlos por bloques.
- Las cuotas de almacenamiento del navegador varían según el navegador, el dispositivo, el espacio disponible, el origen y la API de almacenamiento. Los datos guardados pueden eliminarse automáticamente, salvo que el navegador conceda almacenamiento persistente.
- El sistema de archivos virtual del lado del navegador puede imponer sus propios límites. Dependen de la implementación real del sistema de archivos de UnkernelKyanite y de la configuración de compilación.
- Si el contenido de los archivos se envía mediante WebSocket Wisp, el límite de 32 MiB se aplica a cada mensaje, no necesariamente al archivo completo.
- Los límites de transferencia Wisp del proyecto —512 MB por pestaña y 300 MB diarios por IP— pueden restringir las transferencias de red independientemente del tamaño del archivo local.

**Aquí no se documenta un tamaño máximo fijo del disco virtual ni de cada archivo**, porque esa información no puede deducirse únicamente del README del Worker Wisp. Debe comprobarse en la implementación del sistema de archivos del frontend del navegador y en su configuración. No interpretes el límite de 32 MiB por mensaje WebSocket como un tamaño máximo de archivo de 32 MiB.

El almacenamiento del navegador no sustituye a una copia de seguridad. Exporta los archivos importantes antes de borrar los datos del sitio, cambiar de navegador o perder el acceso al dispositivo.

## Consideraciones de seguridad y privacidad

- El relay actúa como intermediario: gestiona el tráfico de red que pasa por él. No debe considerarse una VPN privada ni un túnel cifrado de extremo a extremo hacia todos los destinos.
- HTTPS sigue siendo importante. Para destinos HTTPS, el cliente/la aplicación debe establecer TLS con el destino; el relay transporta los bytes TCP. El tráfico HTTP sin cifrar no está protegido por TLS.
- El Worker puede observar los metadatos de conexión necesarios para retransmitir el tráfico, como la información del destino y el volumen transferido. La visibilidad exacta del contenido de la aplicación depende de si el protocolo utilizado lo cifra.
- La lista de orígenes permitidos, las restricciones de puertos de destino y el bloqueo de direcciones privadas reducen la exposición del relay, pero no hacen que ejecutar código arbitrario no confiable sea seguro.
- No almacenes secretos en un entorno de navegador salvo que entiendas el modelo de almacenamiento y amenazas del navegador.
- Las extensiones del navegador, los dispositivos comprometidos, las páginas maliciosas y las vulnerabilidades del navegador quedan fuera del control de Kyanite.

## Resumen de compatibilidad

| Característica | Estado |
| --- | --- |
| Conexiones TCP a destinos y puertos permitidos | Compatible, sujeto a las restricciones de la plataforma |
| HTTP/HTTPS sobre TCP | Compatible cuando el destino es accesible |
| UDP | No compatible |
| QUIC / HTTP/3 sobre UDP | No compatible a través de este relay |
| Direcciones IP privadas y loopback | Bloqueadas |
| Direcciones IP de Cloudflare | Bloqueadas por las restricciones de conexiones TCP salientes de Workers |
| SMTP en el puerto 25 | Bloqueado por Cloudflare; además, no figura entre los puertos permitidos del relay |
| Mensajes WebSocket individuales de tamaño arbitrario | No compatible; máximo de 32 MiB |
| Archivos de tamaño arbitrario | No hay un límite universal de la API del navegador, pero se aplican las cuotas de la aplicación, almacenamiento, memoria y relay |
| Rendimiento nativo de Linux garantizado | No se ofrece |

## Referencias

Documentación oficial de Cloudflare:

- [Límites de la plataforma Workers](https://developers.cloudflare.com/workers/platform/limits/)
- [Precios de Workers](https://developers.cloudflare.com/workers/platform/pricing/)
- [Precios de Durable Objects](https://developers.cloudflare.com/durable-objects/platform/pricing/)
- [WebSockets en Workers](https://developers.cloudflare.com/workers/runtime-apis/websockets/)
- [Sockets TCP en Workers](https://developers.cloudflare.com/workers/runtime-apis/tcp-sockets/)

Información sobre el almacenamiento del navegador:

- [MDN: API IndexedDB y límites de almacenamiento](https://developer.mozilla.org/en-US/docs/Web/API/IndexedDB_API#storage_limits)

## Cómo mantener actualizado este documento

Las cifras específicas del relay proceden de `wisp-worker/README.md`. Las cifras de Cloudflare son cuotas externas de la plataforma y pueden cambiar. Antes de anunciar un máximo concreto, hay que comprobar los límites del sistema de archivos del navegador en la implementación exacta del frontend y en los navegadores de destino.
