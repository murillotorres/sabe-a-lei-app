# Conteúdo cadastrado no banco de leis

Registro do que já foi importado para as tabelas `categorias` / `leis` / `artigos` /
`artigo_dispositivos` (ver `schema.sql`), para consulta rápida antes de importar a
próxima lei — evita reprocessar o que já existe e mostra o padrão a seguir.

## Constituição Federal

- **Categoria:** `constituicao-federal`
- **Lei:** `constituicao-federal-1988` — Constituição da República Federativa do Brasil de 1988
- **Fonte:** https://www.planalto.gov.br/ccivil_03/constituicao/constituicao.htm
- **Seed:** `api/database/seed_constituicao.sql` (schema + dados em um único arquivo, idempotente)

| Parte | Artigos | Observação |
|---|---|---|
| `permanente` | 274 | Preâmbulo + Art. 1º a 250 (inclui artigos com sufixo de letra, ex. 103-A, 149-A) |
| `adct` | 138 | Ato das Disposições Constitucionais Transitórias, Art. 1º a 138 (numeração própria, sem título/capítulo/seção) |

Total: **412 artigos** e **2.919 dispositivos** (parágrafos + incisos + alíneas).

### Como foi gerado

O HTML oficial foi baixado e convertido de ISO-8859-1 para UTF-8, depois processado
por um parser (`BeautifulSoup` + regex) que:

- reconhece Título/Capítulo/Seção/Subseção, `Art.`, `§`/"Parágrafo único", incisos
  (numeral romano) e alíneas (`a)`, `b)`...) para montar a hierarquia;
- **descarta trechos riscados** (`<strike>` ou `text-decoration: line-through`), que no
  site do Planalto marcam redações antigas já substituídas — mantém só o texto vigente;
- anexa a citação da emenda ("Redação dada pela Emenda Constitucional nº X") ao final
  do texto vigente, quando presente;
- marca `revogado = 1` quando o dispositivo começa com "revogado(a)" (ex.: `Art. 12, §4º, II, a) revogada;`).

### Limitações conhecidas

- A detecção de `revogado` é heurística (regex no início do texto); um artigo/dispositivo
  revogado com redação atípica pode não ser marcado.
- Um artigo duplicado (`ADCT Art. 83`, causado por HTML malformado na fonte — uma tag
  `<p>` não fechada corretamente dentro de um `<strike>`) foi detectado e deduplicado
  automaticamente (mantendo a redação mais recente). Se o Planalto atualizar o HTML,
  vale reconferir a lógica de dedupe em `parse_constituicao.py` antes de reprocessar.
- Não inclui as Emendas Constitucionais como documentos à parte, só o texto consolidado.

## Código Civil

- **Categoria:** `codigos` (nova — antes só existia `constituicao-federal`; `INSERT IGNORE`,
  pois é compartilhada com o Código Penal e o CPC e não pode ser apagada — o `DELETE` antigo
  falhava com `#1451` ao importar num banco que já tinha essas leis)
- **Lei:** `codigo-civil-2002` — Código Civil (Lei nº 10.406, de 2002)
- **Fonte:** https://www.planalto.gov.br/ccivil_03/leis/2002/l10406compilada.htm
- **Seed:** `api/database/seed_codigo_civil.sql` (idempotente — apaga e recria só `lei_id = 2`,
  não mexe na Constituição nem na categoria)
- **Parser:** `api/database/parse_codigo_civil.py` (Python 3 + BeautifulSoup)

Total: **2.092 artigos** (2.046 numerados + variações com sufixo de letra, ex.
`1.358-A`...`1.358-U`) e **1.751 dispositivos**. `parte` é sempre `'permanente'` — o
Código Civil não tem uma divisão equivalente ao ADCT da Constituição.

O Código Civil tem uma hierarquia mais profunda que a Constituição (Parte Geral/Especial
→ Livro → Título → Capítulo → Seção → Subseção, contra só Título → Capítulo → Seção →
Subseção). Em vez de alterar o schema pra caber mais níveis, Parte + Livro + Título ficam
concatenados em `titulo_estrutural` (ex.: `'Parte Especial · Livro I · Título I'`);
Capítulo/Seção/Subseção seguem 1:1 como na Constituição. Como esses campos só alimentam o
cabeçalho de agrupamento na listagem (`Artigo.grupoEstrutural` no app), essa opção evita
mexer no backend e no app por causa de uma lei só.

### Como foi gerado

Mesma abordagem da Constituição (baixar o HTML, processar com BeautifulSoup + regex), com
duas diferenças de formato encontradas neste documento:

- **Sem `<strike>`**: este HTML não usa texto riscado — um dispositivo/artigo revogado
  aparece com o próprio texto substituído por `(Revogado[s] pela Lei nº X, de Y)`
  (geralmente dentro de um link). `revogado = 1` quando o texto começa com "revogado(a)(s)".
