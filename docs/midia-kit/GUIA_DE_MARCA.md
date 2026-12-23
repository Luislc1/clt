# Mídia kit — CLT (v2)

> Falou, tá anotado.

O símbolo é uma **moeda amarela com cifrão**. Dentro do app, o fundo é **papel** (`#F4F6F1`, tema claro, padrão) ou **black piano** (`#050505`, tema escuro). O **amarelo da moeda é a cor da ação e do destaque**, a **tinta** (`#10201A`) é a cor do texto e da seleção, e o **vermelho aparece só enquanto grava**.

A referência visual são as telas do mídia kit v2, em `assets/CLT — UX e mídia kit v2-png/`:

| Arquivo | Tela no app |
|---|---|
| `01 Início.png` | `lib/features/home/views/home_view.dart` |
| `02 Gravando.png` | `lib/features/voice/views/voice_view.dart` (ouvindo) |
| `03 Entendi assim.png` | `voice_view.dart` + `lib/features/entries/views/confirm_entry_sheet.dart` |
| `04 Lançar digitando.png` | `lib/features/entries/views/manual_entry_view.dart` |
| `05 Custos fixos.png` | `lib/features/recurrences/views/recurrences_view.dart` |
| `06 Reserva.png` | `lib/features/investments/views/investments_view.dart` |
| `07 Início · black piano.png` | Início no tema escuro |
| `Marca e componentes.png` | Cores, tipografia, ícone, botão de voz, botões e chips |

Os tokens estão em `tokens.json`, gerados a partir de `lib/core/theme/` (mesmos valores).

## 1. Arquivos da marca

| Arquivo | Uso |
|---|---|
| `assets/brand/app_icon.png` | Ícone 1024×1024 (claro, padrão): moeda em traço de tinta sobre o amarelo |
| `assets/brand/app_icon_dark.png` | Ícone escuro: moeda amarela sobre tinta (alternativo e referência) |
| `assets/brand/app_icon_dark_transparent.png` | Ícone do modo escuro do iOS 18+ (fundo transparente) |
| `assets/brand/app_icon_foreground.png` | Frente do ícone adaptável do Android (fundo `#F7C948`) |
| `assets/brand/app_icon_monochrome.png` | Ícone temático do Android 13+ |
| `assets/brand/app_icon.svg`, `app_icon_dark.svg` | Fontes vetoriais dos dois ícones |
| `assets/brand/simbolo.svg` | Moeda do app: aro `#E9A800`, face `#F7C948`, cifrão `#7A4E00` |
| `assets/brand/simbolo-mono-*.svg` | Moeda em traço, tinta ou branco |
| `assets/brand/logo*.svg` | Moeda + "CLT" em traço |
| `assets/fonts/*.ttf` | Sora, Inter e JetBrains Mono (licença OFL incluída) |
| `tool/make_brand.py` | Regera todos os arquivos acima |

## 2. Cores

### Marca

| Nome | Hex | Uso |
|---|---|---|
| Fundo | `#F4F6F1` | Fundo das telas no tema claro |
| Superfície | `#FFFFFF` | Cartões, folhas e barra inferior |
| Tinta | `#10201A` | Texto, chip e segmento selecionados, botão "Hoje" |
| Moeda | `#F7C948` | Botão principal, microfone parado, cartão do saldo, destaques |
| Entrada | `#0B7A43` | Valores que entram |
| Saída | `#C2410C` | Valores que saem e avisos de "Falta" |

Gravação: vermelho `#F03E3E`, **só enquanto grava**. Parado, o microfone é amarelo, para não parecer erro.

### Tokens (`AppPalette`, via `context.palette`)

