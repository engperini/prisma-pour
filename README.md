# Prisma Pour

Jogo original de ordenar líquidos coloridos. Toque em dois frascos para transferir as camadas do topo: o destino deve estar vazio ou ter a mesma cor e comportar no máximo quatro camadas. Complete cada frasco com uma única cor. Jogue no celular ou no computador, sem cadastro nem anúncios.

## Recursos

- Dois ritmos independentes: **Casual** mantém cinco fases leves; **Desafio crescente** traz oito fases testadas, de três a sete cores, com mais blocos separados e, a partir da quinta, apenas um frasco livre.
- A dificuldade do desafio é explicitada pela quantidade de cores e pelo número de blocos a reunir (`total de trechos contíguos − cores`); isso mede mistura, não a duração ou a chance de derrota. Cada fase tem rota de solução verificada; a dica procura uma rota também após movimentos do jogador.
- Frascos de vidro desenhados em SVG contínuo: cores iguais formam um único volume, com fluxo pela boca e enchimento progressivo. O frasco de origem gira 90° e a boca fica alinhada verticalmente ao frasco receptor.
- Animação de transferência, efeitos sonoros sintetizados com Web Audio e opção de silenciar.
- Desfazer, reiniciar, progresso separado para cada modo salvo no navegador e navegação por teclado (`1`–`9` para frascos; `Z`, `H`, `R`).
- Interface responsiva, rótulos acessíveis e opção de movimento reduzido.
- Sem dependências de JavaScript, APIs pagas ou coleta de dados. A fonte remota é opcional; há fallback local.

## Executar e testar

```sh
npm test
npm run serve
```

Abra `http://localhost:8765/`. Para hospedar no GitHub Pages, configure **Settings → Pages → Deploy from a branch → main → /docs**.

## Origem e direitos

A mecânica clássica de *water sort* — passar somente as camadas superiores para um frasco vazio ou da mesma cor — serviu de referência. A imagem enviada mostra muitos frascos, várias cores e ícones de cadeado, mas não permitiu identificar com segurança o aplicativo nem verificar suas regras oficiais. Para a progressão, consideramos também [o relato de design de níveis de Colour Pour](https://playmultigames.com/dev/designing-240-colour-pour-levels/): acrescentar cores sozinho alonga o jogo, enquanto restringir frascos livres muda as decisões. Não copiamos as fases ou os recursos de outros jogos. O nome, a interface, a arte SVG/CSS, os efeitos sonoros sintetizados e o código deste projeto foram criados para este jogo; nenhuma arte, logo, áudio ou arquivo do aplicativo mostrado na referência foi reutilizado. Referência de regra: [Water Sort Puzzle](https://www.watersort.in/). Licença MIT para o código deste repositório.
