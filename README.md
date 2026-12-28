# ClaRa: o R escrito com clareza

## Carregar os dados de estudo

O catálogo consolidado reúne **57 conjuntos**: 49 internos, sete do FSAdata
e um do MASS. D61 é `anchova_norte_california` (desembarques mensais);
D62 é `larvas_peixes_captura` (contagens e esforço em armadilhas).
São conjuntos distintos, com registros próprios.

```r
library(clara)
bagres <- carregar_dados("bagre_racao_isoproteica")
catalogo_dados[, c("codigo", "nome", "fonte_dados")]
```

Na versão 0.15.0, oito conjuntos do FSAdata e os caranguejos de MASS são lidos
do pacote de origem e traduzidos na hora. Instale o fornecedor uma vez, se
necessário, e carregue o conjunto pelo nome da ClaRa:

```r
install.packages("FSAdata")
snapper <- carregar_dados("snapper_hg")
caranguejos <- carregar_dados("crabs_morfometria")
```

Para esses nove conjuntos, use `carregar_dados()` em vez de `data()` ou
`clara::nome`. Os nomes e os códigos D permanecem, assim como suas páginas de
ajuda. As observações continuam sob a licença do fornecedor. Os outros
conjuntos seguem disponíveis na ClaRa e também podem ser lidos pela nova função.


A ClaRa é um jeito de escrever R pensado para quem está começando na
Estatística Aplicada à Pesca e Aquicultura. Cada função responde a uma
pergunta da pesquisa, em português. Por trás dela roda R comum, no estilo do
tidyverse, e esse código aparece quando você pede.

```r
library(clara)

resultado <- peixes |>
  comparar_medias(resposta        = peso_g,
                  grupos          = racao,
                  rotulo_resposta = "Peso (g)",
                  rotulo_grupos   = "Ração")

resultado                                  # um pequeno relatório no console
resultado |> medir_efeito()                # a diferença é grande ou pequena?
resultado |> grafico_medias()              # a comparação numa figura
resultado |> grafico_qq()                  # os resíduos, num gráfico Q-Q
textos <- resultado |> escrever_resultados()   # frases para o relatório
resultado |> exibir_teste()                # a tabela do teste, para o Word
resultado |> exibir_resumo(nota = textos$nota_tabela)   # médias e letras

ajuda()                                    # a lista de funções
ajuda(comparar_medias)                     # o que uma função faz e como usá-la
```

## Instalar

A ClaRa é um pacote R. Enquanto não chega ao CRAN, instale do GitHub:

```r
install.packages("remotes")
remotes::install_github("cluberufpa/ClaRa")
```

## Como a ClaRa se organiza

**Cada pergunta da pesquisa tem a sua análise e os seus gráficos, com um
nome para cada figura. Quatro verbos servem para qualquer análise: medir o
efeito, escrever os resultados e olhar os resíduos em dois gráficos.** Você não precisa saber o nome do teste: a ClaRa
escolhe o teste certo para a pergunta e diz no relatório qual usou.

