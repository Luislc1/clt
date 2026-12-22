# CLT — instruções para o agente

App Flutter **pessoal** de controle financeiro por voz. O usuário fala o gasto, o Gemini transforma em dados e o usuário confirma antes de salvar. Não será publicado nas lojas.

## Leia antes de codar
1. @docs/PRD.md — o que o app faz, regras de negócio (RN) e critérios de aceite.
2. @docs/ARQUITETURA.md — MVC, pastas, schema SQLite, motor de recorrência e contrato com a IA (Gemini, OpenAI, Claude).
3. @docs/midia-kit/GUIA_DE_MARCA.md — visual do mídia kit v2 (telas de referência em `assets/CLT — UX e mídia kit v2-png/`).
4. @docs/SETUP.md — requisitos, permissões, ícones e instalação.

## Decisões fechadas (não mudar sem o dono pedir)
- **Flutter + MVC**: `models/` + `data/` + `services/` (Model), `controllers/` (ChangeNotifier), `views/` (widgets). DI com `provider` em `lib/app.dart`.
- **UI com `package:material_ui/material_ui.dart`** (o `package:flutter/material.dart` está depreciado no Flutter 3.47+).
- **SQLite local** (`sqflite`). Sem backend, **sem login**, sem Firebase, sem sincronização.
- **IA via REST com a chave do próprio usuário**: Gemini (padrão), OpenAI ou compatível (endereço editável) ou Claude, escolhidos em Ajustes. Uma chave por provedor no `flutter_secure_storage`. Modelo e **prompt do agente** (instruções, entrada, formato) editáveis em Ajustes; vazio = padrão. Tudo passa por `AiService` e vira o mesmo `EntryDraft`.
- **Transcrição no aparelho** com `speech_to_text` (pt-BR). O áudio não é salvo nem enviado.
- **Confirmação obrigatória em "Entendi assim"**: só **valor, categoria e data** são obrigatórios; produto e lugar aparecem como **opcionais** (editáveis ali mesmo) e o pagamento é à vista por padrão. Nada de formulário com campos obrigatórios a mais ou abas: o dono pediu explicitamente. O mídia kit mostra "Falta dizer onde foi", mas o lugar continua opcional (RN-05).
- **Assinaturas, contas fixas e parcelados viram recorrência mensal** e são lançados pelo motor de recorrência. Ficam em **Custos fixos** (aba "Fixos") até a pessoa cancelar, na tela ou por voz ("cancelei a Netflix" → "Cancelar custo fixo?").
- **"Para onde foi"** na tela inicial (barra empilhada, 4 maiores + "Outras") e o **gráfico de barras com ícone embaixo** (`fl_chart`) na tela "Gastos por categoria". Cor fixa por categoria.
- **Backup em JSON** (Ajustes → Seus dados, RF-15): exportar tudo e importar **substituindo** os dados, numa transação, depois de confirmar. A chave da IA não vai junto. Mudou o schema? Backups antigos precisam continuar entrando (ARQUITETURA §4.1).
- **Investimentos = reserva de emergência** (guardar, retirar, corrigir; também por voz). Guardar tira do saldo do mês.
- Categoria desconhecida vira **Outro** (com o nome sugerido pela IA, se houver).
- Interface em **pt-BR**, moeda BRL.
- **Tema claro por padrão** e tema escuro **"black piano"**, trocados em **Ajustes → Aparência**; a escolha fica salva. Cores só via `context.palette` e textos via `context.text`.
- **Microfone amarelo parado e vermelho só gravando**, no centro da barra inferior (Início, Fixos, microfone, Reserva, Ajustes).
- Marca: nome **CLT**, ícone **moeda em traço de tinta sobre o amarelo** (escuro: moeda amarela sobre tinta).

## Estado do código
Implementado e verificado: `flutter analyze` sem problemas, 143 testes passando, `flutter build apk --debug` e `flutter build ios --no-codesign` ok. Visual comparado com as telas do mídia kit v2 em renderizações de teste. Ainda não foi conferido num aparelho (critérios do PRD §7).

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
