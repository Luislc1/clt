# PRD — CLT · Controle financeiro por voz

| Item | Valor |
|---|---|
| Produto | CLT (app Flutter, uso pessoal) |
| Versão do documento | 1.1 — dezembro de 2026 |
| Dono | Luis |
| Plataformas | Android e iOS |
| Distribuição | Não será publicado nas lojas. Instalação direta no aparelho do dono. |

---

## 1. Visão geral

O CLT é um app de controle financeiro pessoal em que o usuário **fala o gasto** e o app transforma a fala num lançamento estruturado. Antes de salvar, um card sobe de baixo perguntando se **valor, categoria e data** estão certos, e o usuário confirma com um toque.

### 1.1 Problema
Planilhas e apps comuns exigem digitar vários campos, e o usuário acaba deixando de registrar gastos pequenos. Assinaturas e compras parceladas no cartão ficam "esquecidas" porque se repetem por vários meses sem ninguém lançar.

### 1.2 Objetivo
- Registrar um gasto em menos de 10 segundos, falando.
- Manter assinaturas, contas fixas e parcelas lançadas sozinhas, todo mês.
- Funcionar sem servidor próprio, sem login e com os dados só no aparelho.

### 1.3 Premissas
- Um único usuário por aparelho. **Não há login, conta nem sincronização.**
- Banco de dados **local em SQLite**.
- A IA é escolhida pelo usuário: **Gemini** (padrão), **OpenAI ou compatível** (OpenRouter, Groq, DeepSeek, Ollama…) ou **Claude**, sempre com a **chave de API que o próprio usuário cadastra** no app.
- Arquitetura **MVC** em Flutter.

---

## 2. Escopo

### 2.1 Dentro do MVP
1. Escolha da IA (Gemini, OpenAI ou compatível, Claude) e cadastro, teste, troca e remoção da chave de cada uma. Prompt do agente editável.
2. Lançamento por voz com transcrição em português.
3. Interpretação da fala pela IA, com saída estruturada (JSON).
4. Card de confirmação obrigatório antes de salvar (valor, categoria e data).
5. Categorias padrão, incluindo **Outro** com campo de texto.
6. Compras pela internet (canal "online").
7. Recorrências: **assinaturas**, **contas fixas** e **compras parceladas**, lançadas automaticamente todo mês.
8. Lançamento manual, sem IA.
9. Tela inicial com saldo do mês, entradas, saídas e últimos lançamentos.
10. Histórico do mês, com edição e exclusão.
11. Resumo de gastos por categoria no mês.
12. Tela de custos fixos (assinaturas, contas e parcelas ativas), com cancelamento na tela ou por voz.

### 2.2 Fora do MVP (futuro)
- Exportar e importar backup (CSV/JSON).
- Metas e orçamento por categoria.
- Gráficos de evolução entre meses.
- Leitura de comprovante ou nota fiscal por foto.
- Widget de tela inicial para gravar direto.
- Envio do áudio direto ao Gemini (sem transcrição no aparelho).

---

## 3. Requisitos funcionais

### RF-01 · Chave de API
- Na primeira abertura sem chave salva, o app mostra a tela **Configurar IA**.
- O usuário escolhe o serviço (Gemini, OpenAI ou Claude) e cola a chave. Cada serviço tem o passo a passo de onde gerá-la (aistudio.google.com, platform.openai.com, platform.claude.com).
- Ao salvar, o app **testa a chave** com uma chamada leve à API (listar modelos). Só salva se a resposta for válida.
- A chave fica no armazenamento seguro do sistema (`flutter_secure_storage`). **Nunca vai para o SQLite, para logs ou para mensagens de erro.**
- O usuário pode pular ("Configurar depois"). Sem chave, o lançamento manual funciona e o botão de voz leva à configuração.
- Em Ajustes: ver se há chave (mostrar só os 4 últimos caracteres), trocar, remover e escolher o **modelo** (campo de texto com um valor padrão; veja ARQUITETURA.md §6). Detalhes em RF-14.
- A tela mostra o aviso de privacidade do serviço escolhido (ex.: no plano gratuito do Gemini, o Google pode usar o conteúdo enviado). Só o texto transcrito é enviado, nunca o áudio.

