# Evidencia individual 4 — Gestor de torneos en Tomcat

**Marc Cirio** · [Enunciado](https://avazquezfpinf.github.io/daw2_0614/AEA2/encargo-4-java.html) · [Uso de IA](uso-ia.md)

## 1. Entorno y requisitos

- KDE neon (base Ubuntu 24.04), OpenJDK 21, Tomcat 10.1 y MariaDB 10.11.14.
- Requisitos: la base `puntdejoc`, JDK, `tomcat10` y el controlador JDBC de MariaDB.

## 2. Despliegue

```bash
sudo apt install openjdk-21-jdk tomcat10
sudo nano /etc/tomcat10/server.xml
sudo nano /etc/tomcat10/Catalina/localhost/tornejos.xml
sudo chown root:tomcat /etc/tomcat10/Catalina/localhost/tornejos.xml
sudo chmod 640 /etc/tomcat10/Catalina/localhost/tornejos.xml
sudo ln -s /usr/share/java/mariadb-java-client.jar /usr/share/tomcat10/lib/
sudo cp java/tornejos.war /var/lib/tomcat10/webapps/
```

URL: http://127.0.0.1:8080/tornejos/

## 3. Configuración

`Navegador → Tomcat 127.0.0.1:8080 → /tornejos (WAR) → JDBC → MariaDB`

Las credenciales se leen por JNDI desde `tornejos.xml` (`jdbcUrl`, `jdbcUser`, `jdbcPassword`), fuera del WAR y de Git.

## 4. Pruebas

| Objetivo | Pasos | Esperado | Obtenido | Conclusión |
|---|---|---|---|---|
| Tomcat local | `ss -ltn` y `curl` a `/tornejos/` | 200 en `127.0.0.1:8080` | 200 | Solo accesible desde mi equipo |
| Versión del WAR | `sha256sum` del repositorio y del desplegado | Iguales | `9777a162…` en los dos | Es la versión común |
| Torneo 2 | Abrir `?torneo=2` | 3 rondas y 6 partidas | 3 rondas y 6 partidas | Lee la base |
| Guardar resultado | Registrar un resultado desde la web | Se guarda | `POST` 303 y recarga 200 | Escribe en la base |
| Cambio visible en PHP | En Java, cambiar Cris / Dani (ronda 1) de empate a victoria de Cris y recargar `/bdd/` | Cris pasa de 1 a 3 puntos y Dani de 1 a 0 | Cris 3, Dani 0 (`POST` 303) | Java y PHP comparten la base |
| Ruta inexistente | `curl` a `/tornejos/noexiste` | 404 | 404 | Correcto |
| Archivos internos | `curl` a `WEB-INF/web.xml` | No descargable | 404 | Protegido |
| Reinicio de Tomcat | `systemctl restart tomcat10` y abrir la aplicación | Activo y 200 | `active` y 200 | Vuelve a responder |
| Permisos de la cuenta Java | `SHOW GRANTS FOR 'tornejos_java'@'localhost'` | Leer y cambiar solo resultados | `SELECT` y `UPDATE (resultat)` en `partides` | No puede borrar tablas |

## 5. Incidencia: `/tornejos/` daba 404

- **Diagnóstico:** el log decía `The main resource set specified [.../webapps/tornejos] is not a directory or war file`.
- **Causa:** Tomcat leyó `tornejos.xml` antes de que el WAR estuviera copiado.
- **Solución:** volver a copiar el WAR.
- **Recuperación:** la aplicación respondió 200.

## 6. Uso de IA

La IA (Claude) me ayudó con los errores, ejecutó comprobaciones y redactó este documento. Detalle en [uso-ia.md](uso-ia.md).
