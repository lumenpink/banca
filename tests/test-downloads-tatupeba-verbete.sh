#!/usr/bin/env bash
# ==============================================================================
# 🧪 [TESTE] Verbete do tatupeba na Banca (#77)
# O tatupeba é o extrator do Zotero: descrição e categoria corretas em
# DEFAULT_APPS (catálogo e rotação), no index.json do app, no
# catalog.json gerado e na vitrine de downloads — nada de "firewall".
# E o mecanismo genérico de manifesto de canal v1 (banca#73) cobre o
# tatupeba: com binários puros no catálogo, gera
# downloads/tatupeba/nightly.json com URLs canônicas.
# Fatia da Banca de lumen/tatupeba#29.
# ==============================================================================
set -euo pipefail

PASS=0
FAIL=0

check() {
    local desc="$1"
    shift
    echo -n "-> $desc... "
    if "$@"; then
        echo "✅ OK"
        PASS=$((PASS + 1))
    else
        echo "❌ FALHOU"
        FAIL=$((FAIL + 1))
    fi
}

echo "================================================================="
echo "🧪 [TESTE] Verbete do tatupeba na Banca (#77)"
echo "================================================================="

DESC="A extração atual do acervo Zotero para o cofre Obsidian: lê a biblioteca, resolve citekeys e páginas e gera as notas de referência que o Mandu e o Joaju leem"

# 1. DEFAULT_APPS do gerador do catálogo unificado
check "1. tatupeba correto em DEFAULT_APPS de scripts/banca_catalog.py" python3 -c '
import scripts.banca_catalog as bc
apps = {slug: (name, desc, cat) for slug, name, desc, cat in bc.DEFAULT_APPS}
assert "tatupeba" in apps, "tatupeba ausente de DEFAULT_APPS (banca_catalog)"
name, desc, cat = apps["tatupeba"]
assert name == "Tatupeba", name
assert desc == "A extração atual do acervo Zotero para o cofre Obsidian: lê a biblioteca, resolve citekeys e páginas e gera as notas de referência que o Mandu e o Joaju leem", desc
assert cat == "pesquisa", cat
'

# 2. DEFAULT_APPS do gerenciador de rotação/manifestos
check "2. tatupeba correto em DEFAULT_APPS de scripts/rotate-downloads.py" python3 -c '
import importlib.util
spec = importlib.util.spec_from_file_location("rotate_downloads", "scripts/rotate-downloads.py")
mod = importlib.util.module_from_spec(spec)
spec.loader.exec_module(mod)
apps = {slug: (name, desc, cat) for slug, name, desc, cat in mod.DEFAULT_APPS}
assert "tatupeba" in apps, "tatupeba ausente de DEFAULT_APPS (rotate-downloads)"
name, desc, cat = apps["tatupeba"]
assert desc == "A extração atual do acervo Zotero para o cofre Obsidian: lê a biblioteca, resolve citekeys e páginas e gera as notas de referência que o Mandu e o Joaju leem", desc
assert cat == "pesquisa", cat
'

# 3. index.json do app com a descrição correta (tem precedência no gerador)
check "3. [MANIFESTO] downloads/tatupeba/index.json com descrição correta" python3 -c '
import json
man = json.load(open("site/downloads/tatupeba/index.json", encoding="utf-8"))
assert man["description"] == "A extração atual do acervo Zotero para o cofre Obsidian: lê a biblioteca, resolve citekeys e páginas e gera as notas de referência que o Mandu e o Joaju leem", man["description"]
'

# 4. catalog.json versionado com o verbete correto
check "4. [CATÁLOGO] catalog.json exibe o tatupeba como extrator do Zotero" python3 -c '
import json
cat = json.load(open("site/downloads/catalog.json", encoding="utf-8"))
meta = cat["apps"]["tatupeba"]["metadata"]
assert meta["description"] == "A extração atual do acervo Zotero para o cofre Obsidian: lê a biblioteca, resolve citekeys e páginas e gera as notas de referência que o Mandu e o Joaju leem", meta["description"]
'

# 5. Verbete versionado é idêntico ao que o gerador unificado produz
check "5. [GERADOR] verbete do tatupeba == saída de generate_unified_catalog" python3 -c '
import json, shutil, tempfile
from pathlib import Path
import scripts.banca_catalog as bc