### RF-02 · Lançamento por voz
- Botão de microfone grande na tela inicial. **Segurar para falar, soltar para enviar.** Um toque curto abre a gravação em modo "toque para parar".
- A transcrição usa `speech_to_text` (reconhecimento do próprio sistema), em pt-BR, com texto parcial aparecendo em tempo real.
- Ao soltar, o texto final vai à IA escolhida junto com a data de hoje, a lista de categorias e os custos fixos ativos.
- Enquanto a IA responde, aparece um estado de "Entendendo…" com a transcrição visível.
- Se o usuário não falar nada ou a transcrição vier vazia, o app avisa e não chama a IA.
- O áudio **não é gravado em arquivo nem armazenado**.

### RF-03 · Confirmação obrigatória (card)
Nenhum lançamento feito por voz é salvo sem confirmação. Quando a IA responde, a própria folha de gravação vira um **card** com o título "Os dados estão certos?" e poucos itens:

| Item | Obrigatório | Como corrige |
|---|---|---|
| **Valor** | Sim, > 0 | Toque: vira campo de digitar ali mesmo |
| **Categoria** | Sim | Toque: abre os chips dentro do card |
| **Data** | Sim (padrão: hoje) | Toque: calendário. Mostra "Hoje", "Ontem" ou dd/mm/aaaa |
| **Pagamento** | Padrão: à vista | Só em despesa nova que não é assinatura nem conta fixa. Toque: À vista / Crédito e as vezes (1 a 48). Crédito em 2x ou mais vira parcelado |

- Não há abas nem outros campos. Produto, lugar, canal e recorrência vêm da IA e são salvos como vieram. Sem produto, a descrição salva é o nome da categoria (ou o nome sugerido em "Outro").
- Na voz, o pagamento é **à vista** a menos que a pessoa fale em crédito ("passei no crédito", "em 3x"). Aí a linha mostra "Crédito em 3x de R$ 150,00".
- Se a IA entendeu assinatura ou conta fixa, uma linha abaixo dos itens avisa (ex.: "Assinatura: lançada todo dia 5").
- Item que a IA não conseguiu preencher aparece em ouro ("Toque para informar"), e o botão fica desabilitado até valor, categoria e data estarem válidos.
- A transcrição aparece embaixo do título, em texto menor.
- Botões: **Gravar de novo** e **Sim, lançar**. O X fecha sem salvar.

### RF-04 · Categorias e opção "Outro"
- Categorias padrão de despesa: Alimentação, Mercado, Transporte, Moradia, Contas da casa, Saúde, Educação, Lazer, Compras online, Assinaturas, Vestuário, Pets, Cuidados pessoais, Outro.
- Categorias padrão de receita: Salário, Renda extra, Outra receita.
- Quando a IA **não entende o nicho do gasto**, ela devolve a categoria `outro` com um nome sugerido (`categoria_outro`). O card mostra "Outro · Hobbies", e o nome sugerido fica salvo no lançamento (`custom_category`).
- Categorias personalizadas (`CategoryRepository.createCustom`) continuam suportadas no banco e na lista enviada à IA, mas o card não tem campo de texto para criá-las.

### RF-05 · Compras pela internet
- A IA marca canal **online** quando a fala citar site, app, "pela internet", Mercado Livre, Shopee, Amazon, iFood etc.
- Em compras online, **Lugar** é a loja ou o site.
- O canal não aparece no card; fica como a IA entendeu.

### RF-06 · Recorrências (assinaturas, contas fixas e parcelas)
Como esses gastos ficam no cartão por vários meses, eles viram **custo mensal** e são lançados sozinhos.

| Tipo | Exemplos | Comportamento |
|---|---|---|
| Assinatura | Netflix, Claude, Spotify, YouTube Premium, iCloud, academia | Lança o valor todo mês no dia da cobrança, até ser cancelada |
| Conta fixa | Aluguel, internet, plano de celular, condomínio | Igual à assinatura, com categoria Moradia ou Contas da casa |
| Parcelado | "Comprei um tênis de 600 em 3x" | Lança valor ÷ parcelas por N meses e para sozinho. A descrição mostra "Parcela 2/3" |

