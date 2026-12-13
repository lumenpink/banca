#!/usr/bin/env python3
"""
scripts/banca_channel_manifest.py — Manifesto de Canal v1 (#73)

Implementa o lado da Banca do contrato v1 de auto-atualização
(lumen/mocambo#12): um JSON por canal em
`https://banca.2lp.in/downloads/<app>/<canal>.json`
(`stable.json` / `nightly.json`), servido estaticamente pelo site —
a rota fica na raiz do app e não casa com os redirects
`stable/*`/`nightly/*` para o R2 (#43).

Duas entradas:
- Conversão do manifesto v1 gerado pelo próprio produtor
  (`mocambo generate-manifest`, publicado nos pacotes genéricos da
  Gambi): valida e reescreve as URLs para a base canônica da Banca.
- Geração a partir do catálogo unificado: a última versão de um canal
  com binários puros (asset `type: "binary"`, `format: "raw"`) vira o
  manifesto de canal. É o caminho do pipeline curador
  (`banca_pipeline.py`), sem mecanismo novo.

`sha256` e `size` são obrigatórios no contrato: artefato sem tamanho
conhecido (no asset ou via HEAD na URL pública) é omitido — nunca
entra com tamanho inventado.
"""

import argparse
import json
import re
import sys
import unittest
import urllib.error
import urllib.request
from pathlib import Path
from typing import Any, Callable, Dict, List, Optional

CANONICAL_BASE = "https://banca.2lp.in/downloads"
PLATFORMS = ("linux-amd64", "linux-arm64", "windows-amd64")
SHA256_REGEX = re.compile(r"^[a-f0-9]{64}$")

# Target do catálogo unificado -> plataforma do contrato v1
TARGET_TO_PLATFORM = {
    "linux-x86_64": "linux-amd64",
    "linux-amd64": "linux-amd64",
    "linux-arm64": "linux-arm64",
    "windows-x86_64": "windows-amd64",
    "windows-amd64": "windows-amd64",
}

# Canal do catálogo -> canal do contrato v1
CHANNEL_MAP = {
    "stable": "stable",
    "dev": "nightly",
    "nightly": "nightly",
}


def canonical_channel(channel: str) -> str:
    """Traduz o canal do catálogo para o canal do contrato v1."""
    try:
        return CHANNEL_MAP[channel]
    except KeyError:
        raise ValueError(f"Canal desconhecido: '{channel}'")


def canonical_url(app: str, channel_v1: str, name: str,
                  base_url: str = CANONICAL_BASE) -> str:
    return f"{base_url.rstrip('/')}/{app}/{channel_v1}/{name}"


def _validate_artifact(art: Any) -> Dict[str, Any]:
    """Valida um artefato do contrato v1; levanta ValueError se inválido."""
    if not isinstance(art, dict):
        raise ValueError("Artefato deve ser um objeto JSON")
    platform = art.get("platform")
    if platform not in PLATFORMS:
        raise ValueError(f"Plataforma inválida ou ausente: '{platform}'")
    name = art.get("name")
    if not name or not isinstance(name, str) or "/" in name:
        raise ValueError(f"Nome de artefato inválido: '{name}'")
    sha = str(art.get("sha256") or "").lower()
    if not SHA256_REGEX.match(sha):
        raise ValueError(f"SHA-256 inválido para '{name}': '{art.get('sha256')}'")
    size = art.get("size")
    if not isinstance(size, int) or isinstance(size, bool) or size <= 0:
        raise ValueError(f"Tamanho (size) obrigatório e positivo para '{name}'")
    return {"platform": platform, "name": name, "sha256": sha, "size": size}


