# =============================================================================
#  ClaRa: comparar médias
# =============================================================================
#
#  Tudo da pergunta "a média da resposta difere entre os grupos?": a análise
#  (comparar_medias()), os três gráficos dela, as receitas que as funções
#  para qualquer análise usam com as médias e o relatório no console.
# =============================================================================


# Comparar médias --------------------------------------------------------------
#
# Pergunta: a média da resposta difere entre os grupos?
# comparar_medias() faz a análise; três gráficos a mostram, cada um com o
# seu nome: grafico_medias() (a figura principal), grafico_boxplot() (a
# exploração) e grafico_pares() (a diferença de cada par).
# A ClaRa escolhe o teste: teste t (de Welch ou de Student) com dois grupos,
# ANOVA (clássica ou de Welch) com três ou mais.

# comparar_medias() ------------------------------------------------------------
#' A média da resposta difere entre os grupos?
#'
#' A ClaRa escolhe o teste pelo número de grupos com dados:
#'
#' - **dois grupos**: teste t: de Welch (padrão, não supõe variâncias iguais) ou de Student (com variancias_iguais = TRUE);
#' - **três ou mais**: ANOVA de um fator: clássica, com Tukey (padrão), ou de Welch, com Games-Howell (com variancias_iguais = FALSE).
#'
#' Em qualquer caso, faz a análise na ordem em que a estudamos: resumo dos grupos, teste, pressupostos e letras.
#'
#' Num experimento com controle local, os grupos são os tratamentos, e o argumento diz o delineamento:
#'
#' - **blocos** (delineamento em blocos casualizados, DBC): cada bloco recebe todos os tratamentos, e o bloco entra no modelo antes deles;
#' - **linhas** e **colunas** (delineamento em quadrado latino, DQL): cada tratamento aparece uma vez em cada linha e em cada coluna.
#'
#' Com eles, a análise é sempre a ANOVA clássica com Tukey, mesmo com dois tratamentos, e os pressupostos ganham o teste de não aditividade de Tukey. Sem eles, os dados vêm de um delineamento inteiramente casualizado (DIC).
#'
#' Com uma **covariavel** (uma medida que também afeta a resposta, como o peso inicial ou o esforço de pesca), a análise é a ANCOVA: os grupos são comparados com a covariável no mesmo valor para todos. O modelo é uma reta por grupo, todas com a mesma inclinação; as médias comparadas são as ajustadas (na média geral da covariável), pelo teste de Tukey, e os pressupostos ganham o paralelismo das retas. A figura principal é grafico_retas_paralelas().
#'
#' Com **individuo**, os grupos são condições ou ocasiões em que se mediu o mesmo indivíduo, três ou mais: é a ANOVA de medidas repetidas. A conta do F é a do DBC, com o indivíduo no lugar do bloco, mas as medidas saem da mesma unidade, e isso pede três cuidados a mais: a esfericidade (teste de Mauchly), a correção de Greenhouse-Geisser quando ela falha (esfericidade = FALSE, o padrão) e pares comparados pelo teste t pareado com ajuste de Bonferroni, em que cada par usa as suas próprias diferenças. Quem não tem todas as medidas sai da análise.
#'
#' Com **unidade**, cada unidade independente (tanque, rio, praia) está num grupo só e foi medida em várias subamostras (peixes, amostras). O tratamento foi dado ao tanque, e não ao peixe: a réplica é o tanque, e contar cada peixe como réplica é o erro da pseudorreplicação. O teste é a ANOVA das médias por unidade, com Tukey, em que cada unidade vale um voto; o modelo misto, com a unidade como efeito aleatório, confere a conclusão ao lado. Não confunda com blocos e com individuo: lá, a mesma unidade passa por todos os grupos.
#'
#' Com **variaveis** no lugar de resposta, os grupos são comparados por várias medidas juntas (as do corpo, os ácidos graxos, a abundância de cada espécie): é a PERMANOVA. A conta usa as distâncias entre as observações, e o p sai de permutações, que sorteiam de novo os grupos. O teste reage à posição dos grupos e também ao espalhamento deles; por isso a dispersão é testada junto, e `$conclusao` lê as duas respostas. Só se pode sortear o que é independente: com subamostras, escreva unidade, e cada unidade entra com a sua média. Com poucas observações há poucos sorteios, e o p não desce: `$pares$p_minimo` diz até onde. A figura principal é o mapa, [grafico_dispersao()]; a do espalhamento, [grafico_boxplot()].
#'
#' Sem grupos, comparar_medias() responde a duas outras perguntas:
#'
#' - com **referencia**: a média da resposta difere de um valor de referência (uma norma, um valor da literatura, a meta da produção)? É o teste t de uma amostra;
#' - com **antes** e **depois**: a média mudou entre duas medidas do mesmo indivíduo (antes e depois de um tratamento, ou dois métodos aplicados ao mesmo peixe)? É o teste t pareado, sobre a diferença de cada par (depois menos antes).
#'
#' Nos dois, o pressuposto é a normalidade (das observações, numa amostra; das diferenças, nos pares), e grafico_medias() desenha a figura principal, sem letras.
#'
#' @param dados a tabela, com uma linha por observação (no pareado, uma linha por indivíduo, com as duas medidas)
#' @param resposta a coluna numérica medida (peso, comprimento...). No pareado, não se usa: as medidas vão em antes e depois
#' @param grupos a coluna que diz o grupo de cada observação. Sem ela, a análise é o teste t de uma amostra (com referencia) ou o pareado (com antes e depois)
#' @param rotulo_resposta como chamar a resposta nos gráficos e nos textos (ex.: "Peso (g)"); sem ele, vai o nome da coluna.
#' @param rotulo_grupos como chamar os grupos nos gráficos e nos textos (ex.: "Tipo de Ração"); sem ele, vai o nome da coluna. Os rótulos ficam guardados no resultado: as funções que vêm depois já os usam, sem precisar repeti-los
#' @param confianca nível de confiança dos intervalos (padrão 0.95); a significância dos testes é 1 - confianca
#' @param variancias_iguais TRUE supõe variâncias iguais nos grupos; FALSE não supõe. Sem ele, vale o padrão de cada teste: com dois grupos, FALSE (teste t de Welch; TRUE dá o de Student); com três ou mais, TRUE (ANOVA clássica com Tukey; FALSE dá a ANOVA de Welch com Games-Howell). Escreva a escolha no roteiro: ela pode mudar a conclusão e assim fica registrada
#' @param alternativa a hipótese alternativa do teste t: "bilateral" (padrão: as médias diferem, em qualquer sentido), "maior" (a média do primeiro grupo, na ordem dos níveis, é maior que a do segundo; com referencia, a média é maior que a referência; no pareado, a média de depois é maior que a de antes) ou "menor" (é menor). A hipótese unilateral se decide no planejamento, antes de olhar os dados, e só existe com dois grupos: a ANOVA é sempre bilateral. No unilateral, o intervalo da diferença fica aberto de um lado (de 0,15 a +∞, por exemplo); o do tamanho de efeito continua bilateral
#' @param blocos a coluna que diz o bloco de cada parcela, no delineamento em blocos casualizados (DBC): tanque, viveiro, lote, dia da coleta. Sem ela, não há blocos
#' @param linhas a coluna das linhas do quadrado latino (DQL), junto com colunas
#' @param colunas a coluna das colunas do quadrado latino (DQL), junto com linhas
#' @param covariavel a coluna numérica da covariável, na ANCOVA: uma medida que também afeta a resposta e que se quer descontar (peso inicial, comprimento, esforço). Sem ela, não há covariável
#' @param rotulo_covariavel como chamar a covariável nos gráficos e nos textos (ex.: "Peso inicial (g)"); sem ele, vai o nome da coluna
#' @param referencia o valor com que a média da resposta é comparada, no teste t de uma amostra (ex.: 500, o peso de abate esperado). Sem ele, não há referência
#' @param antes a coluna da primeira medida de cada indivíduo, no teste t pareado (ex.: peso_inicial), junto com depois
#' @param depois a coluna da segunda medida de cada indivíduo, no teste t pareado (ex.: peso_final). A diferença de cada par é depois menos antes
#' @param rotulo_antes como chamar a primeira medida nos gráficos e nos textos (ex.: "Antes da ração"); sem ele, vai o nome da coluna
#' @param rotulo_depois como chamar a segunda medida nos gráficos e nos textos (ex.: "Depois da ração"); sem ele, vai o nome da coluna
#' @param individuo a coluna que diz quem é o indivíduo (peixe, tanque, avaliador), nas medidas repetidas: o mesmo indivíduo medido em três ou mais condições ou ocasiões, com uma linha por medida
#' @param esfericidade nas medidas repetidas, FALSE (o padrão) corrige os graus de liberdade por Greenhouse-Geisser, e o p vale com ou sem esfericidade; TRUE supõe esfericidade e não corrige
#' @param unidade a coluna que diz qual é a unidade independente (tanque, rio, praia), quando cada uma tem várias subamostras, uma por linha. Cada unidade pertence a um grupo só, e o código não se repete de um grupo para outro
#' @param rotulo_unidade como chamar a unidade nos gráficos e nos textos (ex.: "Rio"); sem ele, vai o nome da coluna
#' @param variaveis na PERMANOVA, as colunas numéricas comparadas juntas, duas ou mais, no lugar de resposta: c(comprimento_mm, altura_mm); para muitas espécies com o mesmo começo de nome, starts_with("n_")
#' @param rotulos na PERMANOVA, os nomes das variáveis nas figuras e frases, como c(altura_mm = "Altura (mm)")
#' @param distancia na PERMANOVA, a distância entre as observações: "euclidiana" ou "manhattan" (medidas), "bray_curtis" (abundância de espécies) ou "jaccard" (presença e ausência); sem padrão
#' @param padronizar na PERMANOVA com "euclidiana" ou "manhattan": TRUE dá o mesmo peso a todas as variáveis; FALSE deixa pesar mais a que varia mais; sem padrão
#' @param transformar na PERMANOVA com "bray_curtis": "raiz" (as espécies muito abundantes pesam menos) ou "nenhuma"; sem padrão
#' @param permutacoes na PERMANOVA, quantos sorteios dão o p, como 999; sem padrão
#' @param semente na PERMANOVA, o número que repete o sorteio igual, como 1; sem padrão
#' @param ajuste_p na PERMANOVA, a correção do p dos pares: "holm" (padrão), "bonferroni" ou "bh"
#' @param mostrar_codigo TRUE imprime o código R antes do resultado
#'
#' @return Devolve uma lista. Cada parte se abre com $:
#'
#' - `resultado$resumo`: n, média, DP, EP, IC e letra de cada grupo
#' - `resultado$pressupostos`: testes dos pressupostos, com uma leitura de cada um
#' - `resultado$amostra`: observações no total, usadas e excluídas
#' - `resultado$dados`: as observações usadas na análise
#'
#' Com três ou mais grupos (ANOVA):
#'
#' - `resultado$anova`: a tabela da ANOVA (na de Welch, sem SQ e QM)
#' - `resultado$pares`: todas as comparações de Tukey (ou de Games-Howell)
#' - `resultado$modelo`: o modelo aov(), só na ANOVA clássica
#'
#' Com blocos, ou com linhas e colunas, também:
#'
#' - `resultado$cv`: o coeficiente de variação do experimento (%), a raiz do QM do resíduo sobre a média geral
#'
#' Com covariável (ANCOVA), o resumo traz a média da covariável, a média observada e a ajustada (com EP, IC e letra), e também:
#'
#' - `resultado$anova`: a tabela da ANCOVA (soma de quadrados Tipo II)
#' - `resultado$inclinacao`: a inclinação comum das retas, com IC, t e p
#' - `resultado$covariavel_media`: o valor da covariável em que as médias foram ajustadas
#' - `resultado$pares`: as comparações de Tukey entre as médias ajustadas
#' - `resultado$modelo`: o modelo lm()
#'
#' Com variaveis (PERMANOVA), o resumo traz o n, a distância média ao centro, a % de observações mais perto do centro do seu grupo e a letra; e também:
#'
#' - `resultado$permanova` e `resultado$dispersao`: o teste da posição e o do espalhamento
#' - `resultado$conclusao`: "posicao", "posicao_ou_espalhamento", "so_espalhamento" ou "sem_evidencia"
#' - `resultado$pares`: uma PERMANOVA por par, com o p corrigido e o menor p possível
#' - `resultado$caminhos`: a conclusão com outra escala, transformação ou distância
#' - `resultado$variaveis`: a parte da variação de cada variável que está entre os grupos
#'
#' Com dois grupos (teste t):
#'
#' - `resultado$teste`: diferença das médias, IC, t, gl e p
#'
#' Com referencia (teste t de uma amostra), o resumo tem uma linha só, sem letra, e:
#'
#' - `resultado$teste`: a média, a referência, a diferença entre elas (com IC), t, gl e p
#'
#' Com antes e depois (teste t pareado), o resumo tem uma linha para cada medida e uma para a diferença, sem letras; os dados ganham a coluna diferenca, e:
#'
#' - `resultado$teste`: a média das diferenças (depois menos antes), IC, t, gl e p
#'
#' Com individuo (medidas repetidas):
#'
#' - `resultado$anova`: a tabela da ANOVA, com a linha dos indivíduos
#' - `resultado$teste`: o F que vale para a conclusão, com os graus de liberdade, o épsilon de Greenhouse-Geisser e o p com e sem a correção
#' - `resultado$pares`: o teste t pareado de cada par, com p e IC ajustados por Bonferroni
#' - `resultado$incompletos`: quem saiu por não ter todas as medidas
#'
#' Com unidade (subamostras), o n do resumo conta as unidades, e a média, o DP e o IC são os das médias por unidade; e também:
#'
#' - `resultado$anova`, `resultado$pares` e `resultado$modelo`: a ANOVA das médias por unidade e o Tukey
#' - `resultado$caminhos`: lado a lado, o F e o p das médias por unidade (a conclusão), do modelo misto (a conferência) e da ANOVA que conta cada subamostra como réplica (errada)
#' - `resultado$variancias` e `resultado$cci`: a variância entre as unidades e entre as subamostras, e a correlação intraclasse, com IC
#' - `resultado$unidades`: a média e o número de subamostras de cada unidade
#' - `resultado$misto`: o modelo nlme::lme()
#'
#' @examples
#' # Peso seco de plantas sob três tratamentos (PlantGrowth, do R).
#' resultado <- PlantGrowth |>
#'   comparar_medias(resposta        = weight,
#'                   grupos          = group,
#'                   rotulo_resposta = "Peso seco (g)",
#'                   rotulo_grupos   = "Tratamento")
#'
#' resultado
#' resultado$resumo
#'
#' # Com dois grupos, o teste t de Welch.
#' dose_baixa <- subset(ToothGrowth, dose == 0.5)
#' dose_baixa |>
#'   comparar_medias(resposta          = len,
#'                   grupos            = supp,
#'                   variancias_iguais = FALSE)
#'
#' # Unilateral, decidido no planejamento: o suco de laranja (OJ, o
#' # primeiro nível) dá dentes maiores que a vitamina C (VC)?
#' dose_baixa |>
#'   comparar_medias(resposta          = len,
#'                   grupos            = supp,
#'                   variancias_iguais = FALSE,
#'                   alternativa       = "maior")
#'
#' # Delineamento em blocos casualizados: quatro rações em cinco tanques
#' # (os blocos), uma parcela de cada ração por tanque.
#' tanques <- data.frame(
#'   racao  = rep(c("A", "B", "C", "D"), times = 5),
#'   tanque = rep(paste0("T", 1:5), each = 4),
#'   ganho  = c(52, 55, 58, 61, 49, 53, 57, 58, 54, 56,
#'              61, 63, 50, 52, 56, 60, 53, 57, 59, 62)
#' )
#'
#' tanques |>
#'   comparar_medias(resposta        = ganho,
#'                   grupos          = racao,
#'                   blocos          = tanque,
#'                   rotulo_resposta = "Ganho de peso (g)",
#'                   rotulo_grupos   = "Ração")
#'
#' # ANCOVA: o peso final de tilápias com três rações, com o peso inicial
#' # como covariável.
#' tilapias <- data.frame(
#'   racao        = rep(c("R1", "R2", "R3"), each = 6),
#'   peso_inicial = c(10.2, 11.5, 12.1, 9.8, 13.0, 11.1,
#'                    12.4, 10.9, 9.5, 13.3, 11.8, 10.4,
#'                    11.0, 12.7, 10.1, 9.9, 13.5, 12.2),
#'   peso_final   = c(41.3, 44.0, 45.9, 40.1, 47.2, 43.4,
#'                    49.8, 46.2, 43.7, 52.4, 48.9, 45.8,
#'                    42.9, 47.1, 41.0, 40.8, 49.0, 46.1)
#' )
#'
#' tilapias |>
#'   comparar_medias(resposta          = peso_final,
#'                   grupos            = racao,
#'                   covariavel        = peso_inicial,
#'                   rotulo_resposta   = "Peso final (g)",
#'                   rotulo_grupos     = "Ração",
#'                   rotulo_covariavel = "Peso inicial (g)")
#'
#' # Teste t de uma amostra: o peso final médio difere de 45 g, a meta
#' # do cultivo?
#' tilapias |>
#'   comparar_medias(resposta        = peso_final,
#'                   referencia      = 45,
#'                   rotulo_resposta = "Peso final (g)")
#'
#' # Teste t pareado: o peso mudou do início ao fim do cultivo?
#' tilapias |>
#'   comparar_medias(antes           = peso_inicial,
#'                   depois          = peso_final,
#'                   rotulo_resposta = "Peso (g)",
#'                   rotulo_antes    = "Início",
#'                   rotulo_depois   = "Fim")
#'
#' # Medidas repetidas: a velocidade do mesmo peixe em quatro ruídos visuais.
#' esgana_gata_ruido |>
#'   comparar_medias(resposta        = velocidade_mm_s,
#'                   grupos          = ruido_visual,
#'                   individuo       = id_peixe,
#'                   rotulo_resposta = "Velocidade (mm/s)",
#'                   rotulo_grupos   = "Ruído visual")
#'
#' # Subamostras: cinco amostras do fundo do rio em cada local de coleta.
#' # A réplica é o local, e não a amostra.
#' subset(enobieta_baci, campanha == "2017-11") |>
#'   comparar_medias(resposta        = riqueza_taxons,
#'                   grupos          = condicao,
#'                   unidade         = local_id,
#'                   rotulo_resposta = "Riqueza de táxons",
#'                   rotulo_grupos   = "Condição",
#'                   rotulo_unidade  = "Local")
#'
#' # O código R que rodou por baixo.
#' PlantGrowth |>
#'   comparar_medias(resposta       = weight,
#'                   grupos         = group,
#'                   mostrar_codigo = TRUE)
#'
#' @concept Comparar médias
#' @export
comparar_medias <- function(dados,
                            resposta          = NULL,
                            grupos            = NULL,
                            rotulo_resposta   = NULL,
                            rotulo_grupos     = NULL,
                            confianca         = 0.95,
                            variancias_iguais = NULL,
                            alternativa       = c("bilateral", "maior", "menor"),
                            blocos            = NULL,
                            linhas            = NULL,
                            colunas           = NULL,
                            covariavel        = NULL,
                            rotulo_covariavel = NULL,
                            referencia        = NULL,
                            antes             = NULL,
                            depois            = NULL,
                            rotulo_antes      = NULL,
                            rotulo_depois     = NULL,
                            individuo         = NULL,
                            esfericidade      = NULL,
                            unidade           = NULL,
                            rotulo_unidade    = NULL,
                            variaveis         = NULL,
                            rotulos           = NULL,
                            distancia         = NULL,
                            padronizar        = NULL,
                            transformar       = NULL,
                            permutacoes       = NULL,
                            semente           = NULL,
                            ajuste_p          = c("holm", "bonferroni", "bh"),
                            mostrar_codigo    = FALSE) {

  # Guardamos o nome da tabela que o aluno usou (plantas, por exemplo).
  nome_dados <- nome_do_objeto(substitute(dados), padrao = "dados")

  # Guardamos os nomes das colunas, como o aluno as escreveu.
  coluna_resposta <- coluna_opcional(rlang::enquo(resposta))
  coluna_grupos   <- coluna_opcional(rlang::enquo(grupos))
  coluna_antes    <- coluna_opcional(rlang::enquo(antes))
  coluna_depois   <- coluna_opcional(rlang::enquo(depois))
  coluna_individuo <- coluna_opcional(rlang::enquo(individuo))
  coluna_unidade   <- coluna_opcional(rlang::enquo(unidade))
  conferir_rotulo(rotulo_resposta, "rotulo_resposta")

  # Várias variáveis de uma vez: a PERMANOVA (em clara_medias_permanova.R).
  if (!is.null(substitute(variaveis))) {
    outros <- c(
      if (!is.null(coluna_resposta)) "resposta",
      if (!is.null(rotulo_resposta)) "rotulo_resposta",
      if (!is.null(variancias_iguais)) "variancias_iguais",
      if (!missing(alternativa) && !identical(alternativa, "bilateral")) "alternativa",
      if (!rlang::quo_is_null(rlang::enquo(blocos))) "blocos",
      if (!rlang::quo_is_null(rlang::enquo(linhas))) "linhas",
      if (!rlang::quo_is_null(rlang::enquo(colunas))) "colunas",
      if (!rlang::quo_is_null(rlang::enquo(covariavel))) "covariavel",
      if (!is.null(referencia)) "referencia",
      if (!is.null(coluna_antes)) "antes",
      if (!is.null(coluna_depois)) "depois",
      if (!is.null(coluna_individuo)) "individuo",
      if (!is.null(esfericidade)) "esfericidade"
    )
    return(comparar_medias_permanova(
      dados, nome_dados, nomes_das_colunas(substitute(variaveis), "variaveis", dados), coluna_grupos,
      coluna_unidade, rotulos, rotulo_grupos, rotulo_unidade, distancia, padronizar, transformar,
      permutacoes, semente, ajuste_p, confianca, outros, mostrar_codigo))
  }
  so_permanova <- c(if (!is.null(rotulos)) "rotulos", if (!is.null(distancia)) "distancia",
                    if (!is.null(padronizar)) "padronizar", if (!is.null(transformar)) "transformar",
                    if (!is.null(permutacoes)) "permutacoes", if (!is.null(semente)) "semente",
                    if (!missing(ajuste_p)) "ajuste_p")
  if (length(so_permanova)) {
    stop(toString(so_permanova), " só vale com variaveis =, na PERMANOVA.", call. = FALSE)
  }

  # A esfericidade só existe nas medidas repetidas.
  if (!is.null(esfericidade) && is.null(coluna_individuo)) {
    stop("esfericidade só vale nas medidas repetidas, com individuo =.", call. = FALSE)
  }
  if (!is.null(rotulo_unidade) && is.null(coluna_unidade)) {
    stop("rotulo_unidade só vale com unidade =, a coluna da unidade independente.", call. = FALSE)
  }

  # Sem grupos: com referencia, o teste t de uma amostra; com antes e
  # depois, o pareado (em clara_medias_t.R).
  if (!is.null(referencia) || !is.null(coluna_antes) || !is.null(coluna_depois)) {
    outros <- c(
      if (!is.null(rotulo_grupos)) "rotulo_grupos",
      if (!is.null(variancias_iguais)) "variancias_iguais",
      if (!rlang::quo_is_null(rlang::enquo(blocos))) "blocos",
      if (!rlang::quo_is_null(rlang::enquo(linhas))) "linhas",
      if (!rlang::quo_is_null(rlang::enquo(colunas))) "colunas",
      if (!rlang::quo_is_null(rlang::enquo(covariavel))) "covariavel",
      if (!is.null(rotulo_covariavel)) "rotulo_covariavel",
      if (!is.null(coluna_individuo)) "individuo",
      if (!is.null(coluna_unidade)) "unidade"
    )
    return(comparar_medias_sem_grupos(
      dados, nome_dados, coluna_resposta, coluna_grupos, referencia,
      coluna_antes, coluna_depois, rotulo_resposta, rotulo_antes, rotulo_depois,
      confianca, alternativa, outros, mostrar_codigo))
  }
  if (is.null(coluna_resposta) || is.null(coluna_grupos)) {
    stop("comparar_medias() precisa da resposta e dos grupos: resposta = e grupos =. ",
         "Para comparar a média com um valor, use resposta = e referencia =; para duas ",
         "medidas do mesmo indivíduo, antes = e depois =.", call. = FALSE)
  }
  if (!is.null(rotulo_antes) || !is.null(rotulo_depois)) {
    stop("rotulo_antes e rotulo_depois são do teste t pareado, com antes = e depois =.",
         call. = FALSE)
  }

  # Antes de calcular, conferimos se as colunas existem e servem para comparar.
  conferir_colunas(dados, coluna_resposta, coluna_grupos)
  conferir_rotulo(rotulo_grupos, "rotulo_grupos")

  # Com o indivíduo, a mesma unidade foi medida em todos os grupos: medidas
  # repetidas (em clara_medias_repetidas.R).
  if (!is.null(coluna_individuo)) {
    outros <- c(
      if (!is.null(variancias_iguais)) "variancias_iguais",
      if (!rlang::quo_is_null(rlang::enquo(blocos))) "blocos",
      if (!rlang::quo_is_null(rlang::enquo(linhas))) "linhas",
      if (!rlang::quo_is_null(rlang::enquo(colunas))) "colunas",
      if (!rlang::quo_is_null(rlang::enquo(covariavel))) "covariavel",
      if (!is.null(rotulo_covariavel)) "rotulo_covariavel",
      if (!is.null(coluna_unidade)) "unidade"
    )
    return(comparar_medias_repetidas(
      dados, nome_dados, coluna_resposta, coluna_grupos, coluna_individuo,
      rotulo_resposta, rotulo_grupos, confianca, esfericidade, alternativa, outros,
      mostrar_codigo))
  }

  # Com a unidade, cada linha é uma subamostra: a ANOVA é a das médias por
  # unidade (em clara_medias_subamostras.R).
  if (!is.null(coluna_unidade)) {
    outros <- c(
      if (!is.null(variancias_iguais)) "variancias_iguais",
      if (!rlang::quo_is_null(rlang::enquo(blocos))) "blocos",
      if (!rlang::quo_is_null(rlang::enquo(linhas))) "linhas",
      if (!rlang::quo_is_null(rlang::enquo(colunas))) "colunas",
      if (!rlang::quo_is_null(rlang::enquo(covariavel))) "covariavel",
      if (!is.null(rotulo_covariavel)) "rotulo_covariavel"
    )
    return(comparar_medias_subamostras(
      dados, nome_dados, coluna_resposta, coluna_grupos, coluna_unidade,
      rotulo_resposta, rotulo_grupos, rotulo_unidade, confianca, alternativa, outros,
      mostrar_codigo))
  }

  # O controle local do experimento: blocos (DBC) ou linhas e colunas (DQL).
  # Sem nenhum deles, o delineamento é o inteiramente casualizado (DIC).
  controle <- delineamento_das_medias(
    dados,
    blocos  = coluna_opcional(rlang::enquo(blocos)),
    linhas  = coluna_opcional(rlang::enquo(linhas)),
    colunas = coluna_opcional(rlang::enquo(colunas)),
    colunas_da_analise = c(coluna_resposta, coluna_grupos)
  )

  # A covariável, se houver: a análise é a ANCOVA, sem controle local e com
  # variâncias iguais.
  coluna_covariavel <- coluna_opcional(rlang::enquo(covariavel))
  com_covariavel    <- !is.null(coluna_covariavel)
  if (com_covariavel) {
    conferir_covariavel(dados, coluna_covariavel, c(coluna_resposta, coluna_grupos),
                        controle, variancias_iguais)
  }
  conferir_rotulo(rotulo_covariavel, "rotulo_covariavel")

  # Contamos os grupos que têm resposta: dois pedem o teste t; mais, a ANOVA.
  quantos_grupos <- dplyr::n_distinct(
    dados[[coluna_grupos]][!is.na(dados[[coluna_resposta]])],
    na.rm = TRUE
  )

  # Sem escolha do aluno, vale o padrão de cada teste: Welch no teste t,
  # ANOVA clássica com três ou mais grupos e em qualquer experimento com
  # controle local.
  variancias_iguais <- ou_entao(variancias_iguais,
                                quantos_grupos > 2 || controle$delineamento != "dic" ||
                                  com_covariavel)
  conferir_sim_ou_nao(variancias_iguais, "variancias_iguais")

  # A hipótese unilateral só existe no teste t: a ANOVA é sempre bilateral.
  # Com controle local, a análise é a ANOVA, mesmo com dois tratamentos.
  alternativa <- escolher_alternativa(alternativa,
                                      dplyr::case_when(controle$delineamento != "dic" ~ 3L,
                                                       com_covariavel ~ 3L,
                                                       .default = quantos_grupos),
                                      dois = "teste t", varios = "a ANOVA")

  # A ANOVA de Welch não tem versão com blocos nem com quadrado latino.
  if (controle$delineamento != "dic" && !variancias_iguais) {
    stop("Com ", controle$nome, ", a ClaRa faz só a ANOVA clássica: a de Welch ",
         "não tem versão com esse controle local. Use variancias_iguais = TRUE ",
         "e, se as variâncias diferirem, avalie uma transformação da resposta.",
         call. = FALSE)
  }

  # Com três ou mais grupos, as variâncias decidem entre a ANOVA clássica e
  # a de Welch. Com blocos, ou linhas e colunas, a ANOVA leva o controle.
  analise <- dplyr::case_when(com_covariavel                 ~ "ancova",
                              controle$delineamento != "dic" ~ "anova_blocos",
                              quantos_grupos == 2 ~ "teste_t",
                              variancias_iguais   ~ "anova",
                              .default            = "anova_welch")

  # No teste t, as variâncias decidem entre Welch e Student.
  variante <- dplyr::case_when(variancias_iguais ~ "student",
                               .default          = "welch")

  # Trocamos os marcadores da receita escolhida pelos nomes desta análise.
  # Os trechos da variante vêm primeiro, porque também têm marcadores.
  receita <- preencher_receita(receitas_medias[[analise]], c(
    variantes_teste_t[[variante]],
    controle$marcadores,
    list(
      DADOS             = nome_dados,
      RESPOSTA          = coluna_resposta,
      GRUPOS            = coluna_grupos,
      COVARIAVEL        = coluna_covariavel,
      CONFIANCA         = confianca,
      ALFA              = 1 - confianca,
      QUANTIL           = 1 - (1 - confianca) / 2,
      VARIANCIAS_IGUAIS = variancias_iguais,
      ALTERNATIVE       = alternativas_r[[alternativa]]
    )
  ))

  # Rodamos a receita, mostrando o código antes, se o aluno pediu.
  resultado <- executar_receita(
    receita        = receita,
    objetos        = rlang::set_names(list(dados), nome_dados),
    pacotes        = pacotes_medias[[analise]],
    mostrar_codigo = mostrar_codigo
  )

  # Anotamos no resultado o que foi analisado; as outras funções vão precisar.
  # Os rótulos também ficam: gráficos e textos os usam sem o aluno repeti-los.
  resultado$nomes <- list(
    dados             = nome_dados,
    resposta          = coluna_resposta,
    grupos            = coluna_grupos,
    rotulo_resposta   = ou_entao(rotulo_resposta, coluna_resposta),
    rotulo_grupos     = ou_entao(rotulo_grupos, coluna_grupos),
    confianca         = confianca,
    analise           = analise,
    variancias_iguais = variancias_iguais,
    alternativa       = alternativa,
    delineamento      = controle$delineamento,
    blocos            = controle$blocos,
    linhas            = controle$linhas,
    colunas           = controle$colunas,
    covariavel        = coluna_covariavel,
    rotulo_covariavel = if (com_covariavel) ou_entao(rotulo_covariavel, coluna_covariavel)
  )

  # Damos ao resultado uma etiqueta, para o console saber como exibi-lo. A
  # ANCOVA tem a sua, além da das médias: o console e a figura são outros.
  structure(resultado, class = c(if (com_covariavel) "clara_ancova", "clara_medias"))
}


