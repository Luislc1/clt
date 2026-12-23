# Arquitetura — CLT

## 1. Organização

O código é dividido por **funcionalidade** (feature-first). Cada feature tem a própria pasta em `lib/features/`, com os próprios modelos, dados, regras, estado e telas. O que várias features usam fica em `lib/core/`, e a montagem do app fica em `lib/app/`.

Dentro de cada feature, as camadas seguem MVC:

| Pasta | Camada | Responsabilidade | Pode depender de |
|---|---|---|---|
| `models/` | Model | Entidades e valores (`Entry`, `Recurrence`, `EntryDraft`) | `core/utils` |
| `data/` | Model | Contrato do repositório (`abstract interface class`) e a implementação SQLite ou chave-valor. É a única camada que escreve SQL | `models/`, `core/database`, `core/storage` |
| `services/` | Model | Regras e integrações: IA, voz, motor de recorrência, estratégias de salvar | `models/` e contratos de `data/` |
| `controllers/` | Controller | Estado da tela (`ChangeNotifier`). Importa só `package:flutter/foundation.dart` | Contratos de `data/` e `services/` |
| `views/` | View | Widgets. Lê o controller com `context.watch`/`select` e chama ações com `context.read`. Partes de uma tela ficam em `views/widgets/` | Controllers, `models/` (tipos), `core/theme`, `core/widgets` |

Regras:
- A View **nunca** acessa repositório, banco, `http` ou o reconhecedor de voz direto.
- O Controller **nunca** importa a biblioteca de UI. Navegação, SnackBar e diálogos ficam na View, que reage ao estado ou ao retorno do controller.
- Controllers e serviços recebem **contratos**, nunca classes concretas: `EntryRepository`, e não `SqliteEntryRepository`.
- Uma feature pode usar o modelo ou o contrato de outra (ex.: `entries` usa `RecurrenceRepository`), mas nunca a implementação dela.
- Tudo é ligado num lugar só: `lib/app/app_dependencies.dart` (§1.2).
- UI com **`package:material_ui/material_ui.dart`**. No Flutter 3.47+ o `package:flutter/material.dart` está depreciado.
- Cores: telas usam `context.palette` (`AppPalette`, extensão do `ThemeData`, clara ou escura) e `context.text` (estilos de `AppText` com a cor do tema). `AppColors` guarda só as cores fixas da marca (moeda, ícone). Nada de hex solto numa view.
- Tema: o `main.dart` lê a escolha (`ThemeRepository`, chave `theme` da tabela `settings`) antes do primeiro quadro, e o `ThemeController` troca em Ajustes → Aparência. O `MaterialApp` recebe `theme`, `darkTheme` e `themeMode`, e as barras do sistema acompanham via `AnnotatedRegion`.
- Visual: mídia kit v2 (`assets/CLT — UX e mídia kit v2-png/`). Escala de texto em `AppText`, tons de categoria em `AppPalette.tone(slug)` e componentes comuns em `core/widgets/` (todos exportados por `core/widgets/ui.dart`).
- **Sem comentários no código.** Nomes de classes, métodos e testes dizem a intenção. A única exceção são os marcadores `// Arrange`, `// Act` e `// Assert` dos testes (§9).

### 1.1 SOLID

