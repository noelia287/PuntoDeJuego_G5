# Punto de Juego

Portal web de **Punto de Juego**, una asociación de juegos de mesa nacida en Mataró que organiza encuentros y torneos presenciales por la comarca del Maresme.

El proyecto se ha desplegado por etapas. Cada etapa añade una pieza a la arquitectura:

| Etapa | Qué se añade | Servidor | URL local |
|---|---|---|---|
| 1 · Estática | Portal HTML y CSS | Apache HTTP Server | http://localhost/ |
| 2 · PHP | Página generada en el servidor | Apache + PHP-FPM | http://localhost/portal/PHP/ |
| 3 · Base de datos | Actividades y clasificación leídas de MariaDB | Apache + PHP-FPM + MariaDB | http://localhost/bdd/ |
| 4 · Java | Gestor de torneos que registra resultados | Apache Tomcat 10.1 | http://127.0.0.1:8080/tornejos/ |
| 5 · Contenedores | Los cuatro servicios en Docker Compose | Docker Engine + Compose | http://127.0.0.1:8081/ y http://127.0.0.1:8082/tornejos/ |

Los datos son **ficticios de demostración**. Práctica de DAW2 · M08 · AEA2.

## Integrantes

- Marc Cirio
- Aaron
- Noelia Gonzalez

## Evidencias individuales

Cada integrante documenta su despliegue en su propia carpeta dentro de `documentacion/evidencias/`.

| Integrante | Carpeta | Encargos |
|---|---|---|
| Noelia Gonzalez | [documentacion/evidencias/noelia/](documentacion/evidencias/noelia/) | [1](documentacion/evidencias/noelia/encargo-1-estatica.md) · [2](documentacion/evidencias/noelia/encargo-2-php.md) · [3](documentacion/evidencias/noelia/encargo-3-mariadb.md) · [4](documentacion/evidencias/noelia/encargo-4-java.md) · [5](documentacion/evidencias/noelia/encargo-5-contenedores.md) · [Uso de IA](documentacion/evidencias/noelia/uso-ia.md) |
| Marc Cirio | [documentacion/evidencias/marc/](documentacion/evidencias/marc/) | [1](documentacion/evidencias/marc/encargo-1-estatica.md) · [2](documentacion/evidencias/marc/encargo-2-php.md) · [3](documentacion/evidencias/marc/encargo-3-mariadb.md) · [4](documentacion/evidencias/marc/encargo-4-java.md) · [5](documentacion/evidencias/marc/encargo-5-contenedores.md) · [Uso de IA](documentacion/evidencias/marc/uso-ia.md) |
| Aaron | `documentacion/evidencias/aaron/` | Pendiente de añadir |

## Arquitectura

```
Navegador -> Apache :80 -> /  (html y css estáticos)
Navegador -> Apache :80 -> /portal/PHP/ -> FastCGI -> PHP-FPM
Navegador -> Apache :80 -> /bdd/ -> FastCGI -> PHP-FPM -> PDO -> MariaDB :3306 (puntdejoc)
Navegador -> Tomcat :8080 -> /tornejos (WAR) -> JDBC -> MariaDB :3306 (puntdejoc)
```

PHP y Java son aplicaciones independientes, cada una con su propio diseño, que comparten la misma base de datos. Un resultado guardado desde Java aparece en la clasificación de PHP.

## Estructura