- Ao confirmar um lançamento recorrente, o app cria a recorrência e já lança o mês atual, se o dia da cobrança já passou ou é hoje.
- **Motor de recorrência:** sempre que o app abre ou volta do segundo plano, ele lança os meses devidos que ainda não foram lançados (inclusive meses em que o app não foi aberto). Nunca lança o mesmo mês duas vezes.
- Dia de cobrança maior que o último dia do mês usa o último dia (ex.: dia 31 em fevereiro → 28/29).
- Tela **Custos fixos** (aberta pela pílula "Custos fixos" da tela inicial): lista assinaturas, contas fixas (aluguel, água, luz, internet…) e parcelas ativas, o total por mês e o progresso das parcelas. Permite **cancelar** (deixa de lançar a partir do mês seguinte; o histórico fica) e editar valor e dia.
- Assinaturas e contas fixas **ficam ativas até a pessoa cancelar**: na tela ou por voz.
- **Por voz**: "Pago 1.200 de aluguel todo dia 10" adiciona; "Cancelei a Netflix" abre o card **"Cancelar custo fixo?"** já com a Netflix marcada (a IA recebe a lista dos custos fixos ativos para acertar o nome). Se não achar pelo nome, o card mostra a lista para tocar no certo. Nada é cancelado sem o "Sim, cancelar".

### RF-07 · Lançamento manual
- Botão "+" abre o mesmo card, já digitando o valor, com a lista de categorias aberta e data de hoje. Só no manual aparece a escolha **Despesa / Receita**.
- Recorrências (assinatura, conta fixa, parcelado) são criadas pela voz.
- Funciona sem chave e sem internet.

### RF-08 · Tela inicial
- AppBar com a moeda, o seletor de mês (padrão: mês atual), o botão de **tema** (lua no claro, sol no escuro) e Ajustes.
- Cartão de saldo (vidro): saldo do mês, salário do mês (RF-12), outras entradas (se houver) e duas pílulas: **Custos fixos** (total por mês; toque abre a tela de custos fixos) e **Saídas**.
- **Gráfico de gastos por categoria** (RF-10): barras coloridas com o ícone de cada categoria, até 8 barras (7 maiores + "Outras" quando há mais), e o rodapé "Você mais gastou com Alimentação · R$ 712,40 · 38% das saídas". Link "Ver todas" para o gráfico completo.
- Lista dos últimos lançamentos do mês, com ícone da categoria, descrição, lugar, data e valor (saídas em coral, entradas em verde), e link para o histórico completo.
- Botão de voz **vermelho** fixo na parte de baixo (vermelho = gravar, nos dois temas).

### RF-12 · Salário do mês
- O cartão de saldo da tela inicial tem a linha **"Salário de dezembro"**. Tocar abre uma folha para informar ou trocar o valor (e remover).
- O salário vale **só para aquele mês**: quando o mês vira, a linha volta a pedir "Informar salário de janeiro".
- Saldo do mês = salário + outras entradas − saídas − guardado na reserva (RF-13).
- Por voz ("recebi meu salário de 4500") ou no "+" (Receita → Salário), o card avisa "Vira o salário de dezembro e substitui o valor informado antes" e, ao confirmar, define o salário do mês da data.

### RF-13 · Investimentos (reserva de emergência)
- Tela **Investimentos**, aberta pelo cofrinho à esquerda do microfone na tela inicial.
- Mostra o total da **reserva de emergência**, quantos meses dos custos fixos ela cobre e a meta de **6 meses de custos fixos** (barra de progresso). Sem custos fixos, não há meta.
- Botões **Guardar** e **Retirar**, link **Corrigir o total** e o histórico de movimentos (cada um pode ser excluído).
- **Por voz**: "Coloquei 500 na reserva" (guardar), "Tirei 200 da reserva" (retirar), "Minha reserva tem 10 mil" (corrigir o total). Abre o card **"Reserva de emergência"** com Guardar / Retirar / Corrigir, o valor e a data; nada é gravado sem confirmar.
- Guardar **tira do saldo do mês** e retirar devolve (linha "Guardado na reserva" no cartão de saldo). Corrigir o total não mexe no saldo.

