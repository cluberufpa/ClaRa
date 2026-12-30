# =============================================================================
#  ClaRa: a tendência no tempo
# =============================================================================
#
#  modelar_tendencia() responde a uma pergunta só sobre um acompanhamento: a
#  resposta aumenta ou diminui ao longo dos anos, descontada a época do ano?
#
#  O modelo é uma reta no tempo mais o efeito de cada mês do ano, com
#  autocorrelação entre coletas vizinhas (nlme::gls). Quatro cuidados:
#
#  - a conta é feita por mês: várias medidas do mesmo mês viram uma média;
#  - meses vizinhos se parecem, e por isso valem menos do que meses independentes.
#    A autocorrelação alarga o intervalo e tira graus de liberdade ($tendencia);
#    $caminhos mostra o que daria ignorá-la;
#  - mês sem dado fica sem dado: nada é preenchido, e a distância entre os meses
#    vizinhos entra na conta;
#  - com vários pontos, a pergunta é sobre a média deles. $por_ponto mostra cada um.
#
#  Não há previsão. A figura é grafico_dispersao(), em grafico_dispersao_tendencia().
# =============================================================================


# As conferências --------------------------------------------------------------

# Confere se as colunas servem. Cada mensagem diz o que fazer.
conferir_colunas_tendencia <- function(dados, resposta, data, pontos) {
  if (!is.data.frame(dados)) stop("dados precisa ser uma tabela.", call. = FALSE)
  if (is.null(resposta)) stop("Diga a coluna medida, como resposta = captura_kg.", call. = FALSE)
  if (is.null(data)) stop("Diga a coluna da data, como data = data_coleta.", call. = FALSE)
  colunas <- c(resposta, data, pontos)
  faltam  <- setdiff(colunas, names(dados))
  if (length(faltam)) {
    stop("Coluna não encontrada nos dados: ", toString(faltam), ".", call. = FALSE)
  }
  if (any(make.names(colunas) != colunas)) {
    stop("Use nomes de coluna sem espaços nem símbolos, como captura_kg. Renomeie com rename().", call. = FALSE)
  }
  if (anyDuplicated(colunas)) {
    stop("A mesma coluna aparece em dois argumentos: ", toString(unique(colunas[duplicated(colunas)])), ".",
         call. = FALSE)
  }
  if (!is.numeric(dados[[resposta]])) {
    stop("A resposta precisa ser numérica. Confira o tipo da coluna no preparo.", call. = FALSE)
  }
  if (!inherits(dados[[data]], c("Date", "POSIXt"))) {
    if (is.numeric(dados[[data]])) {
      stop(data, " tem números, e não datas. A análise precisa do dia, ou do primeiro dia do mês, em cada linha. ",
           "Com o ano e o mês em duas colunas, monte a data no preparo: ",
           "mutate(data = as.Date(paste(ano, mes, 1, sep = \"-\"))).", call. = FALSE)
    }
    stop(data, " está guardada como texto, e não como data. Converta-a no preparo, como em ",
         "mutate(", data, " = as.Date(", data, ", format = \"%d/%m/%Y\")).", call. = FALSE)
  }
}

# Confere as linhas completas: a duração, os meses e o que sobra para o erro.
conferir_serie_tendencia <- function(dados, resposta, data, pontos, mudanca) {
  base <- data.frame(valor = dados[[resposta]], data = as.Date(dados[[data]]))
  base$ponto <- if (is.null(pontos)) "único" else as.character(dados[[pontos]])
  base <- base[stats::complete.cases(base), , drop = FALSE]
  if (!nrow(base)) stop("Nenhuma linha tem a resposta e a data preenchidas.", call. = FALSE)
  if (any(is.infinite(base$valor))) {
    stop("Há valor infinito na resposta; o logaritmo de zero, por exemplo, dá -Inf. Confira a transformação no ",
         "preparo.", call. = FALSE)
  }
  corrido <- as.integer(format(base$data, "%Y")) * 12L + as.integer(format(base$data, "%m")) - 1L
  meses   <- sort(unique(corrido))
  epocas  <- length(unique(meses %% 12L))
  duracao <- diff(range(meses)) + 1L
  if (epocas < 2) {
    stop("Todas as coletas são do mesmo mês do ano: não há época do ano a descontar. Esta análise pede coletas em ",
         "dois ou mais meses diferentes de cada ano.", call. = FALSE)
  }
  if (duracao < 36) {
    stop("A série tem ", duracao, if (duracao == 1) " mês" else " meses", " do começo ao fim. Com menos de três anos ",
         "completos, o teste acusa tendência que não existe com muita frequência. Continue o acompanhamento e, por enquanto, só ",
         "descreva a série.", call. = FALSE)
  }
  sobram <- length(meses) - epocas - 1L
  if (sobram < 8) {
    stop("A série tem ", length(meses), " meses com dado, e o modelo gasta ", epocas + 1L, " (a tendência e o efeito de ",
         "cada mês). Sobram ", max(sobram, 0L), " para medir o erro, e são precisos pelo menos 8.", call. = FALSE)
  }
  if (!is.null(pontos)) {
    if (length(unique(base$ponto)) < 2) stop("Só há um ponto com dados. Tire pontos =.", call. = FALSE)
    matriz <- stats::model.matrix(~ factor(ponto) + factor(corrido), base)
    if (qr(matriz)$rank < ncol(matriz)) {
      stop("Os pontos e os meses não se separam: há ponto que só tem dados em meses sem nenhum dos outros. Analise ",
           "um ponto de cada vez, com filter().", call. = FALSE)
    }
  }
  medias <- stats::aggregate(valor ~ ponto + corrido, cbind(base, corrido = corrido), mean)
  if (mudanca == "porcentagem" && any(medias$valor <= 0)) {
    stop("A mudança em porcentagem usa o logaritmo, e há mês com média zero ou negativa. Escreva ",
         "mudanca = \"unidade\". Se os zeros são muitos, a porcentagem não descreve bem esta série.", call. = FALSE)
  }
  if (stats::sd(medias$valor) < 1e-10 * max(abs(mean(medias$valor)), 1e-300)) {
    stop("A resposta não varia ao longo da série: não há o que analisar.", call. = FALSE)
  }
}


# A análise --------------------------------------------------------------------

