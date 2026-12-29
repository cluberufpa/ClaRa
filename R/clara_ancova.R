# =============================================================================
#  ClaRa: comparar médias com uma covariável (ANCOVA)
# =============================================================================
#
#  comparar_medias_ajustadas(): a análise de covariância. A pergunta é parecida
#  com a da ANOVA de um fator (a média da resposta difere entre os grupos?),
#  mas os grupos são comparados com a covariável no mesmo valor para todos: o
#  peso final com o mesmo peso inicial, a captura com o mesmo esforço. O modelo
#  é uma reta por grupo, todas com a mesma inclinação (retas paralelas); os
#  grupos diferem na altura das retas.
#
#  A figura principal é grafico_retas_paralelas(); as funções para qualquer
#  análise ganham aqui as receitas da ANCOVA.
# =============================================================================


# A covariável -----------------------------------------------------------------

# Confere a coluna da covariável.
conferir_covariavel <- function(dados, covariavel, colunas_da_analise) {
  problema <- dplyr::case_when(
    !is.element(covariavel, names(dados)) ~
      paste("Coluna não encontrada nos dados:", covariavel),
    make.names(covariavel) != covariavel ~
      "Use um nome de coluna sem espaços nem símbolos, como peso_inicial. Renomeie com rename().",
    is.element(covariavel, colunas_da_analise) ~
      "A covariável precisa de uma coluna própria, diferente da resposta e dos grupos.",
    !is.numeric(dados[[covariavel]]) ~
      paste0("A covariável (", covariavel, ") precisa ser numérica: é uma medida, ",
             "como o peso inicial ou o esforço de pesca."),
    .default = "nenhum"
  )
  if (problema != "nenhum") stop(problema, call. = FALSE)
}


# comparar_medias_ajustadas() --------------------------------------------------
#' Com a covariável no mesmo valor para todos, a média difere entre os grupos?
#'
#' É a ANCOVA. Uma **covariável** é uma medida que também afeta a resposta, como o peso inicial, o comprimento ou o esforço de pesca. Se ela difere entre os grupos, a média observada mistura os dois efeitos. Aqui, os grupos são comparados com a covariável no mesmo valor para todos.
#'
#' O modelo é uma reta por grupo, todas com a mesma inclinação. As médias comparadas são as ajustadas (na média geral da covariável), pelo teste de Tukey, e os pressupostos ganham o paralelismo das retas. A figura principal é [grafico_retas_paralelas()].
#'
#' A análise supõe variâncias iguais nos grupos e não leva blocos. Sem covariável, use [comparar_medias()]. Se as retas não são paralelas, a diferença entre os grupos muda com a covariável: compare as retas, com `relacionar_variaveis(grupos = )`.
#'
#' @param dados a tabela, com uma linha por observação
#' @param resposta a coluna numérica medida (peso final, captura...)
#' @param grupos a coluna que diz o grupo de cada observação
#' @param covariavel a coluna numérica da covariável: uma medida que também afeta a resposta e que se quer descontar (peso inicial, comprimento, esforço)
#' @param rotulo_resposta como chamar a resposta nos gráficos e nos textos (ex.: "Peso final (g)"); sem ele, vai o nome da coluna
#' @param rotulo_grupos como chamar os grupos nos gráficos e nos textos (ex.: "Ração"); sem ele, vai o nome da coluna
#' @param rotulo_covariavel como chamar a covariável nos gráficos e nos textos (ex.: "Peso inicial (g)"); sem ele, vai o nome da coluna
#' @param confianca nível de confiança dos intervalos (padrão 0.95); a significância dos testes é 1 - confianca
#' @param mostrar_codigo TRUE imprime o código R antes do resultado
#'
#' @return Devolve uma lista. Cada parte se abre com $:
#'
#' - `resultado$anova`: a tabela da ANCOVA (soma de quadrados Tipo II)
#' - `resultado$resumo`: n, a média da covariável, a média observada e a ajustada de cada grupo (com EP, IC e letra)
#' - `resultado$inclinacao`: a inclinação comum das retas, com IC, t e p
#' - `resultado$covariavel_media`: o valor da covariável em que as médias foram ajustadas
#' - `resultado$pares`: as comparações de Tukey entre as médias ajustadas
#' - `resultado$pressupostos`: Shapiro-Wilk, Levene e o paralelismo das retas, com uma leitura de cada um
#' - `resultado$amostra`, `resultado$dados` e `resultado$modelo`: a contagem das observações, as usadas na análise e o modelo lm()
#'
#' @examples
#' # ANCOVA: o peso final de tilápias com três rações, com o peso inicial
#' # como covariável.
#' tilapias <- data.frame(
#'   racao        = rep(c("R1", "R2", "R3"), each = 6),
#'   peso_inicial = c(10.2, 11.5, 12.1, 9.8, 13.0, 11.1,
#'                              12.4, 10.9, 9.5, 13.3, 11.8, 10.4,
#'                              11.0, 12.7, 10.1, 9.9, 13.5, 12.2),
#'   peso_final   = c(41.3, 44.0, 45.9, 40.1, 47.2, 43.4,
#'                              49.8, 46.2, 43.7, 52.4, 48.9, 45.8,
#'                              42.9, 47.1, 41.0, 40.8, 49.0, 46.1)
#' )
#'
#' tilapias |>
#'   comparar_medias_ajustadas(resposta          = peso_final,
#'                             grupos            = racao,
#'                             covariavel        = peso_inicial,
#'                             rotulo_resposta   = "Peso final (g)",
#'                             rotulo_grupos     = "Ração",
#'                             rotulo_covariavel = "Peso inicial (g)")
#'
#' @concept Comparar médias
#' @export
comparar_medias_ajustadas <- function(dados,
                                      resposta          = NULL,
                                      grupos            = NULL,
                                      covariavel        = NULL,
                                      rotulo_resposta   = NULL,
                                      rotulo_grupos     = NULL,
                                      rotulo_covariavel = NULL,
                                      confianca         = 0.95,
                                      mostrar_codigo    = FALSE) {

  # Guardamos o nome da tabela e os das colunas, como o aluno os escreveu.
  nome_dados        <- nome_do_objeto(substitute(dados), padrao = "dados")
  coluna_resposta   <- coluna_opcional(rlang::enquo(resposta))
  coluna_grupos     <- coluna_opcional(rlang::enquo(grupos))
  coluna_covariavel <- coluna_opcional(rlang::enquo(covariavel))
  if (is.null(coluna_resposta) || is.null(coluna_grupos) || is.null(coluna_covariavel)) {
    stop("comparar_medias_ajustadas() precisa de três colunas: resposta =, grupos = e ",
         "covariavel =. Sem covariável, use comparar_medias().", call. = FALSE)
  }

  # Antes de calcular, conferimos se as colunas existem e servem para comparar.
  conferir_colunas(dados, coluna_resposta, coluna_grupos)
  conferir_covariavel(dados, coluna_covariavel, c(coluna_resposta, coluna_grupos))
  conferir_rotulo(rotulo_resposta, "rotulo_resposta")
  conferir_rotulo(rotulo_grupos, "rotulo_grupos")
  conferir_rotulo(rotulo_covariavel, "rotulo_covariavel")

  # Trocamos os marcadores da receita pelos nomes desta análise.
  receita <- preencher_receita(receitas_medias$ancova, list(
    DADOS      = nome_dados,
    RESPOSTA   = coluna_resposta,
    GRUPOS     = coluna_grupos,
    COVARIAVEL = coluna_covariavel,
    CONFIANCA  = confianca,
    ALFA       = 1 - confianca,
    QUANTIL    = 1 - (1 - confianca) / 2
  ))

  # Rodamos a receita, mostrando o código antes, se o aluno pediu.
  resultado <- executar_receita(
    receita        = receita,
    objetos        = rlang::set_names(list(dados), nome_dados),
    pacotes        = pacotes_medias$ancova,
    mostrar_codigo = mostrar_codigo
  )

  # Anotamos no resultado o que foi analisado; as outras funções vão precisar.
  resultado$nomes <- list(
    dados             = nome_dados,
    resposta          = coluna_resposta,
    grupos            = coluna_grupos,
    rotulo_resposta   = ou_entao(rotulo_resposta, coluna_resposta),
    rotulo_grupos     = ou_entao(rotulo_grupos, coluna_grupos),
    confianca         = confianca,
    analise           = "ancova",
    variancias_iguais = TRUE,
    alternativa       = "bilateral",
    delineamento      = "dic",
    covariavel        = coluna_covariavel,
    rotulo_covariavel = ou_entao(rotulo_covariavel, coluna_covariavel)
  )

  # A ANCOVA tem a sua etiqueta, além da das médias: o console e a figura são outros.
  structure(resultado, class = c("clara_ancova", "clara_medias"))
}