- **Cabeçalhos sem numeral romano**: `CAPÍTULO ÚNICO`, `TÍTULO ÚNICO` e `Seção Única`
  aparecem em vez de um numeral (só nesta lei) — tratados como caso especial no parser.
- **Faixa de artigos revogados em bloco**: `Art. 1.620. a 1.629. (Revogados pela Lei nº
  12.010, de 2009)` — um único parágrafo no HTML cobrindo 10 artigos; o parser expande em
  uma linha por artigo do intervalo, todas revogadas, pra não perder a numeração.

### Limitações conhecidas

- Mesma heurística de `revogado` da Constituição (regex no início do texto).
- `§ 10`, `§ 11`... não levam "º" (só de 1º a 9º, seguindo a redação original) — mas o
  rótulo é sintetizado pelo parser, não copiado do HTML; se o Planalto usar outra
  convenção em uma faixa diferente, vale reconferir.

## Código Penal

- **Categoria:** `codigos` (mesma do Código Civil — `INSERT IGNORE`, não recria)
- **Lei:** `codigo-penal-1940` — Código Penal (Decreto-Lei nº 2.848, de 1940)
- **Fonte:** https://www.planalto.gov.br/ccivil_03/decreto-lei/del2848compilado.htm
- **Seed:** `api/database/seed_codigo_penal.sql` (idempotente — apaga e recria `lei_id = 3`,
  não mexe nas outras leis)
- **Parser:** `api/database/parse_codigo_penal.py` (Python 3, sem BeautifulSoup — ver abaixo)

Total: **434 artigos** (361 numerados de 1 a 361 + 73 variações com sufixo de letra, ex.
`121-A`/`121-B`, `359-M-A`/`359-M-B`) e **913 dispositivos**. `parte` é sempre `'permanente'`.
Hierarquia: Parte (Geral/Especial) → Título → Capítulo → Seção, sem Livro/Subseção — por
isso `titulo_estrutural` aqui é só `'Parte · Título'` (sem o terceiro nível que o Código
Civil usa para Livro).

### Por que este parser não usa BeautifulSoup

Este HTML (Decreto-Lei de 1940, com 85 anos de emendas usando ferramentas de autoria
diferentes) tem tags não fechadas cruzando limites de `<p>` de um jeito que faz **tanto**
`html.parser` **quanto** `lxml` perderem parágrafos inteiros ao montar a árvore — o texto
existe em `soup.get_text()` do documento inteiro, mas nenhum `<p>` individual o contém (ex.:
o Art. 1º e o Art. 184 simplesmente somem). Em vez de tentar consertar a árvore, o parser
corta o HTML bruto direto nas posições de abertura de `<p ...>` (`re.split` com regex) e
extrai o texto de cada trecho removendo tags por regex — mais grosseiro, mas não depende de
reconstruir uma árvore corretamente a partir de uma marcação inconsistente.

### Outras diferenças de formato encontradas

- **Charset real é Windows-1252, não ISO-8859-1**: o gerador (Microsoft FrontPage 6.0)
  grava bytes como `0x96` (travessão, usado em muitos incisos: "I – texto") que só
  decodificam certo em `cp1252`; em `iso-8859-1` viram caracteres de controle e quebram o
  reconhecimento de inciso.
- **Separador do artigo/parágrafo é traço, não ponto**: "Art. 2º **-** Ninguém..." em vez
  do "Art. 1º Toda pessoa..." do Código Civil.
- **Ordinal (º) de vários §§ antigos vem de `<sup>o</sup>`**: um "o" minúsculo real dentro
  de `<sup>`, não o caractere º — ao virar texto puro sobra um "o" solto (às vezes com
  espaço extra ao redor, por causa da própria extração). O parser aceita `[ºo°]` com
  tolerância de espaço.
- **Ambiguidade traço-sufixo vs. traço-separador**: "Art. 120 **-** A sentença..." (traço
  separando o número da frase, que por acaso começa com a letra maiúscula "A") é
  estruturalmente idêntico a "Art. 121**-A**. Matar..." (sufixo de letra de verdade) até
  você reparar que o sufixo real vem colado no número/ordinal (sem espaço) e o separador,
  não. O parser só reconhece sufixo de letra quando o traço está imediatamente colado —
  isso já pegou um falso "Art. 120-A" e um "§ 3º-A" fantasmas nos testes.
