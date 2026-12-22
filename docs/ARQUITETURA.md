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
- Tema: `ThemeController` (claro por padrão) é lido antes do primeiro quadro em `main.dart` e salvo na tabela `settings` (chave `theme`). Troca em Ajustes → Aparência. O `MaterialApp` recebe `theme`, `darkTheme` e `themeMode`, e as barras do sistema acompanham via `AnnotatedRegion`.
- Visual: mídia kit v2 (`assets/CLT — UX e mídia kit v2-png/`). Escala de texto em `AppText`, tons de categoria em `AppPalette.tone(slug)` e componentes comuns em `views/widgets/ui.dart`.

## 2. Estrutura de pastas

```
lib/
├── main.dart                     # bootstrap: locale pt_BR, abre o banco, roda o app
├── app.dart                      # MultiProvider + MaterialApp + rota inicial (_Root)
├── core/
│   ├── theme/
│   │   ├── app_colors.dart       # AppColors (marca, gravação) + AppPalette clara/escura + CategoryTone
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
│   ├── reserve_movement.dart     # ReserveMove (guardar, retirar, corrigir) e ReserveMovement (por voz ou não)
│   ├── ai_config.dart            # AiProvider, PromptTemplates, AiConfig (sem a chave no toString)
│   ├── backup.dart               # Backup (arquivo JSON: ler, conferir, resumo) e BackupException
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
│       ├── settings_repository.dart    # chaves por provedor (secure storage) + preferências, nome e prompt (SQLite)
│       └── backup_repository.dart      # exporta todas as tabelas e restaura numa transação
├── services/
│   ├── speech_service.dart       # speech_to_text (pede a permissão), nível do som + abrir ajustes
│   ├── ai/
│   │   ├── ai_exception.dart     # AiException (mensagem em pt-BR + detalhe sem a chave)
│   │   ├── ai_http.dart          # base: timeout, repetição, erros HTTP em português
│   │   └── expense_parser.dart   # JSON da IA → EntryDraft validado (RN-10)
│   ├── ai_service.dart           # porta única: chama o provedor escolhido
│   ├── gemini_service.dart       # Gemini: generateContent com saída JSON
│   ├── openai_service.dart       # OpenAI ou compatível: chat/completions
│   ├── anthropic_service.dart    # Claude: Messages API com saída estruturada
│   ├── expense_prompt.dart       # textos padrão com {marcadores} + schemas (JSON Schema e OpenAPI)
│   ├── connectivity_service.dart # checagem de internet por DNS, sem pacote extra
│   ├── backup_file_service.dart  # salvar e abrir o arquivo de backup (file_picker)
│   └── recurrence_engine.dart    # funções puras: meses devidos, 1º mês de cobrança
├── controllers/
│   ├── home_controller.dart      # saldo, comparação com o mês anterior, "Para onde foi", próxima cobrança
│   ├── voice_controller.dart     # gravação: segurar, arrastar para cancelar, nível do som
│   ├── entry_form_controller.dart # "Entendi assim" e "Lançar digitando" (PaymentMode)
│   ├── history_controller.dart
│   ├── investments_controller.dart  # reserva + meta de 6 meses de custos fixos
│   ├── recurrences_controller.dart
│   ├── settings_controller.dart
│   ├── backup_controller.dart    # exportar, escolher o arquivo (sem mudar nada) e restaurar
│   └── theme_controller.dart     # claro/escuro, salvo em settings
└── views/
    ├── home/home_view.dart                 # Início + barra inferior
    ├── home/salary_sheet.dart              # salário do mês
    ├── voice/voice_view.dart               # Gravando (tela cheia) → Entendi assim
    ├── voice/transcript_marks.dart         # destaca valor e lugar na frase; dicas que acendem
    ├── entry/confirm_entry_sheet.dart      # "Entendi assim", reserva e cancelar custo fixo
    ├── entry/manual_entry_view.dart        # Lançar digitando (e edição)
    ├── entry/entry_pickers.dart            # grade de categorias, data, "Como pagou"
    ├── history/history_view.dart
    ├── summary/category_summary_view.dart
    ├── recurrences/recurrences_view.dart   # Custos fixos
    ├── investments/investments_view.dart   # Reserva
    ├── settings/settings_view.dart         # inclui "Seus dados": Exportar e Importar o backup
    ├── settings/api_key_view.dart          # Configurar IA: provedor + chave
    ├── settings/prompt_settings_view.dart  # instruções, entrada e formato editáveis
    └── widgets/
        ├── ui.dart                         # AppCard, PageHeader, SectionLabel, IconTile, PillSegmented…
        ├── bottom_nav.dart                 # Início, Fixos, microfone, Reserva, Ajustes
        ├── clt_logo.dart                   # CltSymbol (moeda) e CltLogo
        ├── category_icon.dart              # CategoryIcon, CategoryChip + MoneyText
        ├── spend_card.dart                 # "Para onde foi" (barra empilhada + legenda)
        ├── category_chart.dart             # CategoryBarsCard (fl_chart), CategoryBadge, CategoryLegendRow
        ├── chart_art.dart                  # arte de fundo do gráfico (CustomPainter, claro e escuro)
        ├── entry_tile.dart
        └── mic_button.dart                 # MicButton e MicFace (parado, gravando, entendendo)
test/
├── money_test.dart
├── dates_test.dart
├── recurrence_engine_test.dart
├── gemini_service_test.dart
├── ai_providers_test.dart
├── settings_controller_test.dart
├── entry_form_controller_test.dart
├── confirm_entry_sheet_test.dart
├── home_controller_test.dart
├── investments_controller_test.dart
├── category_chart_test.dart
├── dismiss_keyboard_test.dart
├── transcript_marks_test.dart
├── voice_view_test.dart
├── backup_test.dart
├── settings_backup_test.dart
├── fresh_install_test.dart
├── recurrences_controller_test.dart
└── theme_controller_test.dart
tool/
└── make_brand.py                 # regera ícones e SVGs da marca
```

