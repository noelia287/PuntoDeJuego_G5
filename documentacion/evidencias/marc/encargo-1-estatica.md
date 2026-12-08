# Evidencia individual 1 — Portal estático con Apache

**Marc Cirio** · [Enunciado](https://avazquezfpinf.github.io/daw2_0614/AEA2/encargo-1-estatica.html) · [Uso de IA](uso-ia.md)

## 1. Entorno y requisitos

- KDE neon (base Ubuntu 24.04), Apache 2.4.58 y Git 2.43.0.
- Requisitos: `apache2`, Git y el puerto 80 libre. No hace falta PHP ni MariaDB.

## 2. Despliegue

```bash
sudo apt install -y apache2
git clone https://github.com/noelia287/PuntoDeJuego_G5.git
cd PuntoDeJuego_G5
mkdir /var/www/html/puntodejuego
cp -r index.html portal /var/www/html/puntodejuego/
chmod -R a+rX /var/www/html/puntodejuego
```

URL: http://localhost/puntodejuego/

Mis commits: `091521c` (estilos) y `8fe4b46` (logo).

## 3. Configuración

`Navegador → Apache :80 → archivos HTML y CSS`

| Elemento | Valor |
|---|---|
| Servicio | `apache2` |
| Puerto | `Listen 80` en `/etc/apache2/ports.conf` |
| Raíz | `DocumentRoot /var/www/html` en `000-default.conf` |
| Logs | `/var/log/apache2/access.log` y `error.log` |
| Permisos | Carpetas `775` y archivos `664`: Apache puede leerlos |

`index.html` es el inicio, `activitats.html` las actividades, `torneig.html` el torneo de demostración y `style.css` los estilos.

## 4. Pruebas

| Objetivo | Pasos | Esperado | Obtenido | Conclusión |
|---|---|---|---|---|
| Apache activo | `systemctl status apache2` y `ss -ltn` | Activo en el puerto 80 | `active (running)`, `*:80` | Correcto |
| Páginas | `curl` a inicio, actividades y torneo | 200 `text/html` | 200 `text/html` | Se sirven bien |
| Estilos | `curl` a `portal/style.css` | 200 `text/css` | 200 `text/css` | El CSS carga |
| Ruta inexistente | `curl` a `noexiste.html` | 404 | 404 | Apache responde, el archivo no existe |
| Reinicio | `systemctl restart apache2` y `curl` al portal | Activo y 200 | `active` y 200 | El portal vuelve a responder |

Línea de `access.log` de la ruta inexistente:

```
::1 - - [...] "GET /puntodejuego/noexiste.html HTTP/1.1" 404 432 "-" "curl/8.5.0"
```

## 5. Incidencia provocada: CSS con 403

- **Provocación:** `chmod o-r portal/style.css` en la carpeta desplegada.
- **Diagnóstico:** `error.log` muestra `AH00132: file permissions deny server access`.
- **Solución:** `chmod o+r portal/style.css`.
- **Recuperación:** el CSS vuelve a responder 200.

## 6. Uso de IA

La IA (Claude) desplegó la copia, ejecutó las pruebas y la incidencia, y redactó este documento. Detalle en [uso-ia.md](uso-ia.md).
