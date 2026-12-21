# Semente da Pratilera — pacote atual da La Craia (banca#130)

## Problema

`scripts/gerar-pratilera.py` gera o índice-semente/fallback que a CI da
Banca empacota como asset do Worker (fallback quando o bucket responde
404). O dicionário `APPS_METADATA` cadastrava a La Craia pelo `app_id`
antigo `in.twolp.lacraia.app` (versionCode 252) e não conhecia o pacote
atual `in.twolp.lacraia` (versionCode 362, confirmado no índice vivo da
Pratilera em 2026-12-20). Foi dessa semente que nasceu a entrada órfã
`in.twolp.lacraia.app` no índice vivo.

## Correção

- `scripts/gerar-pratilera.py`:
  - chave `in.twolp.lacraia.app` → `in.twolp.lacraia`;
  - ícone `in.twolp.lacraia.app.png` → `in.twolp.lacraia.png`;
  - importação do ícone oficial do repo irmão grava no nome novo;
  - `version_code` da semente alinhado ao app atual (362);
  - `source_code` aponta para a forja atual
    (`https://gambi.2lp.in/lumen/lacraia`, como no índice vivo);
  - nome, resumo, descrição, categorias, licença, `web_url` e
    `apk_filename` (`lacraia.apk`) inalterados — é o mesmo app.
- `scripts/gerar-icone-oficial.py`: a arte oficial da La Craia (a mesma)
  passa a ser gravada como `in.twolp.lacraia.png`; sem isto, a semente
  geraria um ícone placeholder para o pacote novo.
- `tests/test-pratilera.sh`: expectativas do pacote/ícone da La Craia
  atualizadas para o pacote atual; demais apps intocados.

## Aceite (do ticket)

- Rodar o script: o índice gerado lista `in.twolp.lacraia`;
- o índice gerado NÃO lista `in.twolp.lacraia.app`;
- os demais apps permanecem inalterados.

## Fora de escopo

A remoção da entrada órfã que já está no índice vivo é da operação de
remoção do kombinat#69; este ticket só impede a volta dela pela via do
fallback (semente).

## Registo de execução (2026-12-20)

- Vermelho provado à mão (a prova automática da spec-207 é Rust-only e
  este repo não tem `Cargo.toml`): o teste novo falhou na árvore sem o
  conserto e o índice gerado em scratch continha o pacote antigo.
- Verde: índice gerado em scratch com `in.twolp.lacraia`
  (versionCode 362), sem `in.twolp.lacraia.app`, demais apps iguais.
- Mutação 3/3 em `tests/test-pratilera-semente-130-mutacao.sh`.
- O índice vivo segue com a entrada órfã até à operação do
  kombinat#69 — dependência registada no ticket.
