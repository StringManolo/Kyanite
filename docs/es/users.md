# Usuarios y cuentas

Los comandos `login`, `su`, `sudo`, `visudo`, `passwd` y las herramientas de cuentas vienen de [KyaniteAuth](https://github.com/StringManolo/KyaniteAuth). Su README es la referencia completa.

## Primer arranque

Si arrancas en modo interactivo y no hay ningún usuario normal, un asistente te pide un nombre de usuario y una contraseña. Crea la cuenta dentro del grupo `sudo` y deja `root` bloqueado. Bajo PRoot, además, activa el inicio de sesión automático para ese usuario.

## Gestionar usuarios

```sh
sudo useradd -m alice
sudo passwd alice
sudo usermod -aG sudo alice
sudo userdel alice
```

Las reglas de `sudo` se editan con `sudo visudo`. Las carpetas personales nuevas se rellenan a partir de `/etc/skel`.

## Opciones de arranque

| Archivo | Efecto |
| --- | --- |
| `/etc/kyanite/autologin` | Contiene un nombre de usuario; la sesión se inicia con él sin pedir contraseña |
| `/etc/kyanite/no-firstrun` | Desactiva el asistente de primer arranque |
| `/etc/kyanite/no-setuid-fix` | Impide que init restaure en cada arranque el bit setuid de los programas de KyaniteAuth |

Un sistema que se ejecuta desde la RAM y no tiene usuarios normales entra directamente como `root`.

## Seguridad

Bajo PRoot, los usuarios y los permisos de archivos **no** protegen de verdad: el kernel no los hace cumplir.