- **Rubricas marginais**: cada crime tem um título curto acima do artigo (ex. "Homicídio
  simples", "Feminicídio") que não é um cabeçalho estrutural (não é Título/Capítulo/Seção)
  nem tem marcação HTML consistente (às vezes negrito, às vezes não) — o parser descarta
  qualquer linha que não bata com nenhum padrão de artigo/parágrafo/inciso/alínea/Pena,
  mesma política que já se aplicava ao texto descritivo dos cabeçalhos estruturais.
- **Linha "Pena – ..."**: não é um dispositivo numerado; o parser anexa esse texto ao
  caput ou ao dispositivo aberto no momento (parágrafo/inciso), em vez de inventar um tipo
  novo no schema.
- **Bloco de artigos revogados comprimidos**: Arts. 187 a 196 (revogados em bloco pela Lei
  de Propriedade Industrial) aparecem com rubrica + "Art. N. (Revogado...)" repetidos dentro
  de um único `<p>` — o parser detecta múltiplas ocorrências de "Art. N. (Revogado...)" na
  mesma linha e emite um artigo por ocorrência.
- **Sufixo de duas letras**: "Art. 359-M-A" e "Art. 359-M-B" (crimes contra o Estado
  Democrático de Direito, incluídos em 2021) — o grupo de sufixo aceita uma segunda letra
  opcional.

### Bug de hierarquia encontrado (e corrigido só aqui)

O cálculo de nível de uma alínea, herdado do parser da Constituição/Código Civil
(`nivel_pai = max(pilha_nivel.keys())`), pendura cada alínea na **alínea anterior** em vez
do inciso/parágrafo pai, porque depois que a primeira alínea é inserida ela também aparece
em `pilha_nivel` no nível em que a próxima alínea seria colocada. Numa lista "a) b) c) d)"
isso gera uma escada (b) filha de a), c) filha de b)...) em vez de irmãs — só não apareceu
antes porque nenhuma lei processada tinha sequências longas de alíneas. Este parser corrige
isso rastreando o nível do último parágrafo/inciso aberto (`nivel_container`) e sempre
pendurando a alínea nele, não no `max(pilha_nivel)`. **Esse bug pode existir também em
`parse_constituicao.py`/`parse_codigo_civil.py` e nos dados já em produção** — não foi
verificado nem corrigido lá (fora do escopo desta lei).

### Limitações conhecidas

- Mesma heurística de `revogado` da Constituição/Código Civil (regex no início do texto).
- Um punhado de provisões `(VETADO)` sem numeração própria (ex. no Título XII, crimes
  contra o Estado Democrático de Direito) são descartadas — não há como representá-las no
  schema atual sem inventar um rótulo, e não têm efeito jurídico mesmo.
- Ao menos um typo real do texto oficial foi encontrado e tolerado no parser: "III perda..."
  (Art. 129, sem o traço que os incisos vizinhos têm) e "A rt. 107" (espaço espúrio dentro
  de "Art.").

## Código de Processo Civil

- **Categoria:** `codigos` (mesma dos outros códigos — `INSERT IGNORE`, não recria)
- **Lei:** `codigo-processo-civil-2015` — Código de Processo Civil (Lei nº 13.105, de 2015)
- **Fonte:** https://www.planalto.gov.br/ccivil_03/_ato2015-2018/2015/lei/l13105.htm
- **Seed:** `api/database/seed_cpc.sql` (idempotente — apaga e recria `lei_id = 4`, não mexe
  nas outras leis)
- **Parser:** `api/database/parse_cpc.py` (Python 3 + BeautifulSoup)

Total: **1.073 artigos** (1.071 numerados de 1 a 1.072 — falta o 945, revogado sem deixar
nem um "(Revogado)" no texto compilado — + 2 variações com sufixo de letra: `699-A`,
`1.035-A`) e **2.843 dispositivos**. Hierarquia igual à do Código Civil: Parte → Livro →
Título → Capítulo → Seção → Subseção, com `titulo_estrutural` = `'Parte · Livro · Título'`.

### Diferenças de formato encontradas

- **Charset Windows-1252** (mesmo motivo do Código Penal — aspas curvas e travessão em
  bytes fora do ISO-8859-1).
- **Redação superada nem sempre usa `<strike>`**: às vezes é só CSS inline
  (`style="text-decoration:line-through"` num `<span>`/`<font>`), sem a tag — o parser
  descompõe os dois casos. Sem isso, o Art. 153 (por exemplo) aparecia duas vezes: a
  redação de 2015 e a redação atual.
- **Citação literal de outra lei dentro de um artigo do próprio CPC**: as "Disposições
  Finais e Transitórias" (Arts. 1.060–1.071) alteram outras leis (Lei de Arbitragem,
  Código Civil, Código Eleitoral, Lei de Registros Públicos...) citando o texto integral
  do artigo alterado, sempre entre aspas curvas (`"..."`). Sem tratamento especial, esse
  texto citado — que tem sua própria numeração de Art./§/inciso — seria lido como um
  artigo novo do CPC, colidindo com um artigo real do CPC de mesmo número (ex.: a citação
  do "Art. 275" do Código Eleitoral dentro do Art. 1.067 do CPC quase virou um "Art. 275"
  fantasma, quando o CPC já tem um Art. 275 de verdade). O parser detecta a abertura
  (linha começando com `"`) e o fechamento (linha contendo `"`) e trata tudo no meio como
  continuação do caput do artigo do CPC que abriu a citação, nunca como dispositivo novo.
- **`(VETADO)` mantém a numeração** (ao contrário do Código Penal, onde alguns vetos
  ficam sem nenhum número): `Art. 1.055. (VETADO).` é só mais um artigo, marcado
  `revogado = 1` pela mesma heurística que já cobre "vetado" além de "revogado".

