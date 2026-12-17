# Migração da vitrine para a Gambi (tickets #82 e #83)

Decisão (auditoria 2026-12-17, tickets #82/#83): a forja canónica dos projetos
da Lumen é a Gambi (`https://gambi.2lp.in/lumen/<repo>`). Todos os verbetes de
`data/projects.json` cujos repositórios vivem na Gambi passam a
`forge: "gambi"` com `slug: "lumen/<repo>"`.

Exceções avaliadas caso a caso:
- `zoteroExtract`: geração anterior, sem repo na Gambi (busca na forja em
  2026-12-17 devolveu vazio) — mantém `tildegit` como arquivo histórico até
  decisão no ticket #110.
- Upstreams com espelho próprio na Gambi (`kokorosim`, `indieinabox`,
  `whostyles`, `whostyles-wordpress`) apontam para o espelho `lumen/<repo>`.

Contrato do `build.sh`:
- Forjas conhecidas: `gambi`, `github`, `codeberg`, `tildegit`.
- Forja desconhecida = **erro ruidoso** (fail-fast, GOST §2.3): o build para
  com `ERR_FORGE_DESCONHECIDA` e o nome do verbete; nunca gera URL por omissão.
- `--sync-raws` monta URL raw da Gambi
  (`/raw/branch/main/site/assets/poster.png`), GitHub e Codeberg.
