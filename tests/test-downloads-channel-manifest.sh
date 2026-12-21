#!/usr/bin/env bash
# ==============================================================================
# 🧪 [TESTE] Manifesto de Canal v1 do Mocambo (#73)
# Contrato v1 (mocambo#12): downloads/mocambo/<canal>.json com binários
# puros (platform/name/url/sha256/size), gerado pelo pipeline curador,
# e poda 5/10 cobrindo binários puros sem extensão.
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
echo "🧪 [TESTE] Manifesto de Canal v1 do Mocambo (#73)"
echo "================================================================="

SCRIPT="scripts/banca_channel_manifest.py"

check "1. Verificando existência de $SCRIPT" test -f "$SCRIPT"

check "2. Suíte interna de testes unitários do conversor" python3 -m unittest scripts.banca_channel_manifest

# Conversão do manifesto v1 gerado pelo mocambo: URLs canônicas da Banca
check "3. [CONVERSÃO] Manifesto v1 do mocambo vira manifesto de canal canônico" python3 -c '
import json, tempfile, os
import scripts.banca_channel_manifest as cm

src = {
    "schema_version": 1,
    "project": "mocambo",
    "channel": "nightly",
    "version": "0.3.0-dev.20261213.9696405",
    "published_at": "2026-12-13T21:00:00Z",
    "artifacts": [
        {"platform": "linux-amd64", "name": "mocambo-0.3.0-dev.20261213.9696405-linux-amd64",
         "url": "mocambo-0.3.0-dev.20261213.9696405-linux-amd64",
         "sha256": "a" * 64, "size": 1234567},
        {"platform": "windows-amd64", "name": "mocambo-0.3.0-dev.20261213.9696405-windows-amd64",
         "url": "https://banca.2lp.in/downloads/mocambo/nightly/mocambo-0.3.0-dev.20261213.9696405-windows-amd64",
         "sha256": "b" * 64, "size": 2345678},
    ],
}

out = cm.convert_v1_manifest(src)
assert out["schema_version"] == 1 and out["channel"] == "nightly"
assert out["version"] == "0.3.0-dev.20261213.9696405"
urls = {a["platform"]: a["url"] for a in out["artifacts"]}
assert urls["linux-amd64"] == "https://banca.2lp.in/downloads/mocambo/nightly/mocambo-0.3.0-dev.20261213.9696405-linux-amd64", urls
assert urls["windows-amd64"].endswith("/nightly/mocambo-0.3.0-dev.20261213.9696405-windows-amd64")
sizes = {a["platform"]: a["size"] for a in out["artifacts"]}
assert sizes == {"linux-amd64": 1234567, "windows-amd64": 2345678}

# sha256 inválido e size ausente devem ser rejeitados
for bad in [
    {"platform": "linux-amd64", "name": "x", "url": "x", "sha256": "zz", "size": 1},
    {"platform": "linux-amd64", "name": "x", "url": "x", "sha256": "a" * 64},
    {"platform": "plan9-amd64", "name": "x", "url": "x", "sha256": "a" * 64, "size": 1},
]:
    bad_src = dict(src, artifacts=[bad])
    try:
        cm.convert_v1_manifest(bad_src)
        raise AssertionError(f"artefato inválido aceito: {bad}")
    except ValueError:
        pass
'

# Geração a partir do nó de versão do catálogo unificado
check "4. [GERAÇÃO] Nó do catálogo com binário puro gera manifesto v1" python3 -c '
import scripts.banca_channel_manifest as cm

node = {
    "version": "0.3.0",
    "released_at": "2026-12-13T18:00:00Z",
    "assets": [
        {"target": "linux-x86_64", "type": "binary", "format": "raw",
         "filename": "mocambo-0.3.0-linux-amd64",
         "url": "https://bucket.2lp.in/downloads/mocambo/stable/mocambo-0.3.0-linux-amd64",
         "sha256": "c" * 64, "size": 999},
        {"target": "linux-arm64", "type": "binary", "format": "raw",
         "filename": "mocambo-0.3.0-linux-arm64",
         "url": "https://bucket.2lp.in/downloads/mocambo/stable/mocambo-0.3.0-linux-arm64",
         "sha256": "d" * 64},
        {"target": "linux-x86_64", "type": "archive", "format": "tar.gz",
         "filename": "mocambo-0.3.0-linux-amd64.tar.gz",
         "url": "https://bucket.2lp.in/downloads/mocambo/stable/mocambo-0.3.0-linux-amd64.tar.gz",
         "sha256": "e" * 64, "size": 555},
    ],
}

# linux-arm64 sem size no asset: resolvido pelo size_resolver injetado
man = cm.build_channel_manifest("mocambo", "stable", node, size_resolver=lambda url: 777)
assert man["channel"] == "stable" and man["version"] == "0.3.0"
arts = {a["platform"]: a for a in man["artifacts"]}
assert set(arts) == {"linux-amd64", "linux-arm64"}, arts.keys()
assert arts["linux-amd64"]["size"] == 999
assert arts["linux-arm64"]["size"] == 777
assert arts["linux-amd64"]["url"] == "https://banca.2lp.in/downloads/mocambo/stable/mocambo-0.3.0-linux-amd64"
assert arts["linux-amd64"]["name"] == "mocambo-0.3.0-linux-amd64"

