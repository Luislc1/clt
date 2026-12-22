---
trigger: always_on
---

# Dados, dinheiro e IA (CLT)

## Dinheiro e datas
- Dinheiro em **centavos inteiros** (`amount_cents`). Nunca `double` no banco nem em cálculo de soma. Use `lib/core/utils/money.dart`.
- Datas no banco como `AAAA-MM-DD`; mês de referência como `AAAA-MM`. Use `lib/core/utils/dates.dart`.
- Exibição: `R$ 1.234,56` e `dd/MM/aaaa`, locale `pt_BR`.

## Chave da API
- Só no `flutter_secure_storage` (`SettingsRepository`). Nunca no SQLite, em log, em `print`, em mensagem de erro ou na URL.
- A chamada usa o header `x-goog-api-key`.

## Gemini
- Endpoint REST `v1beta/models/{modelo}:generateContent`, com `responseMimeType: application/json` e `responseSchema` (veja `lib/services/expense_prompt.dart`).
- O modelo vem de `SettingsRepository.model()`; nunca deixe nome de modelo fixo fora de `defaultModel`.
- Toda resposta é validada em `GeminiService._toDraft` (RN-10). Categoria desconhecida vira `outro`.
- Só o texto transcrito é enviado. Nada de áudio.

## Confirmação e recorrência
- Nada que veio da IA é salvo sem passar pelo "Entendi assim" (`ConfirmEntrySheet`) e pelo botão "Confirmar" (RN-09).
- Assinatura, conta fixa e parcelado criam um registro em `recurrences`; os lançamentos mensais são gerados só pelo `RecurrenceRepository.materializeDue`, que é idempotente: lança só meses depois de `last_ref_month` (assim um lançamento excluído não volta), com `UNIQUE(recurrence_id, ref_month)` + `INSERT OR IGNORE` como proteção extra.
- Cancelar grava `end_date` = último dia do mês atual (para a partir do mês seguinte). Editar valor/dia usa `updateAmountAndDay`, que ancora `start_date` em `firstChargeMonth` para não renumerar parcelas.
- O motor roda na abertura do app, ao voltar do segundo plano e depois de criar ou editar uma recorrência.