| Princípio | Onde aparece |
|---|---|
| **S**: responsabilidade única | Cada classe faz uma coisa. `ExpensePrompt` monta o texto, cada `AiClient` fala com um provedor, `ExpenseParser` valida a resposta, `RecurrenceEngine` calcula os meses, `FixedCostMatcher` acha o custo fixo pelo nome, `AudioLevelMeter` suaviza o nível do microfone, `FreshInstallCleanup` apaga as chaves numa instalação nova. Telas grandes são montadas com widgets pequenos de `views/widgets/`. |
| **O**: aberto para extensão, fechado para mudança | Novo provedor de IA: uma nova classe que implementa `AiClient`, registrada em `AiService([...])`. Novo tipo de lançamento: uma nova `DraftSaveStrategy` na lista de `AppDependencies.draftSaver`. Nova versão do banco: um novo `Migration` em `DatabaseSchema.migrations`. Nova tabela com dados iniciais: um novo `DatabaseSeeder`. O que já existe não muda. |
| **L**: substituição de Liskov | Toda implementação cumpre o contrato inteiro. `SqliteKeyValueStore` e o `InMemoryKeyValueStore` dos testes passam pelo mesmo teste de contrato (`test/core/storage/key_value_store_test.dart`). Os três clientes de IA devolvem o mesmo `EntryDraft` e as mesmas `AiException`. |
| **I**: segregação de interfaces | Contratos pequenos. Quem só lê usa `ReserveReader` ou `RecurrenceReader`. O `AiService` aparece como `ExpenseInterpreter` (voz) e como `AiKeyTester` (Ajustes). `DataChanges` aparece como `DataChangeNotifier` (quem avisa) e `DataChangeSource` (quem escuta). As preferências são `ThemeRepository`, `ProfileRepository`, `PromptRepository`, `AiSettingsRepository`, `ApiKeyRepository` e `OnboardingRepository`, em vez de um repositório só. |
| **D**: inversão de dependência | Controllers e serviços dependem de `abstract interface class`. As implementações concretas (`Sqlite*`, `KeyValue*`, `SecureApiKeyRepository`, `SpeechToTextRecognizer`, `DnsConnectivityChecker`, `FilePickerBackupFileStore`) só aparecem em `AppDependencies` e no `main.dart`. Por isso os testes trocam tudo por fakes sem mexer no código do app. |

### 1.2 Composition root e eventos

- `AppDependencies.services(database)` cria repositórios e serviços e registra cada um pelo **contrato** (`Provider<EntryRepository>.value(...)`).
- `AppDependencies.controllers()` cria os `ChangeNotifier` lendo esses contratos com `context.read()`.
- `AppDependencies.providers(...)` junta os dois e é o que o `CltApp` usa. Os testes de tela usam `controllers()` com os próprios fakes (`test/support/test_dependencies.dart`), então a ligação real dos controllers também é testada.
- `AppDependencies.draftSaver(...)` define a ordem das estratégias de salvar: cancelar custo fixo, reserva, salário, edição, recorrência e lançamento simples. A primeira que aceita o rascunho salva.

`DataChanges` (`core/events/`) é um Observer simples: `DraftSaver`, `HistoryController`, `RecurrencesController`, `InvestmentsController` e `BackupController` chamam `dataChanged()` quando mudam dados, e o `HomeController` escuta e recarrega o resumo do mês. Assim nenhuma feature precisa conhecer a tela inicial. Não é um `ChangeNotifier` de propósito: o `provider` recusa `Listenable` dentro de um `Provider` simples.

## 2. Estrutura de pastas