### RF-14 · Escolher a IA e editar o prompt do agente
- Em **Ajustes → Inteligência artificial**: Gemini | OpenAI | Claude. Cada serviço guarda a **sua própria chave** e o **seu modelo**; trocar de serviço não apaga as outras chaves. Salvar uma chave testada passa a usar aquele serviço.
- **OpenAI ou compatível**: campo **Endereço da API** (padrão `https://api.openai.com/v1`) para usar OpenRouter, Groq, DeepSeek, Ollama ou qualquer API no formato Chat Completions.
- Modelos padrão: `gemini-3.5-flash-lite`, `gpt-6-luna`, `claude-opus-5-5` (o `claude-haiku-5-5` é mais barato). Vazio volta ao padrão.
- **Prompt do agente**: três textos editáveis, cada um com "Restaurar padrão":
  - **Instruções** (marcadores `{hoje}`, `{dia_semana}`, `{categorias}`, `{custos_fixos}`);
  - **Entrada** (`{frase}`, `{hoje}`), o que vai como mensagem do usuário;
  - **Formato da resposta** (`{campos}`, `{slugs}`). Personalizado, o app deixa de impor o schema e pede só JSON; os nomes dos campos precisam continuar os mesmos.
- Texto vazio ou igual ao padrão = padrão (atualizações do app continuam valendo). A validação RN-10 vale para qualquer prompt.

### RF-09 · Histórico
- Lista completa do mês, agrupada por dia, com filtro por categoria.
- Tocar num lançamento abre o mesmo card, para corrigir valor, categoria e data.
- Excluir pede confirmação. Excluir um lançamento gerado por recorrência não cancela a recorrência, e o mês excluído não é lançado de novo.

### RF-10 · Gráfico de gastos por categoria
- Cartão com uma **arte de fundo** (degradê suave, cunha diagonal e rede de pontos com uma moeda dourada) e **barras verticais coloridas** em ordem decrescente, cada uma com o **ícone da categoria** embaixo (fl_chart). Altura relativa à maior; barra mínima de 3% da maior para não sumir.
- **Cor fixa por categoria** (Alimentação é sempre laranja, Transporte sempre azul…), nunca pela posição, para não mudar de um mês para outro. Outro, categorias criadas e "Outras" ficam em cinza. Quem identifica a categoria é o ícone e o rodapé, não só a cor (13 cores não se distinguem todas para daltônicos).
- Rodapé: "Você mais gastou com **Alimentação**" e "R$ 712,40 · 38% das saídas". Tocar numa barra (ou no ícone) mostra aquela categoria no rodapé e esmaece as outras; tocar de novo volta. Tocar no rodapé abre o histórico filtrado pela categoria mostrada ("Outras" abre o gráfico completo).
- Tela inicial: até 8 barras (7 maiores + "Outras (n)" quando há mais de 8 categorias). Tela "Gastos por categoria": todas as barras e a **lista** com ícone, valor e % de cada categoria.
- Por que barras e não pizza: comparar e ordenar valores próximos é mais exato em barras numa mesma base.

### RF-11 · Sem internet
- Sem internet, o botão de voz mostra "Sem conexão: lance manualmente" e abre o lançamento manual.
- Erros da API (chave inválida, cota estourada, modelo inexistente, timeout) mostram mensagem em português e oferecem tentar de novo ou lançar manualmente, **mantendo a transcrição** já feita.

---

## 4. Regras de negócio

