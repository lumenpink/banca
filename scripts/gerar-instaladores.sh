#!/usr/bin/env bash
# ==============================================================================
# scripts/gerar-instaladores.sh — Gerador de Instaladores Dinâmicos da Banca (#38 & #40)
# Suporta binários diretos e pacotes compostos (.tar.gz/.zip) com múltiplos executáveis
# e preservação de documentação (README.md e LICENSE) em ~/.local/share/doc/<app>/.
# ==============================================================================
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
SITE_DIR="$REPO_ROOT/site"
INSTALL_DIR="$SITE_DIR/install"

mkdir -p "$INSTALL_DIR"

APPS=(
  "cccp"
  "navalha"
  "lauda"
  "lacraia"
  "joaju"
  "svyaz"
  "mayak"
  "kvant"
  "ayvu"
  "tuitata"
  "baquara"
  "mocambo"
  "hendu"
  "mandu"
  "tatupeba"
  "jornaleira"
  "pult"
)

# banca#102: apps com o canal nightly SUSPENSO. O manifesto/alias
# nightly-latest destes apps está inexistente (404) na origem; enquanto o
# manifesto não voltar (200) — correção do gossnab#103 + re-despacho por
# quem tem acesso ao servidor — o instalador nightly NÃO é oferecido: é
# gerado um aviso de indisponibilidade. Para reverter: retirar o app desta
# lista, retirar a guarda correspondente no instalador genérico abaixo e
# regenerar. Ver docs/dev/tatupeba-nightly-suspenso-102.md
NIGHTLY_SUSPENDED_APPS=("tatupeba")

nightly_suspended() {
  local candidate="$1" suspended
  for suspended in "${NIGHTLY_SUSPENDED_APPS[@]}"; do
    [ "$suspended" = "$candidate" ] && return 0
  done
  return 1
}

# Gera o aviso de indisponibilidade que substitui o instalador nightly
# de um app suspenso (banca#102): sem nenhuma lógica de download.
gerar_stub_nightly_suspenso() {
  local app="$1"
  local outfile="$2"

  cat << EOF_STUB > "$outfile"
#!/bin/sh
# ==============================================================================
# BANCA - Canal nightly temporariamente indisponível (banca#102)
# App: $app | Canal: nightly (suspenso)
# ==============================================================================
printf "\n\033[1;33m[AVISO BANCA]\033[0m O canal nightly do $app está temporariamente indisponível.\n" >&2
printf "O manifesto nightly deste app não existe neste momento (banca#102).\n" >&2
printf "Usa o canal estável: curl -fsSL https://banca.2lp.in/install/$app | sh\n\n" >&2
exit 1
EOF_STUB

  chmod 755 "$outfile"
}

gerar_script_app() {
  local app="$1"
  local channel="$2"
  local outfile="$3"

  cat << 'EOF_HEADER' > "$outfile"
#!/bin/sh
# ==============================================================================
# BANCA - Instalador Rápido de Aplicativos e Ferramentas (banca.2lp.in)
EOF_HEADER

  cat << EOF_CONFIG >> "$outfile"
# App: $app | Canal: $channel
# ==============================================================================
set -e

APP="$app"
CHANNEL="$channel"
BANCA_URL="https://banca.2lp.in"
EOF_CONFIG

  cat << 'EOF_BODY' >> "$outfile"

# 1. Rejeição incondicional de sistemas Apple / Darwin
OS_NAME="${UNAME_OVERRIDE:-$(uname -s)}"
case "$OS_NAME" in
    Darwin*)
        printf "\n\033[1;31m[AVISO BANCA]\033[0m macOS/Darwin não é suportado pelos programas da Banca. Disponível para Linux e Android.\n\n" >&2
        exit 1
        ;;
    Linux*)
        ;;
    *)
        printf "\n\033[1;31m[ERRO BANCA]\033[0m Sistema operacional '%s' não suportado.\n" "$OS_NAME" >&2
        exit 1
        ;;
