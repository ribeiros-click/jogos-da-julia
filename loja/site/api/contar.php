<?php
// Contador anônimo do app Jogos da Julia.
// Recebe só {e: evento, j: jogo, l: idioma, v: versão, p: plataforma} e soma 1 no dia.
// Não guarda IP, identificador nem nada que diga quem é.
header('Content-Type: application/json');
if ($_SERVER['REQUEST_METHOD'] !== 'POST') { http_response_code(405); exit('{}'); }
$corpo = file_get_contents('php://input', false, null, 0, 512);
$d = json_decode($corpo, true);
if (!is_array($d)) { http_response_code(400); exit('{}'); }

$jogos = ['memoria', 'tabuada', 'caca', 'forca', 'pintura', 'pula', 'jardim', 'corrida', 'velha', 'quatro', 'piano', 'lab', 'pizza', 'relogio', 'moda', 'quarto', 'placar'];
$idiomas = ['pt', 'en', 'es', 'it', 'zh'];
$plataformas = ['android', 'iOS', 'web'];
$e = $d['e'] ?? '';
$chaves = [];
if ($e === 'app') {
    $chaves[] = 'app';
    if (in_array($d['l'] ?? '', $idiomas, true)) $chaves[] = 'idioma:' . $d['l'];
    if (in_array($d['p'] ?? '', $plataformas, true)) $chaves[] = 'plat:' . $d['p'];
    $v = $d['v'] ?? '';
    if (preg_match('/^\d+\.\d+\.\d+$/', $v)) $chaves[] = 'versao:' . $v;
} elseif ($e === 'jogo' && in_array($d['j'] ?? '', $jogos, true)) {
    $chaves[] = 'jogo:' . $d['j'];
} else {
    http_response_code(400); exit('{}');
}

$arq = __DIR__ . '/dados/contagem.json';
$f = fopen($arq, 'c+');
if (!$f || !flock($f, LOCK_EX)) { http_response_code(500); exit('{}'); }
$todos = json_decode(stream_get_contents($f) ?: '{}', true) ?: [];
$dia = gmdate('Y-m-d');
foreach ($chaves as $k) { $todos[$dia][$k] = ($todos[$dia][$k] ?? 0) + 1; }
ftruncate($f, 0); rewind($f);
fwrite($f, json_encode($todos));
fflush($f); flock($f, LOCK_UN); fclose($f);
echo '{"ok":true}';