```
lib/
├── main.dart                      # locale pt_BR, abre o banco, limpa chaves de instalação nova, lê o tema
├── app/
│   ├── app_dependencies.dart      # composition root: contratos → implementações, controllers, estratégias
│   ├── clt_app.dart               # MultiProvider + MaterialApp (temas, locale, DismissKeyboard)
│   ├── app_root.dart              # primeira abertura (ApiKeyView) ou Início; recarrega ao voltar do segundo plano
│   └── fresh_install_cleanup.dart # banco recém-criado = instalação nova → apaga as chaves (Keychain do iOS)
├── core/                          # compartilhado, sem regra de nenhuma feature
│   ├── database/                  # AppDatabase, DatabaseSchema + Migration, DatabaseSeeder, faixa de mês
│   ├── events/                    # DataChanges (DataChangeNotifier / DataChangeSource)
│   ├── network/                   # ConnectivityChecker + DnsConnectivityChecker
│   ├── storage/                   # KeyValueStore (tabela settings) e SecretStore (flutter_secure_storage)
│   ├── text/                      # comparação sem acento e sem caixa
│   ├── theme/                     # AppColors, AppPalette (claro e black piano), AppText, AppTheme
│   ├── utils/                     # Money (centavos ↔ BRL), Dates (AAAA-MM-DD, AAAA-MM), rótulos e saudação
│   └── widgets/                   # AppCard, PageHeader, PillSegmented… (ui.dart), barra inferior, logo
└── features/
    ├── assistant/                 # IA: provedor, chave, modelo e prompt
    │   ├── models/                # AiProvider, AiConfig, PromptTemplates, ExpenseRequest
    │   ├── data/                  # ApiKeyRepository (secure storage), AiSettingsRepository, PromptRepository,
    │   │                          # OnboardingRepository, AiConfigReader
    │   ├── services/              # AiService, AiClient (Gemini, OpenAI, Anthropic), AiHttpClient,
    │   │                          # ExpensePrompt, ExpenseParser, AiException
    │   ├── controllers/           # AiSettingsController, PromptController
    │   └── views/                 # ApiKeyView, PromptSettingsView, seção de IA em Ajustes
    ├── backup/                    # Backup, BackupRepository (SQLite), BackupFileStore (file_picker),
    │                              # BackupController, BackupSection
    ├── categories/                # EntryCategory, CategoryRepository, CategorySeeder, CategoryIcon, MoneyText
    ├── entries/                   # lançamentos
    │   ├── models/                # Entry, EntryDraft, DayGroup, EntryType, Channel, PaymentMethod…
    │   ├── data/                  # EntryRepository + SqliteEntryRepository
    │   ├── services/              # DraftSaver, DraftSaveStrategy, SingleEntryStrategy, EntryUpdateStrategy
    │   ├── controllers/           # EntryFormController ("Entendi assim" e "Lançar digitando"), PaymentMode
    │   └── views/                 # ConfirmEntrySheet, ManualEntryView, EntryTile e partes do formulário
    ├── history/                   # HistoryController (filtro por categoria, agrupado por dia), HistoryView
    ├── home/                      # Início: HomeController, MonthReportRepository, MonthSummary, SpendBreakdown,
    │                              # ExpenseComparison, NextCharge, gráficos, CategorySummaryView
    ├── investments/               # reserva: ReserveRepository (+ ReserveReader), ReserveMoveStrategy,
    │                              # InvestmentsController, InvestmentsView
    ├── recurrences/               # custos fixos: Recurrence, RecurrenceEngine, RecurrenceRepository
    │                              # (+ RecurrenceReader), RecurringEntryStrategy, CancelFixedCostStrategy,
    │                              # FixedCostMatcher, RecurrencesController, RecurrencesView
    ├── salary/                    # SalaryRepository + SalaryEntryStrategy (salário por mês)
    ├── settings/                  # ThemeController, ProfileController, repositórios de tema e nome, SettingsView
    └── voice/                     # SpeechRecognizer (+ SpeechToTextRecognizer), VoiceController,
                                   # AudioLevelMeter, VoiceView, MicButton
test/                              # espelha lib/ (§9)
tool/
└── make_brand.py                  # regera ícones e SVGs da marca
```

## 3. Fluxo de dados (voz)

```
[View] MicButton na barra inferior (segurar, arrastar ou tocar)
   └─> VoiceController.precheck()
         ├─ sem chave     → View abre ApiKeyView
         ├─ sem internet  → View avisa "Sem conexão: lance manualmente" e abre o manual
         └─ ok            → VoiceController.start(hold)
               └─> SpeechRecognizer.init() + start()  → transcrição parcial (notifyListeners)
[View] VoiceView (tela cheia "Ouvindo")
   soltar / tocar no microfone / silêncio de 5 s   (arrastar para a esquerda e soltar = cancela)
   └─> VoiceController.stopAndParse()
         ├─> AiConfigReader.read()             # provedor, chave, modelo, endereço, prompt
         ├─> CategoryRepository.all()
         ├─> RecurrenceReader.active()         # nomes dos custos fixos, para cancelar por voz
         └─> ExpenseInterpreter.parseExpense(config, ExpenseRequest)
               └─ AiService escolhe o AiClient: Gemini | OpenAI (ou compatível) | Claude
                     └─> EntryDraft (validado; action = entry | cancelFixed | reserve)
[View] VoiceView vira "Entendi assim": balão "Você disse" + ConfirmEntrySheet(draft, fill: true)
   └─> EntryFormController(draft)   # obrigatórios: valor, categoria e data
         └─> confirm() → DraftSaver.save(DraftSubmission)
               ├─ CancelFixedCostStrategy → RecurrenceRepository.cancel(id escolhido)
               ├─ ReserveMoveStrategy     → ReserveRepository.deposit / withdraw / setTotal
               ├─ SalaryEntryStrategy     → SalaryRepository.set(mês da data)
               ├─ EntryUpdateStrategy     → EntryRepository.update()
               ├─ RecurringEntryStrategy  → RecurrenceRepository.insert() + materializeDue(hoje)
               └─ SingleEntryStrategy     → EntryRepository.insert()
               └─> DataChanges.dataChanged() → HomeController.refresh()
```

