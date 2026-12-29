# =============================================================================
#  ClaRa: comparar variâncias
# =============================================================================
#
#  Tudo da pergunta "a resposta varia mais num grupo que no outro?": a análise
#  (comparar_variancias()), as receitas que as funções para qualquer análise
#  usam com ela, a figura (desenhada por grafico_boxplot()) e o relatório no
#  console.
#
#  São duas comparações:
#
#  - com grupos = : a variância difere entre dois grupos? É o teste F;
#  - com dp_referencia = : o desvio padrão difere de um valor de referência
#    (uma norma, a precisão que o aparelho promete)? É o qui-quadrado.
#
#  Os dois testes dependem da distribuição normal, e amostras grandes não os
#  salvam. Por isso, cada um vem com um caminho que não a supõe: o Levene (dois
#  grupos) e o intervalo de Bonett (nos dois casos).
# =============================================================================


# Comparar variâncias ----------------------------------------------------------
#
# Pergunta: a resposta varia mais num grupo que no outro, ou mais que o esperado?

# comparar_variancias() --------------------------------------------------------
#' A resposta varia mais num grupo que no outro?
#'
#' Use quando a **variação** é a pergunta: a uniformidade do lote, a regularidade da captura, a precisão de um aparelho. São duas comparações:
#'
#' - com `grupos =`, **dois grupos**: a variância de um difere da do outro? É o teste F, a razão entre as duas variâncias;
#' - com `dp_referencia =`, **uma amostra**: o desvio padrão difere de um valor de referência? É o teste qui-quadrado para uma variância.
#'
#' O teste compara variâncias, mas os resultados falam em desvio padrão (DP), a raiz da variância: ele está na unidade da medida (gramas, e não gramas ao quadrado).
#'
#' **Pergunta ou pressuposto?** Se o que você quer comparar são as médias, não comece por aqui. A variância é então só um pressuposto, que [comparar_medias()] já confere com o Levene, e o teste t de Welch nem o exige. Escolher o teste das médias conforme o p de um teste das variâncias, nos mesmos dados, também atrapalha o erro dos dois.
#'
#' **A normalidade pesa mais aqui do que no teste t.** O F e o qui-quadrado dependem dela, e aumentar a amostra não resolve: com caudas pesadas, rejeitam cerca de 19 vezes em 100 no lugar de 5, com 10 ou com 100 peixes. Por isso a análise traz sempre dois caminhos, e o argumento `normalidade` diz qual dá a conclusão:
#'
#' - `normalidade = TRUE`: o F, ou o qui-quadrado, conclui, e o outro caminho confere;
#' - `normalidade = FALSE`: com dois grupos, conclui o Levene, que compara as distâncias até a mediana de cada grupo, e o intervalo é o de Bonett (2006); numa amostra, o teste e o intervalo são os de Bonett.
#'
#' A ClaRa não escolhe sozinha: avisa quando o Shapiro-Wilk contradiz a escolha.
#'
#' **Médias muito diferentes.** Peixes grandes variam mais, em gramas, que peixes pequenos. Quando uma média passa de 1,25 vez a outra, as frases comparam também o coeficiente de variação (CV), o DP em porcentagem da média. O CV só faz sentido em medidas com zero verdadeiro (peso, comprimento), não em temperatura em °C nem em pH. Para testar a variação relativa, compare as variâncias do logaritmo da resposta.
#'
#' @param dados a tabela, com uma linha por observação
#' @param resposta a coluna numérica medida (peso, comprimento...)
#' @param grupos a coluna com os dois grupos. A razão é a do primeiro grupo sobre o segundo, na ordem dos níveis
#' @param dp_referencia no lugar de grupos: o desvio padrão de referência, na unidade da resposta (ex.: 300, se a resposta está em gramas e o DP esperado é 300 g). Se a referência for uma variância, tire a raiz: sqrt(90000)
#' @param normalidade sempre escrita: TRUE para concluir pelo teste que supõe distribuição normal (F ou qui-quadrado); FALSE para concluir pelo que não a supõe (Levene ou Bonett)
#' @param rotulo_resposta como chamar a resposta nos gráficos e nos textos (ex.: "Peso (g)"); sem ele, vai o nome da coluna
#' @param rotulo_grupos como chamar os grupos nos gráficos e nos textos (ex.: "Origem"); sem ele, vai o nome da coluna
#' @param confianca nível de confiança dos intervalos (padrão 0.95); a significância dos testes é 1 - confianca
#' @param alternativa a hipótese alternativa: "bilateral" (padrão: as variâncias diferem), "maior" (a do primeiro grupo é maior que a do segundo, ou o DP é maior que a referência) ou "menor". A hipótese unilateral se decide no planejamento, antes de olhar os dados; nela, o intervalo fica aberto de um lado
#' @param mostrar_codigo TRUE imprime o código R antes do resultado
#'
#' @return Devolve uma lista. Cada parte se abre com $:
#'
#' - `resultado$resumo`: n, média, DP com o seu intervalo, variância e CV (%) de cada grupo
#' - `resultado$teste`: o teste que dá a conclusão, numa linha. Com dois grupos, a razão das variâncias e a dos DP, com os intervalos; numa amostra, o DP e o seu intervalo
#' - `resultado$caminhos`: os dois caminhos lado a lado, o que supõe normalidade e o que não supõe
#' - `resultado$pressupostos`: a normalidade em cada grupo
#' - `resultado$amostra`: observações no total, usadas e excluídas
#' - `resultado$dados`: as observações usadas na análise
#'
#' @references
#' Bonett, D. G. (2006). Approximate confidence interval for standard deviation of nonnormal distributions. *Computational Statistics & Data Analysis*, 50(3), 775-782.
#'
#' Bonett, D. G. (2006). Robust confidence interval for a ratio of standard deviations. *Applied Psychological Measurement*, 30(5), 432-439.
#'
#' @examples
#' # A captura por viagem varia mais no período chuvoso que no seco?
#' resultado <- captura_pescada_amarela |>
#'   comparar_variancias(resposta        = peso_balanca,
#'                       grupos          = periodo_sazonal,
#'                       normalidade     = TRUE,
#'                       rotulo_resposta = "Captura por viagem (kg)",
#'                       rotulo_grupos   = "Período")
#'
#' resultado
#' resultado$caminhos
#'
#' # Uma amostra: a massa das fêmeas de Adelie varia mais ou menos que um DP
#' # de 300 g? (O 300 é só ilustração, não vem de uma norma.)
#' femeas <- subset(pinguins, especie == "Adelie" & sexo == "fêmea")
#' femeas |>
#'   comparar_variancias(resposta        = massa_g,
#'                       dp_referencia   = 300,
#'                       normalidade     = TRUE,
#'                       rotulo_resposta = "Massa (g)")
#'
#' @concept Comparar variâncias
#' @export
comparar_variancias <- function(dados,
                                resposta,
                                grupos          = NULL,
                                dp_referencia   = NULL,
                                normalidade,
                                rotulo_resposta = NULL,
                                rotulo_grupos   = NULL,
                                confianca       = 0.95,
                                alternativa     = c("bilateral", "maior", "menor"),
                                mostrar_codigo  = FALSE) {

  # Guardamos o nome da tabela que o aluno usou (camaroes, por exemplo).
  nome_dados <- nome_do_objeto(substitute(dados), padrao = "dados")

  # Guardamos os nomes das colunas, como o aluno as escreveu.
  if (missing(resposta)) {
    stop("Diga qual coluna foi medida: resposta = peso_g, por exemplo.", call. = FALSE)
  }
  coluna_resposta <- rlang::as_name(rlang::ensym(resposta))
  coluna_grupos   <- coluna_opcional(rlang::enquo(grupos))

  # Antes de calcular, conferimos as escolhas e as colunas.
  if (missing(normalidade)) {
    stop("Escreva normalidade = TRUE, para concluir pelo teste que supõe distribuição normal, ou ",
         "normalidade = FALSE, para concluir pelo que não a supõe. A escolha pode mudar a conclusão.",
         call. = FALSE)
  }
  conferir_sim_ou_nao(normalidade, "normalidade")
  conferir_sim_ou_nao(mostrar_codigo, "mostrar_codigo")
  conferir_rotulo(rotulo_resposta, "rotulo_resposta")
  conferir_rotulo(rotulo_grupos, "rotulo_grupos")
  conferir_variancias(dados, coluna_resposta, coluna_grupos, dp_referencia, rotulo_grupos)
  alternativa <- escolher_opcao(alternativa, names(alternativas_r), "alternativa")

  # Com grupos, o teste F; com a referência, o qui-quadrado.
  analise <- if (is.null(coluna_grupos)) "uma_variancia" else "duas_variancias"

  # Trocamos os marcadores da receita escolhida pelos nomes desta análise.
  receita <- preencher_receita(receitas_variancias[[analise]], list(
    DADOS         = nome_dados,
    RESPOSTA      = coluna_resposta,
    GRUPOS        = coluna_grupos,
    DP_REFERENCIA = if (!is.null(dp_referencia)) format(dp_referencia, digits = 15),
    INTERVALO_DP  = trechos_intervalo_dp[[if (normalidade) "normal" else "bonett"]],
    LEITURA_REJEITADA = if (normalidade) "pressuposto rejeitado: prefira normalidade = FALSE" else
      "normalidade rejeitada: o caminho escolhido não a supõe",
    NORMALIDADE   = normalidade,
    CONFIANCA     = confianca,
    ALFA          = format(1 - confianca, digits = 12),
    # A cauda do intervalo: metade da significância de cada lado; no
    # unilateral, toda de um lado só.
    CAUDA         = if (alternativa == "bilateral") "alfa / 2" else "alfa",
    ALTERNATIVA   = alternativa,
    ALTERNATIVE   = alternativas_r[[alternativa]]
  ))

  # Rodamos a receita, mostrando o código antes, se o aluno pediu.
  resultado <- executar_receita(
    receita        = receita,
    objetos        = rlang::set_names(list(dados), nome_dados),
    pacotes        = c("dplyr", "broom"),
    mostrar_codigo = mostrar_codigo
  )

  # Anotamos no resultado o que foi analisado; as outras funções vão precisar.
  resultado$nomes <- list(
    dados           = nome_dados,
    resposta        = coluna_resposta,
    grupos          = coluna_grupos,
    rotulo_resposta = ou_entao(rotulo_resposta, coluna_resposta),
    rotulo_grupos   = ou_entao(rotulo_grupos, coluna_grupos),
    confianca       = confianca,
    analise         = analise,
    alternativa     = alternativa,
    normalidade     = normalidade,
    dp_referencia   = dp_referencia
  )

  # Damos ao resultado uma etiqueta, para o console saber como exibi-lo.
  structure(resultado, class = "clara_variancias")
}

