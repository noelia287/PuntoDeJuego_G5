# Evidencias individuales · Encargo 2 · PHP con PHP-FPM · Noelia Gonzalez

## 1. Entorno

| Elemento | Valor |
|---|---|
| Apache | 2.4.58 (Ubuntu) |
| PHP | 8.3.6 |
| PHP-FPM | `php8.3-fpm.service`, pool `www`, usuario `www-data` |
| Módulos de Apache | `proxy` y `proxy_fcgi` (sin `mod_php`) |
| MPM | `mpm_prefork` (con FPM también serviría `mpm_event`, prefork solo es obligatorio con mod_php) |

## 2. Cómo funciona

```
Navegador -> Apache :80
               |-- .html / .css -> los sirve Apache directamente
               |-- .php -> FastCGI por /run/php/php8.3-fpm.sock -> PHP-FPM -> HTML
```

Apache no ejecuta PHP. Cuando le piden un `.php` se lo pasa a PHP-FPM, que genera el HTML y se lo devuelve.

## 3. Configuración

`/etc/apache2/conf-enabled/php8.3-fpm.conf`:

```apache
<FilesMatch ".+\.ph(?:ar|p|tml)$">
    SetHandler "proxy:unix:/run/php/php8.3-fpm.sock|fcgi://localhost"
</FilesMatch>
```

La página está en `/var/www/html/portal/PHP/index.php` y muestra las 3 actividades con un bucle (todavía sin base de datos). En esa carpeta solo hay `index.php`, así que no hay ningún `index.html` antiguo que lo tape.

## 4. Pasos

```bash
sudo apt install php8.3-fpm
sudo a2enmod proxy proxy_fcgi
sudo a2enconf php8.3-fpm
sudo apache2ctl configtest
sudo systemctl reload apache2
cp ~/PuntoDeJuego_G5/portal/PHP/* /var/www/html/portal/PHP/
```

## 5. Pruebas

| Prueba | Esperado | Obtenido |
|---|---|---|
| `curl -s -o /dev/null -w "%{http_code}" http://127.0.0.1/portal/PHP/` | 200 | 200 |
| Contenido | 3 actividades y hora del servidor | "Tarde de juegos", "Liga de demostración", "Torneo de damas" y "Respuesta generada en el servidor" con la hora actual |
| ¿Se ve el código PHP? | No | No, solo HTML |
| Módulos activos | proxy y proxy_fcgi, sin mod_php | `proxy.load`, `proxy_fcgi.load` y ningún `php*.load` |
| Copia desplegada igual que el repo | Sin diferencias | `diff -rq` sin diferencias |

La hora cambia cada vez que recargo, eso confirma que el HTML se genera en el servidor.

## 6. Incidencias

### Aviso AH00558 al validar la configuración

Al hacer `apache2ctl configtest` salía este aviso, aunque la sintaxis era correcta:

```
AH00558: apache2: Could not reliably determine the server's fully qualified domain name, using 127.0.1.1. Set the 'ServerName' directive globally to suppress this message
Syntax OK
```

Pasaba porque no había un `ServerName` global. Lo solucioné así:

```bash
echo 'ServerName localhost' | sudo tee /etc/apache2/conf-available/servername.conf
sudo a2enconf servername
sudo apache2ctl configtest     # Syntax OK, ya sin aviso
sudo systemctl reload apache2
```

### PHP-FPM parado

Paré FPM para ver qué pasaba. `/portal/PHP/` daba 503 pero `/index.html` seguía en 200. Como solo fallaban los `.php`, el problema estaba en FPM y no en Apache. El socket no existía y en `error.log` salía:

```
$ ls -l /run/php/php8.3-fpm.sock
ls: no se puede acceder a '/run/php/php8.3-fpm.sock': No existe el archivo o el directorio
[proxy:error] AH02454: FCGI: attempt to connect to Unix domain socket /run/php/php8.3-fpm.sock (*:80) failed
[proxy_fcgi:error] AH01079: failed to make connection to backend: httpd-UDS
```

Con `sudo systemctl start php8.3-fpm` volvió a dar 200. Este 503 lo genera Apache porque no llega a FPM.

## 7. Fuentes

- Material de clase AEA2: https://avazquezfpinf.github.io/daw2_0614/AEA2/index.html
- Teoría *05-apache-php*.
- Enunciado del encargo 2.

## 8. Uso de IA

Las pruebas las hice yo en mi equipo. Usé un asistente de IA (Claude) para que me guiara, me preparara los comandos de prueba, revisara mis resultados y me ayudara a redactar esta evidencia. El detalle y el prompt están en [uso-ia.md](uso-ia.md).
