---
trigger: always_on
---

# Arquitetura por feature, MVC e SOLID (CLT)

- **Feature** = `lib/features/<feature>/`, com os próprios dados. Compartilhado em `lib/core/`; montagem em `lib/app/`.
- **Model** = `models/` (entidades), `data/` (contrato + implementação SQLite ou chave-valor), `services/` (IA, voz, motor de recorrência, estratégias).
- **Controller** = `controllers/`, sempre `ChangeNotifier`. Importa só `package:flutter/foundation.dart`, nunca a biblioteca de UI.
- **View** = `views/` (partes da tela em `views/widgets/`). Lê o controller com `context.watch`/`select` e chama métodos com `context.read`. Importa a UI de `package:material_ui/material_ui.dart` (nunca `package:flutter/material.dart`, depreciado).

Regras:
1. View nunca acessa repositório, banco, `http` ou o reconhecedor de voz direto.
2. Todo repositório e serviço externo tem um contrato `abstract interface class` em `data/` ou `services/`. Controllers e serviços recebem o contrato, nunca a classe concreta.
3. Implementações concretas só aparecem em `lib/app/app_dependencies.dart` (e no `main.dart`). Registre pelo contrato: `Provider<EntryRepository>.value(...)`.
4. Uma feature pode usar modelo ou contrato de outra, nunca a implementação SQLite dela. Para avisar que dados mudaram, use `DataChangeNotifier.dataChanged()`; para reagir, `DataChangeSource`.
5. SOLID: uma responsabilidade por classe; para estender, crie uma implementação nova (`AiClient`, `DraftSaveStrategy`, `Migration`, `DatabaseSeeder`) em vez de mudar a existente; contratos pequenos (quem só lê recebe `*Reader`).
6. Só repositórios escrevem SQL. Nunca concatenar valores em SQL: use `whereArgs` / `?`.
7. Navegação, SnackBar e diálogos ficam na View, reagindo ao estado ou ao retorno do controller.
8. Mudança de schema = novo `Migration(versão, [...])` no fim de `DatabaseSchema.migrations`. Nunca apagar dados do usuário.
9. **Sem comentários** em `lib/` e `test/`. Exceção: `// Arrange`, `// Act`, `// Assert`.
10. Testes em `test/` espelhando `lib/`, no estilo AAA, com fakes de `test/support/fakes/`. Tela nova ou alterada = teste de widget.
11. Não adicionar pacotes de estado (Bloc, Riverpod, GetX) nem backend. Use o que está em docs/ARQUITETURA.md §8.