# Sem size e sem resolver: artefato é omitido, nunca entra inventado
man2 = cm.build_channel_manifest("mocambo", "stable", node)
arts2 = {a["platform"] for a in man2["artifacts"]}
assert arts2 == {"linux-amd64"}, arts2
'

# Poda 5/10 cobrindo binários puros sem extensão
check "5. [RETENÇÃO] Purga cobre binários puros sem extensão e protege aliases" python3 -c '
import scripts.banca_storage as bs

stable = ["mocambo/stable/mocambo-latest-linux-amd64"] + [
    f"mocambo/stable/mocambo-0.3.{i}-linux-amd64" for i in range(7)
] + [
    f"mocambo/stable/mocambo-0.3.{i}-linux-arm64" for i in range(7)
]
purged = bs.compute_purge_objects(stable, app="mocambo", channel="stable", limit=5)
assert not any("latest" in k for k in purged), purged
assert "mocambo/stable/mocambo-0.3.0-linux-amd64" in purged, purged
assert "mocambo/stable/mocambo-0.3.1-linux-arm64" in purged, purged
assert "mocambo/stable/mocambo-0.3.6-linux-amd64" not in purged, purged
assert "mocambo/stable/mocambo-0.3.2-linux-amd64" not in purged, purged

nightly = [
    f"mocambo/nightly/mocambo-0.3.0-dev.202612{i:02d}.abc123{i}-linux-amd64" for i in range(12)
]
purged_n = bs.compute_purge_objects(nightly, app="mocambo", channel="nightly", limit=10)
assert len(purged_n) == 2, purged_n
assert "mocambo/nightly/mocambo-0.3.0-dev.20261200.abc1230-linux-amd64" in purged_n, purged_n
'

# Encaixe no pipeline curador: release do mocambo gera o <canal>.json
check "6. [PIPELINE] run_pipeline do mocambo escreve downloads/mocambo/nightly.json" python3 -c '
import json, tempfile
from pathlib import Path
from unittest.mock import MagicMock
import scripts.banca_pipeline as bp

mock_audit = MagicMock()
mock_audit.audit_new_release.return_value = (True, [])
mock_audit.audit_active_history.return_value = (True, [])

payload = {
    "app": "mocambo", "channel": "nightly", "version": "0.3.0-dev.20261213.9696405",
    "commit": "9696405", "repo_slug": "lumen/mocambo", "run_id": "1",
    "assets": [
        {"target": "linux-x86_64", "type": "binary", "format": "raw",
         "filename": "mocambo-0.3.0-dev.20261213.9696405-linux-amd64", "alias": "",
         "sha256": "f" * 64, "size": 4242},
        {"target": "linux-x86_64", "type": "archive", "format": "tar.gz",
         "filename": "mocambo-0.3.0-dev.20261213.9696405-linux-amd64.tar.gz", "alias": "",
         "sha256": "0" * 64},
    ],
}

with tempfile.TemporaryDirectory() as td:
    dl = Path(td) / "downloads"
    (dl / "mocambo").mkdir(parents=True)
    catalog = {"$schema": "./catalog.schema.json", "updated_at": "", "apps": {}}
    cat_path = dl / "catalog.json"
    cat_path.write_text(json.dumps(catalog), encoding="utf-8")

    ok, msg = bp.run_pipeline(payload, catalog_path=str(cat_path),
                              audit_module=mock_audit, storage_module=MagicMock())
    assert ok, msg
    man_file = dl / "mocambo" / "nightly.json"
    assert man_file.exists(), "nightly.json não foi gerado pelo pipeline"
    man = json.loads(man_file.read_text(encoding="utf-8"))
    assert man["schema_version"] == 1 and man["channel"] == "nightly"
    assert man["version"] == "0.3.0-dev.20261213.9696405"
    assert len(man["artifacts"]) == 1, man["artifacts"]
    art = man["artifacts"][0]
    assert art["platform"] == "linux-amd64" and art["size"] == 4242
    assert art["url"] == "https://banca.2lp.in/downloads/mocambo/nightly/mocambo-0.3.0-dev.20261213.9696405-linux-amd64"
'

# O dispatch.yml foi aposentado no banca#131: quem versiona os
# manifestos de canal é o ciclo normal do repo (a curadoria nova é
# o kombinat#78). Guarda-se a ausência do workflow antigo.
check "7. dispatch.yml aposentado (banca#131)" test ! -f .forgejo/workflows/dispatch.yml

echo "================================================================="
if [ "$FAIL" -gt 0 ]; then
    echo "💥 $FAIL TESTE(S) FALHARAM."
    exit 1
fi
echo "🎉 Todos os testes do manifesto de canal v1 passaram!"