# modelar_tendencia() ----------------------------------------------------------
#' A resposta aumenta ou diminui ao longo do tempo?
#'
#' Analisa um acompanhamento: um ou poucos pontos medidos em muitas ocasiões seguidas, como o desembarque mensal de um porto ou a temperatura de uma estação. A pergunta é uma só: descontada a época do ano, a resposta aumenta ou diminui, e quanto por ano?
#'
#' O modelo é uma reta no tempo mais o efeito de cada mês do ano, ajustado por mínimos quadrados generalizados ([nlme::gls()]), com autocorrelação entre coletas vizinhas (AR(1)).
#'
#' - **Por que não uma regressão comum.** Ela trata cada mês como uma informação nova. Mas um mês de muita captura costuma vir depois de outro de muita captura. Meses parecidos repetem parte da informação, e ignorar isso deixa o intervalo estreito demais: numa série sem tendência nenhuma, a regressão comum "acha" uma em 15% a 50% das vezes, e não em 5%. `resultado$caminhos` mostra as duas contas lado a lado.
#' - **A conta é por mês.** Várias medidas do mesmo mês (dias, semanas, viagens) viram uma média. Se o que interessa é o total do mês, some antes.
#' - **A mudança vai escrita.** `mudanca = "unidade"` dá quanto a resposta muda por ano na sua unidade; `mudanca = "porcentagem"`, quantos por cento, com a conta no logaritmo. A porcentagem costuma servir melhor a capturas, CPUE e abundâncias, que variam mais quando são maiores; ela não aceita zeros.
#' - **Mês sem dado** fica sem dado. Nada é preenchido, e o modelo sabe quantos meses há entre uma coleta e a seguinte.
#' - **Série curta.** São precisos três anos completos, e 8 meses além dos que o modelo gasta. Com menos de cinco anos, a análise roda e avisa: o teste ainda erra mais do que promete.
#' - **Mais de um ponto.** Com `pontos = `, a pergunta é sobre a média dos pontos. O nível próprio de cada um é descontado: um mês em que faltou o ponto de valores altos não parece uma queda. Os pontos não contam como repetições, porque passam juntos pelos mesmos anos bons e ruins. `resultado$por_ponto` mostra a tendência de cada um, sem compará-las por teste.
#'
#' **A reta resume; a figura conta.** Um degrau num ano só, como o fechamento de um porto, também aparece como tendência. Olhe [grafico_dispersao()] antes de escrever que a resposta "cai todo ano". A análise não faz previsão, e a tendência não diz a causa.
#'
#' **O que não é este caso.** Várias unidades medidas em poucas ocasiões (peixes, tanques) são medidas repetidas, de [comparar_medidas_repetidas()]. O crescimento com a idade é curva, de [modelar_curva()].
#'
#' @param dados a tabela, com uma linha por medida
#' @param resposta a coluna numérica acompanhada (captura, CPUE, temperatura...)
#' @param data a coluna da data (Date), com qualquer dia do mês
#' @param pontos a coluna do ponto (porto, estação, embarcação), quando há mais de um; sem ela, as linhas do mesmo mês viram uma média só
#' @param mudanca `"unidade"`, a mudança por ano na unidade da resposta, ou `"porcentagem"`, em por cento ao ano
#' @param rotulo_resposta como chamar a resposta nos gráficos e nos textos (ex.: "CPUE (kg/dia)"); sem ele, vai o nome da coluna
#' @param rotulo_pontos como chamar os pontos (ex.: "Porto")
#' @param confianca nível de confiança dos intervalos (padrão 0.95); a significância dos testes é 1 - confianca
#' @param mostrar_codigo TRUE imprime o código R antes do resultado
#'
#' @return Devolve uma lista. Cada parte se abre com $:
#'
#' - `resultado$tendencia`: a mudança por ano, com o intervalo, os graus de liberdade efetivos, o t e o p; `coeficiente` e `ep` são os do modelo (no logaritmo, se a mudança é em porcentagem)
#' - `resultado$periodo`: o começo e o fim da série, o valor da reta em cada um e a mudança acumulada
#' - `resultado$autocorrelacao`: a correlação entre coletas vizinhas (`phi`), os graus de liberdade sem ela (`gl_sem`) e com ela (`gl`)
#' - `resultado$caminhos`: a tendência com a autocorrelação e ignorando-a, para comparar
#' - `resultado$mes`: o teste F do efeito do mês
#' - `resultado$resumo`: por mês do ano, em quantos anos foi medido, a média observada e a estimada no meio do período
#' - `resultado$por_ponto`: com pontos =, a tendência de cada um; NULL sem eles
#' - `resultado$pressupostos`: se a mudança foi a mesma no período todo, se sobrou autocorrelação, a normalidade e a variância
#' - `resultado$amostra`: as linhas usadas e excluídas, os meses com dado e os que faltam
#' - `resultado$dados`: a série mensal: o valor de cada mês (`valor`) e o mesmo, descontado o mês do ano (`sem_mes`)
#' - `resultado$linha`: a reta e o intervalo, para a figura
#' - `resultado$modelo`: o modelo (gls), para quem quiser ir além
#'
#' @details
#' Os graus de liberdade do teste da tendência são os do modelo multiplicados por (1 - phi) / (1 + phi), quando a autocorrelação é positiva: é o tamanho efetivo da amostra (Bayley e Hammersley, 1946). Em séries simuladas sem tendência, isso traz a frequência de alarmes falsos para perto da prometida.
#'
#' @references
#' Bayley, G. V.; Hammersley, J. M. (1946). The "effective" number of independent observations in an autocorrelated time series. *Supplement to the Journal of the Royal Statistical Society*, 8(2), 184-197.
#'
#' Pinheiro, J. C.; Bates, D. M. (2000). *Mixed-effects models in S and S-PLUS*. New York: Springer.
#'
#' @examples
#' # A CPUE de tubarões em três tipos de barco, de 1995 a 2007.
#' tubaroes <- carregar_dados("cpue_tubarao")
#'
#' resultado <- tubaroes |>
#'   modelar_tendencia(resposta        = cpue,
#'                     data            = data,
#'                     pontos          = embarcacao,
#'                     mudanca         = "porcentagem",
#'                     rotulo_resposta = "CPUE (kg/(dia·km))",
#'                     rotulo_pontos   = "Tipo de barco")
#'
#' resultado
#'
#' resultado |>
#'   grafico_dispersao()
#'
#' @concept Relacionar variáveis
#' @export
modelar_tendencia <- function(dados,
                              resposta        = NULL,
                              data            = NULL,
                              pontos          = NULL,
                              mudanca         = NULL,
                              rotulo_resposta = NULL,
                              rotulo_pontos   = NULL,
                              confianca       = 0.95,
                              mostrar_codigo  = FALSE) {

  # Guardamos os nomes como o aluno os escreveu.
  nome_dados      <- nome_do_objeto(substitute(dados), padrao = "dados")
  coluna_resposta <- coluna_opcional(rlang::enquo(resposta))
  coluna_data     <- coluna_opcional(rlang::enquo(data))
  coluna_pontos   <- coluna_opcional(rlang::enquo(pontos))

  # Antes de calcular, conferimos se as colunas e as escolhas servem.
  conferir_sim_ou_nao(mostrar_codigo, "mostrar_codigo")
  conferir_rotulo(rotulo_resposta, "rotulo_resposta")
  conferir_rotulo(rotulo_pontos, "rotulo_pontos")
  if (!is.null(rotulo_pontos) && is.null(coluna_pontos)) {
    stop("rotulo_pontos só vale com pontos =, a coluna do ponto de coleta.", call. = FALSE)
  }
  if (is.null(mudanca)) {
    stop("Escreva como contar a mudança: mudanca = \"unidade\", na unidade da resposta, ou mudanca = \"porcentagem\", ",
         "em por cento ao ano. A porcentagem costuma servir melhor a capturas, CPUE e abundâncias.", call. = FALSE)
  }
  mudanca <- escolher_opcao(mudanca, c("unidade", "porcentagem"), "mudanca")
  if (!is.numeric(confianca) || length(confianca) != 1 || is.na(confianca) || confianca <= 0 || confianca >= 1) {
    stop("confianca aceita um número entre 0 e 1, como 0.95.", call. = FALSE)
  }
  conferir_colunas_tendencia(dados, coluna_resposta, coluna_data, coluna_pontos)
  conferir_serie_tendencia(dados, coluna_resposta, coluna_data, coluna_pontos, mudanca)

  # Os trechos que dependem dos pontos e da escala entram primeiro; depois, os nomes.
  t          <- trechos_tendencia
  com_pontos <- !is.null(coluna_pontos)
  em_pct     <- mudanca == "porcentagem"
  receita <- preencher_receita(receita_tendencia, list(
    SERIE      = if (com_pontos) t$com_pontos else t$sem_pontos,
    DE_VOLTA   = if (em_pct) t$porcentagem else t$unidade,
    POR_PONTO  = if (com_pontos) t$por_ponto else t$sem_por_ponto,
    N_PONTOS   = if (com_pontos) "n_distinct(medidas$ponto)" else "1"
  ))
  receita <- gsub("<<COLUNA_PONTO>>", if (com_pontos) ",\n                      ponto = factor(<<DADOS>>$<<PONTOS>>)" else "", receita, fixed = TRUE)
  receita <- gsub("<<FILTRO_PONTO>>", if (com_pontos) ", !is.na(ponto)" else "", receita, fixed = TRUE)
  receita <- preencher_receita(numerar_passos(receita), list(
    DADOS     = nome_dados,
    RESPOSTA  = coluna_resposta,
    DATA      = coluna_data,
    PONTOS    = coluna_pontos,
    ESCALA    = if (em_pct) "log(media)" else "media",
    CONFIANCA = confianca,
    ALFA      = format(1 - confianca)
  ))

  # Rodamos a receita, mostrando o código antes, se o aluno pediu.
  resultado <- executar_receita(
    receita        = receita,
    objetos        = rlang::set_names(list(dados), nome_dados),
    pacotes        = c("nlme", "broom", "dplyr"),
    mostrar_codigo = mostrar_codigo
  )

  # Anotamos no resultado o que foi analisado; as outras funções vão precisar.
  resultado$nomes <- list(
    dados           = nome_dados,
    resposta        = coluna_resposta,
    data            = coluna_data,
    pontos          = coluna_pontos,
    mudanca         = mudanca,
    rotulo_resposta = ou_entao(rotulo_resposta, coluna_resposta),
    rotulo_pontos   = if (com_pontos) ou_entao(rotulo_pontos, coluna_pontos),
    confianca       = confianca,
    analise         = "tendencia"
  )
  structure(resultado, class = "clara_tendencia")
}


