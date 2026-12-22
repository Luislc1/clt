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
| `chartAccent` | `#A7720F` | `#F7C843` | Gráfico de categorias: a barra da maior categoria (≥ 3:1 sobre o fundo) |
| `chartMuted` | `#B8C2BD` | `#46564E` | Gráfico de categorias: as demais barras (contexto) |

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

1. **Fundo liso e calmo.** Branco no tema claro, verde-noite no escuro. Nada de degradê colorido dentro do app (o degradê é só do ícone).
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
| Gráfico de categorias | `lib/views/widgets/category_chart.dart` | barras horizontais ordenadas, 10 px, ponta direita com raio 4, presas à esquerda; a maior em `chartAccent`, as outras em `chartMuted`; valor e % escritos em cada linha; 5 maiores + "Outras" na tela inicial. Sem cor por categoria (14 categorias; a cor mudaria de mês para mês) |
| Ícone de categoria | `lib/views/widgets/category_icon.dart` | 40 px, fundo `surfaceRaised`, ícone ouro |
| Moeda / logo | `lib/views/widgets/clt_logo.dart` | `CltSymbol` e `CltLogo`, desenhados em código, iguais aos SVGs |
