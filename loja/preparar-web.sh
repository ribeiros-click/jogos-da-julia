#!/bin/bash
# Gera a versão web e deixa a pasta pronta para subir em public_html/jogar.
# Uso: loja/preparar-web.sh PASTA_DE_SAIDA (pasta nova)
# O arquivo de ícones muda a cada versão, mas o navegador o guarda por 7 dias;
# por isso ele ganha um nome com o md5, senão ícones novos aparecem vazios.
set -euo pipefail
cd "$(dirname "$0")/.."
saida="$1"
[ -e "$saida" ] && { echo "a pasta $saida já existe"; exit 1; }
[ "${PULAR_BUILD:-}" ] || flutter build web --release --base-href /jogar/
mkdir -p "$saida"
rsync -a --exclude '*.symbols' --exclude '*.map' build/web/ "$saida/"
cp loja/web.htaccess "$saida/.htaccess"
python3 - "$saida/assets" <<'P'
import hashlib, os, sys
raiz = sys.argv[1]
velho = 'fonts/MaterialIcons-Regular.otf'
h = hashlib.md5(open(f'{raiz}/{velho}', 'rb').read()).hexdigest()[:8]
novo = f'fonts/MaterialIcons-{h}.otf'
m = f'{raiz}/FontManifest.json'
s = open(m).read()
assert velho in s
open(m, 'w').write(s.replace(velho, novo))
os.rename(f'{raiz}/{velho}', f'{raiz}/{novo}')
print(novo)
P