| Código | Regra |
|---|---|
| RN-01 | Valores são guardados em **centavos inteiros** (`amount_cents`). Nunca usar `double` para dinheiro no banco. |
| RN-02 | Datas são guardadas como texto `AAAA-MM-DD`. A IA recebe a data de hoje para resolver "ontem", "sexta passada", "dia 10". |
| RN-03 | Data padrão é hoje. Data futura só é aceita com aviso, e nunca para lançamento não recorrente além de 1 dia. |
| RN-04 | Categoria "Outro" pode ter um nome em `custom_category` (sugerido pela IA). Não é obrigatório. |
| RN-05 | Só valor, categoria e data são obrigatórios. Lugar e produto são opcionais; sem produto, a descrição é o nome da categoria. |
| RN-06 | Parcelado: valor da parcela = valor total ÷ parcelas, arredondado ao centavo. A diferença de arredondamento entra na 1ª parcela. |
| RN-07 | Cada recorrência gera **no máximo um lançamento por mês** (`UNIQUE(recurrence_id, ref_month)`). |
| RN-08 | Recorrência cancelada mantém todos os lançamentos já gerados. |
| RN-09 | Nada vindo da IA é salvo sem confirmação do usuário. |
| RN-10 | A resposta da IA é validada no app. Categoria desconhecida vira `outro`; valor inválido vira vazio e o item é destacado no card. |

---

## 5. Fluxos principais

### 5.1 Gasto simples por voz
1. Usuário segura o microfone e fala: "Almocei no Restaurante da Maria, 32 reais, no Pix".
2. O texto aparece em tempo real. Usuário solta.
3. App envia o texto à IA escolhida → recebe JSON.
4. Sobe o card "Os dados estão certos?": −R$ 32,00 · Alimentação · Hoje.
5. Usuário toca Sim, lançar → lançamento salvo → volta à tela inicial com o saldo atualizado e um aviso "Lançado".

### 5.2 Assinatura
1. "Assinei o Claude, 110 reais por mês, cobra todo dia 5 no cartão".
2. Card: −R$ 110,00 · Assinaturas · Hoje, com a linha "Assinatura: lançada todo dia 5".
3. Sim, lançar → cria recorrência → lança o mês atual (se hoje ≥ dia 5) → próximos meses entram sozinhos.

### 5.3 Parcelado
1. "Comprei um fone na Amazon, 450 reais em 3 vezes".
2. Card: Valor total −R$ 450,00 · Compras online · Hoje, com a linha "Parcelado: 3x de R$ 150,00, uma por mês".
3. Sim, lançar → 3 lançamentos ao longo de 3 meses ("Fone (1/3)", "(2/3)", "(3/3)").

### 5.4 Categoria não reconhecida
1. "Paguei 80 reais na aula de cerâmica".
2. A IA devolve `outro` com a sugestão "Hobbies". O card mostra "Outro · Hobbies".
3. Usuário confirma (ou toca em Categoria e escolhe outra).

---

## 6. Requisitos não funcionais

| Código | Requisito |
|---|---|
| RNF-01 | Offline-first: todo dado fica em SQLite local. Só a interpretação por IA usa internet. |
| RNF-02 | Sem backend próprio, sem Firebase, sem login. |
| RNF-03 | Chaves da API só no armazenamento seguro (uma por serviço). Nunca em log, analytics, crash report ou mensagem de erro. |
| RNF-04 | Tempo entre soltar o botão e ver a confirmação: alvo < 3 s em 4G. Timeout da IA: 20 s. |
| RNF-05 | Interface em pt-BR, moeda em BRL (R$ 1.234,56), datas dd/MM/aaaa. |
| RNF-06 | Acessibilidade: alvos de toque ≥ 44 px, contraste ≥ 4,5:1, rótulos em botões só com ícone. |
| RNF-07 | Tema **claro (branco) por padrão** e tema **escuro** (verde-noite), seguindo o mídia kit. O usuário troca pelo botão de sol/lua na AppBar da tela inicial, e a escolha fica salva no aparelho. |
| RNF-08 | Migrações de banco versionadas (`onUpgrade`), sem perder dados. |
| RNF-09 | Código testável: regras de dinheiro, datas e recorrência em funções puras com testes unitários. |

---

## 7. Critérios de aceite (resumo)