# A receita da análise ---------------------------------------------------------

# Uma covariável: ANCOVA com retas paralelas, pressupostos (com o
# paralelismo), médias ajustadas, Tukey sobre elas e letras.
receitas_medias$ancova <- "
# 1. As observações da análise: só as linhas com resposta, grupo e
#    covariável. O droplevels() tira da lista os grupos que ficaram sem dados.
dados_analise <- <<DADOS>> |>
  filter(!is.na(<<RESPOSTA>>), !is.na(<<GRUPOS>>), !is.na(<<COVARIAVEL>>)) |>
  mutate(<<GRUPOS>> = factor(<<GRUPOS>>)) |>
  droplevels()

# Quantas observações havia, quantas entraram e quantas ficaram de fora.
amostra <- tibble(
  total     = nrow(<<DADOS>>),
  usadas    = nrow(dados_analise),
  excluidas = total - usadas
)

# 2. Resumo de cada grupo, como os dados vieram: tamanho, média e desvio
#    padrão da resposta, e a média da covariável. Se a covariável difere
#    entre os grupos, a média observada mistura os dois efeitos.
resumo <- dados_analise |>
  group_by(<<GRUPOS>>) |>
  summarise(
    n          = n(),
    media      = mean(<<RESPOSTA>>),
    dp         = sd(<<RESPOSTA>>),
    covariavel = mean(<<COVARIAVEL>>)
  )

# 3. ANCOVA: <<RESPOSTA>> explicado pela covariável <<COVARIAVEL>> e pelos
#    grupos de <<GRUPOS>>. Uma reta para cada grupo, todas com a mesma
#    inclinação (retas paralelas); os grupos diferem na altura das retas.
modelo <- lm(<<RESPOSTA>> ~ <<COVARIAVEL>> + <<GRUPOS>>, data = dados_analise)

