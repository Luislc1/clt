# Mídia kit — CLT

> Seu dinheiro, na sua voz.

O símbolo é uma **moeda amarela com cifrão**. No ícone do app, ela fica sobre **fundo verde**. Dentro do app, o fundo é **branco** (tema claro, padrão) ou verde-noite (tema escuro), o **ouro da moeda é o acento**, o **vermelho é só do botão de gravar** e o vidro aparece só onde algo flutua.

Os tokens estão em `tokens.json` (mesmos valores de `lib/core/theme/`).

## 1. Arquivos

| Arquivo | Uso |
|---|---|
| `assets/brand/app_icon.png` | Ícone 1024×1024: moeda sobre verde (iOS e base do Android) |
| `assets/brand/app_icon_foreground.png` | Camada da frente do ícone adaptável do Android (fundo `#13924C`) |
| `assets/brand/app_icon_monochrome.png` | Ícone temático do Android 13+ |
| `assets/brand/app_icon.svg` | Fonte vetorial do ícone |
| `assets/brand/simbolo.svg` | Só a moeda: favicon, notificação, tela de abertura |
| `assets/brand/simbolo-mono-*.svg` | Moeda em traço, preto ou branco |
| `assets/brand/logo.svg` | Moeda + "CLT" em platina, sobre fundo escuro |
| `assets/brand/logo-mono-preto.svg` | Sobre fundo claro |
| `assets/brand/logo-mono-branco.svg` | Sobre foto ou cor viva |
| `docs/midia-kit/grafico-categorias-*.png` | Referência do gráfico de categorias (claro e escuro) |
| `assets/fonts/*.ttf` | Sora, Inter e JetBrains Mono (licença OFL incluída) |
| `tool/make_brand.py` | Regera todos os arquivos acima |

As letras "CLT" são geométricas, em traço (arco, L e T), sem depender de fonte instalada.

## 2. Cores

O app tem **tema claro (padrão)** e **tema escuro**, trocados pelo botão de sol/lua na AppBar da tela inicial. As telas pegam as cores de `context.palette` (`AppPalette` em `lib/core/theme/app_colors.dart`).

| Token (`AppPalette`) | Claro (padrão) | Escuro | Uso |
|---|---|---|---|
| `background` | `#FFFFFF` | `#06110C` verde-noite | Fundo das telas |
| `surface` | `#FFFFFF` | `#0D1A14` musgo | Folhas (bottom sheets), diálogos |
| `surfaceRaised` | `#F2F5F3` | `#16261E` folha | Ícones de categoria, trilhos de barra, card de confirmação |
| `textPrimary` | `#0E1B14` | `#F3F6F4` | Texto principal |
| `textSecondary` | `#46544C` | `#A6B3AC` | Descrições |
| `textMuted` | `#5C6B63` | `#8C9A93` | Rótulos, datas |
| **`accent`** · Ouro | `#F7C843` | `#F7C843` | Preenchimento de ação: botão principal, chip selecionado |
| `accentText` | `#8A5A00` ouro escuro | `#F7C843` | Links, ícones de categoria, avisos |
| **`record`** · Vermelho | `#D92D20` | `#E5484D` | **Botão de voz** e gravação (ícone branco) |
| `income` · Entrada | `#0E7A43` | `#6FD3A8` | Só em valores de receita |
| `expense` · Saída | `#C2410C` | `#FF8A6B` | Só em valores de despesa e erros de campo |
| `chartOther` | `#A3AEA8` | `#5E6E66` | Gráfico: Outro, categorias criadas e a barra "Outras" |
| `chartArtTop` / `chartArtBottom` | `#F8FAF9` → `#EDF2EF` | `#15251D` → `#0E1A14` | Arte do gráfico: degradê do fundo |
| `chartArtWedge` | `#E4EBE7` | `#0B1611` | Arte do gráfico: cunha diagonal embaixo à direita |
| `chartArtLine` / `chartArtNode` | branco 90% / branco | branco 12% / branco 28% | Arte do gráfico: linhas e pontos da rede (um ponto em ouro) |

### Cores das categorias (`chartSeries`)

Uma cor fixa por categoria padrão, igual em qualquer posição do ranking. Usadas nas barras, no ícone embaixo da barra e no selo do ícone (a 14% de opacidade). Texto nunca usa essas cores.

