# Índice F-Droid da raiz → canônico `/pratilera` (banca#146)

Contrato nascido do tulipa-infra#553 (parada da Rubra na fronteira dela,
comentário 28158) e executado na Banca com autorização da Lumen
(2026-12-27).

## O problema

A raiz de `banca.2lp.in` servia uma **cópia velha** do índice F-Droid:

- `site/index-v1.jar` / `site/index-v1.json` (assets embarcados do Worker)
  traziam o índice de 18–22/12, jar assinado com a chave efémera de
  contingência (`TEMPKEY`), **sem `in.twolp.cafofo`**.
- Quem recriava a cópia a cada publicação era o próprio
  `scripts/gerar-pratilera.py`, rodado na CI: montava o índice dos
  manifestos locais de `site/downloads/` (conjunto velho — o Cafofo entra
  pela curadoria no R2, não pelo repo), assinava sem keystore (contingência
  TEMPKEY) e **espelhava jar e json pra raiz de `site/`**.
- O índice canônico vive em `/pratilera/` (proxy do Worker pro bucket R2,
  atualizado pela curadoria): jar assinado `IN_TWOLP`, com o Cafofo.

Cliente F-Droid apontado pra raiz congelava no índice velho ou rejeitava a
assinatura Temp; o endereço divulgado da loja é o da raiz, então a raiz tem
de levar ao canônico — nunca a uma cópia.

## O contrato

1. **Um só índice**: o índice F-Droid vive apenas em `/pratilera/`
   (R2 via curadoria + `site/pratilera/` como fallback de asset).
   Nenhuma cópia na raiz de `site/`.
2. **O gerador não espelha pra raiz**: `scripts/gerar-pratilera.py` gera e
   assina só em `site/pratilera/`; nenhum `copy2` de `index-v1.*` pra
   `site/` (guarda em `tests/test-pratilera.sh`, que a CI roda logo depois
   do gerador).
3. **Redirect no Worker** (`src/worker.js`, `resolveRoute`, mesmo padrão
   dos aliases `/patilera` etc.):
   - `/index-v1.jar` → `/pratilera/index-v1.jar` (301)
   - `/index-v1.json` → `/pratilera/index-v1.json` (301)
   Contrato executável em `tests/worker.test.mjs`.
4. **Nada de `/pratilera` muda**: rotas, proxy e conteúdo do canônico
   ficam intocados.

## Prova (aceite do ticket)

Na ponta pública, após merge → CI → Kombinat: `GET /index-v1.jar` chega ao
jar `IN_TWOLP` com `in.twolp.cafofo` na versão vigente do canônico, o
`/index-v1.json` da raiz é o do canônico via redirect, e `/pratilera/*`
segue intacto.
