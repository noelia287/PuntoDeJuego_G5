# Intercambio de proyectos · Noelia Gonzalez

He montado en mi equipo el proyecto de otro grupo, [PortalDeJuegos_EBJ](https://github.com/Eriiicc03/PortalDeJuegos_EBJ), sin borrar ni modificar el mío.

**Resultado: realizado correctamente.** Los dos proyectos funcionan a la vez en local con Docker.

- Rama utilizada: `eric/master` (commit `b268855`), la que su README indica como entrega final.
- Carpeta: `~/PortalDeJuegos_EBJ`, separada de la mía (`~/PuntoDeJuego_G5`).

## 1. Problema encontrado

Su `compose.yaml` usa el mismo nombre de proyecto (`aea2-contenedores`) y los mismos puertos (8081 y 8082) que el mío. Si lo arrancaba tal cual, Docker habría sustituido mis contenedores y habría usado el volumen de mi base de datos.

Lo solucioné con configuración local, sin cambiar sus archivos:

| | Mi proyecto | Proyecto del otro grupo |
|---|---|---|
| Nombre en Docker | `aea2-contenedores` | `portal-ebj` |
| Portal | `http://127.0.0.1:8081/` | `http://127.0.0.1:8091/` |
| Gestión de torneos (Java) | `http://127.0.0.1:8082/tornejos/` | `http://127.0.0.1:8092/tornejos/` |
| Base de datos | Volumen `aea2-contenedores_dades` | Volumen `portal-ebj_dades` |

## 2. Pasos

**Descargar el proyecto y preparar las contraseñas** (el script crea `contenedores/.env`, que no se sube a Git):

```bash
cd ~
git clone https://github.com/Eriiicc03/PortalDeJuegos_EBJ.git
cd PortalDeJuegos_EBJ
git checkout eric/master
bash scripts/preparar-docker.sh
```

**Separarlo de mi proyecto:**

```bash
echo 'COMPOSE_PROJECT_NAME=portal-ebj' >> contenedores/.env
```

Además, el archivo local `contenedores/compose.override.yaml` cambia los puertos a 8091 y 8092 y adapta los enlaces del menú. Docker Compose lo carga automáticamente junto a `compose.yaml`.

**Arrancar los dos proyectos:**

```bash
sudo docker compose --project-directory ~/PortalDeJuegos_EBJ/contenedores up --build -d
sudo docker compose --project-directory ~/PuntoDeJuego_G5/contenedores up -d
```

Cada proyecto tiene cuatro servicios: `web` (Apache), `php` (PHP-FPM), `db` (MariaDB) y `java` (Tomcat).

## 3. Comprobaciones

| Prueba | Obtenido | Correcto |
|---|---|---|
| Su web estática (encargo 1) | 200 | ✅ |
| Su web PHP (encargo 2) | 200 | ✅ |
| Su portal con MariaDB (encargo 3) | 200, muestra las 3 actividades | ✅ |
| Su gestión de torneos en Java (encargo 4) | 200, muestra las 6 partidas | ✅ |
| Su página de Docker (encargo 5) | 200 | ✅ |
| Su `resultats.php` | 403, desactivado a propósito | ✅ |
| Mi portal y mi aplicación Java | 200 con los dos proyectos encendidos | ✅ |
| Bases de datos separadas | Aina / Cris: victoria de Cris en la mía, pendiente en la suya | ✅ |

## 4. Observaciones

- He optado por montarlo con Docker, usando el script `preparar-docker.sh` de Eric. Su documentación ofrece las dos opciones (Docker e instalación nativa) y recomienda Docker. Los servicios son los mismos (Apache, PHP, MariaDB y Tomcat), pero dentro de contenedores, así que no he tenido que tocar ni borrar mis archivos de `/var/www/html`.
- Lo he ejecutado todo en local, en mi equipo, y todos los encargos cargan correctamente.
- Para instalarlo sin Docker, en un equipo Ubuntu sin otro proyecto bastaría con instalar los paquetes de su guía y ejecutar `bash scripts/instalar.sh`, que monta el portal con Apache, PHP y MariaDB. La aplicación Java se añade después en Tomcat. Según su documentación, esta opción está probada y también funciona. Yo no la he ejecutado porque usa `/var/www/html` y la base `puntdejoc`, igual que mi proyecto.

## 5. Uso de IA

He hecho el intercambio con la ayuda de Claude Code, que me ha guiado en el proceso, ha preparado parte de la configuración y me ha ayudado a escribir este documento. Yo he construido y arrancado los dos proyectos con Docker.