### Limitações conhecidas

- Mesma heurística de `revogado`/`vetado` das demais leis (regex no início do texto).
- O Art. 945 não existe no banco (revogado no texto compilado sem deixar substituto) —
  não é um bug do parser, é assim que o Planalto publica; ver `parse_stats_cpc.txt` (não
  versionado) para os totais exatos de uma reexecução.

## Código de Processo Penal, Código Tributário Nacional e Código Eleitoral

Três leis importadas com o **motor compartilhado** `parse_planalto.py` (cada uma tem só um
script fino com a configuração: `parse_cpp.py`, `parse_ctn.py`, `parse_codigo_eleitoral.py`).
Uso: baixar o HTML (com `curl` e um User-Agent de navegador — sem ele o Planalto reseta a
conexão), e rodar `python3 parse_x.py [--depurar] > seed_x.sql`. `--depurar` lista no stderr as
linhas que nenhum padrão reconheceu, pra conferir que o parser não está engolindo texto de lei.

| | Código de Processo Penal | Código Tributário Nacional | Código Eleitoral |
|---|---|---|---|
| **Lei** (`lei_id`) | `codigo-processo-penal-1941` (5) | `codigo-tributario-nacional-1966` (6) | `codigo-eleitoral-1965` (7) |
| **Fonte** | `.../decreto-lei/del3689.htm` | `.../leis/l5172compilado.htm` | `.../leis/l4737compilado.htm` |
| **HTML / Seed** | `cpp_raw.html` / `seed_cpp.sql` | `ctn_raw.html` / `seed_ctn.sql` | `ce_raw.html` / `seed_codigo_eleitoral.sql` |
| **Artigos** | 853 (1 a 811 + 42 com sufixo, ex. `3-A`) | 245 (1 a 218 + 27 com sufixo) | 389 (1 a 383 + 6 com sufixo) |
| **Dispositivos** | 1.294 | 567 | 919 |
| **Revogados** | 44 | 23 | 20 |
| **Hierarquia** | Livro › Título › Capítulo › Seção | Livro › Título › Capítulo › Seção | Parte › Título › Capítulo › Seção |
| **`artigos.id`** | 4012–4864 | 4865–5109 | 5110–5498 |
| **`artigo_dispositivos.id`** | 8450–9743 | 9744–10310 | 10311–11229 |

Categoria `codigos` (mesma das demais), `parte = 'permanente'`, `rubrica = NULL` (nenhuma delas
usa a convenção). Os ids encadeiam a partir do fim do CPC (4011 / 8449): reprocessar uma lei
que muda o número de artigos/dispositivos exige recalcular os `*_id_inicial` das seguintes.

### O que o motor faz diferente dos parsers antigos

- **Texto riscado é descartado** (`<strike>` e `text-decoration: line-through`): no Planalto é a
  redação antiga, já substituída. O CPP tem 742 trechos assim. Quando o **rótulo** de um
  dispositivo revogado fica dentro do trecho riscado e só a nota "(Revogado pela Lei…)" sobra
  (Art. 194 do CPP, por exemplo), o rótulo é preservado — sem isso o artigo sumiria da
  numeração. O mesmo vale pra "(Suspensa a execução…)" (Art. 85, § 3º do CTN).
- **Sufixo de letra depois do ordinal** (`Art. 3º-A`): o regex do Código Penal só aceitava antes.
- **Ordinal em `<sup>o</sup>`** vira `º` ("nº 17", não "n o 17").
- **Descrição de cabeçalho em várias linhas**, ignorando notas entre parênteses no meio
  ("(Redação dada pela Lei nº X)"); também aceita a linha de descrição sem `align=center`.
- **Numerais por extenso** nos cabeçalhos (`LIVRO PRIMEIRO` no CTN, `PARTE PRIMEIRA` no CE).
- **Cabeçalhos sem numeral** ("Disposição preliminar", "Disposições finais e transitórias" no
  CTN) viram o próprio `titulo_estrutural` dos artigos — configurável em `Lei.cabecalhos_sem_numeral`.
- **Faixas revogadas** ("Arts. 52 a 58. (Revogados…)", "§§ 4º e 5º (Revogados…)") expandem em
  um artigo/parágrafo por número.
- **Tabelas** (CTN, Arts. 90 e 91): cada linha vira texto do dispositivo aberto, com as
  células separadas por " — " e as linhas por "; ". Só existem duas, ambas históricas.
- **Texto de lei quebrado em outro `<p>`** (começa em minúscula ou é frase completa, ex. a
  fórmula do compromisso do jurado no Art. 472 do CPP) continua o dispositivo aberto em vez de
  ser descartado. A linha "Pena – …" do Código Eleitoral entra pelo mesmo caminho.

### Erros do próprio Planalto tratados

