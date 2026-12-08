# Evidencias individuales · Encargo 2 · PHP con PHP-FPM · Aaron

## 1. Entorno

| Elemento | Valor |
|---|---|
| Apache | httpd 2.4.69 (Fedora Linux) |
| PHP | 8.4.27 |
| PHP-FPM | 8.4.27, pool `www`, usuario `apache` |
| Socket de FPM | `/run/php-fpm/www.sock` |
| Módulos de Apache | `proxy` y `proxy_fcgi` (sin `mod_php`) |
| Extensiones PHP | `pdo_mysql` y `mysqli` |
| Servicios | `httpd.service` y `php-fpm.service`, ambos activos |

## 2. Cómo funciona

```
Navegador -> Apache :80
               |-- .html / .css -> los sirve Apache directamente
               |-- .php -> FastCGI por /run/php-fpm/www.sock -> PHP-FPM -> HTML
```

Apache no ejecuta PHP. Cuando le piden un `.php`, se lo pasa a PHP-FPM por el socket, FPM genera el HTML y se lo devuelve. En esta etapa todavía no hay base de datos: la página lee las actividades de un archivo PHP y las muestra con un bucle.

## 3. Configuración

Apache ya trae la regla de PHP en `/etc/httpd/conf.d/php.conf`:

```apache
<FilesMatch ".+\.ph(?:ar|p|tml)$">
    SetHandler "proxy:unix:/run/php-fpm/www.sock|fcgi://localhost"
</FilesMatch>
```

El pool de FPM está en `/etc/php-fpm.d/www.conf`:

```ini
user = apache
group = apache
listen = /run/php-fpm/www.sock
```

La página está en `/var/www/puntdejoc/bdd/public/index.php` y se publica con el alias `/bdd` de la configuración de Apache. La carpeta `bdd/src/` queda fuera de la raíz pública, así que `funciones.php` no se puede descargar por HTTP.

## 4. Pasos

```bash
sudo dnf install -y php php-fpm php-mysqlnd
sudo systemctl enable --now php-fpm
sudo apachectl configtest
sudo systemctl reload httpd
```

Comprobación de que Apache carga los módulos y de que FPM escucha en el socket:

```
$ httpd -M | grep -E 'proxy_module|proxy_fcgi_module'
 proxy_module (shared)
 proxy_fcgi_module (shared)

$ systemctl is-active httpd php-fpm
active
active
```

## 5. Pruebas

| Prueba | Esperado | Obtenido |
|---|---|---|
| `http://localhost/bdd/` | 200 y actividades | 200, 3 actividades |
| Actividades mostradas | Tarde de juegos, Liga de demostración, Torneo de damas | Correcto |
| `http://localhost/bdd/resultats.php` | 403 (escritura desactivada) | 403 |
| `http://localhost/bdd/../src/funciones.php` | No descargable | 404 |
| Recarga de la página | Mismo resultado, sin errores | Correcto |

`resultats.php` devuelve 403 porque en el pool está `ALLOW_LAB_WRITE=0`. Es una decisión del laboratorio: el formulario PHP de escritura no se publica; los resultados se registran desde Java.

## 6. Decisión: variables de entorno en FPM

Las credenciales no se pasan con `export` en la terminal, porque PHP-FPM lo arranca systemd y no hereda el entorno de mi shell. Se declaran en el pool:

```ini
env[DB_HOST] = 127.0.0.1
env[DB_PORT] = 3306
env[DB_USER] = puntdejoc
env[DB_PASSWORD] = ***
env[ALLOW_LAB_WRITE] = 0
```

Así PHP las recibe en cada petición y el archivo queda fuera del repositorio. La contraseña no se muestra en la documentación ni en las capturas.

## 7. Capturas

Están en la carpeta [`capturas-encargo2/`](capturas-encargo2/):

1. [`01-php-actividades-clasificacion.png`](capturas-encargo2/01-php-actividades-clasificacion.png): página `http://localhost/bdd/` generada por PHP-FPM, con las actividades y la clasificación.

## 8. Fuentes

- Enunciado del encargo 2.
- `bdd/README.md` y `bdd/public/index.php`.
- Documentación de PHP-FPM y de `mod_proxy_fcgi` en Fedora.