"Entendi assim" não abre outra rota: a `VoiceView` troca de conteúdo (`AnimatedSwitcher`). "Falar de novo" chama `VoiceController.start()` na mesma tela. O "+", o "Digitar em vez de falar" e o toque num lançamento abrem `ManualEntryView.open(context, draft)`; reserva e cancelar custo fixo fora da voz usam `ConfirmEntrySheet.show(context, draft)`. A `VoiceView` devolve `VoiceResult` (salvo, digitar ou trocar a chave) e a tela inicial decide o próximo passo. `VoiceController.flowOpen` impede abrir o fluxo de voz duas vezes.

Sem produto, `EntryFormController.descriptionToSave` usa o nome sugerido em "Outro" ou o nome da categoria (a coluna `description` continua `NOT NULL`).

Cada gravação tem um número de sessão no `VoiceController`. Se o usuário cancelar enquanto o microfone prepara ou a IA responde, a resposta atrasada é ignorada.

## 4. Banco SQLite (versão 4)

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

-- v4: de onde veio o movimento da reserva ("Hoje · por voz")
ALTER TABLE reserve_movements ADD COLUMN source TEXT NOT NULL DEFAULT 'manual'
  CHECK (source IN ('voice','manual'));
```

- Corrigir o total grava um `adjust` com a diferença. Saldo do mês desconta `deposit` e `withdraw` do mês (não `adjust`).

- Arquivo do banco: `clt.db`.
- `UNIQUE (recurrence_id, ref_month)`: no SQLite, `NULL` não colide, então lançamentos comuns não são afetados. O motor usa `INSERT OR IGNORE` como proteção extra.
- As chaves da API **não** ficam em `settings`. Ficam no `flutter_secure_storage`: `gemini_api_key`, `openai_api_key`, `anthropic_api_key`.
- O iOS mantém o Keychain depois que o app é apagado e o devolve na reinstalação, inclusive pelo TestFlight (mesmo bundle e equipe). Por isso o `main` roda o `FreshInstallCleanup`, que chama `ApiKeyRepository.clear()` quando `AppDatabase.created` é verdadeiro (banco recém-criado = instalação nova). Numa atualização o banco já existe e a chave fica.
- Chaves de `settings` da IA: `ai_provider`, `gemini_model`, `openai_model`, `anthropic_model`, `openai_base_url`, `prompt_system`, `prompt_input`, `prompt_output`. Sem linha = padrão.
- Outras chaves de `settings`: `theme` (claro/escuro) e `user_name` (o nome da saudação, opcional).
- `PRAGMA foreign_keys = ON` no `onConfigure`.
- Mudança de schema: acrescentar um `Migration(versão, [comandos])` no fim de `DatabaseSchema.migrations`, sem apagar dados (RNF-08). A versão do banco é a do último `Migration`; instalação nova e atualização passam pelos mesmos passos.

### 4.1 Backup (RF-15)

O arquivo é um JSON com todas as tabelas, linha por linha, com os nomes de coluna acima:

```json
{
  "app": "clt",
  "formato": 1,
  "versao_banco": 4,
  "exportado_em": "2026-12-22T18:02:00.000Z",
  "tabelas": {
    "categories": [{"id": 1, "slug": "alimentacao", "...": "..."}],
    "recurrences": [], "entries": [], "salaries": [], "reserve_movements": [],
    "settings": [{"key": "theme", "value": "dark"}]
  }
}
```

- `formato` é a versão da estrutura do arquivo (`Backup.currentFormat`); `versao_banco` é o `AppDatabase.version` de quem exportou. Um dos dois maior que o deste app: o arquivo é recusado ("versão mais nova").
- A chave da IA não entra (fica no `flutter_secure_storage`). `onboarding_done` também não, porque é só do aparelho (`AppDependencies.deviceOnlySettings`).
- `SqliteBackupRepository.restore` roda numa transação: apaga as tabelas na ordem inversa de `Backup.tableOrder` (filhos antes dos pais) e grava na ordem direta, com os mesmos `id`, para as referências continuarem certas. Colunas que o banco não conhece são ignoradas (`PRAGMA table_info`); as que faltam usam o padrão da coluna. No fim, cada `DatabaseSeeder` (hoje o `CategorySeeder`) recria o que faltar, como as categorias padrão. Qualquer erro do SQLite desfaz tudo e vira "O backup está danificado…".
- Mudou o schema? Acrescente o `Migration` como sempre: backups antigos continuam entrando. Só suba `Backup.currentFormat` se a estrutura do JSON mudar.
- A View pede confirmação com `Backup.summary` antes de restaurar. Depois, o `BackupController` avisa `DataChanges` (o Início recarrega e roda o motor de recorrência) e Ajustes recarrega nome, tema e configurações da IA.

## 5. Motor de recorrência

Funções puras em `features/recurrences/services/recurrence_engine.dart` (`RecurrenceEngine`):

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

Cancelar por voz: a IA devolve `acao = cancelar_fixo` e `fixo_nome`; `FixedCostMatcher.match` acha a recorrência (igual, sem acento e caixa; depois uma contendo a outra) e o card pede confirmação. Sem achar, a pessoa toca na certa.

Cancelar grava `end_date` = último dia do mês atual: deixa de lançar a partir do mês seguinte, e a cobrança do mês corrente ainda entra se o dia dela não passou (RF-06). A recorrência some de "Custos fixos" na hora.

Editar valor e dia regrava `start_date` como o dia 1 do `firstChargeMonth`, para que trocar o dia não renumere as parcelas.

`RecurrenceRepository.launchedIn(mês)` diz quais recorrências têm lançamento no mês. Custos fixos e a tela inicial usam isso para mostrar "Não lançado" quando o dia já passou e o lançamento foi excluído; `launchThisMonth` lança o mês de novo (`INSERT OR IGNORE`).

Roda em: abertura do app (primeiro `HomeController.refresh()`), retorno ao primeiro plano (`AppLifecycleState.resumed`), logo depois de criar uma recorrência e depois de editar uma.

## 6. Contrato com a IA

Três provedores, escolhidos em Ajustes (RF-14). Todos recebem o mesmo prompt (`ExpensePrompt`, com os textos do usuário se houver) e devolvem os mesmos campos; `ExpenseParser.toDraft` valida (RN-10). Erros viram `AiException` com as mesmas mensagens (tabela abaixo).

**Prompt.** `ExpensePrompt.defaultSystemTemplate` usa `{hoje}`, `{dia_semana}`, `{categorias}`, `{custos_fixos}`; a entrada padrão é `{frase}`; o formato (`defaultOutputTemplate`) usa `{campos}` e `{slugs}`. Marcador desconhecido fica como está. Com **formato personalizado**, nenhum provedor recebe schema: o formato vai na instrução e a resposta é validada no app.

### 6.1 Gemini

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

### 6.2 OpenAI ou compatível

- Endpoint: `POST {endereço}/chat/completions`, endereço padrão `https://api.openai.com/v1` (editável: OpenRouter, Groq, DeepSeek, Ollama…).
- Header: `Authorization: Bearer <chave>`.
- Modelo padrão: `gpt-6-luna` (US$ 0,10 / 0,50 por milhão de tokens).
- Corpo: `messages` = sistema (instruções + formato) e usuário (entrada); `response_format: {type: "json_object"}`. Sem `temperature` e sem `max_tokens` (vários modelos recusam).
- HTTP 400 citando `response_format`: repete sem ele e lembra para aquele endereço.
- `message.refusal` → "A IA recusou esse pedido…". HTTP 429 com `insufficient_quota` conta como créditos esgotados.
- Teste da chave: `GET {endereço}/models`.

