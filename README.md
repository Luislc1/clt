<p align="center">
  <img src="assets/brand/app_icon.png" width="112" alt="Ícone do CLT: moeda com cifrão em traço escuro sobre fundo amarelo">
</p>

# CLT

Controle financeiro pessoal por voz, em Flutter. Você fala o gasto, a IA (Gemini, OpenAI ou Claude, com a sua chave) entende e você confirma. Falou, tá anotado.

- **Fale e confirme**: segure o microfone, diga "Almocei no Restaurante da Maria, 32 reais, no Pix" e confira em "Entendi assim" antes de salvar.
- **Assinaturas, contas fixas e parcelas** viram custo mensal e são lançadas sozinhas todo mês.
- **Tudo no aparelho**: SQLite local, sem login, sem servidor. A IA usa a sua própria chave, e só o texto da fala é enviado.
- **Lançamento manual** funciona sem chave e sem internet.

## Telas

O visual segue o mídia kit v2 (`assets/CLT — UX e mídia kit v2-png/`), com tema claro e escuro "black piano".

| Tela | O que faz |
|---|---|
| Início | Quanto sobrou no mês (com Entrou, Saiu e Guardou), custos fixos, reserva, "Para onde foi" e os lançamentos por dia |
| Gravando | Tela escura com a frase em tempo real, a onda da voz e as dicas; segure para falar, solte para enviar, arraste para cancelar |
| Entendi assim | O que a IA entendeu: valor, produto e lugar (opcionais), categoria, data e pagamento |
| Lançar digitando | Gastei/Recebi, valor, o que foi, onde, categoria, quando e como pagou (à vista, parcelado ou todo mês) |
| Custos fixos | Total comprometido, calendário de cobranças, contas, assinaturas e parcelas |
| Reserva | Reserva de emergência, meses cobertos, meta de 6 meses, guardar e retirar |
| Lançamentos / Gastos por categoria | Histórico do mês com filtro, e o gráfico de barras com todas as categorias |
| Ajustes | Nome, tema, IA (Gemini, OpenAI ou compatível, Claude), chave, modelo e prompt do agente |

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