# As receitas de comparar_medias() ---------------------------------------------
#
# Uma receita para cada caso. comparar_medias() escolhe uma e a preenche.

receitas_medias <- list()

# Três ou mais grupos: ANOVA de um fator, pressupostos, Tukey e letras.
receitas_medias$anova <- "
# 1. As observações da análise: só as linhas com resposta e grupo.
#    O droplevels() tira da lista os grupos que ficaram sem dados.
dados_analise <- <<DADOS>> |>
  filter(!is.na(<<RESPOSTA>>), !is.na(<<GRUPOS>>)) |>
  mutate(<<GRUPOS>> = factor(<<GRUPOS>>)) |>
  droplevels()

# Quantas observações havia, quantas entraram e quantas ficaram de fora.
amostra <- tibble(
  total     = nrow(<<DADOS>>),
  usadas    = nrow(dados_analise),
  excluidas = total - usadas
)

# 2. Resumo de cada grupo: tamanho, centro e dispersão da resposta.
resumo <- dados_analise |>
  group_by(<<GRUPOS>>) |>
  summarise(
    n      = n(),
    media  = mean(<<RESPOSTA>>),
    dp     = sd(<<RESPOSTA>>),
    ep     = dp / sqrt(n),
    ic_inf = media - qt(<<QUANTIL>>, df = n - 1) * ep,
    ic_sup = media + qt(<<QUANTIL>>, df = n - 1) * ep
  )

# 3. ANOVA de um fator: <<RESPOSTA>> explicado por <<GRUPOS>>.
modelo <- aov(<<RESPOSTA>> ~ <<GRUPOS>>, data = dados_analise)

