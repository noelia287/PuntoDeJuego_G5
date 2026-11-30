-- Punto de Juego · 03 · Consultas y pruebas del equipo
-- Uso: sudo mariadb puntdejoc < sql/03-consultas.sql   (o pegar consulta a consulta)

USE puntdejoc;

-- 1. Actividades abiertas con el nombre de su juego
SELECT a.id, a.titol, a.tipus, a.data, a.lloc, a.places, j.nom AS joc
FROM activitats a
JOIN jocs j ON j.id = a.joc_id
WHERE a.estat = 'oberta'
ORDER BY a.data;

-- 2. Participantes del torneo 2 (Liga de demostración)
SELECT i.id, i.alias
FROM inscripcions i
WHERE i.activitat_id = 2
ORDER BY i.alias;

-- 3. Partidas pendientes del torneo 2 con su ronda y los dos alias
SELECT p.id AS partida, r.numero AS ronda, ia.alias AS jugador_a, ib.alias AS jugador_b
FROM partides p
JOIN rondes r        ON r.id  = p.ronda_id
JOIN inscripcions ia ON ia.id = p.participant_a
JOIN inscripcions ib ON ib.id = p.participant_b
WHERE r.activitat_id = 2 AND p.resultat IS NULL
ORDER BY r.numero, p.id;

-- 4. Cambio de resultado: la partida 3 (Aina vs Cris) la gana el segundo (B).
--    Resultado esperado en http://127.0.0.1/bdd/: Cris pasa a 4 puntos y lidera.
UPDATE partides SET resultat = 'B' WHERE id = 3;
SELECT id, participant_a, participant_b, resultat FROM partides WHERE id = 3;

-- 5. Vuelta al estado inicial (para repetir las pruebas)
-- UPDATE partides SET resultat = 'E'  WHERE id = 2;
-- UPDATE partides SET resultat = NULL WHERE id = 3;

-- 6. Restricciones: los cuatro casos deben ser RECHAZADOS (no se desactivan restricciones)
-- 6a. Referencia inexistente (FK): juego 99 no existe              → ERROR 1452
-- INSERT INTO activitats VALUES (99, 99, 'Prueba', 'trobada', 'oberta', '2026-12-01', 'Local', 4);
-- 6b. Plazas no positivas (CHECK places > 0)                      → ERROR 4025
-- INSERT INTO activitats VALUES (98, 1, 'Prueba', 'trobada', 'oberta', '2026-12-01', 'Local', 0);
-- 6c. Alias duplicado en la misma actividad (UNIQUE)              → ERROR 1062
-- INSERT INTO inscripcions VALUES (99, 2, 'Aina');
-- 6d. Partida contra sí mismo (CHECK participant_a <> participant_b) → ERROR 4025
-- INSERT INTO partides VALUES (99, 1, 1, 1, NULL);

-- 7. Cuentas (la clave se escribe al ejecutarlo; nunca se guarda en Git)
-- CREATE USER 'portal_lectura'@'localhost' IDENTIFIED BY '...';
-- GRANT SELECT ON puntdejoc.* TO 'portal_lectura'@'localhost';
-- CREATE USER 'tornejos_java'@'localhost' IDENTIFIED BY '...';
-- GRANT SELECT ON puntdejoc.* TO 'tornejos_java'@'localhost';
-- GRANT UPDATE (resultat) ON puntdejoc.partides TO 'tornejos_java'@'localhost';
