# CLT — instruções para o agente

App Flutter **pessoal** de controle financeiro por voz. O usuário fala o gasto, o Gemini transforma em dados e o usuário confirma antes de salvar. Não será publicado nas lojas.

## Leia antes de codar
1. @docs/PRD.md — o que o app faz, regras de negócio (RN) e critérios de aceite.
2. @docs/ARQUITETURA.md — MVC, pastas, schema SQLite, motor de recorrência e contrato com a IA (Gemini, OpenAI, Claude).
3. @docs/midia-kit/GUIA_DE_MARCA.md — visual (tema claro e escuro, ouro da moeda, microfone vermelho).
4. @docs/SETUP.md — requisitos, permissões, ícones e instalação.

## Decisões fechadas (não mudar sem o dono pedir)
- **Flutter + MVC**: `models/` + `data/` + `services/` (Model), `controllers/` (ChangeNotifier), `views/` (widgets). DI com `provider` em `lib/app.dart`.
- **UI com `package:material_ui/material_ui.dart`** (o `package:flutter/material.dart` está depreciado no Flutter 3.47+).
- **SQLite local** (`sqflite`). Sem backend, **sem login**, sem Firebase, sem sincronização.
- **IA via REST com a chave do próprio usuário**: Gemini (padrão), OpenAI ou compatível (endereço editável) ou Claude, escolhidos em Ajustes. Uma chave por provedor no `flutter_secure_storage`. Modelo e **prompt do agente** (instruções, entrada, formato) editáveis em Ajustes; vazio = padrão. Tudo passa por `AiService` e vira o mesmo `EntryDraft`.
- **Transcrição no aparelho** com `speech_to_text` (pt-BR). O áudio não é salvo nem enviado.
- **Confirmação obrigatória num card que sobe de baixo**, só com **valor, categoria, data e pagamento** (à vista por padrão; crédito em N vezes se a pessoa falar) ("Os dados estão certos?"). Nada de formulário com vários campos ou abas: o dono pediu explicitamente. O resto vem da IA e é salvo como veio.
- **Assinaturas, contas fixas e parcelados viram recorrência mensal** e são lançados pelo motor de recorrência. Ficam em **Custos fixos** (pílula na tela inicial) até a pessoa cancelar, na tela ou por voz ("cancelei a Netflix" → card "Cancelar custo fixo?").
- **Gráfico de categorias com barras coloridas e ícone embaixo** (`fl_chart`, arte de fundo em código), cor fixa por categoria, até 8 barras na tela inicial.
- **Investimentos = reserva de emergência** (guardar, retirar, corrigir; também por voz). Guardar tira do saldo do mês.
- Categoria desconhecida vira **Outro** (com o nome sugerido pela IA, se houver).
- Interface em **pt-BR**, moeda BRL.
- **Tema claro (branco) por padrão** e tema escuro (verde-noite), trocados pelo botão de sol/lua na AppBar da tela inicial; a escolha fica salva. Cores só via `context.palette` e textos via `context.text`.
- **Botão de voz vermelho** nos dois temas (gravar = vermelho).
- Marca: nome **CLT**, ícone **moeda amarela sobre fundo verde**.

## Estado do código
Implementado e verificado: `flutter analyze` sem problemas, 110 testes passando, `flutter build apk --debug` e `flutter build ios --no-codesign` ok. Ainda não foi conferido num aparelho (critérios do PRD §7).

## Comandos
```bash
flutter pub get
flutter analyze
flutter test
flutter run
dart run flutter_launcher_icons        # depois de mudar assets/brand/
python tool/make_brand.py assets/brand # regera ícones e SVGs (precisa de Pillow)
```

## Commits
Conventional Commits com `feat:` (ex.: `feat: histórico agrupado por dia`), direto na `main`.

## Definição de pronto
- `flutter analyze` sem problemas e `flutter test` passando.
- Critérios de aceite do PRD §7 conferidos no aparelho.
- Nenhum `print` ou log com a chave da API.
- Nenhum texto em inglês visível para o usuário.
