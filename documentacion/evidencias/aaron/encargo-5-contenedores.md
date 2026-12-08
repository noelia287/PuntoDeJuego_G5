# Evidencias individuales · Encargo 5 · Despliegue en contenedores · Aaron

Lo hice desde `~/DAW/PuntoDeJuego_G5/contenedores`. Mi sistema es Fedora Linux 43, así que no usé el instalador de Ubuntu del enunciado: instalé Docker Engine desde el repositorio oficial de Docker para Fedora. Los puertos 8081, 8082 y 9443 estaban libres.

## 1. Instalación

```bash
sudo dnf -y install dnf-plugins-core
sudo dnf config-manager addrepo \
  --from-repofile=https://download.docker.com/linux/fedora/docker-ce.repo
sudo dnf install -y docker-ce docker-ce-cli containerd.io \
  docker-buildx-plugin docker-compose-plugin
sudo systemctl enable --now docker
```

```
$ docker --version
Docker version 29.10.1, build c48360f
$ docker compose version
Docker Compose version v5.8.1
$ systemctl is-active docker
active
```

Portainer se ejecuta como un contenedor de administración, con el socket de Docker y un volumen propio. Lo limito a `127.0.0.1` para que no se publique en la red:

```bash
sudo docker run -d -p 127.0.0.1:9443:9443 --name portainer --restart=always \
  -v /var/run/docker.sock:/var/run/docker.sock \
  -v portainer_data:/data portainer/portainer-ce:latest
```

```
$ sudo docker ps --filter name=portainer
portainer  portainer/portainer-ce:latest  Up  127.0.0.1:9443->9443/tcp
```

En el primer acceso, Portainer pide un *setup token*. Se obtiene de sus logs:

```bash
sudo docker logs portainer 2>&1 | grep -o 'setup_token=[A-Za-z0-9_-]*' | tail -1
```

La cuenta de administrador y su contraseña no se guardan en el repositorio ni aparecen en las capturas. Versión de Portainer: 2.45.4.

## 2. Primera prueba: web estática

Copié la web personalizada a `contenedores/estatica/`, con su carpeta `portal/` y sus rutas relativas. Quité de esa copia los enlaces a la parte dinámica (`PHP`, `/bdd` y el Java nativo) para que la fase estática no saque al usuario del contenedor.

```bash
sudo docker run -d --name aea2-apache -p 127.0.0.1:8081:80 \
  -v "$(pwd)/estatica:/usr/local/apache2/htdocs:ro,Z" httpd:2.4
```

El montaje es de solo lectura y lleva `:Z` por SELinux. El contenedor lee los archivos del anfitrión sin copiarlos dentro de la imagen.

| Prueba | Esperado | Obtenido |
|---|---|---|
| Páginas en 8081 | 200 y CSS cargado | `/`, `/portal/activitats.html`, `/portal/torneig.html` 200 y `style.css` 200 |
| Ruta inexistente | 404 | 404 |
| Montaje | Bind de solo lectura | `.../estatica -> /usr/local/apache2/htdocs (RW=false)` |
| Cambio de un texto en `estatica/index.html` | Se ve sin reconstruir | Se ve al recargar |
| Stop y Start del contenedor | Deja de cargar y vuelve | Correcto |
| Apache nativo en el 80 | Sigue funcionando | 200 |

Al terminar la fase retiré el contenedor para liberar el 8081:

```bash
sudo docker stop aea2-apache
sudo docker rm aea2-apache
```

Para conservar la evidencia volví a levantar `aea2-apache` deteniendo antes el servicio `web` para liberar el 8081, tomé las capturas `00`, `00b` y `00c` y lo retiré otra vez; después volví a arrancar `web`.

## 3. Los cuatro servicios con Compose

| Servicio | Imagen base | Puerto en mi equipo | Se conecta a |
|---|---|---|---|
| web | `httpd:2.4` | `127.0.0.1:8081` | `php:9000` |
| php | `php:8.3-fpm` + `pdo_mysql` | ninguno | `db:3306` |
| db | `mariadb:10.11` | ninguno | volumen `dades` |
| java | `tomcat:10.1-jdk17-temurin` | `127.0.0.1:8082` | `db:3306` |

Preparé el `.env` con tres claves distintas, cada una generada con `openssl rand -hex 16`. Le puse permisos 600 y comprobé que Git lo ignora:

```
$ ls -l .env
-rw-------. 1 ajandaoui ajandaoui 149 ... .env
$ cut -d= -f1 .env
DB_ROOT_PASSWORD
PHP_DB_PASSWORD
JAVA_DB_PASSWORD
$ git check-ignore -v .env
contenedores/.gitignore:1:.env  .env
$ sudo docker compose config --quiet && echo 'compose.yaml válido'
compose.yaml válido
```

