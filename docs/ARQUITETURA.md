# Arquitetura — CLT

## 1. Padrão MVC no Flutter

| Camada | Pasta | Responsabilidade | Pode depender de |
|---|---|---|---|
| **Model** | `lib/models/`, `lib/data/`, `lib/services/` | Entidades, banco SQLite, repositórios, serviços externos (voz, Gemini, conectividade, armazenamento seguro) e regras puras | Nada de Flutter UI |
| **Controller** | `lib/controllers/` | Estado da tela (`ChangeNotifier`), orquestra repositórios e serviços, valida formulários | Models |
| **View** | `lib/views/` | Widgets. Só lê o controller e dispara ações dele | Controllers, `models/` (tipos) e `core/theme` |

Regras:
- View **nunca** acessa repositório, banco ou serviço direto. Pode usar os tipos de `models/` (ex.: `Entry`, `CategoryTotal`).
- Controller **nunca** importa a biblioteca de UI (só `package:flutter/foundation.dart`). Navegação e SnackBar ficam na View, que reage ao estado.
- Repositório é a única classe que escreve SQL.
- Injeção de dependência com `provider` em `lib/app.dart`.
- UI com **`package:material_ui/material_ui.dart`**. No Flutter 3.47+ o `package:flutter/material.dart` está depreciado.
- Cores: telas usam `context.palette` (`AppPalette`, extensão do `ThemeData`, clara ou escura) e `context.text` (estilos de `AppText` com a cor do tema). `AppColors` guarda só as cores fixas da marca (moeda, ícone). Nada de hex solto numa view.
- Tema: `ThemeController` (claro por padrão) é lido antes do primeiro quadro em `main.dart` e salvo na tabela `settings` (chave `theme`). O `MaterialApp` recebe `theme`, `darkTheme` e `themeMode`, e as barras do sistema acompanham via `AnnotatedRegion`.

## 2. Estrutura de pastas

```
lib/
├── main.dart                     # bootstrap: locale pt_BR, abre o banco, roda o app
├── app.dart                      # MultiProvider + MaterialApp + rota inicial (_Root)
├── core/
│   ├── theme/
│   │   ├── app_colors.dart       # AppColors (marca, fixas) + AppPalette clara/escura (context.palette)
│   │   ├── app_text.dart         # estilos de texto sem cor + context.text (com a cor do tema)
│   │   └── app_theme.dart        # AppTheme.light() (padrão) e AppTheme.dark()
│   └── utils/
│       ├── money.dart            # centavos <-> texto BRL, divisão de parcelas
│       └── dates.dart            # AAAA-MM-DD, mês de referência, cabeçalho de dia
├── models/
│   ├── enums.dart                # EntryType, Channel, PaymentMethod, RecurrenceKind, EntrySource
│   ├── category.dart
│   ├── entry.dart                # lançamento
│   ├── recurrence.dart           # assinatura / conta fixa / parcelado
│   ├── entry_draft.dart          # rascunho vindo da IA ou do manual (lançamento, cancelar fixo, reserva)
│   ├── reserve_movement.dart     # ReserveMove (guardar, retirar, corrigir) e ReserveMovement
│   └── summary.dart              # MonthSummary, CategoryTotal
├── data/
│   ├── database/
│   │   └── app_database.dart     # sqflite: schema, migrações, seed de categorias
│   └── repositories/
│       ├── category_repository.dart
│       ├── entry_repository.dart
│       ├── recurrence_repository.dart  # inclui materializeDue (motor no banco)
│       ├── salary_repository.dart      # salário por mês (AAAA-MM)
│       ├── reserve_repository.dart     # reserva: total, movimentos, corrigir total
│       └── settings_repository.dart    # chave (secure storage) + preferências (SQLite)
├── services/
│   ├── speech_service.dart       # speech_to_text (pede a permissão) + abrir ajustes
│   ├── gemini_service.dart       # REST generateContent com saída JSON
│   ├── expense_prompt.dart       # instrução de sistema + schemas (JSON Schema e OpenAPI)
│   ├── connectivity_service.dart # checagem de internet por DNS, sem pacote extra
│   └── recurrence_engine.dart    # funções puras: meses devidos, 1º mês de cobrança
├── controllers/
│   ├── home_controller.dart
│   ├── voice_controller.dart
│   ├── entry_form_controller.dart
│   ├── history_controller.dart
│   ├── investments_controller.dart  # reserva + meta de 6 meses de custos fixos
│   ├── recurrences_controller.dart
│   ├── settings_controller.dart
│   └── theme_controller.dart     # claro/escuro, salvo em settings
└── views/
    ├── home/home_view.dart
    ├── voice/voice_sheet.dart
    ├── entry/confirm_entry_sheet.dart      # card valor/categoria/data: voz, "+" e edição
    ├── history/history_view.dart
    ├── summary/category_summary_view.dart
    ├── recurrences/recurrences_view.dart   # Custos fixos
    ├── investments/investments_view.dart   # reserva de emergência
    ├── settings/settings_view.dart
    ├── settings/api_key_view.dart
    └── widgets/
        ├── glass_card.dart
        ├── clt_logo.dart                   # CltSymbol (moeda) e CltLogo
        ├── category_icon.dart              # CategoryIcon + MoneyText
        ├── category_chart.dart             # gráfico de barras ordenadas por categoria
        ├── entry_tile.dart
        └── mic_button.dart
test/
├── money_test.dart
├── dates_test.dart
├── recurrence_engine_test.dart
├── gemini_service_test.dart
├── entry_form_controller_test.dart
├── confirm_entry_sheet_test.dart
├── home_controller_test.dart
├── investments_controller_test.dart
├── category_chart_test.dart
├── dismiss_keyboard_test.dart
└── theme_controller_test.dart
tool/
└── make_brand.py                 # regera ícones e SVGs da marca
```

