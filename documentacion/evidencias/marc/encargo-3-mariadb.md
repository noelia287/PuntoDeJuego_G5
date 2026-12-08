# Evidencia individual 3 — Datos y clasificación con MariaDB

**Marc Cirio** · [Enunciado](https://avazquezfpinf.github.io/daw2_0614/AEA2/encargo-3-mariadb.html) · [Uso de IA](uso-ia.md)

## 1. Entorno y requisitos

- KDE neon (base Ubuntu 24.04), Apache 2.4.58, PHP-FPM 8.3.6 y MariaDB 10.11.14.
- Requisitos: el encargo 2 funcionando, `mariadb-server` y `php-mysql`.

## 2. Instalación

```bash
sudo apt install mariadb-server
sudo systemctl start mariadb
sudo apt install -y php-mysql
```

La base `puntdejoc` se crea con los scripts de [`bdd/sql/`](../../../bdd/sql/) (`01-esquema.sql` y `02-datos.sql`).

## 3. Configuración

`Navegador → Apache → PHP-FPM → PDO → MariaDB 127.0.0.1:3306`

Cuenta de solo lectura para la web:

```sql
CREATE USER 'portal_lectura'@'localhost' IDENTIFIED BY '<contraseña>';
GRANT SELECT ON puntdejoc.* TO 'portal_lectura'@'localhost';
```

Variables en `/etc/php/8.3/fpm/pool.d/www.conf`:

```ini
env[DB_HOST] = 127.0.0.1
env[DB_PORT] = 3306
env[DB_USER] = portal_lectura
env[DB_PASSWORD] = <contraseña>
env[ALLOW_LAB_WRITE] = 0
```

Solo se publica `public/`; `src/` queda fuera del alcance web (`/etc/apache2/conf-available/puntdejoc.conf`):

```apache
Alias /bdd /var/www/puntdejoc/public
<Directory /var/www/puntdejoc/public>
    Require all granted
</Directory>
```

URL: http://localhost/bdd/

PHP es quien envía el SQL, mediante PDO. El cliente `mariadb` es solo una herramienta para hablar con el servidor, que es quien guarda los datos en disco: por eso el ranking se conserva al reiniciar. La clasificación se calcula en cada petición a partir de `partides` (victoria 3, empate 1).

## 4. Pruebas

| Objetivo | Pasos | Esperado | Obtenido | Conclusión |
|---|---|---|---|---|
| Portal inicial | Abrir `/bdd/` | 3 actividades; Aina 3, Cris 1, Dani 1, Biel 0 | Igual, posiciones 1, 2, 2 y 4 | Lee la base |
| Cambio por SQL | `UPDATE` de la partida 3 a `B` (como administrador) | Cris lidera con 4 | Cris 4, Aina 3 | La web refleja la base sin tocar el PHP |
| Persistencia | Reiniciar MariaDB y PHP-FPM | Se mantiene | Cris sigue con 4 | Los datos están en disco |
| Permisos mínimos | `UPDATE` con `portal_lectura` | Rechazado | `ERROR 1142 UPDATE command denied` | La web solo puede leer |
| Juego inexistente | `INSERT` con `joc_id` 99 | Rechazado | `ERROR 1452` | Actúa la clave foránea |
| Plazas a 0 | `INSERT` con `places` 0 | Rechazado | `ERROR 4025` | Actúa el `CHECK` |
| Alias repetido | Inscribir otra vez a Aina | Rechazado | `ERROR 1062` | Actúa el `UNIQUE` |
| Jugar contra uno mismo | `INSERT` de partida 1 contra 1 | Rechazado | `ERROR 4025` | Actúa el `CHECK` |
| Escritura desactivada | `curl` a `/bdd/resultats.php` | 403 | 403 | Correcto |
| Código protegido | `curl` a `/bdd/src/funciones.php` | No accesible | 404 | `src/` no se publica |

## 5. Incidencias

**Provocada: MariaDB parada.**

- **Provocación:** `sudo systemctl stop mariadb`.
- **Diagnóstico:** el portal responde 503 y `error.log` muestra `SQLSTATE[HY000] [2002] Connection refused`.
- **Solución:** `sudo systemctl start mariadb`.
- **Recuperación:** 200 y la clasificación vuelve a verse.

**Real: `Access denied for user 'puntdejoc'@'localhost'`.** El pool no definía las variables `DB_...` y el código usaba el usuario por defecto. Se resolvió con la configuración del apartado 3.

**Real: `could not find driver`.** Faltaba el controlador. Se resolvió con `sudo apt install -y php-mysql`.

## 6. Uso de IA

La IA (Claude) me ayudó con los errores, preparó el script de configuración y pruebas que ejecuté, y redactó este documento. Detalle en [uso-ia.md](uso-ia.md).