`Il`/`Ill`/`Vl` com "l" minúsculo no lugar de "I" (incisos II, III, VI do CPP); `T ÍTULO`;
`SeçãoI`; `At. 248`, `Ar. 337`, `Ar. 352`, `Ar. 373` (Código Eleitoral); `Art. 21 7.` (o Art.
217 do CTN); `Leinº` (17 notas de emenda); `§. 2º`; `§ 6º B (VETADO)` sem hífen (Art. 135 do CE).

### Limitações conhecidas

- Mesma heurística de `revogado`/`vetado` das demais leis (regex no início do texto).
- Notas órfãs entre parênteses ("(Incluído pela Lei nº X)") que acompanham um dispositivo
  riscado são descartadas — é o caso dos §§ 1º e 2º do Art. 84 do CPP (riscados no Planalto,
  com remissão à ADI 2.797).
  Rótulos soltos sem nível ("Juiz das Garantias", antes do Art. 3º-A do CPP) também.
- O CPP inclui os Arts. 3º-A a 3º-F (juiz das garantias), com as notas "(Vigência)" e "(Vide ADI
  6.298)" no texto, porque o Planalto os publica assim.
- `descricao_estrutural` sai em "sentence-case" (só a primeira letra maiúscula), como nas
  demais leis — nomes próprios em título ("Do tribunal superior") perdem a caixa alta.
- As linhas de tabela do CTN viram texto corrido; não há estrutura de tabela no schema.
- Conferido: numeração sem lacunas nem duplicatas, contagem por nível e amostras de artigos
  contra o HTML de origem. Não foi feita uma revisão artigo a artigo contra o texto oficial.

## Código de Defesa do Consumidor, Código de Trânsito, Código de Processo Penal Militar e Código Penal Militar

Mesmo motor (`parse_planalto.py`), com scripts finos `parse_cdc.py`, `parse_ctb.py`, `parse_cppm.py`,
`parse_cpm.py`. HTML em `cdc_raw.html`, `ctb_raw.html`, `cppm_raw.html`, `cpm_raw.html`; seeds
`seed_cdc.sql`, `seed_ctb.sql`, `seed_cppm.sql`, `seed_cpm.sql`.

| | CDC | CTB | CPPM | CPM |
|---|---|---|---|---|
| **Lei** (`lei_id`) | `codigo-defesa-consumidor-1990` (8) | `codigo-transito-brasileiro-1997` (9) | `codigo-processo-penal-militar-1969` (10) | `codigo-penal-militar-1969` (11) |
| **Fonte** | `.../leis/l8078compilado.htm` | `.../leis/l9503compilado.htm` | `.../decreto-lei/del1002.htm` | `.../decreto-lei/del1001.htm` |
| **Artigos** | 130 (1 a 119 + 11 com sufixo) | 391 (1 a 341 + 50 com sufixo) | 719 (1 a 718 + 1) | 411 (1 a 410 + 1) |
| **Dispositivos** | 342 | 1.273 (inclui 45 `item`) | 1.003 | 640 |
| **Rubricas** | — | — | 702 | 393 |
| **`artigos.id`** | 5499–5628 | 5629–6019 | 6020–6738 | 6739–7149 |
| **`artigo_dispositivos.id`** | 11230–11571 | 11572–12844 | 12845–13847 | 13848–14487 |

Conferido: numeração sem lacunas nem duplicatas nas quatro, e os seeds de CPP/CTN/CE gerados de novo
com o motor alterado saem **idênticos** aos anteriores (sem regressão).

### O que entrou no motor

- **Rubricas** (`Lei.rubricas=True`, só nos militares): a epígrafe antes do artigo vai para
  `artigos.rubrica`, como no Código Penal. Rubrica em `<b>` é reconhecida mesmo terminando em ponto
  ("Incomunicabilidade do indiciado. Prazo."); sem negrito, vale a linha solta sem pontuação final.
- **Cabeçalhos em `<h1>`/`<h2>`** (CPM): além de `<p>`, o corte de parágrafos usa essas tags. Sem isso
  "Pena – …" e o "TÍTULO II" seguinte viravam uma linha só, descartada.
- **Rótulo riscado partido** (CPM): `<strike>Art.</strike> <strike>64. …</strike>` e `A<strike>rt.</strike>`
  — os trechos vizinhos são unidos antes de procurar o rótulo; sem isso os Arts. 21, 64, 65, 78 e 127
  (revogados em 2023) sumiam.
- **Itens** ("1 - bicicleta", "1. 110 km/h", CTB Arts. 61 e 96) viram `tipo = 'item'` sob a alínea aberta.
- **Linhas com nota no fim**: "Infração – gravíssima; (Incluído pela Lei nº X) Produção de efeitos" é
  continuação de texto (antes a nota escondia o ";" e a linha era descartada).
- **Citação de outra lei entre aspas** (CDC Art. 113): até fechar as aspas, tudo é texto do
  dispositivo aberto — os "§ 5º"/"§ 6º" citados não viram parágrafos do CDC.