## 3. Fluxo de dados (voz)

```
[View] MicButton (segurar ou tocar)
   └─> VoiceController.precheck()
         ├─ sem chave     → View abre ApiKeyView
         ├─ sem internet  → View avisa "Sem conexão: lance manualmente" e abre o manual
         └─ ok            → VoiceController.start(hold)
               └─> SpeechService.init() + listen()  → transcrição parcial (notifyListeners)
[View] soltar / "Parar e enviar" / silêncio de 5 s
   └─> VoiceController.stopAndParse()
         ├─> SettingsRepository.readApiKey() / model()
         ├─> CategoryRepository.all()
         ├─> RecurrenceRepository.active()     # nomes dos custos fixos, para cancelar por voz
         └─> GeminiService.parseExpense(transcript, today, categories, fixedCosts)
               └─> EntryDraft (validado; action = entry | cancelFixed)
[View] VoiceSheet vira o card ConfirmEntrySheet(draft), na mesma folha
   └─> EntryFormController(draft)   # só valor, categoria e data são editáveis
         └─> confirm()
               ├─ cancelar fixo   → RecurrenceRepository.cancel(id escolhido)
               ├─ salário         → SalaryRepository.set(mês da data)
               ├─ reserva         → ReserveRepository.deposit / withdraw / setTotal
               ├─ sem recorrência → EntryRepository.insert()
               └─ com recorrência → RecurrenceRepository.insert()
                                    └─> RecurrenceRepository.materializeDue(hoje)
```

O card não abre outra tela: a folha de gravação troca de conteúdo (`AnimatedSize` + `AnimatedSwitcher`). "Gravar de novo" chama `VoiceController.start()` na mesma folha. O "+" e o toque num lançamento abrem o mesmo card com `ConfirmEntrySheet.show(context, draft)`.

Sem produto, `EntryFormController.descriptionToSave` usa o nome sugerido em "Outro" ou o nome da categoria (a coluna `description` continua `NOT NULL`).

Cada gravação tem um número de sessão no `VoiceController`. Se o usuário cancelar enquanto o microfone prepara ou a IA responde, a resposta atrasada é ignorada.

## 4. Banco SQLite (versão 3)

