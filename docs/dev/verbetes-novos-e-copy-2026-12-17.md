# Verbetes novos e revisão de copy (tickets #86–#89, #84, #105, #108–#110, #113)

Fonte: auditoria de 2026-12-17 (`banca-auditoria-2026-12-17.md`).

## Verbetes novos (14)
trama, quati, esporo, iranse (lote #86); fera-do-futebol, lirica, joaju-lirica,
simbiotyka (#87); gossnab, kombinat, lunokhod (#88); gosplan, kollontai, lilya
(#89). Descrições escritas a partir do README de cada projeto, em linguagem
colaborativa, sem rótulo genérico de "inteligência artificial" (menção factual
a modelo/provedor quando é o caso) e sem fechos repetitivos de marketing.
Banner inicial de cada verbete já no modelo do ticket #103: 1200×630, fundo
temático do projeto + nome + tagline curta, sem badges nem URL impressa,
gerados por `scripts/gerar-banners-modelo.py`.

## Copy revista
- svyaz é cliente HTTP/HTTPS de terminal, não "mensageiro" (#105).
- mocambo: descrição real (WebDAV, busca híbrida, dedup SHA-256, partilhas) e
  licença GPL-3.0-or-later conforme o README (#105).
- urupema (milter MIME→Markdown/Maildir), baquara-rs (motor sobre código +
  MCP/Ollama), muiraquita (cliente IndieInABox/Micropub), jornaleira (app que
  instala e atualiza os projetos da Banca) reescritos da fonte (#105).
- cccp sem "SemVer preditivo 2.0.0", pult sem Antigravity, lacraia descrita
  como La Craia (#84). O nome-id `lacraia` mantém-se: é a chave dos
  downloads, instaladores e da Pratilera; a designação La Craia vai na
  descrição e no banner.
- Vocabulário colaborativo (#108): fora "Gestora central", "Guardião",
  "Orquestrador". Repetições (#109): fora os fechos "sem burocracia/sem
  complicação/sem firula/sem dor de cabeça" e o "leve/ultraleve" de vitrine;
  menção a IA factual (Gemini/Ollama) onde existe.
- zoteroExtract marcado como geração anterior; tatupeba como a extração
  atual (#110). As descrições de downloads do tatupeba e do fuxico são
  atualizadas em todas as superfícies (DEFAULT_APPS, manifestos, catálogo e
  testes) para não divergirem da vitrine.
- guará recategorizado: nova categoria `hardware` (🔧), com filtro próprio
  (#113).

## Rodapé canónico (ticket #106) e selo da norma
Rodapé em duas linhas (GOST §9.4 / perfil Lilya): linha 1 identitária com link
para travesti.2lp.in/pt/; linha 2 `Banca v{Versão Long} • por Lumen Pink •
Brasil 🇧🇷 • [GPL-3.0](LICENSE)`, com a versão lida do ficheiro VERSION no
build (`__VERSION_LONG__`). Fora: carimbo "DISTRIBUIDORA INDEPENDENTE" e o
parágrafo das forjas. Selo do cabeçalho passa a NORMA GOST v3.2.0 (vigente).