- [ ] Sem chave salva, a primeira tela é Configurar IA. Chave inválida não é salva e mostra erro claro.
- [ ] Segurar o microfone transcreve em pt-BR em tempo real. Soltar mostra o card de confirmação em até ~3 s.
- [ ] O card mostra valor, categoria, data e pagamento (à vista por padrão). "Sim, lançar" fica desabilitado só enquanto faltar valor, categoria ou data.
- [ ] "Comprei um tênis de 600 no crédito em 3x" mostra "Crédito em 3x de R$ 200,00".
- [ ] "Netflix 55,90 todo mês dia 12" cria uma assinatura. Ao abrir o app no mês seguinte, depois do dia 12, o lançamento aparece sozinho, uma única vez.
- [ ] "Tênis 600 em 3x" gera exatamente 3 lançamentos, um por mês, com soma igual a R$ 600,00.
- [ ] Cancelar uma assinatura para os lançamentos futuros e mantém os antigos.
- [ ] "Coloquei 500 na reserva" abre o card da reserva; ao confirmar, a reserva sobe R$ 500 e o saldo do mês cai R$ 500.
- [ ] Falar "cancelei a Netflix" abre "Cancelar custo fixo?" com a Netflix marcada; "Sim, cancelar" tira ela de Custos fixos.
- [ ] Sem internet, o lançamento manual funciona e o botão de voz explica o motivo de não funcionar.
- [ ] A chave não aparece em nenhum log (`flutter logs`) nem no banco SQLite.
- [ ] Com uma chave da OpenAI ou do Claude salva em Ajustes, "almocei 32 no pix" abre o mesmo card que com o Gemini.
- [ ] Mudar a Entrada do prompt para `Frase: {frase}` e salvar continua lançando; "Restaurar padrão" volta ao texto original.

---

## 8. Exemplos para testar a IA

| Fala | Saída esperada (resumo) |
|---|---|
| "Gastei 45 no posto ontem" | despesa · 45,00 · Combustível · Posto · ontem · transporte · presencial |
| "Mercado Pague Menos, 182 e 30 no débito" | despesa · 182,30 · Compras do mercado · Pague Menos · hoje · mercado · débito |
| "Pedi um lanche no iFood, 38,90" | despesa · 38,90 · Lanche · iFood · alimentacao · online |
| "Assinei o Spotify, 21,90 por mês" | assinatura · assinaturas · online · dia = hoje |
| "Comprei uma cadeira na Shopee, 300 em 5 vezes" | parcelado · 5x · compras_online · Shopee · online |
| "Recebi 4500 de salário" | receita · 4500,00 · Salário · salario |
| "Coloquei 500 na reserva" | acao = reserva · reserva_movimento = guardar · 500,00 |
| "Cancelei a Netflix" | acao = cancelar_fixo · fixo_nome = "Netflix" |
| "Paguei 80 na aula de cerâmica" | despesa · 80,00 · Aula de cerâmica · outro · categoria_outro sugerida: "Hobbies" |

---

## 9. Riscos

| Risco | Mitigação |
|---|---|
| Reconhecimento de voz erra números ("cento e oitenta e dois e trinta") | A IA recebe o texto bruto e normaliza. A confirmação é obrigatória. |
| Cota ou créditos da IA acabam | Mensagem clara (com onde adicionar créditos), lançamento manual como alternativa, outro serviço em Ajustes. |
| Créditos pré-pagos da conta paga acabam (HTTP 402): todas as chaves da conta param | Mensagem em português com o caminho: adicionar créditos ou usar chave de um projeto sem cobrança (plano gratuito). O teste da chave já acusa ao salvar. |
| Nome de modelo descontinuado | Modelo editável em Ajustes. Erro 404 mostra "Modelo indisponível, troque em Ajustes". |
| Perda do aparelho apaga os dados | Backup/exportação planejado para a v1.1. |

---

## 10. Identidade

- Nome: **CLT**.
- Ícone: **moeda amarela com cifrão sobre fundo verde** (`assets/brand/app_icon.png`).
- Detalhes em `docs/midia-kit/GUIA_DE_MARCA.md`.
