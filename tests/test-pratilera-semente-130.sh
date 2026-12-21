#!/bin/sh
# Ticket #130 — a semente da Pratilera (APPS_METADATA de gerar-pratilera.py)
# tem de cadastrar o pacote atual da La Craia (in.twolp.lacraia,
# versionCode 362) e NAO o pacote antigo (in.twolp.lacraia.app, 252).
# O indice gerado e funcao directa de APPS_METADATA: as chaves do
# dicionario sao as chaves de `packages`/`apps` do index-v1.json.
set -u
cd "$(dirname "$0")/.." || exit 1

python3 - <<'PYEOF'
import importlib.util
import sys
from pathlib import Path

spec = importlib.util.spec_from_file_location(
    "gerar_pratilera", "scripts/gerar-pratilera.py"
)
mod = importlib.util.module_from_spec(spec)
spec.loader.exec_module(mod)
meta = mod.APPS_METADATA

errors = []
if "in.twolp.lacraia.app" in meta:
    errors.append("APPS_METADATA ainda contem o pacote antigo in.twolp.lacraia.app")
entry = meta.get("in.twolp.lacraia")
if entry is None:
    errors.append("APPS_METADATA nao contem o pacote atual in.twolp.lacraia")
else:
    if entry.get("icon") != "in.twolp.lacraia.png":
        errors.append(f"icone da La Craia incorreto: {entry.get('icon')}")
    if entry.get("version_code") != 362:
        errors.append(f"version_code da semente incorreto: {entry.get('version_code')} (esperado 362)")
    if entry.get("apk_filename") != "lacraia.apk":
        errors.append(f"apk_filename incorreto: {entry.get('apk_filename')}")

icon_gen = Path("scripts/gerar-icone-oficial.py").read_text(encoding="utf-8")
if "in.twolp.lacraia.app.png" in icon_gen:
    errors.append("gerar-icone-oficial.py ainda grava o icone como in.twolp.lacraia.app.png")
if "in.twolp.lacraia.png" not in icon_gen:
    errors.append("gerar-icone-oficial.py nao grava o icone como in.twolp.lacraia.png")

if errors:
    print("FALHOU: " + "; ".join(errors))
    sys.exit(1)
print("OK (semente com o pacote atual in.twolp.lacraia, sem o antigo)")
PYEOF