### 6.3 Claude (Anthropic)

- Endpoint: `POST https://api.anthropic.com/v1/messages`; headers `x-api-key`, `anthropic-version: 2026-10-21`.
- Modelo padrão: `claude-opus-5-5`. Para gastar menos, `claude-haiku-5-5` em Ajustes.
- Corpo: `max_tokens: 8192`, `system`, uma mensagem do usuário, `output_config: {effort: "low", format: {type: "json_schema", schema}}` (schema com todos os campos obrigatórios e `additionalProperties: false`). Sem `temperature`, sem `thinking` (o modelo decide) e sem prefill.
- Recusa pelo filtro de segurança: `stop_reason: "refusal"` vira mensagem em português. Nos modelos que aceitam (`claude-opus-5-5`, `claude-opus-5`, `claude-sonnet-5-5`, `claude-fable-5-2`, `claude-fable-5-1`), vai `fallbacks: "default"` com o header `anthropic-beta: server-side-fallback-2026-07-01`, para o servidor tentar outro modelo antes de recusar. Trocar o modelo por um fora dessa lista desliga o fallback.
- HTTP 400 (que não seja chave ou crédito): tenta sem schema (formato na instrução) e, por fim, sem `output_config`. O que funcionar fica lembrado por modelo (`AnthropicMode`).
- 529 (sobrecarregada) repete uma vez, como os 5xx. Timeout: 30 s. "credit balance" num 400 conta como créditos esgotados.
- Teste da chave: `GET /v1/models?limit=1` e uma mensagem mínima com o modelo configurado.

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