```
.
├── index.html                  # Etapa 1 · Página de inicio
├── portal/
│   ├── activitats.html         # Actividades
│   ├── torneig.html            # Rondas y clasificación del torneo
│   ├── style.css               # Estilos comunes
│   └── PHP/index.php           # Etapa 2 · Actividades generadas con PHP
├── bdd/                        # Etapa 3 · Portal PHP con MariaDB
│   ├── public/                 #   Única carpeta publicada (index.php, resultats.php, style.css)
│   ├── src/funciones.php       #   Conexión PDO y cálculo de la clasificación (no publicado)
│   ├── sql/
│   │   ├── 01-esquema.sql      #   Base puntdejoc y tablas
│   │   ├── 02-datos.sql        #   Datos iniciales (los IDs son un contrato)
│   │   └── 03-consultas.sql    #   Consultas, UPDATE de prueba, restricciones y cuentas
│   ├── MODEL-DADES.md          #   Modelo de datos
│   └── README.md
├── java/                       # Etapa 4 · Gestor de torneos
│   ├── tornejos.war            #   Aplicación cerrada (versión SHA-256 en java/README.md)
│   ├── tornejos.xml.example    #   Contexto JNDI de ejemplo, sin credenciales
│   └── README.md
├── contenedores/               # Etapa 5 · Docker Compose
│   ├── compose.yaml            #   Servicios web, php, db y java
│   ├── .env.example            #   Las 3 claves que hay que rellenar (el .env real no se sube)
│   ├── Dockerfile, web/, db/, java/, php/, sql/, estatica/
│   └── README.md
├── api-js/                     # Ampliación · API JavaScript con Node.js
├── documentacion/
│   ├── recursos.md
│   └── evidencias/
│       ├── noelia/             #   Evidencias individuales de Noelia (encargos 1 a 5, capturas y uso de IA)
│       ├── marc/
│       └── aaron/
└── README.md
```

Las carpetas `documentacion/`, `sql/`, `src/` y `.git/` **nunca** se publican por HTTP.

## Requisitos

| Etapa | Paquetes (Ubuntu 24.04) |
|---|---|
| 1 | `apache2` |
| 2 | `php8.3-fpm` y los módulos de Apache `proxy` y `proxy_fcgi` |
| 3 | `mariadb-server`, `mariadb-client`, `php8.3-mysql` (pdo_mysql) |
| 4 | `openjdk-21-jdk` (o 17) y `tomcat10` (10.1) |
| 5 | Docker Engine, plugin Compose y Portainer CE (instalador `intalacionDockerCompose.sh`) |

En Fedora el servicio de Apache se llama `httpd` y la configuración está en `/etc/httpd/`.

## Despliegue

### 0. Clonar el repositorio

```sh
git clone https://github.com/noelia287/PuntoDeJuego_G5.git
cd PuntoDeJuego_G5
```

El repositorio es la copia de trabajo. Se edita aquí y después se copia a las carpetas que sirven los servidores.

### 1. Portal estático (Apache)

```sh
sudo apt update
sudo apt install apache2
sudo systemctl enable --now apache2
sudo cp -r index.html portal /var/www/html/
sudo chmod -R a+rX /var/www/html
```

Solo se copian `index.html` y `portal/`. Si se copiara la carpeta entera, `.git/`, `README.md` y `documentacion/` quedarían accesibles por HTTP.

En Fedora con SELinux hay que restaurar el contexto de los archivos copiados (sin desactivar SELinux) con `sudo restorecon -Rv /var/www/html`.

Comprobación: `curl -I http://localhost/` y `curl -I http://localhost/portal/style.css` devuelven `200 OK` (`text/html` y `text/css`).

### 2. PHP con PHP-FPM

```sh
sudo apt install php8.3-fpm
sudo a2enmod proxy proxy_fcgi
sudo a2enconf php8.3-fpm
sudo apache2ctl configtest
sudo systemctl reload apache2
```

Apache no ejecuta PHP (no se usa `mod_php`). Envía los `.php` a PHP-FPM por FastCGI a través del socket `/run/php/php8.3-fpm.sock`. Comprobación: http://localhost/portal/PHP/ muestra las actividades y la hora generada en el servidor.

### 3. Base de datos (MariaDB)

```sh
sudo apt install mariadb-server mariadb-client php8.3-mysql
sudo systemctl enable --now mariadb
sudo systemctl restart php8.3-fpm
sudo mariadb < bdd/sql/01-esquema.sql
sudo mariadb puntdejoc < bdd/sql/02-datos.sql
```

1. Cuenta de solo lectura para la web, con la contraseña propia de cada ordenador (ver el apartado 7 de `03-consultas.sql`): `portal_lectura@localhost` con `SELECT` sobre `puntdejoc.*`.
2. Proyecto fuera de la carpeta pública, publicando solo `public/`:

```sh
sudo mkdir -p /var/www/puntdejoc
sudo cp -r bdd/public bdd/src /var/www/puntdejoc/
```

```apache
# /etc/apache2/sites-enabled/000-default.conf (dentro del VirtualHost)
Alias /bdd /var/www/puntdejoc/public
<Directory /var/www/puntdejoc/public>
    Require all granted
</Directory>
```

