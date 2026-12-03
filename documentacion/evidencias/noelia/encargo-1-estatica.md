# Evidencias individuales · Encargo 1 · Portal estático · Noelia Gonzalez

Despliegue del portal estático de Punto de Juego con Apache en mi ordenador.

## 1. Sistema y versiones

| Elemento | Valor | Comando |
|---|---|---|
| Sistema | Zorin OS 18.1 (basado en Ubuntu 24.04 *noble*) | `cat /etc/os-release` |
| Kernel | 7.0.0-44-generic | `uname -r` |
| Apache | 2.4.58 (paquete `apache2` 2.4.58-1ubuntu8.20) | `apache2 -v`, `dpkg -l apache2` |
| Git | 2.43.0 | `git --version` |

Como Zorin está basado en Ubuntu, el paquete y el servicio se llaman `apache2`.

## 2. Servicio y configuración

| Elemento | Ubicación |
|---|---|
| Servicio | `apache2.service` |
| Puerto | `/etc/apache2/ports.conf` -> `Listen 80` |
| Sitio activo | `/etc/apache2/sites-enabled/000-default.conf` -> `DocumentRoot /var/www/html` |
| Logs | `/var/log/apache2/access.log` y `/var/log/apache2/error.log` |

```
$ systemctl status apache2
● apache2.service - The Apache HTTP Server
     Loaded: loaded (/usr/lib/systemd/system/apache2.service; enabled; preset: enabled)
     Active: active (running) since Mon 2026-11-30 00:09:16 CET
   Main PID: 1247 (apache2)

$ ss -ltn | grep ':80'
LISTEN 0      511                     *:80               *:*
```

## 3. Despliegue

El repositorio está en `~/PuntoDeJuego_G5` y solo copio la parte web a `/var/www/html`:

```bash
sudo cp -r index.html portal /var/www/html/
sudo chmod -R a+rX /var/www/html
```

No copio la carpeta entera porque `.git/`, `README.md` y `documentacion/` quedarían accesibles por HTTP. Los archivos quedan con permisos `rw-r--r--` y las carpetas con `rwxr-xr-x`, así que Apache puede leerlos.

URL local: http://localhost/

## 4. Pruebas

| URL | Esperado | Obtenido |
|---|---|---|
| http://localhost/ | 200 text/html | 200 text/html |
| http://localhost/portal/activitats.html | 200 text/html | 200 text/html |
| http://localhost/portal/torneig.html | 200 text/html | 200 text/html |
| http://localhost/portal/style.css | 200 text/css | 200 text/css |
| http://localhost/noexiste.html | 404 | 404 |

```
$ curl -I http://localhost/
HTTP/1.1 200 OK
Server: Apache/2.4.58 (Ubuntu)
Content-Length: 992
Content-Type: text/html

$ curl -I http://localhost/portal/style.css
HTTP/1.1 200 OK
Content-Length: 7578
Content-Type: text/css
```

Con la ruta inexistente Apache responde 404 porque el archivo no está en `/var/www/html`. El servidor funciona, lo que falla es el recurso pedido. Queda registrado en `access.log`:

```
::1 - - [30/Nov/2026:01:31:14 +0100] "GET /noexiste.html HTTP/1.1" 404 432 "-" "curl/8.5.0"
```

## 5. Cómo sé que responde mi Apache

- El servicio `apache2` está activo y escucha en el puerto 80.
- `000-default.conf` sirve `/var/www/html`.
- El `index.html` desplegado es igual al del repositorio (`diff` sin diferencias).
- Las peticiones que hago con `curl` aparecen en `access.log`.

## 6. Fuentes

- Material de clase AEA2: https://avazquezfpinf.github.io/daw2_0614/AEA2/index.html
- Teoría *01-arquitectures* y *03-http*.
- `01-estatic.zip`: plantilla del portal estático.

## 7. Uso de IA

Actualicé esta evidencia con ayuda de un asistente de IA (Claude), con los datos actuales de mi equipo. El detalle y el prompt están en [uso-ia.md](uso-ia.md).
