# =============================================================================
#  ClaRa: correlacionar variáveis (Pearson e Spearman)
# =============================================================================
#
#  correlacionar() mede quanto duas variáveis andam juntas. Não há resposta nem
#  preditor: as duas têm o mesmo papel, e trocá-las de lugar não muda o
#  coeficiente.
#
#  - metodo = "pearson": o r, para uma relação em linha reta;
#  - metodo = "spearman": o ρ (rho), pelos postos, para uma relação que só
#    sobe ou só desce, em linha reta ou não, e para medidas assimétricas.
#
#  O método é escrito na chamada: a ClaRa avisa, mas não escolhe. Aqui ficam
#  a conferência das colunas, as receitas das duas análises, as receitas que
#  as funções para qualquer análise usam com elas, a figura principal
#  (grafico_dispersao()) e o relatório no console.
# =============================================================================


# A análise --------------------------------------------------------------------

# Os nomes das duas análises, como ficam em resultado$nomes$analise.
analises_de_correlacao <- c("correlacao_pearson", "correlacao_spearman")

# Confere, antes da correlação, se as duas colunas existem e servem.
conferir_colunas_correlacao <- function(dados, coluna_x, coluna_y) {
  if (is.null(coluna_x) || is.null(coluna_y)) {
    stop("A correlação precisa das duas variáveis: variavel_x = e variavel_y =.", call. = FALSE)
  }
  colunas <- c(coluna_x, coluna_y)
  faltam  <- setdiff(colunas, names(dados))
  if (length(faltam)) {
    stop("Coluna não encontrada nos dados: ", toString(faltam), ".", call. = FALSE)
  }
  if (any(make.names(colunas) != colunas)) {
    stop("Use nomes de coluna sem espaços nem símbolos, como peso_g. Renomeie com rename().",
         call. = FALSE)
  }
  if (coluna_x == coluna_y) {
    stop("variavel_x e variavel_y precisam ser colunas diferentes.", call. = FALSE)
  }
  sem_numero <- colunas[!vapply(dados[colunas], is.numeric, logical(1))]
  if (length(sem_numero)) {
    stop("A correlação usa duas variáveis numéricas; confira o tipo de ", toString(sem_numero),
         ". Para comparar grupos, use comparar_medias().", call. = FALSE)
  }
  if (any(vapply(dados[colunas], function(x) any(is.infinite(x)), logical(1)))) {
    stop("Há valor infinito numa das variáveis; o logaritmo de zero, por exemplo, dá -Inf. ",
         "Confira a transformação no preparo.", call. = FALSE)
  }
  completas <- stats::complete.cases(dados[colunas])
  if (sum(completas) < 4) {
    stop("A correlação precisa de pelo menos 4 observações com as duas medidas.", call. = FALSE)
  }
  constantes <- colunas[vapply(dados[colunas], function(x) {
    dplyr::n_distinct(x[completas]) < 2
  }, logical(1))]
  if (length(constantes)) {
    stop("Sem variação não há correlação: ", toString(constantes), " tem um valor só.",
         call. = FALSE)
  }
}

# correlacionar() --------------------------------------------------------------
#' Quanto duas variáveis andam juntas?
#'
#' Mede a correlação entre duas medidas numéricas: se, quando uma sobe, a outra sobe ou desce, e com que força. Nenhuma das duas explica a outra: trocá-las de lugar não muda o coeficiente. Para prever uma pela outra, use [relacionar_variaveis()].
#'
#' - `metodo = "pearson"`: o r, para uma relação em linha reta entre duas medidas com distribuição perto da normal;
#' - `metodo = "spearman"`: o ρ (rho), calculado nos postos, para uma relação que só sobe ou só desce, em linha reta ou não, e para medidas assimétricas ou com valores extremos.
#'
#' O método vai sempre escrito: a ClaRa mostra os dois coeficientes lado a lado e avisa quando eles se afastam, mas não escolhe. O intervalo de confiança é o da transformação z de Fisher (no Spearman, com o erro padrão de Bonett e Wright, 2000) e tem sempre os dois lados. A figura é a de [grafico_dispersao()].
#'
#' @param dados a tabela, com uma linha por observação
#' @param variavel_x,variavel_y as duas colunas numéricas; a primeira vai ao eixo x da figura
#' @param metodo "pearson" (relação em linha reta) ou "spearman" (relação que só sobe ou só desce, pelos postos); sem padrão
#' @param alternativa a hipótese alternativa: "bilateral" (padrão: há correlação), "maior" (a correlação é positiva) ou "menor" (é negativa). Escolha antes de ver os dados
#' @param rotulo_x,rotulo_y como chamar as duas variáveis nos gráficos e nos textos; sem eles, vão os nomes das colunas
#' @param confianca nível de confiança do intervalo (padrão 0.95); a significância do teste é 1 - confianca
#' @param mostrar_codigo TRUE imprime o código R antes do resultado
#'
#' @return Devolve uma lista. Cada parte se abre com $:
#'
#' - `resultado$teste`: o coeficiente, o intervalo de confiança, a estatística do teste (t ou S) e o p
#' - `resultado$coeficientes`: o r e o ρ lado a lado, para comparar
#' - `resultado$resumo`: n, média, desvio padrão, mediana, quartis e extremos de cada variável
#' - `resultado$pressupostos`: a normalidade de cada variável (Pearson) ou a conta dos empates (Spearman)
#' - `resultado$amostra` e `resultado$dados`: as observações usadas
#'
#' @references
#' Bonett, D. G.; Wright, T. A. (2000). Sample size requirements for estimating Pearson, Kendall and Spearman correlations. *Psychometrika*, 65(1), 23-28.
#'
#' @examples
#' # A captura de solhas acompanha o oxigênio do fundo?
#' resultado <- carregar_dados("solha_baltico_2008_t4") |>
#'   correlacionar(variavel_x = oxigenio_dissolvido_mg_l,
#'                 variavel_y = cpue_g,
#'                 metodo     = "spearman")
#' resultado
#'
#' resultado |>
#'   grafico_dispersao()
#'
#' @concept Correlacionar variáveis
#' @export
correlacionar <- function(dados,
                          variavel_x     = NULL,
                          variavel_y     = NULL,
                          metodo         = NULL,
                          alternativa    = c("bilateral", "maior", "menor"),
                          rotulo_x       = NULL,
                          rotulo_y       = NULL,
                          confianca      = 0.95,
                          mostrar_codigo = FALSE) {

  # Guardamos os nomes como o aluno os escreveu.
  nome_dados <- nome_do_objeto(substitute(dados), padrao = "dados")
  coluna_x   <- coluna_opcional(rlang::enquo(variavel_x))
  coluna_y   <- coluna_opcional(rlang::enquo(variavel_y))

  if (is.null(metodo)) {
    stop("Escreva qual correlação usar: metodo = \"pearson\" (relação em linha reta) ou ",
         "\"spearman\" (relação que só sobe ou só desce, pelos postos).", call. = FALSE)
  }
  if (!is.character(metodo) || length(metodo) != 1 || !is.element(metodo, c("pearson", "spearman"))) {
    stop("metodo aceita só: \"pearson\" ou \"spearman\".", call. = FALSE)
  }
  alternativa <- escolher_opcao(alternativa, names(alternativas_r), "alternativa")
  conferir_rotulo(rotulo_x, "rotulo_x")
  conferir_rotulo(rotulo_y, "rotulo_y")
  conferir_colunas_correlacao(dados, coluna_x, coluna_y)

  # A receita: o começo é comum; o teste e os pressupostos são de cada uma.
  receita <- preencher_receita(receita_correlacao, variantes_correlacao[[metodo]])
  receita <- preencher_receita(receita, list(
    DADOS       = nome_dados,
    VARIAVEL_X  = coluna_x,
    VARIAVEL_Y  = coluna_y,
    ALTERNATIVE = alternativas_r[[alternativa]],
    CONFIANCA   = confianca,
    ALFA        = 1 - confianca
  ))

  # Rodamos a receita, mostrando o código antes, se o aluno pediu.
  resultado <- executar_receita(
    receita        = receita,
    objetos        = rlang::set_names(list(dados), nome_dados),
    pacotes        = "dplyr",
    mostrar_codigo = mostrar_codigo
  )

  # Anotamos no resultado o que foi analisado; as outras funções vão precisar.
  resultado$nomes <- list(
    dados       = nome_dados,
    variavel_x  = coluna_x,
    variavel_y  = coluna_y,
    rotulo_x    = ou_entao(rotulo_x, coluna_x),
    rotulo_y    = ou_entao(rotulo_y, coluna_y),
    correlacao  = metodo,
    alternativa = alternativa,
    confianca   = confianca,
    analise     = paste0("correlacao_", metodo)
  )

  structure(resultado, class = "clara_correlacao")
}

