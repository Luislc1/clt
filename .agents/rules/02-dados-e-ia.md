---
trigger: always_on
---

# Dados, dinheiro e IA (CLT)

## Dinheiro e datas
- Dinheiro em **centavos inteiros** (`amount_cents`). Nunca `double` no banco nem em cálculo de soma. Use `lib/core/utils/money.dart`.
- Datas no banco como `AAAA-MM-DD`; mês de referência como `AAAA-MM`. Use `lib/core/utils/dates.dart`.
- Exibição: `R$ 1.234,56` e `dd/MM/aaaa`, locale `pt_BR`.

## Chave da API
- Só no `flutter_secure_storage` (`ApiKeyRepository` / `SecureApiKeyRepository`). Nunca no SQLite, em log, em `print`, em mensagem de erro, na URL ou no backup.
- Banco recém-criado = instalação nova: `FreshInstallCleanup` apaga as chaves (o iOS devolve o Keychain na reinstalação).
- A chamada ao Gemini usa o header `x-goog-api-key`; OpenAI usa `Authorization: Bearer`; Claude usa `x-api-key`.

## IA
- Cada provedor é um `AiClient` (`GeminiClient`, `OpenAiClient`, `AnthropicClient`) registrado no `AiService`. Novo provedor = novo `AiClient`, sem mexer nos outros.
- O prompt e os schemas ficam em `lib/features/assistant/services/expense_prompt.dart`.
- O modelo vem de `AiSettingsRepository.model(provider)`; nunca deixe nome de modelo fixo fora de `AiProvider.defaultModel`.
- Toda resposta é validada em `ExpenseParser.toDraft` (RN-10). Categoria desconhecida vira `outro`.
- Só o texto transcrito é enviado. Nada de áudio.

## Confirmação e recorrência
- Nada que veio da IA é salvo sem passar pelo "Entendi assim" (`ConfirmEntrySheet`) e pelo botão "Confirmar" (RN-09).
- Salvar passa pelo `DraftSaver`, que escolhe a `DraftSaveStrategy` certa (cancelar fixo, reserva, salário, edição, recorrência, lançamento simples).
- Assinatura, conta fixa e parcelado criam um registro em `recurrences`; os lançamentos mensais são gerados só pelo `RecurrenceRepository.materializeDue`, que é idempotente: lança só meses depois de `last_ref_month` (assim um lançamento excluído não volta), com `UNIQUE(recurrence_id, ref_month)` + `INSERT OR IGNORE` como proteção extra.
- Cancelar grava `end_date` = último dia do mês atual (para a partir do mês seguinte). Editar valor/dia usa `updateAmountAndDay`, que ancora `start_date` em `RecurrenceEngine.firstChargeMonth` para não renumerar parcelas.
- O motor roda na abertura do app, ao voltar do segundo plano e depois de criar ou editar uma recorrência.