# Confere as escolhas e as colunas antes de comparar as variâncias.
conferir_variancias <- function(dados, coluna_resposta, coluna_grupos, dp_referencia,
                                rotulo_grupos) {
  colunas <- c(coluna_resposta, coluna_grupos)
  faltam  <- setdiff(colunas, names(dados))

  problema <- dplyr::case_when(
    is.null(coluna_grupos) && is.null(dp_referencia) ~
      paste("Diga com o que comparar: grupos = (a variância de dois grupos) ou",
            "dp_referencia = (o desvio padrão contra um valor de referência)."),
    !is.null(coluna_grupos) && !is.null(dp_referencia) ~
      "Escolha uma comparação: grupos = (dois grupos) ou dp_referencia = (uma amostra), não as duas.",
    is.null(coluna_grupos) && !is.null(rotulo_grupos) ~
      "Com dp_referencia = não há grupos: tire rotulo_grupos.",
    !is.null(dp_referencia) &&
      (!is.numeric(dp_referencia) || length(dp_referencia) != 1 ||
         !isTRUE(is.finite(dp_referencia)) || !isTRUE(dp_referencia > 0)) ~
      paste("dp_referencia aceita um número maior que zero: o desvio padrão de referência, na",
            "unidade da resposta. Se a referência for uma variância, tire a raiz com sqrt()."),
    length(faltam) > 0 ~
      paste("Coluna não encontrada nos dados:", toString(faltam)),
    any(make.names(colunas) != colunas) ~
      "Use nomes de coluna sem espaços nem símbolos, como peso_g. Renomeie com rename().",
    identical(coluna_resposta, coluna_grupos) ~
      "A resposta e os grupos precisam ser colunas diferentes.",
    !is.numeric(dados[[coluna_resposta]]) ~
      "A resposta precisa ser numérica. Confira o tipo da coluna no preparo.",
    .default = "nenhum"
  )
  if (problema != "nenhum") stop(problema, call. = FALSE)

  # As observações de cada grupo (ou da amostra toda).
  valores <- dados[[coluna_resposta]]
  grupo   <- if (is.null(coluna_grupos)) rep("amostra", length(valores)) else
    as.character(dados[[coluna_grupos]])
  usadas  <- !is.na(valores) & !is.na(grupo)
  partes  <- split(valores[usadas], grupo[usadas])
  onde    <- function(quais) if (is.null(coluna_grupos)) "" else
    paste0(" Confira: ", toString(names(partes)[quais]), ".")
  poucas     <- lengths(partes) < 5
  constantes <- vapply(partes, function(x) isTRUE(max(x) == min(x)), logical(1))

  problema <- dplyr::case_when(
    any(is.infinite(valores[usadas])) ~
      "A resposta tem valores infinitos. Confira a conta que criou a coluna no preparo.",
    !is.null(coluna_grupos) && length(partes) < 2 ~
      "A comparação precisa de dois grupos com dados.",
    length(partes) > 2 ~
      paste0("comparar_variancias() compara dois grupos, e há ", length(partes), " com dados. ",
             "Escolha os dois no preparo, com filter(). Para conferir a igualdade das ",
             "variâncias de três ou mais, veja o Levene em comparar_medias()$pressupostos."),
    length(partes) == 0 || any(poucas) ~
      paste0("São precisas pelo menos 5 observações", if (!is.null(coluna_grupos)) " em cada grupo",
             ": com menos, o desvio padrão diz muito pouco.", if (any(poucas)) onde(poucas)),
    any(constantes) ~
      paste0("Todas as observações são iguais, e não há variação para comparar.", onde(constantes)),
    .default = "nenhum"
  )
  if (problema != "nenhum") stop(problema, call. = FALSE)
}


# As receitas de comparar_variancias() -----------------------------------------
#
# Uma receita para cada caso. comparar_variancias() escolhe uma e a preenche.

receitas_variancias <- list()

# Dois grupos: F, Levene, intervalo de Bonett e normalidade.
receitas_variancias$duas_variancias <- "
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

# 2. O F: a variância do primeiro grupo dividida pela do segundo. Supõe
#    distribuição normal nos dois.
#    alternative: \"two.sided\" (as variâncias diferem), \"greater\" (a do
#    primeiro grupo é maior) ou \"less\" (é menor).
teste_f <- var.test(<<RESPOSTA>> ~ <<GRUPOS>>,
                    data        = dados_analise,
                    alternative = \"<<ALTERNATIVE>>\",
                    conf.level  = <<CONFIANCA>>)

# 3. O Levene: a distância de cada observação até a mediana do seu grupo. Se
#    um grupo varia mais, as distâncias dele são maiores, e comparar as médias
#    delas é comparar a variação. Com dois grupos, o F do Levene é o t ao
#    quadrado. Não depende da distribuição normal.
distancias <- dados_analise |>
  group_by(<<GRUPOS>>) |>
  mutate(distancia = abs(<<RESPOSTA>> - median(<<RESPOSTA>>))) |>
  ungroup()