| Pergunta da pesquisa | Análise | Gráfico | Testes por trás | Situação |
|---|---|---|---|---|
| Como são os meus dados, antes de qualquer teste? | `descrever_variaveis()` | `grafico_boxplot()`, `grafico_proporcoes()` | nenhum: média e desvio padrão, mediana e quartis ou frequências (de categorias ou em classes), no conjunto ou por até dois grupos; a medida é escrita na chamada | pronta |
| A média difere entre os grupos? | `comparar_medias()` | `grafico_medias()`, `grafico_boxplot()`, `grafico_pares()` | teste t de Welch ou de Student (2 grupos); ANOVA clássica com Tukey ou ANOVA de Welch com Games-Howell (3 ou mais); com `blocos` (DBC) ou `linhas` e `colunas` (DQL), ANOVA com o controle local e Tukey | pronta |
| A média difere de um valor de referência? | `comparar_medias(referencia = )` | `grafico_medias()` | teste t de uma amostra, com Shapiro-Wilk na resposta | pronta |
| A média mudou entre duas medidas do mesmo indivíduo? | `comparar_medias(antes = , depois = )` | `grafico_medias()` | teste t pareado, sobre a diferença de cada par, com Shapiro-Wilk nas diferenças | pronta |
| A média muda entre três ou mais medidas do mesmo indivíduo? | `comparar_medias(individuo = )` | `grafico_medias()`, `grafico_pares()` | ANOVA de medidas repetidas, com Mauchly e a correção de Greenhouse-Geisser (`esfericidade = FALSE`), e t pareado com Bonferroni | pronta |
| A média difere entre os grupos, com várias subamostras em cada tanque, rio ou praia? | `comparar_medias(unidade = )` | `grafico_medias()`, `grafico_boxplot()` | ANOVA das médias por unidade, com Tukey; ao lado, o modelo misto, a correlação intraclasse e o erro da pseudorreplicação | pronta |
| Com a covariável no mesmo valor, a média difere entre os grupos? | `comparar_medias(covariavel = )` | `grafico_retas_paralelas()` | ANCOVA (Tipo II), com o paralelismo das retas nos pressupostos e Tukey sobre as médias ajustadas (emmeans) | pronta |
| O efeito de um fator depende do nível do outro? | `comparar_fatores()` | `grafico_interacao()` | ANOVA fatorial com dois fatores (Tipo II), Tukey pelo emmeans: desdobramento com interação, efeitos principais sem ela; com `blocos`, o fatorial em blocos casualizados | pronta |
| E se um fator foi aplicado ao tanque inteiro, e o outro, às partes dele? | `comparar_fatores(parcela = )` | `grafico_interacao()` | parcelas subdivididas: ANOVA com dois erros (entre parcelas e entre subparcelas) e Tukey com o erro certo; ao lado, o modelo misto e o engano do erro único; com e sem `blocos` | pronta |
| A variação difere entre dois grupos? | `comparar_variancias(grupos = )` | `grafico_boxplot()` | teste F para duas variâncias (dados normais) ou Levene centrado na mediana com o intervalo de Bonett (`normalidade = FALSE`), com a razão dos desvios padrão e o CV | pronta |
| A variação difere de um valor de referência? | `comparar_variancias(dp_referencia = )` | `grafico_boxplot()` | qui-quadrado para uma variância (dados normais) ou o método de Bonett (`normalidade = FALSE`), com o intervalo do desvio padrão | pronta |
| A mediana difere entre os grupos? | `comparar_medianas()` | `grafico_medianas()`, `grafico_boxplot()` | Mann-Whitney (2 grupos); Kruskal-Wallis com Dunn (3 ou mais) | pronta |
| Os valores mudaram entre duas medidas do mesmo indivíduo, sem supor normalidade? | `comparar_medianas(antes = , depois = )` | `grafico_medianas()` | Wilcoxon pareado (postos sinalizados), sobre a diferença de cada par, com a assimetria das diferenças | pronta |
| Três ou mais medidas do mesmo indivíduo (ou bloco) diferem, sem supor normalidade? | `comparar_medianas(individuo = )` | `grafico_medianas()` | Friedman, com Dunn sobre os postos médios e o W de Kendall | pronta |
| Uma variável acompanha a outra? | `relacionar_variaveis()` | `grafico_reta()` | regressão linear simples, com Shapiro-Wilk e Breusch-Pagan nos resíduos (Durbin-Watson, se a ordem das linhas for a da coleta) | pronta |
| O que acompanha a resposta, com vários preditores juntos? | `modelar_resposta(preditores = c(...))` | `grafico_dispersao()` | regressão linear múltipla, com preditores numéricos e de categorias: teste F de cada um com os outros, R² parcial, VIF, p robusto (HC3) e o modelo sem a linha de maior Cook | pronta |
| Como a resposta muda com a dose (densidade, temperatura) que o pesquisador sorteou? | `modelar_doses(doses = , grau = )` | `grafico_dispersao()` | polinômios ortogonais, em DIC ou DBC: ANOVA com o efeito das doses dividido em linear, quadrático e cúbico, falta de ajuste e a dose de máxima ou de mínima, com o intervalo de Fieller | pronta |
| Num acompanhamento, a resposta aumenta ou diminui com os anos, descontada a época do ano? | `modelar_tendencia(data = , mudanca = )` | `grafico_dispersao()` | tendência linear com mês do ano e autocorrelação entre coletas vizinhas (gls, AR(1)): mudança por ano com intervalo, na unidade ou em %, com um ou vários pontos; meses faltando não são preenchidos | pronta |
| Que combinação de dois preditores acompanha a maior, ou a menor, resposta? | `modelar_superficie(preditores = c(a, b))` | `grafico_contornos()` | superfície de resposta: os dois preditores, os quadrados e a interação; teste F da curva, ponto de máximo, de mínimo ou sela, com a região de confiança, e falta de ajuste, quando há repetições | pronta |
| A contagem (larvas, parasitos, espécies) muda com o grupo ou o preditor? | `relacionar_variaveis(familia = )` | `grafico_medias()`, `grafico_dispersao()` | regressão de Poisson ou binomial negativa, com esforço (`esforco = `), razão de taxas e a conferência da dispersão e dos zeros | pronta |
| A relação muda de um grupo para outro? | `relacionar_variaveis(grupos = )` | `grafico_reta()` | uma reta por grupo: teste F das inclinações (interação) e, se elas não diferem, das alturas; inclinações com IC e Tukey (emmeans) | pronta |
| Duas variáveis andam juntas, sem dizer qual explica qual? | `correlacionar(variavel_x = , variavel_y = , metodo = )` | `grafico_dispersao()` | correlação de Pearson (linha reta) ou de Spearman (postos), escrita na chamada, com o intervalo de Fisher e os dois coeficientes lado a lado | pronta |
| Que curva descreve a relação? | `modelar_curva()` | `grafico_dispersao()` | potência (peso e comprimento, com o b comparado a 3) e Von Bertalanffy (comprimento e idade: Linf, k e t0), exponencial, logarítmica, polinomial (`grau = 2` ou `3`) e logística, escrita na chamada | pronta |
| Que observações se parecem, e que variáveis as separam? | `explorar_semelhancas(metodo = "pca")` | `grafico_dispersao()`, `grafico_proporcoes()` | análise de componentes principais, com ou sem padronizar, com a análise paralela e as conferências antes de ler o mapa | pronta |
| Que observações formam grupos? | `formar_grupos(metodo = "hierarquico")` | `grafico_dendrograma()`, `grafico_dispersao()` | agrupamento hierárquico (Ward, média ou completa), com a silhueta comparada à de uma nuvem sem grupos e, se houver, a comparação com um grupo conhecido | pronta |
| Como dividir muitas observações em grupos? | `formar_grupos(metodo = "kmeans")` | `grafico_dispersao()`, com os centros | agrupamento por k-means, o melhor de 50 começos, com a mesma régua da silhueta e a comparação com o hierárquico | pronta |
| Que observações se parecem, pela distância que eu escolher? | `explorar_semelhancas(metodo = "pcoa")` ou `"nmds"` | `grafico_dispersao()`, `grafico_residuos()` | PCoA ou NMDS, com a distância de Bray-Curtis, Jaccard, euclidiana ou de Manhattan, o stress e a comparação dos dois mapas | pronta |
| Os grupos diferem em várias variáveis juntas? | `comparar_perfis(variaveis = )` | `grafico_dispersao()`, `grafico_boxplot()` | PERMANOVA, com o teste da dispersão, os pares e as subamostras (`unidade = `) | pronta |
| A chance de um evento muda com o preditor? | `prever_ocorrencia()` | `grafico_probabilidade()` | regressão logística binária, com a razão de chances, a AUC, o L50 (método delta), Hosmer-Lemeshow e Box-Tidwell | pronta |
| A proporção difere entre os grupos? | `comparar_proporcoes()` | `grafico_proporcoes()` | qui-quadrado de independência, exato de Fisher (Fisher-Freeman-Halton) ou p por Monte Carlo, escrito na chamada; regra de Cochran, resíduos ajustados e proporções com IC exato; com dois grupos e um evento, a diferença entre as duas proporções | pronta |
| A proporção difere de um valor esperado? | `comparar_proporcoes(referencia = )` | `grafico_proporcoes()` | binomial exato de uma proporção (`referencia = 0.5`, com o evento); aderência (`referencia = c("Fêmea" = 1, "Macho" = 1)`), por qui-quadrado, exato ou Monte Carlo | pronta |
| A proporção mudou entre duas medidas do mesmo indivíduo? | `comparar_proporcoes(antes = , depois = )` | `grafico_proporcoes()` | McNemar, por qui-quadrado ou exato, com a diferença entre as duas proporções e o seu intervalo | pronta |