Arranqué los servicios por fases:

```bash
sudo docker compose up --build -d db
sudo docker compose up --build -d web
sudo docker compose up --build -d java
```

```
$ sudo docker compose ps
NAME                       SERVICE   STATUS                   PORTS
aea2-contenedores-db-1     db        Up (healthy)             3306/tcp
aea2-contenedores-java-1   java      Up                       127.0.0.1:8082->8080/tcp
aea2-contenedores-php-1    php       Up                       9000/tcp
aea2-contenedores-web-1    web       Up                       127.0.0.1:8081->80/tcp
```

`3306` y `9000` no tienen `->` porque no están publicados en el anfitrión: solo se usan dentro de la red del proyecto.

## 4. Pruebas

| # | Prueba | Esperado | Obtenido |
|---|---|---|---|
| 1 | `docker compose ps` | 4 servicios y db healthy | Correcto |
| 2 | 8081 con el volumen nuevo | Aina 3, Cris 1, Dani 1, Biel 0 | Correcto |
| 3 | Registro en 8082 la victoria B de la partida 3 | En 8081 Cris 4 | Cris 4, Aina 3, Dani 1, Biel 0 |
| 4 | `docker compose down` y `up -d` | Sigue Cris 4 | Sigue Cris 4 |
| 5 | `docker compose stop db` | Error controlado y recuperación | 8081 y 8082 dan 503; al arrancar db vuelven a 200 |
| 6 | MariaDB nativa | No cambia | Partida 3 sigue `NULL` |
| 7 | `resultats.php` en 8081 | 403 | 403 |
| 8 | `src/funciones.php` en 8081 | No descargable | 404 |
| 9 | `WEB-INF/web.xml` en 8082 | 404 | 404 |

La prueba 6 demuestra que son dos bases distintas:

```
Nativa (Podman):  mariadb              /var/lib/mysql  (volumen mariadb_data)
Compose (Docker): aea2-contenedores-db-1 /var/lib/mysql  (volumen aea2-contenedores_dades)
```

Las dos usan `/var/lib/mysql`, pero cada una dentro de su propio volumen. Nunca uso `down -v` ni `prune` para probar persistencia, porque borrarían los datos.

## 5. Red, volumen y logs

```
Red aea2-contenedores_aplicacion:
  web   172.18.0.5
  php   172.18.0.4
  db    172.18.0.2
  java  172.18.0.3

Volumen aea2-contenedores_dades:
  -> /var/lib/docker/volumes/aea2-contenedores_dades/_data
  (montado en /var/lib/mysql dentro de db)
```

Los servicios se encuentran por su nombre gracias al DNS de la red del proyecto: Apache llama a `php:9000`, y PHP y Java llaman a `db:3306`. No se usa `localhost` desde PHP para conectar con otro contenedor.

```
$ sudo docker compose logs web | grep 'GET /' | tail -5
web-1  | 172.18.0.1 - - [03/Dec/2026:18:27:41 +0000] "GET / HTTP/1.1" 200 1076
web-1  | 172.18.0.1 - - [03/Dec/2026:18:27:55 +0000] "GET / HTTP/1.1" 200 1076
web-1  | 172.18.0.1 - - [03/Dec/2026:18:27:55 +0000] "GET /style.css HTTP/1.1" 200 631
web-1  | 172.18.0.1 - - [03/Dec/2026:18:27:55 +0000] "GET /favicon.ico HTTP/1.1" 404 236
```

La primera línea es el navegador pidiendo el portal: entra por el 8081, Apache pasa `index.php` a `php:9000`, PHP consulta a `db` y devuelve 200. El `404` de `favicon.ico` es normal: el proyecto no tiene ese archivo. Portainer va aparte, en la red `bridge`, y no es uno de los cuatro servicios.

## 6. Incidencia: tras reiniciar el equipo, los puertos publicados se reiniciaban

Después de reiniciar el equipo, los contenedores seguían `Up` y `docker compose ps` mostraba los puertos `8081` y `8082`, pero `curl` recibía `Recv failure: Conexión reinicializada por la máquina remota`. Los logs de Apache no mostraban ninguna petición nueva, así que el problema no era la aplicación: la red publicada del contenedor se había quedado en un estado inconsistente.

Lo resolví recreando la red del proyecto:

```bash
sudo docker compose down
sudo docker compose up -d
```

Después de eso, 8081 y 8082 volvieron a responder 200 y los datos siguieron en el volumen (Cris 4 y partida 3 = B). No hizo falta borrar volúmenes ni reconstruir imágenes.

Otras dos decisiones propias de Fedora:

- El montaje de la fase estática lleva `:ro,Z` para que SELinux permita a `httpd` leer la carpeta sin desactivar SELinux.
- Portainer escucha solo en `127.0.0.1:9443`, porque tiene acceso al socket de Docker y no debe quedar expuesto a la red.

