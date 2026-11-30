# Evidencias individuales · Encargo 5 · Despliegue en contenedores · Noelia Gonzalez

Lo hice desde `~/PuntoDeJuego_G5/contenedores`, a partir de `05-contenidors.zip`. Mi sistema es Zorin OS 18 (basado en Ubuntu 24.04 *noble*), así que el instalador de Ubuntu sirve. Los puertos 8081, 8082 y 9443 estaban libres.

## 1. Instalación

```bash
sudo bash intalacionDockerCompose.sh
```

El instalador añade el repositorio oficial de Docker, instala Docker Engine y Compose, arranca el servicio y lanza Portainer en `https://localhost:9443`.

```
$ sudo docker version --format 'Cliente {{.Client.Version}} · Servidor {{.Server.Version}}'
Cliente 29.10.1 · Servidor 29.10.1
$ sudo docker compose version
Docker Compose version v5.8.1
$ systemctl is-active docker
active
$ sudo docker ps
portainer   portainer/portainer-ce:lts   Up   127.0.0.1:9443->9443/tcp
```

Al crear el usuario admin de Portainer me pedía un *setup token*, que saqué con `sudo docker logs portainer 2>&1 | grep -i token`. Edge Compute lo dejé desactivado porque solo uso el entorno local.

## 2. Primera prueba: web estática

```bash
sudo docker run -d --name aea2-apache -p 127.0.0.1:8081:80 --mount type=bind,source="$(pwd)/estatica",target=/usr/local/apache2/htdocs,readonly httpd:2.4
```

| Prueba | Esperado | Obtenido |
|---|---|---|
| Páginas en 8081 | 200 y CSS cargado | `/`, `activitats.html`, `torneig.html` 200 y `style.css` 200 text/css |
| Ruta inexistente | 404 | 404 |
| Montaje | bind de solo lectura | `bind .../estatica -> /usr/local/apache2/htdocs RW=false` |
| Cambio un texto de `estatica/index.html` | Se ve sin reconstruir | Se ve al recargar |
| Stop y Start en Portainer | Deja de cargar y vuelve | Deja de cargar y vuelve |
| Apache nativo | Sigue en el 80 | 200 |

Los enlaces del menú son relativos (`href="activitats.html"`), así que se quedan en 8081. En el log del contenedor la IP del cliente es `172.17.0.1` (la puerta de enlace de la red `bridge`) y la hora sale en UTC porque el contenedor no tiene mi zona horaria.

Al terminar borré el contenedor para dejar libre el 8081:

```bash
sudo docker stop aea2-apache
sudo docker rm aea2-apache
```

## 3. Los cuatro servicios con Compose

| Servicio | Imagen base | Puerto en mi equipo | Se conecta a |
|---|---|---|---|
| web | `httpd:2.4` | `127.0.0.1:8081` | `php:9000` |
| php | `php:8.3-fpm` + pdo_mysql | ninguno | `db:3306` |
| db | `mariadb:10.11` | ninguno | volumen `dades` |
| java | `tomcat:10.1-jdk17-temurin` | `127.0.0.1:8082` | `db:3306` |

Preparé el `.env` con las tres claves, cada una generada con `openssl rand -hex 16`. Le puse permisos 600 (`-rw-------`) para que solo yo pueda leerlo:

```
$ ls -l .env
-rw------- 1 noelia noelia 149 nov 30 01:00 .env
$ cut -d= -f1 .env
DB_ROOT_PASSWORD
PHP_DB_PASSWORD
JAVA_DB_PASSWORD
$ git check-ignore -v .env
contenedores/.gitignore:1:.env	.env
$ sudo docker compose config --quiet && echo 'compose.yaml válido'
compose.yaml válido
```

Arranqué los servicios poco a poco:

```bash
sudo docker compose up --build -d db
sudo docker compose up --build -d web
sudo docker compose up --build -d java
```

En el primer arranque `db` cargó los scripts de inicialización sobre el volumen vacío:

```
db-1  | running /docker-entrypoint-initdb.d/10-esquema.sql
db-1  | running /docker-entrypoint-initdb.d/20-datos.sql
db-1  | sourcing /docker-entrypoint-initdb.d/30-permisos.sh
```

```
$ sudo docker compose ps
SERVICE   STATUS                    PORTS
db        Up 46 seconds (healthy)   3306/tcp
java      Up 10 seconds             127.0.0.1:8082->8080/tcp
php       Up 20 seconds             9000/tcp
web       Up 20 seconds             127.0.0.1:8081->80/tcp
```

`3306` y `9000` no tienen `->` porque no están publicados en mi equipo, solo se usan dentro de la red del proyecto.

## 4. Pruebas

| # | Prueba | Esperado | Obtenido |
|---|---|---|---|
| 1 | `docker compose ps` | 4 servicios en marcha y db healthy | Correcto |
| 2 | 8081 con el volumen nuevo | Aina 3, Cris 1, Dani 1, Biel 0 | Aina 3, Cris 1, Dani 1, Biel 0 |
| 3 | Guardo en 8082 la victoria de B en la partida 3 | En 8081 Cris 4 | Cris 4, Aina 3, Dani 1, Biel 0 |
| 4 | `sudo docker compose down` y `up -d` | Sigue Cris 4 | Sigue Cris 4 |
| 5 | `sudo docker compose stop db` | Error controlado y se recupera al arrancar | 8081 y 8082 dan 503 y al arrancar `db` vuelven a 200 |
| 6 | MariaDB nativa en el 80 | No cambia | Sigue con Cris 1 |
| 7 | `resultats.php` en 8081 | 403 | 403 |
| 8 | `src/funciones.php` en 8081 | No descargable | `/src/funciones.php` 404 y `/../src/funciones.php` 400 |
| 9 | `WEB-INF/web.xml` en 8082 | 404 | 404 |

