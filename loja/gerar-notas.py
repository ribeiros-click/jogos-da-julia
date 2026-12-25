#!/usr/bin/env python3
"""Gera as 8 notas do Pianinho Mágico (assets/sounds/nota_0.wav a nota_7.wav)."""
import math, struct, wave
from pathlib import Path

TAXA, DURACAO = 22050, 1.1
SEMITONS = [0, 2, 4, 5, 7, 9, 11, 12]  # dó ré mi fá sol lá si dó
PARCIAIS = [(1, 1.0, 3.2), (2, .42, 4.8), (3, .18, 7.0), (4, .10, 9.5), (6, .04, 14)]  # (múltiplo, força, queda)
saida = Path(__file__).resolve().parent.parent / 'assets/sounds'

for n, st in enumerate(SEMITONS):
    f = 523.251 * 2 ** (st / 12)
    s = []
    for i in range(int(TAXA * DURACAO)):
        t = i / TAXA
        v = sum(a * math.exp(-q * t) * math.sin(2 * math.pi * f * k * t) for k, a, q in PARCIAIS)
        v *= min(1, t / .003) * min(1, (DURACAO - t) / .06)  # sem estalo no começo nem no fim
        s.append(v)
    pico = max(map(abs, s))
    with wave.open(str(saida / f'nota_{n}.wav'), 'wb') as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(TAXA)
        w.writeframes(b''.join(struct.pack('<h', int(v / pico * .8 * 32767)) for v in s))