anova <- modelo |>
  tidy() |>
  transmute(
    fonte = if_else(term == \"Residuals\", \"Resíduos\", term),
    gl    = df,
    sq    = sumsq,
    qm    = meansq,
    f     = statistic,
    p     = p.value
  )

# 4. Pressupostos: normalidade dos resíduos e igualdade das variâncias.
normalidade <- shapiro.test(residuals(modelo)) |> tidy()
variancias  <- leveneTest(<<RESPOSTA>> ~ <<GRUPOS>>, data = dados_analise) |> tidy()

pressupostos <- tibble(
  pressuposto = c(\"Normalidade dos resíduos\", \"Homogeneidade das variâncias\"),
  teste       = c(\"Shapiro-Wilk\", \"Levene\"),
  estatistica = c(normalidade$statistic, variancias$statistic),
  p           = c(normalidade$p.value, variancias$p.value)
) |>
  mutate(leitura = case_when(
    p >= <<ALFA>> ~ \"sem evidência contra o pressuposto\",
    p <  <<ALFA>> ~ \"pressuposto rejeitado: interpretar com cautela\"
  ))

# 5. Tukey: todos os pares de grupos, com p ajustado.
tukey <- TukeyHSD(modelo, conf.level = <<CONFIANCA>>)

pares <- tukey |>
  tidy() |>
  transmute(
    comparacao = contrast,
    diferenca  = estimate,
    ic_inf     = conf.low,
    ic_sup     = conf.high,
    p_ajustado = adj.p.value
  )

# 6. Letras: grupos com a mesma letra não diferiram. A maior média leva \"a\".
letras <- multcompLetters4(modelo, tukey, threshold = <<ALFA>>)$<<GRUPOS>>$Letters

resumo <- resumo |>
  mutate(letra = letras[as.character(<<GRUPOS>>)])

# 7. Tudo junto, numa lista com partes nomeadas.
list(
  resumo       = resumo,
  anova        = anova,
  pressupostos = pressupostos,
  pares        = pares,
  modelo       = modelo,
  amostra      = amostra,
  dados        = dados_analise
)"

# Três ou mais grupos, sem supor variâncias iguais: ANOVA de Welch,
# normalidade em cada grupo, Games-Howell e letras.
receitas_medias$anova_welch <- "
# 1. As observações da análise: só as linhas com resposta e grupo.
#    O droplevels() tira da lista os grupos que ficaram sem dados.
dados_analise <- <<DADOS>> |>
  filter(!is.na(<<RESPOSTA>>), !is.na(<<GRUPOS>>)) |>
  mutate(<<GRUPOS>> = factor(<<GRUPOS>>)) |>
  droplevels()

# Quantas observações havia, quantas entraram e quantas ficaram de fora.
amostra <- tibble(
  total     = nrow(<<DADOS>>),
  usadas    = nrow(dados_analise),
  excluidas = total - usadas
)

# 2. Resumo de cada grupo: tamanho, centro e dispersão da resposta.
resumo <- dados_analise |>
  group_by(<<GRUPOS>>) |>
  summarise(
    n      = n(),
    media  = mean(<<RESPOSTA>>),
    dp     = sd(<<RESPOSTA>>),
    ep     = dp / sqrt(n),
    ic_inf = media - qt(<<QUANTIL>>, df = n - 1) * ep,
    ic_sup = media + qt(<<QUANTIL>>, df = n - 1) * ep
  )

# 3. ANOVA de Welch: compara as médias sem supor variâncias iguais. Cada
#    grupo pesa conforme a sua variância, e os graus de liberdade do
#    denominador são corrigidos (por isso têm casas decimais). Não há soma
#    de quadrados nem quadrado médio, como na ANOVA clássica.
welch <- oneway.test(<<RESPOSTA>> ~ <<GRUPOS>>,
                     data      = dados_analise,
                     var.equal = FALSE)

anova <- tibble(
  fonte = c(\"<<GRUPOS>>\", \"Resíduos\"),
  gl    = unname(welch$parameter),
  f     = c(unname(welch$statistic), NA),
  p     = c(welch$p.value, NA)
)

# 4. Pressuposto: normalidade da resposta dentro de cada grupo.
#    A ANOVA de Welch não exige variâncias iguais; por isso não há Levene.
pressupostos <- dados_analise |>
  group_by(<<GRUPOS>>) |>
  reframe(tidy(shapiro.test(<<RESPOSTA>>))) |>
  transmute(
    pressuposto = paste(\"Normalidade no grupo\", <<GRUPOS>>),
    teste       = \"Shapiro-Wilk\",
    estatistica = statistic,
    p           = p.value
  ) |>
  mutate(leitura = case_when(
    p >= <<ALFA>> ~ \"sem evidência contra o pressuposto\",
    p <  <<ALFA>> ~ \"pressuposto rejeitado: interpretar com cautela\"
  ))

# 5. Games-Howell: cada par de grupos, como no Tukey, mas com o erro e os
#    graus de liberdade do próprio par, porque as variâncias diferem. A
#    amplitude studentizada (qtukey, ptukey) já ajusta os p para as várias
#    comparações. Em \"B-A\", a média de B menos a de A, na ordem do Tukey.
k <- nrow(resumo)

pares <- cross_join(resumo, resumo, suffix = c(\"_1\", \"_2\")) |>
  filter(as.integer(<<GRUPOS>>_1) > as.integer(<<GRUPOS>>_2)) |>
  arrange(<<GRUPOS>>_2, <<GRUPOS>>_1) |>
  mutate(
    var_1  = dp_1^2 / n_1,
    var_2  = dp_2^2 / n_2,
    erro   = sqrt(var_1 + var_2),
    gl     = (var_1 + var_2)^2 / (var_1^2 / (n_1 - 1) + var_2^2 / (n_2 - 1)),
    margem = qtukey(<<CONFIANCA>>, nmeans = k, df = gl) * erro / sqrt(2)
  ) |>
  transmute(
    comparacao = paste(<<GRUPOS>>_1, <<GRUPOS>>_2, sep = \"-\"),
    diferenca  = media_1 - media_2,
    ic_inf     = diferenca - margem,
    ic_sup     = diferenca + margem,
    p_ajustado = ptukey(abs(diferenca) / erro * sqrt(2), nmeans = k, df = gl,
                        lower.tail = FALSE)
  )

# 6. Letras: grupos com a mesma letra não diferiram. A maior média leva \"a\".
matriz_p <- vec2mat(setNames(pares$p_ajustado, pares$comparacao))
ordem    <- resumo |> arrange(desc(media)) |> pull(<<GRUPOS>>) |> as.character()
letras   <- multcompLetters(matriz_p[ordem, ordem], threshold = <<ALFA>>)$Letters

resumo <- resumo |>
  mutate(letra = letras[as.character(<<GRUPOS>>)])

# 7. Tudo junto, numa lista com partes nomeadas.
list(
  resumo       = resumo,
  anova        = anova,
  pressupostos = pressupostos,
  pares        = pares,
  amostra      = amostra,
  dados        = dados_analise
)"

# Dois grupos: teste t de Welch, normalidade em cada grupo e letras.
receitas_medias$teste_t <- "
# 1. As observações da análise: só as linhas com resposta e grupo.
#    O droplevels() tira da lista os grupos que ficaram sem dados.
dados_analise <- <<DADOS>> |>
  filter(!is.na(<<RESPOSTA>>), !is.na(<<GRUPOS>>)) |>
  mutate(<<GRUPOS>> = factor(<<GRUPOS>>)) |>
  droplevels()

# Quantas observações havia, quantas entraram e quantas ficaram de fora.
amostra <- tibble(
  total     = nrow(<<DADOS>>),
  usadas    = nrow(dados_analise),
  excluidas = total - usadas
)

# 2. Resumo de cada grupo: tamanho, centro e dispersão da resposta.
resumo <- dados_analise |>
  group_by(<<GRUPOS>>) |>
  summarise(
    n      = n(),
    media  = mean(<<RESPOSTA>>),
    dp     = sd(<<RESPOSTA>>),
    ep     = dp / sqrt(n),
    ic_inf = media - qt(<<QUANTIL>>, df = n - 1) * ep,
    ic_sup = media + qt(<<QUANTIL>>, df = n - 1) * ep
  )

# 3. <<TITULO_T>>
#    A diferença é a média do primeiro grupo menos a do segundo.
#    alternative: \"two.sided\" (bilateral), \"greater\" (a média do primeiro
#    grupo é maior) ou \"less\" (é menor). No unilateral, o IC é aberto de
#    um lado (-Inf ou Inf).
teste_t <- t.test(<<RESPOSTA>> ~ <<GRUPOS>>,
                  data        = dados_analise,
                  var.equal   = <<VARIANCIAS_IGUAIS>>,
                  alternative = \"<<ALTERNATIVE>>\",
                  conf.level  = <<CONFIANCA>>)

teste <- teste_t |>
  tidy() |>
  transmute(
    comparacao = paste(levels(dados_analise$<<GRUPOS>>), collapse = \"-\"),
    diferenca  = estimate,
    ic_inf     = conf.low,
    ic_sup     = conf.high,
    t          = statistic,
    gl         = parameter,
    p          = p.value
  )

<<PRESSUPOSTOS_T>>

# 5. Letras, como no Tukey: grupos com a mesma letra não diferiram.
#    Havendo diferença, a maior média leva \"a\".
resumo <- resumo |>
  mutate(letra = case_when(
    teste$p >= <<ALFA>>     ~ \"a\",
    media == max(media) ~ \"a\",
    .default            = \"b\"
  ))

# 6. Tudo junto, numa lista com partes nomeadas.
list(
  resumo       = resumo,
  teste        = teste,
  pressupostos = pressupostos,
  amostra      = amostra,
  dados        = dados_analise
)"

# O que muda na receita do teste t entre Welch e Student: o título do
# passo 3 e os pressupostos (o Student supõe variâncias iguais e confere
# isso com o Levene; o Welch não precisa).
variantes_teste_t <- list()

variantes_teste_t$welch <- list(
  TITULO_T = "Teste t de Welch: compara as duas médias sem supor variâncias iguais.",
  PRESSUPOSTOS_T = "
# 4. Pressuposto: normalidade da resposta dentro de cada grupo.
#    O teste de Welch não exige variâncias iguais; por isso não há Levene.
pressupostos <- dados_analise |>
  group_by(<<GRUPOS>>) |>
  reframe(tidy(shapiro.test(<<RESPOSTA>>))) |>
  transmute(
    pressuposto = paste(\"Normalidade no grupo\", <<GRUPOS>>),
    teste       = \"Shapiro-Wilk\",
    estatistica = statistic,
    p           = p.value
  ) |>
  mutate(leitura = case_when(
    p >= <<ALFA>> ~ \"sem evidência contra o pressuposto\",
    p <  <<ALFA>> ~ \"pressuposto rejeitado: interpretar com cautela\"
  ))"
)

variantes_teste_t$student <- list(
  TITULO_T = "Teste t de Student: compara as duas médias supondo variâncias iguais.",
  PRESSUPOSTOS_T = "
# 4. Pressupostos: normalidade em cada grupo e igualdade das variâncias,
#    que o teste de Student supõe.
normalidade <- dados_analise |>
  group_by(<<GRUPOS>>) |>
  reframe(tidy(shapiro.test(<<RESPOSTA>>))) |>
  transmute(
    pressuposto = paste(\"Normalidade no grupo\", <<GRUPOS>>),
    teste       = \"Shapiro-Wilk\",
    estatistica = statistic,
    p           = p.value
  )

variancias <- leveneTest(<<RESPOSTA>> ~ <<GRUPOS>>, data = dados_analise) |>
  tidy() |>
  transmute(
    pressuposto = \"Homogeneidade das variâncias\",
    teste       = \"Levene\",
    estatistica = statistic,
    p           = p.value
  )

pressupostos <- bind_rows(normalidade, variancias) |>
  mutate(leitura = case_when(
    p >= <<ALFA>> ~ \"sem evidência contra o pressuposto\",
    p <  <<ALFA>> ~ \"pressuposto rejeitado: interpretar com cautela\"
  ))"
)

# Os pacotes que cada receita usa.
pacotes_medias <- list(
  anova       = c("dplyr", "broom", "car", "multcompView"),
  anova_welch = c("dplyr", "broom", "multcompView"),
  teste_t     = c("dplyr", "broom", "car")
)


# grafico_medias() -------------------------------------------------------------
#' Como mostrar a comparação numa só figura?
#'
#' A figura principal, a que vai para o relatório, o artigo ou a tese. Por padrão: a barra clara vai do zero até a média; cada ponto colorido é uma observação; o losango é a média do grupo, com "média ± DP" ao lado; a haste é o intervalo de confiança da média; as letras, todas na mesma altura, vêm do Tukey (do Games-Howell, na ANOVA de Welch; do teste t, com dois grupos). Cada parte pode ser ligada ou desligada, e a receita mostrada traz só as partes pedidas.
#'
#' Também desenha as contagens de [relacionar_variaveis()] com `familia = ` e um preditor de categorias. Aí o losango é a contagem média (ou a taxa) que o modelo estima, a haste é o intervalo de confiança dele, e não há barras nem DP. Quando poucas contagens enormes espremem as outras, o eixo y passa à escala logarítmica, e a explicação avisa.
#'
#' @param resultado o que comparar_medias() devolveu, ou relacionar_variaveis() com `familia = ` e categorias
#' @param rotulo_resposta texto do eixo y; sem ele, vai o de comparar_medias()
#' @param rotulo_grupos texto do eixo x; sem ele, vai o de comparar_medias()
#' @param titulo título da figura (padrão: sem título)
#' @param explicacao TRUE (padrão) escreve no topo o que cada elemento mostra; FALSE tira, para a explicação ir para a legenda do artigo
#' @param haste o que a haste mostra: "ic" (padrão, intervalo de confiança da média), "ep" (média ± erro padrão) ou "dp" (média ± desvio padrão). No RStudio, digite haste = e aperte Tab para ver as opções
#' @param mostrar_barras TRUE (padrão) desenha a barra clara até a média
#' @param largura_barras largura das barras, de 0 a 1 (padrão 0.3; 1 encosta uma barra na outra); o rótulo em pé acompanha
#' @param mostrar_pontos TRUE (padrão) desenha cada observação
#' @param mostrar_media_dp TRUE (padrão) escreve "média ± DP" ao lado do losango
#' @param casas casas decimais do rótulo média ± DP (padrão 2)
#' @param angulo_rotulo ângulo do rótulo média ± DP, em graus. Sem ele: 0 (deitado, ao lado do losango) até 6 grupos e -90 com mais: em pé, dentro da barra, no meio da altura dela, lido de cima para baixo, sem invadir a coluna vizinha (90 lê de baixo para cima). Nas medidas repetidas, em pé, ele fica ao lado da barra, fora da coluna dos pontos. Com mais de 8 grupos, a função avisa e sugere mostrar as médias numa tabela.
#' @param altura_rotulo altura do rótulo em pé dentro da coluna, como fração da altura dela: 0.5 (padrão) no meio, 0.2 perto da base, 0.8 perto do topo (com haste longa, valores altos encostam nela) Sem barras, fica deitado: em pé, sairia cortado embaixo. Com muitos grupos e sem barras, prefira mostrar_media_dp = FALSE
#' @param mostrar_letras TRUE (padrão) escreve as letras das comparações
#' @param cores "ocean" (padrão), "cinza" (para impressão em preto e branco) ou um vetor de cores, como c("darkgreen", "orange"); Tab mostra as paletas
#' @param tamanho_texto tamanho base do texto (padrão 12); o rótulo, as letras e a explicação acompanham
#' @param fonte "sans" (padrão; Arial no Windows) ou "serif" (Times New Roman no Windows), para todos os textos da figura, inclusive o rótulo e as letras
#' @param mostrar_codigo TRUE imprime o código R antes do gráfico
#'
#' @return Devolve um gráfico do ggplot2. Por isso dá para continuar com +:
#'
#' ```r
#' resultado |>
#'   grafico_medias() +
#'   theme(axis.text = element_text(size = 14))
#' ```
#'
#' @examples
#' # Peso seco de plantas sob três tratamentos (PlantGrowth, do R).
#' resultado <- PlantGrowth |>
#'   comparar_medias(resposta        = weight,
#'                   grupos          = group,
#'                   rotulo_resposta = "Peso seco (g)",
#'                   rotulo_grupos   = "Tratamento")
#'
#' resultado |>
#'   grafico_medias()
#'
#' resultado |>
#'   grafico_medias(explicacao = FALSE,
#'                  haste      = "ep",
#'                  cores      = "cinza")
#'
#' @concept Comparar médias
#' @export
grafico_medias <- function(resultado,
                           rotulo_resposta  = NULL,
                           rotulo_grupos    = NULL,
                           titulo           = NULL,
                           explicacao       = TRUE,
                           haste            = c("ic", "ep", "dp"),
                           mostrar_barras   = TRUE,
                           largura_barras   = 0.3,
                           mostrar_pontos   = TRUE,
                           mostrar_media_dp = TRUE,
                           casas            = 2,
                           angulo_rotulo    = NULL,
                           altura_rotulo    = 0.5,
                           mostrar_letras   = TRUE,
                           cores            = c("ocean", "cinza"),
                           tamanho_texto    = 12,
                           fonte            = c("sans", "serif"),
                           mostrar_codigo   = FALSE) {

  # Guardamos o nome do resultado, como o aluno o chamou.
  nome_resultado <- nome_do_objeto(substitute(resultado), padrao = "resultado")

  # Este gráfico desenha o resultado de comparar_medias().
  conferir_resultado(resultado, c("clara_medias", "clara_contagem"),
                     paste("grafico_medias() desenha o resultado de comparar_medias() e as contagens",
                           "de relacionar_variaveis() com categorias."))
  if (inherits(resultado, "clara_contagem") && resultado$nomes$numerico) {
    stop("Com um preditor numérico, a figura das contagens é grafico_dispersao().", call. = FALSE)
  }

  # Na ANCOVA, as médias comparadas são as ajustadas: a figura é outra.
  if (inherits(resultado, "clara_ancova")) {
    stop("Na ANCOVA, a figura principal é grafico_retas_paralelas(): as médias ",
         "comparadas são as ajustadas pela covariável, e não as observadas.", call. = FALSE)
  }

  # Conferimos as escolhas antes de desenhar. Nas opções listadas no padrão
  # (que o Tab do RStudio mostra), sem escolha vale a primeira.
  haste <- escolher_opcao(haste, c("ic", "ep", "dp"), "haste")
  fonte <- escolher_opcao(fonte, c("sans", "serif"), "fonte")
  if (identical(cores, c("ocean", "cinza"))) cores <- "ocean"
  conferir_fracao(largura_barras, "largura_barras")
  conferir_fracao(altura_rotulo,  "altura_rotulo")
  conferir_sim_ou_nao(explicacao,       "explicacao")
  conferir_sim_ou_nao(mostrar_barras,   "mostrar_barras")
  conferir_sim_ou_nao(mostrar_pontos,   "mostrar_pontos")
  conferir_sim_ou_nao(mostrar_media_dp, "mostrar_media_dp")
  conferir_sim_ou_nao(mostrar_letras,   "mostrar_letras")
  vetor_cores <- escolher_cores(cores)

  # Sem rótulo informado aqui, valem os que a análise guardou.
  rotulo_resposta <- ou_entao(rotulo_resposta, resultado$nomes$rotulo_resposta)
  rotulo_grupos   <- ou_entao(rotulo_grupos,   resultado$nomes$rotulo_grupos)

  # As contagens: o modelo estima a média, e a haste é sempre o intervalo
  # (em clara_contagem.R).
  if (inherits(resultado, "clara_contagem")) {
    if (haste != "ic") {
      stop("Nas contagens, a haste é o intervalo de confiança do modelo: haste = \"ic\".",
           call. = FALSE)
    }
    return(grafico_medias_contagem(
      resultado, nome_resultado, rotulo_resposta,
      ou_entao(rotulo_grupos, resultado$nomes$rotulo_preditor), titulo, explicacao,
      mostrar_pontos, mostrar_media_dp, casas, mostrar_letras, vetor_cores, tamanho_texto,
      fonte, mostrar_codigo))
  }

  # Sem grupos (uma amostra ou pares), a figura é outra, sem letras
  # (em clara_medias_t.R).
  if (is.element(resultado$nomes$analise, analises_sem_grupos)) {
    return(grafico_medias_sem_grupos(
      resultado, nome_resultado, rotulo_resposta, titulo, explicacao, haste,
      mostrar_barras, largura_barras, mostrar_pontos, mostrar_media_dp, casas,
      vetor_cores, tamanho_texto, fonte, mostrar_codigo))
  }

  # Com mais de 8 grupos, a figura fica carregada: avisamos e sugerimos tabela.
  quantos_grupos <- nrow(resultado$resumo)
  if (quantos_grupos > 8) {
    warning("Com ", quantos_grupos, " grupos, a figura fica carregada e os rótulos ",
            "ficam pequenos e apertados. Considere mostrar as médias numa tabela ",
            "(resultado$resumo) e usar mostrar_media_dp = FALSE na figura.",
            call. = FALSE)
  }

  # Com muitos grupos, o rótulo fica em pé, para não invadir a coluna vizinha.
  # Deitado, fica ao lado do losango. Em pé, fica dentro da barra, no meio da
  # altura dela, lido de cima para baixo (-90 graus); sem barras, fica ao
  # lado do losango, na altura da média.
  angulo_rotulo <- ou_entao(angulo_rotulo,
                            dplyr::case_when(mostrar_barras & quantos_grupos > 6 ~ -90,
                                             .default = 0))
  deitado      <- angulo_rotulo == 0
  dentro_barra <- !deitado & mostrar_barras

  # Os limites da haste e o nome dela na explicação.
  limites <- list(
    ic = c("ic_inf",     "ic_sup",     paste0("IC ", resultado$nomes$confianca * 100, "% da média")),
    ep = c("media - ep", "media + ep", "média ± EP"),
    dp = c("media - dp", "media + dp", "média ± DP")
  )[[haste]]

  # A explicação do topo cita só as partes que aparecem na figura.
  ligar  <- mostrar_pontos && !is.null(resultado$nomes$individuo)
  # Com subamostras, os pontos pequenos são elas, e os grandes, a média da unidade.
  aninhar <- mostrar_pontos && !is.null(resultado$nomes$unidade)
  partes <- c(if (mostrar_pontos && !aninhar) "pontos: observações",
              if (aninhar) "pontos grandes: média de cada unidade; pequenos: subamostras",
              if (ligar) "linhas: o mesmo indivíduo",
              "losango: média",
              if (mostrar_media_dp) "rótulo: média ± DP",
              paste("hastes:", limites[3]))
  texto_explicacao <- paste0(paste(partes, collapse = "; "), ".",
                             if (mostrar_letras) "\\nLetras iguais: sem diferença significativa.")
  # Com as linhas dos indivíduos ou as unidades, a explicação é maior e ocupa mais uma linha.
  if (ligar || aninhar) texto_explicacao <- sub("; hastes", ";\\nhastes", texto_explicacao, fixed = TRUE)
  texto_explicacao <- paste0(toupper(substr(texto_explicacao, 1, 1)),
                             substring(texto_explicacao, 2))

  # O preparo: só os objetos que as camadas pedidas vão usar.
  t <- trechos_grafico_medias
  preparo <- c(
    if (mostrar_barras || mostrar_pontos) trecho_de_cores(vetor_cores),
    if (mostrar_pontos) if (aninhar) t$pontos_unidades else t$pontos,
    t$medias,
    if (mostrar_media_dp) t$media_dp,
    if (mostrar_letras && mostrar_pontos) t$altura_com_pontos,
    if (mostrar_letras && !mostrar_pontos) t$altura_sem_pontos
  )

  # Os textos da figura: título, explicação e eixos.
  linhas_labs <- c(
    if (!is.null(titulo)) "    title    = \"<<TITULO>>\",",
    if (explicacao) "    subtitle = \"<<EXPLICACAO>>\",",
    "    x        = \"<<ROTULO_GRUPOS>>\",",
    "    y        = \"<<ROTULO_RESPOSTA>>\""
  )

  # As camadas pedidas, na ordem em que se empilham, ligadas por +.
  camadas <- c(
    t$base,
    if (mostrar_barras) t$barras,
    if (ligar) trecho_linhas_individuos,
    if (aninhar) t$camada_unidades,
    if (mostrar_pontos && !aninhar) if (ligar) sem_espalhar(t$pontos_camada) else t$pontos_camada,
    t$haste,
    t$media,
    if (mostrar_media_dp) t$rotulo,
    if (mostrar_letras) t$letras,
    if (mostrar_pontos) t$escala_cor,
    if (mostrar_barras) t$escala_preenchimento,
    t$escala_x,
    t$escala_y,
    paste(c("  labs(", linhas_labs, "  )"), collapse = "\n"),
    t$tema
  )
  receita <- paste(c(trimws(preparo),
                     paste0("# A figura, camada por camada.\n",
                            paste(camadas, collapse = " +\n"))),
                   collapse = "\n\n")

  # Trocamos os marcadores pelos nomes e pelas escolhas desta figura.
  receita <- preencher_receita(receita, list(
    RESULTADO          = nome_resultado,
    RESPOSTA           = resultado$nomes$resposta,
    GRUPOS             = resultado$nomes$grupos,
    INDIVIDUO          = ou_entao(resultado$nomes$individuo, ""),
    UNIDADE            = ou_entao(resultado$nomes$unidade, ""),
    ROTULO_RESPOSTA    = rotulo_resposta,
    ROTULO_GRUPOS      = rotulo_grupos,
    TITULO             = ou_entao(titulo, ""),
    EXPLICACAO         = texto_explicacao,
    NOME_HASTE         = limites[3],
    HASTE_INF          = limites[1],
    HASTE_SUP          = limites[2],
    CASAS              = casas,
    ANGULO             = angulo_rotulo,
    Y_ROTULO           = dplyr::case_when(dentro_barra ~ paste("media *", altura_rotulo),
                                          .default     = "media"),
    LARGURA            = largura_barras,
    NUDGE_ROTULO       = dplyr::case_when(deitado & aninhar ~ largura_barras / 2 + 0.04,
                                          deitado      ~ 0.06,
                                          # Com as linhas dos indivíduos, os pontos ficam em coluna no
                                          # meio da barra: o rótulo vai para o lado dela.
                                          dentro_barra & (ligar | aninhar) ~ largura_barras / 2 + 0.08,
                                          dentro_barra ~ 0,
                                          .default     = 0.2),
    HJUST              = dplyr::case_when(deitado ~ 0, .default = 0.5),
    TAMANHO            = tamanho_texto,
    FAMILIA_TEXTO      = dplyr::case_when(fonte == "serif" ~ ", family = \"serif\"",
                                          .default         = ""),
    FAMILIA_TEMA       = dplyr::case_when(fonte == "serif" ~ ", base_family = \"serif\"",
                                          .default         = ""),
    TAMANHO_ROTULO     = round(3.6 * tamanho_texto / 12, 1),
    TAMANHO_LETRAS     = round(6 * tamanho_texto / 12, 1),
    TAMANHO_EXPLICACAO = round(10 * tamanho_texto / 12, 1),
    FOLGA_BAIXO        = dplyr::case_when(mostrar_barras ~ 0, .default = 0.05)
  ))

  # Rodamos a receita, mostrando o código antes, se o aluno pediu.
  executar_receita(
    receita        = receita,
    objetos        = rlang::set_names(list(resultado), nome_resultado),
    pacotes        = c("dplyr", "ggplot2"),
    mostrar_codigo = mostrar_codigo
  )
}

# Os trechos da receita de grafico_medias(). A função escolhe os que a
# figura pedida usa e os junta, na ordem, numa receita só.
trechos_grafico_medias <- list()

# Preparo: as observações de cada grupo.
trechos_grafico_medias$pontos <- "
# As observações de cada grupo.
pontos <- <<RESULTADO>>$dados"

# Preparo: as médias, com os limites da haste.
trechos_grafico_medias$medias <- "
# As médias de cada grupo, com os limites da haste (<<NOME_HASTE>>).
medias <- <<RESULTADO>>$resumo |>
  mutate(
    haste_inf = <<HASTE_INF>>,
    haste_sup = <<HASTE_SUP>>
  )"

# Preparo: o rótulo média ± DP.
trechos_grafico_medias$media_dp <- "
# O rótulo \"média ± DP\" de cada grupo, com vírgula decimal.
medias <- medias |>
  mutate(
    media_dp = paste(
      formatC(media, format = \"f\", digits = <<CASAS>>, decimal.mark = \",\"),
      \"±\",
      formatC(dp, format = \"f\", digits = <<CASAS>>, decimal.mark = \",\")
    )
  )"

# Preparo: a altura das letras, com e sem os pontos na figura.
trechos_grafico_medias$altura_com_pontos <- "
# Todas as letras na mesma altura, acima do ponto ou da haste mais alta.
altura_letras <- max(pontos$<<RESPOSTA>>, medias$haste_sup)"

trechos_grafico_medias$altura_sem_pontos <- "
# Todas as letras na mesma altura, acima da haste mais alta.
altura_letras <- max(medias$haste_sup)"

# Camadas da figura, uma por trecho.
trechos_grafico_medias$base <- "ggplot(medias, aes(x = <<GRUPOS>>))"

trechos_grafico_medias$barras <- "  geom_col(
    aes(y = media, fill = <<GRUPOS>>),
    width = <<LARGURA>>, alpha = 0.25
  )"

trechos_grafico_medias$pontos_camada <- "  geom_point(
    data     = pontos,
    aes(y = <<RESPOSTA>>, colour = <<GRUPOS>>),
    position = position_jitter(width = 0.08, height = 0, seed = 1),
    size     = 2.2,
    alpha    = 0.7
  )"

trechos_grafico_medias$haste <- "  geom_errorbar(
    aes(ymin = haste_inf, ymax = haste_sup),
    width = 0.08, linewidth = 0.8, colour = \"#0F3B5F\"
  )"

trechos_grafico_medias$media <- "  geom_point(aes(y = media), shape = 18, size = 4.4, colour = \"#0F3B5F\")"

trechos_grafico_medias$rotulo <- "  geom_text(
    aes(y = <<Y_ROTULO>>, label = media_dp),
    nudge_x = <<NUDGE_ROTULO>>, angle = <<ANGULO>>, hjust = <<HJUST>>, vjust = 0.5,
    size = <<TAMANHO_ROTULO>>, fontface = \"bold\", colour = \"#0F3B5F\"<<FAMILIA_TEXTO>>
  )"

trechos_grafico_medias$letras <- "  geom_text(
    aes(label = letra),
    y = altura_letras, vjust = -0.6,
    size = <<TAMANHO_LETRAS>>, fontface = \"bold\", colour = \"#0F3B5F\"<<FAMILIA_TEXTO>>
  )"

trechos_grafico_medias$escala_cor <- "  scale_colour_manual(values = cores, guide = \"none\")"

trechos_grafico_medias$escala_preenchimento <- "  scale_fill_manual(values = cores, guide = \"none\")"

trechos_grafico_medias$escala_x <- "  scale_x_discrete(expand = expansion(add = c(0.6, 0.9)))"

trechos_grafico_medias$escala_y <- "  scale_y_continuous(expand = expansion(mult = c(<<FOLGA_BAIXO>>, 0.15)))"

trechos_grafico_medias$tema <- "  theme_classic(base_size = <<TAMANHO>><<FAMILIA_TEMA>>) +
  theme(
    plot.title          = element_text(colour = \"#0F3B5F\"),
    plot.subtitle       = element_text(size = <<TAMANHO_EXPLICACAO>>, colour = \"grey30\"),
    plot.title.position = \"plot\"
  )"

# grafico_boxplot() ------------------------------------------------------------
#' Como se distribuem as observações em cada grupo?
#'
#' A figura da exploração, para olhar os dados antes de concluir. A caixa mostra a mediana e a metade central dos dados; os pontos são as observações. Caixas de alturas muito diferentes sugerem variâncias diferentes; pontos muito afastados merecem uma conferência na planilha. Serve às médias, às medianas e às medidas de descrever_variaveis(): aí, cada variável ganha um painel, o segundo grupo, uma cor, e um losango marca a média, se ela foi a medida escolhida. Em [comparar_variancias()], é a figura principal: uma barra ao lado de cada caixa mostra a média mais e menos um desvio padrão, e linhas tracejadas, o desvio padrão de referência, se houver.
#'
#' @param resultado o que comparar_medias(), comparar_medianas(), comparar_variancias() ou descrever_variaveis() devolveu
#' @param rotulo_resposta texto do eixo y; sem ele, vai o da análise
#' @param rotulo_grupos texto do eixo x; sem ele, vai o da análise
#' @param titulo título da figura (padrão: sem título)
#' @param explicacao TRUE (padrão) escreve no topo o que cada elemento mostra; FALSE tira, para a explicação ir para a legenda do artigo
#' @param tamanho_texto tamanho base do texto (padrão 12); a explicação acompanha
#' @param fonte "sans" (padrão; Arial no Windows) ou "serif" (Times New Roman no Windows), para todos os textos
#' @param mostrar_codigo TRUE imprime o código R antes do gráfico
#'
#' @return Devolve um gráfico do ggplot2; ajustes extras entram com +.
#'
#' @examples
#' # Peso seco de plantas sob três tratamentos (PlantGrowth, do R).
#' resultado <- PlantGrowth |>
#'   comparar_medias(resposta        = weight,
#'                   grupos          = group,
#'                   rotulo_resposta = "Peso seco (g)",
#'                   rotulo_grupos   = "Tratamento")
#'
#' resultado |>
#'   grafico_boxplot()
#'
#' @concept Comparar médias
#' @export
grafico_boxplot <- function(resultado,
                            rotulo_resposta = NULL,
                            rotulo_grupos   = NULL,
                            titulo          = NULL,
                            explicacao      = TRUE,
                            tamanho_texto   = 12,
                            fonte           = c("sans", "serif"),
                            mostrar_codigo  = FALSE) {

  # Guardamos o nome do resultado, como o aluno o chamou.
  nome_resultado <- nome_do_objeto(substitute(resultado), padrao = "resultado")

  # Conferimos as escolhas antes de desenhar.
  fonte <- escolher_opcao(fonte, c("sans", "serif"), "fonte")
  conferir_sim_ou_nao(explicacao, "explicacao")
  conferir_rotulo(titulo, "titulo")
  conferir_rotulo(rotulo_resposta, "rotulo_resposta")
  conferir_rotulo(rotulo_grupos, "rotulo_grupos")

  # A descrição tem o seu desenho: várias variáveis, até dois grupos ou nenhum.
  if (inherits(resultado, "clara_descricao")) {
    if (resultado$nomes$analise == "descricao_frequencias") {
      stop("grafico_boxplot() desenha medidas; a figura das frequências é grafico_proporcoes().",
           call. = FALSE)
    }
    return(boxplot_da_descricao(resultado, nome_resultado, rotulo_resposta, rotulo_grupos,
                                titulo, explicacao, tamanho_texto, fonte, mostrar_codigo))
  }

  # As variâncias também: a barra do desvio padrão ao lado de cada caixa.
  if (inherits(resultado, "clara_variancias")) {
    return(boxplot_das_variancias(resultado, nome_resultado, rotulo_resposta, rotulo_grupos,
                                  titulo, explicacao, tamanho_texto, fonte, mostrar_codigo))
  }

  # Na PERMANOVA, a caixa é a da distância de cada observação ao centro do seu
  # grupo: o espalhamento.
  permanova <- inherits(resultado, "clara_permanova")
  if (permanova) rotulo_resposta <- ou_entao(rotulo_resposta, "Distância ao centro do grupo")

  # Sem rótulo informado aqui, valem os que a análise guardou.
  rotulo_resposta <- ou_entao(rotulo_resposta, resultado$nomes$rotulo_resposta)
  rotulo_grupos   <- ou_entao(rotulo_grupos,   resultado$nomes$rotulo_grupos)

  # Sem grupos, não há caixas para comparar.
  if (is.element(ou_entao(resultado$nomes$analise, ""), analises_sem_grupos)) {
    stop("grafico_boxplot() compara grupos. Na amostra única e nos pares, ",
         "grafico_medias() já mostra cada observação, e grafico_qq() confere a normalidade.",
         call. = FALSE)
  }
  if (identical(resultado$nomes$analise, "wilcoxon_pareado")) {
    stop("grafico_boxplot() compara grupos. Nos pares, grafico_medianas() já mostra ",
         "cada observação, ligada à do mesmo indivíduo.", call. = FALSE)
  }

  # Com subamostras, uma caixa por unidade, num painel por grupo.
  com_unidades <- !is.null(resultado$nomes$unidade) && !permanova

  # Trocamos os marcadores pelos nomes desta análise.
  receita <- preencher_receita(if (com_unidades) receita_boxplot_unidades else receita_grafico_boxplot, list(
    RESULTADO       = nome_resultado,
    RESPOSTA        = if (permanova) "distancia_ao_centro" else resultado$nomes$resposta,
    GRUPOS          = resultado$nomes$grupos,
    ROTULO_RESPOSTA = rotulo_resposta,
    ROTULO_GRUPOS   = rotulo_grupos,
    TITULO          = if (is.null(titulo)) "NULL" else encodeString(titulo, quote = "\""),
    EXPLICACAO      = if (!explicacao) "NULL" else if (com_unidades)
      explicacao_do_boxplot_unidades else if (permanova) explicacao_do_boxplot_dispersao else explicacao_do_boxplot,
    # As distâncias da PERMANOVA costumam ser frações: vírgula decimal no eixo.
    VIRGULA_NO_EIXO = if (permanova)
      "\n  scale_y_continuous(labels = function(x) format(x, decimal.mark = \",\", trim = TRUE)) +" else "",
    TAMANHO         = tamanho_texto,
    TAMANHO_EXPLICACAO = round(10 * tamanho_texto / 12, 1),
    FAMILIA_TEMA    = if (fonte == "serif") ", base_family = \"serif\"" else ""
  ) |> c(marcadores_unidade(resultado)))

  # Rodamos a receita, mostrando o código antes, se o aluno pediu.
  executar_receita(
    receita        = receita,
    objetos        = rlang::set_names(list(resultado), nome_resultado),
    pacotes        = c("dplyr", "ggplot2"),
    mostrar_codigo = mostrar_codigo
  )
}

# O texto que explica a figura, no topo dela.
explicacao_do_boxplot <- "paste(\"Caixa: mediana e metade central dos dados; pontos: as observações.\",
                     \"Confira se as caixas têm alturas parecidas e se há pontos muito afastados.\",
                     sep = \"\\n\")"

explicacao_do_boxplot_dispersao <- "paste(\"Caixa: mediana e metade central das distâncias; pontos: as observações.\",
                     \"Quanto mais alta a caixa no eixo, mais espalhado é o grupo.\",
                     sep = \"\\n\")"

# A receita de grafico_boxplot(): caixas com as observações por cima.
receita_grafico_boxplot <- "
# Caixas com as observações por cima: mediana, metade central dos dados e
# cada observação de cada grupo.
ggplot(<<RESULTADO>>$dados, aes(x = <<GRUPOS>>, y = <<RESPOSTA>>)) +
  geom_boxplot(width = 0.5, outlier.shape = NA, colour = \"grey50\") +
  geom_point(
    position = position_jitter(width = 0.05, height = 0, seed = 1),
    size     = 1.5,
    alpha    = 0.5
  ) +
  labs(
    title    = <<TITULO>>,
    subtitle = <<EXPLICACAO>>,
    x        = \"<<ROTULO_GRUPOS>>\",
    y        = \"<<ROTULO_RESPOSTA>>\"
  ) +<<VIRGULA_NO_EIXO>>
  theme_classic(base_size = <<TAMANHO>><<FAMILIA_TEMA>>) +
  theme(plot.title          = element_text(colour = \"#0F3B5F\"),
        plot.subtitle       = element_text(size = <<TAMANHO_EXPLICACAO>>, colour = \"grey30\"),
        plot.title.position = \"plot\")"

# grafico_pares() --------------------------------------------------------------
#' Quais pares de grupos diferem, e por quanto?
#'
#' Cada linha compara dois grupos: o ponto é a diferença entre as médias e a haste, o seu intervalo de confiança. A linha tracejada vertical marca a diferença zero: haste que cruza a linha, sem diferença entre os dois grupos; haste toda de um lado, diferença. Em "B-A", a diferença é a média de B menos a média de A. Na ANOVA, os pares e os intervalos vêm do Tukey (do Games-Howell, na ANOVA de Welch); no teste t, há um par só, com o intervalo do próprio teste.
#'
#' @param resultado o que comparar_medias() devolveu
#' @param rotulo_resposta a resposta no texto do eixo x; sem ele, vai o de comparar_medias()
#' @param rotulo_grupos os grupos no texto do eixo y; sem ele, vai o de comparar_medias()
#' @param mostrar_codigo TRUE imprime o código R antes do gráfico
#'
#' @return Devolve um gráfico do ggplot2; ajustes extras entram com +. Com muitos grupos (10 grupos dão 45 pares), salve a figura mais alta.
#'
#' @examples
#' # Peso seco de plantas sob três tratamentos (PlantGrowth, do R).
#' resultado <- PlantGrowth |>
#'   comparar_medias(resposta        = weight,
#'                   grupos          = group,
#'                   rotulo_resposta = "Peso seco (g)",
#'                   rotulo_grupos   = "Tratamento")
#'
#' resultado |>
#'   grafico_pares()
#'
#' @concept Comparar médias
#' @export
grafico_pares <- function(resultado,
                          rotulo_resposta = NULL,
                          rotulo_grupos   = NULL,
                          mostrar_codigo  = FALSE) {

  # Guardamos o nome do resultado, como o aluno o chamou.
  nome_resultado <- nome_do_objeto(substitute(resultado), padrao = "resultado")

  # Sem rótulo informado aqui, valem os que a análise guardou.
  rotulo_resposta <- ou_entao(rotulo_resposta, resultado$nomes$rotulo_resposta)
  rotulo_grupos   <- ou_entao(rotulo_grupos,   resultado$nomes$rotulo_grupos)

  # No fatorial, as comparações têm dois fatores (e o desdobramento): a
  # figura dele é grafico_interacao().
  if (inherits(resultado, "clara_fatores")) {
    stop(paste("grafico_pares() desenha as comparações de um fator só. No fatorial,",
               "as comparações de Tukey estão em resultado$pares, e a figura é grafico_interacao()."),
         call. = FALSE)
  }

  # Este gráfico mostra diferenças entre médias, com IC.
  conferir_resultado(resultado, "clara_medias",
                     paste0("grafico_pares() mostra a diferença entre as médias de cada par.",
                            if (is.element(ou_entao(resultado$nomes$analise, ""), c("kruskal", "friedman")))
                              " As comparações de Dunn estão em resultado$pares."))

  # Sem grupos, não há pares de grupos: a diferença está em resultado$teste.
  if (is.element(resultado$nomes$analise, analises_sem_grupos)) {
    stop("grafico_pares() mostra a diferença entre grupos. Na amostra única e nos pares, ",
         "a diferença e o seu IC estão em resultado$teste.", call. = FALSE)
  }

  # Na ANOVA, os pares vêm do Tukey (ou do Games-Howell); no teste t, do
  # próprio teste.
  analise <- resultado$nomes$analise
  parte_pares <- dplyr::case_when(analise == "teste_t" ~ "teste", .default = "pares")
  metodo <- dplyr::case_when(
    analise == "anova"                ~ "Tukey",
    analise == "anova_blocos"         ~ "Tukey",
    analise == "anova_welch"          ~ "Games-Howell",
    analise == "subamostras"          ~ "Tukey, médias por unidade",
    analise == "medidas_repetidas"    ~ "t pareado, ajuste de Bonferroni",
    isTRUE(resultado$nomes$variancias_iguais) ~ "teste t de Student",
    .default                          = "teste t de Welch"
  )
  # No unilateral, o IC é aberto de um lado, e a figura tem receita própria:
  # a haste vai do limite até uma seta, que mostra o lado aberto.
  unilateral <- alternativa_do(resultado) != "bilateral"

  # Trocamos os marcadores pelos nomes desta análise.
  receita <- preencher_receita(if (unilateral) receita_grafico_pares_unilateral else
                                 receita_grafico_pares, list(
    RESULTADO       = nome_resultado,
    ROTULO_RESPOSTA = rotulo_resposta,
    ROTULO_GRUPOS   = rotulo_grupos,
    NIVEL           = resultado$nomes$confianca * 100,
    PARTE_PARES     = parte_pares,
    METODO          = metodo
  ))

  # Rodamos a receita, mostrando o código antes, se o aluno pediu.
  executar_receita(
    receita        = receita,
    objetos        = rlang::set_names(list(resultado), nome_resultado),
    pacotes        = c("dplyr", "ggplot2"),
    mostrar_codigo = mostrar_codigo
  )
}

# A receita de grafico_pares(): a diferença de cada par, com o IC.
receita_grafico_pares <- "
# As comparações entre pares, na ordem da tabela, de cima para baixo.
# Em \"B-A\", a diferença é a média de B menos a média de A.
pares <- <<RESULTADO>>$<<PARTE_PARES>> |>
  mutate(comparacao = factor(comparacao, levels = rev(comparacao)))

# Ponto: a diferença; haste: o IC; linha tracejada: a diferença zero.
ggplot(pares, aes(x = diferenca, y = comparacao)) +
  geom_vline(xintercept = 0, linetype = \"dashed\", colour = \"grey60\") +
  geom_errorbar(
    aes(xmin = ic_inf, xmax = ic_sup),
    width = 0.2, linewidth = 0.8, colour = \"#2E7D8F\", orientation = \"y\"
  ) +
  geom_point(size = 3, colour = \"#0F3B5F\") +
  labs(
    title = paste(\"Ponto: diferença entre as médias do par; haste: IC <<NIVEL>>% (<<METODO>>).\",
                  \"Linha tracejada: diferença zero. Haste que cruza a linha: sem diferença entre os dois grupos.\",
                  sep = \"\\n\"),
    x     = \"Diferença entre as médias, <<ROTULO_RESPOSTA>>\",
    y     = \"<<ROTULO_GRUPOS>>\"
  ) +
  theme_classic(base_size = 12) +
  theme(plot.title = element_text(size = 10, colour = \"grey30\"),
        plot.title.position = \"plot\")"

# A receita de grafico_pares() no teste t unilateral. O IC vai do limite
# calculado até o infinito (+Inf ou -Inf), que não cabe num gráfico: a
# haste sai do limite, passa pela diferença e termina numa seta.
receita_grafico_pares_unilateral <- "
# A comparação do teste t. O lado aberto do IC (+Inf ou -Inf) vira uma
# seta: ela vai além da diferença, o dobro da distância até o limite.
pares <- <<RESULTADO>>$<<PARTE_PARES>> |>
  mutate(
    limite = if_else(is.infinite(ic_sup), ic_inf, ic_sup),
    seta   = diferenca + 2 * (diferenca - limite)
  )

# Ponto: a diferença; haste: do limite até a seta; linha tracejada: zero.
ggplot(pares, aes(x = diferenca, y = comparacao)) +
  geom_vline(xintercept = 0, linetype = \"dashed\", colour = \"grey60\") +
  geom_errorbar(
    aes(xmin = limite, xmax = limite),
    width = 0.2, linewidth = 0.8, colour = \"#2E7D8F\", orientation = \"y\"
  ) +
  geom_segment(
    aes(x = limite, xend = seta, yend = comparacao),
    linewidth = 0.8, colour = \"#2E7D8F\",
    arrow = arrow(length = unit(0.3, \"cm\"))
  ) +
  geom_point(size = 3, colour = \"#0F3B5F\") +
  labs(
    title = paste(\"Ponto: diferença entre as médias; haste: IC <<NIVEL>>% unilateral (<<METODO>>),\",
                  \"do limite até o infinito, no sentido da seta.\",
                  \"Linha tracejada: diferença zero. Haste que cruza a linha: sem evidência no sentido da hipótese.\",
                  sep = \"\\n\"),
    x     = \"Diferença entre as médias, <<ROTULO_RESPOSTA>>\",
    y     = \"<<ROTULO_GRUPOS>>\"
  ) +
  theme_classic(base_size = 12) +
  theme(plot.title = element_text(size = 10, colour = \"grey30\"),
        plot.title.position = \"plot\")"


# As receitas das médias para qualquer análise ---------------------------------
#
# medir_efeito(), escrever_resultados(), grafico_residuos() e grafico_qq()
# moram em clara_qualquer_analise.R e escolhem a receita pela análise feita.
# Estas são as receitas da ANOVA e do teste t.

# ANOVA: η² e ω² com intervalo de confiança, e a leitura de Cohen.
receitas_efeito$anova <- "
# Tamanho de efeito da ANOVA, com intervalo de confiança.
# alternative = \"two.sided\" dá um intervalo com os dois limites, como o do
# d de Cohen no teste t; sem ele, o limite de cima sairia sempre 1.
eta   <- eta_squared(<<RESULTADO>>$modelo,
                     partial     = FALSE,
                     ci          = <<CONFIANCA>>,
                     alternative = \"two.sided\")
omega <- omega_squared(<<RESULTADO>>$modelo,
                       partial     = FALSE,
                       ci          = <<CONFIANCA>>,
                       alternative = \"two.sided\")

tibble(
  medida = c(\"η²\", \"ω²\"),
  valor  = c(eta$Eta2, omega$Omega2),
  ic_inf = c(eta$CI_low, omega$CI_low),
  ic_sup = c(eta$CI_high, omega$CI_high)
) |>
  mutate(leitura = case_when(
    valor < 0.01 ~ \"muito pequeno\",
    valor < 0.06 ~ \"pequeno\",
    valor < 0.14 ~ \"médio\",
    .default     = \"grande\"
  ))"

# ANOVA de Welch: ω² aproximado, convertido do F de Welch, com intervalo.
receitas_efeito$anova_welch <- "
# Tamanho de efeito da ANOVA de Welch: ω² aproximado, convertido do F e dos
# graus de liberdade do Welch. É uma aproximação: o η² clássico supõe
# variâncias iguais e por isso não entra aqui. O intervalo também é
# aproximado; alternative = \"two.sided\" dá os dois limites.
welch <- <<RESULTADO>>$anova
omega <- F_to_omega2(f           = welch$f[1],
                     df          = welch$gl[1],
                     df_error    = welch$gl[2],
                     ci          = <<CONFIANCA>>,
                     alternative = \"two.sided\")

tibble(
  medida = \"ω² aproximado (Welch)\",
  valor  = omega$Omega2_partial,
  ic_inf = omega$CI_low,
  ic_sup = omega$CI_high
) |>
  mutate(leitura = case_when(
    valor < 0.01 ~ \"muito pequeno\",
    valor < 0.06 ~ \"pequeno\",
    valor < 0.14 ~ \"médio\",
    .default     = \"grande\"
  ))"

# Teste t: d de Cohen e g de Hedges com intervalo, e a leitura de Cohen.
receitas_efeito$teste_t <- "
# Tamanho de efeito do teste t, com intervalo de confiança.
# pooled_sd = TRUE junta os DPs dos grupos, como o Student; FALSE não junta,
# como o Welch.
d <- cohens_d(<<RESPOSTA>> ~ <<GRUPOS>>,
              data      = <<RESULTADO>>$dados,
              pooled_sd = <<VARIANCIAS_IGUAIS>>,
              ci        = <<CONFIANCA>>)
g <- hedges_g(<<RESPOSTA>> ~ <<GRUPOS>>,
              data      = <<RESULTADO>>$dados,
              pooled_sd = <<VARIANCIAS_IGUAIS>>,
              ci        = <<CONFIANCA>>)

tibble(
  medida = c(\"d de Cohen\", \"g de Hedges\"),
  valor  = c(d$Cohens_d, g$Hedges_g),
  ic_inf = c(d$CI_low, g$CI_low),
  ic_sup = c(d$CI_high, g$CI_high)
) |>
  mutate(leitura = case_when(
    abs(valor) < 0.2 ~ \"muito pequeno\",
    abs(valor) < 0.5 ~ \"pequeno\",
    abs(valor) < 0.8 ~ \"médio\",
    .default         = \"grande\"
  ))"

# ANOVA: amostra, F, η² e ω², Tukey, pressupostos, alerta, poder e síntese.
receitas_textos$anova <- "
# 1. Números com vírgula decimal, e o p como se escreve em texto científico.
com_virgula <- function(x, casas = 2) {
  formatC(x, format = \"f\", digits = casas, decimal.mark = \",\")
}
texto_p <- function(p) {
  case_when(p < 0.001 ~ \"*p* < 0,001\",
            .default  = paste(\"*p* =\", com_virgula(p, 3)))
}

# 2. As peças do resultado que as frases usam.
alfa         <- <<ALFA>>
amostra      <- <<RESULTADO>>$amostra
resumo       <- <<RESULTADO>>$resumo
linha_f      <- <<RESULTADO>>$anova[1, ]
gl_residuos  <- <<RESULTADO>>$anova$gl[2]
pares        <- <<RESULTADO>>$pares
pressupostos <- <<RESULTADO>>$pressupostos

# 3. A amostra: quantas observações entraram e quantas ficaram de fora.
excluidas <- case_when(
  amostra$excluidas == 0 ~ \"nenhuma foi excluída\",
  amostra$excluidas == 1 ~ \"1 foi excluída por não ter resposta ou grupo\",
  .default = paste(amostra$excluidas,
                   \"foram excluídas por não terem resposta ou grupo\")
)
texto_amostra <- case_when(
  amostra$excluidas == 0 ~
    paste0(\"O conjunto final de dados reuniu \", amostra$usadas, \" observações, \",
           \"distribuídas entre os \", nrow(resumo), \" grupos de <<ROTULO_GRUPOS>>.\"),
  .default =
    paste0(\"De \", amostra$total, \" observações, \", excluidas, \"; o conjunto final \",
           \"reuniu \", amostra$usadas, \", distribuídas entre os \", nrow(resumo),
           \" grupos de <<ROTULO_GRUPOS>>.\")
)

# 4. A ANOVA numa frase, com a conclusão escrita conforme o p.
evidencia <- case_when(
  linha_f$p <  alfa ~ \"houve evidência de diferença entre as médias\",
  linha_f$p >= alfa ~ \"não houve evidência de diferença entre as médias\"
)
efeito_global <- case_when(
  linha_f$p <  alfa ~ \"revelou\",
  linha_f$p >= alfa ~ \"não revelou\"
)
# A tabela da ANOVA citada logo depois do F, quando há uma no relatório.
tabela_anova <- \"<<TABELA_ANOVA>>\"
citacao <- if_else(nzchar(tabela_anova), paste0(\" (\", tabela_anova, \")\"), \"\")
texto_teste <- str_glue(
  \"A análise de variância {efeito_global} efeito estatisticamente significativo \",
  \"de <<ROTULO_GRUPOS>> sobre <<ROTULO_RESPOSTA>> \",
  \"(*F*({linha_f$gl}, {gl_residuos}) = {com_virgula(linha_f$f)}; {texto_p(linha_f$p)})\",
  \"{citacao}.\"
)

# 5. Tamanho de efeito, com a leitura de Cohen.
eta2   <- eta_squared(<<RESULTADO>>$modelo, partial = FALSE)$Eta2
omega2 <- omega_squared(<<RESULTADO>>$modelo, partial = FALSE)$Omega2
classe <- case_when(
  eta2 < 0.01 ~ \"muito pequeno\",
  eta2 < 0.06 ~ \"pequeno\",
  eta2 < 0.14 ~ \"médio\",
  .default    = \"grande\"
)
texto_efeito <- str_glue(
  \"O tamanho de efeito foi classificado como {classe} pelos critérios de \",
  \"referência de Cohen (η² = {com_virgula(eta2, 3)}; ω² = {com_virgula(omega2, 3)}).\"
)

# 6. Tukey: quais pares de grupos diferiram.
diferentes <- pares |>
  filter(p_ajustado < alfa) |>
  mutate(frase = paste0(str_replace(comparacao, \"-\", \" e \"),
                        \" (\", texto_p(p_ajustado), \")\"))
texto_comparacoes <- case_when(
  linha_f$p >= alfa ~
    \"Como a ANOVA não indicou diferença global, as comparações de Tukey servem só para descrição.\",
  nrow(diferentes) == 0 ~
    \"Pelo teste de Tukey, nenhum par de grupos diferiu ao nível adotado, apesar da diferença global indicada pela ANOVA.\",
  nrow(diferentes) == 1 ~
    paste0(\"Pelo teste de Tukey, só diferiram \", diferentes$frase[1],
           \".\"),
  .default =
    paste0(\"Pelo teste de Tukey, diferiram os pares \",
           paste(diferentes$frase, collapse = \"; \"),
           \".\")
)

# 6b. O destaque: o grupo que a pesquisa busca (a maior ou a menor média) ou
#     o grupo de referência (controle), e de quais grupos ele diferiu, do
#     mais distante ao mais próximo. O pesquisador revisa a redação.
destacar <- \"<<DESTACAR>>\"
modo_referencia <- !is.element(destacar, c(\"maior\", \"menor\"))
e_lista <- function(x) {
  case_when(length(x) <= 1 ~ paste(x, collapse = \"\"),
            .default = paste(paste(x[-length(x)], collapse = \", \"), \"e\", x[length(x)]))
}
media_dp <- function(grupo) {
  linha <- resumo[as.character(resumo$<<GRUPOS>>) == grupo, ]
  paste(com_virgula(linha$media, <<CASAS>>), \"±\", com_virgula(linha$dp, <<CASAS>>))
}
nomes_grupos <- as.character(resumo$<<GRUPOS>>)
grupo_destaque <- case_when(
  destacar == \"maior\" ~ nomes_grupos[which.max(resumo$media)],
  destacar == \"menor\" ~ nomes_grupos[which.min(resumo$media)],
  .default            = destacar
)
media_destaque <- resumo$media[nomes_grupos == grupo_destaque]
outros <- pares |>
  mutate(grupo_1 = str_remove(comparacao, \"-.*$\"),
         grupo_2 = str_remove(comparacao, \"^[^-]*-\")) |>
  filter(grupo_1 == grupo_destaque | grupo_2 == grupo_destaque) |>
  mutate(outro = if_else(grupo_1 == grupo_destaque, grupo_2, grupo_1)) |>
  left_join(tibble(outro = nomes_grupos, media = resumo$media), by = \"outro\") |>
  arrange(desc(abs(media - media_destaque)))
diferiram <- outros |> filter(p_ajustado <  alfa)
iguais    <- outros |> filter(p_ajustado >= alfa)
com_direcao <- paste0(diferiram$outro, \" (\", vapply(diferiram$outro, media_dp, character(1)),
                      \", média \", if_else(diferiram$media > media_destaque, \"maior\", \"menor\"), \")\")
verbo <- if_else(nrow(diferiram) == 1, \"diferiu\", \"diferiram\")
trecho_iguais <- if_else(nrow(iguais) > 0,
                         paste0(\" Não diferiu de \", e_lista(iguais$outro), \".\"), \"\")
trecho_iguais_ref <- if_else(nrow(iguais) > 0,
                             paste0(\" Sem diferença em relação a ele: \", e_lista(iguais$outro), \".\"), \"\")
texto_destaque <- case_when(
  modo_referencia & linha_f$p >= alfa ~
    paste0(\"Sem diferença global entre os grupos, a média de <<ROTULO_RESPOSTA>> no grupo de \",
           \"referência \", grupo_destaque, \" foi \", media_dp(grupo_destaque), \" (média ± DP).\"),
  modo_referencia & nrow(diferiram) == 0 ~
    paste0(\"Nenhum grupo diferiu do grupo de referência \", grupo_destaque, \" (\",
           media_dp(grupo_destaque), \"; média ± DP).\"),
  modo_referencia ~
    paste0(\"Em comparação com o grupo de referência \", grupo_destaque, \" (\",
           media_dp(grupo_destaque), \"; média ± DP), \", verbo, \" \", e_lista(com_direcao),
           \".\", trecho_iguais_ref),
  linha_f$p >= alfa ~
    paste0(\"As médias de <<ROTULO_RESPOSTA>> foram de \",
           com_virgula(min(resumo$media), <<CASAS>>), \" (\", nomes_grupos[which.min(resumo$media)],
           \") a \", com_virgula(max(resumo$media), <<CASAS>>), \" (\",
           nomes_grupos[which.max(resumo$media)], \"), sem diferença entre os grupos.\"),
  nrow(diferiram) == 0 ~
    paste0(\"O grupo \", grupo_destaque, \" teve a \", destacar, \" média de <<ROTULO_RESPOSTA>>: \",
           media_dp(grupo_destaque), \" (média ± DP), mas não diferiu dos demais grupos.\"),
  .default =
    paste0(\"O grupo \", grupo_destaque, \" teve a \", destacar, \" média de <<ROTULO_RESPOSTA>>: \",
           media_dp(grupo_destaque), \" (média ± DP) e diferiu de \", e_lista(diferiram$outro),
           \".\", trecho_iguais)
)

# 6c. A nota da tabela de médias e a legenda da figura principal. A haste
#     é a mesma de grafico_medias(): \"ic\", \"ep\" ou \"dp\".
haste <- \"<<HASTE>>\"
texto_haste <- case_when(
  haste == \"ic\" ~ \"os intervalos de confiança de <<NIVEL>>% das médias\",
  haste == \"ep\" ~ \"os erros padrão das médias\",
  .default      = \"os desvios padrão dos grupos\"
)
texto_nota_tabela <- str_glue(
  \"Médias seguidas pela mesma letra não diferem entre si pelo teste de \",
  \"Tukey ao nível de {com_virgula(100 * alfa, 0)}% de significância \",
  \"(α = {com_virgula(alfa)}). DP: desvio padrão; IC: intervalo de confiança \",
  \"de <<NIVEL>>% da média.\"
)
texto_legenda_figura <- str_glue(
  \"Comparação entre os grupos de <<ROTULO_GRUPOS>> quanto a <<ROTULO_RESPOSTA>>. \",
  \"As alturas das barras e os losangos representam as médias dos grupos; os \",
  \"pontos representam as observações individuais. As barras de erro indicam \",
  \"{texto_haste}. Os valores inscritos nas barras correspondem à média ± desvio \",
  \"padrão (DP). Grupos que compartilham pelo menos uma letra não diferem \",
  \"significativamente entre si pelo teste de Tukey (α = {com_virgula(alfa)}).\"
)

# 7. Pressupostos: o que cada teste mostrou, sem transformar p alto em prova.
frases <- pressupostos |>
  mutate(
    avaliacao = case_when(p >= alfa ~ \"sem evidência contra o pressuposto\",
                          .default  = \"o teste rejeitou o pressuposto\"),
    frase = str_glue(\"{pressuposto}, pelo {teste} (estatística = \",
                     \"{com_virgula(estatistica, 3)}; {texto_p(p)}): {avaliacao}.\")
  )
texto_pressupostos <- paste(
  paste(frases$frase, collapse = \" \"),
  \"Esses testes não comprovam os pressupostos; os gráficos dos resíduos e o delineamento completam a avaliação.\"
)

# 8. Alerta: o que pede cuidado antes de concluir. Com todos os grupos
#    grandes (regra prática: 30 ou mais), a ANOVA é pouco sensível a
#    desvios moderados da normalidade.
p_levene  <- pressupostos$p[pressupostos$teste == \"Levene\"]
p_shapiro <- pressupostos$p[pressupostos$teste == \"Shapiro-Wilk\"]
razao_dp  <- max(resumo$dp) / min(resumo$dp)
texto_alerta <- case_when(
  any(p_levene < alfa) ~
    paste0(\"As variâncias diferiram entre os grupos (o maior desvio padrão é \",
           com_virgula(razao_dp, 1), \" vezes o menor). Antes de concluir, \",
           \"compare com a ANOVA de Welch, que não supõe variâncias iguais (variancias_iguais = FALSE).\"),
  any(p_shapiro < alfa) & min(resumo$n) >= 30 ~
    paste0(\"Os resíduos se afastaram da normalidade, mas com todos os grupos grandes \",
           \"(30 ou mais observações) a ANOVA é pouco sensível a esse desvio. Confira no \",
           \"gráfico Q-Q se não há assimetria forte ou valores extremos.\"),
  any(p_shapiro < alfa) ~
    paste0(\"Os resíduos se afastaram da normalidade. Avalie o tamanho do desvio \",
           \"no gráfico Q-Q e, se for preciso, uma alternativa como o teste de Kruskal-Wallis.\"),
  .default =
    \"Os testes formais não detectaram os desvios examinados, mas os gráficos e o delineamento continuam necessários.\"
)

# 9. Poder do teste: só entra no texto quando muda a leitura, isto é, sem
#    evidência e com poder abaixo de 80%. pwr.anova.test() supõe grupos do
#    mesmo tamanho; usamos o n médio por grupo.
poder <- pwr.anova.test(
  k         = nrow(resumo),
  n         = mean(resumo$n),
  f         = sqrt(eta2 / (1 - eta2)),
  sig.level = alfa
)$power
texto_poder <- case_when(
  linha_f$p >= alfa & poder < 0.80 ~
    paste0(\"A ausência de evidência não deve ser lida como ausência de efeito: \",
           \"para o tamanho de efeito observado, o poder do teste foi de apenas \",
           com_virgula(100 * poder, 0), \"%. Uma amostra maior daria mais segurança à conclusão.\"),
  .default = \"\"
)

# 10. Síntese: o resultado principal numa frase só.
texto_sintese <- str_glue(
  \"Na amostra de {amostra$usadas} observações em {nrow(resumo)} grupos, {evidencia} \",
  \"(*F*({linha_f$gl}, {gl_residuos}) = {com_virgula(linha_f$f)}; {texto_p(linha_f$p)}; \",
  \"η² = {com_virgula(eta2, 3)}). A interpretação deve considerar os pressupostos e o delineamento.\"
)

# 11. Todas as frases, numa lista com partes nomeadas.
list(
  amostra      = texto_amostra,
  teste        = texto_teste,
  efeito       = texto_efeito,
  comparacoes  = texto_comparacoes,
  destaque     = texto_destaque,
  pressupostos = texto_pressupostos,
  alerta       = texto_alerta,
  poder        = texto_poder,
  sintese      = texto_sintese,
  nota_tabela  = texto_nota_tabela,
  legenda_figura = texto_legenda_figura
) |>
  lapply(as.character)"

# ANOVA de Welch: amostra, F de Welch, ω² aproximado, Games-Howell,
# pressupostos, alerta, poder e síntese.
receitas_textos$anova_welch <- "
# 1. Números com vírgula decimal, e o p como se escreve em texto científico.
com_virgula <- function(x, casas = 2) {
  formatC(x, format = \"f\", digits = casas, decimal.mark = \",\")
}
texto_p <- function(p) {
  case_when(p < 0.001 ~ \"*p* < 0,001\",
            .default  = paste(\"*p* =\", com_virgula(p, 3)))
}

# 2. As peças do resultado que as frases usam.
alfa         <- <<ALFA>>
amostra      <- <<RESULTADO>>$amostra
resumo       <- <<RESULTADO>>$resumo
linha_f      <- <<RESULTADO>>$anova[1, ]
gl_residuos  <- <<RESULTADO>>$anova$gl[2]
pares        <- <<RESULTADO>>$pares
pressupostos <- <<RESULTADO>>$pressupostos

# 3. A amostra: quantas observações entraram e quantas ficaram de fora.
excluidas <- case_when(
  amostra$excluidas == 0 ~ \"nenhuma foi excluída\",
  amostra$excluidas == 1 ~ \"1 foi excluída por não ter resposta ou grupo\",
  .default = paste(amostra$excluidas,
                   \"foram excluídas por não terem resposta ou grupo\")
)
texto_amostra <- case_when(
  amostra$excluidas == 0 ~
    paste0(\"O conjunto final de dados reuniu \", amostra$usadas, \" observações, \",
           \"distribuídas entre os \", nrow(resumo), \" grupos de <<ROTULO_GRUPOS>>.\"),
  .default =
    paste0(\"De \", amostra$total, \" observações, \", excluidas, \"; o conjunto final \",
           \"reuniu \", amostra$usadas, \", distribuídas entre os \", nrow(resumo),
           \" grupos de <<ROTULO_GRUPOS>>.\")
)

# 4. A ANOVA de Welch numa frase. O gl do denominador leva casas decimais,
#    por causa da correção de Welch.
evidencia <- case_when(
  linha_f$p <  alfa ~ \"houve evidência de diferença entre as médias\",
  linha_f$p >= alfa ~ \"não houve evidência de diferença entre as médias\"
)
efeito_global <- case_when(
  linha_f$p <  alfa ~ \"revelou\",
  linha_f$p >= alfa ~ \"não revelou\"
)
# A tabela da ANOVA citada logo depois do F, quando há uma no relatório.
tabela_anova <- \"<<TABELA_ANOVA>>\"
citacao <- if_else(nzchar(tabela_anova), paste0(\" (\", tabela_anova, \")\"), \"\")
gl_texto <- paste0(linha_f$gl, \"; \", com_virgula(gl_residuos))
texto_teste <- str_glue(
  \"A análise de variância de Welch, que não supõe variâncias iguais, \",
  \"{efeito_global} efeito estatisticamente significativo de <<ROTULO_GRUPOS>> \",
  \"sobre <<ROTULO_RESPOSTA>> (*F*({gl_texto}) = {com_virgula(linha_f$f)}; \",
  \"{texto_p(linha_f$p)}){citacao}.\"
)

# 5. Tamanho de efeito: ω² aproximado, convertido do F de Welch.
omega2 <- F_to_omega2(f = linha_f$f, df = linha_f$gl, df_error = gl_residuos)$Omega2_partial
classe <- case_when(
  omega2 < 0.01 ~ \"muito pequeno\",
  omega2 < 0.06 ~ \"pequeno\",
  omega2 < 0.14 ~ \"médio\",
  .default      = \"grande\"
)
texto_efeito <- str_glue(
  \"O tamanho de efeito foi classificado como {classe} pelos critérios de \",
  \"referência de Cohen (ω² aproximado = {com_virgula(omega2, 3)}, convertido \",
  \"do *F* de Welch).\"
)

# 6. Games-Howell: quais pares de grupos diferiram. Com menos de 6
#    observações num grupo, o teste fica menos confiável: avisamos.
diferentes <- pares |>
  filter(p_ajustado < alfa) |>
  mutate(frase = paste0(str_replace(comparacao, \"-\", \" e \"),
                        \" (\", texto_p(p_ajustado), \")\"))
pequenos <- as.character(resumo$<<GRUPOS>>[resumo$n < 6])
aviso_pequenos <- case_when(
  length(pequenos) == 0 ~ \"\",
  length(pequenos) == nrow(resumo) ~
    \" Com menos de seis observações em cada grupo, essas comparações pedem cautela.\",
  .default = paste0(\" Com menos de seis observações em \",
                    paste(pequenos, collapse = \", \"),
                    \", essas comparações pedem cautela.\")
)
texto_comparacoes <- paste0(case_when(
  linha_f$p >= alfa ~
    \"Como a ANOVA de Welch não indicou diferença global, as comparações de Games-Howell servem só para descrição.\",
  nrow(diferentes) == 0 ~
    \"Pelo teste de Games-Howell, nenhum par de grupos diferiu ao nível adotado, apesar da diferença global indicada pela ANOVA de Welch.\",
  nrow(diferentes) == 1 ~
    paste0(\"Pelo teste de Games-Howell, só diferiram \", diferentes$frase[1],
           \".\"),
  .default =
    paste0(\"Pelo teste de Games-Howell, diferiram os pares \",
           paste(diferentes$frase, collapse = \"; \"),
           \".\")
), aviso_pequenos)

# 6b. O destaque: o grupo que a pesquisa busca (a maior ou a menor média) ou
#     o grupo de referência (controle), e de quais grupos ele diferiu, do
#     mais distante ao mais próximo. O pesquisador revisa a redação.
destacar <- \"<<DESTACAR>>\"
modo_referencia <- !is.element(destacar, c(\"maior\", \"menor\"))
e_lista <- function(x) {
  case_when(length(x) <= 1 ~ paste(x, collapse = \"\"),
            .default = paste(paste(x[-length(x)], collapse = \", \"), \"e\", x[length(x)]))
}
media_dp <- function(grupo) {
  linha <- resumo[as.character(resumo$<<GRUPOS>>) == grupo, ]
  paste(com_virgula(linha$media, <<CASAS>>), \"±\", com_virgula(linha$dp, <<CASAS>>))
}
nomes_grupos <- as.character(resumo$<<GRUPOS>>)
grupo_destaque <- case_when(
  destacar == \"maior\" ~ nomes_grupos[which.max(resumo$media)],
  destacar == \"menor\" ~ nomes_grupos[which.min(resumo$media)],
  .default            = destacar
)
media_destaque <- resumo$media[nomes_grupos == grupo_destaque]
outros <- pares |>
  mutate(grupo_1 = str_remove(comparacao, \"-.*$\"),
         grupo_2 = str_remove(comparacao, \"^[^-]*-\")) |>
  filter(grupo_1 == grupo_destaque | grupo_2 == grupo_destaque) |>
  mutate(outro = if_else(grupo_1 == grupo_destaque, grupo_2, grupo_1)) |>
  left_join(tibble(outro = nomes_grupos, media = resumo$media), by = \"outro\") |>
  arrange(desc(abs(media - media_destaque)))
diferiram <- outros |> filter(p_ajustado <  alfa)
iguais    <- outros |> filter(p_ajustado >= alfa)
com_direcao <- paste0(diferiram$outro, \" (\", vapply(diferiram$outro, media_dp, character(1)),
                      \", média \", if_else(diferiram$media > media_destaque, \"maior\", \"menor\"), \")\")
verbo <- if_else(nrow(diferiram) == 1, \"diferiu\", \"diferiram\")
trecho_iguais <- if_else(nrow(iguais) > 0,
                         paste0(\" Não diferiu de \", e_lista(iguais$outro), \".\"), \"\")
trecho_iguais_ref <- if_else(nrow(iguais) > 0,
                             paste0(\" Sem diferença em relação a ele: \", e_lista(iguais$outro), \".\"), \"\")
texto_destaque <- case_when(
  modo_referencia & linha_f$p >= alfa ~
    paste0(\"Sem diferença global entre os grupos, a média de <<ROTULO_RESPOSTA>> no grupo de \",
           \"referência \", grupo_destaque, \" foi \", media_dp(grupo_destaque), \" (média ± DP).\"),
  modo_referencia & nrow(diferiram) == 0 ~
    paste0(\"Nenhum grupo diferiu do grupo de referência \", grupo_destaque, \" (\",
           media_dp(grupo_destaque), \"; média ± DP).\"),
  modo_referencia ~
    paste0(\"Em comparação com o grupo de referência \", grupo_destaque, \" (\",
           media_dp(grupo_destaque), \"; média ± DP), \", verbo, \" \", e_lista(com_direcao),
           \".\", trecho_iguais_ref),
  linha_f$p >= alfa ~
    paste0(\"As médias de <<ROTULO_RESPOSTA>> foram de \",
           com_virgula(min(resumo$media), <<CASAS>>), \" (\", nomes_grupos[which.min(resumo$media)],
           \") a \", com_virgula(max(resumo$media), <<CASAS>>), \" (\",
           nomes_grupos[which.max(resumo$media)], \"), sem diferença entre os grupos.\"),
  nrow(diferiram) == 0 ~
    paste0(\"O grupo \", grupo_destaque, \" teve a \", destacar, \" média de <<ROTULO_RESPOSTA>>: \",
           media_dp(grupo_destaque), \" (média ± DP), mas não diferiu dos demais grupos.\"),
  .default =
    paste0(\"O grupo \", grupo_destaque, \" teve a \", destacar, \" média de <<ROTULO_RESPOSTA>>: \",
           media_dp(grupo_destaque), \" (média ± DP) e diferiu de \", e_lista(diferiram$outro),
           \".\", trecho_iguais)
)

# 6c. A nota da tabela de médias e a legenda da figura principal. A haste
#     é a mesma de grafico_medias(): \"ic\", \"ep\" ou \"dp\".
haste <- \"<<HASTE>>\"
texto_haste <- case_when(
  haste == \"ic\" ~ \"os intervalos de confiança de <<NIVEL>>% das médias\",
  haste == \"ep\" ~ \"os erros padrão das médias\",
  .default      = \"os desvios padrão dos grupos\"
)
texto_nota_tabela <- str_glue(
  \"Médias seguidas pela mesma letra não diferem entre si pelo teste de \",
  \"Games-Howell ao nível de {com_virgula(100 * alfa, 0)}% de significância \",
  \"(α = {com_virgula(alfa)}). DP: desvio padrão; IC: intervalo de confiança \",
  \"de <<NIVEL>>% da média.\"
)
texto_legenda_figura <- str_glue(
  \"Comparação entre os grupos de <<ROTULO_GRUPOS>> quanto a <<ROTULO_RESPOSTA>>. \",
  \"As alturas das barras e os losangos representam as médias dos grupos; os \",
  \"pontos representam as observações individuais. As barras de erro indicam \",
  \"{texto_haste}. Os valores inscritos nas barras correspondem à média ± desvio \",
  \"padrão (DP). Grupos que compartilham pelo menos uma letra não diferem \",
  \"significativamente entre si pelo teste de Games-Howell (α = {com_virgula(alfa)}).\"
)

# 7. Pressupostos: o que cada teste mostrou, sem transformar p alto em prova.
frases <- pressupostos |>
  mutate(
    avaliacao = case_when(p >= alfa ~ \"sem evidência contra o pressuposto\",
                          .default  = \"o teste rejeitou o pressuposto\"),
    frase = str_glue(\"{pressuposto}, pelo {teste} (estatística = \",
                     \"{com_virgula(estatistica, 3)}; {texto_p(p)}): {avaliacao}.\")
  )
texto_pressupostos <- paste(
  paste(frases$frase, collapse = \" \"),
  \"A ANOVA de Welch não supõe variâncias iguais.\",
  \"Esses testes não comprovam os pressupostos; os gráficos e o delineamento completam a avaliação.\"
)

# 8. Alerta: o que pede cuidado antes de concluir. Com todos os grupos
#    grandes (regra prática: 30 ou mais), a ANOVA é pouco sensível a
#    desvios moderados da normalidade.
p_shapiro <- pressupostos$p[pressupostos$teste == \"Shapiro-Wilk\"]
texto_alerta <- case_when(
  any(p_shapiro < alfa) & min(resumo$n) >= 30 ~
    paste0(\"A resposta se afastou da normalidade em pelo menos um grupo, mas com \",
           \"todos os grupos grandes (30 ou mais observações) a ANOVA de Welch é pouco \",
           \"sensível a esse desvio. Confira nos gráficos se não há assimetria forte ou \",
           \"valores extremos.\"),
  any(p_shapiro < alfa) ~
    paste0(\"A resposta se afastou da normalidade em pelo menos um grupo. Avalie o \",
           \"tamanho do desvio nos gráficos e, se for preciso, uma alternativa como o \",
           \"teste de Kruskal-Wallis.\"),
  .default =
    \"Os testes formais não detectaram os desvios examinados, mas os gráficos e o delineamento continuam necessários.\"
)

# 9. Poder do teste, aproximado: só entra no texto quando muda a leitura,
#    isto é, sem evidência e com poder abaixo de 80%. O pwr.anova.test()
#    supõe variâncias iguais; aqui usamos a F não central com os pesos do
#    próprio Welch (n / variância de cada grupo), para o efeito observado.
pesos            <- resumo$n / resumo$dp^2
media_ponderada  <- sum(pesos * resumo$media) / sum(pesos)
nao_centralidade <- sum(pesos * (resumo$media - media_ponderada)^2)
f_critico        <- qf(1 - alfa, df1 = linha_f$gl, df2 = gl_residuos)
poder <- pf(f_critico,
            df1        = linha_f$gl,
            df2        = gl_residuos,
            ncp        = nao_centralidade,
            lower.tail = FALSE)
texto_poder <- case_when(
  linha_f$p >= alfa & poder < 0.80 ~
    paste0(\"A ausência de evidência não deve ser lida como ausência de efeito: \",
           \"para o tamanho de efeito observado, o poder aproximado do teste foi de apenas \",
           com_virgula(100 * poder, 0), \"%. Uma amostra maior daria mais segurança à conclusão.\"),
  .default = \"\"
)

# 10. Síntese: o resultado principal numa frase só.
texto_sintese <- str_glue(
  \"Na amostra de {amostra$usadas} observações em {nrow(resumo)} grupos, {evidencia} \",
  \"pela ANOVA de Welch (*F*({gl_texto}) = {com_virgula(linha_f$f)}; \",
  \"{texto_p(linha_f$p)}; ω² aproximado = {com_virgula(omega2, 3)}). \",
  \"A interpretação deve considerar os pressupostos e o delineamento.\"
)

# 11. Todas as frases, numa lista com partes nomeadas.
list(
  amostra      = texto_amostra,
  teste        = texto_teste,
  efeito       = texto_efeito,
  comparacoes  = texto_comparacoes,
  destaque     = texto_destaque,
  pressupostos = texto_pressupostos,
  alerta       = texto_alerta,
  poder        = texto_poder,
  sintese      = texto_sintese,
  nota_tabela  = texto_nota_tabela,
  legenda_figura = texto_legenda_figura
) |>
  lapply(as.character)"

# Teste t: amostra, t com a diferença e o IC, d e g, pressupostos, alerta,
# poder e síntese.
receitas_textos$teste_t <- "
# 1. Números com vírgula decimal, e o p como se escreve em texto científico.
com_virgula <- function(x, casas = 2) {
  formatC(x, format = \"f\", digits = casas, decimal.mark = \",\")
}
texto_p <- function(p) {
  case_when(p < 0.001 ~ \"*p* < 0,001\",
            .default  = paste(\"*p* =\", com_virgula(p, 3)))
}

# 2. As peças do resultado que as frases usam.
alfa         <- <<ALFA>>
amostra      <- <<RESULTADO>>$amostra
resumo       <- <<RESULTADO>>$resumo
teste        <- <<RESULTADO>>$teste
pressupostos <- <<RESULTADO>>$pressupostos
grupos       <- levels(<<RESULTADO>>$dados$<<GRUPOS>>)

# 3. A amostra: quantas observações entraram e quantas ficaram de fora.
excluidas <- case_when(
  amostra$excluidas == 0 ~ \"nenhuma foi excluída\",
  amostra$excluidas == 1 ~ \"1 foi excluída por não ter resposta ou grupo\",
  .default = paste(amostra$excluidas,
                   \"foram excluídas por não terem resposta ou grupo\")
)
texto_amostra <- case_when(
  amostra$excluidas == 0 ~
    paste0(\"O conjunto final de dados reuniu \", amostra$usadas, \" observações, \",
           \"distribuídas entre os \", nrow(resumo), \" grupos de <<ROTULO_GRUPOS>>.\"),
  .default =
    paste0(\"De \", amostra$total, \" observações, \", excluidas, \"; o conjunto final \",
           \"reuniu \", amostra$usadas, \", distribuídas entre os \", nrow(resumo),
           \" grupos de <<ROTULO_GRUPOS>>.\")
)

# 4. O teste t numa frase, com a diferença entre as médias e seu intervalo.
#    Os graus de liberdade só levam casas decimais quando não são inteiros.
#    alternativa: \"bilateral\", \"maior\" (a média de grupos[1] é maior) ou
#    \"menor\"; no unilateral, o IC é aberto de um lado.
alternativa <- \"<<ALTERNATIVA>>\"
evidencia <- case_when(
  alternativa == \"bilateral\" & teste$p <  alfa ~ \"houve evidência de diferença entre as médias\",
  alternativa == \"bilateral\" & teste$p >= alfa ~ \"não houve evidência de diferença entre as médias\",
  teste$p <  alfa ~ paste0(\"houve evidência de que a média de \", grupos[1], \" é \",
                           alternativa, \" que a de \", grupos[2]),
  teste$p >= alfa ~ paste0(\"não houve evidência de que a média de \", grupos[1], \" seja \",
                           alternativa, \" que a de \", grupos[2])
)
entre_grupos <- if_else(alternativa == \"bilateral\",
                        paste0(\" de \", grupos[1], \" e \", grupos[2]), \"\")
nome_teste <- if_else(alternativa == \"bilateral\", \"teste t <<NOME_T>>\",
                      \"teste t <<NOME_T>> unilateral\")
texto_ic <- case_when(
  alternativa == \"maior\" ~ paste0(\"IC <<NIVEL>>% unilateral de \",
                                    com_virgula(teste$ic_inf), \" a +∞\"),
  alternativa == \"menor\" ~ paste0(\"IC <<NIVEL>>% unilateral de -∞ a \",
                                    com_virgula(teste$ic_sup)),
  .default = paste0(\"IC <<NIVEL>>% de \", com_virgula(teste$ic_inf), \" a \",
                    com_virgula(teste$ic_sup))
)
casas_gl <- case_when(teste$gl == round(teste$gl) ~ 0, .default = 2)
texto_teste <- str_glue(
  \"Em <<ROTULO_RESPOSTA>>, {evidencia}{entre_grupos} \",
  \"pelo {nome_teste} (t({com_virgula(teste$gl, casas_gl)}) = \",
  \"{com_virgula(teste$t)}; {texto_p(teste$p)}). A média de {grupos[1]} \",
  \"menos a de {grupos[2]} foi {com_virgula(teste$diferenca)}, com {texto_ic}.\"
)

# 5. Tamanho de efeito, com a leitura de Cohen. pooled_sd segue o teste:
#    TRUE junta os DPs dos grupos (Student); FALSE não junta (Welch).
d <- cohens_d(<<RESPOSTA>> ~ <<GRUPOS>>,
              data      = <<RESULTADO>>$dados,
              pooled_sd = <<VARIANCIAS_IGUAIS>>)$Cohens_d
g <- hedges_g(<<RESPOSTA>> ~ <<GRUPOS>>,
              data      = <<RESULTADO>>$dados,
              pooled_sd = <<VARIANCIAS_IGUAIS>>)$Hedges_g
classe <- case_when(
  abs(d) < 0.2 ~ \"muito pequeno\",
  abs(d) < 0.5 ~ \"pequeno\",
  abs(d) < 0.8 ~ \"médio\",
  .default     = \"grande\"
)
texto_efeito <- str_glue(
  \"O tamanho de efeito foi {classe} pela convenção de Cohen \",
  \"(d = {com_virgula(d)}; g = {com_virgula(g)}), \",
  \"uma referência estatística, não biológica.\"
)

# 6. Pressupostos: o que cada teste mostrou, sem transformar p alto em prova.
frases <- pressupostos |>
  mutate(
    avaliacao = case_when(p >= alfa ~ \"sem evidência contra o pressuposto\",
                          .default  = \"o teste rejeitou o pressuposto\"),
    frase = str_glue(\"{pressuposto}, pelo {teste} (estatística = \",
                     \"{com_virgula(estatistica, 3)}; {texto_p(p)}): {avaliacao}.\")
  )
texto_pressupostos <- paste(
  paste(frases$frase, collapse = \" \"),
  \"Esses testes não comprovam os pressupostos; os gráficos e o delineamento completam a avaliação.\"
)

# 7. Alerta: o que pede cuidado antes de concluir. Com os dois grupos
#    grandes (regra prática: 30 ou mais), o teste t é pouco sensível a
#    desvios moderados da normalidade.
p_levene  <- pressupostos$p[pressupostos$teste == \"Levene\"]
p_shapiro <- pressupostos$p[pressupostos$teste == \"Shapiro-Wilk\"]
razao_dp  <- max(resumo$dp) / min(resumo$dp)
texto_alerta <- case_when(
  any(p_levene < alfa) ~
    paste0(\"As variâncias diferiram entre os grupos (o maior desvio padrão é \",
           com_virgula(razao_dp, 1), \" vezes o menor). Prefira o teste t de Welch, \",
           \"que não supõe variâncias iguais (variancias_iguais = FALSE).\"),
  any(p_shapiro < alfa) & min(resumo$n) >= 30 ~
    paste0(\"A resposta se afastou da normalidade, mas com os dois grupos grandes \",
           \"(30 ou mais observações) o teste t é pouco sensível a esse desvio. Confira \",
           \"nos gráficos se não há assimetria forte ou valores extremos.\"),
  any(p_shapiro < alfa) ~
    paste0(\"A resposta se afastou da normalidade em pelo menos um grupo. Avalie o \",
           \"tamanho do desvio nos gráficos e, se for preciso, uma alternativa como o \",
           \"teste de Mann-Whitney.\"),
  .default =
    \"Os testes formais não detectaram os desvios examinados, mas os gráficos e o delineamento continuam necessários.\"
)

# 8. Poder do teste: só entra no texto quando muda a leitura, isto é, sem
#    evidência e com poder abaixo de 80%. No unilateral, o d vai com o sinal
#    e o poder é o do mesmo sentido da hipótese.
poder <- pwr.t2n.test(
  n1          = resumo$n[1],
  n2          = resumo$n[2],
  d           = if_else(alternativa == \"bilateral\", abs(d), d),
  sig.level   = alfa,
  alternative = \"<<ALTERNATIVE>>\"
)$power
#    No unilateral, com a diferença no sentido contrário ao da hipótese, o
#    poder não se aplica: o texto diz o sentido observado.
contrario <- (alternativa == \"maior\" & teste$diferenca < 0) |
             (alternativa == \"menor\" & teste$diferenca > 0)
texto_poder <- case_when(
  contrario ~
    paste0(\"A diferença observada foi no sentido contrário ao da hipótese: a média de \",
           grupos[1], \" foi \", if_else(teste$diferenca < 0, \"menor\", \"maior\"),
           \" que a de \", grupos[2], \".\"),
  teste$p >= alfa & poder < 0.80 ~
    paste0(\"A ausência de evidência não deve ser lida como ausência de efeito: \",
           \"para o tamanho de efeito observado, o poder do teste foi de apenas \",
           com_virgula(100 * poder, 0), \"%. Uma amostra maior daria mais segurança à conclusão.\"),
  .default = \"\"
)

# 9. Síntese: o resultado principal numa frase só.
texto_sintese <- str_glue(
  \"Na amostra de {amostra$usadas} observações em dois grupos, {evidencia} \",
  \"(t({com_virgula(teste$gl, casas_gl)}) = {com_virgula(teste$t)}; {texto_p(teste$p)}; \",
  \"d = {com_virgula(d)}). A interpretação deve considerar os pressupostos e o delineamento.\"
)

# 10. A nota da tabela de médias e a legenda da figura principal, como na
#     ANOVA. A haste é a mesma de grafico_medias(): \"ic\", \"ep\" ou \"dp\".
haste <- \"<<HASTE>>\"
texto_haste <- case_when(
  haste == \"ic\" ~ \"os intervalos de confiança de <<NIVEL>>% das médias\",
  haste == \"ep\" ~ \"os erros padrão das médias\",
  .default      = \"os desvios padrão dos grupos\"
)
texto_nota_tabela <- str_glue(
  \"Médias seguidas pela mesma letra não diferem entre si pelo {nome_teste} \",
  \"ao nível de {com_virgula(100 * alfa, 0)}% de significância \",
  \"(α = {com_virgula(alfa)}). DP: desvio padrão; IC: intervalo de confiança \",
  \"de <<NIVEL>>% da média.\"
)
texto_legenda_figura <- str_glue(
  \"Comparação entre os grupos de <<ROTULO_GRUPOS>> quanto a <<ROTULO_RESPOSTA>>. \",
  \"As alturas das barras e os losangos representam as médias dos grupos; os \",
  \"pontos representam as observações individuais. As barras de erro indicam \",
  \"{texto_haste}. Os valores inscritos nas barras correspondem à média ± desvio \",
  \"padrão (DP). Grupos que compartilham uma letra não diferem \",
  \"significativamente entre si pelo {nome_teste} (α = {com_virgula(alfa)}).\"
)

# 11. Todas as frases, numa lista com partes nomeadas.
list(
  amostra        = texto_amostra,
  teste          = texto_teste,
  efeito         = texto_efeito,
  pressupostos   = texto_pressupostos,
  alerta         = texto_alerta,
  poder          = texto_poder,
  sintese        = texto_sintese,
  nota_tabela    = texto_nota_tabela,
  legenda_figura = texto_legenda_figura
) |>
  lapply(as.character)"

# ANOVA: os resíduos vêm do modelo.
trechos_diagnostico$preparo_anova <- "
# Resíduos e valores ajustados do modelo, ao lado de cada observação.
diagnostico <- <<RESULTADO>>$dados |>
  mutate(
    ajustado    = fitted(<<RESULTADO>>$modelo),
    residuo     = residuals(<<RESULTADO>>$modelo),
    padronizado = rstandard(<<RESULTADO>>$modelo)
  )"

# Teste t: o resíduo é a distância de cada observação até a média do grupo.
trechos_diagnostico$preparo_teste_t <- "
# Resíduo: o quanto cada observação se afasta da média do seu grupo.
diagnostico <- <<RESULTADO>>$dados |>
  group_by(<<GRUPOS>>) |>
  mutate(
    ajustado = mean(<<RESPOSTA>>),
    residuo  = <<RESPOSTA>> - ajustado
  ) |>
  ungroup()"

# Q-Q da ANOVA: todos os resíduos padronizados juntos.
trechos_diagnostico$qq_anova <- "
# Q-Q: os resíduos padronizados contra os quantis da distribuição normal.
ggplot(diagnostico, aes(sample = padronizado)) +
  stat_qq(size = 2.2, alpha = 0.7, colour = \"#2E7D8F\") +
  stat_qq_line(colour = \"#E76F51\") +
  labs(
    title = paste(\"Pontos perto da reta: resíduos compatíveis com a normal.\",
                  \"Caudas que se afastam indicam assimetria ou valores extremos.\",
                  sep = \"\\n\"),
    x     = \"Quantis teóricos\",
    y     = \"Resíduos padronizados\"
  ) +
  theme_classic(base_size = 12) +
  theme(plot.title = element_text(size = 10, colour = \"grey30\"),
        plot.title.position = \"plot\")"

# Q-Q do teste t: um painel por grupo, como o Shapiro-Wilk em cada grupo.
trechos_diagnostico$qq_teste_t <- "
# Q-Q em cada grupo: os resíduos contra os quantis da distribuição normal.
ggplot(diagnostico, aes(sample = residuo, colour = <<GRUPOS>>)) +
  stat_qq(size = 2.2, alpha = 0.7) +
  stat_qq_line() +
  facet_wrap(vars(<<GRUPOS>>)) +
  scale_colour_manual(values = cores, guide = \"none\") +
  labs(
    title = paste(\"Pontos perto da reta: resíduos compatíveis com a normal.\",
                  \"Caudas que se afastam indicam assimetria ou valores extremos.\",
                  sep = \"\\n\"),
    x     = \"Quantis teóricos\",
    y     = \"Resíduos (observação menos a média do grupo)\"
  ) +
  theme_classic(base_size = 12) +
  theme(plot.title = element_text(size = 10, colour = \"grey30\"),
        plot.title.position = \"plot\",
        strip.background = element_blank(),
        panel.spacing = unit(1.5, \"lines\"))"

# As receitas de grafico_residuos(), montadas com os trechos, uma por análise.
receitas_residuos$anova   <- paste(trimws(c(trecho_cores,
                                            trechos_diagnostico$preparo_anova,
                                            trechos_diagnostico$residuos)), collapse = "\n\n")
receitas_residuos$teste_t <- paste(trimws(c(trecho_cores,
                                            trechos_diagnostico$preparo_teste_t,
                                            trechos_diagnostico$residuos)), collapse = "\n\n")

# ANOVA de Welch: sem modelo aov(), o resíduo é a distância até a média do
# grupo, como no teste t; o Q-Q fica um painel por grupo, porque as
# variâncias diferem e o Shapiro é feito em cada grupo.
receitas_residuos$anova_welch <- receitas_residuos$teste_t

# As receitas de grafico_qq(), montadas com os trechos, uma por análise.
receitas_qq$anova   <- paste(trimws(c(trechos_diagnostico$preparo_anova,
                                      trechos_diagnostico$qq_anova)), collapse = "\n\n")
receitas_qq$teste_t <- paste(trimws(c(trecho_cores,
                                      trechos_diagnostico$preparo_teste_t,
                                      trechos_diagnostico$qq_teste_t)), collapse = "\n\n")
receitas_qq$anova_welch <- receitas_qq$teste_t

# As receitas de exibir_teste(), uma por análise. O trecho dos números
# (<<NUMEROS>>) e o do tema (<<TEMA>>) vêm de clara_formatar.R.
receitas_tabela_teste$anova <- "<<NUMEROS>>

# 2. A tabela da ANOVA, com os nomes em português.
tabela <- <<RESULTADO>>$anova |>
  transmute(Fonte = c(\"<<ROTULO_GRUPOS>>\", \"Resíduo\"),
            GL    = com_virgula(gl, 0),
            SQ    = com_virgula(sq),
            QM    = com_virgula(qm),
            F     = com_virgula(f),
            p     = texto_p(p))

# 3. A tabela no tema escolhido.
tabela |>
  <<TEMA>> <<NOTA>>"

receitas_tabela_teste$anova_welch <- "<<NUMEROS>>

# 2. A tabela da ANOVA de Welch: sem SQ e QM, e o GL dos resíduos com
#    decimais, por causa da correção de Welch.
tabela <- <<RESULTADO>>$anova |>
  transmute(Fonte = c(\"<<ROTULO_GRUPOS>>\", \"Resíduo\"),
            GL    = c(com_virgula(gl[1], 0), com_virgula(gl[2], 2)),
            F     = com_virgula(f),
            p     = texto_p(p))

# 3. A tabela no tema escolhido.
tabela |>
  <<TEMA>> <<NOTA>>"

receitas_tabela_teste$teste_t <- "<<NUMEROS>>

# 2. A tabela do teste t: a diferença entre as médias e o seu intervalo.
tabela <- <<RESULTADO>>$teste |>
  transmute(Comparação    = comparacao,
            Diferença     = com_virgula(diferenca),
            `<<ROTULO_IC>>`      = paste(com_virgula(ic_inf), \"a\", com_virgula(ic_sup)),
            t             = com_virgula(t),
            GL            = com_virgula(gl, <<CASAS_GL>>),
            p             = texto_p(p))

# 3. A tabela no tema escolhido.
tabela |>
  <<TEMA>> <<NOTA>>"

# A receita de exibir_resumo(), a mesma para as três análises das médias:
# todas devolvem o $resumo com média, DP, IC e letra.
receitas_tabela_resumo$anova <- "<<NUMEROS>>

# 2. Uma linha por grupo: n, média ± desvio padrão e o intervalo de confiança.
tabela <- <<RESULTADO>>$resumo |>
  transmute(`<<ROTULO_GRUPOS>>` = <<GRUPOS>>,
            n,
            `Média ± DP`  = paste(com_virgula(media, <<CASAS>>), \"±\", com_virgula(dp, <<CASAS>>)),
            `<<ROTULO_IC>>`      = paste(com_virgula(ic_inf, <<CASAS>>), \"a\", com_virgula(ic_sup, <<CASAS>>)))

# 3. A tabela no tema escolhido, com a letra das comparações sobrescrita à
#    média, como nas revistas: grupos com a mesma letra não diferem.
tabela |>
  <<TEMA>> |>
  compose(j     = \"Média ± DP\",
          value = as_paragraph(`Média ± DP`, as_sup(<<RESULTADO>>$resumo$letra))) <<NOTA>>"

receitas_tabela_resumo$anova_welch <- receitas_tabela_resumo$anova
receitas_tabela_resumo$teste_t     <- receitas_tabela_resumo$anova


# Exibição no console ----------------------------------------------------------
#
# Ao digitar o nome do resultado no console, o R chama esta função.
# Ela mostra a análise como um pequeno relatório, na ordem do estudo.

#' @export
print.clara_medias <- function(x, ...) {

  # Sem grupos (uma amostra ou pares), o relatório é outro.
  if (is.element(ou_entao(x$nomes$analise, ""), analises_sem_grupos)) {
    imprimir_medias_sem_grupos(x)
    return(invisible(x))
  }
  if (identical(x$nomes$analise, "medidas_repetidas")) {
    imprimir_medidas_repetidas(x)
    return(invisible(x))
  }

  if (identical(x$nomes$analise, "subamostras")) {
    imprimir_subamostras(x)
    return(invisible(x))
  }

  # Título e tamanho da amostra.
  cat("\nComparação de médias:", x$nomes$rotulo_resposta, "por", x$nomes$rotulo_grupos, "\n")
  cat(nrow(x$dados), "observações em", nrow(x$resumo), "grupos")

  # Avisamos quando linhas ficaram de fora por falta de resposta ou grupo.
  if (x$amostra$excluidas > 0) {
    cat(" (", x$amostra$excluidas, " de ", x$amostra$total,
        " excluídas por falta de resposta ou grupo)", sep = "")
  }
  cat("\n")

  # Resumo dos grupos, com as letras.
  cat("\n# Resumo dos grupos\n")
  print(x$resumo)

  # O restante depende do teste que a ClaRa escolheu.
  if (x$nomes$analise == "teste_t") imprimir_teste_t(x) else imprimir_anova(x)

  invisible(x)
}

# A parte do relatório da ANOVA (clássica ou de Welch): F, pressupostos e
# comparações entre pares.
imprimir_anova <- function(x) {

  # A linha do fator e a dos resíduos na tabela da ANOVA, e qual ANOVA rodou.
  linha_f     <- x$anova[x$anova$fonte == x$nomes$grupos, ]
  gl_residuos <- x$anova$gl[x$anova$fonte == "Resíduos"]
  welch       <- x$nomes$analise == "anova_welch"
  delineamento <- ou_entao(x$nomes$delineamento, "dic")

  # O resultado da ANOVA numa frase. No Welch, o gl do denominador tem
  # casas decimais e, por causa da vírgula, os dois gl se separam por ";".
  cat(dplyr::case_when(welch                 ~ "\n# ANOVA de Welch\n",
                       delineamento == "dbc" ~ "\n# ANOVA em blocos casualizados (DBC)\n",
                       delineamento == "dql" ~ "\n# ANOVA em quadrado latino (DQL)\n",
                       .default              = "\n# ANOVA\n"))
  if (delineamento != "dic") print(x$anova)
  cat("F(", linha_f$gl, dplyr::case_when(welch ~ "; ", .default = ", "),
      formatar_numero(gl_residuos, dplyr::case_when(welch ~ 2, .default = 0)),
      ") = ", formatar_numero(linha_f$f), "; ", formatar_p(linha_f$p, no_texto = TRUE), ": ",
      concluir_medias(linha_f$p, x$nomes$confianca), "\n", sep = "")
  if (delineamento != "dic") {
    cat("Coeficiente de variação do experimento: ", formatar_numero(x$cv, 1), "%\n", sep = "")
  }

  # Os pressupostos, com a leitura de cada teste.
  cat("\n# Pressupostos\n")
  print(x$pressupostos)
  if (welch) cat("A ANOVA de Welch não exige variâncias iguais; por isso não há Levene.\n")

  # Os pares: Tukey na clássica, Games-Howell na de Welch.
  cat(dplyr::case_when(welch ~ "\n# Comparações de Games-Howell\n",
                       .default = "\n# Comparações de Tukey\n"))
  print(x$pares)

  # Um lembrete das partes que podem ser abertas com $.
  cat("\nPartes do resultado: $resumo $anova $pressupostos $pares",
      if (!welch) "$modelo", if (delineamento != "dic") "$cv", "$amostra $dados\n")
}

# A parte do relatório do teste t: t, diferença com IC e pressupostos.
imprimir_teste_t <- function(x) {

  # A única linha da tabela do teste, e qual dos dois testes t rodou.
  teste <- x$teste
  nome_teste <- dplyr::case_when(x$nomes$variancias_iguais ~ "Student",
                                 .default                  = "Welch")

  # Por que não há ANOVA, e o resultado do teste numa frase.
  alternativa <- alternativa_do(x)
  grupos <- levels(x$dados[[x$nomes$grupos]])
  cat("\n# Teste t de ", nome_teste,
      if (alternativa != "bilateral")
        paste0(", unilateral (H1: a média de ", grupos[1], " é ", alternativa,
               " que a de ", grupos[2], ")"),
      "\n", sep = "")
  cat("Com dois grupos, a ClaRa usa o teste t no lugar da ANOVA.\n")

  # Os graus de liberdade só levam casas decimais quando não são inteiros (Welch).
  casas_gl <- dplyr::case_when(teste$gl == round(teste$gl) ~ 0, .default = 2)
  cat("t(", formatar_numero(teste$gl, casas_gl), ") = ", formatar_numero(teste$t), "; ",
      formatar_p(teste$p, no_texto = TRUE), ": ",
      concluir_medias(teste$p, x$nomes$confianca, alternativa, grupos), "\n", sep = "")

  # A diferença entre as médias, com o intervalo de confiança; no
  # unilateral, aberto de um lado.
  cat("Diferença ", teste$comparacao, ": ", formatar_numero(teste$diferenca),
      " (", rotulo_ic(x$nomes$confianca, alternativa), ": ", formatar_numero(teste$ic_inf),
      " a ", formatar_numero(teste$ic_sup), ")\n", sep = "")

  # Os pressupostos, com a leitura de cada teste.
  cat("\n# Pressupostos\n")
  print(x$pressupostos)

  # Um lembrete sobre as variâncias, conforme o teste e o que o Levene mostrou.
  levene_rejeitou <- any(x$pressupostos$teste == "Levene" &
                           x$pressupostos$p < 1 - x$nomes$confianca)
  cat(dplyr::case_when(
    !x$nomes$variancias_iguais ~
      "O teste de Welch não exige variâncias iguais; por isso não há Levene.",
    levene_rejeitou ~
      "O Levene rejeitou a igualdade das variâncias: prefira o Welch (variancias_iguais = FALSE).",
    .default =
      "O teste de Student supõe variâncias iguais; o Levene não mostrou evidência contra."
  ), "\n", sep = "")

  # Um lembrete das partes que podem ser abertas com $.
  cat("\nPartes do resultado: $resumo $teste $pressupostos $amostra $dados\n")
}

# A conclusão da comparação, escrita conforme o p-valor; no unilateral, no
# sentido da hipótese ("maior" ou "menor").
concluir_medias <- function(p, confianca, alternativa = "bilateral", grupos = NULL) {
  sentido <- function(verbo) {
    paste0("a média de ", grupos[1], " ", verbo, " ", alternativa, " que a de ", grupos[2], ".")
  }
  dplyr::case_when(
    alternativa != "bilateral" & p <  1 - confianca ~ paste("há evidência de que", sentido("é")),
    alternativa != "bilateral" & p >= 1 - confianca ~ paste("não há evidência de que", sentido("seja")),
    p <  1 - confianca ~ "há evidência de diferença entre as médias dos grupos.",
    p >= 1 - confianca ~ "não há evidência de diferença entre as médias dos grupos."
  )
}