# Os marcadores próprios da correlação, para as funções para qualquer análise
# (ver marcadores_da_analise()).
marcadores_correlacao <- function(resultado) {
  nomes <- resultado$nomes
  if (!is.element(ou_entao(nomes$analise, ""), analises_de_correlacao)) return(list())
  list(VARIAVEL_X = nomes$variavel_x,
       VARIAVEL_Y = nomes$variavel_y,
       ROTULO_X   = nomes$rotulo_x,
       ROTULO_Y   = nomes$rotulo_y)
}


# As receitas da análise --------------------------------------------------------

receita_correlacao <- "
# 1. As observações da análise: só as linhas com as duas medidas.
#    linha_da_base guarda a posição de cada observação na tabela original.
dados_analise <- <<DADOS>> |>
  mutate(linha_da_base = row_number()) |>
  filter(!is.na(<<VARIAVEL_X>>), !is.na(<<VARIAVEL_Y>>))

# Quantas observações havia, quantas entraram e quantas ficaram de fora.
amostra <- tibble(
  total     = nrow(<<DADOS>>),
  usadas    = nrow(dados_analise),
  excluidas = total - usadas
)
n <- amostra$usadas

# 2. Cada variável sozinha: as duas numa coluna só, uma embaixo da outra, e um
#    resumo para cada uma.
valores <- bind_rows(
  dados_analise |> transmute(variavel = \"<<VARIAVEL_X>>\", valor = <<VARIAVEL_X>>),
  dados_analise |> transmute(variavel = \"<<VARIAVEL_Y>>\", valor = <<VARIAVEL_Y>>)
) |>
  as_tibble()
resumo <- valores |>
  summarise(
    n       = n(),
    media   = mean(valor),
    dp      = sd(valor),
    mediana = median(valor),
    q1      = quantile(valor, 0.25, names = FALSE),
    q3      = quantile(valor, 0.75, names = FALSE),
    minimo  = min(valor),
    maximo  = max(valor),
    .by     = variavel
  )

<<TESTE>>

# 4. Os dois coeficientes lado a lado. Quando o r e o ρ se afastam, a relação
#    não é uma linha reta ou há pontos extremos: a figura diz qual dos dois.
coeficientes <- tibble(
  medida = c(\"r de Pearson\", \"ρ de Spearman\"),
  valor  = c(cor(dados_analise$<<VARIAVEL_X>>, dados_analise$<<VARIAVEL_Y>>),
             cor(dados_analise$<<VARIAVEL_X>>, dados_analise$<<VARIAVEL_Y>>, method = \"spearman\"))
)

<<PRESSUPOSTOS>>

# 6. Tudo junto, numa lista com partes nomeadas.
list(
  teste        = teste,
  coeficientes = coeficientes,
  resumo       = resumo,
  pressupostos = pressupostos,
  amostra      = amostra,
  dados        = dados_analise
)"

# O que muda entre as duas: o teste (com o seu intervalo) e os pressupostos.
variantes_correlacao <- list()

variantes_correlacao$pearson <- list(
  TESTE = "
# 3. O r de Pearson, de -1 a 1: o sinal diz o sentido, e o tamanho, quanto os
#    pontos se aproximam de uma linha reta. O t testa se r difere de zero.
correlacao <- cor.test(dados_analise$<<VARIAVEL_X>>, dados_analise$<<VARIAVEL_Y>>,
                       method = \"pearson\", alternative = \"<<ALTERNATIVE>>\")
r <- unname(correlacao$estimate)

# O intervalo de confiança, sempre dos dois lados, pela transformação z de
# Fisher: atanh() leva o r à escala z, onde o erro padrão é 1 / raiz(n - 3), e
# tanh() traz os limites de volta.
limites <- tanh(atanh(r) + c(-1, 1) * qnorm((1 + <<CONFIANCA>>) / 2) / sqrt(n - 3))

teste <- tibble(
  coeficiente = r,
  ic_inf      = limites[1],
  ic_sup      = limites[2],
  t           = unname(correlacao$statistic),
  gl          = unname(correlacao$parameter),
  p           = correlacao$p.value
)",
  PRESSUPOSTOS = "
# 5. Pressupostos: cada variável com distribuição normal (Shapiro-Wilk, que
#    aceita até 5000 observações). A relação em linha reta se confere na
#    figura; a independência das observações vem do delineamento.
pressupostos <- valores |>
  summarise(
    estatistica = if (n() <= 5000) unname(shapiro.test(valor)$statistic) else NA_real_,
    p           = if (n() <= 5000) shapiro.test(valor)$p.value else NA_real_,
    .by         = variavel
  ) |>
  transmute(
    pressuposto = paste(\"Normalidade de\", variavel),
    teste       = \"Shapiro-Wilk\",
    estatistica,
    p,
    leitura     = case_when(
      is.na(p)      ~ \"não testado (mais de 5000 observações)\",
      p >= <<ALFA>> ~ \"sem evidência contra o pressuposto\",
      p <  <<ALFA>> ~ \"pressuposto rejeitado\"
    )
  )"
)

variantes_correlacao$spearman <- list(
  TESTE = "
# 3. O ρ (rho) de Spearman, de -1 a 1: é o r calculado nos postos (a posição de
#    cada valor na ordem crescente). Mede se uma variável só sobe, ou só desce,
#    quando a outra aumenta, em linha reta ou não.
#    Com valores repetidos (empates), o p sai da distribuição t; sem eles, das
#    permutações dos postos (exato até 9 pares, série de Edgeworth acima disso).
empates <- any(duplicated(dados_analise$<<VARIAVEL_X>>)) |
  any(duplicated(dados_analise$<<VARIAVEL_Y>>))
correlacao <- cor.test(dados_analise$<<VARIAVEL_X>>, dados_analise$<<VARIAVEL_Y>>,
                       method = \"spearman\", alternative = \"<<ALTERNATIVE>>\",
                       exact = !empates)
rho <- unname(correlacao$estimate)

# O intervalo de confiança, sempre dos dois lados, pela transformação z de
# Fisher com o erro padrão de Bonett e Wright (2000), próprio para os postos.
erro_z  <- sqrt((1 + rho^2 / 2) / (n - 3))
limites <- tanh(atanh(rho) + c(-1, 1) * qnorm((1 + <<CONFIANCA>>) / 2) * erro_z)

teste <- tibble(
  coeficiente = rho,
  ic_inf      = limites[1],
  ic_sup      = limites[2],
  s           = unname(correlacao$statistic),
  p           = correlacao$p.value,
  p_por       = case_when(
    empates | n > 1290 ~ \"aproximação t\",
    n <= 9             ~ \"exato\",
    .default           = \"série de Edgeworth\"
  )
)",
  PRESSUPOSTOS = "
# 5. O Spearman não supõe distribuição normal nem linha reta. Os empates só
#    mudam de onde vem o p; a tendência, só de subida ou só de descida, se
#    confere na figura; a independência vem do delineamento.
pressupostos <- valores |>
  summarise(
    valores   = n(),
    distintos = n_distinct(valor),
    .by       = variavel
  ) |>
  transmute(
    pressuposto = paste(\"Empates em\", variavel),
    valores,
    distintos,
    leitura     = case_when(
      distintos == valores     ~ \"sem valores repetidos\",
      distintos >= valores / 2 ~ \"há valores repetidos: o p é aproximado\",
      .default                 = \"mais da metade dos valores se repete: leia o ρ com cautela\"
    )
  )"
)


# grafico_dispersao() -----------------------------------------------------------
#' Como mostrar duas variáveis que andam juntas numa só figura?
#'
#' A figura principal da correlação: cada ponto é uma observação, com uma medida em cada eixo; no canto, o coeficiente com o intervalo de confiança, o p e o número de observações. A linha tracejada só guia o olhar, e não é o resultado de uma regressão: reta no Pearson, que mede a relação em linha reta, e curva suave (loess) no Spearman, que aceita a relação curva. A explicação no topo cita só as partes que aparecem.
#'
#' Com o resultado de [modelar_curva()], desenha a curva ajustada: a linha cheia é a curva, a faixa sombreada é o intervalo de confiança dela, e no canto vão a equação e o R².
#'
#' Com o resultado de [modelar_doses()], os pontos claros são as unidades; os escuros, a média de cada dose; e a linha, a curva do grau escolhido, com o intervalo de confiança. O losango marca a dose de máxima ou de mínima, só quando ela se pode relatar.
#'
#' Com o resultado de [modelar_tendencia()], o eixo horizontal é o tempo: a linha clara é o valor de cada mês, interrompida onde falta mês; os pontos, o mesmo valor, descontado o mês do ano; e a linha escura, a tendência, com o intervalo de confiança. Se a mudança é em porcentagem, o eixo vertical vai em escala logarítmica, em que a mesma porcentagem por ano é uma reta.
#'
#' Na regressão múltipla de [modelar_resposta()], há um painel por preditor numérico. Cada ponto é a observação sem o efeito dos outros preditores, a linha é o efeito daquele preditor, com os outros na média, e no alto vão o coeficiente e o p. Os preditores de categorias não têm painel: estão na tabela dos coeficientes.
#'
#' Nas contagens de [relacionar_variaveis()] com `familia = ` e um preditor numérico, a linha é a contagem média (ou a taxa) que o modelo estima, e no canto vai a razão de taxas.
#'
#' Na PCA de [explorar_semelhancas()], é o mapa das observações: cada eixo é uma componente principal, pontos próximos têm valores parecidos, e as setas mostram para onde cada variável cresce (o *biplot*). O ângulo entre duas setas conta a relação entre as variáveis: juntas, andam juntas; opostas, uma sobe quando a outra desce; em ângulo reto, quase não se relacionam. Os escores vão em desvios padrão de cada componente, e a porcentagem no eixo diz quanto ela pesa: uma distância no eixo de 3% vale menos que a mesma distância no de 90%.
#'
#' Nos agrupamentos de [formar_grupos()], é o mesmo mapa, com os grupos formados nas cores: mostra se eles são ilhas ou pedaços de uma nuvem só. No k-means, os números marcam os centros dos grupos.
#'
#' Na PCoA, no NMDS e na PERMANOVA de [comparar_perfis()], o mapa é o das distâncias: quanto mais longe dois pontos, mais diferentes as observações. Os escores vão como a conta os deu. No NMDS, os eixos não têm porcentagem nem unidade, e no canto vai o stress. `contorno = TRUE` cerca os pontos de cada grupo; é a volta deles, e não um intervalo de confiança.
#'
#' Olhe a figura antes de ler o coeficiente: ela mostra o que ele esconde, como uma relação curva, dois grupos misturados ou um ponto extremo que cria a correlação sozinho.
#'
#' @param resultado o que correlacionar(), modelar_curva(), modelar_doses(), modelar_tendencia(), modelar_resposta(), explorar_semelhancas(), formar_grupos() ou comparar_perfis() devolveu
#' @param rotulo_x texto do eixo x; sem ele, vai o da análise
#' @param rotulo_y texto do eixo y; sem ele, vai o da análise
#' @param titulo título da figura (padrão: sem título)
#' @param explicacao TRUE (padrão) escreve no topo o que cada elemento mostra; FALSE tira, para a explicação ir para a legenda do artigo
#' @param mostrar_tendencia TRUE (padrão) desenha a linha tracejada que guia o olhar; no Spearman, ela só aparece com pelo menos 10 valores diferentes em x e até 5000 observações. Nas curvas, desenha a curva ajustada
#' @param mostrar_coeficiente TRUE (padrão) escreve no canto o coeficiente, o intervalo, o p e o n; nas curvas, a equação, o R² e o n; no NMDS, o stress
#' @param mostrar_faixa só nas curvas: TRUE (padrão) desenha o intervalo de confiança da curva
#' @param colorir_por uma coluna dos dados para colorir os pontos (ex.: sexo), sem aspas ou com aspas; sem ela (NULL, o padrão), todos os pontos têm a mesma cor
#' @param rotulo_cores o título da legenda das cores; sem ele, vai o nome da coluna de colorir_por
#' @param cores "ocean" (padrão), "cinza" (para impressão em preto e branco) ou um vetor de cores, como c("darkgreen", "orange"); Tab mostra as paletas
#' @param casas casas decimais do coeficiente ou, nas curvas de Von Bertalanffy, logística e logarítmica, dos parâmetros (padrão 2); as outras usam quatro algarismos
#' @param eixos só nos mapas de várias variáveis: os dois eixos (padrão c(1, 2)); c(2, 3) mostra a segunda e a terceira
#' @param setas só nos mapas de várias variáveis: quantas variáveis ganham seta, das mais bem representadas no plano para as menos (padrão 10); 0 deixa só as observações
#' @param contorno só nos mapas de várias variáveis: TRUE cerca os pontos de cada grupo das cores; sem escrever, só a PERMANOVA o desenha
#' @param tamanho_texto tamanho base do texto (padrão 12); o coeficiente e a explicação acompanham
#' @param fonte "sans" (padrão; Arial no Windows) ou "serif" (Times New Roman no Windows), para todos os textos
#' @param mostrar_codigo TRUE imprime o código R antes do gráfico
#'
#' @return Devolve um gráfico do ggplot2; ajustes extras entram com +.
#'
#' @examples
#' # Temperatura do fundo e profundidade em 179 estações do Mar Báltico.
#' solhas <- carregar_dados("solha_baltico_2008_t4")
#'
#' resultado <- solhas |>
#'   correlacionar(variavel_x = profundidade_m,
#'                 variavel_y = temperatura_fundo_c,
#'                 metodo     = "pearson",
#'                 rotulo_x   = "Profundidade (m)",
#'                 rotulo_y   = "Temperatura do fundo (°C)")
#'
#' resultado |>
#'   grafico_dispersao()
#'
#' @concept Correlacionar variáveis
#' @export
grafico_dispersao <- function(resultado,
                              rotulo_x            = NULL,
                              rotulo_y            = NULL,
                              titulo              = NULL,
                              explicacao          = TRUE,
                              mostrar_tendencia   = TRUE,
                              mostrar_coeficiente = TRUE,
                              mostrar_faixa       = TRUE,
                              colorir_por         = NULL,
                              rotulo_cores        = NULL,
                              cores               = c("ocean", "cinza"),
                              casas               = 2,
                              eixos               = c(1, 2),
                              setas               = 10,
                              contorno            = NULL,
                              tamanho_texto       = 12,
                              fonte               = c("sans", "serif"),
                              mostrar_codigo      = FALSE) {

  # Guardamos o nome do resultado, como o aluno o chamou.
  nome_resultado <- nome_do_objeto(substitute(resultado), padrao = "resultado")

  # Este gráfico desenha a correlação e as curvas de modelar_curva().
  conferir_resultado(resultado, c("clara_correlacao", "clara_curva", "clara_contagem", "clara_semelhancas",
                                  "clara_permanova", "clara_multipla", "clara_doses", "clara_tendencia"),
                     paste("grafico_dispersao() desenha a correlação de correlacionar(), as curvas de",
                           "modelar_curva() e de modelar_doses(), a série de modelar_tendencia(), os preditores de modelar_resposta() e os mapas de",
                           "explorar_semelhancas(), formar_grupos() e",
                           "comparar_perfis()."))
  if (inherits(resultado, "clara_contagem") && !resultado$nomes$numerico) {
    stop("Com categorias, a figura das contagens é grafico_medias().", call. = FALSE)
  }
  e_curva <- inherits(resultado, "clara_curva")

  # A coluna das cores, escrita com ou sem aspas; sem ela, uma cor só.
  coluna_cores <- if (missing(colorir_por) || is.null(substitute(colorir_por))) {
    NULL
  } else {
    rlang::as_name(rlang::ensym(colorir_por))
  }
  if (!is.null(coluna_cores) && !is.element(coluna_cores, names(resultado$dados))) {
    stop("Coluna não encontrada nos dados: ", coluna_cores, ".", call. = FALSE)
  }

  # Conferimos as escolhas antes de desenhar.
  fonte <- escolher_opcao(fonte, c("sans", "serif"), "fonte")
  if (identical(cores, c("ocean", "cinza"))) cores <- "ocean"
  conferir_sim_ou_nao(explicacao,          "explicacao")
  conferir_sim_ou_nao(mostrar_tendencia,   "mostrar_tendencia")
  conferir_sim_ou_nao(mostrar_coeficiente, "mostrar_coeficiente")
  conferir_sim_ou_nao(mostrar_faixa,       "mostrar_faixa")
  conferir_rotulo(rotulo_x, "rotulo_x")
  conferir_rotulo(rotulo_y, "rotulo_y")
  conferir_rotulo(rotulo_cores, "rotulo_cores")
  if (!is.numeric(casas) || length(casas) != 1 || casas < 0) {
    stop("casas aceita um número inteiro, como 1 ou 2.", call. = FALSE)
  }
  vetor_cores <- escolher_cores(cores)

  # O mapa das observações (em clara_semelhancas.R).
  if (inherits(resultado, c("clara_semelhancas", "clara_permanova"))) {
    return(grafico_dispersao_pca(
      resultado, nome_resultado, eixos, setas, rotulo_x, rotulo_y, titulo, explicacao, coluna_cores,
      rotulo_cores, vetor_cores, contorno, mostrar_coeficiente, tamanho_texto, fonte, mostrar_codigo))
  }
  if (!is.null(contorno)) {
    stop("contorno é dos mapas de explorar_semelhancas(), formar_grupos() e comparar_perfis(): tire-o.", call. = FALSE)
  }

  # As contagens com um preditor numérico (em clara_contagem.R).
  if (inherits(resultado, "clara_contagem")) {
    return(grafico_dispersao_contagem(
      resultado, nome_resultado, rotulo_x, rotulo_y, titulo, explicacao, mostrar_tendencia,
      mostrar_coeficiente, mostrar_faixa, coluna_cores, rotulo_cores, vetor_cores, casas,
      tamanho_texto, fonte, mostrar_codigo))
  }

  # Vários preditores, um painel para cada (em clara_multipla.R).
  if (inherits(resultado, "clara_multipla")) {
    return(grafico_dispersao_multipla(
      resultado, nome_resultado, rotulo_x, rotulo_y, titulo, explicacao, mostrar_tendencia,
      mostrar_coeficiente, mostrar_faixa, coluna_cores, rotulo_cores, vetor_cores, casas,
      tamanho_texto, fonte, mostrar_codigo))
  }

  # A resposta às doses, com as médias e a curva (em clara_doses.R).
  if (inherits(resultado, "clara_doses")) {
    return(grafico_dispersao_doses(
      resultado, nome_resultado, rotulo_x, rotulo_y, titulo, explicacao, mostrar_tendencia,
      mostrar_coeficiente, mostrar_faixa, coluna_cores, rotulo_cores, vetor_cores, casas,
      tamanho_texto, fonte, mostrar_codigo))
  }

  # A tendência no tempo (em clara_tendencia.R).
  if (inherits(resultado, "clara_tendencia")) {
    return(grafico_dispersao_tendencia(
      resultado, nome_resultado, rotulo_x, rotulo_y, titulo, explicacao, mostrar_tendencia,
      mostrar_coeficiente, mostrar_faixa, coluna_cores, rotulo_cores, vetor_cores,
      tamanho_texto, fonte, mostrar_codigo))
  }

  # A curva suave do Spearman precisa de valores diferentes em x bastantes.
  nomes   <- resultado$nomes
  # Nas curvas, o preditor vai ao eixo x e a resposta, ao y.
  if (e_curva) {
    nomes$variavel_x <- nomes$preditor
    nomes$variavel_y <- nomes$resposta
    nomes$rotulo_x   <- nomes$rotulo_preditor
    nomes$rotulo_y   <- nomes$rotulo_resposta
  }
  pearson <- identical(nomes$correlacao, "pearson")
  valores_x <- resultado$dados[[nomes$variavel_x]]
  if (!pearson && !e_curva && (dplyr::n_distinct(valores_x) < 10 || length(valores_x) > 5000)) {
    mostrar_tendencia <- FALSE
  }

  # A explicação do topo cita só as partes que aparecem na figura.
  texto_explicacao <- paste0(
    "Pontos: observações",
    if (mostrar_tendencia) if (pearson) "; linha tracejada: tendência em linha reta" else
      "; linha tracejada: tendência suave (loess)", ".")
  if (e_curva) {
    texto_explicacao <- paste0(
      "Pontos: observações",
      if (mostrar_tendencia) "; linha: curva ajustada",
      if (mostrar_tendencia && mostrar_faixa)
        paste0("; faixa: intervalo de confiança de ", format(nomes$confianca * 100), "% da curva"),
      ".")
  }

  # Numa curva que desce, o canto livre para a equação é o da direita.
  desce <- e_curva && stats::cov(valores_x, resultado$dados[[nomes$variavel_y]]) < 0

  # O preparo: só os objetos que as camadas pedidas vão usar.
  t <- trechos_grafico_dispersao
  preparo <- c(
    if (!is.null(coluna_cores)) trecho_de_cores(vetor_cores),
    t$pontos,
    if (e_curva && (mostrar_tendencia || mostrar_coeficiente)) trechos_curva_grafico[[nomes$curva]],
    if (e_curva && mostrar_coeficiente) equacoes_curva_grafico[[nomes$curva]],
    if (!e_curva && mostrar_coeficiente) t$coeficiente,
    t$eixos
  )

  # Os textos da figura: título, explicação, eixos e a legenda das cores.
  linhas_labs <- c(
    if (!is.null(titulo)) "    title    = \"<<TITULO>>\",",
    if (explicacao) "    subtitle = \"<<EXPLICACAO>>\",",
    if (!is.null(coluna_cores)) "    colour   = \"<<ROTULO_CORES>>\",",
    "    x        = \"<<ROTULO_X>>\",",
    "    y        = \"<<ROTULO_Y>>\""
  )

  # As camadas pedidas, na ordem em que se empilham, ligadas por +.
  camadas <- c(
    t$base,
    if (is.null(coluna_cores)) t$pontos_uma_cor else t$pontos_coloridos,
    if (!e_curva && mostrar_tendencia) if (pearson) t$tendencia_reta else t$tendencia_suave,
    if (e_curva && mostrar_tendencia) c(if (mostrar_faixa) trechos_curva_grafico$faixa,
                                        trechos_curva_grafico$linha),
    if (mostrar_coeficiente) if (e_curva) trechos_curva_grafico$texto else t$texto_coeficiente,
    if (mostrar_coeficiente) t$escalas_com_folga else t$escalas,
    if (!is.null(coluna_cores)) trechos_grafico_reta$escala_cor,
    paste(c("  labs(", linhas_labs, "  )"), collapse = "\n"),
    trechos_grafico_reta$tema
  )
  receita <- paste(c(trimws(preparo),
                     paste0("# A figura, camada por camada.\n",
                            paste(camadas, collapse = " +\n"))),
                   collapse = "\n\n")

  # Trocamos os marcadores pelos nomes e pelas escolhas desta figura.
  receita <- preencher_receita(receita, list(
    NUMEROS_CURVA       = trecho_numeros_curva,
    LADO_DO_TEXTO       = if (desce) "max" else "min",
    ALINHAR_TEXTO       = if (desce) 1 else 0,
    RESULTADO           = nome_resultado,
    CONFIANCA           = nomes$confianca,
    VARIAVEL_X          = nomes$variavel_x,
    VARIAVEL_Y          = nomes$variavel_y,
    GRUPOS              = coluna_cores,
    CORES_POR           = coluna_cores,
    SIMBOLO             = if (pearson) "r" else "ρ",
    ROTULO_X            = ou_entao(rotulo_x, nomes$rotulo_x),
    ROTULO_Y            = ou_entao(rotulo_y, nomes$rotulo_y),
    ROTULO_CORES        = ou_entao(rotulo_cores, ou_entao(coluna_cores, "")),
    TITULO              = ou_entao(titulo, ""),
    EXPLICACAO          = texto_explicacao,
    NIVEL               = nomes$confianca * 100,
    CASAS               = casas,
    TAMANHO             = tamanho_texto,
    FAMILIA_TEXTO       = if (fonte == "serif") ", family = \"serif\"" else "",
    FAMILIA_TEMA        = if (fonte == "serif") ", base_family = \"serif\"" else "",
    TAMANHO_COEFICIENTE = round(4 * tamanho_texto / 12, 1),
    TAMANHO_EXPLICACAO  = round(10 * tamanho_texto / 12, 1)
  ))

  # Rodamos a receita, mostrando o código antes, se o aluno pediu.
  executar_receita(
    receita        = receita,
    objetos        = rlang::set_names(list(resultado), nome_resultado),
    pacotes        = c("dplyr", "ggplot2"),
    mostrar_codigo = mostrar_codigo
  )
}

# Os trechos da receita de grafico_dispersao().
trechos_grafico_dispersao <- list()

trechos_grafico_dispersao$pontos <- "
# As observações usadas na análise.
pontos <- <<RESULTADO>>$dados"

trechos_grafico_dispersao$coeficiente <- "
# O coeficiente, o intervalo, o p e o n, escritos com vírgula decimal. O texto
# fica no canto de cima que a nuvem deixa livre: à esquerda se ela sobe, à
# direita se ela desce.
com_virgula <- function(x, casas = 2) {
  formatC(x, format = \"f\", digits = casas, decimal.mark = \",\")
}
teste   <- <<RESULTADO>>$teste
texto_p <- if_else(teste$p < 0.001, \"p < 0,001\", paste(\"p =\", com_virgula(teste$p, 3)))
texto_coeficiente <- paste0(
  \"<<SIMBOLO>> = \", com_virgula(teste$coeficiente, <<CASAS>>),
  \" (IC <<NIVEL>>%: \", com_virgula(teste$ic_inf, <<CASAS>>),
  \" a \", com_virgula(teste$ic_sup, <<CASAS>>), \")\\n\",
  texto_p, \"; n = \", nrow(pontos)
)
desce <- teste$coeficiente < 0"

trechos_grafico_dispersao$eixos <- "
# Os números dos eixos com vírgula decimal, sem notação científica (1e+05); a
# partir de 10 mil, com o ponto dos milhares.
numeros_do_eixo <- function(x) {
  milhar <- if (any(abs(x) >= 10000, na.rm = TRUE)) \".\" else \"\"
  format(x, big.mark = milhar, decimal.mark = \",\", scientific = FALSE, trim = TRUE)
}"

trechos_grafico_dispersao$base <- "ggplot(pontos, aes(x = <<VARIAVEL_X>>, y = <<VARIAVEL_Y>>))"

trechos_grafico_dispersao$pontos_uma_cor <-
  "  geom_point(size = 2.2, alpha = 0.7, colour = \"#2E7D8F\")"

trechos_grafico_dispersao$pontos_coloridos <-
  "  geom_point(aes(colour = factor(<<CORES_POR>>)), size = 2.2, alpha = 0.7)"

trechos_grafico_dispersao$tendencia_reta <- "  geom_smooth(method = \"lm\", formula = y ~ x, se = FALSE,
              linetype = \"dashed\", linewidth = 0.8, colour = \"#0F3B5F\")"

trechos_grafico_dispersao$tendencia_suave <- "  geom_smooth(method = \"loess\", formula = y ~ x, se = FALSE,
              linetype = \"dashed\", linewidth = 0.8, colour = \"#0F3B5F\")"

trechos_grafico_dispersao$texto_coeficiente <- "  annotate(
    \"text\", label = texto_coeficiente,
    x = if_else(desce, max(pontos$<<VARIAVEL_X>>), min(pontos$<<VARIAVEL_X>>)), y = Inf,
    hjust = if_else(desce, 1, 0), vjust = 1.2, lineheight = 1.1,
    size = <<TAMANHO_COEFICIENTE>>, colour = \"#0F3B5F\"<<FAMILIA_TEXTO>>
  )"

trechos_grafico_dispersao$escalas <- "  scale_x_continuous(labels = numeros_do_eixo) +
  scale_y_continuous(labels = numeros_do_eixo)"

trechos_grafico_dispersao$escalas_com_folga <- "  scale_x_continuous(labels = numeros_do_eixo) +
  scale_y_continuous(
    labels = numeros_do_eixo,
    expand = expansion(mult = c(0.05, 0.2))   # espaço em cima, para o texto
  )"


# As receitas da correlação para qualquer análise -----------------------------

# O coeficiente já é o tamanho de efeito; no Pearson, entra também o r².
receitas_efeito$correlacao_pearson <- "
# O r já é o tamanho de efeito. O r² é a fração da variação que as duas
# variáveis têm em comum; os limites dele saem dos limites do r (se o
# intervalo do r passa pelo zero, o menor r² possível é zero).
teste <- <<RESULTADO>>$teste

# A leitura segue os limites de Cohen para r: 0,1; 0,3; 0,5.
tibble(
  medida = c(\"r de Pearson\", \"r²\"),
  valor  = c(teste$coeficiente, teste$coeficiente^2),
  ic_inf = c(teste$ic_inf,
             if_else(teste$ic_inf * teste$ic_sup < 0, 0, min(teste$ic_inf^2, teste$ic_sup^2))),
  ic_sup = c(teste$ic_sup, max(teste$ic_inf^2, teste$ic_sup^2)),
  leitura = case_when(
    abs(teste$coeficiente) < 0.1 ~ \"muito pequeno\",
    abs(teste$coeficiente) < 0.3 ~ \"pequeno\",
    abs(teste$coeficiente) < 0.5 ~ \"médio\",
    .default                     = \"grande\"
  )
)"

receitas_efeito$correlacao_spearman <- "
# O ρ de Spearman já é o tamanho de efeito. A leitura segue os limites de
# Cohen para r: 0,1; 0,3; 0,5.
<<RESULTADO>>$teste |>
  transmute(
    medida  = \"ρ de Spearman\",
    valor   = coeficiente,
    ic_inf,
    ic_sup,
    leitura = case_when(
      abs(valor) < 0.1 ~ \"muito pequeno\",
      abs(valor) < 0.3 ~ \"pequeno\",
      abs(valor) < 0.5 ~ \"médio\",
      .default         = \"grande\"
    )
  )"

# As frases: o começo e o fim servem às duas; o meio é de cada uma.
receita_textos_correlacao <- "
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
teste        <- <<RESULTADO>>$teste
coeficiente  <- teste$coeficiente
pressupostos <- <<RESULTADO>>$pressupostos
r_pearson    <- <<RESULTADO>>$coeficientes$valor[1]
rho_spearman <- <<RESULTADO>>$coeficientes$valor[2]
bilateral    <- \"<<ALTERNATIVA>>\" == \"bilateral\"
evidente     <- teste$p < alfa

# 3. A amostra: quantas observações entraram e quantas ficaram de fora.
texto_amostra <- case_when(
  amostra$excluidas == 0 ~
    paste0(\"O conjunto final de dados reuniu \", amostra$usadas,
           \" observações com <<ROTULO_X>> e <<ROTULO_Y>>.\"),
  .default =
    paste0(\"De \", amostra$total, \" observações, \",
           if_else(amostra$excluidas == 1, \"1 foi excluída\",
                   paste(amostra$excluidas, \"foram excluídas\")),
           \" por falta de uma das medidas; o conjunto final reuniu \", amostra$usadas,
           \" observações com <<ROTULO_X>> e <<ROTULO_Y>>.\")
)

# 4. O teste numa frase, com a conclusão escrita conforme o p. O sentido vem
#    do sinal do coeficiente; no teste unilateral, da hipótese escrita.
sentido <- if_else(coeficiente > 0, \"positiva\", \"negativa\")
procurada <- case_when(bilateral                      ~ \"\",
                       \"<<ALTERNATIVA>>\" == \"maior\" ~ \" positiva\",
                       .default                       = \" negativa\")
<<NUMEROS_DO_TESTE>>
texto_teste <- case_when(
  evidente ~
    paste0(\"Houve correlação \", sentido, \" entre <<ROTULO_X>> e <<ROTULO_Y>> (\", numeros,
           \"): valores maiores de uma tendem a acompanhar valores \",
           if_else(coeficiente > 0, \"maiores\", \"menores\"), \" da outra.\"),
  .default =
    paste0(\"Não houve evidência de correlação\", procurada,
           \" entre <<ROTULO_X>> e <<ROTULO_Y>> (\", numeros, \").\")
)

# 5. Tamanho de efeito, com a leitura de Cohen para r.
classe <- case_when(
  abs(coeficiente) < 0.1 ~ \"muito pequeno\",
  abs(coeficiente) < 0.3 ~ \"pequeno\",
  abs(coeficiente) < 0.5 ~ \"médio\",
  .default               = \"grande\"
)
<<EFEITO>>

# 6. Pressupostos e alerta: o que pede cuidado antes de concluir. A primeira
#    situação que se aplica é a que vai ao texto.
perfeita <- abs(coeficiente) > 1 - 1e-9
<<PRESSUPOSTOS>>

# 7. Poder do teste: só entra no texto quando muda a leitura, isto é, sem
#    evidência e com poder abaixo de 80%.
poder <- pwr.r.test(n = amostra$usadas, r = max(min(coeficiente, 0.999), -0.999),
                    sig.level = alfa, alternative = \"<<ALTERNATIVE>>\")$power
texto_poder <- case_when(
  !evidente & poder < 0.80 ~
    paste0(\"A ausência de evidência não deve ser lida como ausência de correlação: \",
           \"para o coeficiente observado, o poder do teste foi de apenas \",
           com_virgula(100 * poder, 0), \"%. Uma amostra maior daria mais segurança à conclusão.\"),
  .default = \"\"
)

# 8. Síntese: o resultado principal numa frase só, com o limite dela.
texto_sintese <- paste0(
  \"Na amostra de \", amostra$usadas, \" observações, \",
  if_else(evidente, paste(\"houve correlação\", sentido),
          paste0(\"não houve evidência de correlação\", procurada)),
  \" entre <<ROTULO_X>> e <<ROTULO_Y>> (\", simbolo, \" = \", com_virgula(coeficiente, <<CASAS>>), \"; \",
  texto_p(teste$p), \"). A correlação mede quanto as duas variam juntas; ela não demonstra que \",
  \"uma cause a outra.\"
)

# 9. A nota da tabela do teste e a legenda da figura principal.
<<NOTA_E_LEGENDA>>

# 10. Todas as frases, numa lista com partes nomeadas.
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

receitas_textos$correlacao_pearson <- preencher_receita(receita_textos_correlacao, list(
  NUMEROS_DO_TESTE = "simbolo <- \"*r*\"
numeros <- paste0(
  \"*r* = \", com_virgula(coeficiente, <<CASAS>>), \"; IC <<NIVEL>>%: \",
  com_virgula(teste$ic_inf, <<CASAS>>), \" a \", com_virgula(teste$ic_sup, <<CASAS>>), \"; *t*(\",
  teste$gl, \") = \", com_virgula(teste$t), \"; \", texto_p(teste$p),
  if_else(bilateral, \"\", \"; teste unilateral\")
)",
  EFEITO = "texto_efeito <- paste0(
  \"As duas variáveis têm em comum \", com_virgula(100 * coeficiente^2, 1),
  \"% da variação (*r*² = \", com_virgula(coeficiente^2, 3), \"), um efeito \", classe,
  \" pelos critérios de referência de Cohen.\"
)",
  PRESSUPOSTOS = "frases <- pressupostos |>
  mutate(
    variavel = c(\"<<ROTULO_X>>\", \"<<ROTULO_Y>>\"),
    frase    = case_when(
      is.na(p)  ~ paste0(\"A normalidade de \", variavel, \" não foi testada, porque o \",
                         \"Shapiro-Wilk aceita até 5000 observações.\"),
      p >= alfa ~ paste0(\"Normalidade de \", variavel, \", pelo Shapiro-Wilk (*W* = \",
                         com_virgula(estatistica, 3), \"; \", texto_p(p),
                         \"): sem evidência contra o pressuposto.\"),
      .default  = paste0(\"Normalidade de \", variavel, \", pelo Shapiro-Wilk (*W* = \",
                         com_virgula(estatistica, 3), \"; \", texto_p(p),
                         \"): o teste rejeitou o pressuposto.\")
    )
  )
texto_pressupostos <- paste(
  paste(frases$frase, collapse = \" \"),
  \"A relação em linha reta se confere na figura, e a independência das observações, no\",
  \"delineamento: medidas repetidas do mesmo indivíduo tornam o *p* otimista.\"
)
comparacao <- paste0(\"(ρ = \", com_virgula(rho_spearman, <<CASAS>>), \"; *r* = \",
                     com_virgula(r_pearson, <<CASAS>>), \")\")
texto_alerta <- case_when(
  perfeita ~
    paste(\"A correlação é perfeita, o que quase nunca acontece com medidas independentes:\",
          \"confira se uma das colunas não foi calculada a partir da outra.\"),
  abs(rho_spearman) - abs(r_pearson) > 0.1 ~
    paste(\"O ρ de Spearman ficou bem acima do *r*\", comparacao, \"em valor absoluto: a relação\",
          \"pode ser curva ou ter pontos extremos. Olhe a figura; se ela só sobe ou só desce,\",
          \"sem ser reta, a correlação de Spearman a descreve melhor.\"),
  abs(r_pearson) - abs(rho_spearman) > 0.1 ~
    paste(\"O *r* ficou bem acima do ρ de Spearman\", comparacao, \"em valor absoluto: poucos\",
          \"pontos extremos podem estar criando a correlação. Procure-os na figura e confira-os\",
          \"na planilha.\"),
  any(pressupostos$p < alfa, na.rm = TRUE) & amostra$usadas >= 30 ~
    paste(\"Pelo menos uma das variáveis se afastou da normalidade. Com 30 ou mais observações,\",
          \"o teste do *r* é pouco sensível a desvios moderados; confira nos gráficos Q-Q se não\",
          \"há assimetria forte ou valores extremos.\"),
  any(pressupostos$p < alfa, na.rm = TRUE) ~
    paste(\"Pelo menos uma das variáveis se afastou da normalidade, e a amostra é pequena.\",
          \"Avalie o desvio nos gráficos Q-Q e considere a correlação de Spearman.\"),
  .default =
    paste(\"O *r* só mede a relação em linha reta: uma relação curva forte pode dar um *r*\",
          \"perto de zero. Confira a figura antes de concluir.\")
)",
  NOTA_E_LEGENDA = "texto_nota_tabela <- paste0(
  \"r: coeficiente de correlação de Pearson; IC: intervalo de confiança de <<NIVEL>>%, pela \",
  \"transformação z de Fisher; GL: graus de liberdade. \",
  if_else(bilateral, \"Teste bilateral\", \"Teste unilateral\"),
  \" (α = \", com_virgula(alfa), \").\"
)
texto_legenda_figura <- paste0(
  \"Relação entre <<ROTULO_X>> e <<ROTULO_Y>>. Os pontos representam as observações, e a linha \",
  \"tracejada, a tendência em linha reta, só para guiar o olhar (*r* de Pearson = \",
  com_virgula(coeficiente, <<CASAS>>), \"; *n* = \", amostra$usadas, \").\"
)"
))

receitas_textos$correlacao_spearman <- preencher_receita(receita_textos_correlacao, list(
  NUMEROS_DO_TESTE = "simbolo <- \"ρ\"
numeros <- paste0(
  \"ρ de Spearman = \", com_virgula(coeficiente, <<CASAS>>), \"; IC <<NIVEL>>%: \",
  com_virgula(teste$ic_inf, <<CASAS>>), \" a \", com_virgula(teste$ic_sup, <<CASAS>>), \"; \",
  texto_p(teste$p), if_else(bilateral, \"\", \"; teste unilateral\")
)",
  EFEITO = "texto_efeito <- paste0(
  \"O coeficiente, calculado nos postos, corresponde a um efeito \", classe,
  \" pelos critérios de referência de Cohen.\"
)",
  PRESSUPOSTOS = "repetidos <- pressupostos$distintos < pressupostos$valores
texto_pressupostos <- paste(
  \"A correlação de Spearman não supõe distribuição normal nem relação em linha reta.\",
  if_else(any(repetidos),
          \"Há valores repetidos (empates), e por isso o *p* vem da aproximação pela distribuição *t*.\",
          \"Não há valores repetidos (empates) nas duas medidas.\"),
  \"A tendência, só de subida ou só de descida, se confere na figura, e a independência das\",
  \"observações, no delineamento: medidas repetidas do mesmo indivíduo tornam o *p* otimista.\"
)
texto_alerta <- case_when(
  perfeita ~
    paste(\"A ordem das duas medidas coincide por inteiro. Confira se uma das colunas não foi\",
          \"calculada a partir da outra; com ρ igual a 1 ou -1, o intervalo não tem largura e\",
          \"não informa a incerteza.\"),
  amostra$usadas < 10 ~
    paste0(\"Com só \", amostra$usadas, \" observações, uma troca de posição já muda bastante o ρ. \",
           \"Leia o intervalo de confiança como aproximado.\"),
  any(pressupostos$distintos < pressupostos$valores / 2) ~
    paste(\"Mais da metade dos valores de uma das medidas se repete. Muitos empates tiram\",
          \"informação dos postos: leia o ρ e o *p* com cautela.\"),
  .default =
    paste(\"O ρ descreve uma tendência só de subida ou só de descida: uma relação em U pode dar\",
          \"um ρ perto de zero. Confira a figura antes de concluir.\")
)",
  NOTA_E_LEGENDA = "texto_nota_tabela <- paste0(
  \"ρ: coeficiente de correlação de Spearman, calculado nos postos; IC: intervalo de confiança de \",
  \"<<NIVEL>>%, pela transformação z de Fisher com o erro padrão de Bonett e Wright; \",
  case_when(teste$p_por == \"exato\"         ~ \"p exato\",
            teste$p_por == \"aproximação t\" ~ \"p pela distribuição t\",
            .default                       = \"p pela série de Edgeworth\"), \". \", if_else(bilateral, \"Teste bilateral\", \"Teste unilateral\"),
  \" (α = \", com_virgula(alfa), \").\"
)
texto_legenda_figura <- paste0(
  \"Relação entre <<ROTULO_X>> e <<ROTULO_Y>>. Os pontos representam as observações; a linha \",
  \"tracejada, quando aparece, é uma tendência suave (loess), só para guiar o olhar (ρ de \",
  \"Spearman = \", com_virgula(coeficiente, <<CASAS>>), \"; *n* = \", amostra$usadas, \").\"
)"
))

# Q-Q da correlação de Pearson: um painel por variável, como o Shapiro-Wilk.
receitas_qq$correlacao_pearson <- "
# As duas variáveis numa coluna só, uma embaixo da outra.
valores <- bind_rows(
  <<RESULTADO>>$dados |> transmute(variavel = \"<<ROTULO_X>>\", valor = <<VARIAVEL_X>>),
  <<RESULTADO>>$dados |> transmute(variavel = \"<<ROTULO_Y>>\", valor = <<VARIAVEL_Y>>)
) |>
  mutate(variavel = factor(variavel, levels = unique(variavel)))

# Q-Q: os valores de cada variável contra os quantis da distribuição normal.
ggplot(valores, aes(sample = valor)) +
  stat_qq(size = 2.2, alpha = 0.7, colour = \"#2E7D8F\") +
  stat_qq_line(colour = \"#E76F51\") +
  facet_wrap(vars(variavel), scales = \"free_y\") +
  labs(
    title = paste(\"Pontos perto da reta: valores compatíveis com a normal.\",
                  \"Caudas que se afastam indicam assimetria ou valores extremos.\",
                  sep = \"\\n\"),
    x     = \"Quantis teóricos\",
    y     = \"Valores observados\"
  ) +
  theme_classic(base_size = 12) +
  theme(plot.title = element_text(size = 10, colour = \"grey30\"),
        plot.title.position = \"plot\",
        strip.background = element_blank(),
        panel.spacing = unit(1.5, \"lines\"))"

# As receitas de exibir_teste() e exibir_resumo().
receitas_tabela_teste$correlacao_pearson <- "<<NUMEROS>>

# 2. O teste numa linha: o r, o intervalo, t, GL e p.
tabela <- <<RESULTADO>>$teste |>
  transmute(Variáveis = \"<<ROTULO_X>>\\ne <<ROTULO_Y>>\",   # \\n quebra a linha
            n         = <<RESULTADO>>$amostra$usadas,
            r         = com_virgula(coeficiente, <<CASAS>>),
            `<<ROTULO_IC>>`  = paste(com_virgula(ic_inf, <<CASAS>>), \"a\", com_virgula(ic_sup, <<CASAS>>)),
            t         = com_virgula(t),
            GL        = gl,
            p         = texto_p(p))

# 3. A tabela no tema escolhido.
tabela |>
  <<TEMA>> <<NOTA>>"

receitas_tabela_teste$correlacao_spearman <- "<<NUMEROS>>

# 2. O teste numa linha: o ρ, o intervalo e o p.
tabela <- <<RESULTADO>>$teste |>
  transmute(Variáveis = \"<<ROTULO_X>>\\ne <<ROTULO_Y>>\",   # \\n quebra a linha
            n         = <<RESULTADO>>$amostra$usadas,
            ρ         = com_virgula(coeficiente, <<CASAS>>),
            `<<ROTULO_IC>>`  = paste(com_virgula(ic_inf, <<CASAS>>), \"a\", com_virgula(ic_sup, <<CASAS>>)),
            p         = texto_p(p))

# 3. A tabela no tema escolhido.
tabela |>
  <<TEMA>> <<NOTA>>"

# O resumo de cada variável: com o Pearson, a média e o desvio padrão; com o
# Spearman, a mediana e os quartis.
receitas_tabela_resumo$correlacao_pearson <- "<<NUMEROS>>

# 2. Uma linha por variável: n, média ± desvio padrão, mínimo e máximo.
tabela <- <<RESULTADO>>$resumo |>
  transmute(Variável         = c(\"<<ROTULO_X>>\", \"<<ROTULO_Y>>\"),
            n,
            `Média ± DP`      = paste(com_virgula(media, <<CASAS>>), \"±\", com_virgula(dp, <<CASAS>>)),
            `Mínimo a máximo` = paste(com_virgula(minimo, <<CASAS>>), \"a\", com_virgula(maximo, <<CASAS>>)))

# 3. A tabela no tema escolhido.
tabela |>
  <<TEMA>> <<NOTA>>"

receitas_tabela_resumo$correlacao_spearman <- "<<NUMEROS>>

# 2. Uma linha por variável: n, mediana, quartis, mínimo e máximo.
tabela <- <<RESULTADO>>$resumo |>
  transmute(Variável         = c(\"<<ROTULO_X>>\", \"<<ROTULO_Y>>\"),
            n,
            Mediana          = com_virgula(mediana, <<CASAS>>),
            `Q1 a Q3`         = paste(com_virgula(q1, <<CASAS>>), \"a\", com_virgula(q3, <<CASAS>>)),
            `Mínimo a máximo` = paste(com_virgula(minimo, <<CASAS>>), \"a\", com_virgula(maximo, <<CASAS>>)))

# 3. A tabela no tema escolhido.
tabela |>
  <<TEMA>> <<NOTA>>"


# Exibição no console ----------------------------------------------------------

#' @export
print.clara_correlacao <- function(x, ...) {
  pearson <- x$nomes$correlacao == "pearson"

  # Título e tamanho da amostra.
  cat("\nCorrelação de ", if (pearson) "Pearson" else "Spearman", ": ", x$nomes$rotulo_x,
      " e ", x$nomes$rotulo_y, "\n", sep = "")
  cat(x$amostra$usadas, "observações")
  if (x$amostra$excluidas > 0) {
    cat(" (", x$amostra$excluidas, " de ", x$amostra$total,
        " excluídas por falta de uma das medidas)", sep = "")
  }
  cat("\n")

  # O teste, com a conclusão numa frase.
  cat("\n# Teste", if (alternativa_do(x) != "bilateral") paste0(" (unilateral: \"", alternativa_do(x), "\")"),
      "\n", sep = "")
  print(x$teste)
  cat(if (pearson) "r" else "ρ", " = ", formatar_numero(x$teste$coeficiente), " (",
      rotulo_ic(x$nomes$confianca), ": ", formatar_numero(x$teste$ic_inf), " a ",
      formatar_numero(x$teste$ic_sup), "); ", formatar_p(x$teste$p, no_texto = TRUE), ": ",
      if (x$teste$p < 1 - x$nomes$confianca) "há" else "não há", " evidência de correlação.\n", sep = "")

  # Os dois coeficientes, para comparar.
  cat("\n# Os dois coeficientes\n")
  print(x$coeficientes)

  # Cada variável sozinha e os pressupostos.
  cat("\n# Cada variável\n")
  print(x$resumo)
  cat("\n# Pressupostos\n")
  print(x$pressupostos)
  cat("A forma da relação se confere em grafico_dispersao(); a independência, no delineamento.\n")

  # Um lembrete das partes que podem ser abertas com $.
  cat("\nPartes do resultado: $teste $coeficientes $resumo $pressupostos $amostra $dados\n")

  invisible(x)
}
