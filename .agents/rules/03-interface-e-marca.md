---
trigger: always_on
---

# Interface e marca (CLT)

- Dois temas: **claro (branco) por padrão** (`AppTheme.light()`) e escuro verde-noite (`AppTheme.dark()`), trocados pelo botão de sol/lua na AppBar da tela inicial (`ThemeController`).
- Cores nas views só de `context.palette` (`AppPalette.light` / `.dark`); textos só de `context.text`. `AppColors` só para a moeda e o ícone. Nunca escrever hex solto numa view.
- Acento: **ouro** da moeda. `accent` (`#F7C843`) para preencher (botão principal, chip selecionado); `accentText` para texto e ícone (no claro, ouro escuro `#8A5A00`, porque o ouro puro some no branco).
- **Botão de voz vermelho** (`palette.record`) nos dois temas: vermelho = gravar.
- Entrada e saída (`income` / `expense`) só em valores e erros de campo; cada tema tem o seu tom legível.
- **Vidro** (`GlassCard`) só em elementos que flutuam: saldo, gravação, confirmação, detalhes de recorrência. Listas sem vidro.
- Fontes: Sora (títulos), Inter (interface), JetBrains Mono (valores em R$).
- Sem emoji na interface. Ícones do Material `*_rounded`.
- Alvos de toque ≥ 44 px; botão de voz 76 px, vermelho, no centro da barra inferior.
- Todo texto visível em **português do Brasil**. Botões só com ícone têm `tooltip` ou `Semantics`.
- Logo e símbolo: `CltLogo` / `CltSymbol` (moeda) em código ou os SVGs de `assets/brand/`. Não redesenhar. Ícone do app: moeda amarela sobre fundo verde `#13924C`; para mudar, edite `tool/make_brand.py` e rode `dart run flutter_launcher_icons`.
- Detalhes: @docs/midia-kit/GUIA_DE_MARCA.md e @docs/midia-kit/tokens.json.
