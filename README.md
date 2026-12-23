<p align="center">
  <img src="assets/brand/app_icon.png" width="112" alt="Ícone do CLT: moeda com cifrão em traço escuro sobre fundo amarelo">
</p>

# CLT

Controle financeiro pessoal por voz, em Flutter. Você fala o gasto, a IA (Gemini, OpenAI ou Claude, com a sua chave) entende e você confirma. Falou, tá anotado.

- **Fale e confirme**: segure o microfone, diga "Almocei no Restaurante da Maria, 32 reais, no Pix" e confira em "Entendi assim" antes de salvar.
- **Assinaturas, contas fixas e parcelas** viram custo mensal e são lançadas sozinhas todo mês.
- **Tudo no aparelho**: SQLite local, sem login, sem servidor. A IA usa a sua própria chave, e só o texto da fala é enviado.
- **Backup em arquivo**: exporte tudo num `.json` e importe em outro aparelho, em Ajustes → Seus dados.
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
| Ajustes | Nome, tema, IA (Gemini, OpenAI ou compatível, Claude), chave, modelo, [prompt do agente](#ajustar-o-prompt-do-agente) e [backup](#backup-exportar-e-importar) |

## Começo rápido

```bash
flutter pub get
flutter analyze
flutter test
flutter run
```

Requisitos: Flutter 3.50+, Android SDK com API 37, Xcode 27+ para iOS. Detalhes em [docs/SETUP.md](docs/SETUP.md).

## Backup: exportar e importar

Os dados ficam só no aparelho. Para não perder nada ao trocar de celular, guarde um backup em **Ajustes → Seus dados**:

- **Exportar** cria o arquivo `clt-backup-AAAA-MM-DD.json` e pergunta onde salvar. No iPhone, escolha uma pasta no app Arquivos (o iCloud Drive serve). No Android, escolha uma pasta ou o Google Drive.
- **Importar** abre o arquivo, mostra o que tem nele ("134 lançamentos, 6 custos fixos e 3 salários") e pergunta se você quer **substituir** os dados. Nada muda até você confirmar.

O que você precisa saber:

- **O backup leva**: lançamentos, custos fixos, reserva, salários, categorias e ajustes (nome, tema, serviço de IA, modelo e prompt).
- **O backup não leva a chave da IA.** Por segurança, ela fica só no aparelho. Depois de importar num celular novo, cadastre a chave de novo.
- **Importar troca tudo** o que está no aparelho pelo que está no arquivo. Não junta os dois. Se quiser guardar os dados atuais, exporte antes.
- Se o arquivo estiver danificado ou não for um backup do CLT, o app avisa e nada muda.
- O arquivo é texto comum (JSON): dá para abrir num editor e conferir. O formato está em [docs/ARQUITETURA.md](docs/ARQUITETURA.md) §4.1.

## Ajustar o prompt do agente

O **prompt** é o texto que o app manda para a IA junto com o que você falou. Ele traz as regras: como achar o valor, quais categorias existem, como reconhecer uma compra parcelada e assim por diante. Dá para mudar esse texto sem programar, em **Ajustes → Inteligência artificial → Prompt do agente**.

> **Pode testar sem medo.** Nada do que a IA responde é salvo sem passar pela tela "Entendi assim". Se o prompt ficar ruim, o pior que acontece é a IA entender errado ou dar erro. Cada caixa tem o botão **Restaurar padrão**, que volta ao texto original.

### As três caixas

| Caixa | O que é | Quando mexer |
|---|---|---|
| **Instruções** | As regras que a IA segue | É aqui que você ensina os seus costumes ("Uber é sempre Transporte") |
| **Entrada** | A mensagem que leva a sua fala | Quase nunca. Só para dar contexto à frase |
| **Formato da resposta** | Como a IA deve devolver os dados | Evite mexer (veja [por quê](#por-que-evitar-mudar-o-formato-da-resposta)) |

### Marcadores: as palavras entre chaves

Palavras como `{frase}` e `{hoje}` são **marcadores**. A cada fala, o app troca cada marcador pelo valor certo antes de enviar o texto à IA.

| Marcador | Em qual caixa | Vira | Exemplo |
|---|---|---|---|
| `{hoje}` | Instruções e Entrada | A data de hoje | `2026-12-22` |
| `{dia_semana}` | Instruções | O dia da semana | `terça-feira` |
| `{categorias}` | Instruções | Uma linha por categoria | `- mercado: Mercado (despesa)` |
| `{custos_fixos}` | Instruções | As assinaturas e contas fixas ativas | `- Netflix (assinatura)`, ou `(nenhum)` |
| `{frase}` | Entrada | O que você falou | `Gastei 45 no posto ontem` |
| `{campos}` | Formato da resposta | Os nomes dos campos que a IA deve devolver | `acao, fixo_nome, tipo, …` |
| `{slugs}` | Formato da resposta | Os códigos das categorias | `alimentacao, mercado, …` |

Como usar os marcadores:

- **Escreva exatamente como na tabela**: em minúsculas, sem espaços e com as chaves. `{Frase}`, `{ frase }` ou `[frase]` não são trocados e chegam à IA como texto comum.
- **Cada marcador só funciona na sua caixa.** Um `{frase}` dentro das Instruções não é trocado.
- **Um marcador apagado deixa de ser enviado.** Mantenha estes:
  - `{hoje}`, para a IA entender "ontem" e "sexta passada";
  - `{categorias}`, senão ela erra mais a categoria;
  - `{custos_fixos}`, para "cancelei a Netflix" achar a assinatura certa.

### O que é obrigatório

1. **A Entrada precisa ter `{frase}`.** Sem ele, a IA nunca recebe o que você falou.
2. **A IA precisa responder em JSON com os nomes de campos do app.** JSON é um texto no formato `{"campo": valor}` que o app consegue ler. Os nomes vão exatamente como na tabela abaixo: sem acento, em minúsculas e com `_` no lugar do espaço (`valor_total`, e não `Valor total`).
3. **Números vão como números**, com ponto e sem aspas: `"valor_total": 45.9`. Escrever `"45,90"` ou `"R$ 45"` dá o erro "Algo deu errado ao interpretar a fala". Isso vale para `valor_total`, `parcelas`, `dia_cobranca` e `confianca`.
4. **As opções vão escritas como na tabela**: `"tipo": "despesa"`, e não `"gasto"`. Uma opção desconhecida não dá erro, mas o app usa o valor padrão (última coluna da tabela).

Com o texto padrão você não precisa se preocupar com os itens 2 a 4: o app já pede tudo isso à IA.

<details>
<summary><strong>Os campos da resposta</strong> (toque para abrir)</summary>

| Campo | O que é | Valores aceitos | Se faltar ou vier errado |
|---|---|---|---|
| `acao` | O que fazer | `lancamento`, `cancelar_fixo`, `reserva` | Vira `lancamento` |
| `tipo` | Gasto ou entrada | `despesa`, `receita` | Vira `despesa` |
| `valor_total` | Valor em reais. Em compra parcelada, o total | Número, ex.: `182.3` | Sem valor, o card pede "Falta o valor". Texto dá erro |
| `produto` | O que foi | Texto ou `null` | Fica em branco (é opcional) |
| `lugar` | Onde foi | Texto ou `null` | Fica em branco (é opcional) |
| `data` | Quando | `AAAA-MM-DD`, ex.: `2026-12-22` | Vira hoje |
| `categoria` | Código da categoria | Um dos `{slugs}` | Vira Outro (em receita, Outra receita) |
| `categoria_outro` | Nome sugerido quando a categoria é `outro` | Texto ou `null` | Fica sem nome sugerido |
| `canal` | Na loja ou pela internet | `presencial`, `online` | Vira `presencial` |
| `pagamento` | Como pagou | `credito`, `debito`, `pix`, `dinheiro`, `outro`, `nao_informado` | Fica como não informado |
| `recorrencia` | Se o gasto se repete | `nenhuma`, `assinatura`, `conta_fixa`, `parcelado` | Vira `nenhuma` |
| `parcelas` | Em quantas vezes | Número inteiro de 2 a 48, ou `null` | Parcelado sem número vira 2x |
| `dia_cobranca` | Dia do mês da cobrança | Número de 1 a 31, ou `null` | Usa o dia da data |
| `fixo_nome` | Só em `cancelar_fixo`: qual custo fixo cancelar | Texto | O app tenta pelo `lugar` ou `produto`. Sem achar, mostra a lista para você tocar |
| `reserva_movimento` | Só em `reserva` | `guardar`, `retirar`, `definir` | Vira `guardar` |
| `confianca` | Quanta certeza a IA tem | Número de 0 a 1 | Hoje o app não usa |

Em `receita`, o app ignora `pagamento` e `recorrencia`. Os códigos de categoria que vêm com o app são `alimentacao`, `mercado`, `transporte`, `moradia`, `contas_casa`, `saude`, `educacao`, `lazer`, `compras_online`, `assinaturas`, `vestuario`, `pets`, `cuidados_pessoais` e `outro` (despesas), e `salario`, `renda_extra` e `outra_receita` (receitas).

Exemplo de resposta válida para "Gastei 45 no posto Shell ontem, no Pix":

```json
{
  "acao": "lancamento",
  "tipo": "despesa",
  "valor_total": 45,
  "produto": "Combustível",
  "lugar": "Posto Shell",
  "data": "2026-12-21",
  "categoria": "transporte",
  "categoria_outro": null,
  "canal": "presencial",
  "pagamento": "pix",
  "recorrencia": "nenhuma",
  "parcelas": null,
  "dia_cobranca": null,
  "fixo_nome": null,
  "reserva_movimento": null,
  "confianca": 0.95
}
```

</details>

### Por que evitar mudar o "Formato da resposta"

Com o texto padrão, o Gemini e o Claude recebem também um molde técnico (o *schema*), que obriga a resposta a vir no formato certo. O texto dessa caixa só entra em ação se o serviço recusar o molde. Na OpenAI e nos serviços compatíveis, o texto é sempre usado, porque o app não envia o molde a eles.

Quando você muda essa caixa, o app desliga o molde em todos os serviços e passa a confiar só no seu texto. A IA fica mais livre e erra mais o formato. Se precisar mudar mesmo assim, mantenha `{campos}` e `{slugs}` e peça "um único objeto JSON, sem texto antes ou depois".

Mudar as Instruções ou a Entrada não desliga o molde.

### Exemplos de mudanças seguras

No fim das **Instruções**, acrescente regras com os seus costumes, uma por linha:

```text
13. Uber, 99 e InDrive são sempre "transporte", nunca "compras_online".
14. "Padaria do Zé" é "alimentacao".
15. "VR" ou "vale-refeição" é pagamento "outro".
```

Na **Entrada**, dá para avisar a IA sobre erros do reconhecimento de voz:

```text
Frase falada (pode ter erros do reconhecimento de voz): {frase}
```

### Salvar, testar e desfazer

- Toque em **Salvar**, no alto ou no fim da tela. Em Ajustes, o item passa a mostrar "Personalizado".
- Teste falando alguns gastos. Se a IA começar a errar, volte, toque em **Restaurar padrão** na caixa que você mudou e salve de novo.
- Uma caixa vazia, ou igual ao padrão, conta como padrão. Assim, quando uma atualização do app melhorar o prompt, você recebe a melhoria nas caixas que não mudou.
- O prompt vai para o serviço de IA junto com a sua fala. Não escreva nele senhas nem dados que você não mandaria para esse serviço.

Para quem programa: os textos padrão ficam em [`lib/features/assistant/services/expense_prompt.dart`](lib/features/assistant/services/expense_prompt.dart), e a validação da resposta, em [`lib/features/assistant/services/expense_parser.dart`](lib/features/assistant/services/expense_parser.dart). Os detalhes estão em [docs/ARQUITETURA.md](docs/ARQUITETURA.md) §6.

## Arquitetura

Organizado por funcionalidade. Cada feature tem a própria pasta com as camadas MVC (`models/`, `data/`, `services/`, `controllers/`, `views/`), e as dependências passam por contratos (`abstract interface class`) ligados num lugar só, seguindo os princípios SOLID.

```
lib/
├── app/          montagem: dependências, MaterialApp, primeira abertura
├── core/         banco, armazenamento, tema, dinheiro, datas e widgets comuns
└── features/
    ├── assistant/    IA (Gemini, OpenAI, Claude), chave e prompt
    ├── backup/       exportar e importar os dados
    ├── categories/   categorias
    ├── entries/      lançamentos, "Entendi assim" e lançar digitando
    ├── history/      histórico
    ├── home/         tela inicial e gráficos
    ├── investments/  reserva de emergência
    ├── recurrences/  custos fixos e motor de recorrência
    ├── salary/       salário do mês
    ├── settings/     tema e nome
    └── voice/        gravação e transcrição
test/             espelha lib/, testes no estilo AAA (Arrange, Act, Assert)
```

Dinheiro sempre em centavos inteiros, datas em `AAAA-MM-DD`, chave da API só no armazenamento seguro. O código não tem comentários: os nomes dizem a intenção. Mais em [docs/ARQUITETURA.md](docs/ARQUITETURA.md).

## Documentação

- [PRD](docs/PRD.md): requisitos, regras de negócio e critérios de aceite
- [Arquitetura](docs/ARQUITETURA.md): camadas, schema, motor de recorrência e contrato com a IA
- [Setup](docs/SETUP.md): requisitos, permissões, ícones e instalação no celular
- [Mídia kit](docs/midia-kit/GUIA_DE_MARCA.md): cores, tipografia, logo e componentes
- [AGENTS.md](AGENTS.md) e `.agents/rules/`: regras para agentes de código

## Licenças

Fontes Sora, Inter e JetBrains Mono sob a SIL Open Font License (arquivos em `assets/fonts/`).
