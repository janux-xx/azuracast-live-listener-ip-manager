# AzuraCast Live Listener IP Manager

Utilidad Bash para administrar direcciones IPv4/IPv6 en el archivo `ip_bans.txt` de una estación AzuraCast y solicitar la desconexión de oyentes activos coincidentes mediante la API administrativa de Icecast.

**El script no utiliza iptables, nftables, fail2ban ni reglas del firewall del servidor.**

## Funciones

- Valida direcciones IPv4 e IPv6.
- Agrega una IP al archivo `ip_bans.txt` configurado.
- Consulta los clientes activos de un mount Icecast mediante `listclients`.
- Envía solicitudes `killclient` para desconectar clientes cuya IP coincide.
- Vuelve a consultar el mount para comprobar si quedan sesiones coincidentes.
- Elimina una IP del archivo de bloqueos.
- Consulta si una IP está registrada en el archivo.
- Crea respaldos con fecha y hora antes de modificar el archivo.

## Importante: qué se aplica realmente

Esta herramienta escribe en `ip_bans.txt` y utiliza la API administrativa de Icecast para desconectar clientes activos coincidentes. **Que las entradas de ese archivo impidan conexiones futuras depende de la configuración de Icecast/AzuraCast de cada instalación.** Antes de confiar en él como mecanismo completo de control de acceso, verifica que tu configuración de Icecast cargue y aplique efectivamente ese archivo.

Que la solicitud `killclient` se procese no demuestra, por sí solo, que la IP quede bloqueada permanentemente. El script realiza una consulta posterior con `listclients` e informa si todavía encuentra sesiones coincidentes en ese momento.

## Requisitos

- Servidor Linux con Bash.
- Acceso al CLI de Docker y al contenedor de AzuraCast.
- Python 3 en el servidor y dentro del contenedor AzuraCast.
- Endpoint administrativo de Icecast accesible desde el contenedor.
- Permisos para leer la configuración de la estación y modificar `ip_bans.txt`.
- Credenciales administrativas de Icecast almacenadas en `icecast.xml`.

## Instalación

```bash
git clone https://github.com/TU_USUARIO_GITHUB/azuracast-live-listener-ip-manager.git
cd azuracast-live-listener-ip-manager

cp config.env.example config.env
nano config.env

chmod 750 block_ip.sh
./block_ip.sh
```

Edita `config.env` e indica las rutas **tal como existen dentro del contenedor AzuraCast**, el mount exacto de Icecast y el nombre del contenedor.

`config.env` está excluido de Git intencionalmente. No publiques credenciales, nombres privados de host, direcciones IP internas ni configuraciones de producción.

## Menú

1. **BLOQUEAR IP** — agrega la IP al archivo, busca clientes activos en el mount configurado, solicita su desconexión y vuelve a comprobar.
2. **DESBLOQUEAR IP** — elimina la IP del archivo.
3. **CONSULTAR IP** — comprueba si la IP aparece en el archivo.
0. **SALIR** — termina sin realizar cambios.

## Notas operativas

- El script no reinicia AzuraCast, Icecast ni la estación.
- El script consulta únicamente el mount configurado.
- Las credenciales se leen de `icecast.xml`; no se muestran en pantalla.
- Los respaldos se guardan en el mismo directorio de `ip_bans.txt`, con una marca de fecha y hora.
- Si el archivo se actualiza pero falla la solicitud a la API de Icecast, el script informa que la desconexión de sesiones activas no pudo verificarse. Revisa la salida y la configuración de Icecast.
- Primero pruébalo en un entorno de pruebas y confirma su comportamiento con tu versión de AzuraCast/Icecast antes de usarlo en producción.

## Seguridad

Considera `config.env`, `icecast.xml` y los respaldos como archivos sensibles. Restringe sus permisos y no los incluyas en reportes de errores ni capturas.

## Contribuciones

Se aceptan reportes de errores y pull requests. Incluye la versión de AzuraCast/Icecast y mensajes de error sanitizados. Nunca incluyas contraseñas, tokens, IP públicas de oyentes ni datos privados de infraestructura.

## Licencia

MIT. Consulta [LICENSE](LICENSE).