- Outros erros da fonte: `Art. 7º -A` (espaço antes do sufixo, CTB), `Art. 139-A` e `§ 2º` (Art. 33 do
  CPPM) em parágrafo centralizado, `§ § 1°`, `6§º`, `4º Se o furto…` sem "§", `Seção I - Dos crimes…`
  com descrição continuando na linha seguinte em minúscula, `(Incluído dad` sem fechar parêntese.

### Limitações conhecidas

- **CTB sem os Anexos**: o Anexo I (conceitos e definições) e o Anexo II vêm depois das assinaturas e
  não são artigos — ficaram de fora.
- No CTB, "Infração – …", "Penalidade – …" e "Medida administrativa – …" são anexadas ao texto do
  dispositivo aberto (como o "Pena – …" das leis penais), sem tipo próprio.
- Rubrica de **parágrafo** (CPPM, ex. "Remessa do têrmo de deserção…" antes de um §) é descartada:
  `rubrica` só existe para artigo. Rubricas revogadas (riscadas) também.
- Itens aparecem no app com a bolinha cinza padrão (o tipo `item` não tem cor própria em
  `ArtigoDetailView`).

## Direito do Trabalho: CLT, FGTS, Trabalho Temporário, Estágio, Greve e Trabalho Doméstico

Mesmo motor, scripts `parse_clt.py`, `parse_fgts.py`, `parse_temporario.py`, `parse_estagio.py`,
`parse_greve.py`, `parse_domestico.py` (HTML `<nome>_raw.html`, seed `seed_<nome>.sql`).

| Lei (`lei_id`) | Slug | Artigos | Dispositivos | `artigos.id` | `artigo_dispositivos.id` |
|---|---|---|---|---|---|
| CLT, DL 5.452/1943 (12) | `consolidacao-leis-trabalho-1943` | 1.027 | 2.047 | 7150–8176 | 14488–16534 |
| FGTS, Lei 8.036/1990 (13) | `lei-fgts-1990` | 49 | 313 | 8177–8225 | 16535–16847 |
| Trabalho Temporário, Lei 6.019/1974 (14) | `lei-trabalho-temporario-1974` | 30 | 68 | 8226–8255 | 16848–16915 |
| Estágio, Lei 11.788/2008 (15) | `lei-estagio-2008` | 22 | 57 | 8256–8277 | 16916–16972 |
| Greve, Lei 7.783/1989 (16) | `lei-greve-1989` | 19 | 32 | 8278–8296 | 16973–17004 |
| Trabalho Doméstico, LC 150/2015 (17) | `lei-trabalho-domestico-2015` | 48 | 127 | 8297–8344 | 17005–17131 |

**Categoria nova:** a CLT fica em `codigos`; as outras cinco em `leis` (id 3, "Leis"), criada pelo
próprio seed com `INSERT IGNORE` (`Lei.categoria_id/categoria_slug/categoria_nome`).

Conferido: numeração sem lacunas nem duplicatas nas seis.

### CLT

- **Início e fim**: o HTML abre com o decreto-lei de aprovação (2 artigos e assinaturas de 1943);
  o texto da CLT começa em "CONSOLIDAÇÃO DAS LEIS DO TRABALHO" (`inicio`) e termina antes do "ANEXO"
  (quadro do art. 577, `Lei.fim`), que ficou de fora.
- **Artigos recriados pela âncora** (16): artigos revogados/suprimidos com o texto **inteiro**
  riscado, rótulo incluído (Arts. 18, 28, 30, 88, 287, 375, 387, 686, 691, 692, 695, 698, 703–706).
  `preencher_lacunas()` recria o número quando o HTML tem `name="artN"`, como revogado, com a nota
  "(Revogado/Suprimido pelo …)" que aparece fora do riscado. Só preenche lacunas de até 20 números
  (lacuna maior é erro de leitura, não revogação).
- **Redações sucessivas**: o Planalto lista a versão revogada e depois a atual — MP 955/2020 e MP
  808/2017 caducadas ("Vigência encerrada"), Art. 500 revogado em 1968 e revigorado. Artigo repetido em
  sequência fica com a última; dispositivo repetido em sequência também, se o anterior for revogado.
- Erros da fonte: `Art.. 154` (ponto duplo, ~20 artigos), `Art. 401A.` sem hífen (vira `401-A`),
  itens "1)" sob alínea (Art. 678), sobras de riscado ("º (Vigência encerrada)", ") (Revogado…)",
  "com vigência suspensa pelo Decreto-lei nº 8.987-A, de 1946)") descartadas.

### Efeito colateral nas leis já processadas

Os ajustes acima também valem para CE, CTB e CPM (os seeds foram regerados; CPP, CTN, CDC e CPPM
saíram idênticos): CE −1 dispositivo (inciso VI do Art. 134 revogado e renumerado), CPM −2 (incisos
"(Revogado…) Vigência" seguidos de "(revogado)"), CTB com `II-A` do Art. 10 lido certo (antes era
inciso "II" com texto "A - (revogado)"). As faixas de ids não mudaram (sobram ids livres no fim).

