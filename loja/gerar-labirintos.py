#!/usr/bin/env python3
"""Gera as 24 fases do Labirinto do Gatinho (lib/games/labirinto/fases.dart).

# parede  . chão  C gatinho  M mamãe  F peixe
k j chaves e K J portas; o p botões e O P portões (minúscula abre a maiúscula).
"""
import random
from collections import deque
from pathlib import Path

ABRE, FECHA = 'kjop', 'KJOP'

def achar(m, ch):
    return [(x, y) for y, l in enumerate(m) for x, c in enumerate(l) if c == ch]

def resolver(m, sem=''):
    """Menor número de passos pegando todos os peixes (None se não há). [sem]: itens que não funcionam."""
    peixes = achar(m, 'F')
    todos = (1 << len(peixes)) - 1
    ini, (fim,) = achar(m, 'C')[0], achar(m, 'M')
    e0 = (ini, 0, 0)
    fila, dist = deque([e0]), {e0: 0}
    while fila:
        e = fila.popleft()
        (x, y), it, px = e
        if (x, y) == fim:
            if px == todos: return dist[e]
            continue
        for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            p = (x + dx, y + dy)
            c = m[p[1]][p[0]]
            if c == '#' or (c in FECHA and not it >> FECHA.index(c) & 1): continue
            n = (p, it | (1 << ABRE.index(c) if c in ABRE and c not in sem else 0),
                 px | (1 << peixes.index(p) if c == 'F' else 0))
            if n not in dist:
                dist[n] = dist[e] + 1
                fila.append(n)

def alcance(m, ini, bloqueio=()):
    d, fila = {ini: 0}, deque([ini])
    while fila:
        x, y = fila.popleft()
        for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            p = (x + dx, y + dy)
            if m[p[1]][p[0]] != '#' and p not in d and p not in bloqueio:
                d[p] = d[(x, y)] + 1
                fila.append(p)
    return d

def sortear(r, w, h, peixes, itens, lacos):
    m = [['#'] * w for _ in range(h)]
    pilha = [(1, 1)]; m[1][1] = '.'
    while pilha:
        x, y = pilha[-1]
        v = [(dx, dy) for dx, dy in ((2, 0), (-2, 0), (0, 2), (0, -2))
             if 0 < x + dx < w and 0 < y + dy < h and m[y + dy][x + dx] == '#']
        if not v: pilha.pop(); continue
        dx, dy = r.choice(v)
        m[y + dy // 2][x + dx // 2] = m[y + dy][x + dx] = '.'
        pilha.append((x + dx, y + dy))
    paredes = [(x, y) for y in range(1, h - 1) for x in range(1, w - 1) if m[y][x] == '#' and (x + y) % 2
               and ((m[y][x-1] != '#' and m[y][x+1] != '#') or (m[y-1][x] != '#' and m[y+1][x] != '#'))]
    for x, y in r.sample(paredes, min(lacos, len(paredes))): m[y][x] = '.'
    ini = r.choice([(1, 1), (w - 2, 1), (1, h - 2), (w - 2, h - 2)])
    d = alcance(m, ini)
    salas = [p for p in d if p[0] % 2 and p[1] % 2 and p != ini]
    fim = max(salas, key=lambda p: d[p])
    m[ini[1]][ini[0]] = 'C'; m[fim[1]][fim[0]] = 'M'
    livres = [p for p in salas if p != fim]
    corredores = [p for p in d if (p[0] + p[1]) % 2]
    for it in itens:
        porta = r.choice(corredores); corredores.remove(porta)
        lado = [p for p in livres if p in alcance(m, ini, (porta,))]
        if not lado: return None
        chave = r.choice(lado); livres.remove(chave)
        m[porta[1]][porta[0]] = it.upper(); m[chave[1]][chave[0]] = it
    if len(livres) < peixes: return None
    for x, y in r.sample(livres, peixes): m[y][x] = 'F'
    m = [''.join(l) for l in m]
    if resolver(m) is None: return None
    if any(resolver(m, i) is not None and resolver([l.replace('F', '.') for l in m], i) is not None for i in itens): return None
    return m

# largura, altura, peixes, itens, laços, passos desejados
ESPEC = [
    (7, 7, 1, '', 1, 10), (7, 7, 1, '', 1, 14), (7, 9, 1, '', 1, 17), (7, 9, 1, '', 1, 20),
    (9, 9, 1, '', 2, 24), (9, 9, 2, '', 2, 28), (9, 9, 2, '', 2, 32), (9, 11, 2, '', 2, 36),
    None, (9, 9, 1, 'k', 1, 30), (9, 9, 1, 'k', 1, 34), (9, 11, 1, 'k', 2, 38),
    (9, 9, 1, 'kj', 1, 38), (9, 11, 1, 'kj', 2, 42), (9, 11, 2, 'kj', 2, 46), (9, 11, 2, 'kj', 1, 50),
    (9, 9, 1, 'o', 1, 32), (9, 11, 1, 'o', 1, 38), (9, 11, 1, 'op', 2, 42), (9, 11, 2, 'ok', 2, 46),
    (9, 11, 2, 'op', 1, 50), (9, 13, 2, 'ok', 2, 54), (9, 13, 2, 'opk', 2, 58), (9, 13, 3, 'opk', 1, 64),
]
# A fase 9 é a do desenho aprovado no escopo.
FASE9 = ['#########', '#C..#...#', '###.#.#.#', '#...#.#.#', '#.###.#K#', '#...k.#.#', '###.###.#', '#F..#..M#', '#########']

r = random.Random(8)
fases = []
for e in ESPEC:
    if e is None: fases.append(FASE9); continue
    *args, alvo = e
    c = [m for m in (sortear(r, *args) for _ in range(4000)) if m]
    fases.append(min(c, key=lambda m: abs(resolver(m) - alvo)))
for i, m in enumerate(fases, 1): print(i, len(m[0]), len(m), resolver(m))
corpo = '\n'.join(f"  // {i}\n  [\n" + ''.join(f"    '{l}',\n" for l in m) + '  ],' for i, m in enumerate(fases, 1))
saida = Path(__file__).resolve().parent.parent / 'lib/games/labirinto/fases.dart'
saida.write_text(f"""// Gerado por loja/gerar-labirintos.py. Não edite à mão.

/// # parede, . chão, C gatinho, M mamãe, F peixe.
/// Chaves k j abrem as portas K J; botões o p abrem os portões O P.
const mapasLabirinto = [
{corpo}
];
""")