| Categoria | Claro | Escuro |
|---|---|---|
| Transporte | `#257DE0` azul | `#338CED` |
| Alimentação | `#F47230` laranja | `#E76624` |
| Lazer | `#13C2A3` água | `#00B697` |
| Educação | `#F2A600` amarelo | `#CA9000` |
| Cuidados pessoais | `#EE7FAC` rosa | `#DF729F` |
| Assinaturas | `#008A17` verde | `#0AAC23` |
| Moradia | `#6A4CE2` violeta | `#9887EF` |
| Saúde | `#E2335F` framboesa | `#E73963` |
| Mercado | `#7CB518` lima | `#87AB00` |
| Contas da casa | `#0E9AA7` ciano | `#0E9AA7` |
| Compras online | `#B44FC9` orquídea | `#B954CE` |
| Vestuário | `#8E3B6E` ameixa | `#B55E92` |
| Pets | `#B5651D` caramelo | `#A86B3C` |

Escolhidas para afastar ao máximo as cores entre si (pior par ΔE 12 no claro e 9 no escuro, OKLab) e validadas em faixa de luminosidade e croma para cada fundo. Com 13 cores nenhuma paleta separa todos os pares para daltônicos; por isso o **ícone** embaixo de cada barra, o rodapé com nome, valor e % e a lista da tela "Gastos por categoria" identificam a categoria. Referência visual: `grafico-categorias-claro.png` e `grafico-categorias-escuro.png`.

Cores fixas da marca (`AppColors`), iguais nos dois temas: moeda `gold` `#F7C843`, `goldLight` `#FFE28A`, `goldDeep` `#C98A12` (aro e cifrão; também as barras de categoria no tema claro) e `brandGreen` `#13924C` (fundo do ícone).

Vidro: no escuro, branco a 6–10% com desfoque de 24, borda branca a 14% e linha de brilho no topo. No claro, verde da marca a 2–8% com borda do texto a 12%.

Contraste: todo texto passa 4,5:1 sobre o fundo e sobre `surfaceRaised` nos dois temas. No claro, o ouro puro (`#F7C843`) não é cor de texto, só de preenchimento, com texto `#1B1300` por cima.

## 3. Tipografia

| Papel | Fonte | Peso | Exemplo |
|---|---|---|---|
| Títulos | **Sora** | 600 | "Os dados estão certos?" |
| Interface e texto | **Inter** | 400 / 500 / 600 | Rótulos, campos, listas |
| Valores | **JetBrains Mono** | 400 / 500 | R$ 1.234,56 |

Valores sempre em mono, para os números alinharem na lista.

## 4. Princípios

1. **Fundo liso e calmo.** Branco no tema claro, verde-noite no escuro. Nada de degradê colorido dentro do app (o degradê é só do ícone). Exceção: a arte do gráfico de categorias, num degradê neutro verde-acinzentado.
2. **Vidro com função.** Glass só em cartões que flutuam: saldo, gravação, confirmação e detalhes de recorrência. Listas ficam sem vidro.
3. **Um acento.** Ouro é para ação. Verde e coral só aparecem em valores.
4. **Voz primeiro, em vermelho.** O botão de microfone (76 px, vermelho, com halo) fica sempre no centro da barra inferior. Vermelho é só para gravar.

## 5. Uso do logo

- Área de proteção: metade da altura da moeda em volta do logo.
- Tamanho mínimo: moeda com 24 px; logo completo com 74 px de largura.
- Não aplicar sombra extra, contorno, rotação ou outras cores na moeda.
- Sobre foto ou cor viva, usar a versão monocromática.

## 6. Componentes (referência para o código)

| Componente | Arquivo | Especificação |
|---|---|---|
| Cartão de vidro | `lib/views/widgets/glass_card.dart` | raio 26, padding 22, blur 24 |
| Botão de voz | `lib/views/widgets/mic_button.dart` | 76 px, vermelho (`record`), ícone branco, halo de 10 e 22 px |
| Botão principal | `FilledButton` do tema | altura 52, raio 14, ouro com texto escuro |
| Botão secundário | `OutlinedButton` do tema | vidro 6%, borda 14% |
| Chip de categoria | `ChoiceChip` do tema | pílula, borda 14%, selecionado em ouro |
| Gráfico de categorias | `lib/views/widgets/category_chart.dart` + `chart_art.dart` | cartão raio 22 com a arte (216 px) e o rodapé; barras verticais `fl_chart`, largura 62% da faixa (10–30 px), raio 34% da largura; ícone da categoria embaixo (16–24 px) na cor dela; selecionada em cor cheia e as outras a 28%; até 8 barras na tela inicial |
| Ícone de categoria | `lib/views/widgets/category_icon.dart` | 40 px, fundo `surfaceRaised`, ícone ouro (listas). No gráfico: `CategoryBadge`, fundo e ícone na cor da categoria |
| Moeda / logo | `lib/views/widgets/clt_logo.dart` | `CltSymbol` e `CltLogo`, desenhados em código, iguais aos SVGs |