# A receita de modelar_tendencia() ---------------------------------------------

receita_tendencia <- '
# 1. As medidas completas, com o mês contado do começo do calendário: assim se sabe
#    quantos meses há entre uma coleta e a seguinte.
total   <- nrow(<<DADOS>>)
medidas <- data.frame(data  = as.Date(<<DADOS>>$<<DATA>>),
                      valor = <<DADOS>>$<<RESPOSTA>><<COLUNA_PONTO>>) |>
  as_tibble() |>
  filter(!is.na(data), !is.na(valor)<<FILTRO_PONTO>>) |>
  mutate(mes_corrido = 12 * as.integer(format(data, "%Y")) + as.integer(format(data, "%m")) - 1)

<<SERIE>>

# 3. O tempo de cada mês: em anos, a partir do meio do período; e a ordem da coleta.
#    passo é o intervalo do acompanhamento: 1 se é mensal, 3 se é trimestral.
meses_do_ano <- c("janeiro", "fevereiro", "março", "abril", "maio", "junho", "julho",
                  "agosto", "setembro", "outubro", "novembro", "dezembro")
passo <- max(Filter(function(k) all(diff(serie$mes_corrido) %% k == 0), 1:12))
serie <- serie |>
  mutate(data   = as.Date(sprintf("%d-%02d-01", as.integer(mes_corrido %/% 12), as.integer(mes_corrido %% 12 + 1))),
         ano    = as.integer(mes_corrido %/% 12),
         mes    = droplevels(factor(meses_do_ano[mes_corrido %% 12 + 1], levels = meses_do_ano)),
         anos   = (mes_corrido - mean(range(mes_corrido))) / 12,
         coleta = as.integer((mes_corrido - min(mes_corrido)) / passo) + 1L)
# Com este contraste, o intercepto é a média dos meses do ano, e não o primeiro mês.
contrasts(serie$mes) <- "contr.sum"

amostra <- tibble(
  total     = total,
  usadas    = nrow(medidas),
  excluidas = total - usadas,
  meses     = nrow(serie),
  previstos = max(serie$coleta),
  faltando  = previstos - meses,
  passo     = passo,
  juntados  = sum(serie$observacoes > 1),
  pontos    = <<N_PONTOS>>
)

# 4. O modelo: a reta no tempo, mais o efeito de cada mês do ano, com autocorrelação
#    entre coletas vizinhas. phi é a correlação entre uma coleta e a seguinte; entre
#    coletas mais distantes, ela vale phi elevado à distância.
modelo <- gls(y ~ anos + mes, data = serie, correlation = corAR1(form = ~ coleta))
phi_de <- function(m) coef(m$modelStruct$corStruct, unconstrained = FALSE)[[1]]

# Coletas vizinhas parecidas repetem parte da informação. Os graus de liberdade
# diminuem na mesma proporção: é o tamanho efetivo da amostra.
efetivos <- function(gl, phi) max(1, gl * min(1, (1 - phi) / (1 + phi)))
phi    <- phi_de(modelo)
gl_sem <- nrow(serie) - length(coef(modelo))
gl     <- efetivos(gl_sem, phi)
autocorrelacao <- tibble(phi = phi, gl_sem = gl_sem, gl = gl)

<<DE_VOLTA>>

# A mudança por ano, com o intervalo e o teste.
medir <- function(b, ep, gl) {
  margem <- qt(1 - <<ALFA>> / 2, gl) * ep
  tibble(mudanca     = de_volta(b),
         ic_inf      = de_volta(b - margem),
         ic_sup      = de_volta(b + margem),
         gl          = gl,
         t           = b / ep,
         p           = 2 * pt(abs(t), gl, lower.tail = FALSE),
         coeficiente = b,
         ep          = ep)
}
tendencia <- medir(coef(modelo)[["anos"]], sqrt(vcov(modelo)["anos", "anos"]), gl)

# 5. A mesma conta ignorando a autocorrelação, só para comparar: é a regressão comum,
#    que trata cada mês como uma informação nova.
modelo_comum <- lm(y ~ anos + mes, data = serie)
caminhos <- bind_rows(
  tendencia,
  medir(coef(modelo_comum)[["anos"]], sqrt(vcov(modelo_comum)["anos", "anos"]), gl_sem)
) |>
  mutate(conta = c("com a autocorrelação", "ignorando a autocorrelação"), .before = 1)

# 6. A reta, na média dos meses do ano, com o intervalo; e a mudança acumulada.
reta <- coef(modelo)[c("(Intercept)", "anos")]
v    <- vcov(modelo)[c("(Intercept)", "anos"), c("(Intercept)", "anos")]
na_reta <- function(anos) {
  x      <- cbind(1, anos)
  margem <- qt(1 - <<ALFA>> / 2, gl) * sqrt(rowSums((x %*% v) * x))
  tibble(estimada = escala_original(drop(x %*% reta)),
         ic_inf   = escala_original(drop(x %*% reta) - margem),
         ic_sup   = escala_original(drop(x %*% reta) + margem))
}
extremos <- range(serie$anos)
duracao  <- diff(extremos)
linha <- na_reta(seq(extremos[1], extremos[2], length.out = 100)) |>
  mutate(data = seq(min(serie$data), max(serie$data), length.out = 100), .before = 1)
