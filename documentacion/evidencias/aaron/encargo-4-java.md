# Evidencias individuales · Encargo 4 · Gestor de torneos en Java · Aaron

## 1. Versiones

| Elemento | Valor |
|---|---|
| JDK de Tomcat | Temurin 17.0.21 (`/usr/lib/jvm/temurin-17-jdk`) |
| Tomcat | 10.1.61 (paquete `tomcat-10.1.61-1.fc43`) |
| Puerto | `127.0.0.1:8080`, solo local |
| WAR | `/var/lib/tomcat/webapps/tornejos.war` |
| SHA-256 del WAR | `9777a162…` |
| Contexto | `/etc/tomcat/Catalina/localhost/tornejos.xml` |
| Logs | `journalctl -u tomcat` y `/var/log/tomcat/` |

## 2. Cómo funciona

```
Navegador -> Tomcat :8080 -> /tornejos (WAR) -> JDBC -> MariaDB :3306
Navegador -> Apache :80 -> PHP-FPM -> PDO -> MariaDB :3306 (la misma base)
```

Tomcat es el servidor de aplicaciones Java. Las dos aplicaciones usan la misma base, por eso un resultado guardado desde Java se ve en la clasificación de PHP. El gestor de torneos es un WAR cerrado y mantiene su propio diseño; lo que comparte con el portal es la base de datos, no la presentación.

## 3. Configuración

```xml
<!-- /etc/tomcat/Catalina/localhost/tornejos.xml -->
<Context>
  <Environment name="jdbcUrl"
      value="jdbc:mariadb://127.0.0.1:3306/puntdejoc"
      type="java.lang.String" override="false" />
  <Environment name="jdbcUser"
      value="puntdejoc_java"
      type="java.lang.String" override="false" />
  <Environment name="jdbcPassword"
      value="***"
      type="java.lang.String" override="false" />
</Context>
```

El archivo se llama `tornejos.xml`, así que Tomcat publica la aplicación en `/tornejos`. Las credenciales están fuera del WAR (JNDI) y fuera de Git.

La cuenta de Java es distinta de la de PHP:

```sql
GRANT SELECT ON puntdejoc.* TO 'puntdejoc_java'@'localhost';
GRANT UPDATE (resultat) ON puntdejoc.partides TO 'puntdejoc_java'@'localhost';
```

## 4. Pasos

```bash
sudo dnf install -y tomcat
sudo cp tornejos.war /var/lib/tomcat/webapps/
sudo install -o tomcat -g tomcat -m 640 tornejos.xml \
  /etc/tomcat/Catalina/localhost/tornejos.xml
sudo systemctl enable --now tomcat
```

En Fedora, Tomcat usa `/usr/share/tomcat` como `CATALINA_HOME`, `/etc/tomcat` como configuración y `/var/lib/tomcat/webapps` para las aplicaciones. El `JAVA_HOME` está en `/etc/tomcat/tomcat.conf`:

```ini
JAVA_HOME="/usr/lib/jvm/temurin-17-jdk"
```

## 5. Pruebas

| Prueba | Esperado | Obtenido |
|---|---|---|
| `http://127.0.0.1:8080/tornejos/` | 200 | 200 |
| Rondas del torneo | Ronda 1, 2 y 3 con sus partidas | Correcto |
| Partidas pendientes | Se muestran como pendientes | Correcto |
| Formulario de resultado | Selector y botón Guardar | Correcto |
| Java que usa Tomcat | 17.0.21 | 17.0.21 |

No registré un resultado en la base nativa para conservar el estado inicial (partida 3 pendiente) y poder compararlo después con la base de contenedores. La prueba de escritura y la comprobación de que PHP ve el cambio se hacen en el encargo 5, sobre la base de Docker Compose.

## 6. Decisión: Java 17 y configuración fuera del WAR

El sistema tiene Java 25 instalado, pero Tomcat usa Temurin 17, que es la versión con la que se probó el WAR. No cambio el `JAVA_HOME` global: solo afecta a Tomcat.

La configuración de la base va en un archivo de contexto fuera del WAR (`tornejos.xml`), con permisos `640 tomcat:tomcat`. Así el WAR se puede reconstruir o sustituir sin volver a compilar las credenciales dentro.

## 7. Capturas

Están en la carpeta [`capturas-encargo4/`](capturas-encargo4/):

1. [`01-java-torneos.png`](capturas-encargo4/01-java-torneos.png): gestor de torneos en `http://127.0.0.1:8080/tornejos/`, con las rondas, los resultados y el formulario para registrar uno nuevo.

## 8. Fuentes

- Enunciado del encargo 4.
- `java/` y `tornejos.war` del repositorio.
- Documentación de Tomcat 10 y de JNDI.