levene <- t.test(distancia ~ <<GRUPOS>>,
                 data        = distancias,
                 var.equal   = TRUE,
                 alternative = \"<<ALTERNATIVE>>\")

# 4. O intervalo de Bonett para a razão das variâncias. A curtose mede o peso
#    das caudas (3, na normal): quanto mais pesadas, mais largo o intervalo.
#    O centro dela é a média aparada, que resiste a valores extremos.
alfa <- <<ALFA>>
z    <- qnorm(1 - <<CAUDA>>)

partes <- dados_analise |>
  group_by(<<GRUPOS>>) |>
  summarise(
    n         = n(),
    variancia = var(<<RESPOSTA>>),
    centro    = mean(<<RESPOSTA>>, trim = 1 / (2 * sqrt(n - 4))),
    quarta    = sum((<<RESPOSTA>> - centro)^4),
    quadrados = sum((<<RESPOSTA>> - mean(<<RESPOSTA>>))^2)
  )

curtose <- sum(partes$n) * sum(partes$quarta) / sum(partes$quadrados)^2
erro    <- sqrt(sum((curtose - (partes$n - 3) / partes$n) / (partes$n - 1)))
ajuste  <- partes$n / (partes$n - z)
centro  <- log(ajuste[1] / ajuste[2] * partes$variancia[1] / partes$variancia[2])

# 5. Os dois caminhos lado a lado. O argumento normalidade diz qual conclui.
alternativa <- \"<<ALTERNATIVA>>\"
caminhos <- tibble(
  teste        = c(\"F\", \"Levene\"),
  supoe_normal = c(TRUE, FALSE),
  papel        = case_when(supoe_normal == <<NORMALIDADE>> ~ \"conclusão\",
                           .default = \"conferência\"),
  f            = c(teste_f$statistic[[1]], levene$statistic[[1]]^2),
  gl1          = c(teste_f$parameter[[1]], 1),
  gl2          = c(teste_f$parameter[[2]], levene$parameter[[1]]),
  p            = c(teste_f$p.value, levene$p.value),
  razao        = teste_f$estimate[[1]],
  ic_inf       = c(teste_f$conf.int[1],
                   if (alternativa == \"menor\") 0 else exp(centro - z * erro)),
  ic_sup       = c(teste_f$conf.int[2],
                   if (alternativa == \"maior\") Inf else exp(centro + z * erro))
)

# 6. O teste que conclui, com a razão das variâncias e a dos desvios padrão.
teste <- caminhos |>
  filter(papel == \"conclusão\") |>
  transmute(
    comparacao    = paste(levels(dados_analise$<<GRUPOS>>), collapse = \" / \"),
    teste,
    razao,
    ic_inf,
    ic_sup,
    razao_dp      = sqrt(razao),
    razao_dp_inf  = sqrt(ic_inf),
    razao_dp_sup  = sqrt(ic_sup),
    f, gl1, gl2, p
  )

# 7. Resumo de cada grupo: o DP com o seu intervalo e o coeficiente de
#    variação (cv), o DP em porcentagem da média. O cv só existe em medidas
#    sem valores negativos.
<<INTERVALO_DP>>
resumo <- dados_analise |>
  group_by(<<GRUPOS>>) |>
  summarise(
    n         = n(),
    media     = mean(<<RESPOSTA>>),
    dp        = sd(<<RESPOSTA>>),
    dp_inf    = intervalo_dp(<<RESPOSTA>>)[1],
    dp_sup    = intervalo_dp(<<RESPOSTA>>)[2],
    variancia = dp^2,
    minimo    = min(<<RESPOSTA>>)
  ) |>
  mutate(cv = if (min(minimo) >= 0) 100 * dp / media else NA_real_) |>
  select(-minimo)

# 8. Pressuposto: normalidade da resposta dentro de cada grupo.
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
    .default    = \"<<LEITURA_REJEITADA>>\"
  ))

# 9. Tudo junto, numa lista com partes nomeadas.
list(
  resumo       = resumo,
  teste        = teste,
  caminhos     = caminhos,
  pressupostos = pressupostos,
  amostra      = amostra,
  dados        = dados_analise
)"

# Uma amostra: qui-quadrado, Bonett e normalidade.
receitas_variancias$uma_variancia <- "
# 1. As observações da análise: só as linhas com resposta.
dados_analise <- <<DADOS>> |>
  filter(!is.na(<<RESPOSTA>>))

# Quantas observações havia, quantas entraram e quantas ficaram de fora.
amostra <- tibble(
  total     = nrow(<<DADOS>>),
  usadas    = nrow(dados_analise),
  excluidas = total - usadas
)

# 2. O qui-quadrado: quantas vezes a variância da amostra cabe na de
#    referência, vezes os graus de liberdade. Supõe distribuição normal.
#    alternativa: \"bilateral\" (o DP difere da referência), \"maior\" ou \"menor\".
alternativa   <- \"<<ALTERNATIVA>>\"
dp_referencia <- <<DP_REFERENCIA>>
alfa          <- <<ALFA>>
x             <- dados_analise$<<RESPOSTA>>
n             <- length(x)
graus         <- n - 1

qui_quadrado <- graus * var(x) / dp_referencia^2
p_menor      <- pchisq(qui_quadrado, graus)
p_maior      <- pchisq(qui_quadrado, graus, lower.tail = FALSE)
cauda        <- <<CAUDA>>

# 3. Bonett: o mesmo teste sem supor a distribuição normal. A curtose mede o
#    peso das caudas (3, na normal): quanto mais pesadas, maior o erro e mais
#    largo o intervalo. O centro dela é a média aparada, que resiste a
#    valores extremos.
z       <- qnorm(1 - cauda)
aparada <- mean(x, trim = 1 / (2 * sqrt(n - 4)))
curtose <- n * sum((x - aparada)^4) / sum((x - mean(x))^2)^2
ajuste  <- n / (n - z)
erro    <- ajuste * sqrt((curtose - (n - 3) / n) / graus)
centro  <- log(ajuste * var(x))
z_teste <- (centro - log(dp_referencia^2)) / erro

# 4. Os dois caminhos lado a lado, com o intervalo do desvio padrão. O
#    argumento normalidade diz qual conclui.
caminhos <- tibble(
  teste        = c(\"Qui-quadrado\", \"Bonett\"),
  supoe_normal = c(TRUE, FALSE),
  papel        = case_when(supoe_normal == <<NORMALIDADE>> ~ \"conclusão\",
                           .default = \"conferência\"),
  estatistica  = c(qui_quadrado, z_teste),
  gl           = c(graus, NA),
  p            = switch(alternativa,
    maior     = c(p_maior, pnorm(z_teste, lower.tail = FALSE)),
    menor     = c(p_menor, pnorm(z_teste)),
    bilateral = c(min(1, 2 * min(p_menor, p_maior)), 2 * pnorm(-abs(z_teste)))
  ),
  ic_inf       = if (alternativa == \"menor\") 0 else
    c(sqrt(graus * var(x) / qchisq(1 - cauda, graus)), sqrt(exp(centro - z * erro))),
  ic_sup       = if (alternativa == \"maior\") Inf else
    c(sqrt(graus * var(x) / qchisq(cauda, graus)), sqrt(exp(centro + z * erro)))
)

# 5. O teste que conclui: o DP, a referência e o intervalo do DP.
teste <- caminhos |>
  filter(papel == \"conclusão\") |>
  transmute(
    teste,
    dp            = sd(x),
    dp_referencia = dp_referencia,
    razao_dp      = dp / dp_referencia,
    ic_inf, ic_sup, estatistica, gl, p
  )

# 6. Resumo da amostra: o DP com o seu intervalo e o coeficiente de variação
#    (cv), o DP em porcentagem da média. O cv só existe em medidas sem
#    valores negativos.
<<INTERVALO_DP>>
resumo <- as_tibble(dados_analise) |>
  summarise(
    n         = n(),
    media     = mean(<<RESPOSTA>>),
    dp        = sd(<<RESPOSTA>>),
    dp_inf    = intervalo_dp(<<RESPOSTA>>)[1],
    dp_sup    = intervalo_dp(<<RESPOSTA>>)[2],
    variancia = dp^2,
    cv        = if (min(<<RESPOSTA>>) >= 0) 100 * dp / media else NA_real_
  )

# 7. Pressuposto: normalidade da resposta.
pressupostos <- shapiro.test(x) |>
  tidy() |>
  transmute(
    pressuposto = \"Normalidade da resposta\",
    teste       = \"Shapiro-Wilk\",
    estatistica = statistic,
    p           = p.value
  ) |>
  mutate(leitura = case_when(
    p >= <<ALFA>> ~ \"sem evidência contra o pressuposto\",
    .default    = \"<<LEITURA_REJEITADA>>\"
  ))

# 8. Tudo junto, numa lista com partes nomeadas.
list(
  resumo       = resumo,
  teste        = teste,
  caminhos     = caminhos,
  pressupostos = pressupostos,
  amostra      = amostra,
  dados        = dados_analise
)"

# O intervalo do DP de cada grupo, no resumo: com normalidade, pelo
# qui-quadrado; sem ela, o de Bonett. Sempre com os dois limites.
trechos_intervalo_dp <- list(
  normal = "#    O intervalo do DP vem do qui-quadrado, que supõe distribuição normal.
intervalo_dp <- function(x) {
  gl <- length(x) - 1
  sqrt(gl * var(x) / qchisq(c(1 - <<ALFA>> / 2, <<ALFA>> / 2), gl))
}
",
  bonett = "#    O intervalo do DP é o de Bonett, que não supõe distribuição normal.
intervalo_dp <- function(x) {
  n       <- length(x)
  z       <- qnorm(1 - <<ALFA>> / 2)
  aparada <- mean(x, trim = 1 / (2 * sqrt(n - 4)))
  curtose <- n * sum((x - aparada)^4) / sum((x - mean(x))^2)^2
  ajuste  <- n / (n - z)
  erro    <- ajuste * sqrt((curtose - (n - 3) / n) / (n - 1))
  sqrt(exp(log(ajuste * var(x)) + c(-1, 1) * z * erro))
}
"
)


# As receitas para qualquer análise --------------------------------------------

# Os marcadores que as funções para qualquer análise passam às receitas das
# variâncias; vazio para as outras análises.
marcadores_variancias <- function(resultado) {
  if (!inherits(resultado, "clara_variancias")) return(list())
  referencia <- resultado$nomes$dp_referencia
  list(
    ROTULO_RESPOSTA  = resultado$nomes$rotulo_resposta,
    NORMALIDADE      = resultado$nomes$normalidade,
    DP_REFERENCIA    = if (!is.null(referencia)) format(referencia, digits = 15),
    TEXTO_REFERENCIA = if (!is.null(referencia)) format(referencia, digits = 15, decimal.mark = ",")
  )
}

# Tamanho de efeito: a própria razão dos desvios padrão. Não há faixas de
# "pequeno" e "grande" para ela; a leitura diz a diferença em porcentagem.
trecho_leitura_razao <- "|>
  mutate(leitura = case_when(
    abs(valor - 1) < 0.005 ~ \"praticamente igual\",
    valor > 1              ~ paste0(formatC(100 * (valor - 1), format = \"f\", digits = 0), \"% maior\"),
    .default               = paste0(formatC(100 * (1 - valor), format = \"f\", digits = 0), \"% menor\")
  ))"

receitas_efeito$duas_variancias <- paste0("
# Tamanho de efeito: quantas vezes a variação do primeiro grupo é a do
# segundo. 1 quer dizer variação igual. A razão dos desvios padrão está na
# escala da medida; a das variâncias é ela ao quadrado. A razão dos CV
# compara a variação relativa à média (sem intervalo).
teste  <- <<RESULTADO>>$teste
resumo <- <<RESULTADO>>$resumo

tibble(
  medida = c(\"razão dos desvios padrão\", \"razão das variâncias\", \"razão dos CV\"),
  valor  = c(teste$razao_dp, teste$razao, resumo$cv[1] / resumo$cv[2]),
  ic_inf = c(teste$razao_dp_inf, teste$ic_inf, NA),
  ic_sup = c(teste$razao_dp_sup, teste$ic_sup, NA)
) |>
  filter(!is.na(valor)) ", trecho_leitura_razao)

receitas_efeito$uma_variancia <- paste0("
# Tamanho de efeito: quantas vezes o desvio padrão da amostra é o de
# referência. 1 quer dizer igual. A razão das variâncias é ela ao quadrado.
teste <- <<RESULTADO>>$teste

tibble(
  medida = c(\"razão dos desvios padrão\", \"razão das variâncias\"),
  valor  = c(teste$razao_dp, teste$razao_dp^2),
  ic_inf = c(teste$ic_inf / teste$dp_referencia, (teste$ic_inf / teste$dp_referencia)^2),
  ic_sup = c(teste$ic_sup / teste$dp_referencia, (teste$ic_sup / teste$dp_referencia)^2)
) ", trecho_leitura_razao)

# O começo das frases das duas análises: números, peças e normalidade.
trecho_textos_variancias <- "
# 1. Números com vírgula decimal, e o p como se escreve em texto científico.
com_virgula <- function(x, casas = 2) {
  case_when(x == Inf ~ \"+∞\",
            .default = formatC(x, format = \"f\", digits = casas, decimal.mark = \",\"))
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
caminhos     <- <<RESULTADO>>$caminhos
conferencia  <- caminhos |> filter(papel == \"conferência\")
pressupostos <- <<RESULTADO>>$pressupostos
alternativa  <- \"<<ALTERNATIVA>>\"
normalidade  <- <<NORMALIDADE>>
nome_ic      <- if_else(alternativa == \"bilateral\", \"IC <<NIVEL>>%\", \"IC <<NIVEL>>% unilateral\")

# 3. Pressuposto: o que o teste mostrou, sem transformar p alto em prova.
rejeitada <- any(pressupostos$p < alfa)
frases <- pressupostos |>
  mutate(
    avaliacao = case_when(p >= alfa ~ \"sem evidência contra o pressuposto\",
                          .default  = \"o teste rejeitou o pressuposto\"),
    frase = str_glue(\"{pressuposto}, pelo {teste} (estatística = \",
                     \"{com_virgula(estatistica, 3)}; {texto_p(p)}): {avaliacao}.\")
  )
texto_pressupostos <- paste(
  paste(frases$frase, collapse = \" \"),
  \"Esse teste não comprova o pressuposto; o gráfico Q-Q e o delineamento completam a avaliação.\"
)

# 4. Os dois caminhos levam à mesma conclusão?
opostos <- (teste$p < alfa) != (conferencia$p < alfa)
"

# Dois grupos: amostra, teste com a razão dos DP, conferência, CV,
# pressupostos, alerta, precisão e síntese.
receitas_textos$duas_variancias <- paste0(trecho_textos_variancias, "
# 5. A amostra: quantas observações entraram e quantas ficaram de fora.
grupos <- levels(<<RESULTADO>>$dados$<<GRUPOS>>)
divisao <- paste0(resumo$n[1], \" em \", grupos[1], \" e \", resumo$n[2], \" em \", grupos[2])
texto_amostra <- case_when(
  amostra$excluidas == 0 ~
    paste0(\"O conjunto final de dados reuniu \", amostra$usadas, \" observações: \", divisao, \".\"),
  amostra$excluidas == 1 ~
    paste0(\"De \", amostra$total, \" observações, 1 foi excluída por não ter resposta ou grupo; \",
           \"o conjunto final reuniu \", amostra$usadas, \": \", divisao, \".\"),
  .default =
    paste0(\"De \", amostra$total, \" observações, \", amostra$excluidas, \" foram excluídas por \",
           \"não terem resposta ou grupo; o conjunto final reuniu \", amostra$usadas, \": \",
           divisao, \".\")
)

# 6. O teste numa frase. alternativa: \"bilateral\", \"maior\" (a variância do
#    primeiro grupo é maior) ou \"menor\".
evidencia <- case_when(
  alternativa == \"bilateral\" & teste$p <  alfa ~
    paste0(\"houve evidência de diferença entre as variâncias de \", grupos[1], \" e \", grupos[2]),
  alternativa == \"bilateral\" ~
    paste0(\"não houve evidência de diferença entre as variâncias de \", grupos[1], \" e \", grupos[2]),
  teste$p < alfa ~
    paste0(\"houve evidência de que a variância de \", grupos[1], \" é \", alternativa,
           \" que a de \", grupos[2]),
  .default =
    paste0(\"não houve evidência de que a variância de \", grupos[1], \" seja \", alternativa,
           \" que a de \", grupos[2])
)
nomes_testes <- c(F = \"teste F\", Levene = \"teste de Levene, centrado na mediana\")
nome_teste <- paste0(nomes_testes[[teste$teste]],
                     if_else(alternativa == \"bilateral\", \"\", \", unilateral\"))
numeros <- function(linha) {
  str_glue(\"*F*({com_virgula(linha$gl1, 0)}, {com_virgula(linha$gl2, 0)}) = \",
           \"{com_virgula(linha$f)}; {texto_p(linha$p)}\")
}
texto_teste <- str_glue(
  \"Em <<ROTULO_RESPOSTA>>, {evidencia}, pelo {nome_teste} ({numeros(teste)}). \",
  \"O desvio padrão foi de {com_virgula(resumo$dp[1], <<CASAS>>)} em {grupos[1]} e de \",
  \"{com_virgula(resumo$dp[2], <<CASAS>>)} em {grupos[2]}.\"
)

# 7. Tamanho de efeito: a razão dos desvios padrão, com o intervalo.
metodo_ic <- if_else(normalidade, \"\", \", pelo método de Bonett\")
texto_ic <- str_glue(\"{nome_ic} de {com_virgula(teste$razao_dp_inf)} a \",
                     \"{com_virgula(teste$razao_dp_sup)}\")
texto_efeito <- str_glue(
  \"O desvio padrão de {grupos[1]} foi {com_virgula(teste$razao_dp)} vez(es) o de \",
  \"{grupos[2]} ({texto_ic}{metodo_ic}); a razão das variâncias foi \",
  \"{com_virgula(teste$razao)}. Uma razão igual a 1 quer dizer variação igual.\"
) |>
  str_replace(fixed(\"vez(es)\"), if_else(teste$razao_dp >= 2, \"vezes\", \"vez\"))

# 8. A conferência: o outro caminho, que troca a suposição da normalidade.
texto_conferencia <- str_glue(
  \"O {nomes_testes[[conferencia$teste]]}, que \",
  \"{if_else(normalidade, 'não supõe', 'supõe')} distribuição normal, \",
  \"{if_else(opostos, 'levou à conclusão contrária', 'levou à mesma conclusão')} \",
  \"({numeros(conferencia)}).\"
)

# 9. Médias muito diferentes: o CV, a variação relativa à média.
razao_medias <- max(resumo$media) / min(resumo$media)
razao_cv     <- resumo$cv[1] / resumo$cv[2]
texto_cv <- case_when(
  is.na(razao_cv) | razao_medias < 1.25 ~ \"\",
  .default = paste0(
    \"As médias são muito diferentes (\", com_virgula(resumo$media[1], <<CASAS>>), \" em \", grupos[1],
    \" e \", com_virgula(resumo$media[2], <<CASAS>>), \" em \", grupos[2], \"), e o desvio padrão \",
    \"costuma crescer com a média. Em relação à média, o coeficiente de variação foi de \",
    com_virgula(resumo$cv[1], 1), \"% e \", com_virgula(resumo$cv[2], 1), \"%, uma razão de \",
    com_virgula(razao_cv), \", contra \", com_virgula(teste$razao_dp), \" nos desvios padrão. \",
    \"O teste compara a variação na unidade da medida, não a relativa.\")
)

# 10. Alerta: o que pede cuidado antes de concluir.
texto_alerta <- case_when(
  normalidade & rejeitada & opostos ~
    paste0(\"A resposta se afastou da normalidade, de que o teste F depende mesmo em amostras \",
           \"grandes, e o Levene leva à conclusão contrária. A conclusão pelo F não se sustenta: \",
           \"prefira a do Levene (normalidade = FALSE).\"),
  normalidade & rejeitada ~
    paste0(\"A resposta se afastou da normalidade, de que o teste F depende mesmo em amostras \",
           \"grandes. O Levene confirma a conclusão, mas o *p* e o intervalo do F não são \",
           \"confiáveis: prefira os do Levene e de Bonett (normalidade = FALSE).\"),
  rejeitada & opostos ~
    paste0(\"O F levaria à conclusão contrária, mas ele depende da distribuição normal, que o \",
           \"Shapiro-Wilk rejeitou: fica a do Levene.\"),
  opostos ~
    paste0(\"O F e o Levene levaram a conclusões contrárias: o resultado está no limite. \",
           \"Relate os dois, sem escolher o de menor *p*.\"),
  normalidade ~
    paste0(\"O teste formal não detectou desvio da normalidade, de que o teste F depende muito; \",
           \"o gráfico Q-Q e o delineamento continuam necessários.\"),
  .default =
    paste0(\"O Levene não supõe distribuição normal, mas supõe observações independentes, e um \",
           \"valor extremo sozinho pode aumentar o desvio padrão: confira os pontos na figura.\")
)

#     O Levene e o intervalo de Bonett são métodos diferentes e, perto do
#     limite, podem discordar.
exclui_um <- teste$razao_dp_inf > 1 | teste$razao_dp_sup < 1
texto_alerta <- case_when(
  !normalidade & exclui_um != (teste$p < alfa) ~
    paste(texto_alerta, \"O intervalo de Bonett e o *p* do Levene não concordam: o resultado está no limite.\"),
  .default = texto_alerta
)

# 11. Precisão: sem evidência, o intervalo diz que diferenças os dados não excluem.
contrario <- (alternativa == \"maior\" & teste$razao < 1) |
             (alternativa == \"menor\" & teste$razao > 1)
texto_precisao <- case_when(
  contrario ~
    paste0(\"A diferença observada foi no sentido contrário ao da hipótese: a variância de \",
           grupos[1], \" foi \", if_else(teste$razao < 1, \"menor\", \"maior\"), \" que a de \",
           grupos[2], \".\"),
  teste$p >= alfa & alternativa == \"bilateral\" ~
    paste0(\"A ausência de evidência não prova que as variâncias são iguais: pelo intervalo, os \",
           \"dados são compatíveis com um desvio padrão de \", grupos[1], \" entre \",
           com_virgula(teste$razao_dp_inf), \" e \", com_virgula(teste$razao_dp_sup),
           \" vezes o de \", grupos[2], \".\"),
  teste$p >= alfa ~
    \"A ausência de evidência não prova que as variâncias são iguais; o intervalo mostra que diferenças os dados não excluem.\",
  .default = \"\"
)

# 12. Síntese: o resultado principal numa frase só.
texto_sintese <- str_glue(
  \"Na amostra de {amostra$usadas} observações em dois grupos, {evidencia} \",
  \"({numeros(teste)}; razão dos desvios padrão = {com_virgula(teste$razao_dp)}, {texto_ic}).\"
)

# 13. As notas das tabelas e a legenda da figura.
origem_ic <- if_else(normalidade, \"pelo qui-quadrado\", \"pelo método de Bonett\")
texto_nota_tabela <- paste0(
  \"DP: desvio padrão; IC: intervalo de confiança de <<NIVEL>>% do DP, \", origem_ic,
  if_else(is.na(razao_cv), \".\", \"; CV: coeficiente de variação, o DP em porcentagem da média.\")
)
texto_nota_teste <- paste0(
  \"Razão: DP de \", grupos[1], \" dividido pelo de \", grupos[2], \". \",
  if_else(normalidade, \"Teste F para duas variâncias, que supõe distribuição normal\",
          \"Teste de Levene, sobre as distâncias até a mediana; IC de Bonett\"),
  if_else(alternativa == \"bilateral\", \"\", paste0(\"; hipótese unilateral (\", alternativa, \")\")),
  \" (α = \", com_virgula(alfa), \").\"
)
texto_legenda_figura <- str_glue(
  \"Variação de <<ROTULO_RESPOSTA>> em cada grupo de <<ROTULO_GRUPOS>>. A caixa mostra a mediana e \",
  \"a metade central dos dados; os pontos, as observações; a barra azul, a média mais e menos um \",
  \"desvio padrão (DP).\"
)

# 14. Todas as frases, numa lista com partes nomeadas.
list(
  amostra        = texto_amostra,
  teste          = texto_teste,
  efeito         = texto_efeito,
  conferencia    = texto_conferencia,
  cv             = texto_cv,
  pressupostos   = texto_pressupostos,
  alerta         = texto_alerta,
  precisao       = texto_precisao,
  sintese        = texto_sintese,
  nota_tabela    = texto_nota_tabela,
  nota_teste     = texto_nota_teste,
  legenda_figura = texto_legenda_figura
) |>
  lapply(as.character)")

# Uma amostra: as mesmas partes, com a referência no lugar do segundo grupo.
receitas_textos$uma_variancia <- paste0(trecho_textos_variancias, "
# 5. A amostra: quantas observações entraram e quantas ficaram de fora.
referencia <- \"<<TEXTO_REFERENCIA>>\"
texto_amostra <- case_when(
  amostra$excluidas == 0 ~
    paste0(\"O conjunto final de dados reuniu \", amostra$usadas, \" observações.\"),
  amostra$excluidas == 1 ~
    paste0(\"De \", amostra$total, \" observações, 1 foi excluída por não ter resposta; \",
           \"o conjunto final reuniu \", amostra$usadas, \".\"),
  .default =
    paste0(\"De \", amostra$total, \" observações, \", amostra$excluidas, \" foram \",
           \"excluídas por não terem resposta; o conjunto final reuniu \", amostra$usadas, \".\")
)

# 6. O teste numa frase. alternativa: \"bilateral\", \"maior\" (o DP é maior
#    que a referência) ou \"menor\".
evidencia <- case_when(
  alternativa == \"bilateral\" & teste$p <  alfa ~
    paste0(\"houve evidência de que o desvio padrão difere do valor de referência, igual a \", referencia),
  alternativa == \"bilateral\" ~
    paste0(\"não houve evidência de que o desvio padrão difira do valor de referência, igual a \", referencia),
  teste$p < alfa ~
    paste0(\"houve evidência de que o desvio padrão é \", alternativa,
           \" que o valor de referência, igual a \", referencia),
  .default =
    paste0(\"não houve evidência de que o desvio padrão seja \", alternativa,
           \" que o valor de referência, igual a \", referencia)
)
nomes_testes <- c(`Qui-quadrado` = \"teste qui-quadrado para uma variância\",
                  Bonett         = \"teste de Bonett\")
nome_teste <- paste0(nomes_testes[[teste$teste]],
                     if_else(alternativa == \"bilateral\", \"\", \", unilateral\"))
numeros <- function(linha) {
  case_when(
    linha$teste == \"Bonett\" ~ paste0(\"*z* = \", com_virgula(linha$estatistica), \"; \", texto_p(linha$p)),
    .default = paste0(\"χ²(\", linha$gl, \") = \", com_virgula(linha$estatistica), \"; \", texto_p(linha$p))
  )
}
texto_ic <- str_glue(\"{nome_ic} de {com_virgula(teste$ic_inf, <<CASAS>>)} a \",
                     \"{com_virgula(teste$ic_sup, <<CASAS>>)}\")
texto_teste <- str_glue(
  \"Em <<ROTULO_RESPOSTA>>, {evidencia}, pelo {nome_teste} ({numeros(teste)}). \",
  \"O desvio padrão da amostra foi de {com_virgula(teste$dp, <<CASAS>>)}, com {texto_ic}.\"
)

# 7. Tamanho de efeito: a razão entre o DP da amostra e o de referência.
texto_efeito <- str_glue(
  \"O desvio padrão da amostra foi {com_virgula(teste$razao_dp)} \",
  \"{if_else(teste$razao_dp >= 2, 'vezes', 'vez')} o de referência; uma razão igual a 1 quer \",
  \"dizer variação igual à esperada.\"
)

# 8. A conferência: o outro caminho, que troca a suposição da normalidade.
texto_conferencia <- str_glue(
  \"O {nomes_testes[[conferencia$teste]]}, que \",
  \"{if_else(normalidade, 'não supõe', 'supõe')} distribuição normal, \",
  \"{if_else(opostos, 'levou à conclusão contrária', 'levou à mesma conclusão')} \",
  \"({numeros(conferencia)}).\"
)

# 9. Alerta: o que pede cuidado antes de concluir.
texto_alerta <- case_when(
  normalidade & rejeitada & opostos ~
    paste0(\"A resposta se afastou da normalidade, de que o qui-quadrado depende mesmo em amostras \",
           \"grandes, e o teste de Bonett leva à conclusão contrária. A conclusão pelo qui-quadrado \",
           \"não se sustenta: prefira a de Bonett (normalidade = FALSE).\"),
  normalidade & rejeitada ~
    paste0(\"A resposta se afastou da normalidade, de que o qui-quadrado depende mesmo em amostras \",
           \"grandes. O teste de Bonett confirma a conclusão, mas o *p* e o intervalo do qui-quadrado \",
           \"não são confiáveis: prefira os de Bonett (normalidade = FALSE).\"),
  rejeitada & opostos ~
    paste0(\"O qui-quadrado levaria à conclusão contrária, mas ele depende da distribuição normal, \",
           \"que o Shapiro-Wilk rejeitou: fica a de Bonett.\"),
  opostos ~
    paste0(\"O qui-quadrado e o teste de Bonett levaram a conclusões contrárias: o resultado está no \",
           \"limite. Relate os dois, sem escolher o de menor *p*.\"),
  normalidade ~
    paste0(\"O teste formal não detectou desvio da normalidade, de que o qui-quadrado depende muito; \",
           \"o gráfico Q-Q e o delineamento continuam necessários.\"),
  .default =
    paste0(\"O teste de Bonett é aproximado: com distribuições muito assimétricas, ainda rejeita mais \",
           \"do que deveria. Confira a forma dos dados na figura e no gráfico Q-Q.\")
)

# 10. Precisão: sem evidência, o intervalo diz que valores os dados não excluem.
contrario <- (alternativa == \"maior\" & teste$razao_dp < 1) |
             (alternativa == \"menor\" & teste$razao_dp > 1)
texto_precisao <- case_when(
  contrario ~
    paste0(\"A diferença observada foi no sentido contrário ao da hipótese: o desvio padrão da \",
           \"amostra foi \", if_else(teste$razao_dp < 1, \"menor\", \"maior\"), \" que o de referência.\"),
  teste$p >= alfa & alternativa == \"bilateral\" ~
    paste0(\"A ausência de evidência não prova que o desvio padrão é igual à referência: os dados são \",
           \"compatíveis com qualquer valor entre \", com_virgula(teste$ic_inf, <<CASAS>>), \" e \",
           com_virgula(teste$ic_sup, <<CASAS>>), \".\"),
  teste$p >= alfa ~
    \"A ausência de evidência não prova que o desvio padrão é igual à referência; o intervalo mostra que valores os dados não excluem.\",
  .default = \"\"
)

# 11. Síntese: o resultado principal numa frase só.
texto_sintese <- str_glue(
  \"Na amostra de {amostra$usadas} observações, {evidencia} ({numeros(teste)}; \",
  \"DP = {com_virgula(teste$dp, <<CASAS>>)}, {texto_ic}).\"
)

# 12. As notas das tabelas e a legenda da figura.
origem_ic <- if_else(normalidade, \"pelo qui-quadrado\", \"pelo método de Bonett\")
texto_nota_tabela <- paste0(
  \"DP: desvio padrão; IC: intervalo de confiança de <<NIVEL>>% do DP, \", origem_ic,
  if_else(is.na(resumo$cv), \".\", \"; CV: coeficiente de variação, o DP em porcentagem da média.\")
)
texto_nota_teste <- paste0(
  \"DP: desvio padrão. \",
  if_else(normalidade, \"Teste qui-quadrado para uma variância, que supõe distribuição normal\",
          \"Teste e IC de Bonett, que não supõem distribuição normal\"),
  if_else(alternativa == \"bilateral\", \"\", paste0(\"; hipótese unilateral (\", alternativa, \")\")),
  \" (α = \", com_virgula(alfa), \").\"
)
texto_legenda_figura <- str_glue(
  \"Variação de <<ROTULO_RESPOSTA>>. A caixa mostra a mediana e a metade central dos dados; os \",
  \"pontos, as observações; a barra azul, a média mais e menos um desvio padrão (DP). As linhas \",
  \"tracejadas mostram onde a barra terminaria com o desvio padrão de referência ({referencia}).\"
)

# 13. Todas as frases, numa lista com partes nomeadas.
list(
  amostra        = texto_amostra,
  teste          = texto_teste,
  efeito         = texto_efeito,
  conferencia    = texto_conferencia,
  pressupostos   = texto_pressupostos,
  alerta         = texto_alerta,
  precisao       = texto_precisao,
  sintese        = texto_sintese,
  nota_tabela    = texto_nota_tabela,
  nota_teste     = texto_nota_teste,
  legenda_figura = texto_legenda_figura
) |>
  lapply(as.character)")

# Os gráficos de diagnóstico: o Q-Q é o do teste t (um painel por grupo, ou a
# amostra inteira); os resíduos contra os ajustados só existem com grupos.
receitas_qq$duas_variancias       <- receitas_qq$teste_t
receitas_qq$uma_variancia         <- receitas_qq$teste_t_uma_amostra
receitas_residuos$duas_variancias <- receitas_residuos$teste_t

# As receitas de exibir_teste().
receitas_tabela_teste$duas_variancias <- "<<NUMEROS>>

# 2. A tabela do teste: a razão dos desvios padrão com o seu intervalo, F,
#    os dois graus de liberdade e p.
tabela <- <<RESULTADO>>$teste |>
  transmute(Comparação      = comparacao,
            `Razão dos DP`  = com_virgula(razao_dp),
            `<<ROTULO_IC>>` = paste(com_virgula(razao_dp_inf), \"a\", com_virgula(razao_dp_sup)),
            F               = com_virgula(f),
            GL              = paste(com_virgula(gl1, 0), \"e\", com_virgula(gl2, 0)),
            p               = texto_p(p))

# 3. A tabela no tema escolhido.
tabela |>
  <<TEMA>> <<NOTA>>"

# Com o Bonett, a estatística é z, sem graus de liberdade.
receitas_tabela_teste$uma_variancia <- function(resultado) {
  estatistica <- if (isTRUE(resultado$nomes$normalidade))
    "`χ²`            = com_virgula(estatistica),
            GL              = com_virgula(gl, 0)," else
    "z               = com_virgula(estatistica),"
  sub("<<ESTATISTICA>>", estatistica, "<<NUMEROS>>

# 2. A tabela do teste: o desvio padrão, a referência, o intervalo do desvio
#    padrão, a estatística e p.
tabela <- <<RESULTADO>>$teste |>
  transmute(DP              = com_virgula(dp, <<CASAS>>),
            Referência      = \"<<TEXTO_REFERENCIA>>\",
            `<<ROTULO_IC>>` = paste(com_virgula(ic_inf, <<CASAS>>), \"a\", com_virgula(ic_sup, <<CASAS>>)),
            <<ESTATISTICA>>
            p               = texto_p(p))

# 3. A tabela no tema escolhido.
tabela |>
  <<TEMA>> <<NOTA>>", fixed = TRUE)
}

# As receitas de exibir_resumo(): sem letras, porque as médias não foram
# comparadas. Sem CV (valores negativos), a coluna não entra.
receita_resumo_variancias <- function(primeira_coluna) {
  function(resultado) {
    coluna_cv <- if (all(is.na(resultado$resumo$cv))) "" else
      ",\n            `CV (%)`        = com_virgula(cv, 1)"
    texto <- sub("<<PRIMEIRA>>", primeira_coluna, "<<NUMEROS>>

# 2. Uma linha por grupo: n, média, desvio padrão com o seu intervalo e o
#    coeficiente de variação, se houver.
tabela <- <<RESULTADO>>$resumo |>
  transmute(<<PRIMEIRA>>,
            n,
            Média           = com_virgula(media, <<CASAS>>),
            DP              = com_virgula(dp, <<CASAS>>),
            `<<ROTULO_IC>> do DP` = paste(com_virgula(dp_inf, <<CASAS>>), \"a\", com_virgula(dp_sup, <<CASAS>>))<<COLUNA_CV>>)

# 3. A tabela no tema escolhido.
tabela |>
  <<TEMA>> <<NOTA>>", fixed = TRUE)
    sub("<<COLUNA_CV>>", coluna_cv, texto, fixed = TRUE)
  }
}
receitas_tabela_resumo$duas_variancias <-
  receita_resumo_variancias("`<<ROTULO_GRUPOS>>` = <<GRUPOS>>")
receitas_tabela_resumo$uma_variancia <-
  receita_resumo_variancias("Variável        = \"<<ROTULO_RESPOSTA>>\"")


# A figura ---------------------------------------------------------------------
#
# grafico_boxplot() desenha as variâncias: a caixa e os pontos mostram a
# variação, e a barra ao lado mostra a média mais e menos um DP, que é o que o
# teste compara. Com a referência, duas linhas tracejadas mostram onde a barra
# terminaria se o DP fosse o de referência.

boxplot_das_variancias <- function(resultado, nome_resultado, rotulo_resposta, rotulo_grupos,
                                   titulo, explicacao, tamanho_texto, fonte, mostrar_codigo) {
  com_grupos <- !is.null(resultado$nomes$grupos)
  rotulo_resposta <- ou_entao(rotulo_resposta, resultado$nomes$rotulo_resposta)
  rotulo_grupos   <- ou_entao(rotulo_grupos,   resultado$nomes$rotulo_grupos)

  texto_explicacao <- paste0(
    "Caixa: mediana e metade central dos dados; pontos: as observações.\\n",
    "Barra azul: média ± desvio padrão (DP), a variação que o teste compara.",
    if (!com_grupos) "\\nLinhas tracejadas: onde a barra terminaria com o DP de referência."
  )

  receita <- preencher_receita(receita_boxplot_variancias, list(
    PREPARO_PONTOS  = if (com_grupos) "pontos <- <<RESULTADO>>$dados |>
  mutate(coluna = <<GRUPOS>>)" else "pontos <- <<RESULTADO>>$dados |>
  mutate(coluna = factor(paste0(\"Amostra (n = \", n(), \")\")))",
    PREPARO_BARRAS  = if (com_grupos) "coluna = <<GRUPOS>>," else "coluna = levels(pontos$coluna),",
    LINHAS          = if (com_grupos) "" else "
  geom_hline(
    yintercept = barras$media + c(-1, 1) * <<DP_REFERENCIA>>,
    linetype = \"dashed\", linewidth = 0.8, colour = \"#E76F51\"
  ) +
  annotate(
    \"text\", x = Inf, y = barras$media + <<DP_REFERENCIA>>,
    label = \"DP de referência (<<TEXTO_REFERENCIA>>)\",
    hjust = 1.02, vjust = -0.6, size = <<TAMANHO_ROTULO>>, colour = \"#E76F51\"<<FAMILIA_TEXTO>>
  ) +",
    EIXO_X          = if (com_grupos) "\"<<ROTULO_GRUPOS>>\"" else "NULL"
  ))
  receita <- preencher_receita(receita, c(list(
    RESULTADO       = nome_resultado,
    RESPOSTA        = resultado$nomes$resposta,
    GRUPOS          = resultado$nomes$grupos,
    ROTULO_RESPOSTA = rotulo_resposta,
    ROTULO_GRUPOS   = rotulo_grupos,
    TITULO          = if (is.null(titulo)) "NULL" else encodeString(titulo, quote = "\""),
    EXPLICACAO      = if (explicacao) paste0("\"", texto_explicacao, "\"") else "NULL",
    TAMANHO         = tamanho_texto,
    TAMANHO_EXPLICACAO = round(10 * tamanho_texto / 12, 1),
    TAMANHO_ROTULO  = round(3.6 * tamanho_texto / 12, 1),
    FAMILIA_TEMA    = if (fonte == "serif") ", base_family = \"serif\"" else "",
    FAMILIA_TEXTO   = if (fonte == "serif") ", family = \"serif\"" else ""
  ), marcadores_variancias(resultado)))

  executar_receita(
    receita        = receita,
    objetos        = rlang::set_names(list(resultado), nome_resultado),
    pacotes        = c("dplyr", "ggplot2"),
    mostrar_codigo = mostrar_codigo
  )
}

receita_boxplot_variancias <- "
# As observações, e a barra de cada grupo: a média mais e menos um DP. O
# rótulo do DP leva menos casas quando o número é grande.
<<PREPARO_PONTOS>>

barras <- <<RESULTADO>>$resumo |>
  mutate(
    <<PREPARO_BARRAS>>
    casas  = case_when(dp >= 100 ~ 0, dp >= 10 ~ 1, .default = 2),
    rotulo = paste(\"DP\", mapply(formatC, dp, digits = casas,
                                MoreArgs = list(format = \"f\", decimal.mark = \",\")))
  )

# Caixas com as observações por cima e, ao lado, a barra do desvio padrão.
ggplot(pontos, aes(x = coluna)) + <<LINHAS>>
  geom_boxplot(aes(y = <<RESPOSTA>>), width = 0.4, outlier.shape = NA, colour = \"grey50\") +
  geom_point(
    aes(y = <<RESPOSTA>>),
    position = position_jitter(width = 0.05, height = 0, seed = 1),
    size     = 1.5,
    alpha    = 0.5
  ) +
  geom_errorbar(
    data = barras,
    aes(ymin = media - dp, ymax = media + dp),
    position = position_nudge(x = 0.28),
    width = 0.06, linewidth = 1, colour = \"#0F3B5F\"
  ) +
  geom_text(
    data = barras,
    aes(y = media, label = rotulo),
    nudge_x = 0.32, hjust = 0,
    size = <<TAMANHO_ROTULO>>, fontface = \"bold\", colour = \"#0F3B5F\"<<FAMILIA_TEXTO>>
  ) +
  scale_x_discrete(expand = expansion(add = c(0.5, 0.75))) +
  labs(
    title    = <<TITULO>>,
    subtitle = <<EXPLICACAO>>,
    x        = <<EIXO_X>>,
    y        = \"<<ROTULO_RESPOSTA>>\"
  ) +
  theme_classic(base_size = <<TAMANHO>><<FAMILIA_TEMA>>) +
  theme(plot.title          = element_text(colour = \"#0F3B5F\"),
        plot.subtitle       = element_text(size = <<TAMANHO_EXPLICACAO>>, colour = \"grey30\"),
        plot.title.position = \"plot\")"


# Exibição no console ----------------------------------------------------------

#' @export
print.clara_variancias <- function(x, ...) {
  duas  <- identical(x$nomes$analise, "duas_variancias")
  teste <- x$teste
  alfa  <- 1 - x$nomes$confianca
  alternativa <- alternativa_do(x)

  # Título e tamanho da amostra.
  if (duas) {
    cat("\nComparação de variâncias:", x$nomes$rotulo_resposta, "por", x$nomes$rotulo_grupos, "\n")
    cat(x$amostra$usadas, "observações em 2 grupos")
  } else {
    cat("\nComparação do desvio padrão com um valor de referência:", x$nomes$rotulo_resposta, "\n")
    cat(x$amostra$usadas, "observações")
  }
  if (x$amostra$excluidas > 0) {
    cat(" (", x$amostra$excluidas, " de ", x$amostra$total, " excluídas por falta de resposta",
        if (duas) " ou grupo", ")", sep = "")
  }
  cat("\n\n", if (duas) "# Resumo dos grupos" else "# Resumo da amostra", "\n", sep = "")
  print(x$resumo)

  # O teste que conclui, com a razão ou o DP.
  evidencia <- if (teste$p < alfa) "há evidência de que " else "não há evidência de que "
  ligacao   <- if (teste$p < alfa) "é" else "seja"
  difere    <- if (teste$p < alfa) "difere" else "difira"
  if (duas) {
    grupos <- levels(x$dados[[x$nomes$grupos]])
    cat("\n# ", if (teste$teste == "F") "Teste F para duas variâncias" else "Teste de Levene",
        if (alternativa != "bilateral") ", unilateral", "\n", sep = "")
    cat("F(", formatar_numero(teste$gl1, 0), ", ", formatar_numero(teste$gl2, 0), ") = ",
        formatar_numero(teste$f), "; ", formatar_p(teste$p, no_texto = TRUE), ": ", evidencia,
        if (alternativa == "bilateral") paste0("a variância ", difere, " entre os grupos.")
        else paste0("a variância de ", grupos[1], " ", ligacao, " ", alternativa, " que a de ",
                    grupos[2], "."), "\n", sep = "")
    cat("Razão dos desvios padrão (", teste$comparacao, "): ", formatar_numero(teste$razao_dp),
        " (", rotulo_ic(x$nomes$confianca, alternativa), ": ", formatar_numero(teste$razao_dp_inf),
        " a ", formatar_numero(teste$razao_dp_sup), ")\n", sep = "")
  } else {
    referencia <- format(teste$dp_referencia, digits = 15, decimal.mark = ",")
    cat("\n# ", if (teste$teste == "Bonett") "Teste de Bonett" else
      "Teste qui-quadrado para uma variância",
      if (alternativa != "bilateral") ", unilateral", "\n", sep = "")
    cat(if (teste$teste == "Bonett") "z = " else paste0("χ²(", teste$gl, ") = "),
        formatar_numero(teste$estatistica), "; ", formatar_p(teste$p, no_texto = TRUE), ": ",
        evidencia, "o desvio padrão ",
        if (alternativa == "bilateral") paste0(difere, " de ") else
          paste0(ligacao, " ", alternativa, " que "), referencia, ".\n", sep = "")
    cat("Desvio padrão: ", formatar_numero(teste$dp), " (",
        rotulo_ic(x$nomes$confianca, alternativa), ": ", formatar_numero(teste$ic_inf), " a ",
        formatar_numero(teste$ic_sup), ")\n", sep = "")
  }

  cat("\n# Os dois caminhos: com e sem supor distribuição normal\n")
  print(x$caminhos)

  cat("\n# Pressuposto do ", if (duas) "F" else "qui-quadrado", "\n", sep = "")
  print(x$pressupostos)
  if (isTRUE(x$nomes$normalidade) && any(x$pressupostos$p < alfa)) {
    cat("A normalidade foi rejeitada, e este teste depende dela. ",
        "Prefira normalidade = FALSE.\n", sep = "")
  }

  cat("\nPartes do resultado: $resumo $teste $caminhos $pressupostos $amostra $dados\n")
  invisible(x)
}