esac

# 2. Detecção de arquitetura
RAW_ARCH="${ARCH_OVERRIDE:-$(uname -m)}"
case "$RAW_ARCH" in
    x86_64|amd64)
        ARCH="linux-amd64"
        ;;
    aarch64|arm64)
        ARCH="linux-arm64"
        ;;
    *)
        printf "\n\033[1;31m[ERRO BANCA]\033[0m Arquitetura '%s' não suportada para %s.\n" "$RAW_ARCH" "$APP" >&2
        exit 1
        ;;
esac

# 3. Determinação do diretório de destino (sem root por padrão)
if [ -n "$BINDIR" ]; then
    TARGET_DIR="$BINDIR"
elif [ "$(id -u)" -eq 0 ]; then
    TARGET_DIR="/usr/local/bin"
else
    TARGET_DIR="${HOME}/.local/bin"
fi

mkdir -p "$TARGET_DIR"

# 4. Resolução da URL de download a partir do manifesto da Banca
MANIFEST_URL="${BANCA_URL}/downloads/${APP}/index.json"
RESOLVED_URL=""

if command -v curl >/dev/null 2>&1; then
    MANIFEST_CONTENT=$(curl -fsSL "$MANIFEST_URL" 2>/dev/null || true)
elif command -v wget >/dev/null 2>&1; then
    MANIFEST_CONTENT=$(wget -qO- "$MANIFEST_URL" 2>/dev/null || true)
else
    MANIFEST_CONTENT=""
fi

