---
trigger: always_on
---

# Interface e marca (CLT)

- Tema escuro único: `AppTheme.dark()`. Cores só de `AppColors`, textos só de `AppText`. Nunca escrever hex solto numa view.
- Fundo **verde-noite** `#06110C` (`AppColors.background`). Um único acento: **ouro** `#F7C843` (`AppColors.gold`: botão de voz, botão principal, chip selecionado, moeda).
- Verde `#6FD3A8` e coral `#FF8A6B` só em valores (entrada/saída) e erros de campo.
- **Vidro** (`GlassCard`) só em elementos que flutuam: saldo, gravação, confirmação, detalhes de recorrência. Listas sem vidro.
- Fontes: Sora (títulos), Inter (interface), JetBrains Mono (valores em R$).
- Sem emoji na interface. Ícones do Material `*_rounded`.
- Alvos de toque ≥ 44 px; botão de voz 76 px no centro da barra inferior.
- Todo texto visível em **português do Brasil**. Botões só com ícone têm `tooltip` ou `Semantics`.
- Logo e símbolo: `CltLogo` / `CltSymbol` (moeda) em código ou os SVGs de `assets/brand/`. Não redesenhar. Ícone do app: moeda amarela sobre fundo verde `#13924C`; para mudar, edite `tool/make_brand.py` e rode `dart run flutter_launcher_icons`.
- Detalhes: @docs/midia-kit/GUIA_DE_MARCA.md e @docs/midia-kit/tokens.json.
