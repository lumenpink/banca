#!/bin/sh
# Teste da tranche 3 de usabilidade/acessibilidade
# (docs/dev/usabilidade-acessibilidade.md). Corre sobre a árvore e o
# site gerado (./build.sh tem de ter corrido).
set -eu
cd "$(dirname "$0")/.."
H=site/index.html
B=build.sh
fail=0
chk() { # chk <descricao> <comando...>
  desc=$1; shift
  if "$@" >/dev/null 2>&1; then echo "OK  $desc"; else echo "FALHA  $desc"; fail=1; fi
}

# Contraste: os valores reprovados não podem aparecer como fundo/texto
chk "rosa antigo fora do CSS de texto/fundo" sh -c "! grep -q 'background: var(--pink);' $B"
chk "pink-strong definido" grep -q -- "--pink-strong: #d10068" "$B"
chk "badge pesquisa corrigido" grep -q "category-pesquisa { background: #8a5a1d" "$B"
chk "tag vazia escurecida" grep -q "color: #595959" "$B"

# Foco, movimento, skip link, ARIA
chk ":focus-visible presente" grep -q ":focus-visible" "$B"
chk "prefers-reduced-motion presente" grep -q "prefers-reduced-motion" "$B"
chk "skip link no HTML" grep -q "Saltar para os projetos" "$H"
chk "label da busca" grep -q 'for="search-input"' "$H"
chk "aria-pressed nos filtros" grep -q 'aria-pressed="true"' "$H"
chk "aria-live nos resultados" grep -q 'aria-live="polite"' "$H"

# Topo dos cartões desinchado
chk "sem badge de forja nos cartões" sh -c "! grep -q 'forge-badge' $H"
chk "sem badge de licença nos cartões" sh -c "! grep -q 'license-badge' $H"

# Imagens: picture/srcset, dimensões, alt decorativo
chk "picture com srcset WebP" grep -q 'srcset="assets/banners/' "$H"
chk "width/height nos banners" grep -q 'width="1200" height="630"' "$H"
chk "alt decorativo nos banners" grep -q 'class="zine-poster" alt=""' "$H"
chk "nenhum alt generico de poster" sh -c "! grep -q 'alt=\"Pôster de' $H"

# Alvos e badges
chk "botões com altura mínima de 44px" grep -q "min-height: 44px" "$B"
chk "badge a 0,8rem" grep -q "font-size: 0.8rem" "$B"

# SEO
chk "canonical presente" grep -q 'rel="canonical" href="https://banca.2lp.in/"' "$H"
chk "robots.txt existe" test -f site/robots.txt
chk "sitemap.xml existe" test -f site/sitemap.xml

# Worker: headers de segurança emitidos no código
chk "worker emite nosniff" grep -q "X-Content-Type-Options" src/worker.js
chk "worker emite HSTS" grep -q "Strict-Transport-Security" src/worker.js
chk "worker emite Referrer-Policy" grep -q "Referrer-Policy" src/worker.js

# Ícones com tamanhos reais
python3 - <<'PY' || fail=1
from PIL import Image
from pathlib import Path
bad = []
for tree in ("site", "site/pratilera"):
    for n in (120, 160, 240, 320, 480, 640):
        d = Path(tree) / f"icons-{n}"
        if not d.exists():
            continue
        for f in d.glob("*.png"):
            with Image.open(f) as im:
                if im.size != (n, n):
                    bad.append(f"{f}: {im.size} != ({n},{n})")
if bad:
    print("\n".join(bad[:10])); raise SystemExit(1)
print("OK  ícones com tamanhos reais")
PY

# Catálogo: sem apps ocos, sem sufixo -dev duplicado
python3 - <<'PY' || fail=1
import json, re
c = json.load(open("site/downloads/catalog.json"))
bad = []
for name, app in c["apps"].items():
    vers = [v["version"] for ch in app["channels"].values() for v in ch["versions"]]
    if not vers:
        bad.append(f"{name}: sem versões em nenhum canal")
    for v in vers:
        if re.search(r"-dev\.\d{8}\.[0-9a-f]+-dev\.", v):
            bad.append(f"{name}: sufixo -dev duplicado em {v}")
if bad:
    print("\n".join(bad)); raise SystemExit(1)
print("OK  catálogo sem apps ocos nem sufixos duplicados")
PY

# index-v1 do repo sincronizado (timestamp posterior a 2026-11-29)
python3 - <<'PY' || fail=1
import json
d = json.load(open("site/index-v1.json"))
ts = d["repo"]["timestamp"]
assert ts > 1796000000000, f"index-v1.json velho: {ts}"
print("OK  index-v1.json sincronizado")
PY

[ "$fail" -eq 0 ] && echo "TUDO OK" || { echo "HOUVE FALHAS"; exit 1; }
