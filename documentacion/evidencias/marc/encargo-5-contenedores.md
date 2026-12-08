# Evidencia individual 5 — Despliegue en contenedores

**Marc Cirio** · [Enunciado](https://avazquezfpinf.github.io/daw2_0614/AEA2/encargo-5-contenedores.html) · [Uso de IA](uso-ia.md)

## 1. Entorno e instalación

- KDE neon (base Ubuntu 24.04), Docker 29.10.1 y Compose 5.8.1.
- Instalación con el script del enunciado, que añade Docker, Compose y Portainer:

```bash
sudo bash intalacionDockerCompose.sh
```

Portainer queda en https://localhost:9443.

## 2. Servicios

```
Navegador → web 127.0.0.1:8081 → php:9000 → db:3306 → volumen dades
Navegador → java 127.0.0.1:8082 ──────────→ db:3306
```

Los cuatro servicios comparten la red `aea2-contenedores_aplicacion` y se encuentran por su nombre. Solo se publican 8081 y 8082; los puertos 9000 y 3306 no son accesibles desde mi equipo. Los datos se guardan en el volumen `aea2-contenedores_dades`, así que sobreviven al borrar los contenedores.

## 3. Procedimiento

Web estática, en un contenedor suelto:

```bash
cd contenedores
sudo docker run -d --name aea2-apache -p 127.0.0.1:8081:80 --mount type=bind,source="$(pwd)/estatica",target=/usr/local/apache2/htdocs,readonly httpd:2.4
sudo docker rm -f aea2-apache     # al terminar, libera el puerto 8081
```

Los cuatro servicios:

```bash
cp .env.example .env     # rellenar las tres claves; no se sube a Git
chmod 600 .env
sudo docker compose config --quiet
sudo docker compose up --build -d
sudo docker compose ps
```

## 4. Web estática: Apache nativo y contenedor

| Prueba | Nativo | Contenedor |
|---|---|---|
| Inicio, actividades y torneo | 200 | 200 |
| Ruta inexistente | 404 | 404 |
| Navegación | Sin cambiar de servidor | Se mantiene en 8081 |
| Aspecto | Estilo actual | Estilo anterior: `contenedores/estatica/` es otra copia |

**Captura 1.** La web estática servida por el contenedor en el puerto 8081.

![Captura 1](capturas-evidencia-5/01-estatica-puerto8081.png)

**Captura 2.** `aea2-apache` en ejecución: imagen `httpd:2.4`, puerto 8081 → 80 y la carpeta `estatica` montada.

![Captura 2](capturas-evidencia-5/02-portainer-aea2-apache.png)

**Captura 3.** Registros del contenedor: `GET /` devuelve 200 y `/noexiste.html` 404.

![Captura 3](capturas-evidencia-5/03-logs-aea2-apache.png)

## 5. Pruebas

| Objetivo | Pasos | Esperado | Obtenido | Conclusión |
|---|---|---|---|---|
| Papel del montaje | Añadir una línea a `estatica/index.html` y recargar | Aparece sin recrear | Aparece | El contenedor lee la carpeta de mi equipo |
| Parar y arrancar | Stop y Start de `aea2-apache` en Portainer | Deja de responder y vuelve | Igual | Cambia la disponibilidad, no el archivo |
| Cuatro servicios | `docker compose ps` | Todos activos y `db` healthy | Igual | El entorno arranca |
| Java → PHP | Guardar victoria de Cris contra Aina en 8082 | Cris suma 3 | Cris pasa de 1 a 4 | Comparten la base |
| Persistencia | `docker compose down` y `up -d` | Se conserva | Cris sigue con 4 | Los datos están en el volumen |
| Base parada | `docker compose stop db` y `curl` a 8081 | Error controlado | 503 | PHP avisa sin mostrar datos internos |
| Recuperación | `docker compose start db` | 200 | 200 | El portal se recupera solo |
| Independencia | Abrir http://localhost/bdd/ (nativo) | Sin los cambios del contenedor | Cris 3 (contenedor: 4) | Son dos bases distintas |

Antes de la prueba Java → PHP ya había cambiado Aina / Biel a victoria de Biel, por eso la clasificación de partida no es la inicial.

**Captura 4.** `web`, `php`, `java` en ejecución y `db` en estado healthy. `portainer` es la herramienta de administración.

![Captura 4](capturas-evidencia-5/04-containers.png)

**Captura 5.** La red del proyecto con los cuatro servicios conectados.

![Captura 5](capturas-evidencia-5/05-red.png)

**Captura 6.** Uso del volumen `aea2-contenedores_dades`: solo `db` lo monta, en `/var/lib/mysql` (las demás filas no tienen ruta de montaje).

![Captura 6](capturas-evidencia-5/06-volumen.png)

**Captura 7.** Clasificación antes de guardar: Cris tiene 1 punto.

![Captura 7](capturas-evidencia-5/07-php-antes.png)

**Captura 8.** En Java, Aina / Cris queda con resultado `B` (gana Cris).

![Captura 8](capturas-evidencia-5/08-tomcat-guardado.png)

**Captura 9.** El portal PHP muestra a Cris con 4 puntos.

![Captura 9](capturas-evidencia-5/09-php-despues.png)

**Captura 10.** Registros de `web`: `GET /` responde 200; `/torneig.html` responde 404 porque ahí no existe.

![Captura 10](capturas-evidencia-5/10-logs-web.png)

**Captura 11.** Tras `down` y `up -d`, la clasificación es la misma.

![Captura 11](capturas-evidencia-5/11-persistencia.png)

## 6. Incidencias

**Base parada (provocada).**

- **Diagnóstico:** el portal responde 503 y `docker compose logs php` muestra `getaddrinfo for db failed`.
- **Causa:** al parar `db`, su nombre deja de resolverse en la red.
- **Solución:** `sudo docker compose start db`.
- **Recuperación:** el portal vuelve a responder 200.

**404 en `/torneig.html`.** Tras levantar los cuatro servicios, el 8081 ya no sirve la web estática sino el portal PHP, así que esa página no existe. El torneo se gestiona en http://127.0.0.1:8082/tornejos/.

## 7. Uso de IA

La IA (Claude) me guió en los pasos, creó el `.env` con claves aleatorias, comparó las respuestas HTTP, revisó las capturas y redactó este documento. Detalle en [uso-ia.md](uso-ia.md).