periodo <- tibble(
  inicio  = min(serie$data),
  fim     = max(serie$data),
  anos    = duracao,
  no_inicio = na_reta(extremos[1])$estimada,
  no_fim    = na_reta(extremos[2])$estimada,
  mudanca = de_volta(duracao * tendencia$coeficiente),
  ic_inf  = de_volta(duracao * (tendencia$coeficiente - qt(1 - <<ALFA>> / 2, gl) * tendencia$ep)),
  ic_sup  = de_volta(duracao * (tendencia$coeficiente + qt(1 - <<ALFA>> / 2, gl) * tendencia$ep))
)

# 7. O mês do ano: o teste, e a média de cada um. A estimada é a do meio do período:
#    não depende de o mês ter sido medido mais no começo ou no fim.
do_mes <- anova(modelo, type = "marginal")["mes", ]
mes    <- tibble(gl = do_mes$numDF, gl_erro = gl_sem, f = do_mes$`F-value`, p = do_mes$`p-value`)
x_mes  <- cbind(1, 0, contrasts(serie$mes))
centro <- as.numeric(x_mes %*% coef(modelo))
margem <- qt(1 - <<ALFA>> / 2, gl) * sqrt(unname(rowSums((x_mes %*% vcov(modelo)) * x_mes)))
resumo <- serie |>
  group_by(mes) |>
  summarise(anos_medidos = n(), media = escala_original(mean(y))) |>
  mutate(estimada = escala_original(centro),
         ic_inf   = escala_original(centro - margem),
         ic_sup   = escala_original(centro + margem))

# A série sem o efeito do mês: é ela que a reta acompanha.
serie <- serie |>
  mutate(valor   = escala_original(y),
         sem_mes = escala_original(y - (centro - mean(centro))[as.integer(mes)]))

<<POR_PONTO>>

# 9. Pressupostos. A mudança foi a mesma no período todo? Uma curva (anos² e anos³) só
#    melhora o modelo quando não foi. O resto se confere nos resíduos normalizados,
#    que já não deveriam ter autocorrelação.
curvo   <- gls(y ~ anos + I(anos^2) + I(anos^3) + mes, data = serie, correlation = corAR1(form = ~ coleta))
extras  <- c("I(anos^2)", "I(anos^3)")
f_curva <- drop(coef(curvo)[extras] %*% solve(vcov(curvo)[extras, extras], coef(curvo)[extras])) / 2
p_curva <- pf(f_curva, 2, efetivos(gl_sem - 2, phi_de(curvo)), lower.tail = FALSE)

residuo     <- as.numeric(residuals(modelo, type = "normalized"))
restante    <- Box.test(residuo, lag = min(6, nrow(serie) %/% 5), type = "Ljung-Box") |> tidy()
normalidade <- shapiro.test(residuo) |> tidy()
leque       <- nrow(serie) * summary(lm(residuo^2 ~ as.numeric(fitted(modelo))))$r.squared

pressupostos <- tibble(
  pressuposto = c("Mudança igual no período todo", "Sem autocorrelação restante",
                  "Normalidade dos resíduos", "Homogeneidade das variâncias"),
  teste       = c("F da curva", "Ljung-Box", "Shapiro-Wilk", "Breusch-Pagan"),
  estatistica = c(f_curva, restante$statistic, normalidade$statistic, leque),
  p           = c(p_curva, restante$p.value, normalidade$p.value, pchisq(leque, 1, lower.tail = FALSE))
) |>
  mutate(leitura = if_else(p >= <<ALFA>>, "sem evidência contra o pressuposto",
                           "pressuposto rejeitado: interpretar com cautela"))

# 10. Tudo junto, numa lista com partes nomeadas.
list(
  tendencia      = tendencia,
  periodo        = periodo,
  autocorrelacao = autocorrelacao,
  caminhos       = caminhos,
  mes            = mes,
  resumo         = resumo,
  por_ponto      = por_ponto,
  pressupostos   = pressupostos,
  amostra        = amostra,
  dados          = select(serie, data, ano, mes, observacoes, valor, sem_mes, y, anos, coleta),
  linha          = linha,
  modelo         = modelo
)'

trechos_tendencia <- list(
  sem_pontos = '# 2. Um valor por mês: a média das medidas dele. y é o que o modelo usa.
serie <- medidas |>
  group_by(mes_corrido) |>
  summarise(observacoes = n(), media = mean(valor)) |>
  mutate(y = <<ESCALA>>)',
  com_pontos = '# 2. Um valor por ponto e mês: a média das medidas dele. y é o que o modelo usa.
por_ponto_e_mes <- medidas |>
  group_by(ponto, mes_corrido) |>
  summarise(observacoes = n(), media = mean(valor), .groups = "drop") |>
  mutate(y = <<ESCALA>>)

# A média dos pontos em cada mês, descontado o nível próprio de cada um: se num mês
# faltou o ponto de valores altos, isso não aparece como queda. Sem meses faltando, é
# a média simples dos pontos.
niveis <- lm(y ~ ponto + factor(mes_corrido), data = por_ponto_e_mes)
serie  <- expand.grid(ponto = unique(por_ponto_e_mes$ponto), mes_corrido = unique(por_ponto_e_mes$mes_corrido))
serie  <- serie |>
  mutate(y = predict(niveis, serie)) |>
  group_by(mes_corrido) |>
  summarise(y = mean(y)) |>
  left_join(summarise(group_by(por_ponto_e_mes, mes_corrido), observacoes = sum(observacoes)), by = "mes_corrido")',
  unidade = '# Os números já estão na unidade da resposta.
de_volta        <- function(b) b
escala_original <- function(y) y',
  porcentagem = '# O modelo usa o logaritmo. De volta: a diferença vira porcentagem, e o valor, a
# unidade da resposta.
de_volta        <- function(b) 100 * (exp(b) - 1)
escala_original <- function(y) exp(y)',
  sem_por_ponto = 'por_ponto <- NULL',
  por_ponto = '# 8. A tendência de cada ponto, com o mesmo modelo, para ver se eles contam a mesma
#    história. Fica sem conta o ponto com poucos meses.
tendencia_do_ponto <- function(um) {
  um <- um |>
    left_join(select(serie, mes_corrido, anos, mes, coleta), by = "mes_corrido") |>
    mutate(mes = droplevels(mes))
  sobram <- nrow(um) - nlevels(um$mes) - 1
  ajuste <- if (sobram >= 8 & nlevels(um$mes) > 1) tryCatch(
    gls(y ~ anos + mes, data = um, correlation = corAR1(form = ~ coleta)), error = function(e) NULL)
  if (is.null(ajuste)) return(tibble(meses = nrow(um), mudanca = NA_real_))
  medir(coef(ajuste)[["anos"]], sqrt(vcov(ajuste)["anos", "anos"]), efetivos(sobram, phi_de(ajuste))) |>
    mutate(meses = nrow(um), phi = phi_de(ajuste), .before = 1)
}
por_ponto <- por_ponto_e_mes |>
  group_by(ponto) |>
  group_modify(function(um, chave) tendencia_do_ponto(um)) |>
  ungroup()'
)


