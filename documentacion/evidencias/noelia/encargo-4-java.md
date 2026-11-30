# Evidencias individuales · Encargo 4 · Gestor de torneos en Java · Noelia Gonzalez

## 1. Versiones

| Elemento | Valor |
|---|---|
| JDK | OpenJDK 21.0.13 |
| Java que usa Tomcat | `/usr/lib/jvm/default-java/bin/java` (java-21) |
| Tomcat | 10.1.61 (paquete `tomcat10`) |
| Puerto | `127.0.0.1:8080`, solo local |
| WAR | `/var/lib/tomcat10/webapps/tornejos.war`, SHA-256 `9777a162…` igual que en el README |
| Contexto | `/etc/tomcat10/Catalina/localhost/tornejos.xml` (`640 root:tomcat`) |
| Logs | `/var/log/tomcat10/` y `journalctl -u tomcat10` |

## 2. Cómo funciona

```
Navegador -> Tomcat :8080 -> /tornejos (WAR) -> JDBC -> MariaDB :3306
Navegador -> Apache :80 -> PHP-FPM -> PDO -> MariaDB :3306 (la misma base)
```

Tomcat es el servidor de aplicaciones Java. Las dos aplicaciones usan la misma base, por eso un resultado guardado desde Java se ve en la clasificación de PHP.

El gestor de torneos (WAR cerrado) y el portal PHP mantienen su propio diseño porque son aplicaciones independientes desplegadas en servidores distintos. Lo que comparten es la base de datos, no la presentación.

## 3. Configuración

```xml
<!-- /etc/tomcat10/Catalina/localhost/tornejos.xml (el nombre del archivo da la ruta /tornejos) -->
<Context>
  <Environment name="jdbcUrl" value="jdbc:mariadb://127.0.0.1:3306/puntdejoc" type="java.lang.String" override="false"/>
  <Environment name="jdbcUser" value="tornejos_java" type="java.lang.String" override="false"/>
  <Environment name="jdbcPassword" value="***" type="java.lang.String" override="false"/>
</Context>
```

Cuenta de Java, distinta de root y de la de PHP:

```sql
GRANT SELECT ON puntdejoc.* TO 'tornejos_java'@'localhost';
GRANT UPDATE (resultat) ON puntdejoc.partides TO 'tornejos_java'@'localhost';
```

Las credenciales están fuera del WAR (JNDI) y fuera de Git. En el repo solo está `tornejos.xml.example`.

## 4. Pasos

```bash
sudo apt install openjdk-21-jdk tomcat10
sudo mariadb      # CREATE USER y GRANT de arriba
sudo nano /etc/tomcat10/Catalina/localhost/tornejos.xml
sudo chown root:tomcat /etc/tomcat10/Catalina/localhost/tornejos.xml
sudo chmod 640 /etc/tomcat10/Catalina/localhost/tornejos.xml
sudo cp java/tornejos.war /var/lib/tomcat10/webapps/
sudo systemctl restart tomcat10
```

## 5. Pruebas

| # | Prueba | Esperado | Obtenido |
|---|---|---|---|
| 1 | Tomcat activo, puerto y contexto | active, 127.0.0.1:8080, `/tornejos/` 200 | active, `127.0.0.1:8080`, 200 |
| 2 | Torneo 2 | 3 rondas y 6 partidas | Ronda 1 Aina/Biel y Cris/Dani, Ronda 2 Aina/Cris y Biel/Dani, Ronda 3 Aina/Dani y Biel/Cris |
| 3 | Partida 3 pendiente, ranking en PHP | Aina 3, Cris 1, Dani 1, Biel 0 | Aina 3, Cris 1, Dani 1, Biel 0 |
| 4 | Guardo desde Java "Victoria del segundo" en Ronda 2 Aina/Cris | PHP con Cris 4 | En la base `id=3, resultat=B` y en PHP Cris 4, Aina 3, Dani 1, Biel 0 |
| 5 | Reinicio Tomcat | El resultado sigue y Apache/PHP funcionan | active, Tomcat 200, PHP 200 y sigue Cris 4 |
| 6 | `/tornejos/noexiste` | 404 y aparece en el access log | 404 |
| 7 | MariaDB parada | Error controlado | Tomcat 503 y PHP 503 |
| 8 | Permisos de `tornejos_java` | SELECT y UPDATE solo de `resultat` | `GRANT SELECT ON puntdejoc.*` y `GRANT UPDATE (resultat) ON puntdejoc.partides` |
| 9 | `WEB-INF/web.xml`, `META-INF/context.xml`, `tornejos.xml` por HTTP | 404 | 404 los tres |

El guardado desde Java y la ruta inexistente aparecen en el access log de Tomcat:

```
127.0.0.1 - - [30/Nov/2026:00:44:30 +0100] "GET /tornejos/noexiste HTTP/1.1" 404 718
127.0.0.1 - - [30/Nov/2026:00:46:32 +0100] "POST /tornejos/?torneo=2 HTTP/1.1" 303 -
```

Tomcat nunca sirve `WEB-INF` ni `META-INF`, y el XML del contexto está en `/etc`, fuera de la web.

## 6. Incidencias

### El torneo no estaba en el estado inicial

Antes de la prueba 3 el ranking salía Cris 6, Aina 3, Biel 0 y Dani 0. En Tomcat la Ronda 1 Cris/Dani tenía resultado A, y en la base la partida 2 estaba en `A` (al principio es `E`) y la 3 en `B`. Eran cambios de pruebas anteriores que se habían guardado en MariaDB. Lo dejé como al principio:

```sql
UPDATE partides SET resultat='E'  WHERE id=2;
UPDATE partides SET resultat=NULL WHERE id=3;
```

Después el ranking volvió a Aina 3, Cris 1, Dani 1, Biel 0 y pude hacer la prueba.

### MariaDB parada vista desde Tomcat

Con MariaDB parada `/tornejos/` daba 503, igual que PHP. Como fallaban las dos aplicaciones a la vez, el problema era la base compartida. En el log de Tomcat salía el error de JDBC al conectar:

```
at java.base/java.net.Socket.connect(Socket.java:751)
at org.mariadb.jdbc.client.impl.ConnectionHelper.connectSocket(ConnectionHelper.java:156)
```

Con `sudo systemctl start mariadb` Tomcat y PHP volvieron a dar 200 sin reiniciar Tomcat.

## 7. Fuentes

- Enunciado del encargo 4: https://avazquezfpinf.github.io/daw2_0614/AEA2/encargo-4-java.html
- Teoría *07-java-tomcat*.
- `04-java.zip`: `tornejos.war`, fuentes, requisitos y ejemplo de `tornejos.xml`.
- `README.md` del proyecto 04-java.

## 8. Uso de IA

Las pruebas las hice yo en mi equipo. Usé un asistente de IA (Claude) para que me guiara, me preparara los comandos de prueba, revisara mis resultados y me ayudara a redactar esta evidencia. El detalle y el prompt están en [uso-ia.md](uso-ia.md).