## 7. Capturas

Están en la carpeta [`capturas-encargo5/`](capturas-encargo5/):

**Fase estática**

1. [`00-estatica-8081.png`](capturas-encargo5/00-estatica-8081.png): portal estático en `http://127.0.0.1:8081/`, servido por `aea2-apache` desde el montaje de `estatica/`.
2. [`00b-docker-inspect-aea2-apache.png`](capturas-encargo5/00b-docker-inspect-aea2-apache.png): `docker inspect` del contenedor: imagen `httpd:2.4`, estado `running`, puerto `127.0.0.1:8081 -> 80` y montaje de solo lectura.
3. [`00c-logs-aea2-apache.png`](capturas-encargo5/00c-logs-aea2-apache.png): logs de `aea2-apache` con las peticiones `GET /` y sus códigos.

**Servicios y Portainer**

4. [`01-portainer-containers.png`](capturas-encargo5/01-portainer-containers.png): listado de Containers con `db` healthy, `java`, `php` y `web` en ejecución, y Portainer aparte.
5. [`02-portainer-web.png`](capturas-encargo5/02-portainer-web.png): detalle de `aea2-contenedores-web-1`, en ejecución.
6. [`03-portainer-web-detalle.png`](capturas-encargo5/03-portainer-web-detalle.png): imagen de `web`, puerto `127.0.0.1:8081 -> 80`, variables de Apache y red `172.18.0.5`.
7. [`04-portainer-php.png`](capturas-encargo5/04-portainer-php.png): detalle de `aea2-contenedores-php-1`, en ejecución.
8. [`05-portainer-php-detalle.png`](capturas-encargo5/05-portainer-php-detalle.png): imagen PHP 8.3.27, etiquetas de Compose y red `172.18.0.4`.
9. [`06-portainer-db.png`](capturas-encargo5/06-portainer-db.png): detalle de `aea2-contenedores-db-1`, con estado `healthy` y contador de fallos 0.
10. [`07-portainer-db-volumen.png`](capturas-encargo5/07-portainer-db-volumen.png): volumen `aea2-contenedores_dades` montado en `/var/lib/mysql` y red `172.18.0.2`.
11. [`08-portainer-java.png`](capturas-encargo5/08-portainer-java.png): detalle de `aea2-contenedores-java-1`, en ejecución.
12. [`09-portainer-java-detalle.png`](capturas-encargo5/09-portainer-java-detalle.png): Tomcat 10.1.62, etiquetas de Compose y red `172.18.0.3`.
13. [`10-portainer-admin.png`](capturas-encargo5/10-portainer-admin.png): detalle del contenedor `portainer`, en ejecución y en la red `bridge`.
14. [`11-portainer-volumen-socket.png`](capturas-encargo5/11-portainer-volumen-socket.png): volumen `portainer_data` en `/data`, socket `/var/run/docker.sock` y política de reinicio `Always`.

**Funcionamiento y persistencia**

15. [`12-web-php-8081.png`](capturas-encargo5/12-web-php-8081.png): portal PHP en `http://127.0.0.1:8081/` con la clasificación actualizada: Cris 4, Aina 3, Dani 1, Biel 0.
16. [`13-java-8082.png`](capturas-encargo5/13-java-8082.png): gestor Java en `http://127.0.0.1:8082/tornejos/`; la Ronda 2 Aina / Cris muestra el resultado B que registré.
17. [`14-db-contenedor-consultas.png`](capturas-encargo5/14-db-contenedor-consultas.png): consulta a la MariaDB de Compose (10.11.20) donde la partida 3 aparece con resultado `B`.
18. [`15-red-volumen.png`](capturas-encargo5/15-red-volumen.png): red del proyecto con los cuatro servicios, volumen de MariaDB y puertos publicados.
19. [`16-logs-web.png`](capturas-encargo5/16-logs-web.png): logs de Apache con `GET / 200`, `GET /style.css 200` y el `404` esperado de `favicon.ico`.
20. [`17-compose-ps.png`](capturas-encargo5/17-compose-ps.png): `docker compose ps` después de `down` y `up -d`, con los cuatro servicios y `db` healthy.

## 8. Fuentes

- Enunciado del encargo 5.
- Teoría *04-contenidors*.
- `contenedores/compose.yaml`, `.env.example`, Dockerfiles y `sql/`.
- Documentación oficial de Docker Engine en Fedora y de Portainer CE.

## 9. Uso de IA

Las pruebas las hice yo en mi equipo. Usé un asistente de IA para revisar los comandos, comprobar los resultados y ayudarme a redactar esta evidencia. El detalle está en [uso-ia.md](uso-ia.md).