| Token | Claro | Escuro (black piano) |
|---|---|---|
| `background` | `#F4F6F1` | `#050505` |
| `surface` | `#FFFFFF` | `#141416` |
| `surfaceRaised` | `#F4F6F1` | `#1D1D20` |
| `backdrop` | `#DCE3DD` | `#0B0B0D` |
| `border` | `#E6EAE3` | `#26262A` |
| `textPrimary` | `#10201A` | `#F4F4F0` |
| `textSecondary` | `#4D5C54` | `#A9A9A6` |
| `textMuted` | `#5F6E66` | `#8E8E8B` |
| `accent` | `#F7C948` | `#F7C948` |
| `accentText` (links) | `#8A5A00` | `#F7C948` |
| `ink` (seleção) | `#10201A` | `#F2F2EE` |
| `night` (balão "Você disse") | `#10201A` | `#17171A` |
| `record` | `#F03E3E` | `#F03E3E` |
| `income` | `#0B7A43` | `#5FD39A` |
| `expense` | `#C2410C` | `#FF8466` |
| `heroTop` → `heroBottom` (cartão do saldo) | `#F7C948` | `#1C1C20` → `#0A0A0D` |
| `fixedHero` (Custos fixos) | `#6C4BE3` | `#5A3DD6` |
| `reserveHero` (Reserva) | `#157F4E` | `#106B42` |
| `navActive` | `#10201A` | `#F7C948` |
| `chartOther` ("Outras") | `#A3AEA8` | `#5E605F` |

Contraste: todo texto passa 4,5:1 sobre o fundo e a superfície nos dois temas. O amarelo puro não é cor de texto no claro (links usam `#8A5A00`).

### Categorias: cor forte no gráfico, tom claro no ícone

Cada categoria tem **a mesma cor no ícone, no gráfico e na lista**, em qualquer posição do ranking (`p.tone(slug)` devolve `strong`, `tint` e `icon`). As 8 primeiras vêm do kit; as outras 6 foram escolhidas para ficar distantes delas.

| Categoria | Forte (claro) | Tom (claro) | Forte (escuro) | Tom (escuro) |
|---|---|---|---|---|
| `moradia` | `#6C4BE3` | `#EEEAFD` | `#7D60F9` | `#27223F` |
| `alimentacao` | `#FF8A00` | `#FFF1E0` | `#E17906` | `#392613` |
| `mercado` | `#2BB673` | `#E1F5EA` | `#27B370` | `#173126` |
| `transporte` | `#2F80ED` | `#E3EEFE` | `#2F80ED` | `#19273D` |
| `assinaturas` | `#E64980` | `#FDE4EE` | `#E64980` | `#3A1E29` |
| `lazer` | `#12B5A6` | `#DDF5F3` | `#1FAFA1` | `#16302F` |
| `pets` | `#9B5DE5` | `#F2E9FF` | `#9B5DE5` | `#2C213B` |
| `outro` (e categorias criadas) | `#F59F00` | `#FFF1D6` | `#CE8713` | `#352915` |
| `contas_casa` | `#0EA5E9` | `#E0F3FC` | `#08A4E7` | `#122E3C` |
| `saude` | `#C92A2A` | `#F8E3E3` | `#DC3F3B` | `#381C1D` |
| `educacao` | `#94A800` | `#F1F4DE` | `#91A415` | `#2A2E16` |
| `compras_online` | `#D63FCB` | `#FAE6F8` | `#D63FCB` | `#371C37` |
| `vestuario` | `#A0662B` | `#F3EBE3` | `#AC7137` | `#2F251C` |
| `cuidados_pessoais` | `#F783AC` | `#FEEFF4` | `#DF6D97` | `#39242D` |
| receitas | `#12A150` | `#E1F5EA` | `#12A150` | `#142D20` |

Com 14 cores nenhuma paleta separa todos os pares para daltônicos: por isso a categoria sempre vem com **ícone e nome** junto da cor.

## 3. Tipografia

| Papel | Fonte | Pesos |
|---|---|---|
| Títulos | **Sora** | 600 / 700 |
| Interface | **Inter** | 400 / 500 / 600 |
| Valores | **JetBrains Mono** | 400 / 500 |

Escala (pt numa tela de 390 de largura, `AppText`): título da tela 20, título de cartão 17, linha de lista 14, texto 15 / 13 / 12, legenda 11, rótulo de seção 11 em caixa alta com espaçamento 1,3, botão 15 negrito. Valor de destaque 34 (36 na Reserva, 38 no "Entendi assim", 44 no "Lançar digitando"), valores de lista 14. Na gravação, a frase falada fica em Sora 28.

