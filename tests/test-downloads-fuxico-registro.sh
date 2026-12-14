#!/usr/bin/env bash
# ==============================================================================
# 🧪 [TESTE] Registro do app fuxico na Banca (#75)
# O fuxico consta de DEFAULT_APPS (catálogo e rotação), tem
# site/downloads/fuxico/index.json, verbete no catalog.json idêntico ao
# do gerador unificado, vitrine conhece o app e o mecanismo genérico de
# manifesto de canal v1 (banca#73) gera downloads/fuxico/<canal>.json.
# Fecha a pendência nomeada de lumen/fuxico#49.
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
echo "🧪 [TESTE] Registro do app fuxico na Banca (#75)"
echo "================================================================="

DESC="Compartilhamento rápido de arquivos e encurtador de links sem burocracia nem complicação"

# 1. DEFAULT_APPS do gerador do catálogo unificado
check "1. fuxico em DEFAULT_APPS de scripts/banca_catalog.py" python3 -c '
import scripts.banca_catalog as bc
apps = {slug: (name, desc, cat) for slug, name, desc, cat in bc.DEFAULT_APPS}
assert "fuxico" in apps, "fuxico ausente de DEFAULT_APPS (banca_catalog)"
name, desc, cat = apps["fuxico"]
assert name == "Fuxico", name
assert desc == "Compartilhamento rápido de arquivos e encurtador de links sem burocracia nem complicação", desc
'

# 2. DEFAULT_APPS do gerenciador de rotação/manifestos
check "2. fuxico em DEFAULT_APPS de scripts/rotate-downloads.py" python3 -c '
import importlib.util
spec = importlib.util.spec_from_file_location("rotate_downloads", "scripts/rotate-downloads.py")
mod = importlib.util.module_from_spec(spec)
spec.loader.exec_module(mod)
slugs = [slug for slug, _t, _d, _c in mod.DEFAULT_APPS]
assert "fuxico" in slugs, "fuxico ausente de DEFAULT_APPS (rotate-downloads)"
'

# 3. generate_default_manifests semeia o index.json do fuxico
check "3. [ROTAÇÃO] --generate-defaults cria downloads/fuxico/index.json" python3 -c '
import subprocess, tempfile, json
from pathlib import Path
with tempfile.TemporaryDirectory() as td:
    r = subprocess.run(["python3", "scripts/rotate-downloads.py", "--generate-defaults", td],
                       capture_output=True, text=True)
    assert r.returncode == 0, r.stderr
    man = Path(td) / "fuxico" / "index.json"
    assert man.exists(), "index.json do fuxico não foi semeado"
    data = json.loads(man.read_text(encoding="utf-8"))
    assert data["app"] == "fuxico" and data["stables"] == [] and data["nightlies"] == []
'

# 4. Manifesto de compatibilidade versionado, canais vazios
check "4. site/downloads/fuxico/index.json no formato de compatibilidade" python3 -c '
import json
data = json.load(open("site/downloads/fuxico/index.json", encoding="utf-8"))
assert data["app"] == "fuxico", data.get("app")
assert data["name"] == "Fuxico", data.get("name")
assert data["description"] == "Compartilhamento rápido de arquivos e encurtador de links sem burocracia nem complicação", data.get("description")
assert data["repo"] == "https://gambi.2lp.in/lumen/fuxico", data.get("repo")
assert data["stable_latest"] == "" and data["nightly_latest"] == ""
assert data["stables"] == [] and data["nightlies"] == []
'

# 5. Verbete no catalog.json com canais stable/dev nos limites 5/10
check "5. catalog.json tem verbete fuxico com canais e limites do schema" python3 -c '
import json
cat = json.load(open("site/downloads/catalog.json", encoding="utf-8"))
assert "fuxico" in cat["apps"], "fuxico ausente do catalog.json"
entry = cat["apps"]["fuxico"]
meta = entry["metadata"]
assert meta["name"] == "Fuxico", meta
assert meta["description"] == "Compartilhamento rápido de arquivos e encurtador de links sem burocracia nem complicação", meta
assert meta["homepage"] == "https://2lp.in/fuxico", meta
assert meta["repo"] == "https://gambi.2lp.in/lumen/fuxico", meta
stable = entry["channels"]["stable"]
dev = entry["channels"]["dev"]
assert stable["label"] == "Versão Recomendada" and stable["history_limit"] == 5
assert dev["label"] == "Versão Experimental" and dev["history_limit"] == 10
assert stable["latest_version"] == "" and dev["latest_version"] == ""
assert stable["versions"] == [] and dev["versions"] == []
'