if [ -n "$MANIFEST_CONTENT" ]; then
    if command -v python3 >/dev/null 2>&1; then
        RESOLVED_URL=$(printf '%s' "$MANIFEST_CONTENT" | python3 -c "
import sys, json
try:
    d = json.load(sys.stdin)
    sec = 'stables' if '$CHANNEL' == 'stable' else 'nightlies'
    entries = d.get(sec, [])
    if entries:
        art = entries[0].get('artifacts', {}).get('$ARCH', {})
        u = art.get('binary_url') or art.get('url') or entries[0].get('url', '')
        if u and (u.startswith('http://') or u.startswith('https://')):
            print(u)
except Exception:
    pass
" 2>/dev/null || true)
    fi
    if [ -z "$RESOLVED_URL" ]; then
        RESOLVED_URL=$(printf '%s' "$MANIFEST_CONTENT" | grep -o 'https://bucket.2lp.in/[^"]*' | grep "/${CHANNEL}/" | grep "$ARCH" | head -n 1 || true)
    fi
fi

if [ -z "$RESOLVED_URL" ]; then
    if [ "$CHANNEL" = "nightly" ]; then
        DOWNLOAD_URL="${BANCA_URL}/downloads/${APP}/nightly-latest/${APP}-${ARCH}"
        FALLBACK_URL="${BANCA_URL}/downloads/${APP}/nightly-latest/${APP}"
    else
        DOWNLOAD_URL="${BANCA_URL}/downloads/${APP}/stable-latest/${APP}-${ARCH}"
        FALLBACK_URL="${BANCA_URL}/downloads/${APP}/stable-latest/${APP}"
    fi
else
    DOWNLOAD_URL="$RESOLVED_URL"
    FALLBACK_URL="${BANCA_URL}/downloads/${APP}/${CHANNEL}-latest/${APP}-${ARCH}"
fi

printf "\033[1;33m★ [BANCA]\033[0m Instalando \033[1m%s\033[0m (%s) em \033[1m%s\033[0m...\n" "$APP" "$CHANNEL" "$TARGET_DIR"

TMP_WORK_DIR=$(mktemp -d 2>/dev/null || mktemp -d -t 'banca-install')
trap 'rm -rf "$TMP_WORK_DIR"' EXIT INT TERM
TMP_FILE="${TMP_WORK_DIR}/package.download"

download_file() {
    url="$1"
    dest="$2"
    if command -v curl >/dev/null 2>&1; then
        curl -fsSL "$url" -o "$dest"
    elif command -v wget >/dev/null 2>&1; then
        wget -qO "$dest" "$url"
    else
        printf "\033[1;31m[ERRO BANCA]\033[0m curl ou wget são necessários para o download.\n" >&2
        return 1
    fi
}

if ! download_file "$DOWNLOAD_URL" "$TMP_FILE"; then
    if ! download_file "$FALLBACK_URL" "$TMP_FILE"; then
        printf "\033[1;31m[ERRO BANCA]\033[0m Falha ao baixar %s a partir de %s\n" "$APP" "$DOWNLOAD_URL" >&2
        exit 1
    fi
fi

# Detectar se o arquivo baixado é um arquivo compactado (tarball ou zip)
EXTRACT_DIR="${TMP_WORK_DIR}/extracted"
mkdir -p "$EXTRACT_DIR"
IS_ARCHIVE=0

if gzip -t "$TMP_FILE" >/dev/null 2>&1 || tar -tzf "$TMP_FILE" >/dev/null 2>&1; then
    tar -xzf "$TMP_FILE" -C "$EXTRACT_DIR" 2>/dev/null && IS_ARCHIVE=1
elif unzip -tq "$TMP_FILE" >/dev/null 2>&1; then
    unzip -q "$TMP_FILE" -d "$EXTRACT_DIR" 2>/dev/null && IS_ARCHIVE=1
fi

DOC_DIR="${TARGET_DIR}/../share/doc/${APP}"

if [ "$IS_ARCHIVE" -eq 1 ]; then
    # Instalar todos os binários executáveis encontrados no pacote descompactado
    INSTALLED_COUNT=0
    for exec_path in "$EXTRACT_DIR"/*; do
        [ -f "$exec_path" ] || continue
        bname=$(basename "$exec_path")
        case "$bname" in
            *.md|*.txt|*.json|*.sh|*.png|*.svg|*.apk|*.zip|*.tar.gz)
                continue
                ;;
        esac
        if [ -x "$exec_path" ] || [ "$bname" = "$APP" ] || [ "$bname" = "${APP}-tui" ] || [ "$bname" = "${APP}-gui" ]; then
            mv -f "$exec_path" "${TARGET_DIR}/${bname}"
            chmod 755 "${TARGET_DIR}/${bname}"
            printf "  ✓ Instalado executável: \033[1m%s/%s\033[0m\n" "$TARGET_DIR" "$bname"
            INSTALLED_COUNT=$((INSTALLED_COUNT + 1))
        fi
    done

    # Preservar documentação e licença
    mkdir -p "$DOC_DIR" 2>/dev/null || true
    for doc_path in "$EXTRACT_DIR"/README* "$EXTRACT_DIR"/LICENSE* "$EXTRACT_DIR"/COPYING*; do
        [ -f "$doc_path" ] || continue
        dname=$(basename "$doc_path")
        cp -f "$doc_path" "${DOC_DIR}/${dname}" 2>/dev/null || true
    done

    if [ -d "$DOC_DIR" ] && [ "$(ls -A "$DOC_DIR" 2>/dev/null)" ]; then
        printf "  ★ Documentação e licença salvas em: \033[1m%s\033[0m\n" "$DOC_DIR"
    fi
else
    chmod 755 "$TMP_FILE"
    mv -f "$TMP_FILE" "${TARGET_DIR}/${APP}"
    printf "  ✓ Instalado executável: \033[1m%s/%s\033[0m\n" "$TARGET_DIR" "$APP"
fi

printf "\033[1;32m✓ [SUCESSO]\033[0m %s instalado com sucesso em %s/%s!\n" "$APP" "$TARGET_DIR" "$APP"

# 5. Verificação de PATH
case ":$PATH:" in
    *:"$TARGET_DIR":*)
        ;;
    *)
        printf "\n\033[1;33m[AVISO DE PATH]\033[0m O diretório '%s' não está no seu \$PATH.\n" "$TARGET_DIR"
        printf "Para executar '%s' diretamente no terminal, adicione a linha abaixo ao seu ~/.bashrc, ~/.zshrc ou ~/.profile:\n\n" "$APP"
        printf "    export PATH=\"%s:\$PATH\"\n\n" "$TARGET_DIR"
        ;;
esac
EOF_BODY

  chmod 755 "$outfile"
}

# 1. Gerar instaladores dedicados (estável e nightly) para cada app
for app in "${APPS[@]}"; do
  gerar_script_app "$app" "stable" "$INSTALL_DIR/$app"
  if nightly_suspended "$app"; then
    # banca#102: nightly suspenso — aviso em vez de instalador
    gerar_stub_nightly_suspenso "$app" "$INSTALL_DIR/${app}-nightly"
  else
    gerar_script_app "$app" "nightly" "$INSTALL_DIR/${app}-nightly"
  fi
done

# 2. Gerar instalador genérico site/install.sh
cat << 'EOF_GENERIC' > "$SITE_DIR/install.sh"
#!/bin/sh
# ==============================================================================
# BANCA - Instalador Rápido de Aplicativos e Ferramentas (banca.2lp.in)
# Instalador Dinâmico Genérico
# Uso: curl -fsSL https://banca.2lp.in/install.sh | sh -s -- <app> [--nightly]
# ==============================================================================
set -e

APP="${1:-cccp}"
CHANNEL="stable"

# Parse arguments
for arg in "$@"; do
    case "$arg" in
        --nightly|-n)
            CHANNEL="nightly"
            ;;
        --help|-h)
            printf "Uso: curl -fsSL https://banca.2lp.in/install.sh | sh -s -- <app> [--nightly]\n"
            exit 0
            ;;
        -*)
            ;;
        *)
            APP="$arg"
            ;;
    esac
done

# banca#102: canal nightly suspenso (manifesto nightly-latest inexistente).
# Manter em sincronia com NIGHTLY_SUSPENDED_APPS no topo deste gerador.
if [ "$CHANNEL" = "nightly" ] && [ "$APP" = "tatupeba" ]; then
    printf "\n\033[1;33m[AVISO BANCA]\033[0m O canal nightly do tatupeba está temporariamente indisponível (banca#102).\n" >&2
    printf "Usa o canal estável: curl -fsSL https://banca.2lp.in/install.sh | sh -s -- tatupeba\n\n" >&2
    exit 1
fi

BANCA_URL="https://banca.2lp.in"

# 1. Rejeição incondicional de sistemas Apple / Darwin
OS_NAME="${UNAME_OVERRIDE:-$(uname -s)}"
case "$OS_NAME" in
    Darwin*)
        printf "\n\033[1;31m[AVISO BANCA]\033[0m macOS/Darwin não é suportado pelos programas da Banca. Disponível para Linux e Android.\n\n" >&2
        exit 1
        ;;
    Linux*)
        ;;
    *)
        printf "\n\033[1;31m[ERRO BANCA]\033[0m Sistema operacional '%s' não suportado.\n" "$OS_NAME" >&2
        exit 1
        ;;
esac

# 2. Detecção de arquitetura
RAW_ARCH="${ARCH_OVERRIDE:-$(uname -m)}"
case "$RAW_ARCH" in
    x86_64|amd64)
        ARCH="linux-amd64"
        ;;
    aarch64|arm64)
        ARCH="linux-arm64"
        ;;
    *)
        printf "\n\033[1;31m[ERRO BANCA]\033[0m Arquitetura '%s' não suportada para %s.\n" "$RAW_ARCH" "$APP" >&2
        exit 1
        ;;
esac

# 3. Determinação do diretório de destino (sem root por padrão)
if [ -n "$BINDIR" ]; then
    TARGET_DIR="$BINDIR"
elif [ "$(id -u)" -eq 0 ]; then
    TARGET_DIR="/usr/local/bin"
else
    TARGET_DIR="${HOME}/.local/bin"
fi

mkdir -p "$TARGET_DIR"

# 4. Resolução da URL de download a partir do manifesto da Banca
MANIFEST_URL="${BANCA_URL}/downloads/${APP}/index.json"
RESOLVED_URL=""

if command -v curl >/dev/null 2>&1; then
    MANIFEST_CONTENT=$(curl -fsSL "$MANIFEST_URL" 2>/dev/null || true)
elif command -v wget >/dev/null 2>&1; then
    MANIFEST_CONTENT=$(wget -qO- "$MANIFEST_URL" 2>/dev/null || true)
else
    MANIFEST_CONTENT=""
fi

if [ -n "$MANIFEST_CONTENT" ]; then
    if command -v python3 >/dev/null 2>&1; then
        RESOLVED_URL=$(printf '%s' "$MANIFEST_CONTENT" | python3 -c "
import sys, json
try:
    d = json.load(sys.stdin)
    sec = 'stables' if '$CHANNEL' == 'stable' else 'nightlies'
    entries = d.get(sec, [])
    if entries:
        art = entries[0].get('artifacts', {}).get('$ARCH', {})
        u = art.get('binary_url') or art.get('url') or entries[0].get('url', '')
        if u and (u.startswith('http://') or u.startswith('https://')):
            print(u)
except Exception:
    pass
" 2>/dev/null || true)
    fi
    if [ -z "$RESOLVED_URL" ]; then
        RESOLVED_URL=$(printf '%s' "$MANIFEST_CONTENT" | grep -o 'https://bucket.2lp.in/[^"]*' | grep "/${CHANNEL}/" | grep "$ARCH" | head -n 1 || true)
    fi
fi

if [ -z "$RESOLVED_URL" ]; then
    if [ "$CHANNEL" = "nightly" ]; then
        DOWNLOAD_URL="${BANCA_URL}/downloads/${APP}/nightly-latest/${APP}-${ARCH}"
        FALLBACK_URL="${BANCA_URL}/downloads/${APP}/nightly-latest/${APP}"
    else
        DOWNLOAD_URL="${BANCA_URL}/downloads/${APP}/stable-latest/${APP}-${ARCH}"
        FALLBACK_URL="${BANCA_URL}/downloads/${APP}/stable-latest/${APP}"
    fi
else
    DOWNLOAD_URL="$RESOLVED_URL"
    FALLBACK_URL="${BANCA_URL}/downloads/${APP}/${CHANNEL}-latest/${APP}-${ARCH}"
fi

printf "\033[1;33m★ [BANCA]\033[0m Instalando \033[1m%s\033[0m (%s) em \033[1m%s\033[0m...\n" "$APP" "$CHANNEL" "$TARGET_DIR"

TMP_WORK_DIR=$(mktemp -d 2>/dev/null || mktemp -d -t 'banca-install')
trap 'rm -rf "$TMP_WORK_DIR"' EXIT INT TERM
TMP_FILE="${TMP_WORK_DIR}/package.download"

download_file() {
    url="$1"
    dest="$2"
    if command -v curl >/dev/null 2>&1; then
        curl -fsSL "$url" -o "$dest"
    elif command -v wget >/dev/null 2>&1; then
        wget -qO "$dest" "$url"
    else
        printf "\033[1;31m[ERRO BANCA]\033[0m curl ou wget são necessários para o download.\n" >&2
        return 1
    fi
}

if ! download_file "$DOWNLOAD_URL" "$TMP_FILE"; then
    if ! download_file "$FALLBACK_URL" "$TMP_FILE"; then
        printf "\033[1;31m[ERRO BANCA]\033[0m Falha ao baixar %s a partir de %s\n" "$APP" "$DOWNLOAD_URL" >&2
        exit 1
    fi
fi

# Detectar se o arquivo baixado é um arquivo compactado (tarball ou zip)
EXTRACT_DIR="${TMP_WORK_DIR}/extracted"
mkdir -p "$EXTRACT_DIR"
IS_ARCHIVE=0

if gzip -t "$TMP_FILE" >/dev/null 2>&1 || tar -tzf "$TMP_FILE" >/dev/null 2>&1; then
    tar -xzf "$TMP_FILE" -C "$EXTRACT_DIR" 2>/dev/null && IS_ARCHIVE=1
elif unzip -tq "$TMP_FILE" >/dev/null 2>&1; then
    unzip -q "$TMP_FILE" -d "$EXTRACT_DIR" 2>/dev/null && IS_ARCHIVE=1
fi

DOC_DIR="${TARGET_DIR}/../share/doc/${APP}"

if [ "$IS_ARCHIVE" -eq 1 ]; then
    # Instalar todos os binários executáveis encontrados no pacote descompactado
    for exec_path in "$EXTRACT_DIR"/*; do
        [ -f "$exec_path" ] || continue
        bname=$(basename "$exec_path")
        case "$bname" in
            *.md|*.txt|*.json|*.sh|*.png|*.svg|*.apk|*.zip|*.tar.gz)
                continue
                ;;
        esac
        if [ -x "$exec_path" ] || [ "$bname" = "$APP" ] || [ "$bname" = "${APP}-tui" ] || [ "$bname" = "${APP}-gui" ]; then
            mv -f "$exec_path" "${TARGET_DIR}/${bname}"
            chmod 755 "${TARGET_DIR}/${bname}"
            printf "  ✓ Instalado executável: \033[1m%s/%s\033[0m\n" "$TARGET_DIR" "$bname"
        fi
    done

    # Preservar documentação e licença
    mkdir -p "$DOC_DIR" 2>/dev/null || true
    for doc_path in "$EXTRACT_DIR"/README* "$EXTRACT_DIR"/LICENSE* "$EXTRACT_DIR"/COPYING*; do
        [ -f "$doc_path" ] || continue
        dname=$(basename "$doc_path")
        cp -f "$doc_path" "${DOC_DIR}/${dname}" 2>/dev/null || true
    done

    if [ -d "$DOC_DIR" ] && [ "$(ls -A "$DOC_DIR" 2>/dev/null)" ]; then
        printf "  ★ Documentação e licença salvas em: \033[1m%s\033[0m\n" "$DOC_DIR"
    fi
else
    chmod 755 "$TMP_FILE"
    mv -f "$TMP_FILE" "${TARGET_DIR}/${APP}"
    printf "  ✓ Instalado executável: \033[1m%s/%s\033[0m\n" "$TARGET_DIR" "$APP"
fi

printf "\033[1;32m✓ [SUCESSO]\033[0m %s instalado com sucesso em %s/%s!\n" "$APP" "$TARGET_DIR" "$APP"

# 5. Verificação de PATH
case ":$PATH:" in
    *:"$TARGET_DIR":*)
        ;;
    *)
        printf "\n\033[1;33m[AVISO DE PATH]\033[0m O diretório '%s' não está no seu \$PATH.\n" "$TARGET_DIR"
        printf "Para executar '%s' diretamente no terminal, adicione a linha abaixo ao seu ~/.bashrc, ~/.zshrc ou ~/.profile:\n\n" "$APP"
        printf "    export PATH=\"%s:\$PATH\"\n\n" "$TARGET_DIR"
        ;;
esac
EOF_GENERIC

chmod 755 "$SITE_DIR/install.sh"
echo "Gerados 30 instaladores dedicados em site/install/ e 1 instalador raiz site/install.sh."