| Para qualquer análise | O que faz |
|---|---|
| `medir_efeito()` | diz se o efeito é grande ou pequeno (η², ω², d de Cohen, ε² dos postos, r e R², razão de chances e AUC...) |
| `escrever_resultados()` | escreve as frases do relatório, que mudam junto com os dados |
| `exibir_teste()` | a tabela do teste (ANOVA, t, Kruskal-Wallis, coeficientes da reta...), pronta para o Word |
| `exibir_resumo()` | a tabela por grupo, com a letra das comparações sobrescrita e a nota de rodapé (na regressão, o ajuste do modelo; na logística, o L50) |
| `grafico_residuos()` | resíduos contra ajustados: variâncias parecidas e, na regressão, sem curva (médias e regressão); na logística, os resíduos agrupados |
| `grafico_qq()` | gráfico Q-Q: os resíduos são compatíveis com a normal? (médias e regressão) |
| `salvar_tabelas()` | grava cada tabela em CSV que o Excel em português abre |
| `salvar_figuras()` | grava cada gráfico em PNG, com medidas em centímetros |
| `registrar_ambiente()` | grava as versões da ClaRa, do R e dos pacotes, no fim do roteiro |
| `ajuda()` | lista as funções ou explica uma delas |

| Formatar e exibir | O que faz |
|---|---|
| `formatar_numero()` | escreve números com vírgula decimal: `86,25` |
| `formatar_p()` | escreve o p como no artigo: `0,032`, `< 0,001` ou `p = 0,032` |
| `exibir_tabela()` | qualquer tabela no tema Ocean (Word) ou cinza (Viewer) |

