<?php
// Una lista de datos y un bucle: todavía no hay base de datos.
$activitats = [
    ['titol' => 'Tarde de juegos', 'tipus' => 'Encuentro'],
    ['titol' => 'Liga de demostración', 'tipus' => 'Torneo'],
];
function h(string $text): string { return htmlspecialchars($text, ENT_QUOTES, 'UTF-8'); }
?>
<!doctype html>
<html lang="es">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width,initial-scale=1">
<title>Punto de Juego</title>
<link rel="stylesheet" href="style.css">
</head>
<body>
<nav>
<a class="logo" href="../../index.html">♠ Punt de Joc</a>
<a href="../../index.html">Inicio</a>
<a href="../activitats.html">Actividades</a>
<a href="../torneig.html">Torneo</a>
<a href="index.php" aria-current="page">Actividades Dinamico</a>
<a href="../../bdd/public/index.php">Base de datos</a>
<a href="http://127.0.0.1:8080/tornejos/">Gestión de torneos</a>
</nav>
<main>
<h1>Actividades de Punto de Juego</h1>
<?php foreach ($activitats as $activitat): ?>
<article>
<h2><?= h($activitat['titol']) ?></h2>
<p><?= h($activitat['tipus']) ?></p>
</article>
<?php endforeach; ?>
<p class="servidor">Respuesta generada en el servidor: <time><?= date('H:i:s') ?></time></p>
</main>
<footer>DAW2 · AEA2 · RA1</footer>
</body>
</html>