```sql
CREATE TABLE categories (
  id          INTEGER PRIMARY KEY AUTOINCREMENT,
  slug        TEXT NOT NULL UNIQUE,
  name        TEXT NOT NULL,
  kind        TEXT NOT NULL CHECK (kind IN ('expense','income')),
  icon        TEXT NOT NULL,
  is_system   INTEGER NOT NULL DEFAULT 1,
  sort_order  INTEGER NOT NULL DEFAULT 0
);

CREATE TABLE recurrences (
  id                  INTEGER PRIMARY KEY AUTOINCREMENT,
  kind                TEXT NOT NULL CHECK (kind IN ('subscription','fixed_bill','installment')),
  description         TEXT NOT NULL,
  place               TEXT,
  amount_cents        INTEGER NOT NULL CHECK (amount_cents > 0),  -- valor por mês / por parcela
  first_amount_cents  INTEGER,                                    -- 1ª parcela com o resto do arredondamento
  category_id         INTEGER NOT NULL REFERENCES categories(id),
  custom_category     TEXT,
  channel             TEXT NOT NULL CHECK (channel IN ('in_person','online')),
  payment_method      TEXT,
  billing_day         INTEGER NOT NULL CHECK (billing_day BETWEEN 1 AND 31),
  start_date          TEXT NOT NULL,         -- AAAA-MM-DD da 1ª cobrança
  total_installments  INTEGER,               -- só para installment
  end_date            TEXT,                  -- ao cancelar: último dia do mês do cancelamento
  last_ref_month      TEXT,                  -- AAAA-MM do último mês já lançado pelo motor
  active              INTEGER NOT NULL DEFAULT 1,
  created_at          TEXT NOT NULL
);

CREATE TABLE entries (
  id                  INTEGER PRIMARY KEY AUTOINCREMENT,
  type                TEXT NOT NULL CHECK (type IN ('expense','income')),
  amount_cents        INTEGER NOT NULL CHECK (amount_cents > 0),
  description         TEXT NOT NULL,         -- produto / serviço
  place               TEXT,                  -- onde gastou
  date                TEXT NOT NULL,         -- AAAA-MM-DD
  category_id         INTEGER NOT NULL REFERENCES categories(id),
  custom_category     TEXT,                  -- texto quando a categoria é "Outro"
  channel             TEXT NOT NULL CHECK (channel IN ('in_person','online')),
  payment_method      TEXT,
  recurrence_id       INTEGER REFERENCES recurrences(id) ON DELETE SET NULL,
  installment_number  INTEGER,
  ref_month           TEXT,                  -- AAAA-MM, só para lançamentos de recorrência
  source              TEXT NOT NULL CHECK (source IN ('voice','manual','recurrence')),
  transcript          TEXT,
  created_at          TEXT NOT NULL,
  UNIQUE (recurrence_id, ref_month)
);

CREATE INDEX idx_entries_date ON entries(date);
CREATE INDEX idx_entries_category ON entries(category_id);

CREATE TABLE settings (
  key   TEXT PRIMARY KEY,
  value TEXT NOT NULL
);

-- v2: salário do mês (um valor por mês; o mês seguinte começa sem salário)
CREATE TABLE salaries (
  ref_month     TEXT PRIMARY KEY,      -- AAAA-MM
  amount_cents  INTEGER NOT NULL CHECK (amount_cents > 0),
  updated_at    TEXT NOT NULL
);

-- v3: reserva de emergência. O total é SUM(amount_cents).
CREATE TABLE reserve_movements (
  id            INTEGER PRIMARY KEY AUTOINCREMENT,
  kind          TEXT NOT NULL CHECK (kind IN ('deposit','withdraw','adjust')),
  amount_cents  INTEGER NOT NULL CHECK (amount_cents != 0),  -- com sinal: + entra, − sai
  date          TEXT NOT NULL,
  note          TEXT,
  created_at    TEXT NOT NULL
);
CREATE INDEX idx_reserve_date ON reserve_movements(date);
```

- Corrigir o total grava um `adjust` com a diferença. Saldo do mês desconta `deposit` e `withdraw` do mês (não `adjust`).

- Arquivo do banco: `clt.db`.
- `UNIQUE (recurrence_id, ref_month)`: no SQLite, `NULL` não colide, então lançamentos comuns não são afetados. O motor usa `INSERT OR IGNORE` como proteção extra.
- A chave da API **não** fica em `settings`. Fica no `flutter_secure_storage`.
- `PRAGMA foreign_keys = ON` no `onConfigure`.
- Mudança de schema: subir `_version` e escrever o passo em `_onUpgrade`, sem apagar dados (RNF-08).

## 5. Motor de recorrência

Funções puras em `services/recurrence_engine.dart`:

```
dueOccurrences(recurrence, today) -> List<Occurrence(refMonth, date, installmentNumber, amountCents)>
firstChargeMonth(recurrence)      -> DateTime (dia 1 do mês da 1ª cobrança)
```

1. Começa no mês de `start_date` e vai até o mês de `today`.
2. Para cada mês, a data é `min(billing_day, últimoDiaDoMês)`.
3. Inclui só se `data <= today`, `data >= start_date` e (`end_date` nulo ou `data <= end_date`).
4. `installment`: para quando `installmentNumber > total_installments`. A 1ª parcela usa `first_amount_cents`, se houver.

`RecurrenceRepository.materializeDue(today)`:

1. Lê as recorrências com `active = 1` (inclusive as canceladas que ainda têm cobrança no mês corrente).
2. Lança só as ocorrências com `refMonth > last_ref_month`, com `INSERT OR IGNORE`.
3. Atualiza `last_ref_month`. Assim, **excluir um lançamento gerado não faz ele voltar**.
4. Desativa (`active = 0`) parcelados que lançaram a última parcela e canceladas cujo `end_date` já passou.