# A figura, em grafico_dispersao() ---------------------------------------------

# A série medida, a mesma sem o efeito do mês e a reta. grafico_dispersao() confere as
# escolhas e chama esta função.
grafico_dispersao_tendencia <- function(resultado, nome_resultado, rotulo_x, rotulo_y, titulo, explicacao,
                                        mostrar_tendencia, mostrar_coeficiente, mostrar_faixa, coluna_cores,
                                        rotulo_cores, vetor_cores, tamanho_texto, fonte, mostrar_codigo) {
  nomes   <- resultado$nomes
  com_cor <- !is.null(coluna_cores)
  em_pct  <- nomes$mudanca == "porcentagem"
  texto_explicacao <- paste(strwrap(paste0(
    "Linha clara: o valor de cada mês; pontos: o mesmo, descontado o mês do ano",
    if (mostrar_tendencia) "; linha escura: a tendência",
    if (mostrar_tendencia && mostrar_faixa) paste0(", com o IC de ", format(nomes$confianca * 100), "%"),
    if (em_pct) ". Eixo vertical em escala logarítmica", "."), width = 82), collapse = "\\n")

  # O canto livre: em cima, do lado em que a reta está mais baixa.
  desce <- resultado$tendencia$coeficiente < 0
  t <- trechos_grafico_tendencia
  preparo <- c(
    if (com_cor) trecho_de_cores(vetor_cores),
    t$serie,
    if (mostrar_coeficiente) t$coeficiente,
    trechos_grafico_dispersao$eixos
  )
  linhas_labs <- c(
    if (!is.null(titulo)) "    title    = \"<<TITULO>>\",",
    if (explicacao) "    subtitle = \"<<EXPLICACAO>>\",",
    if (com_cor) "    colour   = \"<<ROTULO_CORES>>\",",
    "    x        = \"<<ROTULO_X>>\",",
    "    y        = \"<<ROTULO_Y>>\""
  )
  camadas <- c(
    "ggplot(serie, aes(x = data))",
    "  geom_line(aes(y = valor, group = trecho), colour = \"#9DB8BE\", linewidth = 0.4)",
    if (mostrar_tendencia && mostrar_faixa)
      "  geom_ribbon(data = <<RESULTADO>>$linha, aes(ymin = ic_inf, ymax = ic_sup), fill = \"#62B6B7\", alpha = 0.35)",
    if (com_cor) "  geom_point(aes(y = sem_mes, colour = factor(<<CORES_POR>>)), size = 1.6, alpha = 0.8)" else
      "  geom_point(aes(y = sem_mes), size = 1.6, alpha = 0.7, colour = \"#2E7D8F\")",
    if (mostrar_tendencia)
      "  geom_line(data = <<RESULTADO>>$linha, aes(y = estimada), colour = \"#0F3B5F\", linewidth = 1)",
    if (mostrar_coeficiente) t$texto,
    paste0(if (em_pct) "  scale_y_log10(labels = numeros_do_eixo" else "  scale_y_continuous(labels = numeros_do_eixo",
           if (mostrar_coeficiente) ", expand = expansion(mult = c(0.05, 0.22)))" else ")"),
    if (com_cor) "  scale_colour_manual(values = cores)",
    paste(c("  labs(", linhas_labs, "  )"), collapse = "\n"),
    trechos_grafico_reta$tema
  )
  receita <- paste(c(trimws(preparo), paste0("# A figura, camada por camada.\n",
                                             paste(camadas, collapse = " +\n"))), collapse = "\n\n")
  receita <- preencher_receita(receita, list(
    SINAL_DE_PCT        = if (em_pct) "%" else "",
    LADO_DO_TEXTO       = if (desce) "max" else "min",
    ALINHAR_TEXTO       = if (desce) 1 else 0,
    RESULTADO           = nome_resultado,
    NIVEL               = nomes$confianca * 100,
    GRUPOS              = coluna_cores,
    CORES_POR           = coluna_cores,
    ROTULO_X            = ou_entao(rotulo_x, "Data"),
    ROTULO_Y            = ou_entao(rotulo_y, nomes$rotulo_resposta),
    ROTULO_CORES        = ou_entao(rotulo_cores, ou_entao(coluna_cores, "")),
    TITULO              = ou_entao(titulo, ""),
    EXPLICACAO          = texto_explicacao,
    TAMANHO             = tamanho_texto,
    FAMILIA_TEXTO       = if (fonte == "serif") ", family = \"serif\"" else "",
    FAMILIA_TEMA        = if (fonte == "serif") ", base_family = \"serif\"" else "",
    TAMANHO_COEFICIENTE = round(4 * tamanho_texto / 12, 1),
    TAMANHO_EXPLICACAO  = round(10 * tamanho_texto / 12, 1)
  ))
  executar_receita(
    receita        = receita,
    objetos        = rlang::set_names(list(resultado), nome_resultado),
    pacotes        = c("dplyr", "ggplot2"),
    mostrar_codigo = mostrar_codigo
  )
}

# Escreve a mudança: porcentagem com uma casa; na unidade, as casas que mostram dois
# algarismos dela, e o ponto dos milhares nos números grandes.
trecho_escrever_mudanca <- 'escrever <- function(x, referencia = x) {
  casas <- if ("<<SINAL_DE_PCT>>" == "%") 1 else if (abs(referencia) >= 100) 0 else
    min(max(2, 1 - floor(log10(max(abs(referencia), 1e-8)))), 8)
  paste0(formatC(x, format = "f", digits = casas, big.mark = ".", decimal.mark = ","), "<<SINAL_DE_PCT>>")
}'

trechos_grafico_tendencia <- list(
  serie = '
# A série mensal. trecho muda onde falta mês: a linha não atravessa o buraco.
serie <- <<RESULTADO>>$dados |>
  mutate(trecho = cumsum(c(1, diff(coleta)) > 1))',
  coeficiente = paste0('
# A mudança por ano, o intervalo, o p e o número de meses, com vírgula decimal.
', trecho_escrever_mudanca, '
um      <- <<RESULTADO>>$tendencia
texto_p <- if (um$p < 0.001) "p < 0,001" else paste("p =", formatC(um$p, format = "f", digits = 3, decimal.mark = ","))
texto_mudanca <- paste0("mudança por ano: ", escrever(um$mudanca), " (IC <<NIVEL>>%: ",
                        escrever(um$ic_inf, um$mudanca), " a ", escrever(um$ic_sup, um$mudanca), ")\\n",
                        texto_p, "; n = ", nrow(serie), " meses")'),
  texto = '  annotate(
    "text", label = texto_mudanca, x = <<LADO_DO_TEXTO>>(serie$data), y = Inf,
    hjust = <<ALINHAR_TEXTO>>, vjust = 1.2, lineheight = 1.1,
    size = <<TAMANHO_COEFICIENTE>>, colour = "#0F3B5F"<<FAMILIA_TEXTO>>
  )'
)


# As receitas para qualquer análise --------------------------------------------

