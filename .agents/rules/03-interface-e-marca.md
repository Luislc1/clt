---
trigger: always_on
---

# Interface e marca (CLT)

- Referência visual: as telas do **mídia kit v2** em `assets/CLT — UX e mídia kit v2-png/`. Mudou uma tela? Compare com a do kit.
- Dois temas: **claro por padrão** (`AppTheme.light()`, fundo papel `#F4F6F1`) e escuro **"black piano"** (`AppTheme.dark()`, `#050505`), trocados em **Ajustes → Aparência** (`ThemeController`).
- Cores nas views só de `context.palette` (`AppPalette.light` / `.dark`); textos só de `context.text`. `AppColors` só para a moeda, o ícone e a tela de gravação. Nunca escrever hex solto numa view.
- Amarelo da moeda (`accent` `#F7C948`) para ação e destaque: botão principal, microfone parado, cartão do saldo. Texto em amarelo só no escuro; no claro, links em `accentText` (`#8A5A00`). Seleção (chip, segmento, dia de hoje) em **tinta** (`ink`).
- **Microfone amarelo parado e vermelho só gravando** (`palette.record`). Vermelho não aparece em mais nada.
- Cada categoria tem uma cor fixa (`p.tone(slug)`: `strong` no gráfico, `tint` no fundo do ícone, `icon` no ícone), igual no ícone, no gráfico e na lista. Nunca pela posição.
- Entrada e saída (`income` / `expense`) só em valores e avisos de "Falta".
- Botão desativado sempre diz o motivo ("Falta o valor"). Um número de destaque por tela.
- Componentes prontos em `lib/core/widgets/` (exportados por `lib/core/widgets/ui.dart`: `AppCard`, `PageHeader`, `SectionLabel`, `IconTile`, `CircleIconButton`, `PillSegmented`, `StatusPill`, `InfoBox`, `DashedBox`, `HeroRings`, `ThinProgress`, `LinkText`, `VoiceExamplesCard`). Use-os antes de criar outro. Widget usado por uma feature só fica em `views/widgets/` dela.
- Escala do kit em `AppText` (título 20, cartão 17, linha 14, texto 15/13/12, legenda 11, rótulo 11 em caixa alta). Evite `fontSize` solto.
- Fontes: Sora (títulos), Inter (interface), JetBrains Mono (valores em R$).
- Sem emoji na interface. Ícones do Material em contorno (`*_outlined` / `*_rounded`); a aba ativa da barra inferior usa o ícone cheio em amarelo.
- Alvos de toque ≥ 44 px; microfone de 68 px no centro da barra inferior.
- Todo texto visível em **português do Brasil**. Botões só com ícone têm `tooltip` ou `Semantics`.
- Logo e símbolo: `CltLogo` / `CltSymbol` (moeda) em código ou os SVGs de `assets/brand/`. Não redesenhar. Ícone do app: moeda em traço de tinta sobre o amarelo (claro) e moeda amarela sobre tinta (escuro); para mudar, edite `tool/make_brand.py` e rode `dart run flutter_launcher_icons`.
- Detalhes: @docs/midia-kit/GUIA_DE_MARCA.md e @docs/midia-kit/tokens.json.
