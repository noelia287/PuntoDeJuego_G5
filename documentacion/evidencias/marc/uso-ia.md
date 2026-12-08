# Uso de IA

> **Marc Cirio** · Claude (Anthropic)

He usado la IA como apoyo en tres cosas:

## 1. Desatascarme cuando había errores

Le pedía guías para entender un error y saber dónde mirar (logs, estado del servicio, configuración) y cómo solucionarlo.

## 2. Verificar el trabajo

Contrastó lo que tenía en mi equipo con los enunciados. Las comprobaciones de las evidencias las ejecutó la IA.

## 3. Redactar las evidencias

Reconstruyó los pasos desde Git, `journalctl` y los logs, interpretó las causas de los problemas y redactó los documentos.

En el encargo 1, la IA además publicó la copia en `/var/www/html/puntodejuego/`, ejecutó las pruebas y provocó y revirtió la incidencia de permisos sobre el CSS. En el encargo 2 añadió una actividad temporal a esa copia y la restauró. Para el encargo 3 preparó un script de configuración y pruebas, que ejecuté yo con `sudo`. En el encargo 5 me guió, creó el `.env`, quitó la línea de prueba de `estatica/index.html` y comprobó respuestas y capturas.

Las instalaciones, configuraciones y commits anteriores al 03/12 los hice yo.

## Prompts

Resumen del tipo de peticiones, no son citas literales:

```text
Me sale este error al desplegar el docker. Explícame qué significa, dónde lo compruebo y guíame para solucionarlo.[imagen]
```

```text
Revisa los enunciados de la AEA2 y verifica qué tengo hecho en mi equipo y qué me falta en cada encargo.
```

```text
Ayúdame a redactar las evidencias de lo que he hecho, de forma corta y clara.
```