# Os marcadores que só a tendência usa.
marcadores_tendencia <- function(resultado) {
  if (!inherits(resultado, "clara_tendencia")) return(NULL)
  nomes <- resultado$nomes
  list(
    SINAL_DE_PCT  = if (nomes$mudanca == "porcentagem") "%" else "",
    DATA          = nomes$data,
    PONTOS        = ou_entao(nomes$pontos, ""),
    ROTULO_PONTOS = ou_entao(nomes$rotulo_pontos, "")
  )
}

receitas_efeito$tendencia <- '
# O tamanho da mudança, em três medidas: por ano; no período todo; e no período, em
# desvios padrão dos meses, que diz se ela aparece no meio da variação de um mês a outro.
tendencia <- <<RESULTADO>>$tendencia
periodo   <- <<RESULTADO>>$periodo
dp_meses  <- <<RESULTADO>>$modelo$sigma
margem    <- qt(1 - (1 - <<CONFIANCA>>) / 2, tendencia$gl) * tendencia$ep
em_dp     <- periodo$anos * (tendencia$coeficiente + c(0, -1, 1) * margem) / dp_meses
por_cento <- if ("<<SINAL_DE_PCT>>" == "%") " (%)" else ""

# Os limites de Cohen para diferenças em desvios padrão: 0,2; 0,5; 0,8.
tibble(
  medida = c(paste0("Mudança por ano", por_cento), paste0("Mudança no período", por_cento),
             "Mudança no período, em desvios padrão"),
  valor  = c(tendencia$mudanca, periodo$mudanca, em_dp[1]),
  ic_inf = c(tendencia$ic_inf, periodo$ic_inf, em_dp[2]),
  ic_sup = c(tendencia$ic_sup, periodo$ic_sup, em_dp[3])
) |>
  mutate(leitura = c(
    rep(if (tendencia$coeficiente > 0) "aumento" else "diminuição", 2),
    case_when(abs(em_dp[1]) < 0.2 ~ "muito pequena",
              abs(em_dp[1]) < 0.5 ~ "pequena",
              abs(em_dp[1]) < 0.8 ~ "média",
              .default            = "grande")))'

