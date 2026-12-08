# Evidencias individuales · Encargo 3 · Datos y clasificación con MariaDB · Aaron

## 1. Entorno

| Elemento | Valor |
|---|---|
| MariaDB | 10.11.19-MariaDB (imagen `mariadb:10.11`) |
| Dónde se ejecuta | Contenedor Podman `mariadb` (rootful, política `always`) |
| Escucha | `127.0.0.1:3306`, solo en local |
| Datos | Volumen Podman `mariadb_data` montado en `/var/lib/mysql` |
| Base | `puntdejoc`, `utf8mb4` / `utf8mb4_unicode_ci` |
| PHP | 8.4.27 con `pdo_mysql`, PHP-FPM por socket |

En Fedora no instalé MariaDB como servicio del sistema: lo ejecuto en un contenedor Podman para no mezclar sus datos con los del entorno Docker Compose. Son dos bases independientes.

## 2. Cómo funciona

```
Navegador -> Apache :80 (/bdd/) -> PHP-FPM -> PDO -> MariaDB 127.0.0.1:3306 -> volumen mariadb_data
```

Quien envía el SQL es PHP con PDO. PHP es el cliente de MariaDB; el navegador nunca se conecta a la base. `mariadbd` es el servidor que guarda los datos y el volumen `mariadb_data` es donde persisten.

PHP usa la cuenta `puntdejoc`, que solo tiene `SELECT`. La cuenta `puntdejoc_java` se usa desde Tomcat y solo puede leer y actualizar el resultado de las partidas.

## 3. Configuración

Las credenciales van en el pool de FPM (`/etc/php-fpm.d/www.conf`):

```ini
env[DB_HOST] = 127.0.0.1
env[DB_PORT] = 3306
env[DB_USER] = puntdejoc
env[DB_PASSWORD] = ***
env[ALLOW_LAB_WRITE] = 0
```

La base se crea con los scripts de `bdd/sql/`:

- `01-esquema.sql`: crea `puntdejoc` y las tablas en orden de dependencias: `jocs` → `activitats` → `inscripcions` y `rondes` → `partides`.
- `02-datos.sql`: carga los datos iniciales con IDs fijos.
- `03-consultas.sql`: consultas de comprobación.

El ranking lo calcula PHP en cada petición con `classificacio()`: victoria 3 puntos, empate 1, derrota 0; las partidas pendientes no cuentan.

## 4. Pruebas

```
$ sudo podman ps --format "{{.Names}}  {{.Image}}  {{.Status}}"
mariadb  docker.io/library/mariadb:10.11  Up 44 minutes

$ mysql -h 127.0.0.1 -P 3306 -u puntdejoc -p
Enter password: ********

version
10.11.19-MariaDB-ubu2204

id  titol                estat
1   Tarde de juegos      oberta
2   Liga de demostración en_curs
3   Torneo de damas      oberta

id  resultat
1   A
2   E
3   NULL
4   NULL
5   NULL
6   NULL
```

| Prueba | Esperado | Obtenido |
|---|---|---|
| Conexión PDO desde PHP | 200 | 200 |
| Actividades | 3 registros | 3 registros |
| Clasificación inicial | Aina 3, Cris 1, Dani 1, Biel 0 | Correcto |
| Partida 3 | Pendiente (`NULL`) | `NULL` |
| Reinicio del contenedor | Los datos siguen | Correcto |
| Base de Compose | No cambia la nativa | Nativa sigue con partida 3 `NULL` |

La última prueba es la importante: la base nativa y la de Docker Compose son distintas. Al registrar un resultado en la base de contenedores, la nativa siguió con la partida 3 pendiente.

## 5. Decisión: Podman en Fedora

Fedora ya trae Podman y no necesita un demonio adicional. Usé un contenedor rootful con política de reinicio `always`; el servicio `podman-restart.service` vuelve a arrancar los contenedores con esa política al iniciar la sesión.

```
$ sudo podman inspect mariadb --format '{{.HostConfig.RestartPolicy.Name}}'
always

$ systemctl is-active podman-restart.service
active
```

Los datos no están en `/var/lib/mysql` del anfitrión, sino en el volumen `mariadb_data`. Por eso no se mezclan con el volumen `aea2-contenedores_dades` de Docker Compose, que se monta en el mismo `/var/lib/mysql` pero dentro de otro contenedor.

## 6. Capturas

Están en la carpeta [`capturas-encargo3/`](capturas-encargo3/):

1. [`01-ranking-php-nativo.png`](capturas-encargo3/01-ranking-php-nativo.png): clasificación calculada por PHP con los datos de MariaDB nativa.
2. [`02-mariadb-consultas.png`](capturas-encargo3/02-mariadb-consultas.png): versión de MariaDB, actividades y partidas consultadas con `mysql`; la partida 3 aparece pendiente.

## 7. Fuentes

- Enunciado del encargo 3.
- `bdd/sql/01-esquema.sql`, `02-datos.sql` y `bdd/src/funciones.php`.
- Documentación de MariaDB y de Podman en Fedora.