Cancelar por voz: a IA devolve `acao = cancelar_fixo` e `fixo_nome`; `EntryFormController.matchFixed` acha a recorrência (igual, sem acento e caixa; depois uma contendo a outra) e o card pede confirmação. Sem achar, a pessoa toca na certa.

Cancelar grava `end_date` = último dia do mês atual: deixa de lançar a partir do mês seguinte, e a cobrança do mês corrente ainda entra se o dia dela não passou (RF-06). A recorrência some de "Custos fixos" na hora.

Editar valor e dia regrava `start_date` como o dia 1 do `firstChargeMonth`, para que trocar o dia não renumere as parcelas.

Roda em: abertura do app (primeiro `HomeController.refresh()`), retorno ao primeiro plano (`AppLifecycleState.resumed`), logo depois de criar uma recorrência e depois de editar uma.

## 6. Contrato com o Gemini

- Endpoint: `POST https://generativelanguage.googleapis.com/v1beta/models/{modelo}:generateContent`
- Header: `x-goog-api-key: <chave do usuário>` (nunca na URL).
- Modelo padrão: `gemini-3.5-flash-lite` (rápido e barato). Editável em Ajustes, porque os nomes mudam. Confira os disponíveis em ai.google.dev/gemini-api/docs/models.
- Teste da chave: `GET https://generativelanguage.googleapis.com/v1beta/models` com o mesmo header, seguido de um `generateContent` mínimo com o modelo configurado. Só HTTP 402 (sem créditos) ou erro de chave nessa segunda chamada impede salvar; modelo errado ou cota não.
- Saída estruturada: `generationConfig.responseMimeType = "application/json"` + um schema. Os formatos são tentados nesta ordem, e o que funcionar fica lembrado para as próximas falas (`GeminiOutputMode`):
  1. `responseJsonSchema` com JSON Schema padrão (`"type": ["string", "null"]` para campos opcionais);
  2. `responseSchema` no formato OpenAPI (tipos em maiúsculas, `nullable`), se o 1º voltar HTTP 400;
  3. sem schema, com o formato descrito na instrução (`ExpensePrompt.plainJsonHint`), se o 2º também voltar 400. A validação do app (RN-10) garante o resultado.
- **Sem `temperature`**: o parâmetro foi depreciado nos modelos Gemini 3.x.
- Partes de raciocínio (`"thought": true`) são ignoradas; o JSON é extraído mesmo com cercas de markdown.
- HTTP 500/502/503/504: repete uma vez depois de 0,8 s.
- Timeout: 20 s por chamada.

### Campos da resposta

| Campo | Tipo | Valores |
|---|---|---|
| `acao` | string | `lancamento` \| `cancelar_fixo` \| `reserva` |
| `fixo_nome` | string, nulo | Só em `cancelar_fixo`: o custo fixo como está na lista enviada |
| `reserva_movimento` | string, nulo | Só em `reserva`: `guardar` \| `retirar` \| `definir` (valor em `valor_total`) |
| `tipo` | string | `despesa` \| `receita` |
| `valor_total` | number, nulo | Em reais, ex.: 182.3 |
| `produto` | string, nulo | O que foi comprado |
| `lugar` | string, nulo | Loja, site, serviço |
| `data` | string, nulo | `AAAA-MM-DD` |
| `categoria` | string | Um dos `slug` enviados |
| `categoria_outro` | string, nulo | Sugestão de nome quando `categoria = outro` |
| `canal` | string | `presencial` \| `online` |
| `pagamento` | string | `credito` \| `debito` \| `pix` \| `dinheiro` \| `outro` \| `nao_informado` |
| `recorrencia` | string | `nenhuma` \| `assinatura` \| `conta_fixa` \| `parcelado` |
| `parcelas` | integer, nulo | Só em `parcelado` |
| `dia_cobranca` | integer, nulo | 1–31 |
| `confianca` | number | 0 a 1 |

O prompt completo está em `lib/services/expense_prompt.dart`. A validação (RN-10) está em `GeminiService._toDraft`: categoria desconhecida vira `outro`, valor inválido fica vazio, data inválida vira hoje, receita nunca é recorrente e parcelas ficam entre 2 e 48.

### Tratamento de erros