3. Credenciales en el pool de PHP-FPM `/etc/php/8.3/fpm/pool.d/www.conf`, no con `export` en la terminal:

```ini
env[DB_HOST] = 127.0.0.1
env[DB_PORT] = 3306
env[DB_USER] = portal_lectura
env[DB_PASSWORD] = (contraseña local)
env[ALLOW_LAB_WRITE] = 0
```

```sh
sudo apache2ctl configtest
sudo systemctl reload apache2
sudo systemctl restart php8.3-fpm
```

Comprobación: http://localhost/bdd/ muestra la clasificación inicial Aina 3, Cris 1, Dani 1, Biel 0. `resultats.php` devuelve 403 y `src/funciones.php` no es accesible. Más detalle en [bdd/README.md](bdd/README.md).

### 4. Gestor de torneos (Tomcat)

```sh
sudo apt install openjdk-21-jdk tomcat10
```

1. Cuenta de MariaDB para Java (no root ni la cuenta de PHP): `SELECT` sobre `puntdejoc.*` y `UPDATE (resultat)` solo sobre `puntdejoc.partides`.
2. Contexto JNDI a partir de `java/tornejos.xml.example` en `/etc/tomcat10/Catalina/localhost/tornejos.xml`, con permisos `640 root:tomcat`. Las credenciales quedan fuera del WAR y fuera de Git.
3. Publicar el WAR:

```sh
sudo cp java/tornejos.war /var/lib/tomcat10/webapps/
sudo systemctl restart tomcat10
```

Comprobación: http://127.0.0.1:8080/tornejos/ muestra el torneo con 3 rondas y 6 partidas. Al guardar un resultado aquí, cambia la clasificación de http://localhost/bdd/. Tomcat escucha solo en 127.0.0.1. Más detalle en [java/README.md](java/README.md).

### 5. Contenedores (Docker Compose)

```sh
sudo bash intalacionDockerCompose.sh     # instalador descargado del material del encargo 5
cd contenedores
cp .env.example .env
chmod 600 .env
```

Se rellenan las 3 claves de `.env` (`DB_ROOT_PASSWORD`, `PHP_DB_PASSWORD`, `JAVA_DB_PASSWORD`), cada una con un valor distinto de `openssl rand -hex 16`. Después:

```sh
sudo docker compose config --quiet
sudo docker compose up --build -d db
sudo docker compose up --build -d web
sudo docker compose up --build -d java
sudo docker compose ps
```

| Servicio | Imagen base | Puerto en el anfitrión | Uso interno |
|---|---|---|---|
| web | `httpd:2.4` | `127.0.0.1:8081` | Apache -> `php:9000` |
| php | `php:8.3-fpm` | — | PHP -> `db:3306` |
| db | `mariadb:10.11` | — | volumen `dades` en `/var/lib/mysql` |
| java | `tomcat:10.1-jdk17-temurin` | `127.0.0.1:8082` | Java -> `db:3306` |

La base de los contenedores es **independiente** de la MariaDB nativa. Para parar sin perder datos se usa `sudo docker compose down` (nunca `down -v` ni `prune`, que borran el volumen). Portainer queda en https://localhost:9443. Más detalle en [contenedores/README.md](contenedores/README.md).

## Actualizar después de un cambio

```sh
git pull
sudo cp -r index.html portal /var/www/html/
sudo cp -r bdd/public bdd/src /var/www/puntdejoc/
```

En contenedores, los archivos se copian a la imagen con `COPY`. Si cambia `php/public/` hay que reconstruir `web` y `php` con `sudo docker compose up --build -d web`.

## Prueba rápida sin Apache

Para revisar la parte estática sin desplegar:

```sh
python3 -m http.server 8000 --bind 127.0.0.1
```

y visitar http://127.0.0.1:8000. Se detiene con Ctrl+C.

## Forma de trabajo

- Cada integrante trabaja en su clon con su propia identidad de Git (`user.name` y `user.email`).
- Antes de empezar se hace `git pull` para partir de la última versión.
- Commits pequeños y con mensajes que explican el cambio.
- No se suben credenciales (`.env`, `tornejos.xml` real, contraseñas del pool FPM) ni se crean repositorios anidados.
- Cada integrante documenta su despliegue en `documentacion/`.