# 6. Catálogo inteiro válido contra o schema declarativo
check "6. catalog.json valida contra o schema" \
    python3 scripts/banca_catalog.py --validate site/downloads/catalog.json --schema site/downloads/catalog.schema.json

# 7. Verbete versionado é idêntico ao que o gerador unificado produz
check "7. [GERADOR] verbete do fuxico == saída de generate_unified_catalog" python3 -c '
import json, shutil, tempfile
from pathlib import Path
import scripts.banca_catalog as bc

committed = json.load(open("site/downloads/catalog.json", encoding="utf-8"))["apps"]["fuxico"]
with tempfile.TemporaryDirectory() as td:
    tmp_dl = Path(td) / "downloads"
    shutil.copytree("site/downloads", tmp_dl)
    generated = bc.generate_unified_catalog(tmp_dl)
    assert "fuxico" in generated["apps"], "gerador não produziu verbete do fuxico"
    gen_entry = generated["apps"]["fuxico"]
    assert gen_entry == committed, (
        "verbete versionado diverge do gerador: "
        + json.dumps(gen_entry, ensure_ascii=False)
        + " != "
        + json.dumps(committed, ensure_ascii=False))
'

# 8. Vitrine: seletor e APP_REGISTRY conhecem o fuxico
check "8. [VITRINE] option e APP_REGISTRY do fuxico em downloads/index.html" python3 -c '
html = open("site/downloads/index.html", encoding="utf-8").read()
assert "<option value=\"fuxico\">" in html, "option do fuxico ausente no seletor"
assert "\"fuxico\": {" in html, "verbete do fuxico ausente em APP_REGISTRY"
assert "https://gambi.2lp.in/lumen/fuxico" in html
'

# 9. Manifesto de canal v1 do fuxico pelo mecanismo genérico (banca#73)
check "9. [CANAL V1] sync gera downloads/fuxico/nightly.json com URLs canônicas" python3 -c '
import json, tempfile
from pathlib import Path
import scripts.banca_channel_manifest as cm

ver = "0.3.0-dev.20261214.abc1234"
def asset(target, platform, sha, size):
    return {"target": target, "type": "binary", "format": "raw",
            "filename": f"fux-{ver}-{platform}",
            "url": f"https://bucket.2lp.in/downloads/fuxico/nightly/fux-{ver}-{platform}",
            "alias": "", "alias_url": "", "sha256": sha, "size": size}

catalog = {"apps": {"fuxico": {"channels": {"dev": {"versions": [{
    "version": ver, "released_at": "2026-12-14T09:00:00Z", "commit": "abc1234",
    "assets": [
        asset("linux-x86_64", "linux-amd64", "a" * 64, 111),
        asset("linux-arm64", "linux-arm64", "b" * 64, 222),
        asset("windows-x86_64", "windows-amd64", "c" * 64, 333),
        {"target": "linux-x86_64", "type": "archive", "format": "tar.gz",
         "filename": f"fux-{ver}-linux-amd64.tar.gz",
         "url": "https://bucket.2lp.in/downloads/fuxico/nightly/x.tar.gz",
         "alias": "", "alias_url": "", "sha256": "d" * 64, "size": 444},
    ]}]}}}}}

with tempfile.TemporaryDirectory() as td:
    written = cm.sync_channel_manifests(catalog, td, size_resolver=lambda url: None)
    man_file = Path(td) / "fuxico" / "nightly.json"
    assert man_file in written, written
    man = json.loads(man_file.read_text(encoding="utf-8"))
    assert man["schema_version"] == 1 and man["project"] == "fuxico"
    assert man["channel"] == "nightly" and man["version"] == ver
    arts = {a["platform"]: a for a in man["artifacts"]}
    assert set(arts) == {"linux-amd64", "linux-arm64", "windows-amd64"}, arts.keys()
    assert arts["linux-amd64"]["url"] == f"https://banca.2lp.in/downloads/fuxico/nightly/fux-{ver}-linux-amd64"
    assert arts["linux-amd64"]["name"] == f"fux-{ver}-linux-amd64"
    assert arts["linux-amd64"]["size"] == 111 and arts["windows-amd64"]["size"] == 333
'

echo "================================================================="
if [ "$FAIL" -gt 0 ]; then
    echo "💥 $FAIL TESTE(S) FALHARAM."
    exit 1
fi
echo "🎉 Todos os testes do registro do fuxico passaram!"
