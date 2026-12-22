<p align="center">
  <img src="assets/brand/app_icon.png" width="112" alt="Ícone do CLT: moeda amarela sobre fundo verde">
</p>

# CLT

Controle financeiro pessoal por voz, em Flutter. Você fala o gasto, a IA (Gemini, OpenAI ou Claude, com a sua chave) entende e você confirma.

- **Fale e confirme**: segure o microfone, diga "Almocei no Restaurante da Maria, 32 reais, no Pix" e confira os campos antes de salvar.
- **Assinaturas, contas fixas e parcelas** viram custo mensal e são lançadas sozinhas todo mês.
- **Tudo no aparelho**: SQLite local, sem login, sem servidor. A IA usa a sua própria chave do Google AI Studio, e só o texto da fala é enviado.
- **Lançamento manual** funciona sem chave e sem internet.

## Telas

| Tela | O que faz |
|---|---|
| Início | Saldo do mês, salário, custos fixos e saídas, gráfico de gastos por categoria (barras coloridas com ícone), últimos lançamentos e o botão de voz |
| Gravação | Transcrição em tempo real; segurar para falar ou tocar para parar |
| Confirmação | Card que sobe de baixo: valor, categoria, data e pagamento (à vista ou crédito em N vezes) |
| Histórico | Lançamentos do mês agrupados por dia, com filtro por categoria, edição e exclusão |
| Gastos por categoria | Todas as barras e a lista com valor e % de cada categoria |
| Fixos do mês | Assinaturas, contas fixas e parcelas ativas, com total comprometido, edição e cancelamento |
| Ajustes | IA (Gemini, OpenAI ou compatível, Claude), chave de cada uma (só os 4 últimos caracteres visíveis), modelo e prompt do agente |

## Começo rápido

```bash
flutter pub get
flutter analyze
flutter test
flutter run
```

Requisitos: Flutter 3.50+, Android SDK com API 37, Xcode 27+ para iOS. Detalhes em [docs/SETUP.md](docs/SETUP.md).

## Arquitetura

MVC com `provider`: `models/` + `data/` + `services/` (Model), `controllers/` (`ChangeNotifier`) e `views/` (widgets).

```
lib/
├── core/         tema, cores, tipografia, dinheiro e datas
├── models/       lançamento, recorrência, categoria, rascunho, totais
├── data/         SQLite e repositórios
├── services/     voz, IA (Gemini, OpenAI, Claude), conectividade, motor de recorrência
├── controllers/  estado das telas
└── views/        telas e widgets
```

Dinheiro sempre em centavos inteiros, datas em `AAAA-MM-DD`, chave da API só no armazenamento seguro. Mais em [docs/ARQUITETURA.md](docs/ARQUITETURA.md).

## Documentação

- [PRD](docs/PRD.md): requisitos, regras de negócio e critérios de aceite
- [Arquitetura](docs/ARQUITETURA.md): camadas, schema, motor de recorrência e contrato com a IA
- [Setup](docs/SETUP.md): requisitos, permissões, ícones e instalação no celular
- [Mídia kit](docs/midia-kit/GUIA_DE_MARCA.md): cores, tipografia, logo e componentes
- [AGENTS.md](AGENTS.md) e `.agents/rules/`: regras para agentes de código

## Licenças

Fontes Sora, Inter e JetBrains Mono sob a SIL Open Font License (arquivos em `assets/fonts/`).