## 4. Princípios (do kit)

1. **Cor tem significado.** Cada categoria tem a sua cor, igual no ícone, no gráfico e na lista.
2. **Voz no centro.** O microfone fica no meio da barra inferior, sempre a um toque.
3. **Diga o que falta.** Botão desativado sempre explica o motivo ("Falta o valor", "Falta a categoria").
4. **Um número por vez.** O destaque da tela é o que sobrou. O resto vai para cartões menores.

## 5. Botão de voz

| Estado | Visual |
|---|---|
| Parado | Amarelo (`accent`) com microfone em tinta e brilho amarelo embaixo |
| Gravando | Vermelho (`record`) com halo |
| Entendendo | Tinta com três pontos amarelos pulsando |

Na barra inferior: 68 pt, sobe 22 pt acima da barra. Na tela de gravação: 92 pt dentro de um anel de 132 pt. **Segurar** grava e **soltar** envia; arrastar para a esquerda cancela; um toque curto grava até tocar de novo.

## 6. Componentes (referência para o código)

| Componente | Arquivo | Especificação |
|---|---|---|
| Moeda / logo | `widgets/clt_logo.dart` | `CltSymbol` (aro, face, brilho e cifrão) e `CltLogo` |
| Barra inferior | `widgets/bottom_nav.dart` | 60 pt + área segura; Início, Fixos, microfone, Reserva, Ajustes; aba ativa com ícone cheio amarelo |
| Microfone | `widgets/mic_button.dart` | `MicButton` e `MicFace` (estados da seção 5) |
| Cartão | `widgets/ui.dart` (`AppCard`) | superfície, raio 22, padding 18, borda fina |
| Botão redondo | `ui.dart` (`CircleIconButton`) | 44 pt, superfície com borda |
| Ícone em quadrado | `ui.dart` (`IconTile`) | 42 pt nas listas, 36 nos cartões pequenos |
| Segmentado | `ui.dart` (`PillSegmented`) | 46 pt, selecionado em tinta |
| Rótulo de seção | `ui.dart` (`SectionLabel`) | caixa alta, 11 pt, com link à direita |
| Ícone de categoria | `widgets/category_icon.dart` | `CategoryIcon` (tom claro + ícone na cor da categoria) e `CategoryChip` |
| "Para onde foi" | `widgets/spend_card.dart` | barra empilhada de 14 pt (4 maiores + "Outras") e legenda com %, valor |
| Linha de lançamento | `widgets/entry_tile.dart` | ícone 42, título 14, detalhe 12, valor em mono com sinal |
| Gráfico de barras | `widgets/category_chart.dart` | barras `fl_chart` com ícone embaixo (tela "Gastos por categoria") |
| Botão principal | `FilledButton` do tema | 54 pt, raio 18, amarelo com texto em tinta; desativado em cinza com o motivo |
| Botão secundário | `OutlinedButton` do tema | 54 pt, superfície com borda |
| Chips | `ChoiceChip` do tema | selecionado em tinta; categoria no tom claro dela |

## 7. Ícone do app

- **Claro (padrão)**: quadrado amarelo `#F7C948` com a moeda em traço de tinta (`#10201A`). A moeda ocupa ~55% do lado.
- **Escuro**: quadrado de tinta com a moeda amarela cheia e o cifrão em tinta. No iOS 18+ é o ícone do modo escuro do sistema.
- Android adaptável: fundo `#F7C948` e a moeda em traço na área segura; monocromático em branco.

## 8. Uso do logo

- Área de proteção: metade da altura da moeda em volta do logo.
- Tamanho mínimo: moeda com 24 px; logo completo com 74 px de largura.
- Não aplicar sombra extra, contorno, rotação ou outras cores na moeda.
- Sobre foto ou cor viva, usar a versão em traço (`simbolo-mono-*`).