def convert_v1_manifest(source: Dict[str, Any],
                        base_url: str = CANONICAL_BASE) -> Dict[str, Any]:
    """
    Converte o manifesto v1 gerado pelo produtor para o manifesto de
    canal canônico da Banca, reescrevendo as URLs dos artefatos para
    `base_url/<app>/<canal>/<name>`.
    """
    if not isinstance(source, dict):
        raise ValueError("Manifesto deve ser um objeto JSON")
    if source.get("schema_version") != 1:
        raise ValueError(
            f"schema_version esperado 1, obtido '{source.get('schema_version')}'")
    app = source.get("project") or source.get("app")
    if not app:
        raise ValueError("Manifesto sem campo 'project'")
    channel = canonical_channel(source.get("channel", ""))
    version = source.get("version")
    if not version:
        raise ValueError("Manifesto sem campo 'version'")

    artifacts = []
    for raw in source.get("artifacts", []):
        art = _validate_artifact(raw)
        art["url"] = canonical_url(app, channel, art["name"], base_url)
        artifacts.append({
            "platform": art["platform"],
            "name": art["name"],
            "url": art["url"],
            "sha256": art["sha256"],
            "size": art["size"],
        })
    if not artifacts:
        raise ValueError("Manifesto sem artefatos válidos")

    return {
        "schema_version": 1,
        "project": app,
        "channel": channel,
        "version": version,
        "published_at": source.get("published_at", ""),
        "artifacts": artifacts,
    }


def head_size_resolver(url: str, timeout: int = 10) -> Optional[int]:
    """Tamanho do artefato via HEAD (Content-Length); None se falhar."""
    req = urllib.request.Request(url, method="HEAD")
    req.add_header("User-Agent", "BancaChannelManifest/1.0 (+https://banca.2lp.in)")
    try:
        with urllib.request.urlopen(req, timeout=timeout) as resp:
            length = resp.headers.get("Content-Length")
            return int(length) if length else None
    except Exception:
        return None


def build_channel_manifest(
    app: str,
    channel: str,
    version_node: Dict[str, Any],
    size_resolver: Optional[Callable[[str], Optional[int]]] = None,
    base_url: str = CANONICAL_BASE,
) -> Dict[str, Any]:
    """
    Monta o manifesto de canal v1 da versão dada (nó do catálogo
    unificado), selecionando apenas binários puros
    (`type: "binary"`, `format: "raw"`).
    """
    channel_v1 = canonical_channel(channel)
    artifacts = []
    for asset in version_node.get("assets", []):
        if asset.get("type") != "binary" or asset.get("format") != "raw":
            continue
        platform = TARGET_TO_PLATFORM.get(asset.get("target", ""))
        if not platform:
            continue
        name = asset.get("filename") or ""
        sha = str(asset.get("sha256") or "").lower()
        if not name or "/" in name or not SHA256_REGEX.match(sha):
            continue
        size = asset.get("size")
        if not isinstance(size, int) or isinstance(size, bool) or size <= 0:
            size = None
            if size_resolver is not None:
                size = size_resolver(asset.get("url", ""))
            if not isinstance(size, int) or size <= 0:
                # Sem tamanho confiável, o artefato fica de fora:
                # o contrato exige size e ele nunca é inventado.
                continue
        artifacts.append({
            "platform": platform,
            "name": name,
            "url": canonical_url(app, channel_v1, name, base_url),
            "sha256": sha,
            "size": size,
        })

    return {
        "schema_version": 1,
        "project": app,
        "channel": channel_v1,
        "version": version_node.get("version", ""),
        "published_at": version_node.get("released_at", ""),
        "artifacts": artifacts,
    }


def sync_channel_manifests(
    catalog: Dict[str, Any],
    downloads_dir: Any,
    size_resolver: Optional[Callable[[str], Optional[int]]] = None,
    base_url: str = CANONICAL_BASE,
) -> List[Path]:
    """
    Escreve `site/downloads/<app>/<canal-v1>.json` para cada app/canal
    cuja última versão tenha binários puros. Sem binário puro, não
    toca em arquivo existente. Retorna os caminhos escritos.
    """
    resolver = size_resolver if size_resolver is not None else head_size_resolver
    downloads_path = Path(downloads_dir)
    written: List[Path] = []

    apps = catalog.get("apps", {})
    if not isinstance(apps, dict):
        return written

    for app, app_info in apps.items():
        channels = app_info.get("channels", {})
        if not isinstance(channels, dict):
            continue
        for ch_key in ("stable", "dev", "nightly"):
            ch_data = channels.get(ch_key)
            if not isinstance(ch_data, dict):
                continue
            versions = ch_data.get("versions", [])
            if not versions:
                continue
            manifest = build_channel_manifest(
                app, ch_key, versions[0],
                size_resolver=resolver, base_url=base_url,
            )
            if not manifest["artifacts"]:
                continue
            app_dir = downloads_path / app
            app_dir.mkdir(parents=True, exist_ok=True)
            out_file = app_dir / f"{manifest['channel']}.json"
            with open(out_file, "w", encoding="utf-8") as f:
                json.dump(manifest, f, indent=2, ensure_ascii=False)
                f.write("\n")
            written.append(out_file)

    return written