| HTTP / caso | Mensagem ao usuário |
|---|---|
| 400 com "API key" / 401 / 403 | "Chave da API inválida ou sem permissão. Confira em Ajustes." |
| 402 | "Os créditos da sua conta da API acabaram. Adicione créditos no AI Studio ou use uma chave de um projeto sem cobrança (plano gratuito)." + botão "Trocar chave da API" |
| 400 nos três formatos | "A IA recusou o pedido. Tente de novo ou lance manualmente." |
| 404 | "Modelo indisponível. Troque o modelo em Ajustes." |
| 429 | "Limite de uso da API atingido. Tente mais tarde ou lance manualmente." |
| 5xx (depois de repetir) | "A IA está instável agora. Tente de novo em instantes ou lance manualmente." |
| Sem rede / falha de conexão | "Sem conexão com a internet…" / "Não foi possível falar com a IA…" |
| Timeout | "A IA demorou para responder. Tente de novo ou lance manualmente." |
| JSON inválido / sem candidatos | "Não entendi esse gasto…" / "A IA não respondeu a esse pedido…" |

Todo erro leva um **detalhe técnico** (`GeminiException.detail`, ex.: `HTTP 400 INVALID_ARGUMENT: …`), mostrado em letra pequena na folha de gravação e no teste da chave para diagnóstico. A chave é substituída por `•••` se aparecer em qualquer texto de erro.

## 7. Voz e permissões

- A permissão de microfone (e de reconhecimento de fala no iOS) é pedida pelo próprio `speech_to_text.initialize()`. Isso evita depender das macros do `permission_handler` no `Podfile` (o iOS pode usar Swift Package Manager).
- O `permission_handler` é usado só para `openAppSettings()` quando a permissão foi negada.
- Erros do reconhecedor (`error_no_match`, `error_network`…) são traduzidos em `SpeechErrorKind` e viram mensagens em português.
- O `speech_to_text` só registra callbacks na primeira inicialização; o `SpeechService` guarda os callbacks atuais e encaminha.

## 8. Pacotes

| Pacote | Uso |
|---|---|
| `material_ui` | Biblioteca Material (substitui `package:flutter/material.dart`) |
| `sqflite`, `path` | Banco local |
| `speech_to_text` | Transcrição de voz no aparelho (pt-BR) e pedido de permissão |
| `permission_handler` | Abrir os ajustes do app |
| `flutter_secure_storage` | Chave da API |
| `http` | Chamada REST ao Gemini (e `MockClient` nos testes) |
| `provider` | Injeção de dependência e `ChangeNotifier` |
| `intl` | BRL e datas em pt-BR |
| `flutter_launcher_icons` (dev) | Gerar ícones a partir de `assets/brand/` |

Por que REST e não um SDK: a chave é do próprio usuário, sem projeto Firebase. A API REST com `x-goog-api-key` é estável e não depende de SDK descontinuado.

Requisitos nativos: Android `minSdk` 24 (`flutter_secure_storage` 11) e `compileSdk` 37 (`permission_handler_android`); iOS 15.0.

## 9. Testes

- `test/money_test.dart`: conversão de texto e número para centavos, formatação BRL, divisão de parcelas.
- `test/dates_test.dart`: ISO, mês de referência, dia 31 em fevereiro, formatos pt-BR, cabeçalho do dia.
- `test/recurrence_engine_test.dart`: assinatura atravessando meses, dia 31 em fevereiro, parcelado parando na última parcela, cancelamento, troca de dia sem renumerar.
- `test/gemini_service_test.dart`: chave só no header, sem `temperature`, validação da resposta (RN-10), parcelado, receita, formatos alternativos quando o schema é recusado, nova tentativa em 503, créditos esgotados (402), partes de raciocínio, erros HTTP em português com detalhe e sem a chave.
- `test/entry_form_controller_test.dart`: só valor, categoria e data obrigatórios, descrição de reserva, "Outro" sem texto obrigatório, troca para receita, parcelado vindo da voz (repositórios falsos, sem banco).
- `test/confirm_entry_sheet_test.dart`: o card mostra só os três itens, corrige valor e categoria tocando, manual com Despesa/Receita.
- `test/home_controller_test.dart`: saldo com salário e reserva, salário por mês, total dos custos fixos.
- `test/category_chart_test.dart`: maior em destaque, valores e % escritos, "Outras", comprimento relativo à maior, cores nos dois temas.
- `test/investments_controller_test.dart`: meta de 6 meses de custos fixos, meses cobertos, sem meta sem custos fixos.
- `test/theme_controller_test.dart`: claro por padrão, alternar salva a escolha, paleta certa em cada tema, microfone vermelho.
- Rodar: `flutter test`.