O prompt completo está em `lib/features/assistant/services/expense_prompt.dart`. A validação (RN-10) está em `ExpenseParser.toDraft`: categoria desconhecida vira `outro`, valor inválido fica vazio, data inválida vira hoje, receita nunca é recorrente e parcelas ficam entre 2 e 48.

### Tratamento de erros

| HTTP / caso | Mensagem ao usuário |
|---|---|
| 400 com "API key" (Gemini) / 401 / 403 | "Chave da API inválida ou sem permissão. Confira em Ajustes." |
| 402 / 429 `insufficient_quota` / 400 "credit balance" | "Os créditos da sua conta da API acabaram. Adicione créditos {no AI Studio / na OpenAI / no Claude Console}…" + botão "Trocar chave da API" |
| 400 em todos os formatos / recusa | "A IA recusou o pedido. Tente de novo ou lance manualmente." |
| 404 | "Modelo indisponível. Troque o modelo em Ajustes." |
| 429 | "Limite de uso da API atingido. Tente mais tarde ou lance manualmente." |
| 5xx / 529 (depois de repetir) | "A IA está instável agora. Tente de novo em instantes ou lance manualmente." |
| Sem rede / falha de conexão | "Sem conexão com a internet…" / "Não foi possível falar com a IA…" |
| Timeout | "A IA demorou para responder. Tente de novo ou lance manualmente." |
| JSON inválido / sem candidatos | "Não entendi esse gasto…" / "A IA não respondeu a esse pedido…" |

Todo erro leva um **detalhe técnico** (`AiException.detail`, ex.: `HTTP 400 INVALID_ARGUMENT: …`, `HTTP 429 insufficient_quota: …`), mostrado em letra pequena na folha de gravação e no teste da chave para diagnóstico. A chave é substituída por `•••` se aparecer em qualquer texto de erro.

## 7. Voz e permissões

- A permissão de microfone (e de reconhecimento de fala no iOS) é pedida pelo próprio `speech_to_text.initialize()`. Isso evita depender das macros do `permission_handler` no `Podfile` (o iOS pode usar Swift Package Manager).
- O `permission_handler` é usado só para `openAppSettings()` quando a permissão foi negada.
- Erros do reconhecedor (`error_no_match`, `error_network`…) são traduzidos em `SpeechErrorKind` e viram mensagens em português.
- O `speech_to_text` só registra callbacks na primeira inicialização; o `SpeechToTextRecognizer` guarda os callbacks atuais e encaminha.

## 8. Pacotes

| Pacote | Uso |
|---|---|
| `material_ui` | Biblioteca Material (substitui `package:flutter/material.dart`) |
| `sqflite`, `path` | Banco local |
| `speech_to_text` | Transcrição de voz no aparelho (pt-BR) e pedido de permissão |
| `permission_handler` | Abrir os ajustes do app |
| `flutter_secure_storage` | Chaves da API (uma por provedor) |
| `http` | Chamadas REST à IA (e `MockClient` nos testes) |
| `provider` | Injeção de dependência e `ChangeNotifier` |
| `intl` | BRL e datas em pt-BR |
| `fl_chart` | Gráfico de barras de gastos por categoria |
| `file_picker` | Salvar e abrir o arquivo de backup pelo seletor do sistema (sem permissão extra) |
| `sqflite_common_ffi` (dev) | SQLite de verdade nos testes do backup (`AppDatabase.openAt(..., factory:)`) |
| `flutter_launcher_icons` (dev) | Gerar ícones a partir de `assets/brand/` |