class TestBancaChannelManifest(unittest.TestCase):
    """Testes unitários internos do conversor/gerador."""

    def test_convert_rewrites_urls(self):
        src = {
            "schema_version": 1, "project": "mocambo", "channel": "stable",
            "version": "0.3.0", "published_at": "2026-12-13T18:00:00Z",
            "artifacts": [{
                "platform": "linux-amd64", "name": "mocambo-0.3.0-linux-amd64",
                "url": "mocambo-0.3.0-linux-amd64",
                "sha256": "a" * 64, "size": 10,
            }],
        }
        out = convert_v1_manifest(src)
        self.assertEqual(
            out["artifacts"][0]["url"],
            "https://banca.2lp.in/downloads/mocambo/stable/mocambo-0.3.0-linux-amd64")

    def test_convert_rejects_bad_schema(self):
        with self.assertRaises(ValueError):
            convert_v1_manifest({"schema_version": 2, "project": "mocambo",
                                 "channel": "stable", "version": "1.0.0",
                                 "artifacts": []})

    def test_build_selects_only_raw_binaries(self):
        node = {"version": "0.3.0", "released_at": "2026-12-13T18:00:00Z",
                "assets": [
                    {"target": "linux-x86_64", "type": "binary", "format": "raw",
                     "filename": "mocambo-0.3.0-linux-amd64",
                     "url": "https://bucket.2lp.in/x", "sha256": "b" * 64,
                     "size": 42},
                    {"target": "linux-x86_64", "type": "archive",
                     "format": "tar.gz",
                     "filename": "mocambo-0.3.0-linux-amd64.tar.gz",
                     "url": "https://bucket.2lp.in/y", "sha256": "c" * 64,
                     "size": 42},
                ]}
        man = build_channel_manifest("mocambo", "dev", node)
        self.assertEqual(man["channel"], "nightly")
        self.assertEqual(len(man["artifacts"]), 1)
        self.assertEqual(man["artifacts"][0]["platform"], "linux-amd64")


def main():
    parser = argparse.ArgumentParser(
        description="Manifesto de Canal v1 da Banca (#73)")
    parser.add_argument("--convert", help="Manifesto v1 do produtor a converter")
    parser.add_argument("--out", help="Destino do manifesto convertido "
                                      "(padrão: stdout)")
    parser.add_argument("--base-url", default=CANONICAL_BASE,
                        help="Base canônica das URLs dos artefatos")
    parser.add_argument("--sync-catalog",
                        help="Diretório downloads/ para sincronizar os "
                             "<canal>.json a partir do catalog.json")
    args = parser.parse_args()

    if args.convert:
        with open(args.convert, "r", encoding="utf-8") as f:
            source = json.load(f)
        try:
            manifest = convert_v1_manifest(source, base_url=args.base_url)
        except ValueError as e:
            print(f"❌ Manifesto inválido: {e}", file=sys.stderr)
            sys.exit(1)
        text = json.dumps(manifest, indent=2, ensure_ascii=False) + "\n"
        if args.out:
            Path(args.out).write_text(text, encoding="utf-8")
            print(f"✔ Manifesto de canal escrito em '{args.out}'.")
        else:
            sys.stdout.write(text)
        return

    if args.sync_catalog:
        downloads_path = Path(args.sync_catalog)
        catalog_file = downloads_path / "catalog.json"
        if not catalog_file.exists():
            print(f"❌ Catálogo não encontrado: {catalog_file}", file=sys.stderr)
            sys.exit(1)
        with open(catalog_file, "r", encoding="utf-8") as f:
            catalog = json.load(f)
        written = sync_channel_manifests(catalog, downloads_path,
                                         base_url=args.base_url)
        for path in written:
            print(f"✔ Manifesto de canal sincronizado: {path}")
        if not written:
            print("Nenhum manifesto de canal gerado (sem binários puros).")
        return

    parser.print_help()


if __name__ == "__main__":
    main()
