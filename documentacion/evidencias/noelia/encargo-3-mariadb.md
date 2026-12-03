# Evidencias individuales · Encargo 3 · Datos y clasificación con MariaDB · Noelia Gonzalez

## 1. Entorno

| Elemento | Valor |
|---|---|
| MariaDB | 10.11.14, servicio `mariadb`, escucha solo en `127.0.0.1:3306` |
| Datos | `/var/lib/mysql/` (InnoDB) |
| Base | `puntdejoc` en `utf8mb4` |
| PHP | 8.3 con `pdo_mysql`, PHP-FPM por socket |

## 2. Cómo funciona

```
Navegador -> Apache :80 (/bdd/) -> PHP-FPM -> PDO -> MariaDB 127.0.0.1:3306 -> /var/lib/mysql
```

- Quien envía el SQL es PHP con PDO. PHP es el cliente de MariaDB, el navegador nunca se conecta a la base.
- `mariadbd` es el servidor (el servicio que guarda los datos). `mariadb` en la terminal y PDO son clientes.
- PHP usa la cuenta `portal_lectura`, que solo tiene `SELECT`.
- El ranking se conserva tras reiniciar porque los datos están en disco y PHP lo recalcula en cada petición.

## 3. Configuración

El proyecto está fuera de la carpeta pública, en `/var/www/puntdejoc/{public,src}`, y solo publico `public/`:

```apache
Alias /bdd /var/www/puntdejoc/public
<Directory /var/www/puntdejoc/public>
    Require all granted
</Directory>
```

Las credenciales van en el pool de FPM (`/etc/php/8.3/fpm/pool.d/www.conf`). Con `export` en la terminal no funcionaría, porque FPM lo arranca systemd y no hereda mi shell.

```ini
env[DB_HOST] = 127.0.0.1
env[DB_PORT] = 3306
env[DB_USER] = portal_lectura
env[DB_PASSWORD] = ***
env[ALLOW_LAB_WRITE] = 0
```

Scripts en `bdd/sql/`:

- `01-esquema.sql`: crea la base y las tablas en este orden: `jocs` -> `activitats` -> `inscripcions` y `rondes` -> `partides`. Una clave foránea solo puede apuntar a una tabla que ya existe.
- `02-datos.sql`: datos iniciales con IDs fijos.
- `03-consultas.sql`: actividades abiertas, participantes del torneo 2, partidas pendientes, el UPDATE de prueba y las restricciones.

Si los vuelvo a ejecutar no se duplica nada: `CREATE DATABASE` falla si la base existe y los `INSERT` fallan por clave duplicada. Para empezar de cero haría `DROP DATABASE puntdejoc` y volvería a cargar 01 y 02.

## 4. Pasos

```bash
sudo apt install mariadb-server mariadb-client php8.3-mysql
sudo systemctl enable --now mariadb
sudo mariadb < bdd/sql/01-esquema.sql
sudo mariadb puntdejoc < bdd/sql/02-datos.sql
sudo mariadb      # CREATE USER 'portal_lectura'@'localhost' y GRANT SELECT ON puntdejoc.*
sudo cp -r bdd/public bdd/src /var/www/puntdejoc/
sudo nano /etc/php/8.3/fpm/pool.d/www.conf
sudo apache2ctl configtest
sudo systemctl reload apache2
sudo systemctl restart php8.3-fpm
```

## 5. Cuenta web

```
CURRENT_USER(): portal_lectura@localhost
GRANT USAGE ON *.* TO `portal_lectura`@`localhost` IDENTIFIED BY PASSWORD '***'
GRANT SELECT ON `puntdejoc`.* TO `portal_lectura`@`localhost`
Tablas: activitats, inscripcions, jocs, partides, rondes
Registros: jocs 3, activitats 3, inscripcions 4, rondes 3, partides 6
UPDATE partides ... -> ERROR 1142 UPDATE command denied to user 'portal_lectura'@'localhost'
```

## 6. Pruebas

| # | Prueba | Esperado | Obtenido |
|---|---|---|---|
| 1 | Portal inicial `/bdd/` | Aina 3, Cris 1, Dani 1, Biel 0 (posiciones 1, 2, 2, 4) | Aina 3, Cris 1, Dani 1, Biel 0 (1, 2, 2, 4) |
| 2 | `UPDATE partides SET resultat='B' WHERE id=3` | Cris primero con 4 | Cris 4, Aina 3, Dani 1, Biel 0 |
| 3 | Reiniciar MariaDB y FPM | Sigue Cris 4 | Sigue Cris 4 |
| 4 | UPDATE con `portal_lectura` | Rechazado | ERROR 1142 |
| 5a | Actividad con un juego que no existe | Error de FK | ERROR 1452 |
| 5b | Actividad con `places = 0` | Error de CHECK | ERROR 4025 |
| 5c | "Aina" repetida en la actividad 2 | Error de UNIQUE | ERROR 1062 `Duplicate entry '2-Aina'` |
| 5d | Partida de 1 contra 1 | Error de CHECK | ERROR 4025 |
| 6 | `/src/funciones.php` y `/bdd/../src/funciones.php` | No descargable | 404 |
| 7 | `/bdd/resultats.php` | 403 | 403 |
| 8 | MariaDB parada | 503 | 503 |
| 9 | MariaDB arrancada otra vez | 200 | 200 |

Después de las pruebas de restricciones seguía habiendo 3 actividades y 6 partidas, no se había colado nada. El 403 de `resultats.php` lo devuelve la propia aplicación porque `ALLOW_LAB_WRITE` es 0.

## 7. Incidencia: MariaDB parada

Paré MariaDB y `/bdd/` empezó a dar 503 con el mensaje "No se puede consultar la base de datos". En el log de Apache salía:

```
[proxy_fcgi:error] [client 127.0.0.1:36234] AH01071: Got error 'PHP message: SQLSTATE[HY000] [2002] Connection refused'
```

`Connection refused` quiere decir que no hay nadie escuchando en el 3306. Este 503 lo genera PHP al fallar la conexión, y el mensaje llega al log de Apache a través de FPM. Lo arreglé con `sudo systemctl start mariadb` y la página volvió a dar 200.

## 8. Fuentes

- Enunciado del encargo 3: https://avazquezfpinf.github.io/daw2_0614/AEA2/encargo-3-mariadb.html
- Teoría *06-mariadb*.
- `03-bdd.zip`: prototipo del portal PHP y modelo de datos.
- `puntodejuego-sql-inicial.md`: SQL de creación y carga de la base.
- `MODEL-DADES.md`: modelo de datos.

## 9. Uso de IA

Las pruebas las hice yo en mi equipo. Usé un asistente de IA (Claude) para que me guiara, me preparara los comandos de prueba, revisara mis resultados y me ayudara a redactar esta evidencia. El detalle y el prompt están en [uso-ia.md](uso-ia.md).
