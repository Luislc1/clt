# Mídia kit — CLT

> Seu dinheiro, na sua voz.

O símbolo é uma **moeda amarela com cifrão**. No ícone do app, ela fica sobre **fundo verde**. Dentro do app, o fundo é um verde quase preto (verde-noite), o **ouro da moeda é o único acento** e o vidro aparece só onde algo flutua.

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

| Token (`AppColors`) | Hex | Uso |
|---|---|---|
| `background` · Verde-noite | `#06110C` | Fundo de todas as telas |
| `surface` · Musgo | `#0D1A14` | Folhas (bottom sheets), diálogos |
| `surfaceRaised` · Folha | `#16261E` | Fundo de ícones de categoria, trilhos de barra |
| `platinum` | `#E6ECE8` | Logo, rótulos de chip |
| `textPrimary` | `#F3F6F4` | Texto principal |
| `textSecondary` | `#A6B3AC` | Descrições |
| `textMuted` | `#8C9A93` | Rótulos, datas |
| **`gold` · Ouro** | `#F7C843` | **Único acento**: botão de voz, botão principal, chip selecionado, moeda |
| `goldLight` | `#FFE28A` | Brilho da moeda |
| `goldDeep` | `#C98A12` | Aro e cifrão da moeda |
| `brandGreen` | `#13924C` | Fundo do ícone do app |
| `income` · Entrada | `#6FD3A8` | Só em valores de receita |
| `expense` · Saída | `#FF8A6B` | Só em valores de despesa e erros de campo |

Vidro: branco a 6–10% com desfoque de 24, borda branca a 14% e uma linha de brilho de 1 px no topo (branco a 16%).

Contraste: texto secundário e apagado passam 4,5:1 sobre o verde-noite. Ouro sobre verde-noite e verde-noite sobre ouro também passam.

## 3. Tipografia

| Papel | Fonte | Peso | Exemplo |
|---|---|---|---|
| Títulos | **Sora** | 600 | "Os dados estão certos?" |
| Interface e texto | **Inter** | 400 / 500 / 600 | Rótulos, campos, listas |
| Valores | **JetBrains Mono** | 400 / 500 | R$ 1.234,56 |

Valores sempre em mono, para os números alinharem na lista.

## 4. Princípios

1. **Fundo escuro e calmo.** Verde-noite liso. Nada de degradê colorido dentro do app (o degradê é só do ícone).
2. **Vidro com função.** Glass só em cartões que flutuam: saldo, gravação, confirmação e detalhes de recorrência. Listas ficam sem vidro.
3. **Um acento.** Ouro é para ação. Verde e coral só aparecem em valores.
4. **Voz primeiro.** O botão de microfone (76 px, ouro, com halo) fica sempre no centro da barra inferior.

## 5. Uso do logo

- Área de proteção: metade da altura da moeda em volta do logo.
- Tamanho mínimo: moeda com 24 px; logo completo com 74 px de largura.
- Não aplicar sombra extra, contorno, rotação ou outras cores na moeda.
- Sobre foto ou cor viva, usar a versão monocromática.

## 6. Componentes (referência para o código)

| Componente | Arquivo | Especificação |
|---|---|---|
| Cartão de vidro | `lib/views/widgets/glass_card.dart` | raio 26, padding 22, blur 24 |
| Botão de voz | `lib/views/widgets/mic_button.dart` | 76 px, ouro, ícone verde-noite, halo de 10 e 22 px |
| Botão principal | `FilledButton` do tema | altura 52, raio 14, ouro com texto verde-noite |
| Botão secundário | `OutlinedButton` do tema | vidro 6%, borda 14% |
| Chip de categoria | `ChoiceChip` do tema | pílula, borda 14%, selecionado em ouro |
| Ícone de categoria | `lib/views/widgets/category_icon.dart` | 40 px, fundo `surfaceRaised`, ícone ouro |
| Moeda / logo | `lib/views/widgets/clt_logo.dart` | `CltSymbol` e `CltLogo`, desenhados em código, iguais aos SVGs |