## 3. Fluxo de dados (voz)

```
[View] MicButton na barra inferior (segurar, arrastar ou tocar)
   └─> VoiceController.precheck()
         ├─ sem chave     → View abre ApiKeyView
         ├─ sem internet  → View avisa "Sem conexão: lance manualmente" e abre o manual
         └─ ok            → VoiceController.start(hold)
               └─> SpeechService.init() + listen()  → transcrição parcial (notifyListeners)
[View] VoiceView (tela cheia "Ouvindo")
   soltar / tocar no microfone / silêncio de 5 s   (arrastar para a esquerda e soltar = cancela)
   └─> VoiceController.stopAndParse()
         ├─> SettingsRepository.aiConfig()      # provedor, chave, modelo, endereço, prompt
         ├─> CategoryRepository.all()
         ├─> RecurrenceRepository.active()     # nomes dos custos fixos, para cancelar por voz
         └─> AiService.parseExpense(config, transcript, today, categories, fixedCosts)
               ├─ Gemini | OpenAI (ou compatível) | Claude
               └─> EntryDraft (validado; action = entry | cancelFixed | reserve)
[View] VoiceView vira "Entendi assim": balão "Você disse" + ConfirmEntrySheet(draft, fill: true)
   └─> EntryFormController(draft)   # obrigatórios: valor, categoria e data
         └─> confirm()
               ├─ cancelar fixo   → RecurrenceRepository.cancel(id escolhido)
               ├─ salário         → SalaryRepository.set(mês da data)
               ├─ reserva         → ReserveRepository.deposit / withdraw / setTotal
               ├─ sem recorrência → EntryRepository.insert()
               └─ com recorrência → RecurrenceRepository.insert()
                                    └─> RecurrenceRepository.materializeDue(hoje)
```

"Entendi assim" não abre outra rota: a `VoiceView` troca de conteúdo (`AnimatedSwitcher`). "Falar de novo" chama `VoiceController.start()` na mesma tela. O "+", o "Digitar em vez de falar" e o toque num lançamento abrem `ManualEntryView.open(context, draft)`; reserva e cancelar custo fixo fora da voz usam `ConfirmEntrySheet.show(context, draft)`. A `VoiceView` devolve `VoiceResult` (salvo, digitar ou trocar a chave) e a tela inicial decide o próximo passo.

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
- O iOS mantém o Keychain depois que o app é apagado e o devolve na reinstalação, inclusive pelo TestFlight (mesmo bundle e equipe). Por isso o `main` chama `SettingsRepository.clearApiKeys()` quando `AppDatabase.created` é verdadeiro (banco recém-criado = instalação nova). Numa atualização o banco já existe e a chave fica.
- Chaves de `settings` da IA: `ai_provider`, `gemini_model`, `openai_model`, `anthropic_model`, `openai_base_url`, `prompt_system`, `prompt_input`, `prompt_output`. Sem linha = padrão.
- Outras chaves de `settings`: `theme` (claro/escuro) e `user_name` (o nome da saudação, opcional).
- `PRAGMA foreign_keys = ON` no `onConfigure`.
- Mudança de schema: subir `_version` e escrever o passo em `_onUpgrade`, sem apagar dados (RNF-08).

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
- A chave da IA não entra (fica no `flutter_secure_storage`). `onboarding_done` também não, porque é só do aparelho (`BackupRepository.deviceOnlySettings`).
- `BackupRepository.restore` roda numa transação: apaga as tabelas na ordem inversa de `Backup.tableOrder` (filhos antes dos pais) e grava na ordem direta, com os mesmos `id`, para as referências continuarem certas. Colunas que o banco não conhece são ignoradas (`PRAGMA table_info`); as que faltam usam o padrão da coluna. No fim, `AppDatabase.ensureSeedCategories` recria as categorias padrão que faltarem. Qualquer erro do SQLite desfaz tudo e vira "O backup está danificado…".
- Mudou o schema? Suba `AppDatabase.version` como sempre: backups antigos continuam entrando. Só suba `Backup.currentFormat` se a estrutura do JSON mudar.
- A View pede confirmação com `Backup.summary` antes de restaurar e, depois, recarrega `SettingsController`, `ThemeController.reload()` e `HomeController.refresh()` (que roda o motor de recorrência).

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