### Limitações

- Artigo recriado pela âncora herda o cabeçalho do artigo anterior; um dispositivo solto dele que
  sobreviveu ao riscado (ex. `b) (Revogado…)` do Art. 387) fica pendurado no artigo anterior (386).
- Os anexos do FGTS (tabelas de alíquota do saque-aniversário) ficaram de fora.
- Estágio e Doméstico alteram outras leis citando-as entre aspas — o texto citado fica no caput do
  artigo que altera, como no CDC.

## Descrição de cabeçalho e rubrica de artigo

Duas colunas novas em `artigos`, adicionadas depois das quatro leis acima já estarem no ar
(reprocessadas nesta mesma leva — ver "Como reaplicar" pra saber o que isso exigiu):

- **`descricao_estrutural`**: o texto por extenso do cabeçalho estrutural mais específico em
  vigor — os campos `titulo_estrutural`/`capitulo_estrutural`/etc. só guardam o rótulo
  ("Título II"), nunca vinham com a descrição ("Do Crime"). Sempre a do nível mais profundo
  ativo (ex.: se o artigo está em Título II → Capítulo I, é a descrição do Capítulo, não a
  do Título). Sentence-case (só a primeira letra maiúscula) mesmo quando a fonte vem em
  CAIXA ALTA, via `normalizar_descricao()`.
- **`rubrica`**: a epígrafe/nome do próprio artigo (ex. "Relação de causalidade" antes do
  Art. 13 do Código Penal). Só o Código Penal usa essa convenção nos quatro parsers atuais —
  Constituição (não reprocessada, ver "Pendente"), Código Civil e CPC sempre gravam `NULL`
  aqui, confirmado rodando os parsers e checando a contagem.

Cada parser reconhece isso de duas formas, dependendo de como o HTML separa rótulo de
descrição:
- **Mesma linha** ("TÍTULO II DO CRIME" ou "CAPÍTULO I Da Personalidade e da Capacidade"):
  o texto depois do rótulo casado pela regex, limpo de citações finais
  (`limpar_citacoes()`).
- **Linha seguinte** (ex. "SUBTÍTULO I" sozinho, com "Da Sociedade Não Personificada" como
  o próximo `<p>` centralizado): um estado `pendente_nivel` guarda qual nível está esperando
  a descrição, resolvido no próximo `<p>` centralizado que não for ele mesmo um cabeçalho
  novo. Os dois formatos coexistem no mesmo documento (Código Civil e Código Penal mudam de
  convenção no meio do texto, entre trechos escritos em épocas diferentes).

Rubrica usa uma heurística mais simples: qualquer linha não reconhecida vira candidata
(`rubrica_pendente`), consumida pelo próximo "Art." novo ou descartada se o que vier a
seguir for outra coisa (parágrafo/inciso/alínea/cabeçalho) — assim uma rubrica nunca vaza
pra um artigo sem relação com ela.

### Achados nesta reexecução (fora da feature em si)

Reprocessar Código Civil e CPC pra adicionar as colunas acima expôs problemas que já
existiam nos dados publicados, não relacionados à feature nova:

- **Código Civil decodificava como ISO-8859-1, devia ser Windows-1252** — mesmo problema já
  documentado no Código Penal (travessão em incisos vira caractere de controle). Corrigido
  aqui também; o Código Civil ganhou **23 dispositivos** que antes ficavam grudados no
  dispositivo anterior por causa disso (1.751 → 1.774).
- **Bug de alínea-vira-neta-da-anterior** (documentado na seção do Código Penal) também
  existia no parser do Código Civil — corrigido na mesma leva.
- **Nível de cabeçalho novo**: o Código Civil usa "SUBTÍTULO I/II..." entre Título e
  Capítulo em alguns Livros (ex. Livro II da Parte Especial, "Do Direito de Empresa") — não
  reconhecido antes, essas linhas viravam continuação de texto de um dispositivo qualquer
  por engano. Agora é um nível reconhecido, dobrado dentro de `titulo_estrutural` (não tem
  coluna própria — ver "Estrutura do schema").

## Pendente (ainda não cadastrado)

- **Estatutos** (ECA, Idoso,
  etc.) — sem cards na Biblioteca por enquanto (os cards "Códigos", "Estatutos" e "Todas as
  Leis" foram removidos da grade a pedido; as telas placeholder ainda existem em
  `CodigoBrasil/Views/Tabs/` mas não são mais navegáveis).
- Categoria `estatutos` ainda não existe na tabela `categorias`.
- **Constituição não tem `descricao_estrutural`/`rubrica` preenchidos** (ficam `NULL` em
  todas as suas 412 linhas) — o parser original (`parse_constituicao.py`) não está neste
  repositório nem versionado em lugar nenhum encontrado, então a Constituição não foi
  reprocessada junto com as outras três leis quando essas colunas foram adicionadas. Pra
  fazer isso, seria preciso escrever um parser novo do zero a partir do HTML da fonte
  (link na seção acima) — o app já trata os dois campos como opcionais, então isso só
  significa que a Constituição não mostra a descrição do cabeçalho nem rubrica na lista/
  detalhe por enquanto, sem quebrar nada.