La prueba 6 demuestra que son dos bases distintas:

```
Nativa:      noelia-pc      /var/lib/mysql/  10.11.14-MariaDB-0ubuntu0.24.04.1
Contenedor:  06fef0c4de61   /var/lib/mysql/  10.11.20-MariaDB-ubu2204
$ sudo docker volume inspect aea2-contenedores_dades --format '{{.Name}} -> {{.Mountpoint}}'
aea2-contenedores_dades -> /var/lib/docker/volumes/aea2-contenedores_dades/_data
```

Las dos usan `/var/lib/mysql`, pero la del contenedor está dentro del volumen de Docker, así que no se pisan. Nunca uso `down -v` ni `prune` porque borrarían el volumen y los datos.

## 5. Red, volumen y logs

```
$ sudo docker network inspect aea2-contenedores_aplicacion
db 172.18.0.2, java 172.18.0.3, php 172.18.0.4, web 172.18.0.5

$ sudo docker compose logs web | grep GET | tail -1
web-1  | 172.18.0.1 - - [30/Nov/2026:00:06:37 +0000] "GET / HTTP/1.1" 200 1076
```

Esa línea es mi navegador pidiendo el portal: entra por el 8081, Apache le pasa `index.php` a `php:9000`, PHP consulta a `db` y devuelve 200. Los servicios se encuentran por su nombre gracias al DNS de la red del proyecto. Portainer va aparte, en la red `bridge`, y no es uno de los cuatro servicios.

Igual que en la instalación nativa, el portal PHP (8081) y el gestor de torneos (8082) mantienen su propio diseño porque son aplicaciones independientes. Lo que comparten es la base de datos `db`, no la presentación.

## 6. Incidencia: Java tardaba en recuperarse

Al parar `db`, 8081 y 8082 daban 503. Al volver a arrancarla, 8081 respondió 200 enseguida pero 8082 siguió en 503 unos segundos. En los logs de PHP salía:

```
php-1  | PHP message: SQLSTATE[HY000] [2002] php_network_getaddresses: getaddrinfo for db failed: Temporary failure in name resolution
```

Aquí el error no es "connection refused" como en la instalación nativa. Al parar `db`, el DNS de Docker deja de resolver ese nombre. Lo más probable es que Java se guarde un momento el fallo del nombre mientras PHP lo vuelve a buscar en cada petición. Esperé unos segundos, recargué y 8082 volvió a dar 200 sin reiniciar nada. Si no se hubiera recuperado, habría hecho `sudo docker compose restart java`.

## 7. Capturas

Están en la carpeta [`capturas-encargo5/`](capturas-encargo5/):

1. [`01-estatica-8081.png`](capturas-encargo5/01-estatica-8081.png): portal estático en 8081 con el texto de prueba, se ve que el contenedor lee mis archivos.
2. [`02-portainer-aea2-apache.png`](capturas-encargo5/02-portainer-aea2-apache.png): detalle de `aea2-apache` con la imagen `httpd:2.4` (Apache 2.4.71), el puerto `127.0.0.1:8081 -> 80` y el bind mount.
3. [`03-portainer-containers.png`](capturas-encargo5/03-portainer-containers.png): los cuatro contenedores del proyecto y Portainer aparte.
4. [`04-portainer-red.png`](capturas-encargo5/04-portainer-red.png): red `aea2-contenedores_aplicacion` con web, php, java y db.
5. [`05-portainer-volumen.png`](capturas-encargo5/05-portainer-volumen.png): volumen `aea2-contenedores_dades`. Portainer lista más contenedores, pero solo `db` lo monta, en `/var/lib/mysql`.
6. [`06-portainer-logs-web.png`](capturas-encargo5/06-portainer-logs-web.png): logs de `web`. Se ve la línea `GET / 200 1076` y también un `503` de cuando paré `db`.
7. [`07a-java-8082.png`](capturas-encargo5/07a-java-8082.png) y [`07b-php-8081.png`](capturas-encargo5/07b-php-8081.png): resultado B guardado desde Java en 8082 y el ranking con Cris 4 en 8081.
8. [`08-persistencia-tras-down-up.png`](capturas-encargo5/08-persistencia-tras-down-up.png): 8081 después de `down` y `up -d`, sigue Cris 4.

## 8. Fuentes

- Enunciado del encargo 5: https://avazquezfpinf.github.io/daw2_0614/AEA2/encargo-5-contenedores.html
- Teoría *04-contenidors*.
- `05-contenidors.zip`: `compose.yaml`, `.env.example`, Dockerfiles, SQL de inicialización y `tornejos.war`.
- `intalacionDockerCompose.sh`: instalación de Docker, Compose y Portainer.

## 9. Uso de IA

Las pruebas las hice yo en mi equipo. Usé un asistente de IA (Claude) para que me guiara, me preparara los comandos de prueba, revisara mis resultados y me ayudara a redactar esta evidencia. El detalle y el prompt están en [uso-ia.md](uso-ia.md).
