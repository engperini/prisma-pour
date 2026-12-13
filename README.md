# Prisma Pour

Jogo original de ordenar líquidos coloridos. Toque em dois frascos para transferir as camadas do topo: o destino deve estar vazio ou ter a mesma cor e comportar no máximo quatro camadas. Complete cada frasco com uma única cor. Jogue no celular ou no computador, sem cadastro nem anúncios.

## Recursos

- Cinco desafios progressivos e solucionáveis, com dica por busca de estados.
- Frascos de vidro desenhados em SVG contínuo: cores iguais formam um único volume, com fluxo pela boca e enchimento progressivo.
- Animação de transferência, efeitos sonoros sintetizados com Web Audio e opção de silenciar.
- Desfazer, reiniciar, progresso salvo no navegador e navegação por teclado (`1`–`7` para frascos; `Z`, `H`, `R`).
- Interface responsiva, rótulos acessíveis e opção de movimento reduzido.
- Sem dependências de JavaScript, APIs pagas ou coleta de dados. A fonte remota é opcional; há fallback local.

## Executar e testar

```sh
npm test
npm run serve
```

Abra `http://localhost:8765/`. Para hospedar no GitHub Pages, configure **Settings → Pages → Deploy from a branch → main → /docs**.

## Origem e direitos

A mecânica clássica de *water sort* — passar somente as camadas superiores para um frasco vazio ou da mesma cor — serviu de referência. O nome, a interface, a arte SVG/CSS, os efeitos sonoros sintetizados e o código deste projeto foram criados para este jogo; nenhuma arte, logo, áudio ou arquivo do aplicativo mostrado na referência foi reutilizado. Referência de regra: [Water Sort Puzzle](https://www.watersort.in/). Licença MIT para o código deste repositório.
