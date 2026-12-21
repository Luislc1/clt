---
trigger: always_on
---

# Arquitetura MVC (CLT)

- **Model** = `lib/models/` (entidades), `lib/data/` (SQLite e repositórios), `lib/services/` (voz, Gemini, conectividade, motor de recorrência).
- **Controller** = `lib/controllers/`, sempre `ChangeNotifier`. Importa só `package:flutter/foundation.dart`, nunca a biblioteca de UI.
- **View** = `lib/views/`. Lê o controller com `context.watch`/`select` e chama métodos com `context.read`. Importa a UI de `package:material_ui/material_ui.dart` (nunca `package:flutter/material.dart`, depreciado).

Regras:
1. View nunca acessa repositório, banco, `http` ou `speech_to_text` direto. Tipos de dados compartilhados ficam em `lib/models/`.
2. Só repositórios escrevem SQL. Nunca concatenar valores em SQL: use `whereArgs` / `?`.
3. Navegação, SnackBar e diálogos ficam na View, reagindo ao estado ou ao retorno do controller.
4. Regras de cálculo (dinheiro, datas, recorrência) ficam em funções puras e têm teste em `test/`.
5. Nova tela = novo controller (se tiver estado) + view. Registre controllers globais em `lib/app.dart`; controllers de uma tela só são criados com `ChangeNotifierProvider` na própria view.
6. Mudança de schema = subir `_version` em `app_database.dart` e escrever o passo em `_onUpgrade`. Nunca apagar dados do usuário.
7. Não adicionar pacotes de estado (Bloc, Riverpod, GetX) nem backend. Use o que está em docs/ARQUITETURA.md §7.
