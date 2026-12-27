# Changelog

## [Unreleased]

### Added
  - (ci) fluxo ci_ready ligado: job publish (bundle site+Worker na release latest + descritor) e job final notify (manifesto pro Gossnab por OIDC, endereço/audiência por variáveis do repo, skip verde sem elas); delivery.toml declara o manifest_url — deploy e curadoria passam a ser do Kombinat (kombinat#77/#78) (ref #131)

### Fixes
  - (pratilera) raiz sem cópia do índice F-Droid: gerar-pratilera.py deixa de espelhar index-v1.jar/index-v1.json pra raiz de site/ (a cópia saía assinada com chave efémera TEMPKEY e sem apps novos, ex. Cafofo), os ficheiros da raiz foram removidos e o Worker responde 301 de /index-v1.jar e /index-v1.json pro canônico /pratilera/... (ref #146)
  - (ci) release latest também nunca pre-release: publish e notify deixam de a criar com `--prerelease` e promovem com `gh release edit latest --draft=false --prerelease=false` (idempotente, corrige a herdada): o caminho `releases/latest/download/<asset>` só resolve releases estáveis e respondia 404, e a delivery do Kombinat morria na leitura do manifesto (`ERR_SITE_MANIFEST_UNREACHABLE`, diagnóstico do tulipa-infra#266) (ref #131)
  - (ci) jobs publish e notify promovem a release latest a publicada (`gh release edit latest --draft=false`, idempotente): a release estava draft, asset de draft não é descarregável pela URL pública (404) e o Kombinat não buscava o bundle — checks/publish/notify verdes sem delivery (run 50894305879) (ref #131)
  - (ci) job notify declara GH_REPO: sem checkout, o gh resolve o repo pelo ambiente — conserta a publicação do manifesto ci_ready na release latest, que morria com "not a git repository" (run 50892588107) (ref #131)
  - (vitrine) rodapé canónico de duas linhas (GOST §9.4) com versão do VERSION e selo NORMA GOST v3.2.0 (closes #106)
  - (vitrine) migrar forge/slug dos verbetes para a Gambi e fail-fast de forja desconhecida no build (closes #82, #83)
  - (ci) delegar deploy do site da Banca ao Kombinat via Generic Packages (`cccp package upload site`) (closes #66)
  - (ci) instalar hooks do maestro antes da auditoria de conformidade (closes #65)
  - (pratilera) blindar resolucao de versao canonica via manifestos de download (closes #62)
  - (pratilera) servir mandu.apk diretamente sem redirects e validar fail-fast (closes #59)
  - (pratilera) suportar repositorio mandu-mobile para apks e icones (closes #58)
  - (catalog) sincronizar catalogo com releases ativas de jornaleira e cccp (closes #51)
  - (downloads) suportar pacotes multi-binarios e corrigir links r2 (closes #40)
  - (downloads) eliminar loop infinito de redirecionamento em site/_redirects (closes #39)
  - (pratilera) sincronizar versao canonica cccp e apk assinado do mocambo (closes #29)
  - (ci) adotar sub-imagem atômica gost-ci-banca para execução hermética (closes #28)
  - (ci) instalar pacote aapt no runner para viabilizar extracao e deploy (closes #27)
  - (pratilera) remover redirecionamentos conflitantes de ícones e pacotes (closes #26)
  - (pratilera) restaurar versionName canônico do cccp e preservar versionCode do apk (closes #25)
  - (pratilera) extrair metadados reais dos apks via aapt (closes #24)

### Features
  - (a11y) tranche 3 de usabilidade: contraste AA (pink-strong #d10068), foco visível, prefers-reduced-motion, skip link, ARIA na busca/filtros/resultados, topo dos cartões só com categoria e ≤4 tags, picture/WebP com srcset e alt decorativo, alvos de 44px, headers de segurança no Worker, SEO básico, ícones com tamanhos reais, catálogo sem apps ocos nem sufixo -dev duplicado e index-v1 sincronizado (closes #85, #90, #91, #92, #93, #94, #96, #97, #98, #99, #100, #101, #107)
  - (banners) modelo de banner GOST §9.3 em docs/dev/modelo-de-banner.md e os 53 banners refeitos: fundo temático por projeto + nome + tagline, sem badges/URL impressos; cccp e navalha normalizados para 1200x630; geradores antigos aposentados; variantes WebP (closes #103, #104, #111, #112, #95)
  - (vitrine) 14 verbetes novos (trama, quati, esporo, iranse, fera-do-futebol, lirica, joaju-lirica, simbiotyka, gossnab, kombinat, lunokhod, gosplan, kollontai, lilya) com banners no modelo novo e categoria hardware (closes #86, #87, #88, #89, #113)
  - (copy) descrições revistas da fonte primária, vocabulário colaborativo e menção factual a IA (closes #84, #105, #108, #109, #110)
  - (pipeline) implementar esteira de dispatch serializada e orquestracao de deploy (closes #57)
  - (storage) implementar rotina de purga no bucket e emissor de issues na forja (closes #56)
  - (audit) implementar auditoria hermetica de rede e integridade de checksum (closes #55)
  - (catalog) implementar schema declarativo e gerador do catalogo unificado (closes #54)
  - (downloads) incluir pult no seletor de downloads e instaladores dedicados (closes #47)
  - (catalog) registrar e publicar pult na vitrine, catalogo e manifesto de downloads (closes #46)
  - (downloads) registrar e publicar jornaleira na vitrine, catalogo e instaladores (closes #45)
  - (downloads) gerar instaladores dinamicos dedicados sem root por app e canal (closes #38)
  - (catalog) adicionar 6 modulos satelites do joaju com banners e metadados ao catalogo (closes #37)
  - (catalog) adicionar resenha com banner safe zone e metadados oficiais ao catalogo (closes #36)
  - (pratilera) integrar aplicativo mandu, metadados fastlane e banner ao catalogo (closes #34)
  - (catalog) adicionar hendu com banner safe zone e metadados oficiais ao catalogo da banca (closes #33)
  - (downloads) integrar distribuicao multi-arquitetura (linux-amd64, linux-arm64, windows-amd64), manifestos index.json e canais de atualizacao do updater (closes #35) (closes #32)
  - (downloads) implementar vitrine de downloads e retencao canonica de 5 estaveis e 10 nightlies (closes #31)
  - (pratilera) catalogar o mocambo e publicar apk oficial na pratilera (closes #28)
  - (showcase) vincular banners oficiais dos 16 projetos restantes e atingir 100% de cobertura (closes #7)
  - (showcase) vincular banner oficial do gost e atualizar placeholder para termo neutro (closes #6)
  - (showcase) vincular banner do ixcondidim e atualizar website do kokorosim (closes #5)
  - (banca) integrar suporte ao comrade sv, projeto joaju e card oficial da banca (closes #3)
  - (core) initial project setup, GOST v1.1.0 compliance and anti-design showcase generator (closes #1)

## Previous Releases

