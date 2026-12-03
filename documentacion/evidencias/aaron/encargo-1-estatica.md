# Evidencias individuales · Encargo 1 · Portal estático · Aaron

Despliegue del portal estático de Punto de Juego con Apache en mi ordenador. Mi sistema es Fedora Linux 43, así que el paquete y el servicio se llaman `httpd` (en Ubuntu sería `apache2`).

## 1. Sistema y versiones

| Elemento | Valor | Comando |
|---|---|---|
| Sistema | Fedora Linux 43 Workstation | `cat /etc/os-release` |
| Kernel | 7.2.11-100.fc43.x86_64 | `uname -r` |
| Apache | httpd 2.4.69 (Fedora Linux) | `httpd -v` |
| Git | 2.56.0 | `git --version` |
| SELinux | Enforcing | `getenforce` |

## 2. Servicio y configuración

| Elemento | Ubicación |
|---|---|
| Servicio | `httpd.service` |
| Puerto | `Listen 80` en `/etc/httpd/conf/httpd.conf` |
| Raíz documental | `/var/www/html` |
| Configuración del proyecto | `/etc/httpd/conf.d/puntdejoc.conf` |
| Logs | `/var/log/httpd/access_log` y `/var/log/httpd/error_log` |

El archivo `/etc/httpd/conf.d/puntdejoc.conf` deja el portal estático en la raíz y reserva `/bdd` para la parte PHP:

```apache
<VirtualHost *:80>
    ServerName localhost
    DocumentRoot "/var/www/html"

    Alias /bdd "/var/www/puntdejoc/bdd/public"

    <Directory "/var/www/html">
        Options -Indexes +FollowSymLinks
        AllowOverride None
        Require all granted
    </Directory>

    <Directory "/var/www/puntdejoc/bdd/public">
        Options -Indexes +FollowSymLinks
        AllowOverride None
        Require all granted
    </Directory>
</VirtualHost>
```

```
$ systemctl status httpd
● httpd.service - The Apache HTTP Server
     Loaded: loaded (/usr/lib/systemd/system/httpd.service; enabled; preset: enabled)
     Active: active (running)

$ ss -ltn | grep ':80 '
LISTEN 0  511  *:80  *:*
```

## 3. Despliegue

El repositorio está en `~/DAW/PuntoDeJuego_G5`. Copio solo la parte web a la raíz de Apache:

```bash
sudo cp index.html /var/www/html/
sudo cp -r portal /var/www/html/
sudo chmod -R a+rX /var/www/html
```

No copio `.git/`, `README.md`, `documentacion/` ni el resto del repositorio, para que no queden accesibles por HTTP. En `/var/www/html` quedan `index.html` y la carpeta `portal/`.

URL local: http://localhost/

## 4. Pruebas

| Prueba | Esperado | Obtenido |
|---|---|---|
| `curl -o /dev/null -w "%{http_code}" http://localhost/` | 200 | 200 |
| `http://localhost/portal/activitats.html` | 200 | 200 |
| `http://localhost/portal/torneig.html` | 200 | 200 |
| `http://localhost/portal/style.css` | 200 y `text/css` | 200 `text/css` |
| `http://localhost/ruta-inexistente` | 404 | 404 |
| Enlaces del menú | Se quedan en `localhost` | Correcto |
| Pestaña Red del navegador | Sin CSS ni imágenes con error | Correcto |

También abrí una página interior por su URL directa y la recargué. El navegador no vuelve al inicio ni cambia de puerto, y la hoja de estilos se carga en todas las páginas.

## 5. Decisión: Fedora y SELinux

Fedora usa el usuario `apache` (no `www-data`) y tiene SELinux en `Enforcing`. Los archivos copiados quedan con el contexto `httpd_sys_content_t`, que es el que Apache necesita:

```
$ ls -Zd /var/www/html /var/www/html/index.html
system_u:object_r:httpd_sys_content_t:s0 /var/www/html
unconfined_u:object_r:httpd_sys_content_t:s0 /var/www/html/index.html
```

No fue necesario desactivar SELinux ni usar permisos `777`. Si en otra copia el contexto no fuera el correcto, se corregiría con `sudo restorecon -Rv /var/www/html`.

## 6. Capturas

Están en la carpeta [`capturas-encargo1/`](capturas-encargo1/):

1. [`01-portal-inicio.png`](capturas-encargo1/01-portal-inicio.png): portada en `http://localhost/`, con la navegación y el texto personalizado del portal.
2. [`02-portal-actividades.png`](capturas-encargo1/02-portal-actividades.png): página interior de actividades, abierta por su URL directa.
3. [`03-portal-torneo.png`](capturas-encargo1/03-portal-torneo.png): página del torneo con participantes, ronda y clasificación.

## 7. Fuentes

- Enunciado del encargo 1.
- `documentacion/recursos.md` del repositorio.
- Documentación de Apache HTTP Server en Fedora.
