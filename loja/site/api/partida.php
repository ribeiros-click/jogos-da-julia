<?php
// Partida à distância dos Jogos da Julia: dois aparelhos trocam jogadas por um código.
// Guarda só o código, as jogadas e a hora do último sinal de cada lado. Sem nome,
// conversa, conta nem IP. Partidas paradas há meia hora são apagadas quando alguém cria outra.
header('Content-Type: application/json');
header('Cache-Control: no-store');

const LETRAS = 'AFHJKLMRSX'; // fáceis de falar ao telefone e difíceis de confundir
const NUMEROS = '23456789';
const CASAS = ['velha' => 9]; // jogos aceitos e quantas casas cada um tem
const ESPERA = 900, PARADA = 1800, MAX_PARTIDAS = 400, MAX_LANCES = 600;

function sair(int $http, array $r): void {
    http_response_code($http);
    exit(json_encode($r));
}

/** Abre a partida com a trava, ou null se ela não existe ou já venceu. */
function abrir(string $pasta, $codigo): ?array {
    if (!is_string($codigo) || !preg_match('/^[' . LETRAS . ']{2}[' . NUMEROS . ']{2}$/D', $codigo)) return null;
    $f = @fopen("$pasta/$codigo.json", 'r+');
    if (!$f || !flock($f, LOCK_EX)) return null;
    $p = json_decode(stream_get_contents($f), true);
    if (!is_array($p) || venceu($p)) { fclose($f); return null; }
    return [$f, $p];
}

function venceu(array $p): bool {
    return time() - $p['mexeu'] > (isset($p['chaves'][1]) ? PARADA : ESPERA);
}

function salvar($f, array $p): void {
    ftruncate($f, 0);
    rewind($f);
    fwrite($f, json_encode($p));
    fflush($f);
    fclose($f); // solta a trava
}

if ($_SERVER['REQUEST_METHOD'] !== 'POST') sair(405, ['erro' => 'metodo']);
$d = json_decode(file_get_contents('php://input', false, null, 0, 512), true);
if (!is_array($d)) sair(400, ['erro' => 'pedido']);

$pasta = __DIR__ . '/dados/partidas';
if (!is_dir($pasta) && !@mkdir($pasta, 0700, true) && !is_dir($pasta)) sair(500, ['erro' => 'servidor']);
$acao = $d['a'] ?? '';

if ($acao === 'criar') {
    $jogo = $d['jogo'] ?? '';
    if (!is_string($jogo) || !isset(CASAS[$jogo])) sair(400, ['erro' => 'pedido']);
    $vivas = 0;
    foreach (glob("$pasta/*.json") ?: [] as $arq) {
        if (time() - (int) @filemtime($arq) > PARADA) @unlink($arq);
        else $vivas++;
    }
    if ($vivas >= MAX_PARTIDAS) sair(503, ['erro' => 'cheio']);
    $chave = bin2hex(random_bytes(16));
    for ($t = 0; $t < 40; $t++) {
        $a = LETRAS[random_int(0, strlen(LETRAS) - 1)];
        do { $b = LETRAS[random_int(0, strlen(LETRAS) - 1)]; } while ($b === $a);
        $codigo = $a . $b . NUMEROS[random_int(0, 7)] . NUMEROS[random_int(0, 7)];
        $f = @fopen("$pasta/$codigo.json", 'x'); // só cria se o código estiver livre
        if (!$f) continue;
        flock($f, LOCK_EX);
        salvar($f, ['jogo' => $jogo, 'chaves' => [hash('sha256', $chave)], 'lances' => [], 'visto' => [time(), 0], 'mexeu' => time(), 'saiu' => false]);
        sair(200, ['codigo' => $codigo, 'chave' => $chave]);
    }
    sair(503, ['erro' => 'cheio']);
}

if ($acao === 'entrar') {
    $r = abrir($pasta, $d['codigo'] ?? null);
    $serve = $r && !isset($r[1]['chaves'][1]) && !$r[1]['saiu'] && $r[1]['jogo'] === ($d['jogo'] ?? '');
    if (!$serve) {
        if ($r) fclose($r[0]);
        sleep(1); // quem tenta adivinhar códigos vai devagar
        sair(404, ['erro' => 'codigo']);
    }
    [$f, $p] = $r;
    $chave = bin2hex(random_bytes(16));
    $p['chaves'][1] = hash('sha256', $chave);
    $p['visto'][1] = $p['mexeu'] = time();
    salvar($f, $p);
    sair(200, ['chave' => $chave]);
}

if ($acao !== 'ver' && $acao !== 'sair') sair(400, ['erro' => 'pedido']);
$r = abrir($pasta, $d['codigo'] ?? null);
if (!$r) sair(404, ['erro' => 'acabou']);
[$f, $p] = $r;
$chave = $d['chave'] ?? '';
$eu = is_string($chave) ? array_search(hash('sha256', $chave), $p['chaves'], true) : false;
if ($eu === false) { fclose($f); sair(403, ['erro' => 'acabou']); }

$p['visto'][$eu] = time();
if ($acao === 'sair') $p['saiu'] = true;

// Um lance só entra se quem manda já viu todos os anteriores; repetir o pedido não duplica.
$n = $d['n'] ?? null;
$v = $d['v'] ?? null;
if ($acao === 'ver' && !$p['saiu'] && isset($p['chaves'][1]) && is_int($v) && $v >= -1 && $v < CASAS[$p['jogo']]
    && $n === count($p['lances']) && $n < MAX_LANCES) {
    $p['lances'][] = [$eu, $v];
    $p['mexeu'] = time();
}
salvar($f, $p);
sair(200, [
    'dois' => isset($p['chaves'][1]),
    'lances' => $p['lances'],
    'saiu' => $p['saiu'],
    'sumiu' => time() - $p['visto'][1 - $eu], // segundos sem sinal do outro
]);