## Como reaplicar / atualizar

```
mysql -h <host> -u <user> -p < api/database/seed_constituicao.sql
mysql -h <host> -u <user> -p < api/database/seed_codigo_civil.sql
mysql -h <host> -u <user> -p < api/database/seed_codigo_penal.sql
mysql -h <host> -u <user> -p < api/database/seed_cpc.sql
mysql -h <host> -u <user> -p < api/database/seed_cpp.sql
mysql -h <host> -u <user> -p < api/database/seed_ctn.sql
mysql -h <host> -u <user> -p < api/database/seed_codigo_eleitoral.sql
mysql -h <host> -u <user> -p < api/database/seed_cdc.sql
mysql -h <host> -u <user> -p < api/database/seed_ctb.sql
mysql -h <host> -u <user> -p < api/database/seed_cppm.sql
mysql -h <host> -u <user> -p < api/database/seed_cpm.sql
mysql -h <host> -u <user> -p < api/database/seed_clt.sql
mysql -h <host> -u <user> -p < api/database/seed_fgts.sql
mysql -h <host> -u <user> -p < api/database/seed_temporario.sql
mysql -h <host> -u <user> -p < api/database/seed_estagio.sql
mysql -h <host> -u <user> -p < api/database/seed_greve.sql
mysql -h <host> -u <user> -p < api/database/seed_domestico.sql
```

Depois de importar uma lei **nova**, publique a versão offline dela (ver `VERSIONAMENTO.md`):
`php api/bin/publicar-versao.php --todas` (as leis já publicadas respondem "sem mudanças").

Cada script cria as tabelas com `CREATE TABLE IF NOT EXISTS` e, antes de inserir, apaga
apenas as linhas da sua própria lei (`DELETE ... WHERE lei_id = 1` ou `= 2`) — seguro
rodar de novo sem duplicar nem afetar a outra lei. Ao adicionar uma lei nova, os próximos
IDs livres de `artigos`/`artigo_dispositivos` (e o próximo `categoria_id`/`lei_id`) saem de
`SELECT MAX(id) FROM ...` — os scripts atuais usam valores fixos calculados a partir do
estado do banco no momento em que foram gerados (ver `ARTIGO_ID_INICIAL` etc. no topo de
`parse_codigo_civil.py`), então confira que o banco alvo bate com esses números antes de
reaplicar num ambiente com mais leis do que quando o script foi escrito.

**Cuidado ao reprocessar uma lei que já tem outras depois dela na cadeia de IDs**: se o
número de dispositivos gerados mudar (por qualquer motivo — um bug corrigido, um encoding
consertado), o `DISPOSITIVO_ID_INICIAL` calculado pra próxima lei fica desatualizado e as
faixas colidem (`Duplicate entry ... for key 'artigo_dispositivos.PRIMARY'`). Foi o que
aconteceu ao consertar o encoding do Código Civil (ganhou 23 dispositivos, ver seção
acima): o Código Penal e o CPC tiveram seus `DISPOSITIVO_ID_INICIAL` recalculados em
cascata (4671→4694, 5584→5607) e os três scripts precisaram ser reaplicados **nessa
ordem, num banco onde as três leis foram apagadas primeiro** (não dá pra simplesmente
"rodar de novo" cada um isoladamente quando isso acontece, porque o de baixo vai encontrar
as linhas antigas do de cima ainda ocupando os ids que ele quer usar). Antes de reaplicar
depois de mexer num parser no meio da cadeia, confira os totais de "Artigos"/"Dispositivos"
que cada script imprime no stderr contra os comentários `ARTIGO_ID_INICIAL`/
`DISPOSITIVO_ID_INICIAL` dos scripts seguintes.

## Estrutura do schema (resumo)

- `categorias` — slug + nome (ex.: `constituicao-federal`).
- `leis` — pertence a uma categoria; slug + título + fonte.
- `artigos` — um card da listagem: número, `parte` (`permanente`/`adct`), hierarquia
  (título/capítulo/seção/subseção como texto), `descricao_estrutural` (texto do cabeçalho
  mais específico, ex. "Do crime"), `rubrica` (epígrafe do artigo, ex. "Relação de
  causalidade" — só o Código Penal usa), caput, `revogado`, `ordem`.
- `artigo_dispositivos` — um card da tela de detalhe: `tipo`
  (`paragrafo`/`inciso`/`alinea`/`item`), `rotulo` (ex. `§ 1º`, `I`, `a)`), `texto`,
  `nivel` (profundidade), `parent_id` (auto-relacionamento — alínea aponta pro inciso
  pai, inciso pode apontar pro parágrafo pai), `revogado`, `ordem`.