#    A tabela usa somas de quadrados do Tipo II (Anova(), do car): o efeito
#    dos grupos descontada a covariável, e o da covariável descontados os
#    grupos. A ordem dos termos na fórmula não muda o resultado.
anova <- Anova(modelo, type = 2) |>
  tidy() |>
  transmute(
    fonte = if_else(term == \"Residuals\", \"Resíduos\", term),
    gl    = df,
    sq    = sumsq,
    qm    = sumsq / df,
    f     = statistic,
    p     = p.value
  )

#    A inclinação comum: quanto a resposta muda a cada unidade da
#    covariável, dentro de qualquer grupo.
inclinacao <- modelo |>
  tidy(conf.int = TRUE, conf.level = <<CONFIANCA>>) |>
  filter(term == \"<<COVARIAVEL>>\") |>
  transmute(
    estimativa = estimate,
    ep         = std.error,
    ic_inf     = conf.low,
    ic_sup     = conf.high,
    t          = statistic,
    p          = p.value
  )

# 4. Pressupostos: normalidade dos resíduos, igualdade das variâncias entre
#    os grupos e paralelismo das retas. O Levene usa os resíduos, porque a
#    resposta ainda carrega o efeito da covariável.
diagnostico <- dados_analise |>
  mutate(residuo = residuals(modelo))

normalidade <- shapiro.test(diagnostico$residuo) |> tidy()
variancias  <- leveneTest(residuo ~ <<GRUPOS>>, data = diagnostico) |> tidy()

#    Paralelismo (homogeneidade das inclinações): um modelo com uma
#    inclinação para cada grupo (a interação) ajusta melhor? Se ajustar, as
#    retas não são paralelas, e a diferença entre os grupos muda com a
#    covariável.
retas_livres <- lm(<<RESPOSTA>> ~ <<COVARIAVEL>> * <<GRUPOS>>, data = dados_analise)
paralelismo  <- anova(modelo, retas_livres) |> tidy() |> slice(2)

pressupostos <- tibble(
  pressuposto = c(\"Normalidade dos resíduos\", \"Homogeneidade das variâncias\",
                  \"Paralelismo das retas\"),
  teste       = c(\"Shapiro-Wilk\", \"Levene\", \"teste da interação covariável × grupos\"),
  estatistica = c(normalidade$statistic, variancias$statistic, paralelismo$statistic),
  p           = c(normalidade$p.value, variancias$p.value, paralelismo$p.value)
) |>
  mutate(leitura = case_when(
    p >= <<ALFA>> ~ \"sem evidência contra o pressuposto\",
    p <  <<ALFA>> ~ \"pressuposto rejeitado: interpretar com cautela\"
  ))

# 5. Médias ajustadas: a média de cada grupo pelo modelo, com a covariável
#    no mesmo valor para todos, a média geral dela.
covariavel_media <- mean(dados_analise$<<COVARIAVEL>>)

medias_modelo <- emmeans(modelo,
                         specs = \"<<GRUPOS>>\",
                         at    = list(<<COVARIAVEL>> = covariavel_media),
                         level = <<CONFIANCA>>)

ajustadas <- summary(medias_modelo) |>
  as_tibble() |>
  transmute(
    <<GRUPOS>>,
    media_ajustada = emmean,
    ep             = SE,
    ic_inf         = lower.CL,
    ic_sup         = upper.CL
  )

# 6. Tukey: todos os pares de grupos, sobre as médias ajustadas. O emmeans
#    lista os pares na ordem de combn(): 1-2, 1-3, 2-3...
niveis <- levels(dados_analise$<<GRUPOS>>)
dupla  <- combn(niveis, 2)

pares <- pairs(medias_modelo, adjust = \"tukey\") |>
  summary(infer = TRUE, level = <<CONFIANCA>>) |>
  as_tibble() |>
  transmute(
    comparacao = paste(dupla[1, ], \"-\", dupla[2, ]),
    diferenca  = estimate,
    ic_inf     = lower.CL,
    ic_sup     = upper.CL,
    p_ajustado = p.value
  )

# 7. Letras: grupos com a mesma letra não diferiram. A maior média ajustada
#    leva \"a\". A matriz dos p de Tukey é simétrica, com os grupos da maior
#    para a menor média ajustada.
matriz_p <- matrix(1, length(niveis), length(niveis), dimnames = list(niveis, niveis))
matriz_p[lower.tri(matriz_p)] <- pares$p_ajustado
matriz_p[upper.tri(matriz_p)] <- t(matriz_p)[upper.tri(matriz_p)]
ordem  <- ajustadas |> arrange(desc(media_ajustada)) |> pull(<<GRUPOS>>) |> as.character()
letras <- multcompLetters(matriz_p[ordem, ordem], threshold = <<ALFA>>)$Letters

resumo <- resumo |>
  left_join(ajustadas, by = \"<<GRUPOS>>\") |>
  mutate(letra = letras[as.character(<<GRUPOS>>)])

# 8. Tudo junto, numa lista com partes nomeadas.
list(
  resumo           = resumo,
  anova            = anova,
  inclinacao       = inclinacao,
  covariavel_media = covariavel_media,
  pressupostos     = pressupostos,
  pares            = pares,
  modelo           = modelo,
  amostra          = amostra,
  dados            = dados_analise
)"

pacotes_medias$ancova <- c("dplyr", "broom", "car", "emmeans", "multcompView")


# Exibição no console ----------------------------------------------------------

#' @export
print.clara_ancova <- function(x, ...) {
  nomes <- x$nomes
  gl_residuos <- x$anova$gl[x$anova$fonte == "Resíduos"]
  frase_f <- function(fonte, rotulo) {
    l <- x$anova[x$anova$fonte == fonte, ]
    cat(rotulo, ": F(", l$gl, ", ", gl_residuos, ") = ", formatar_numero(l$f), "; ",
        formatar_p(l$p, no_texto = TRUE), "\n", sep = "")
  }

  # Título e tamanho da amostra.
  cat("\nComparação de médias com covariável (ANCOVA):", nomes$rotulo_resposta, "por",
      nomes$rotulo_grupos, "com", nomes$rotulo_covariavel, "\n")
  cat(nrow(x$dados), "observações em", nrow(x$resumo), "grupos")
  if (x$amostra$excluidas > 0) {
    cat(" (", x$amostra$excluidas, " de ", x$amostra$total,
        " excluídas por falta de resposta, grupo ou covariável)", sep = "")
  }
  cat("\n")

  cat("\n# ANCOVA (soma de quadrados Tipo II)\n")
  print(x$anova)
  frase_f(nomes$grupos, nomes$rotulo_grupos)
  frase_f(nomes$covariavel, nomes$rotulo_covariavel)
  cat("Inclinação comum: ", formatar_numero(x$inclinacao$estimativa), " a cada unidade de ",
      nomes$rotulo_covariavel, "\n", sep = "")

  cat("\n# Médias de cada grupo: observadas e ajustadas (", nomes$rotulo_covariavel,
      " = ", formatar_numero(x$covariavel_media), "), com as letras\n", sep = "")
  print(x$resumo)

  cat("\n# Pressupostos\n")
  print(x$pressupostos)

  cat("\n# Comparações de Tukey (médias ajustadas)\n")
  print(x$pares)

  cat("\nPartes do resultado: $resumo $anova $inclinacao $covariavel_media",
      "$pressupostos $pares $modelo $amostra $dados\n")
  invisible(x)
}


# grafico_retas_paralelas() ----------------------------------------------------
#' Com a covariável no mesmo valor, a resposta difere entre os grupos?
#'
#' A figura da ANCOVA: a resposta contra a covariável, com as observações e
#' as retas do modelo, uma por grupo, todas com a mesma inclinação. A
#' distância vertical entre as retas é a diferença entre os grupos com a
#' covariável no mesmo valor. O losango marca a média ajustada de cada
#' grupo, na média geral da covariável (a linha tracejada), com a letra das
#' comparações de Tukey.
#'
#' Com `mostrar_retas_livres = TRUE`, cada grupo ganha também a sua própria
#' reta, pontilhada, com a inclinação livre: é o paralelismo, um pressuposto
#' da ANCOVA, visto no gráfico.
#'
#' @param resultado o que comparar_medias_ajustadas() devolveu
#' @param rotulo_resposta texto do eixo y; sem ele, vai o da análise
#' @param rotulo_covariavel texto do eixo x; sem ele, vai o da análise
#' @param rotulo_grupos título da legenda das cores; sem ele, vai o da análise
#' @param titulo título da figura; sem ele (NULL, o padrão), a figura sai sem título
#' @param explicacao TRUE (padrão) escreve, no topo, o que cada elemento representa
#' @param mostrar_letras TRUE (padrão) escreve a letra de cada média ajustada
#' @param mostrar_retas_livres TRUE acrescenta, pontilhada, a reta de cada grupo com a sua própria inclinação (padrão FALSE)
#' @param cores "ocean" (padrão), "cinza" ou um vetor de cores, uma por grupo
#' @param tamanho_texto tamanho base do texto (padrão 12)
#' @param fonte "sans" (padrão) ou "serif"
#' @param mostrar_codigo TRUE imprime o código R antes do gráfico
#'
#' @return Devolve um gráfico do ggplot2; ajustes extras entram com +.
#'
#' @examples
#' # Peso final de tilápias com três rações, ajustado pelo peso inicial.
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
#' resultado <- tilapias |>
#'   comparar_medias_ajustadas(resposta   = peso_final,
#'                             grupos     = racao,
#'                             covariavel = peso_inicial)
#'
#' resultado |>
#'   grafico_retas_paralelas(rotulo_resposta   = "Peso final (g)",
#'                           rotulo_covariavel = "Peso inicial (g)")
#'
#' @concept Comparar médias
#' @export
grafico_retas_paralelas <- function(resultado,
                                    rotulo_resposta      = NULL,
                                    rotulo_covariavel    = NULL,
                                    rotulo_grupos        = NULL,
                                    titulo               = NULL,
                                    explicacao           = TRUE,
                                    mostrar_letras       = TRUE,
                                    mostrar_retas_livres = FALSE,
                                    cores                = c("ocean", "cinza"),
                                    tamanho_texto        = 12,
                                    fonte                = c("sans", "serif"),
                                    mostrar_codigo       = FALSE) {

  # Guardamos o nome do resultado, como o aluno o chamou.
  nome_resultado <- nome_do_objeto(substitute(resultado), padrao = "resultado")

  # Este gráfico desenha o resultado da ANCOVA.
  conferir_resultado(resultado, "clara_ancova",
                     paste("grafico_retas_paralelas() desenha a ANCOVA: o resultado de",
                           "comparar_medias_ajustadas()."))

  # Conferimos as escolhas antes de desenhar.
  fonte <- escolher_opcao(fonte, c("sans", "serif"), "fonte")
  if (identical(cores, c("ocean", "cinza"))) cores <- "ocean"
  conferir_rotulo(rotulo_resposta,   "rotulo_resposta")
  conferir_rotulo(rotulo_covariavel, "rotulo_covariavel")
  conferir_rotulo(rotulo_grupos,     "rotulo_grupos")
  conferir_sim_ou_nao(explicacao,           "explicacao")
  conferir_sim_ou_nao(mostrar_letras,       "mostrar_letras")
  conferir_sim_ou_nao(mostrar_retas_livres, "mostrar_retas_livres")
  conferir_sim_ou_nao(mostrar_codigo,       "mostrar_codigo")
  vetor_cores <- escolher_cores(cores)
  rotulo_covariavel <- ou_entao(rotulo_covariavel, resultado$nomes$rotulo_covariavel)

  # A explicação do topo cita só as partes que aparecem na figura.
  texto_explicacao <- paste0(
    "Pontos: observações; retas: modelo da ANCOVA, com a mesma inclinação nos grupos.",
    "\\nLosango: média ajustada, na média de <<ROTULO_COVARIAVEL>> (linha tracejada).",
    if (mostrar_retas_livres) "\\nPontilhado: a reta de cada grupo com a sua própria inclinação.",
    if (mostrar_letras) "\\nLetras iguais: médias ajustadas sem diferença significativa."
  )

  # Os textos da figura: título, explicação, eixos e legenda.
  linhas_labs <- c(
    if (!is.null(titulo)) "    title    = \"<<TITULO>>\",",
    if (explicacao) "    subtitle = \"<<EXPLICACAO>>\",",
    "    x        = \"<<ROTULO_COVARIAVEL>>\",",
    "    y        = \"<<ROTULO_RESPOSTA>>\",",
    "    colour   = \"<<ROTULO_GRUPOS>>\""
  )

  t <- trechos_grafico_retas
  preparo <- c(trecho_de_cores(vetor_cores), t$retas, if (mostrar_letras) t$deslocamento)
  camadas <- c(
    t$base,
    t$media_covariavel,
    t$pontos,
    if (mostrar_retas_livres) t$retas_livres,
    t$linhas,
    t$medias,
    if (mostrar_letras) t$letras,
    t$escala_cor,
    paste(c("  labs(", linhas_labs, "  )"), collapse = "\n"),
    t$tema
  )
  receita <- paste(c(trimws(preparo),
                     paste0("# A figura, camada por camada.\n",
                            paste(camadas, collapse = " +\n"))),
                   collapse = "\n\n")

  # Trocamos os marcadores pelos nomes e pelas escolhas desta figura.
  receita <- preencher_receita(receita, list(
    EXPLICACAO         = texto_explicacao,
    RESULTADO          = nome_resultado,
    RESPOSTA           = resultado$nomes$resposta,
    GRUPOS             = resultado$nomes$grupos,
    COVARIAVEL         = resultado$nomes$covariavel,
    ROTULO_RESPOSTA    = ou_entao(rotulo_resposta, resultado$nomes$rotulo_resposta),
    ROTULO_COVARIAVEL  = rotulo_covariavel,
    ROTULO_GRUPOS      = ou_entao(rotulo_grupos, resultado$nomes$rotulo_grupos),
    TITULO             = ou_entao(titulo, ""),
    TAMANHO            = tamanho_texto,
    FAMILIA_TEXTO      = dplyr::case_when(fonte == "serif" ~ ", family = \"serif\"",
                                          .default         = ""),
    FAMILIA_TEMA       = dplyr::case_when(fonte == "serif" ~ ", base_family = \"serif\"",
                                          .default         = ""),
    TAMANHO_LETRAS     = round(4.2 * tamanho_texto / 12, 1),
    TAMANHO_EXPLICACAO = round(10 * tamanho_texto / 12, 1)
  ))

  # Rodamos a receita, mostrando o código antes, se o aluno pediu.
  executar_receita(
    receita        = receita,
    objetos        = rlang::set_names(list(resultado), nome_resultado),
    pacotes        = c("dplyr", "ggplot2"),
    mostrar_codigo = mostrar_codigo
  )
}

# Os trechos da receita de grafico_retas_paralelas().
trechos_grafico_retas <- list()

trechos_grafico_retas$retas <- "
# As retas do modelo: o valor previsto de cada observação, que fica sobre a
# reta do seu grupo, na faixa de <<COVARIAVEL>> que o grupo cobriu.
retas <- <<RESULTADO>>$dados |>
  mutate(previsto = fitted(<<RESULTADO>>$modelo))

# As médias ajustadas, na média geral de <<COVARIAVEL>>.
medias <- <<RESULTADO>>$resumo |>
  mutate(<<COVARIAVEL>> = <<RESULTADO>>$covariavel_media)"

trechos_grafico_retas$deslocamento <- "
# As letras ficam um pouco à direita do losango. Com médias ajustadas muito
# próximas, as letras se sobreporiam: da menor para a maior média, cada
# letra fica pelo menos um espaço acima da anterior.
deslocamento <- 0.03 * diff(range(<<RESULTADO>>$dados$<<COVARIAVEL>>))
espaco       <- 0.06 * diff(range(<<RESULTADO>>$dados$<<RESPOSTA>>))

medias <- medias |>
  arrange(media_ajustada) |>
  mutate(altura_letra = media_ajustada)
for (i in seq_len(nrow(medias))[-1]) {
  medias$altura_letra[i] <- max(medias$altura_letra[i], medias$altura_letra[i - 1] + espaco)
}"

trechos_grafico_retas$base <- "ggplot(<<RESULTADO>>$dados, aes(x = <<COVARIAVEL>>, y = <<RESPOSTA>>, colour = <<GRUPOS>>))"

trechos_grafico_retas$media_covariavel <- "  geom_vline(xintercept = <<RESULTADO>>$covariavel_media,
             linetype = \"dashed\", colour = \"grey60\")"

trechos_grafico_retas$pontos <- "  geom_point(size = 1.8, alpha = 0.5)"

trechos_grafico_retas$retas_livres <- "  geom_smooth(method = \"lm\", formula = y ~ x, se = FALSE,
              linetype = \"dotted\", linewidth = 0.7)"

trechos_grafico_retas$linhas <- "  geom_line(data = retas, aes(y = previsto), linewidth = 0.9)"

trechos_grafico_retas$medias <- "  geom_point(data = medias, aes(y = media_ajustada), shape = 18, size = 4.4)"

trechos_grafico_retas$letras <- "  geom_text(
    data = medias,
    aes(y = altura_letra, label = letra),
    nudge_x = deslocamento, hjust = 0, show.legend = FALSE,
    size = <<TAMANHO_LETRAS>>, fontface = \"bold\"<<FAMILIA_TEXTO>>
  )"

trechos_grafico_retas$escala_cor <- "  scale_colour_manual(values = cores)"

trechos_grafico_retas$tema <- "  theme_classic(base_size = <<TAMANHO>><<FAMILIA_TEMA>>) +
  theme(
    plot.title          = element_text(colour = \"#0F3B5F\"),
    plot.subtitle       = element_text(size = <<TAMANHO_EXPLICACAO>>, colour = \"grey30\"),
    plot.title.position = \"plot\",
    legend.position     = \"top\"
  )"


# As receitas para qualquer análise --------------------------------------------

# Os marcadores que as funções para qualquer análise passam às receitas da
# ANCOVA; vazio para as outras análises.
marcadores_ancova <- function(resultado) {
  if (!inherits(resultado, "clara_ancova")) return(list())
  list(
    COVARIAVEL        = resultado$nomes$covariavel,
    ROTULO_COVARIAVEL = resultado$nomes$rotulo_covariavel
  )
}

# Os marcadores próprios de cada análise (fatorial, ANCOVA, uma amostra,
# pares, correlação...), juntos.
marcadores_da_analise <- function(resultado) {
  c(marcadores_fatorial(resultado), marcadores_ancova(resultado),
    marcadores_medias_sem_grupos(resultado), marcadores_logistica(resultado),
    marcadores_proporcoes(resultado), marcadores_correlacao(resultado),
    marcadores_curva(resultado), marcadores_individuo(resultado),
    marcadores_unidade(resultado), marcadores_parcela(resultado),
    marcadores_descricao(resultado), marcadores_variancias(resultado),
    marcadores_contagem(resultado), marcadores_semelhancas(resultado),
    marcadores_permanova(resultado), marcadores_multipla(resultado),
    marcadores_superficie(resultado), marcadores_doses(resultado),
    marcadores_tendencia(resultado))
}

# Tamanho de efeito: η² e ω² parciais dos grupos, a partir do F da tabela da
# ANCOVA. Parciais porque a covariável sai da conta.
receitas_efeito$ancova <- paste0(trecho_limites_do_f, "
# Tamanho de efeito dos grupos, com intervalo de confiança. Sai do F da
# tabela da ANCOVA (soma de quadrados Tipo II). Parcial: a variação
# explicada pela covariável sai da conta.
anova       <- <<RESULTADO>>$anova
gl_residuos <- anova |> filter(fonte == \"Resíduos\") |> pull(gl)
grupos      <- anova |> filter(fonte == \"<<GRUPOS>>\")

eta   <- F_to_eta2(grupos$f, grupos$gl, gl_residuos, ci = NULL)
omega <- F_to_omega2(grupos$f, grupos$gl, gl_residuos, ci = NULL)

tibble(
  medida = c(\"η² parcial\", \"ω² parcial\"),
  valor  = c(eta$Eta2_partial, omega$Omega2_partial),
  limites_do_f(valor, gl = grupos$gl, gl_erro = gl_residuos)
) |>
  mutate(leitura = case_when(
    valor < 0.01 ~ \"muito pequeno\",
    valor < 0.06 ~ \"pequeno\",
    valor < 0.14 ~ \"médio\",
    .default     = \"grande\"
  ))")

# As frases da ANCOVA.
receitas_textos$ancova <- "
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
anova        <- <<RESULTADO>>$anova
inclinacao   <- <<RESULTADO>>$inclinacao
pares        <- <<RESULTADO>>$pares
pressupostos <- <<RESULTADO>>$pressupostos
gl_residuos  <- anova |> filter(fonte == \"Resíduos\") |> pull(gl)

# O F de uma linha da tabela da ANCOVA, como se escreve no texto.
linha_de <- function(termo) anova[anova$fonte == termo, ]
texto_f  <- function(termo) {
  linha <- linha_de(termo)
  paste0(\"*F*(\", linha$gl, \", \", gl_residuos, \") = \", com_virgula(linha$f), \"; \",
         texto_p(linha$p))
}
p_grupos     <- linha_de(\"<<GRUPOS>>\")$p
p_covariavel <- linha_de(\"<<COVARIAVEL>>\")$p
valor_media  <- com_virgula(<<RESULTADO>>$covariavel_media, <<CASAS>>)

# 3. A amostra: quantas observações entraram e quantas ficaram de fora.
excluidas <- case_when(
  amostra$excluidas == 0 ~ \"nenhuma foi excluída\",
  amostra$excluidas == 1 ~ \"1 foi excluída por não ter resposta, grupo ou covariável\",
  .default = paste(amostra$excluidas,
                   \"foram excluídas por não terem resposta, grupo ou covariável\")
)
texto_amostra <- case_when(
  amostra$excluidas == 0 ~
    paste0(\"O conjunto final de dados reuniu \", amostra$usadas, \" observações, \",
           \"distribuídas entre \", nrow(resumo), \" grupos de <<ROTULO_GRUPOS>>.\"),
  .default =
    paste0(\"De \", amostra$total, \" observações, \", excluidas, \"; o conjunto final \",
           \"reuniu \", amostra$usadas, \", distribuídas entre \", nrow(resumo),
           \" grupos de <<ROTULO_GRUPOS>>.\")
)

# 4. A ANCOVA: o efeito dos grupos, descontada a covariável, e o da
#    covariável, com a inclinação comum das retas.
tabela_anova <- \"<<TABELA_ANOVA>>\"
citacao <- if_else(nzchar(tabela_anova), paste0(\" (\", tabela_anova, \")\"), \"\")
texto_teste <- paste0(
  \"A análise de covariância\", citacao, \", com <<ROTULO_COVARIAVEL>> como covariável, \",
  if_else(p_grupos < alfa, \"indicou\", \"não indicou\"),
  \" diferença entre os grupos de <<ROTULO_GRUPOS>> nas médias ajustadas de \",
  \"<<ROTULO_RESPOSTA>> (\", texto_f(\"<<GRUPOS>>\"), \"). A covariável \",
  if_else(p_covariavel < alfa, \"esteve associada\", \"não esteve associada\"),
  \" a <<ROTULO_RESPOSTA>> (\", texto_f(\"<<COVARIAVEL>>\"), \"): a cada unidade de \",
  \"<<ROTULO_COVARIAVEL>>, <<ROTULO_RESPOSTA>> variou \",
  com_virgula(inclinacao$estimativa, <<CASAS>>), \" (IC <<NIVEL>>%: \",
  com_virgula(inclinacao$ic_inf, <<CASAS>>), \" a \", com_virgula(inclinacao$ic_sup, <<CASAS>>),
  \"), dentro de cada grupo.\"
)

# 5. Tamanho de efeito dos grupos (η² parcial), com a leitura de Cohen.
grupos <- linha_de(\"<<GRUPOS>>\")
eta2   <- F_to_eta2(grupos$f, grupos$gl, gl_residuos)$Eta2_partial
classe <- case_when(
  eta2 < 0.01 ~ \"muito pequeno\",
  eta2 < 0.06 ~ \"pequeno\",
  eta2 < 0.14 ~ \"médio\",
  .default    = \"grande\"
)
texto_efeito <- paste0(
  \"Pelos critérios de referência de Cohen, o tamanho de efeito dos grupos \",
  \"(η² parcial = \", com_virgula(eta2, 3), \") foi \", classe, \".\"
)

# 6. Tukey sobre as médias ajustadas: quais pares diferiram.
diferentes <- pares |> filter(p_ajustado < alfa)
texto_comparacoes <- paste0(
  \"As médias ajustadas, com <<ROTULO_COVARIAVEL>> na média geral (\", valor_media,
  \"), foram comparadas pelo teste de Tukey: \",
  case_when(
    p_grupos >= alfa ~
      \"sem diferença na ANCOVA, as comparações entre os grupos servem só para descrição.\",
    nrow(diferentes) == 0 ~ \"nenhum par diferiu.\",
    .default = paste0(\"diferiram \",
                      paste0(str_replace(diferentes$comparacao, \" - \", \" e \"),
                             \" (\", texto_p(diferentes$p_ajustado), \")\", collapse = \"; \"),
                      \".\")
  )
)

# 6b. O destaque: o grupo com a maior (ou a menor) média ajustada, ou o
#     grupo escolhido.
destacar <- \"<<DESTACAR>>\"
linha_destaque <- case_when(
  destacar == \"maior\" ~ which.max(resumo$media_ajustada),
  destacar == \"menor\" ~ which.min(resumo$media_ajustada),
  .default = match(destacar, as.character(resumo$<<GRUPOS>>))
)
linha_destaque <- resumo[linha_destaque, ]
texto_destaque <- paste0(
  case_when(destacar %in% c(\"maior\", \"menor\") ~
              paste0(\"A \", destacar, \" média ajustada de <<ROTULO_RESPOSTA>> foi a de \"),
            .default = \"A média ajustada de <<ROTULO_RESPOSTA>> em \"),
  linha_destaque$<<GRUPOS>>, \": \", com_virgula(linha_destaque$media_ajustada, <<CASAS>>),
  \" (IC <<NIVEL>>%: \", com_virgula(linha_destaque$ic_inf, <<CASAS>>), \" a \",
  com_virgula(linha_destaque$ic_sup, <<CASAS>>), \").\"
)

# 6c. A nota da tabela de médias, a da tabela da ANCOVA e a legenda da
#     figura principal (grafico_retas_paralelas()).
texto_nota_tabela <- paste0(
  \"Média observada ± desvio padrão (DP) e média ajustada pelo modelo da \",
  \"ANCOVA, com <<ROTULO_COVARIAVEL>> na média geral (\", valor_media, \"). Médias \",
  \"ajustadas seguidas pela mesma letra não diferem entre si pelo teste de Tukey \",
  \"ao nível de \", com_virgula(100 * alfa, 0), \"% de significância (α = \",
  com_virgula(alfa), \"). IC: intervalo de confiança de <<NIVEL>>% da média ajustada.\"
)
texto_nota_anova <- paste0(
  \"Somas de quadrados do Tipo II: cada fonte foi testada descontada a outra. \",
  \"Inclinação comum das retas: \", com_virgula(inclinacao$estimativa, <<CASAS>>),
  \" por unidade de <<ROTULO_COVARIAVEL>>.\"
)
texto_legenda_figura <- paste0(
  \"<<ROTULO_RESPOSTA>> em função de <<ROTULO_COVARIAVEL>> em cada grupo de \",
  \"<<ROTULO_GRUPOS>>. Os pontos são as observações, e as retas, o modelo da \",
  \"ANCOVA, com a mesma inclinação em todos os grupos; os losangos marcam as \",
  \"médias ajustadas, na média de <<ROTULO_COVARIAVEL>> (linha tracejada). Médias \",
  \"ajustadas com a mesma letra não diferem entre si (Tukey, α = \", com_virgula(alfa), \").\"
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
  \"Esses testes não comprovam os pressupostos; os gráficos dos resíduos e o das retas completam a avaliação.\"
)

# 8. Alerta: o que pede cuidado antes de concluir. O paralelismo vem
#    primeiro: sem ele, as médias ajustadas valem só na média da covariável.
p_paralelo <- pressupostos$p[pressupostos$pressuposto == \"Paralelismo das retas\"]
p_levene   <- pressupostos$p[pressupostos$teste == \"Levene\"]
p_shapiro  <- pressupostos$p[pressupostos$teste == \"Shapiro-Wilk\"]
texto_alerta <- case_when(
  p_paralelo < alfa ~
    paste0(\"As inclinações diferiram entre os grupos: as retas não são paralelas, e \",
           \"a diferença entre os grupos muda com <<ROTULO_COVARIAVEL>>. As médias \",
           \"ajustadas valem só na média de <<ROTULO_COVARIAVEL>>; confira o gráfico com \",
           \"as retas livres e considere modelar a interação.\"),
  p_levene < alfa ~
    paste0(\"As variâncias diferiram entre os grupos. Antes de concluir, confira o \",
           \"gráfico dos resíduos e avalie uma transformação da resposta.\"),
  p_shapiro < alfa ~
    paste0(\"Os resíduos se afastaram da normalidade. Avalie o tamanho do desvio \",
           \"no gráfico Q-Q e, se for preciso, uma transformação da resposta.\"),
  .default =
    \"Os testes formais não detectaram os desvios examinados, mas os gráficos e o delineamento continuam necessários.\"
)

# 9. Síntese: o resultado principal numa frase só.
texto_sintese <- paste0(
  \"Na amostra de \", amostra$usadas, \" observações em \", nrow(resumo), \" grupos, \",
  \"com <<ROTULO_COVARIAVEL>> no mesmo valor, <<ROTULO_RESPOSTA>> \",
  if_else(p_grupos < alfa, \"diferiu\", \"não diferiu\"),
  \" entre os grupos de <<ROTULO_GRUPOS>> (\", texto_f(\"<<GRUPOS>>\"), \"). A \",
  \"interpretação deve considerar os pressupostos, em especial o paralelismo das retas.\"
)

# 10. Todas as frases, numa lista com partes nomeadas.
list(
  amostra        = texto_amostra,
  teste          = texto_teste,
  efeito         = texto_efeito,
  comparacoes    = texto_comparacoes,
  destaque       = texto_destaque,
  pressupostos   = texto_pressupostos,
  alerta         = texto_alerta,
  poder          = \"\",
  sintese        = texto_sintese,
  nota_tabela    = texto_nota_tabela,
  nota_anova     = texto_nota_anova,
  legenda_figura = texto_legenda_figura
) |>
  lapply(as.character)"

# Os resíduos vêm do modelo, como no DBC; o valor ajustado é o ponto da
# reta do grupo, e não a média dele.
receitas_residuos$ancova <- trocar_trechos(receitas_residuos$anova_blocos, c(
  "# Resíduos contra os ajustados: uma faixa vertical por grupo." =
    "# Resíduos contra os ajustados: uma nuvem por grupo, ao longo das retas.",
  "\"Faixas de alturas parecidas indicam variâncias parecidas entre os grupos.\"" =
    "\"Nuvens sem curva nem funil indicam retas adequadas e variâncias parecidas.\""
))
receitas_qq$ancova <- receitas_qq$anova

# A tabela da ANCOVA: a covariável, os grupos e o resíduo.
receitas_tabela_teste$ancova <- "<<NUMEROS>>

# 2. A tabela da ANCOVA, com os nomes em português.
tabela <- <<RESULTADO>>$anova |>
  transmute(Fonte = c(\"<<ROTULO_COVARIAVEL>>\", \"<<ROTULO_GRUPOS>>\", \"Resíduo\"),
            GL    = com_virgula(gl, 0),
            SQ    = com_virgula(sq),
            QM    = com_virgula(qm),
            F     = com_virgula(f),
            p     = texto_p(p))

# 3. A tabela no tema escolhido.
tabela |>
  <<TEMA>> <<NOTA>>"

# A tabela das médias: a covariável, a média observada e a ajustada, com o
# IC e a letra das comparações.
receitas_tabela_resumo$ancova <- "<<NUMEROS>>

# 2. Uma linha por grupo: n, a média de <<ROTULO_COVARIAVEL>>, a média
#    observada ± desvio padrão e a média ajustada, com o seu IC.
tabela <- <<RESULTADO>>$resumo |>
  transmute(`<<ROTULO_GRUPOS>>` = <<GRUPOS>>,
            n,
            `<<ROTULO_COVARIAVEL>>` = com_virgula(covariavel, <<CASAS>>),
            `Média observada ± DP`  = paste(com_virgula(media, <<CASAS>>), \"±\",
                                            com_virgula(dp, <<CASAS>>)),
            `Média ajustada`        = com_virgula(media_ajustada, <<CASAS>>),
            `<<ROTULO_IC>>`         = paste(com_virgula(ic_inf, <<CASAS>>), \"a\",
                                            com_virgula(ic_sup, <<CASAS>>)))

# 3. A tabela no tema escolhido, com a letra das comparações sobrescrita à
#    média ajustada: grupos com a mesma letra não diferem.
tabela |>
  <<TEMA>> |>
  compose(j     = \"Média ajustada\",
          value = as_paragraph(`Média ajustada`, as_sup(<<RESULTADO>>$resumo$letra))) <<NOTA>>"