Uma análise nova não cria funções novas em "Para qualquer análise": ela só
ensina a `medir_efeito()`, a `escrever_resultados()`, a `exibir_teste()`,
a `exibir_resumo()`, a `grafico_residuos()` e a `grafico_qq()` a falar dela. Por isso a
lista de funções continua curta, mesmo com muitas análises.

## A gramática da ClaRa

A ClaRa tem poucas classes de palavras, e elas se combinam sempre do mesmo
jeito. Quem aprende a frase de uma análise já sabe escrever a das outras.

| Classe | O que é | Exemplos |
|---|---|---|
| **Substantivos** | o que existe no roteiro: a base de dados e o resultado de uma análise | `bagres`, `resultado`, `textos` |
| **Verbos de pergunta** | fazem a análise; recebem a base e devolvem um resultado | `comparar_medias()`, `comparar_medianas()` |
| **Verbos sobre o resultado** | recebem o resultado e devolvem uma tabela, uma figura ou frases | `medir_efeito()`, `grafico_...()`, `escrever_resultados()` |
| **Modificadores** | os argumentos: dizem o papel de cada coluna e as escolhas da análise | `resposta`, `grupos`, `rotulo_resposta`, `variancias_iguais` |

Três regras ligam as palavras:

1. **Toda frase começa por um substantivo e segue pelo pipe** (`|>`): a base
   entra num verbo de pergunta; o resultado entra num verbo sobre o
   resultado.
2. **O resultado lembra a análise.** O que você disse na pergunta (as
   colunas, os rótulos, a confiança, o teste escolhido) fica guardado nele.
   Por isso as frases seguintes são curtas: `resultado |> grafico_medias()`
   já sabe que o eixo se chama "Peso (g)".
3. **O mesmo verbo serve a qualquer análise.** `medir_efeito()` devolve η²
   depois de uma ANOVA, d de Cohen depois de um teste t e ε² depois de um
   Kruskal-Wallis. O verbo pergunta ao resultado qual análise foi feita.

Um modificador muda a análise sem mudar a pergunta (`variancias_iguais =
TRUE` troca o Welch pelo Student no teste t; `variancias_iguais = FALSE`
troca a ANOVA clássica pela de Welch). Uma pergunta nova pede um verbo novo
(medianas não são médias). Cada figura tem o seu nome: nenhum modificador
troca uma figura por outra.

Escreva um modificador por linha, com os `=` alinhados. O roteiro fica mais
longo, mas cada escolha aparece numa linha própria e se lê sem esforço.
Quando a escolha importa para a conclusão, escreva-a mesmo que seja o
padrão (`variancias_iguais = FALSE`): assim o roteiro registra a decisão.

Quando é preciso programar (ler arquivos, preparar a base), o roteiro volta
ao R comum, com dplyr. A ClaRa cuida das análises, não substitui o R. Para
guardar cópias, `salvar_tabelas()` e `salvar_figuras()` dispensam o `for`:
o nome antes do `=` vira o nome do arquivo (`anova = resultado$anova` grava
`anova.csv`).

## Ver o R por trás

Toda função aceita `mostrar_codigo = TRUE`. Ela imprime o código R que vai
rodar, com os nomes das suas colunas, e depois o executa. O código mostrado é
exatamente o código que rodou, e mostra só a análise que você fez. Dá para
copiar, colar e rodar sem a ClaRa.

## Pastas

```
R/clara.R         a página do pacote e o mapa dos arquivos
R/clara_*.R       um arquivo por pergunta (clara_medias.R, clara_medianas.R),
                  o que serve a qualquer análise e o motor
man/              as páginas de ajuda, geradas pelo roxygen2 (não editar)
tests/testthat/   os testes: cada situação dos dados de treino e a conferência
                  de que a receita mostrada dá o mesmo resultado
exemplos/         um roteiro por análise; as figuras que ele gera ficam em figuras/
dados_treino/     dados reais e sintéticos para testar e estudar as funções
docs/             histórico e ideias
```

Para rodar um exemplo, com a ClaRa instalada, a partir da raiz do projeto:

```
Rscript exemplos/anova_um_fator.R
```

Pacotes do CRAN: dplyr, ggplot2, broom, car, multcompView, effectsize, rlang,
stringr, pwr e withr.

## Licença

MIT. Copyright (c) 2026 clubeR e Evaldo Martins da Silva.
