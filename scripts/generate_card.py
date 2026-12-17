#!/usr/bin/env python3
# APOSENTADO em 2026-12-17 (ticket banca#112).
# Este gerador imprimia badges de linguagem, URLs e rodapes com meta/licenca
# nas imagens, em violacao do modelo de banner da Banca (GOST SS9.3,
# docs/dev/modelo-de-banner.md). O gerador vigente e
# scripts/gerar-banners-modelo.py (fundo tematico + nome + tagline).
import sys

print("APOSENTADO: usa scripts/gerar-banners-modelo.py (modelo em docs/dev/modelo-de-banner.md)", file=sys.stderr)
sys.exit(1)
