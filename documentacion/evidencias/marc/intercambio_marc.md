# Puesta en marcha del proyecto de mi compañero junto al mío

| Proyecto | Carpeta | Web | Java |
|---|---|---|---|
| Mío | `/var/www/html/PuntoDeJuego_G5` | http://127.0.0.1:8081/ | http://127.0.0.1:8082/tornejos/ |
| Compañero | `/var/www/html/PortalDeJuegos_EBJ` | http://127.0.0.1:8083/ | http://127.0.0.1:8084/tornejos/ |

## Ya estaba instalado

Apache, PHP 8.3, MariaDB, Tomcat 10, Java 21, Docker y Docker Compose. **No hay que instalar ningún paquete** (me salto el paso 1 de su guía). El puerto de Portainer (9443) ya estaba en marcha, así que tampoco lo creo otra vez.

## Pasos

Todos los pasos están hechos.

**1. Clonar su repositorio** en `/var/www/html/PortalDeJuegos_EBJ`.

**2. Cambiar a la rama de entrega**, que evita que Docker choque con la red del instituto.

```bash
cd /var/www/html/PortalDeJuegos_EBJ
git switch eric/master
```

**3. Cambiar sus puertos** para que los dos proyectos puedan estar encendidos a la vez: 8081 → 8083 y 8082 → 8084. Archivos: `compose.yaml`, menús, `docker.php`, `comprobar.sh` y `contenedores/README.md`. Las guías de `docs/` siguen con los puertos antiguos.

**4. Crear sus contraseñas** (se guardan en `contenedores/.env`; no borrarlo ni subirlo a Git).

```bash
bash scripts/preparar-docker.sh
```

**5. Encender mi proyecto.**

```bash
cd /var/www/html/PuntoDeJuego_G5/contenedores
sudo docker compose up -d
```

**6. Encender el suyo.** `-p portal-eric` le da otro nombre, para que no sustituya mis contenedores ni use mi base de datos.

```bash
cd /var/www/html/PortalDeJuegos_EBJ/contenedores
sudo docker compose -p portal-eric up --build -d
```

**7. Comprobar.**

```bash
cd /var/www/html/PortalDeJuegos_EBJ
bash scripts/comprobar.sh
```

## Qué evitar, porque ya lo tenía montado

- `scripts/instalar.sh`: puede cambiar la configuración de PHP-FPM que usa mi `/bdd`.
- `sql/01-creacion.sql` y `sql/02-carga.sql`: la base `puntdejoc` ya existe.
- Copiar su `tornejos.xml` y su WAR a Tomcat: sobrescribiría mi configuración.
- `docker compose up` sin `-p portal-eric` en su carpeta: se mezcla con mi proyecto.
- `docker compose down -v` y `docker system prune`: borran bases de datos.

Su portal nativo ya funciona sin instalar nada: http://localhost/PortalDeJuegos_EBJ/public/index.php. Comparte la base de datos con el mío.