Por que REST e não SDKs: a chave é do próprio usuário, sem backend nem Firebase, e não há SDK oficial em Dart para OpenAI e Anthropic. As três APIs REST são estáveis e cabem num cliente `http` só.

Requisitos nativos: Android `minSdk` 24 (`flutter_secure_storage` 11) e `compileSdk` 37 (`permission_handler_android`); iOS 15.0.

## 9. Testes

A pasta `test/` espelha `lib/`: o teste de `lib/features/home/controllers/home_controller.dart` fica em `test/features/home/controllers/home_controller_test.dart`.

```
test/
├── flutter_test_config.dart   # datas em pt_BR e aviso de toque fora do alvo vira erro
├── support/                   # o que os testes compartilham
│   ├── fakes/                 # um fake por contrato (repositórios, IA, voz, internet, arquivos)
│   ├── test_data.dart         # categorias e fábricas de Entry e Recurrence
│   ├── test_database.dart     # SQLite de verdade em memória (sqflite_common_ffi)
│   ├── test_dependencies.dart # todos os fakes + AppDependencies.controllers() reais
│   ├── pump_app.dart          # tester.pumpApp / pumpPushed com tema e tamanho de tela
│   └── …                      # dados de IA, formulário e rascunhos
├── app/                       # ligação real do app e limpeza de instalação nova
├── core/                      # banco e migrações, storages, tema, dinheiro, datas, widgets comuns
└── features/<feature>/        # models, data, services, controllers e views de cada feature
```

Regras:
- **Todo teste segue AAA**, com os marcadores `// Arrange`, `// Act` e `// Assert`, nessa ordem e uma vez cada. São os únicos comentários permitidos no projeto.
- O nome do teste diz o comportamento em português ("chave recusada continua na tela mostrando o motivo").
- `data/` testa contra SQLite de verdade (`openTestDatabase()`), nunca contra mock de SQL.
- `services/` e `controllers/` usam os fakes de `test/support/fakes/`, sem banco.
- `views/` são testes de widget: montam a tela com `TestDependencies().providers()`, tocam e conferem o que aparece. A tela de gravação anima sem parar, então use `pump(duração)` em vez de `pumpAndSettle`. Listas preguiçosas pedem `ensureVisible` ou `scrollUntilVisible`. I/O de verdade dentro de `testWidgets` vai em `tester.runAsync`.
- Clientes de IA usam o `MockClient` do pacote `http` e conferem que a chave nunca aparece em URL, erro ou log.

O que está coberto, por pasta:

| Pasta | Cobre |
|---|---|
| `app/` | Primeira abertura mostra a configuração da IA, depois o Início; tema escuro salvo; banco novo apaga as chaves. |
| `core/database` | Criação, seeders, chaves estrangeiras ligadas, banco da versão 1 subindo até a atual. |
| `core/storage` | Mesmo teste de contrato para o SQLite e para o fake (Liskov); secure storage. |
| `core/utils`, `core/text` | Centavos ↔ BRL, divisão de parcelas, datas (dia 31 em fevereiro), rótulos, saudação, comparação sem acento. |
| `core/theme`, `core/widgets` | Paletas clara e black piano, microfone vermelho só gravando, componentes comuns, teclado fecha ao tocar fora. |
| `features/assistant` | Gemini, OpenAI e Claude (headers, schemas, fallbacks, 402/429/503/529, recusa), validação RN-10, prompt com marcadores, chaves por provedor, telas de chave e de prompt. |
| `features/entries` | Obrigatórios do "Entendi assim", estratégias de salvar, repositório, telas de confirmação e de lançar digitando. |
| `features/recurrences` | Motor (meses devidos, parcelas, cancelamento, troca de dia), materialização idempotente, cancelar por voz, "Não lançado", tela de custos fixos. |
| `features/home` | Saldo, "Para onde foi", comparação com o mês anterior, próxima cobrança, gráfico e legenda, tela inicial. |
| `features/voice` | Precheck, sessão cancelada ignora resposta atrasada, nível do som, marcas na frase, sair do "Entendi assim" pelo X ou arrastando. |
| `features/backup` | Arquivo recusado, exporta e importa igual, linha ruim desfaz tudo, backup antigo usa os padrões. |
| demais features | Controller, repositório e tela de histórico, reserva, salário, categorias e Ajustes. |

Rodar: `flutter test` (todos) ou `flutter test test/features/voice` (uma feature).