O prompt completo está em `lib/services/expense_prompt.dart`. A validação (RN-10) está em `ExpenseParser.toDraft`: categoria desconhecida vira `outro`, valor inválido fica vazio, data inválida vira hoje, receita nunca é recorrente e parcelas ficam entre 2 e 48.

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
- O `speech_to_text` só registra callbacks na primeira inicialização; o `SpeechService` guarda os callbacks atuais e encaminha.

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

- `test/money_test.dart`: conversão de texto e número para centavos, formatação BRL, divisão de parcelas.
- `test/dates_test.dart`: ISO, mês de referência, dia 31 em fevereiro, formatos pt-BR, cabeçalho do dia.
- `test/recurrence_engine_test.dart`: assinatura atravessando meses, dia 31 em fevereiro, parcelado parando na última parcela, cancelamento, troca de dia sem renumerar.
- `test/gemini_service_test.dart`: chave só no header, sem `temperature`, validação da resposta (RN-10), parcelado, receita, formatos alternativos quando o schema é recusado, nova tentativa em 503, créditos esgotados (402), partes de raciocínio, erros HTTP em português com detalhe e sem a chave.
- `test/ai_providers_test.dart`: OpenAI (Bearer, endereço compatível, sem modo JSON, `insufficient_quota`), Claude (headers, saída estruturada, fallback só nos modelos que aceitam, 400 → sem schema, recusa, 529, crédito e chave inválida sem vazar a chave) e prompt personalizado (marcadores, Gemini sem schema com formato próprio).
- `test/settings_controller_test.dart`: uma chave por provedor, chave recusada não é salva, endereço compatível, modelo por provedor, prompt igual ao padrão continua padrão.
- `test/entry_form_controller_test.dart`: só valor, categoria e data obrigatórios, descrição de reserva, "Outro" sem texto obrigatório, troca para receita, parcelado vindo da voz (repositórios falsos, sem banco).
- `test/confirm_entry_sheet_test.dart`: "Entendi assim" com produto e lugar opcionais, "Falta a categoria", corrigir valor e categoria tocando, parcelado no crédito, cancelar custo fixo, reserva; "Lançar digitando" diz o que falta e Recebi esconde "Como pagou".
- `test/transcript_marks_test.dart`: valor, parcelas e lugar destacados na frase falada; dicas que acendem.
- `test/backup_test.dart`: arquivo (recusa o que não é backup, versão mais nova e tabela danificada; resumo), banco de verdade pelo ffi (exporta e importa igual, sem levar o que é só do aparelho; linha recusada não muda nada; backup antigo usa os padrões e recria categorias) e o controller (cancelar, erro inesperado vira mensagem).
- `test/settings_backup_test.dart`: Ajustes → Importar mostra o resumo, "Voltar" não muda nada e "Substituir" troca os dados e recarrega nome e tema.
- `test/fresh_install_test.dart`: o banco só avisa "recém-criado" na primeira abertura; `clearApiKeys` apaga a chave de todos os provedores.
- `test/voice_view_test.dart`: "Entendi assim" fecha sem lançar pelo X, arrastando o topo do card para baixo ou soltando rápido; arrastar pouco devolve o card ao lugar.
- `test/recurrences_controller_test.dart`: "Lançado" só com o lançamento do mês no histórico; mês excluído vira "Não lançado" e pode ser lançado de novo.
- `test/home_controller_test.dart`: saldo com salário e reserva, salário por mês, total dos custos fixos, "Para onde foi" (4 maiores + "Outras", ou todas até 5), comparação com o mês anterior, próxima cobrança e meses de reserva.
- `test/category_chart_test.dart`: uma barra por categoria + "Outras", ícones e rodapé, tocar seleciona e esmaece, seleção acompanha a categoria quando a ordem muda, rodapé abre a categoria, cor fixa por categoria (não pela posição), cores dos dois temas.
- `test/investments_controller_test.dart`: meta de 6 meses de custos fixos, meses cobertos, sem meta sem custos fixos.
- `test/theme_controller_test.dart`: claro por padrão, alternar salva a escolha, paleta certa em cada tema (papel e black piano), microfone vermelho ao gravar.
- Rodar: `flutter test`.
