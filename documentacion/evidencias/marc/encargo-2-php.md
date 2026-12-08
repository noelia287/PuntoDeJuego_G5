# Evidencia individual 2 — Portal dinámico con PHP-FPM

**Marc Cirio** · [Enunciado](https://avazquezfpinf.github.io/daw2_0614/AEA2/encargo-2-php.html) · [Uso de IA](uso-ia.md)

## 1. Entorno y requisitos

- KDE neon (base Ubuntu 24.04), Apache 2.4.58 y PHP-FPM 8.3.6.
- Requisitos: el encargo 1 funcionando, `php-fpm` y los módulos `proxy` y `proxy_fcgi`.

## 2. Instalación

```bash
sudo apt install -y php-fpm
sudo a2enmod proxy_fcgi setenvif
sudo a2enconf php8.3-fpm
sudo systemctl reload apache2
```

URL: http://localhost/puntodejuego/portal/PHP/

Mi commit: `221957f` (página con `foreach` y `htmlspecialchars`).

## 3. Configuración

`Navegador → Apache :80 → socket → PHP-FPM → HTML`

Apache pasa los `.php` a PHP-FPM (`/etc/apache2/conf-enabled/php8.3-fpm.conf`), sin `mod_php` y sin abrir FPM a la red:

```apache
SetHandler "proxy:unix:/run/php/php8.3-fpm.sock|fcgi://localhost"
```

El código PHP se ejecuta en el servidor y el navegador solo recibe HTML. Las actividades son una lista dentro del código, no datos persistentes.

## 4. Pruebas

| Objetivo | Pasos | Esperado | Obtenido | Conclusión |
|---|---|---|---|---|
| Acceso por Apache | `curl` a la carpeta `PHP/` | 200 `text/html` | 200 `text/html` | El documento inicial es el PHP |
| Contenido generado | Añadir una actividad temporal a la lista y quitarla | Un bloque más sin tocar la plantilla | 2 → 3 → 2 bloques | El bucle genera el HTML |
| Respuesta dinámica | Dos peticiones separadas | Hora distinta | 17:47:32 y 17:47:34 (UTC) | Se genera en cada petición |
| Código oculto | Buscar `<?php` en la respuesta | No aparece | No aparece | El navegador recibe HTML |

## 5. Incidencia: los `.php` daban 503

- **Diagnóstico:** Apache registraba `AH02454` (no existía el socket) y PHP-FPM `syntax error` en `pool.d/www.conf`.
- **Causa:** un error de sintaxis al editar `www.conf`.
- **Solución:** corregir el archivo y `sudo systemctl restart php8.3-fpm`.
- **Recuperación:** PHP-FPM volvió a arrancar.

## 6. Uso de IA

La IA (Claude) me ayudó con los errores, ejecutó las pruebas y redactó este documento. Detalle en [uso-ia.md](uso-ia.md).