committed = json.load(open("site/downloads/catalog.json", encoding="utf-8"))["apps"]["tatupeba"]
with tempfile.TemporaryDirectory() as td:
    tmp_dl = Path(td) / "downloads"
    shutil.copytree("site/downloads", tmp_dl)
    generated = bc.generate_unified_catalog(tmp_dl)
    gen_entry = generated["apps"]["tatupeba"]
    assert gen_entry == committed, (
        "verbete versionado diverge do gerador: "
        + json.dumps(gen_entry, ensure_ascii=False)
        + " != "
        + json.dumps(committed, ensure_ascii=False))
'

# 6. Vitrine de downloads sem o texto de firewall
check "6. [VITRINE] downloads/index.html sem firewall e com extrator do Zotero" python3 -c '
html = open("site/downloads/index.html", encoding="utf-8").read()
assert "Blindagem" not in html, "vitrine ainda fala em Blindagem"
assert "firewall" not in html.lower(), "vitrine ainda fala em firewall"
assert "\"tatupeba\": {" in html, "verbete do tatupeba ausente em APP_REGISTRY"
assert "A extração atual do acervo Zotero" in html, "descrição correta ausente da vitrine"
'

# 7. Nenhuma superfície versionada mantém o texto errado
check "7. [VARREDURA] 'Blindagem e firewall' fora das fontes e dos gerados" \
    bash -c '! grep -rn "Blindagem e firewall" scripts/banca_catalog.py scripts/rotate-downloads.py site/downloads/tatupeba/index.json site/downloads/catalog.json site/downloads/index.html'

# 8. Manifesto de canal v1 do tatupeba pelo mecanismo genérico (banca#73)
check "8. [CANAL V1] sync gera downloads/tatupeba/nightly.json com URLs canônicas" python3 -c '
import json, tempfile
from pathlib import Path
import scripts.banca_channel_manifest as cm

ver = "0.1.0-dev.20261214.abc1234"
def asset(target, platform, sha, size):
    return {"target": target, "type": "binary", "format": "raw",
            "filename": f"tatupeba-{ver}-{platform}",
            "url": f"https://bucket.2lp.in/downloads/tatupeba/nightly/tatupeba-{ver}-{platform}",
            "alias": "", "alias_url": "", "sha256": sha, "size": size}

catalog = {"apps": {"tatupeba": {"channels": {"dev": {"versions": [{
    "version": ver, "released_at": "2026-12-14T09:00:00Z", "commit": "abc1234",
    "assets": [
        asset("linux-x86_64", "linux-amd64", "a" * 64, 111),
        asset("linux-arm64", "linux-arm64", "b" * 64, 222),
        asset("windows-x86_64", "windows-amd64", "c" * 64, 333),
        {"target": "linux-x86_64", "type": "archive", "format": "tar.gz",
         "filename": f"tatupeba-{ver}-linux-amd64.tar.gz",
         "url": "https://bucket.2lp.in/downloads/tatupeba/nightly/x.tar.gz",
         "alias": "", "alias_url": "", "sha256": "d" * 64, "size": 444},
    ]}]}}}}}

with tempfile.TemporaryDirectory() as td:
    written = cm.sync_channel_manifests(catalog, td, size_resolver=lambda url: None)
    man_file = Path(td) / "tatupeba" / "nightly.json"
    assert man_file in written, written
    man = json.loads(man_file.read_text(encoding="utf-8"))
    assert man["schema_version"] == 1 and man["project"] == "tatupeba"
    assert man["channel"] == "nightly" and man["version"] == ver
    arts = {a["platform"]: a for a in man["artifacts"]}
    assert set(arts) == {"linux-amd64", "linux-arm64", "windows-amd64"}, arts.keys()
    assert arts["linux-amd64"]["url"] == f"https://banca.2lp.in/downloads/tatupeba/nightly/tatupeba-{ver}-linux-amd64"
    assert arts["linux-amd64"]["name"] == f"tatupeba-{ver}-linux-amd64"
    assert arts["linux-amd64"]["size"] == 111 and arts["windows-amd64"]["size"] == 333
'

echo "================================================================="
if [ "$FAIL" -gt 0 ]; then
    echo "💥 $FAIL TESTE(S) FALHARAM."
    exit 1
fi
echo "🎉 Todos os testes do verbete do tatupeba passaram!"