receitas_textos$tendencia <- paste0("
", trecho_texto_numeros, "
", trecho_escrever_mudanca, '
valor   <- function(x) format(signif(x, 3), big.mark = ".", decimal.mark = ",", scientific = FALSE, trim = TRUE,
                           nsmall = min(max(0, 2 - floor(log10(max(abs(x), 1e-8)))), 8))
quando  <- function(data) {
  meses <- c("janeiro", "fevereiro", "março", "abril", "maio", "junho", "julho",
             "agosto", "setembro", "outubro", "novembro", "dezembro")
  paste(meses[as.integer(format(data, "%m"))], "de", format(data, "%Y"))
}

# 2. As peças do resultado que as frases usam.
alfa         <- <<ALFA>>
tendencia    <- <<RESULTADO>>$tendencia
periodo      <- <<RESULTADO>>$periodo
vizinhas     <- <<RESULTADO>>$autocorrelacao
caminhos     <- <<RESULTADO>>$caminhos
efeito_mes   <- <<RESULTADO>>$mes
resumo       <- <<RESULTADO>>$resumo
por_ponto    <- <<RESULTADO>>$por_ponto
pressupostos <- <<RESULTADO>>$pressupostos
amostra      <- <<RESULTADO>>$amostra
dp_meses     <- <<RESULTADO>>$modelo$sigma
em_pct       <- "<<SINAL_DE_PCT>>" == "%"
com_pontos   <- !is.null(por_ponto)
ha_evidencia <- tendencia$p < alfa
verbo        <- if (tendencia$coeficiente > 0) "aumentou" else "diminuiu"
intervalo    <- function(um) paste0("IC <<NIVEL>>%: ", escrever(um$ic_inf, um$mudanca), " a ", escrever(um$ic_sup, um$mudanca))
teste_t      <- function(um) paste0("*t*(", com_virgula(um$gl, 1), ") = ", com_virgula(um$t), "; ", texto_p(um$p))

# 3. A amostra: a série, os meses que faltam e o que virou média.
texto_amostra <- paste0(
  if (amostra$excluidas > 0) paste0(
    "Das ", amostra$total, " linhas, ", amostra$excluidas,
    if (amostra$excluidas == 1) " foi excluída" else " foram excluídas", " por falta de valores. ") else "",
  "A série de <<ROTULO_RESPOSTA>> vai de ", quando(periodo$inicio), " a ", quando(periodo$fim), " e tem ", amostra$meses,
  " meses com dado",
  if (amostra$faltando > 0) paste0(" dos ", amostra$previstos, " previstos; ", amostra$faltando,
    if (amostra$faltando == 1) " ficou sem dado e não foi preenchido" else " ficaram sem dado e não foram preenchidos") else
    ", sem nenhuma falha",
  if (amostra$passo > 1) paste0(" (uma coleta a cada ", amostra$passo, " meses)") else "", ".",
  if (com_pontos) paste0(" Cada mês é a média de ", amostra$pontos,
    " pontos (<<ROTULO_PONTOS>>), descontado o nível próprio de cada um.") else
    if (amostra$juntados > 0) paste0(" Em ", amostra$juntados, if (amostra$juntados == 1) " mês" else " meses",
      " havia mais de uma medida, e entrou a média delas.") else "")

# 4. A tendência: aumenta ou diminui, e quanto por ano.
texto_teste <- if (ha_evidencia) paste0(
  "Descontada a época do ano, <<ROTULO_RESPOSTA>> ", verbo, " ao longo do tempo: ", escrever(abs(tendencia$mudanca), tendencia$mudanca),
  " por ano, em média (mudança por ano: ", escrever(tendencia$mudanca), "; ", intervalo(tendencia), "; ", teste_t(tendencia), ").") else paste0(
  "Descontada a época do ano, não houve evidência de que <<ROTULO_RESPOSTA>> aumente ou diminua ao longo do tempo (mudança por ano: ",
  escrever(tendencia$mudanca), "; ", intervalo(tendencia), "; ", teste_t(tendencia),
  "). Isso não prova que ela seja estável: o intervalo mostra as mudanças que os dados não descartam.")

# 5. No período todo.
texto_periodo <- if (ha_evidencia) paste0(
  "Em ", com_virgula(periodo$anos, 1), " anos, isso soma ", escrever(periodo$mudanca), " (", intervalo(periodo),
  "): pela reta, na média dos meses, de ", valor(periodo$no_inicio), " para ", valor(periodo$no_fim), ".")

# 6. O mês do ano.
maior <- resumo[which.max(resumo$estimada), ]
menor <- resumo[which.min(resumo$estimada), ]
texto_mes <- paste0(
  if (efeito_mes$p < alfa) "<<ROTULO_RESPOSTA>> muda com o mês do ano (" else "Não houve evidência de que <<ROTULO_RESPOSTA>> mude com o mês do ano (",
  "*F*(", efeito_mes$gl, ", ", efeito_mes$gl_erro, ") = ", com_virgula(efeito_mes$f), "; ", texto_p(efeito_mes$p), ")",
  if (efeito_mes$p < alfa) paste0(": no meio do período, a média estimada vai de ", valor(menor$estimada), " em ", menor$mes, " a ",
                                  valor(maior$estimada), " em ", maior$mes, ".") else
    ". O mês continua no modelo, porque foi previsto na pergunta.")

# 7. A autocorrelação, e o que ela fez com os graus de liberdade.
texto_autocorrelacao <- paste0(
  "A correlação estimada entre coletas vizinhas foi de ", com_virgula(vizinhas$phi), ". ",
  if (vizinhas$phi > 0) paste0("Coletas vizinhas se parecem e repetem parte da informação: para a tendência, os ", vizinhas$gl_sem,
    " graus de liberdade do modelo valem por ", com_virgula(vizinhas$gl, 1), ".") else
    "Ela não é positiva, e os graus de liberdade ficam como estão.")

# 8. O que daria ignorar a autocorrelação: para a tela e o roteiro, não para o artigo.
comum   <- caminhos[2, ]
largura <- function(um) qt(1 - alfa / 2, um$gl) * um$ep
vezes   <- largura(tendencia) / largura(comum)
texto_caminhos <- paste0(
  "Se cada mês contasse como uma informação nova, a mudança por ano seria ", escrever(comum$mudanca), " (", intervalo(comum), "; ",
  texto_p(comum$p), "). ",
  if ((comum$p < alfa) != ha_evidencia) paste0(
    "A conclusão mudaria: ", if (ha_evidencia) "a regressão comum não veria a tendência" else
      "a regressão comum veria uma tendência que os dados não sustentam", ". ") else
    "A conclusão seria a mesma. ",
  if (vezes > 1.05) paste0("O intervalo que respeita a autocorrelação é ", com_virgula(vezes, 1),
    " vezes mais largo: relate este, e não o da regressão comum.") else
    "Nesta série, a autocorrelação é pequena, e os dois intervalos quase não diferem.")

# 9. Cada ponto.
texto_pontos <- if (com_pontos) local({
  com_conta <- filter(por_ponto, !is.na(mudanca)) |> arrange(mudanca)
  sem_conta <- filter(por_ponto, is.na(mudanca))
  paste0(
    if (nrow(com_conta) > 1) paste0(
      "Olhado cada ponto sozinho, a mudança por ano vai de ", escrever(com_conta$mudanca[1]), " (", com_conta$ponto[1], ") a ",
      escrever(com_conta$mudanca[nrow(com_conta)]), " (", com_conta$ponto[nrow(com_conta)], "). ",
      if (all(com_conta$coeficiente > 0) || all(com_conta$coeficiente < 0)) "Todos vão para o mesmo lado. " else
        "Eles não vão todos para o mesmo lado, e a média esconde isso. ") else "",
    if (nrow(sem_conta) > 0) paste0("Têm poucos meses para uma conta própria: ", juntar(sem_conta$ponto), ". ") else "",
    "Essas diferenças não foram testadas.")
})

# 10. Tamanho da mudança, em desvios padrão dos meses.
em_dp  <- abs(periodo$anos * tendencia$coeficiente / dp_meses)
classe <- case_when(em_dp < 0.2 ~ "muito pequena", em_dp < 0.5 ~ "pequena", em_dp < 0.8 ~ "média", .default = "grande")
texto_efeito <- paste0(
  "A mudança no período equivale a ", com_virgula(em_dp, 1), " desvios padrão da variação entre os meses, ", classe,
  " pelos critérios de referência de Cohen.",
  if (!ha_evidencia) " Sem evidência no teste, esse número pode ser só o acaso." else "")

', sub("# 12.", "# 11.", trecho_texto_pressupostos, fixed = TRUE), '

# 12. Alerta: o que pede cuidado antes de concluir, do mais grave ao menos.
rejeitou <- function(nome) any(pressupostos$p[pressupostos$teste == nome] < alfa, na.rm = TRUE)
avisos <- c(
  if (vizinhas$phi > 0.9) paste0(
    "A autocorrelação é muito alta. Uma série assim sobe e desce por longos períodos sem tendência nenhuma, e o modelo mal ",
    "separa uma coisa da outra."),
  if (rejeitou("F da curva")) paste0(
    "A mudança não foi a mesma no período todo: o número por ano é uma média. Olhe a figura, porque pode ter havido um degrau, ",
    "uma virada ou uma parada, e descreva a série por partes."),
  if (round(12 * periodo$anos) + 1 < 60) paste0(
    "A série tem menos de cinco anos. Em séries curtas, o teste acusa tendência onde não há em cerca de 8% a 11% das vezes, ",
    "e não em 5%: trate a conclusão como provisória."),
  if (vizinhas$gl < 10 & vizinhas$phi <= 0.9) paste0(
    "Descontada a autocorrelação, a série vale por poucas informações independentes (", com_virgula(vizinhas$gl, 1),
    " graus de liberdade): uma tendência moderada pode passar despercebida."),
  if (rejeitou("Ljung-Box")) paste0(
    "Sobrou autocorrelação que o modelo não acompanhou, e o intervalo pode estar estreito demais."),
  if (rejeitou("Breusch-Pagan") & !em_pct) paste0(
    "A variação muda com o nível da resposta. Se não houver zeros, experimente mudanca = \\"porcentagem\\"."),
  if (rejeitou("Breusch-Pagan") & em_pct) "A variação muda com o nível da resposta, mesmo no logaritmo.",
  if (rejeitou("Shapiro-Wilk")) paste0(
    "Os resíduos se afastaram da normalidade. Procure no gráfico Q-Q um mês extremo e confira-o na planilha."),
  if (amostra$faltando > 0.2 * amostra$previstos) paste0(
    "Faltam ", round(100 * amostra$faltando / amostra$previstos), "% dos meses. Se eles faltam por um motivo ligado à resposta, ",
    "como um defeso ou uma pescaria ruim, a tendência sai torta."),
  if (!com_pontos & amostra$juntados > 0) paste0(
    "Se as medidas do mesmo mês vieram de pontos diferentes, escreva pontos = com a coluna deles."))
texto_alerta <- if (length(avisos)) paste(avisos, collapse = " ") else paste0(
  "Os testes formais não detectaram os desvios examinados, mas a figura da série continua necessária.")

# 13. O que a análise não diz.
texto_limites <- paste0(
  "A tendência vale para o período medido e ", if (com_pontos) "para a média destes pontos" else "para o que foi acompanhado",
  ": mais meses não são mais locais. A reta resume a série; um degrau num ano só também aparece como tendência. ",
  "Ela não serve de previsão e, sozinha, não diz a causa da mudança.")

# 14. Síntese, notas das tabelas e legenda da figura.
texto_sintese <- if (ha_evidencia) paste0(
  "De ", quando(periodo$inicio), " a ", quando(periodo$fim), ", <<ROTULO_RESPOSTA>> ", verbo, ", descontada a época do ano: ",
  escrever(tendencia$mudanca), " por ano (", intervalo(tendencia), ").",
  if (rejeitou("F da curva")) " A mudança não foi a mesma no período todo." else "") else paste0(
  "De ", quando(periodo$inicio), " a ", quando(periodo$fim), ", não houve evidência de aumento nem de diminuição de <<ROTULO_RESPOSTA>>, ",
  "descontada a época do ano (mudança por ano: ", escrever(tendencia$mudanca), "; ", intervalo(tendencia), ").")
texto_nota_tabela <- paste0(
  "Modelo com tendência linear, mês do ano e autocorrelação entre coletas vizinhas (AR(1), por mínimos quadrados generalizados). ",
  "Os graus de liberdade da tendência estão corrigidos pela autocorrelação.",
  if (em_pct) " Mudanças em porcentagem, calculadas no logaritmo da resposta." else "")
texto_nota_resumo <- paste0(
  "Anos: em quantos anos o mês foi medido. Estimada: a média do mês no meio do período, descontada a tendência; IC: o intervalo dela.",
  if (em_pct) " As médias são geométricas, porque a conta foi feita no logaritmo." else "")
texto_legenda_figura <- str_squish(paste0(
  "<<ROTULO_RESPOSTA>> de ", quando(periodo$inicio), " a ", quando(periodo$fim), ". Linha clara: o valor de cada mês",
  if (com_pontos) ", na média dos pontos" else "", "; pontos: o mesmo valor, descontado o mês do ano; linha escura: a tendência, com a faixa do ",
  "intervalo de confiança de <<NIVEL>>%.", if (em_pct) " O eixo vertical está em escala logarítmica." else ""))

# 15. Todas as frases, numa lista com partes nomeadas.
list(
  amostra        = texto_amostra,
  teste          = texto_teste,
  periodo        = texto_periodo,
  mes            = texto_mes,
  autocorrelacao = texto_autocorrelacao,
  caminhos       = texto_caminhos,
  pontos         = texto_pontos,
  efeito         = texto_efeito,
  pressupostos   = texto_pressupostos,
  alerta         = texto_alerta,
  limites        = texto_limites,
  sintese        = texto_sintese,
  nota_tabela    = texto_nota_tabela,
  nota_resumo    = texto_nota_resumo,
  legenda_figura = texto_legenda_figura
) |>
  Filter(f = length) |>
  lapply(as.character)')

# Os resíduos já sem a autocorrelação que o modelo descontou.
trecho_residuos_tendencia <- '# Os resíduos normalizados: o que sobra de cada mês depois da tendência, do mês do ano e
# da autocorrelação, em desvios padrão.
diagnostico <- <<RESULTADO>>$dados |>
  mutate(padronizado = as.numeric(residuals(<<RESULTADO>>$modelo, type = "normalized")))'

receitas_residuos$tendencia <- paste0(trecho_residuos_tendencia, '

# Resíduos ao longo do tempo: sem ondas longas e sem subir nem descer.
ggplot(diagnostico, aes(x = data, y = padronizado)) +
  geom_hline(yintercept = 0, linetype = "dashed", colour = "grey40") +
  geom_line(colour = "#9DB8BE", linewidth = 0.4) +
  geom_point(size = 1.8, alpha = 0.7, colour = "#2E7D8F") +
  labs(
    title = "Pontos em torno do zero, sem ondas longas nem degraus: o modelo acompanha a série.",
    x     = "Data",
    y     = "Resíduos normalizados"
  ) +
  theme_classic(base_size = 12) +
  theme(plot.title = element_text(size = 10, colour = "grey30"),
        plot.title.position = "plot")')

receitas_qq$tendencia <- paste0(trecho_residuos_tendencia, "\n\n", trimws(trechos_diagnostico$qq_anova))

# As duas tabelas: a tendência, com o mês e a autocorrelação, e o resumo por mês.
receitas_tabela_teste$tendencia <- paste0('<<NUMEROS>>
', trecho_escrever_mudanca, '

# 2. A tendência, a mudança acumulada, o efeito do mês e a autocorrelação.
tendencia  <- <<RESULTADO>>$tendencia
periodo    <- <<RESULTADO>>$periodo
efeito_mes <- <<RESULTADO>>$mes
intervalo  <- function(um) paste(escrever(um$ic_inf, um$mudanca), "a", escrever(um$ic_sup, um$mudanca))
tabela <- tibble(
  Termo         = c("Tendência, por ano", paste0("Tendência, em ", com_virgula(periodo$anos, 1), " anos"),
                    "Mês do ano", "Autocorrelação"),
  Estimativa    = c(escrever(tendencia$mudanca), escrever(periodo$mudanca), "", com_virgula(<<RESULTADO>>$autocorrelacao$phi)),
  `<<ROTULO_IC>>` = c(intervalo(tendencia), intervalo(periodo), "", ""),
  `Estatística` = c(paste("t =", com_virgula(tendencia$t)), "", paste("F =", com_virgula(efeito_mes$f)), ""),
  GL            = c(com_virgula(tendencia$gl, 1), "", paste0(efeito_mes$gl, "; ", efeito_mes$gl_erro), ""),
  p             = c(texto_p(tendencia$p), "", texto_p(efeito_mes$p), "")
)

# 3. A tabela no tema escolhido.
tabela |>
  <<TEMA>> <<NOTA>>')

receitas_tabela_resumo$tendencia <- '<<NUMEROS>>
# Números grandes com o ponto dos milhares e sem casas; os outros, com as pedidas.
escrever <- function(x) {
  casas <- if (max(abs(x)) >= 1000) 0 else <<CASAS>>
  formatC(x, format = "f", digits = casas, big.mark = ".", decimal.mark = ",")
}

# 2. Cada mês do ano: em quantos anos foi medido, a média e a estimativa.
tabela <- <<RESULTADO>>$resumo |>
  transmute(`Mês`           = as.character(mes),
            Anos            = anos_medidos,
            `Média`         = escrever(media),
            Estimada        = escrever(estimada),
            `<<ROTULO_IC>>` = paste(escrever(ic_inf), "a", escrever(ic_sup)))

# 3. A tabela no tema escolhido.
tabela |>
  <<TEMA>> <<NOTA>>'


# Exibição no console ----------------------------------------------------------

#' @export
print.clara_tendencia <- function(x, ...) {
  nomes <- x$nomes
  cat("\nTendência no tempo:", nomes$rotulo_resposta, "\n")
  cat(format(x$periodo$inicio, "%m/%Y"), " a ", format(x$periodo$fim, "%m/%Y"), "; ", x$amostra$meses, " meses com dado",
      if (x$amostra$faltando > 0) paste0(", ", x$amostra$faltando, " sem dado"),
      if (!is.null(nomes$pontos)) paste0("; média de ", x$amostra$pontos, " pontos"), "\n", sep = "")
  if (x$amostra$excluidas > 0) cat(x$amostra$excluidas, "de", x$amostra$total, "linhas excluídas\n")

  cat("\n# A mudança por ano, ", if (nomes$mudanca == "porcentagem") "em %" else "na unidade da resposta",
      ", descontado o mês do ano\n", sep = "")
  print(x$tendencia)
  cat("\n# No período todo\n")
  print(x$periodo)
  cat("\n# O efeito do mês do ano\n")
  print(x$mes)
  cat("\n# Correlação entre coletas vizinhas: ", formatar_numero(x$autocorrelacao$phi, 2), "\n", sep = "")
  cat("Com ela e sem ela, para comparar (relate a primeira linha):\n")
  print(x$caminhos[1:7])
  if (!is.null(x$por_ponto)) {
    cat("\n# Cada ponto sozinho\n")
    print(x$por_ponto)
  }
  cat("\n# Resumo por mês do ano\n")
  print(x$resumo, n = 12)
  cat("\n# Pressupostos\n")
  print(x$pressupostos)

  cat("\nPartes do resultado: $tendencia $periodo $autocorrelacao $caminhos $mes $resumo $por_ponto $pressupostos",
      "$amostra $dados $linha $modelo\n")
  invisible(x)
}
