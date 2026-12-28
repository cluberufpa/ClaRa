# =============================================================================
#  ClaRa: modelar curvas
# =============================================================================
#
#  Tudo da pergunta "que curva descreve a relação?": a análise
#  (modelar_curva()), com a curva escrita na chamada, as receitas que as
#  funções para qualquer análise usam com ela e o relatório no console. A
#  figura é a de grafico_dispersao(), em clara_correlacao.R.
#
#  Seis curvas: potência, Von Bertalanffy, exponencial, logarítmica,
#  polinomial e logística. Uma curva nova acrescenta uma entrada em cada
#  lista de receitas deste arquivo, sem mudar a função.
# =============================================================================


# Modelar curvas ---------------------------------------------------------------
#
# Pergunta: que curva descreve a relação?
# modelar_curva() ajusta a curva escolhida e devolve os parâmetros dela, com
# o intervalo de confiança; grafico_dispersao() desenha a curva com os pontos.

# modelar_curva() --------------------------------------------------------------
#' Que curva descreve a relação?
#'
#' Ajusta uma curva com nome e com parâmetros que se interpretam, quando a relação entre duas medidas não é uma reta. A curva vai sempre escrita na chamada: a ClaRa não escolhe por você.
#'
#' - `curva = "potencia"`: y = a × x^b, a relação entre o peso e o comprimento dos peixes. O b diz como a forma muda com o tamanho; com `referencia = 3`, testa se o crescimento é isométrico (o peso acompanha o cubo do comprimento).
#' - `curva = "von_bertalanffy"`: L = Linf × (1 - exp(-k × (t - t0))), o comprimento em função da idade. Linf é o comprimento médio que os peixes teriam numa idade muito avançada; k, a rapidez com que se aproximam dele; t0, a idade em que a curva cruza o zero, um ajuste da curva e não uma idade de verdade.
#' - `curva = "exponencial"`: y = a × exp(b × x), o que cresce ou diminui sempre na mesma proporção, como uma população sem limite ou um resíduo que se degrada. O b é a taxa: com b positivo, a resposta dobra a cada ln(2) / b unidades do preditor; com b negativo, cai à metade.
#' - `curva = "logaritmica"`: y = a + b × ln(x), o que sobe depressa no começo e cada vez mais devagar, sem parar. Cada vez que o preditor dobra, a resposta muda em b × ln(2).
#' - `curva = "polinomial"`, com `grau = 2` ou `grau = 3`: y = a + b × x + c × x² (+ d × x³). Descreve a forma dentro da faixa medida, como uma dose com ponto ótimo, mas os coeficientes não têm significado biológico próprio. O teste diz se o termo de maior grau melhora a curva. Com grau 2, vem também o ponto de máximo ou de mínimo. Com dois preditores, use [modelar_superficie()]; com doses sorteadas e repetidas num experimento, [modelar_doses()], que testa a curva contra a variação entre as repetições.
#' - `curva = "logistica"`: y = assíntota / (1 + exp(-r × (x - ponto médio))), o crescimento em forma de S, que começa perto de zero e para na assíntota. No ponto médio, a resposta é a metade da assíntota e cresce mais depressa; r é a taxa. Não confunda com a regressão logística de [prever_ocorrencia()], em que a resposta é sim ou não.
#'
#' **Como cada uma é ajustada.** A potência é uma reta nos logaritmos, ln(y) = ln(a) + b × ln(x), porque os peixes grandes variam mais no peso do que os pequenos, na mesma proporção; o logaritmo iguala essa variação. A curva resultante estima a mediana da resposta; para a média, multiplique pelo fator de correção em `$ajuste`. A de Von Bertalanffy não vira reta: vai por mínimos quadrados não lineares (`nls()`), com o ponto de partida achado por tentativas de k. O intervalo de confiança vem do perfil de verossimilhança, que não precisa ser simétrico; se ele não fecha, usa-se o aproximado, e as frases avisam. A exponencial também é uma reta nos logaritmos, ln(y) = ln(a) + b × x, pela mesma razão da potência: o que cresce em proporção costuma variar em proporção. A logarítmica e a polinomial são ajustadas direto na unidade da resposta, com `lm()`; a logística, por `nls()`, como a de Von Bertalanffy.
#'
#' **Cada linha é uma observação independente.** Várias medidas do mesmo peixe ao longo do tempo deixam os intervalos estreitos demais; ajuste a curva num peixe de cada vez, ou use um modelo para medidas repetidas.
#'
#' **Quando a curva não se ajusta**, a mensagem diz o que os dados mostram: faltam idades mais velhas (os pontos ainda sobem quase em reta), faltam idades jovens, ou o comprimento diminui com a idade.
#'
#' @param dados a tabela, com uma linha por observação
#' @param resposta a coluna numérica que a curva descreve (peso, comprimento...)
#' @param preditor a coluna numérica do eixo x (comprimento, idade...)
#' @param curva "potencia", "von_bertalanffy", "exponencial", "logaritmica", "polinomial" ou "logistica"; obrigatória
#' @param grau só na polinomial, e obrigatório nela: 2 (uma dobra) ou 3 (duas dobras)
#' @param referencia só na potência: o valor de b para comparar, como 3 (crescimento isométrico, com peso e comprimento). Sem ele (NULL, o padrão), b é estimado e não se testa nada
#' @param rotulo_resposta como chamar a resposta nos gráficos e nos textos (ex.: "Peso (g)"); sem ele, vai o nome da coluna
#' @param rotulo_preditor como chamar o preditor nos gráficos e nos textos (ex.: "Comprimento (cm)"); sem ele, vai o nome da coluna
#' @param confianca nível de confiança dos intervalos (padrão 0.95); a significância dos testes é 1 - confianca
#' @param mostrar_codigo TRUE imprime o código R antes do resultado
#'
#' @return Devolve uma lista. Cada parte se abre com $:
#'
#' - `resultado$coeficientes`: os parâmetros da curva (como a e b, ou Linf, k e t0), com erro padrão e intervalo de confiança
#' - `resultado$teste`: na potência com `referencia`, a comparação de b com ela; na polinomial, o teste do termo de maior grau (t, graus de liberdade e p)
#' - `resultado$vertice`: só na polinomial de grau 2, o ponto de máximo ou de mínimo, com o intervalo de confiança aproximado (método delta) e se esse intervalo cai inteiro na faixa medida; só assim o vértice descreve os dados
#' - `resultado$ajuste`: n, R² e erro padrão dos resíduos. Na potência e na exponencial, os dois são da reta dos logaritmos, e vem também o fator de correção; na de Von Bertalanffy e na logística, o R² é um pseudo-R², a fração da variação que a curva explica
#' - `resultado$pressupostos`: os testes dos resíduos, com a leitura de cada um
#' - `resultado$extremos`: as observações com resíduo padronizado acima de 3, para conferir na planilha (vazia quando não há nenhuma)
#' - `resultado$faixa`: o menor e o maior valor de cada medida; fora dela, a curva é extrapolação
#' - `resultado$amostra`: observações no total, usadas e excluídas
#' - `resultado$dados`: as observações usadas, com `linha_da_base` (a posição de cada uma na tabela original)
#' - `resultado$modelo`: o modelo do R (lm ou nls), para quem quiser ir além
#'
#' @references
#' Froese, R. (2006). Cube law, condition factor and weight-length relationships: history, meta-analysis and recommendations. *Journal of Applied Ichthyology*, 22(4), 241-253.
#'
#' von Bertalanffy, L. (1938). A quantitative theory of organic growth (inquiries on growth laws. II). *Human Biology*, 10(2), 181-213.
#'
#' @examples
#' # Peso e comprimento do cangulo: o crescimento é isométrico?
#' peso <- carregar_dados("cangulo_crescimento") |>
#'   modelar_curva(resposta        = peso_medio_g,
#'                 preditor        = comprimento_cm,
#'                 curva           = "potencia",
#'                 referencia      = 3,
#'                 rotulo_resposta = "Peso (g)",
#'                 rotulo_preditor = "Comprimento (cm)")
#'
#' peso
#' peso |>
#'   grafico_dispersao()
#'
#' # Comprimento e idade: a curva de crescimento de Von Bertalanffy.
#' carregar_dados("snapper_hg") |>
#'   modelar_curva(resposta        = comprimento_cm,
#'                 preditor        = idade_anos,
#'                 curva           = "von_bertalanffy",
#'                 rotulo_resposta = "Comprimento (cm)",
#'                 rotulo_preditor = "Idade (anos)")
#'
#' # Uma parábola: o grau vai escrito.
#' carregar_dados("cangulo_crescimento") |>
#'   modelar_curva(resposta        = peso_medio_g,
#'                 preditor        = comprimento_cm,
#'                 curva           = "polinomial",
#'                 grau            = 2,
#'                 rotulo_resposta = "Peso (g)",
#'                 rotulo_preditor = "Comprimento (cm)")
#'
#' @concept Modelar curvas
#' @export
modelar_curva <- function(dados,
                          resposta,
                          preditor,
                          curva           = NULL,
                          grau            = NULL,
                          referencia      = NULL,
                          rotulo_resposta = NULL,
                          rotulo_preditor = NULL,
                          confianca       = 0.95,
                          mostrar_codigo  = FALSE) {

  # Guardamos o nome da tabela que o aluno usou (peixes, por exemplo).
  nome_dados <- nome_do_objeto(substitute(dados), padrao = "dados")

  # Guardamos os nomes das duas colunas, como o aluno as escreveu.
  coluna_resposta <- if (missing(resposta)) NULL else coluna_opcional(rlang::enquo(resposta))
  coluna_preditor <- if (missing(preditor)) NULL else coluna_opcional(rlang::enquo(preditor))
  if (is.null(coluna_resposta) || is.null(coluna_preditor)) {
    stop("modelar_curva() precisa da resposta e do preditor, como resposta = peso_g e ",
         "preditor = comprimento_cm.", call. = FALSE)
  }

  # A curva é sempre escrita; sem ela, dizemos quais existem.
  if (is.null(curva)) {
    stop("Escreva qual curva ajustar: curva = \"potencia\" (peso e comprimento), ",
         "\"von_bertalanffy\" (comprimento e idade), \"exponencial\", \"logaritmica\", ",
         "\"polinomial\" (com grau = 2 ou 3) ou \"logistica\" (crescimento em S).", call. = FALSE)
  }
  curva <- escolher_opcao(curva, names(receitas_curva), "curva")

  # Antes de calcular, conferimos se as colunas existem e servem para a curva.
  conferir_grau_curva(grau, curva)
  conferir_colunas_curva(dados, coluna_resposta, coluna_preditor, curva, grau)
  conferir_referencia_curva(referencia, curva)
  conferir_rotulo(rotulo_resposta, "rotulo_resposta")
  conferir_rotulo(rotulo_preditor, "rotulo_preditor")
  conferir_fracao(confianca, "confianca")
  conferir_sim_ou_nao(mostrar_codigo, "mostrar_codigo")

  # A receita da curva escolhida: o ajuste é de cada uma; o começo (as
  # observações) e o fim (os pressupostos) servem a todas.
  tem_teste   <- !is.null(referencia) || curva == "polinomial"
  tem_vertice <- curva == "polinomial" && grau == 2
  receita <- preencher_receita(receita_modelar_curva, list(
    AJUSTE      = receitas_curva[[curva]],
    TESTE       = paste(c(if (!is.null(referencia)) trecho_teste_referencia,
                          if (curva == "polinomial") trecho_teste_grau,
                          if (tem_vertice) trecho_vertice), collapse = ""),
    LISTA_TESTE = paste(c(if (tem_teste) "teste        = teste,",
                          if (tem_vertice) "vertice      = vertice,"), collapse = "\n  "),
    PADRONIZADO = padronizados_curva[[curva]]
  ))
  # Sem o teste, a linha dele na lista fica vazia e sai.
  receita <- gsub("\n *\n(  ajuste)", "\n\\1", receita)
  receita <- gsub("\n{3,}", "\n\n", receita)
  receita <- preencher_receita(receita, list(
    DADOS      = nome_dados,
    RESPOSTA   = coluna_resposta,
    PREDITOR   = coluna_preditor,
    REFERENCIA = referencia,
    TERMOS     = termos_polinomio(coluna_preditor, grau),
    PARAMETROS = paste0("\"", parametros_da_curva(curva, grau), "\"", collapse = ", "),
    MAIOR_TERMO = if (!is.null(grau)) letters[grau + 1],
    GRAU       = grau,
    GRAU_ABAIXO = if (!is.null(grau)) c("reta", "parábola")[grau - 1],
    CONFIANCA  = confianca,
    ALFA       = 1 - confianca
  ))

  # Rodamos a receita, mostrando o código antes, se o aluno pediu. Se o R não
  # acha a curva, a mensagem dele (em inglês) dá lugar à explicação do que os
  # dados mostram.
  resultado <- tryCatch(
    executar_receita(
      receita        = receita,
      objetos        = rlang::set_names(list(dados), nome_dados),
      pacotes        = "dplyr",
      mostrar_codigo = mostrar_codigo
    ),
    error = function(erro) {
      stop(explicar_curva_sem_ajuste(dados[[coluna_resposta]], dados[[coluna_preditor]],
                                     curva, conditionMessage(erro)), call. = FALSE)
    }
  )

  # Uma curva que o R achou, mas que não descreve crescimento, também para aqui.
  if (is.element(curva, c("von_bertalanffy", "logistica")) &&
      any(resultado$coeficientes$estimativa[1:2] <= 0)) {
    stop(explicar_curva_sem_ajuste(dados[[coluna_resposta]], dados[[coluna_preditor]],
                                   curva, "parâmetro negativo"), call. = FALSE)
  }

  # Anotamos no resultado o que foi analisado; as outras funções vão precisar.
  resultado$nomes <- list(
    dados           = nome_dados,
    resposta        = coluna_resposta,
    preditor        = coluna_preditor,
    rotulo_resposta = ou_entao(rotulo_resposta, coluna_resposta),
    rotulo_preditor = ou_entao(rotulo_preditor, coluna_preditor),
    confianca       = confianca,
    curva           = curva,
    grau            = grau,
    referencia      = referencia,
    analise         = paste0("curva_", curva)
  )

  # Damos ao resultado uma etiqueta, para o console saber como exibi-lo.
  structure(resultado, class = "clara_curva")
}


# Conferir antes de ajustar ----------------------------------------------------

# Confere se as duas colunas existem e servem para a curva escolhida.
conferir_colunas_curva <- function(dados, coluna_resposta, coluna_preditor, curva, grau = NULL) {
  colunas <- c(coluna_resposta, coluna_preditor)
  colunas_que_faltam <- setdiff(colunas, names(dados))
  if (length(colunas_que_faltam) > 0) {
    stop("Coluna não encontrada nos dados: ", toString(colunas_que_faltam), call. = FALSE)
  }
  y <- dados[[coluna_resposta]]
  x <- dados[[coluna_preditor]]
  problema <- dplyr::case_when(
    any(make.names(colunas) != colunas) ~
      "Use nomes de coluna sem espaços nem símbolos, como peso_g. Renomeie com rename().",
    coluna_resposta == coluna_preditor ~
      "A resposta e o preditor precisam ser colunas diferentes.",
    !is.numeric(y) ~
      "A resposta precisa ser numérica. Confira o tipo da coluna no preparo.",
    !is.numeric(x) ~
      "O preditor precisa ser numérico. Confira o tipo da coluna no preparo.",
    .default = "nenhum"
  )
  if (problema != "nenhum") stop(problema, call. = FALSE)

  # Daqui em diante, só as linhas completas.
  completas <- !is.na(x) & !is.na(y)
  y <- y[completas]
  x <- x[completas]

  # Cada curva pede um mínimo de valores diferentes do preditor: um a mais
  # que o número de parâmetros.
  minimo <- c(potencia = 3, von_bertalanffy = 4, exponencial = 3, logaritmica = 3,
              polinomial = ou_entao(grau, 2) + 2, logistica = 4)[[curva]]
  observacoes <- max(5, minimo + 1)
  # Quais colunas entram em logaritmo, e quantas linhas têm zero ou negativo.
  com_logaritmo <- switch(curva,
                          potencia    = c(coluna_resposta, coluna_preditor),
                          exponencial = coluna_resposta,
                          logaritmica = coluna_preditor,
                          character())
  sem_logaritmo <- sum((is.element(coluna_preditor, com_logaritmo) & x <= 0) |
                         (is.element(coluna_resposta, com_logaritmo) & y <= 0))
  problema <- dplyr::case_when(
    any(is.infinite(c(x, y))) ~
      "Há um valor infinito numa das colunas. Confira a conta que a criou, no preparo.",
    length(x) < observacoes ~
      paste0("A curva precisa de pelo menos ", observacoes, " observações com resposta e preditor."),
    dplyr::n_distinct(x) < minimo ~
      paste0("O preditor tem só ", dplyr::n_distinct(x), " valor(es) diferente(s); esta curva ",
             "precisa de pelo menos ", minimo, "."),
    dplyr::n_distinct(y) < 2 ~
      "A resposta tem um valor só; sem variação nela, não há curva para ajustar.",
    sem_logaritmo > 0 ~
      paste0("A ", nome_da_curva(curva), " usa o logaritmo, que não existe para zero nem para número ",
             "negativo: ", sem_logaritmo, " observação(ões) têm um valor assim em ",
             paste(com_logaritmo, collapse = " ou "), ". Confira na planilha; se for erro ou ",
             "valor abaixo da precisão do aparelho, deixe de fora no preparo, com filter()."),
    .default = "nenhum"
  )
  if (problema != "nenhum") stop(problema, call. = FALSE)
}

# O grau só existe na polinomial, onde é sempre escrito: 2 ou 3.
conferir_grau_curva <- function(grau, curva) {
  if (curva != "polinomial") {
    if (!is.null(grau)) {
      stop("Só a curva polinomial usa grau; tire o argumento ou escreva curva = \"polinomial\".",
           call. = FALSE)
    }
    return(invisible(NULL))
  }
  if (is.null(grau)) {
    stop("Escreva o grau da curva polinomial: grau = 2 (uma dobra) ou grau = 3 (duas dobras).",
         call. = FALSE)
  }
  if (!is.numeric(grau) || length(grau) != 1 || !is.element(grau, 2:3)) {
    stop("grau aceita só 2 ou 3. Com grau 1, a curva é uma reta, em relacionar_variaveis(); acima ",
         "de 3, ela segue o acaso da amostra, e não a relação.", call. = FALSE)
  }
}

# Os termos do polinômio na fórmula do lm(): x + I(x^2) + I(x^3).
termos_polinomio <- function(coluna, grau) {
  if (is.null(grau)) return(NULL)
  paste(c(coluna, paste0("I(", coluna, "^", 2:grau, ")")), collapse = " + ")
}

# O nome de cada curva no meio de uma frase.
nome_da_curva <- function(curva, grau = NULL) {
  nome <- c(potencia        = "curva de potência",
            von_bertalanffy = "curva de Von Bertalanffy",
            exponencial     = "curva exponencial",
            logaritmica     = "curva logarítmica",
            polinomial      = "curva polinomial",
            logistica       = "curva logística")[[curva]]
  if (is.null(grau)) nome else paste(nome, "de grau", grau)
}

# Os nomes dos parâmetros, na ordem em que o modelo os devolve.
parametros_da_curva <- function(curva, grau = NULL) {
  switch(curva,
         von_bertalanffy = c("Linf", "k", "t0"),
         logistica       = c("Assíntota", "r", "Ponto médio"),
         polinomial      = letters[seq_len(grau + 1)],
         c("a", "b"))
}

# As curvas ajustadas pela reta dos logaritmos da resposta, com o fator de
# correção para a média.
curvas_nos_logaritmos <- c("potencia", "exponencial")

# A referência só existe na potência, e é um número.
conferir_referencia_curva <- function(referencia, curva) {
  if (is.null(referencia)) return(invisible(NULL))
  if (curva != "potencia") {
    stop("Só a curva de potência usa referencia, para comparar o b com um valor, como 3.",
         call. = FALSE)
  }
  if (!is.numeric(referencia) || length(referencia) != 1 || !is.finite(referencia)) {
    stop("referencia aceita um número, como 3 (crescimento isométrico).", call. = FALSE)
  }
}

# Explica por que a curva não se ajustou, pelo que os dados mostram. Na de
# Von Bertalanffy, refaz as tentativas de k: o lugar do melhor k diz qual
# parte da curva falta nos dados.
explicar_curva_sem_ajuste <- function(y, x, curva, erro) {
  if (curva == "logistica") return(explicar_logistica_sem_ajuste(y, x))
  if (curva != "von_bertalanffy") {
    return(paste0("O R não conseguiu ajustar a curva. A mensagem dele: ", erro))
  }
  completas <- !is.na(x) & !is.na(y)
  y <- y[completas]
  x <- x[completas]
  tentativas <- exp(seq(log(0.01 / diff(range(x))), log(100 / diff(range(x))), length.out = 100))
  ajustes    <- lapply(tentativas, function(k) stats::lm(y ~ exp(-k * (x - min(x)))))
  somas      <- vapply(ajustes, stats::deviance, numeric(1))
  melhor     <- which.min(somas)
  diminui    <- stats::coef(ajustes[[melhor]])[[2]] > 0
  # Entre as tentativas vizinhas, procura o k exato: só assim se vê se os
  # pontos caem todos sobre a curva.
  vizinhas   <- log(tentativas[c(max(melhor - 1, 1), min(melhor + 1, 100))])
  menor_soma <- stats::optimize(function(log_k) {
    stats::deviance(stats::lm(y ~ exp(-exp(log_k) * (x - min(x)))))
  }, vizinhas, tol = 1e-10)$objective

  motivo <- dplyr::case_when(
    diminui ~
      paste("a resposta diminui quando o preditor aumenta, e esta curva só descreve",
            "crescimento. Confira se a resposta é o comprimento e o preditor, a idade."),
    menor_soma < 1e-10 * sum((y - mean(y))^2) ~
      paste("os pontos caem exatamente sobre uma curva, sem variação nenhuma. Confira se os",
            "comprimentos não foram calculados por uma fórmula, em vez de medidos."),
    melhor <= 5 ~
      paste("os pontos ainda sobem quase em linha reta, sem sinal de que o crescimento diminui.",
            "Sem peixes mais velhos, os dados não dizem qual é o Linf. Inclua idades maiores ou",
            "descreva só esta faixa com uma reta, em relacionar_variaveis()."),
    melhor >= 95 ~
      paste("na menor idade, o crescimento já tinha terminado. Sem peixes mais jovens, os dados",
            "não dizem com que rapidez (k) eles cresceram. Inclua idades menores."),
    .default =
      paste("os pontos não definem os três parâmetros (Linf, k e t0) ao mesmo tempo. Olhe a",
            "dispersão: faltam idades nas pontas, ou há valores muito fora do padrão?")
  )
  paste("A curva de Von Bertalanffy não se ajustou a estes dados:", motivo)
}

# Na logística, o lugar do melhor ponto médio, entre os experimentados, diz
# qual parte do S falta nos dados.
explicar_logistica_sem_ajuste <- function(y, x) {
  completas <- !is.na(x) & !is.na(y)
  y <- y[completas]
  x <- x[completas]
  amplitude <- diff(range(x))
  soma <- function(p) {
    forma <- 1 / (1 + exp(-exp(p[1]) * (x - p[2])))
    sum((y - forma * sum(y * forma) / sum(forma^2))^2)
  }
  tentativas <- expand.grid(log_r       = seq(log(0.5 / amplitude), log(100 / amplitude), length.out = 30),
                            ponto_medio = seq(min(x) - amplitude, max(x) + amplitude, length.out = 60))
  somas  <- apply(tentativas, 1, soma)
  melhor <- unlist(tentativas[which.min(somas), ])
  # A partir da melhor tentativa, chega mais perto: só assim se vê se os
  # pontos caem todos sobre a curva.
  ajuste <- stats::optim(melhor, soma, control = list(reltol = 1e-15, maxit = 2000,
                                                      parscale = c(1, amplitude)))

  motivo <- dplyr::case_when(
    stats::cov(x, y) < 0 ~
      paste("a resposta diminui quando o preditor aumenta, e esta curva só descreve",
            "crescimento. Confira se a resposta e o preditor não estão trocados."),
    ajuste$value < 1e-8 * sum((y - mean(y))^2) ~
      paste("os pontos caem exatamente sobre uma curva, sem variação nenhuma. Confira se os",
            "valores não foram calculados por uma fórmula, em vez de medidos."),
    melhor[2] >= max(x) ~
      paste("os pontos ainda sobem cada vez mais depressa, sem sinal de que o crescimento diminui.",
            "Sem valores maiores do preditor, os dados não dizem qual é a assíntota. Inclua-os ou",
            "descreva só esta faixa com curva = \"exponencial\"."),
    melhor[2] <= min(x) ~
      paste("no menor valor do preditor, o crescimento já estava diminuindo: falta o começo do S.",
            "Inclua valores menores ou, com comprimento e idade, use curva = \"von_bertalanffy\"."),
    .default =
      paste("os pontos não definem os três parâmetros (assíntota, r e ponto médio) ao mesmo tempo.",
            "Olhe a dispersão: faltam valores do preditor, ou há medidas muito fora do padrão?")
  )
  paste("A curva logística não se ajustou a estes dados:", motivo)
}


# A receita de modelar_curva() -------------------------------------------------
#
# O começo e o fim servem a todas as curvas; o ajuste (<<AJUSTE>>) é de cada
# uma e deixa prontos o modelo, os coeficientes e a tabela do ajuste.

receita_modelar_curva <- "
# 1. As observações da análise: só as linhas com resposta e preditor.
#    linha_da_base guarda a posição de cada observação na tabela original,
#    para achá-la de novo se ela merecer conferência.
dados_analise <- <<DADOS>> |>
  mutate(linha_da_base = row_number()) |>
  filter(!is.na(<<RESPOSTA>>), !is.na(<<PREDITOR>>))

# Quantas observações havia, quantas entraram e quantas ficaram de fora.
amostra <- tibble(
  total     = nrow(<<DADOS>>),
  usadas    = nrow(dados_analise),
  excluidas = total - usadas
)

# A faixa medida: fora dela, a curva é extrapolação.
faixa <- tibble(
  medida = c(\"<<PREDITOR>>\", \"<<RESPOSTA>>\"),
  minimo = c(min(dados_analise$<<PREDITOR>>), min(dados_analise$<<RESPOSTA>>)),
  maximo = c(max(dados_analise$<<PREDITOR>>), max(dados_analise$<<RESPOSTA>>))
)

<<AJUSTE>>

<<TESTE>>

# 5. Pressupostos: resíduos com distribuição normal (Shapiro-Wilk, que aceita
#    até 5000 observações) e com variância constante ao longo da curva
#    (Breusch-Pagan: os resíduos ao quadrado mudam com o valor ajustado?).
#    A independência vem do delineamento.
residuos    <- as.numeric(residuals(modelo))
ajustados   <- as.numeric(fitted(modelo))
p_normal    <- NA
w_normal    <- NA
if (length(residuos) <= 5000) {
  normalidade <- shapiro.test(residuos)
  w_normal    <- unname(normalidade$statistic)
  p_normal    <- normalidade$p.value
}
quadrados     <- residuos^2 / mean(residuos^2)
qui_quadrado  <- sum((fitted(lm(quadrados ~ ajustados)) - 1)^2) / 2

pressupostos <- tibble(
  pressuposto = c(\"Normalidade dos resíduos\", \"Variância constante dos resíduos\"),
  teste       = c(\"Shapiro-Wilk\", \"Breusch-Pagan\"),
  estatistica = c(w_normal, qui_quadrado),
  p           = c(p_normal, pchisq(qui_quadrado, df = 1, lower.tail = FALSE)),
  leitura     = case_when(
    is.na(p)      ~ \"não testado: mais de 5000 observações\",
    p >= <<ALFA>> ~ \"sem evidência contra o pressuposto\",
    .default      = \"pressuposto rejeitado\"
  )
)

# 6. Extremos: observações com resíduo padronizado acima de 3. São sinais
#    para conferir na planilha, nunca ordens para apagar linhas.
extremos <- dados_analise |>
  mutate(residuo_padronizado = as.numeric(<<PADRONIZADO>>)) |>
  filter(abs(residuo_padronizado) > 3) |>
  select(linha_da_base, <<PREDITOR>>, <<RESPOSTA>>, residuo_padronizado)

# 7. Tudo junto, numa lista com partes nomeadas.
list(
  coeficientes = coeficientes,
  <<LISTA_TESTE>>
  ajuste       = ajuste,
  pressupostos = pressupostos,
  extremos     = extremos,
  faixa        = faixa,
  amostra      = amostra,
  dados        = dados_analise,
  modelo       = modelo
)"

# O ajuste de cada curva. Uma curva nova entra aqui.
receitas_curva <- list()

# Os parâmetros e o ajuste das curvas que viram reta no logaritmo da resposta.
trecho_parametros_logaritmos <- "
# 3. Os parâmetros, com o intervalo de confiança. O intercepto da reta é
#    ln(a); exp() devolve o a, com os limites dele.
da_reta <- coef(summary(modelo))
limites <- confint(modelo, level = <<CONFIANCA>>)

coeficientes <- tibble(
  parametro  = c(\"a\", \"b\"),
  estimativa = c(exp(da_reta[1, 1]), da_reta[2, 1]),
  ep         = c(exp(da_reta[1, 1]) * da_reta[1, 2], da_reta[2, 2]),
  ic_inf     = c(exp(limites[1, 1]), limites[2, 1]),
  ic_sup     = c(exp(limites[1, 2]), limites[2, 2])
)

# 4. O ajuste, medido na reta dos logaritmos: R² e erro padrão dos resíduos. A
#    curva estima a mediana da resposta; multiplicada pelo fator de correção,
#    exp(s² / 2), estima a média.
ajuste <- tibble(
  n              = nrow(dados_analise),
  r2             = summary(modelo)$r.squared,
  erro_padrao    = summary(modelo)$sigma,
  gl_residuos    = df.residual(modelo),
  fator_correcao = exp(erro_padrao^2 / 2)
)"

# Os parâmetros e o ajuste das curvas do nls().
trecho_parametros_nls <- "
da_curva <- coef(summary(modelo))
limites  <- try(suppressMessages(confint(modelo, level = <<CONFIANCA>>)), silent = TRUE)
perfil   <- is.numeric(limites) && !anyNA(limites)
if (!perfil) {
  margem  <- qt(1 - <<ALFA>> / 2, df.residual(modelo)) * da_curva[, 2]
  limites <- cbind(da_curva[, 1] - margem, da_curva[, 1] + margem)
}

coeficientes <- tibble(
  parametro  = c(<<PARAMETROS>>),
  estimativa = unname(da_curva[, 1]),
  ep         = unname(da_curva[, 2]),
  ic_inf     = unname(limites[, 1]),
  ic_sup     = unname(limites[, 2]),
  ic_por     = if_else(perfil, \"perfil\", \"aproximado\")
)

# 4. O ajuste: o pseudo-R² é a fração da variação da resposta que a curva
#    explica; o erro padrão dos resíduos é o tamanho típico do erro dela, na
#    unidade da resposta.
variacao_total <- sum((dados_analise$<<RESPOSTA>> - mean(dados_analise$<<RESPOSTA>>))^2)
ajuste <- tibble(
  n           = nrow(dados_analise),
  r2          = 1 - deviance(modelo) / variacao_total,
  erro_padrao = sigma(modelo),
  gl_residuos = df.residual(modelo)
)"

# O ajuste das curvas que o lm() faz na unidade da resposta.
trecho_ajuste_lm <- "
# 4. O ajuste: o R² é a fração da variação da resposta que a curva explica; o
#    erro padrão dos resíduos é o tamanho típico do erro dela, na unidade da
#    resposta.
ajuste <- tibble(
  n           = nrow(dados_analise),
  r2          = summary(modelo)$r.squared,
  erro_padrao = summary(modelo)$sigma,
  gl_residuos = df.residual(modelo)
)"

receitas_curva$potencia <- "
# 2. A curva y = a × x^b vira uma reta nos logaritmos: ln(y) = ln(a) + b × ln(x).
#    No logaritmo, os peixes grandes e os pequenos variam na mesma medida.
modelo <- lm(log(<<RESPOSTA>>) ~ log(<<PREDITOR>>), data = dados_analise)
" |>
  paste0(trecho_parametros_logaritmos)

receitas_curva$von_bertalanffy <- "
# 2. O ponto de partida. A curva é L = linf × (1 - exp(-k × (t - t0))). Com um
#    k fixo, ela vira uma reta em exp(-k × t): experimentamos 100 valores de k
#    e começamos pelo que deixa a menor soma dos resíduos ao quadrado.
idade_menor <- min(dados_analise$<<PREDITOR>>)
amplitude   <- max(dados_analise$<<PREDITOR>>) - idade_menor
reta_com_k  <- function(k) {
  lm(<<RESPOSTA>> ~ exp(-k * (<<PREDITOR>> - idade_menor)), data = dados_analise)
}
tentativas <- exp(seq(log(0.01 / amplitude), log(100 / amplitude), length.out = 100))
somas      <- sapply(tentativas, function(k) deviance(reta_com_k(k)))
k_inicial  <- tentativas[which.min(somas)]
da_reta    <- unname(coef(reta_com_k(k_inicial)))
inicio     <- list(
  linf = da_reta[1],
  k    = k_inicial,
  t0   = idade_menor + log(-da_reta[2] / da_reta[1]) / k_inicial
)

# 3. A curva, por mínimos quadrados não lineares, e os parâmetros dela. O
#    intervalo de confiança vem do perfil de verossimilhança, que pode ser
#    mais largo de um lado; se ele não fecha, usamos o aproximado (± t × EP).
modelo <- nls(<<RESPOSTA>> ~ linf * (1 - exp(-k * (<<PREDITOR>> - t0))),
              data = dados_analise, start = inicio)
" |>
  paste0(trecho_parametros_nls)

receitas_curva$exponencial <- "
# 2. A curva y = a × exp(b × x) vira uma reta no logaritmo da resposta:
#    ln(y) = ln(a) + b × x. O que cresce em proporção costuma variar em
#    proporção, e o logaritmo iguala essa variação.
modelo <- lm(log(<<RESPOSTA>>) ~ <<PREDITOR>>, data = dados_analise)
" |>
  paste0(trecho_parametros_logaritmos)

receitas_curva$logaritmica <- "
# 2. A curva y = a + b × ln(x) é uma reta em ln(x), na unidade da resposta.
modelo <- lm(<<RESPOSTA>> ~ log(<<PREDITOR>>), data = dados_analise)

# 3. Os parâmetros, com o intervalo de confiança. O a é a resposta em x = 1.
da_reta <- coef(summary(modelo))
limites <- confint(modelo, level = <<CONFIANCA>>)

coeficientes <- tibble(
  parametro  = c(\"a\", \"b\"),
  estimativa = unname(da_reta[, 1]),
  ep         = unname(da_reta[, 2]),
  ic_inf     = unname(limites[, 1]),
  ic_sup     = unname(limites[, 2])
)
" |>
  paste0(trecho_ajuste_lm)

receitas_curva$polinomial <- "
# 2. A curva de grau <<GRAU>>: o preditor e as potências dele, por mínimos
#    quadrados. I() diz ao R que o ^ é a conta, e não um símbolo da fórmula.
modelo <- lm(<<RESPOSTA>> ~ <<TERMOS>>, data = dados_analise)

# 3. Os parâmetros, com o intervalo de confiança, do termo constante ao de
#    maior grau.
da_curva <- coef(summary(modelo))
limites  <- confint(modelo, level = <<CONFIANCA>>)

coeficientes <- tibble(
  parametro  = c(<<PARAMETROS>>),
  estimativa = unname(da_curva[, 1]),
  ep         = unname(da_curva[, 2]),
  ic_inf     = unname(limites[, 1]),
  ic_sup     = unname(limites[, 2])
)
" |>
  paste0(trecho_ajuste_lm)

receitas_curva$logistica <- "
# 2. O ponto de partida. A curva é y = assintota / (1 + exp(-r × (x - ponto_medio))).
#    Com r e o ponto médio fixos, a melhor assíntota sai de uma conta direta:
#    experimentamos 1800 pares deles e começamos pelo que deixa a menor soma
#    dos resíduos ao quadrado.
x_menor    <- min(dados_analise$<<PREDITOR>>)
x_maior    <- max(dados_analise$<<PREDITOR>>)
amplitude  <- x_maior - x_menor
tentativas <- expand.grid(
  r           = exp(seq(log(0.5 / amplitude), log(100 / amplitude), length.out = 30)),
  ponto_medio = seq(x_menor - amplitude, x_maior + amplitude, length.out = 60)
)
forma_do_s <- function(r, ponto_medio) {
  1 / (1 + exp(-r * (dados_analise$<<PREDITOR>> - ponto_medio)))
}
melhor_assintota <- function(forma) sum(dados_analise$<<RESPOSTA>> * forma) / sum(forma^2)
somas <- mapply(function(r, ponto_medio) {
  forma <- forma_do_s(r, ponto_medio)
  sum((dados_analise$<<RESPOSTA>> - melhor_assintota(forma) * forma)^2)
}, tentativas$r, tentativas$ponto_medio)
melhor <- tentativas[which.min(somas), ]
inicio <- list(
  assintota   = melhor_assintota(forma_do_s(melhor$r, melhor$ponto_medio)),
  r           = melhor$r,
  ponto_medio = melhor$ponto_medio
)

# 3. A curva, por mínimos quadrados não lineares, e os parâmetros dela. O
#    intervalo de confiança vem do perfil de verossimilhança, que pode ser
#    mais largo de um lado; se ele não fecha, usamos o aproximado (± t × EP).
modelo <- nls(<<RESPOSTA>> ~ assintota / (1 + exp(-r * (<<PREDITOR>> - ponto_medio))),
              data = dados_analise, start = inicio)
" |>
  paste0(trecho_parametros_nls)

# O teste da polinomial: o termo de maior grau melhora a curva?
trecho_teste_grau <- "
# O teste: o termo de grau <<GRAU>> melhora a curva? Sem ele, ela seria uma
# <<GRAU_ABAIXO>>.
teste <- coeficientes |>
  filter(parametro == \"<<MAIOR_TERMO>>\") |>
  transmute(
    parametro,
    estimativa,
    t  = estimativa / ep,
    gl = ajuste$gl_residuos,
    p  = 2 * pt(abs(t), gl, lower.tail = FALSE)
  )"

# O ponto de máximo ou de mínimo da parábola.
trecho_vertice <- "

# O vértice da parábola: onde ela para de subir ou de descer. O intervalo é
# aproximado (método delta: quanto o vértice muda quando b e c mudam). Só
# descreve os dados se o intervalo inteiro cai na faixa medida (na_faixa).
b_c        <- coef(modelo)[2:3]
derivadas  <- c(-1 / (2 * b_c[2]), b_c[1] / (2 * b_c[2]^2))
ep_vertice <- sqrt(sum(derivadas * (vcov(modelo)[2:3, 2:3] %*% derivadas)))
margem     <- qt(1 - <<ALFA>> / 2, df.residual(modelo)) * ep_vertice
vertice <- tibble(
  tipo     = if_else(b_c[2] < 0, \"máximo\", \"mínimo\"),
  preditor = unname(-b_c[1] / (2 * b_c[2])),
  resposta = unname(coef(modelo)[1] - b_c[1]^2 / (4 * b_c[2])),
  ep       = ep_vertice,
  ic_inf   = preditor - margem,
  ic_sup   = preditor + margem,
  na_faixa = ic_inf > faixa$minimo[1] & ic_sup < faixa$maximo[1]
)"

# O teste de b contra a referência: entra só quando o aluno a escreve.
trecho_teste_referencia <- "
# O teste: b difere de <<REFERENCIA>>? É o t da inclinação, medido a partir de
# <<REFERENCIA>>, e não de zero.
teste <- coeficientes |>
  filter(parametro == \"b\") |>
  transmute(
    parametro,
    estimativa,
    referencia = <<REFERENCIA>>,
    diferenca  = estimativa - referencia,
    t          = diferenca / ep,
    gl         = ajuste$gl_residuos,
    p          = 2 * pt(abs(t), gl, lower.tail = FALSE)
  )"

# O resíduo padronizado: no lm(), o R leva em conta a posição de cada ponto; no
# nls(), é o resíduo dividido pelo erro padrão dos resíduos.
padronizados_curva <- list(
  potencia        = "rstandard(modelo)",
  von_bertalanffy = "residuals(modelo) / sigma(modelo)",
  exponencial     = "rstandard(modelo)",
  logaritmica     = "rstandard(modelo)",
  polinomial      = "rstandard(modelo)",
  logistica       = "residuals(modelo) / sigma(modelo)"
)


# A curva em grafico_dispersao() -----------------------------------------------
#
# A curva numa grade de 200 valores do preditor, com os limites do intervalo de
# confiança, e a equação escrita no canto. Uma entrada por curva.

trechos_curva_grafico <- list()

trechos_curva_grafico$potencia <- "
# A curva numa grade de 200 valores do preditor, do menor ao maior observado. O
# modelo é a reta dos logaritmos; exp() devolve a curva e os limites dela.
grade <- tibble(<<VARIAVEL_X>> = seq(min(pontos$<<VARIAVEL_X>>), max(pontos$<<VARIAVEL_X>>),
                                     length.out = 200))
linha_da_curva <- bind_cols(grade, exp(as_tibble(predict(<<RESULTADO>>$modelo,
                                                         newdata  = grade,
                                                         interval = \"confidence\",
                                                         level    = <<CONFIANCA>>))))"

trechos_curva_grafico$von_bertalanffy <- "
# A curva numa grade de 200 valores do preditor, do menor ao maior observado. Os
# limites vêm do método delta: quanto a curva muda quando cada parâmetro muda
# um pouco (as derivadas), pesado pela incerteza dos três (vcov).
linf <- <<RESULTADO>>$coeficientes$estimativa[1]
k    <- <<RESULTADO>>$coeficientes$estimativa[2]
t0   <- <<RESULTADO>>$coeficientes$estimativa[3]
valores_x <- seq(min(pontos$<<VARIAVEL_X>>), max(pontos$<<VARIAVEL_X>>), length.out = 200)
queda     <- exp(-k * (valores_x - t0))
derivadas <- cbind(1 - queda, linf * (valores_x - t0) * queda, -linf * k * queda)
ep_curva  <- sqrt(rowSums(tcrossprod(derivadas, vcov(<<RESULTADO>>$modelo)) * derivadas))
margem    <- qt(1 - (1 - <<CONFIANCA>>) / 2, <<RESULTADO>>$ajuste$gl_residuos) * ep_curva
linha_da_curva <- tibble(<<VARIAVEL_X>> = valores_x,
                         fit = linf * (1 - queda),
                         lwr = fit - margem,
                         upr = fit + margem)"

# A exponencial também é uma reta dos logaritmos: o mesmo trecho serve.
trechos_curva_grafico$exponencial <- trechos_curva_grafico$potencia

trechos_curva_grafico$logaritmica <- "
# A curva numa grade de 200 valores do preditor, do menor ao maior observado,
# com os limites do intervalo de confiança.
grade <- tibble(<<VARIAVEL_X>> = seq(min(pontos$<<VARIAVEL_X>>), max(pontos$<<VARIAVEL_X>>),
                                     length.out = 200))
linha_da_curva <- bind_cols(grade, as_tibble(predict(<<RESULTADO>>$modelo,
                                                     newdata  = grade,
                                                     interval = \"confidence\",
                                                     level    = <<CONFIANCA>>)))"
trechos_curva_grafico$polinomial <- trechos_curva_grafico$logaritmica

trechos_curva_grafico$logistica <- "
# A curva numa grade de 200 valores do preditor, do menor ao maior observado. Os
# limites vêm do método delta: quanto a curva muda quando cada parâmetro muda
# um pouco (as derivadas), pesado pela incerteza dos três (vcov).
assintota   <- <<RESULTADO>>$coeficientes$estimativa[1]
taxa_r      <- <<RESULTADO>>$coeficientes$estimativa[2]
ponto_medio <- <<RESULTADO>>$coeficientes$estimativa[3]
valores_x   <- seq(min(pontos$<<VARIAVEL_X>>), max(pontos$<<VARIAVEL_X>>), length.out = 200)
forma       <- 1 / (1 + exp(-taxa_r * (valores_x - ponto_medio)))
derivadas   <- cbind(forma,
                     assintota * (valores_x - ponto_medio) * forma * (1 - forma),
                     -assintota * taxa_r * forma * (1 - forma))
ep_curva <- sqrt(rowSums(tcrossprod(derivadas, vcov(<<RESULTADO>>$modelo)) * derivadas))
margem   <- qt(1 - (1 - <<CONFIANCA>>) / 2, <<RESULTADO>>$ajuste$gl_residuos) * ep_curva
linha_da_curva <- tibble(<<VARIAVEL_X>> = valores_x,
                         fit = assintota * forma,
                         lwr = fit - margem,
                         upr = fit + margem)"

# Dois jeitos de escrever números na figura e nas frases.
trecho_numeros_curva <- "
com_virgula <- function(x, casas = 2) {
  formatC(x, format = \"f\", digits = casas, decimal.mark = \",\")
}
com_4_algarismos <- function(x) {
  sub(\",$\", \"\", formatC(x, format = \"fg\", digits = 4, flag = \"#\", decimal.mark = \",\"))
}"

equacoes_curva_grafico <- list(
  potencia = "
# A equação e o R² (da reta dos logaritmos), escritos com vírgula decimal.
<<NUMEROS_CURVA>>
parametros  <- <<RESULTADO>>$coeficientes$estimativa
texto_curva <- paste0(\"y = \", com_4_algarismos(parametros[1]), \" × x^\",
                      com_virgula(parametros[2], 3), \"\\n\",
                      \"R² (ln) = \", com_virgula(<<RESULTADO>>$ajuste$r2, 3),
                      \"; n = \", nrow(pontos))",
  von_bertalanffy = "
# A equação e o pseudo-R², escritos com vírgula decimal.
<<NUMEROS_CURVA>>
texto_curva <- paste0(\"y = \", com_virgula(linf, <<CASAS>>), \" × [1 - exp(-\", com_4_algarismos(k),
                      \" × (x \", if_else(t0 < 0, \"+ \", \"- \"), com_virgula(abs(t0), <<CASAS>>), \"))]\\n\",
                      \"pseudo-R² = \", com_virgula(<<RESULTADO>>$ajuste$r2, 3),
                      \"; n = \", nrow(pontos))",
  exponencial = "
# A equação e o R² (da reta dos logaritmos), escritos com vírgula decimal.
<<NUMEROS_CURVA>>
parametros  <- <<RESULTADO>>$coeficientes$estimativa
texto_curva <- paste0(\"y = \", com_4_algarismos(parametros[1]), \" × exp(\",
                      com_4_algarismos(parametros[2]), \" × x)\\n\",
                      \"R² (ln) = \", com_virgula(<<RESULTADO>>$ajuste$r2, 3),
                      \"; n = \", nrow(pontos))",
  logaritmica = "
# A equação e o R², escritos com vírgula decimal.
<<NUMEROS_CURVA>>
parametros  <- <<RESULTADO>>$coeficientes$estimativa
texto_curva <- paste0(\"y = \", com_virgula(parametros[1], <<CASAS>>),
                      if_else(parametros[2] < 0, \" - \", \" + \"),
                      com_virgula(abs(parametros[2]), <<CASAS>>), \" × ln(x)\\n\",
                      \"R² = \", com_virgula(<<RESULTADO>>$ajuste$r2, 3),
                      \"; n = \", nrow(pontos))",
  polinomial = "
# A equação e o R², escritos com vírgula decimal. Cada termo leva o seu sinal.
<<NUMEROS_CURVA>>
parametros  <- <<RESULTADO>>$coeficientes$estimativa
termos      <- paste0(if_else(parametros[-1] < 0, \" - \", \" + \"),
                      com_4_algarismos(abs(parametros[-1])),
                      c(\"x\", \"x²\", \"x³\")[seq_along(parametros[-1])])
texto_curva <- paste0(\"y = \", com_4_algarismos(parametros[1]), paste(termos, collapse = \"\"), \"\\n\",
                      \"R² = \", com_virgula(<<RESULTADO>>$ajuste$r2, 3),
                      \"; n = \", nrow(pontos))",
  logistica = "
# A equação e o pseudo-R², escritos com vírgula decimal.
<<NUMEROS_CURVA>>
texto_curva <- paste0(\"y = \", com_virgula(assintota, <<CASAS>>), \" / [1 + exp(-\", com_4_algarismos(taxa_r),
                      \" × (x \", if_else(ponto_medio < 0, \"+ \", \"- \"), com_virgula(abs(ponto_medio), <<CASAS>>), \"))]\\n\",
                      \"pseudo-R² = \", com_virgula(<<RESULTADO>>$ajuste$r2, 3),
                      \"; n = \", nrow(pontos))"
)

# As camadas da curva.
trechos_curva_grafico$faixa <- "  geom_ribbon(data = linha_da_curva, aes(y = fit, ymin = lwr, ymax = upr),
              fill = \"#62B6B7\", alpha = 0.35)"
trechos_curva_grafico$linha <- "  geom_line(data = linha_da_curva, aes(y = fit), colour = \"#0F3B5F\", linewidth = 1)"
trechos_curva_grafico$texto <- "  annotate(
    \"text\", label = texto_curva,
    x = <<LADO_DO_TEXTO>>(pontos$<<VARIAVEL_X>>), y = Inf,
    hjust = <<ALINHAR_TEXTO>>, vjust = 1.2, lineheight = 1.1,
    size = <<TAMANHO_COEFICIENTE>>, colour = \"#0F3B5F\"<<FAMILIA_TEXTO>>
  )"


# As receitas das curvas para qualquer análise ---------------------------------
#
# medir_efeito() não tem receita aqui: os parâmetros da curva, com o intervalo
# de confiança, já dizem o tamanho do que se mediu (escolher_receita() explica).

# Os marcadores que as funções para qualquer análise passam às receitas das
# curvas; vazio para as outras análises.
marcadores_curva <- function(resultado) {
  if (!inherits(resultado, "clara_curva")) return(list())
  referencia <- resultado$nomes$referencia
  list(
    QUATRO_ALGARISMOS = trecho_4_algarismos,
    REFERENCIA       = referencia,
    REFERENCIA_TEXTO = if (!is.null(referencia)) gsub(".", ",", format(referencia), fixed = TRUE),
    GRAU             = resultado$nomes$grau,
    GRAU_ABAIXO      = if (!is.null(resultado$nomes$grau)) c("reta", "parábola")[resultado$nomes$grau - 1],
    ESCALA_AJUSTADOS = if (is.element(resultado$nomes$curva, curvas_nos_logaritmos))
      "Valores ajustados (logaritmo da resposta)" else "Valores ajustados (pela curva)"
  )
}

# As frases: o começo e o fim servem a todas as curvas; o meio é de cada uma.
receita_textos_curva <- "
# 1. Números com vírgula decimal (casas fixas ou quatro algarismos, para os
#    muito pequenos), e o p como se escreve em texto científico.
<<NUMEROS_CURVA>>
texto_p <- function(p) {
  case_when(p < 0.001 ~ \"*p* < 0,001\",
            .default  = paste(\"*p* =\", com_virgula(p, 3)))
}

# 2. As peças do resultado que as frases usam.
alfa         <- <<ALFA>>
amostra      <- <<RESULTADO>>$amostra
ajuste       <- <<RESULTADO>>$ajuste
coeficientes <- <<RESULTADO>>$coeficientes
faixa        <- <<RESULTADO>>$faixa
pressupostos <- <<RESULTADO>>$pressupostos
extremos     <- <<RESULTADO>>$extremos

# 3. A amostra: quantas observações entraram, quantas ficaram de fora e a
#    faixa do preditor em que a curva vale.
texto_amostra <- paste0(
  case_when(
    amostra$excluidas == 0 ~
      paste0(\"O conjunto final de dados reuniu \", amostra$usadas, \" observações\"),
    .default =
      paste0(\"De \", amostra$total, \" observações, \",
             if_else(amostra$excluidas == 1, \"1 foi excluída\",
                     paste(amostra$excluidas, \"foram excluídas\")),
             \" por falta de uma das medidas; o conjunto final reuniu \", amostra$usadas,
             \" observações\")
  ),
  \" com <<ROTULO_RESPOSTA>> e <<ROTULO_PREDITOR>>, com o preditor de \", com_virgula(faixa$minimo[1], <<CASAS>>),
  \" a \", com_virgula(faixa$maximo[1], <<CASAS>>), \".\"
)

# 4. A curva: os parâmetros, a equação e o ajuste.
<<DA_CURVA>>

# 5. Pressupostos: o que cada teste mostrou, sem transformar p alto em prova.
frases <- pressupostos |>
  mutate(frase = case_when(
    is.na(p) ~ paste0(pressuposto, \": não testada, porque o Shapiro-Wilk aceita até 5000 observações.\"),
    .default = paste0(pressuposto, \", pelo \", teste, \" (estatística = \", com_virgula(estatistica, 3),
                      \"; \", texto_p(p), \"): \",
                      if_else(p >= alfa, \"sem evidência contra o pressuposto.\",
                              \"o teste rejeitou o pressuposto.\"))
  ))
texto_pressupostos <- paste(
  paste(frases$frase, collapse = \" \"),
  \"Esses testes não comprovam os pressupostos; os gráficos dos resíduos e o delineamento\",
  \"completam a avaliação.\"
)

# 6. Extremos: quantas observações merecem conferência, e em que linhas (as dez
#    primeiras, quando são muitas).
linhas <- paste(head(extremos$linha_da_base, 10), collapse = \", \")
texto_extremos <- case_when(
  nrow(extremos) == 0 ~ \"Nenhuma observação teve resíduo padronizado acima de 3.\",
  nrow(extremos) == 1 ~
    paste0(\"Uma observação (linha \", linhas, \" da base) teve resíduo padronizado acima de 3; ela \",
           \"merece conferência na planilha, sem exclusão automática.\"),
  .default =
    paste0(nrow(extremos), \" observações (linhas \", linhas,
           if_else(nrow(extremos) > 10, \" e outras\", \"\"), \" da base) tiveram resíduo padronizado \",
           \"acima de 3; elas merecem conferência na planilha, sem exclusão automática.\")
)

# 7. Alerta: o que pede cuidado antes de concluir. A primeira situação que se
#    aplica é a que vai ao texto.
p_normal    <- pressupostos$p[1]
p_variancia <- pressupostos$p[2]
<<ALERTA>>

# 8. Síntese, nota da tabela e legenda da figura.
<<FECHO>>

# 9. Todas as frases, numa lista com partes nomeadas.
list(
  amostra        = texto_amostra,
  teste          = texto_teste,
  equacao        = texto_equacao,
  ajuste         = texto_ajuste,
  pressupostos   = texto_pressupostos,
  extremos       = texto_extremos,
  alerta         = texto_alerta,
  sintese        = texto_sintese,
  nota_tabela    = texto_nota_tabela,
  legenda_figura = texto_legenda_figura
) |>
  lapply(as.character)"

# A potência sem e com a referência: o que muda é a frase do teste, a da
# síntese e a nota da tabela.
texto_teste_potencia <- list(
  sem_referencia = "
texto_teste <- paste0(\"Na curva de potência, o expoente *b* foi \", b_com_ic, \".\")
conclusao   <- paste0(\"*b* foi \", b_com_ic)",
  com_referencia = "
teste  <- <<RESULTADO>>$teste
difere <- teste$p < alfa
numeros <- paste0(\"*t*(\", teste$gl, \") = \", com_virgula(teste$t), \"; \", texto_p(teste$p))
<<LEITURA>>
texto_teste <- paste0(
  \"Na curva de potência, o expoente *b* foi \", b_com_ic, \", \",
  case_when(!difere            ~ \"sem evidência de diferença em relação a\",
            teste$t > 0        ~ \"maior que\",
            .default           = \"menor que\"),
  \" <<REFERENCIA_TEXTO>> (\", numeros, \")\", leitura, \".\"
)
conclusao <- paste0(\"*b* foi \", b_com_ic,
                    case_when(!difere     ~ \", sem evidência de diferença em relação a <<REFERENCIA_TEXTO>>\",
                              teste$t > 0 ~ \", maior que <<REFERENCIA_TEXTO>>\",
                              .default    = \", menor que <<REFERENCIA_TEXTO>>\"),
                    \" (\", texto_p(teste$p), \")\", nome_do_crescimento)"
)

# Só com referência 3 a leitura fala em isometria (peso e comprimento).
leitura_da_referencia <- list(
  isometria = "
# Com peso e comprimento, b = 3 é o crescimento isométrico: a forma do corpo não
# muda com o tamanho.
nome_do_crescimento <- case_when(
  !difere     ~ \", compatível com crescimento isométrico\",
  teste$t > 0 ~ \", crescimento alométrico positivo\",
  .default    = \", crescimento alométrico negativo\"
)
leitura <- case_when(
  !difere     ~ \", resultado compatível com crescimento isométrico\",
  teste$t > 0 ~ \": crescimento alométrico positivo, em que <<ROTULO_RESPOSTA>> aumenta mais do que o cubo de <<ROTULO_PREDITOR>>\",
  .default    = \": crescimento alométrico negativo, em que <<ROTULO_RESPOSTA>> aumenta menos do que o cubo de <<ROTULO_PREDITOR>>\"
)",
  outra = "
nome_do_crescimento <- \"\"
leitura             <- \"\""
)

receitas_textos$curva_potencia <- function(resultado) {
  referencia <- resultado$nomes$referencia
  leitura    <- leitura_da_referencia[[if (isTRUE(referencia == 3)) "isometria" else "outra"]]
  preencher_receita(receita_textos_curva, list(
    DA_CURVA = "
a <- coeficientes$estimativa[1]
b <- coeficientes[2, ]
b_com_ic <- paste0(com_virgula(b$estimativa, 3), \" (IC <<NIVEL>>%: \", com_virgula(b$ic_inf, 3),
                   \" a \", com_virgula(b$ic_sup, 3), \")\")
<<TESTE_DA_POTENCIA>>
texto_equacao <- paste0(
  \"A curva ajustada foi <<ROTULO_RESPOSTA>> = \", com_4_algarismos(a), \" × <<ROTULO_PREDITOR>>^\",
  com_virgula(b$estimativa, 3), \".\"
)
texto_ajuste <- paste0(
  \"Na reta dos logaritmos, em que a curva foi ajustada, o modelo explicou \",
  com_virgula(100 * ajuste$r2, 1), \"% da variação (R² = \", com_virgula(ajuste$r2, 3), \"). \",
  \"A curva estima a mediana de <<ROTULO_RESPOSTA>>; para estimar a média, multiplica-se pelo \",
  \"fator de correção \", com_virgula(ajuste$fator_correcao, 3), \".\"
)",
    TESTE_DA_POTENCIA = texto_teste_potencia[[if (is.null(referencia)) "sem_referencia" else "com_referencia"]],
    LEITURA = leitura,
    ALERTA = "
texto_alerta <- case_when(
  faixa$maximo[1] / faixa$minimo[1] < 2 ~
    paste(\"O maior valor de <<ROTULO_PREDITOR>> não chega ao dobro do menor. Numa faixa estreita, o\",
          \"*b* muda muito de uma amostra para outra; inclua indivíduos pequenos e grandes antes\",
          \"de comparar com outros estudos.\"),
  p_variancia < alfa ~
    paste(\"Mesmo nos logaritmos, a variância dos resíduos mudou ao longo da curva (Breusch-Pagan).\",
          \"O intervalo e o *p* podem ficar otimistas. No gráfico dos resíduos, confira os menores\",
          \"indivíduos, em que o arredondamento da balança pesa mais, e se há grupos misturados,\",
          \"como sexos ou estações do ano.\"),
  p_normal < alfa & amostra$usadas >= 30 ~
    paste(\"Os resíduos se afastaram da normalidade, mas com 30 ou mais observações a estimativa de\",
          \"*b* é pouco sensível a esse desvio. Confira no gráfico Q-Q se não há valores extremos.\"),
  p_normal < alfa ~
    paste(\"Os resíduos se afastaram da normalidade, e a amostra é pequena. Avalie o tamanho do\",
          \"desvio no gráfico Q-Q.\"),
  .default =
    paste(\"Os testes não detectaram desvios, mas o R² alto é comum nesta curva e não prova que ela\",
          \"serve: confira se o gráfico dos resíduos não mostra uma curvatura. O *b* vale para a\",
          \"faixa medida.\")
)",
    FECHO = "
texto_sintese <- paste0(
  \"Em \", amostra$usadas, \" observações, a curva de potência descreveu <<ROTULO_RESPOSTA>> em função \",
  \"de <<ROTULO_PREDITOR>>: \", conclusao, \".\"
)
texto_nota_tabela <- paste0(
  \"Curva y = a × x^b, ajustada pela reta dos logaritmos naturais. EP: erro padrão; IC: intervalo \",
  \"de confiança de <<NIVEL>><<NOTA_DO_TESTE>>\"
)
texto_legenda_figura <- paste0(
  \"Relação entre <<ROTULO_PREDITOR>> e <<ROTULO_RESPOSTA>>. Os pontos representam as observações; a \",
  \"linha, a curva de potência ajustada pela reta dos logaritmos; a faixa sombreada, o intervalo de \",
  \"confiança de <<NIVEL>>% da curva (R² = \", com_virgula(ajuste$r2, 3), \" nos logaritmos; *n* = \",
  amostra$usadas, \").\"
)",
    NOTA_DO_TESTE = if (is.null(referencia)) "%." else
      "%. O t e o p testam se b difere de <<REFERENCIA_TEXTO>>.",
    NUMEROS_CURVA = trecho_numeros_curva
  ))
}

# Os alertas dos resíduos nas curvas ajustadas na unidade da resposta.
trecho_alerta_dos_residuos <- "p_variancia < alfa ~
    paste(\"A variância dos resíduos mudou ao longo da curva (Breusch-Pagan). Os parâmetros continuam\",
          \"úteis, mas os intervalos são aproximados; confira o funil no gráfico dos resíduos.\"),
  p_normal < alfa & amostra$usadas >= 30 ~
    paste(\"Os resíduos se afastaram da normalidade, mas com 30 ou mais observações a curva é pouco\",
          \"sensível a esse desvio. Confira no gráfico Q-Q se não há valores extremos.\"),
  p_normal < alfa ~
    paste(\"Os resíduos se afastaram da normalidade, e a amostra é pequena. Avalie o tamanho do\",
          \"desvio no gráfico Q-Q.\"),"

receitas_textos$curva_von_bertalanffy <- preencher_receita(receita_textos_curva, list(
  DA_CURVA = "
linf <- coeficientes[1, ]
k    <- coeficientes[2, ]
t0   <- coeficientes[3, ]
ic_linf <- paste0(\"IC <<NIVEL>>%: \", com_virgula(linf$ic_inf, <<CASAS>>), \" a \", com_virgula(linf$ic_sup, <<CASAS>>))
ic_k    <- paste0(\"IC <<NIVEL>>%: \", com_4_algarismos(k$ic_inf), \" a \", com_4_algarismos(k$ic_sup))
ic_t0   <- paste0(\"IC <<NIVEL>>%: \", com_virgula(t0$ic_inf, <<CASAS>>), \" a \", com_virgula(t0$ic_sup, <<CASAS>>))
texto_teste <- paste0(
  \"Pela curva de Von Bertalanffy, o comprimento assintótico (Linf) foi \",
  com_virgula(linf$estimativa, <<CASAS>>), \" (\", ic_linf, \"), o coeficiente de crescimento (*k*) foi \",
  com_4_algarismos(k$estimativa), \" (\", ic_k, \") e a idade teórica no comprimento zero (*t*0) foi \",
  com_virgula(t0$estimativa, <<CASAS>>), \" (\", ic_t0, \").\"
)
texto_equacao <- paste0(
  \"A curva ajustada foi <<ROTULO_RESPOSTA>> = \", com_virgula(linf$estimativa, <<CASAS>>), \" × [1 - exp(-\",
  com_4_algarismos(k$estimativa), \" × (<<ROTULO_PREDITOR>> \", if_else(t0$estimativa < 0, \"+ \", \"- \"),
  com_virgula(abs(t0$estimativa), <<CASAS>>), \"))].\"
)
texto_ajuste <- paste0(
  \"A curva explicou \", com_virgula(100 * ajuste$r2, 1), \"% da variação de <<ROTULO_RESPOSTA>> (pseudo-R² = \",
  com_virgula(ajuste$r2, 3), \"), com erro padrão dos resíduos de \", com_virgula(ajuste$erro_padrao, <<CASAS>>),
  \", na unidade da medida.\"
)",
  ALERTA = "
maior_medido <- faixa$maximo[2]
amplitude    <- faixa$maximo[1] - faixa$minimo[1]
texto_alerta <- case_when(
  linf$ic_sup > 1.5 * maior_medido ~
    paste0(\"O Linf pode passar muito do maior valor medido (\", com_virgula(maior_medido, <<CASAS>>),
           \"): faltam indivíduos perto do tamanho máximo, e o Linf e o *k* saem de uma \",
           \"extrapolação. Não os compare com os de outros estudos sem essa ressalva.\"),
  any(coeficientes$ic_por == \"aproximado\") ~
    paste(\"O intervalo de confiança mais exato (de perfil) não fechou para todos os parâmetros, sinal\",
          \"de que os dados os definem mal; os intervalos são aproximados.\"),
  t0$ic_sup - t0$ic_inf > 0.1 * amplitude ~
    paste0(\"O *t*0 ficou muito incerto (\", ic_t0, \"): a menor idade da amostra é \",
           com_virgula(faixa$minimo[1], <<CASAS>>), \", e o começo da curva é extrapolação. Faltam \",
           \"indivíduos jovens, e a incerteza do *t*0 passa também para o *k*.\"),
  <<ALERTA_DOS_RESIDUOS>>
  .default =
    paste(\"Os testes não detectaram desvios, mas o gráfico dos resíduos continua necessário. A curva\",
          \"descreve o crescimento médio da amostra, e não o de cada indivíduo.\")
)",
  FECHO = "
texto_sintese <- paste0(
  \"Em \", amostra$usadas, \" observações, a curva de Von Bertalanffy estimou Linf = \",
  com_virgula(linf$estimativa, <<CASAS>>), \" (\", ic_linf, \") e *k* = \", com_4_algarismos(k$estimativa),
  \" (\", ic_k, \"). A curva vale para a faixa medida de <<ROTULO_PREDITOR>>, de \",
  com_virgula(faixa$minimo[1], <<CASAS>>), \" a \", com_virgula(faixa$maximo[1], <<CASAS>>), \".\"
)
texto_nota_tabela <- paste0(
  \"Curva L = Linf × [1 - exp(-k × (t - t0))], por mínimos quadrados não lineares. Linf: comprimento \",
  \"assintótico; k: coeficiente de crescimento; t0: idade teórica no comprimento zero. EP: erro \",
  \"padrão; IC: intervalo de confiança de <<NIVEL>>%, \",
  if_else(all(coeficientes$ic_por == \"perfil\"), \"pelo perfil de verossimilhança\", \"aproximado\"), \".\"
)
texto_legenda_figura <- paste0(
  \"Relação entre <<ROTULO_PREDITOR>> e <<ROTULO_RESPOSTA>>. Os pontos representam as observações; a \",
  \"linha, a curva de Von Bertalanffy; a faixa sombreada, o intervalo de confiança de <<NIVEL>>% da \",
  \"curva (pseudo-R² = \", com_virgula(ajuste$r2, 3), \"; *n* = \", amostra$usadas, \").\"
)",
  ALERTA_DOS_RESIDUOS = trecho_alerta_dos_residuos,
  NUMEROS_CURVA       = trecho_numeros_curva
))

# A exponencial: a taxa b, lida como a mudança em proporção a cada unidade do
# preditor e como o tempo de dobrar ou de cair à metade.
receitas_textos$curva_exponencial <- preencher_receita(receita_textos_curva, list(
  DA_CURVA = "
a <- coeficientes$estimativa[1]
b <- coeficientes[2, ]
sobe     <- b$estimativa > 0
com_zero <- b$ic_inf <= 0 & b$ic_sup >= 0
b_com_ic <- paste0(com_4_algarismos(b$estimativa), \" (IC <<NIVEL>>%: \", com_4_algarismos(b$ic_inf),
                   \" a \", com_4_algarismos(b$ic_sup), \")\")
# Quanto a resposta muda, em %, a cada unidade do preditor; e quantas unidades
# ela leva para dobrar (b positivo) ou para cair à metade (b negativo).
mudanca  <- 100 * (exp(b$estimativa) - 1)
dobro    <- log(2) / abs(b$estimativa)
dobro_ic <- sort(log(2) / abs(c(b$ic_inf, b$ic_sup)))
texto_teste <- paste0(
  \"Na curva exponencial, a taxa *b* foi \", b_com_ic,
  if_else(com_zero,
          \", e o intervalo inclui o zero: os dados não mostram se <<ROTULO_RESPOSTA>> cresce ou diminui.\",
          paste0(\": a cada unidade a mais de <<ROTULO_PREDITOR>>, <<ROTULO_RESPOSTA>> \",
                 if_else(sobe, \"aumenta \", \"diminui \"), com_4_algarismos(abs(mudanca)), \"%. Nesse ritmo, \",
                 if_else(sobe, \"dobra\", \"cai à metade\"), \" a cada \", com_4_algarismos(dobro),
                 \" unidades do preditor (IC <<NIVEL>>%: \", com_4_algarismos(dobro_ic[1]), \" a \",
                 com_4_algarismos(dobro_ic[2]), \").\"))
)
texto_equacao <- paste0(
  \"A curva ajustada foi <<ROTULO_RESPOSTA>> = \", com_4_algarismos(a), \" × exp(\",
  com_4_algarismos(b$estimativa), \" × <<ROTULO_PREDITOR>>).\"
)
texto_ajuste <- paste0(
  \"Na reta dos logaritmos, em que a curva foi ajustada, o modelo explicou \",
  com_virgula(100 * ajuste$r2, 1), \"% da variação (R² = \", com_virgula(ajuste$r2, 3), \"). \",
  \"A curva estima a mediana de <<ROTULO_RESPOSTA>>; para estimar a média, multiplica-se pelo \",
  \"fator de correção \", com_virgula(ajuste$fator_correcao, 3), \".\"
)",
  ALERTA = "
texto_alerta <- case_when(
  com_zero ~
    paste(\"O intervalo da taxa *b* inclui o zero: com estes dados, uma curva exponencial não descreve\",
          \"a relação melhor do que um valor constante.\"),
  p_variancia < alfa ~
    paste(\"Mesmo no logaritmo, a variância dos resíduos mudou ao longo da curva (Breusch-Pagan): a\",
          \"variação pode não ser proporcional à resposta. Os intervalos são aproximados; confira o\",
          \"funil no gráfico dos resíduos.\"),
  p_normal < alfa & amostra$usadas >= 30 ~
    paste(\"Os resíduos se afastaram da normalidade, mas com 30 ou mais observações a curva é pouco\",
          \"sensível a esse desvio. Confira no gráfico Q-Q se não há valores extremos.\"),
  p_normal < alfa ~
    paste(\"Os resíduos se afastaram da normalidade, e a amostra é pequena. Avalie o tamanho do\",
          \"desvio no gráfico Q-Q.\"),
  .default =
    paste(\"Os testes não detectaram desvios, mas confira o gráfico dos resíduos: uma curvatura nele diz\",
          \"que a proporção não é constante. Nada cresce em exponencial para sempre: a curva vale só\",
          \"para a faixa medida.\")
)",
  FECHO = "
texto_sintese <- paste0(
  \"Em \", amostra$usadas, \" observações, a curva exponencial descreveu <<ROTULO_RESPOSTA>> em função de \",
  \"<<ROTULO_PREDITOR>>, com taxa *b* = \", b_com_ic, \".\"
)
texto_nota_tabela <- paste0(
  \"Curva y = a × exp(b × x), ajustada pela reta do logaritmo natural da resposta. a: resposta em x = 0; \",
  \"b: taxa por unidade do preditor. EP: erro padrão; IC: intervalo de confiança de <<NIVEL>>%.\"
)
texto_legenda_figura <- paste0(
  \"Relação entre <<ROTULO_PREDITOR>> e <<ROTULO_RESPOSTA>>. Os pontos representam as observações; a \",
  \"linha, a curva exponencial ajustada pela reta dos logaritmos; a faixa sombreada, o intervalo de \",
  \"confiança de <<NIVEL>>% da curva (R² = \", com_virgula(ajuste$r2, 3), \" no logaritmo; *n* = \",
  amostra$usadas, \").\"
)",
  NUMEROS_CURVA = trecho_numeros_curva
))

# A logarítmica: o b, lido como a mudança da resposta quando o preditor dobra.
receitas_textos$curva_logaritmica <- preencher_receita(receita_textos_curva, list(
  DA_CURVA = "
a <- coeficientes[1, ]
b <- coeficientes[2, ]
com_zero <- b$ic_inf <= 0 & b$ic_sup >= 0
b_com_ic <- paste0(com_virgula(b$estimativa, <<CASAS>>), \" (IC <<NIVEL>>%: \", com_virgula(b$ic_inf, <<CASAS>>),
                   \" a \", com_virgula(b$ic_sup, <<CASAS>>), \")\")
# Quando x dobra, ln(x) aumenta ln(2): a resposta muda em b × ln(2).
dobro    <- abs(b$estimativa) * log(2)
dobro_ic <- sort(abs(c(b$ic_inf, b$ic_sup)) * log(2))
texto_teste <- paste0(
  \"Na curva logarítmica, o coeficiente *b* foi \", b_com_ic,
  if_else(com_zero,
          \", e o intervalo inclui o zero: os dados não mostram se <<ROTULO_RESPOSTA>> aumenta ou diminui.\",
          paste0(\": cada vez que <<ROTULO_PREDITOR>> dobra, <<ROTULO_RESPOSTA>> \",
                 if_else(b$estimativa > 0, \"aumenta \", \"diminui \"), com_virgula(dobro, <<CASAS>>),
                 \" (IC <<NIVEL>>%: \", com_virgula(dobro_ic[1], <<CASAS>>), \" a \",
                 com_virgula(dobro_ic[2], <<CASAS>>), \").\"))
)
texto_equacao <- paste0(
  \"A curva ajustada foi <<ROTULO_RESPOSTA>> = \", com_virgula(a$estimativa, <<CASAS>>),
  if_else(b$estimativa < 0, \" - \", \" + \"), com_virgula(abs(b$estimativa), <<CASAS>>),
  \" × ln(<<ROTULO_PREDITOR>>).\"
)
texto_ajuste <- paste0(
  \"A curva explicou \", com_virgula(100 * ajuste$r2, 1), \"% da variação de <<ROTULO_RESPOSTA>> (R² = \",
  com_virgula(ajuste$r2, 3), \"), com erro padrão dos resíduos de \", com_virgula(ajuste$erro_padrao, <<CASAS>>),
  \", na unidade da medida.\"
)",
  ALERTA = "
texto_alerta <- case_when(
  com_zero ~
    paste(\"O intervalo do *b* inclui o zero: com estes dados, a curva não descreve a relação melhor do\",
          \"que um valor constante.\"),
  <<ALERTA_DOS_RESIDUOS>>
  .default =
    paste(\"Os testes não detectaram desvios, mas o gráfico dos resíduos continua necessário. A curva\",
          \"logarítmica muda cada vez mais devagar, mas nunca para: ela não tem um valor máximo, e\",
          \"por isso não estima o tamanho final de um peixe.\")
)",
  FECHO = "
texto_sintese <- paste0(
  \"Em \", amostra$usadas, \" observações, a curva logarítmica descreveu <<ROTULO_RESPOSTA>> em função de \",
  \"<<ROTULO_PREDITOR>>, com *b* = \", b_com_ic, \".\"
)
texto_nota_tabela <- paste0(
  \"Curva y = a + b × ln(x), com o logaritmo natural, por mínimos quadrados. a: resposta em x = 1; b × ln(2): \",
  \"mudança da resposta quando x dobra. EP: erro padrão; IC: intervalo de confiança de <<NIVEL>>%.\"
)
texto_legenda_figura <- paste0(
  \"Relação entre <<ROTULO_PREDITOR>> e <<ROTULO_RESPOSTA>>. Os pontos representam as observações; a \",
  \"linha, a curva logarítmica; a faixa sombreada, o intervalo de confiança de <<NIVEL>>% da curva (R² = \",
  com_virgula(ajuste$r2, 3), \"; *n* = \", amostra$usadas, \").\"
)",
  ALERTA_DOS_RESIDUOS = trecho_alerta_dos_residuos,
  NUMEROS_CURVA       = trecho_numeros_curva
))

# A polinomial: o teste do termo de maior grau e, na parábola, o vértice.
texto_vertice_da_parabola <- "
# O vértice só entra no texto quando o intervalo dele cai na faixa medida.
vertice       <- <<RESULTADO>>$vertice
texto_vertice <- if_else(vertice$na_faixa, paste0(
  \" A curva tem um \", vertice$tipo, \" em <<ROTULO_PREDITOR>> = \", com_4_algarismos(vertice$preditor),
  \" (IC <<NIVEL>>%, aproximado: \", com_4_algarismos(vertice$ic_inf), \" a \", com_4_algarismos(vertice$ic_sup),
  \"), onde <<ROTULO_RESPOSTA>> estimado é \", com_4_algarismos(vertice$resposta), \".\"), \"\")"

receitas_textos$curva_polinomial <- function(resultado) {
  preencher_receita(receita_textos_curva, list(
    DA_CURVA = "
teste   <- <<RESULTADO>>$teste
melhora <- teste$p < alfa
<<VERTICE>>
texto_teste <- paste0(
  \"Na curva polinomial de grau <<GRAU>>, o termo de maior grau \",
  if_else(melhora, \"melhorou o ajuste em relação a uma <<GRAU_ABAIXO>>\",
          \"não mostrou melhora em relação a uma <<GRAU_ABAIXO>>\"),
  \" (*t*(\", teste$gl, \") = \", com_virgula(teste$t), \"; \", texto_p(teste$p), \").\", texto_vertice
)
parametros <- coeficientes$estimativa
termos <- paste0(if_else(parametros[-1] < 0, \" - \", \" + \"), com_4_algarismos(abs(parametros[-1])),
                 \" × \", c(\"x\", \"x²\", \"x³\")[seq_along(parametros[-1])])
texto_equacao <- paste0(
  \"A curva ajustada foi y = \", com_4_algarismos(parametros[1]), paste(termos, collapse = \"\"),
  \", em que y é <<ROTULO_RESPOSTA>> e x é <<ROTULO_PREDITOR>>.\"
)
texto_ajuste <- paste0(
  \"A curva explicou \", com_virgula(100 * ajuste$r2, 1), \"% da variação de <<ROTULO_RESPOSTA>> (R² = \",
  com_virgula(ajuste$r2, 3), \"), com erro padrão dos resíduos de \", com_virgula(ajuste$erro_padrao, <<CASAS>>),
  \", na unidade da medida.\"
)",
    VERTICE = if (is.null(resultado$vertice)) "texto_vertice <- \"\"" else texto_vertice_da_parabola,
    ALERTA = "
texto_alerta <- case_when(
  !melhora ~
    paste(\"O termo de maior grau não mostrou melhora: a curva mais simples, uma <<GRAU_ABAIXO>>, descreve\",
          \"estes dados quase tão bem e é mais fácil de explicar.\"),
  <<ALERTA_DOS_RESIDUOS>>
  .default =
    paste(\"Os testes não detectaram desvios, mas o gráfico dos resíduos continua necessário. Os\",
          \"coeficientes de um polinômio não têm significado biológico próprio, e a curva pode subir ou\",
          \"descer muito logo depois da faixa medida: não a use fora dela.\")
)",
    FECHO = "
texto_sintese <- paste0(
  \"Em \", amostra$usadas, \" observações, a curva polinomial de grau <<GRAU>> descreveu <<ROTULO_RESPOSTA>> em \",
  \"função de <<ROTULO_PREDITOR>> (R² = \", com_virgula(ajuste$r2, 3), \"). O termo de maior grau \",
  if_else(melhora, \"melhorou\", \"não melhorou\"), \" o ajuste (\", texto_p(teste$p), \").\", texto_vertice
)
texto_nota_tabela <- paste0(
  \"Curva \", if_else(teste$parametro == \"c\", \"y = a + b × x + c × x²\", \"y = a + b × x + c × x² + d × x³\"),
  \", por mínimos quadrados. EP: erro padrão; IC: intervalo de confiança de <<NIVEL>>%. O t e o p testam se o \",
  \"termo de maior grau melhora a curva.\"
)
texto_legenda_figura <- paste0(
  \"Relação entre <<ROTULO_PREDITOR>> e <<ROTULO_RESPOSTA>>. Os pontos representam as observações; a \",
  \"linha, a curva polinomial de grau <<GRAU>>; a faixa sombreada, o intervalo de confiança de <<NIVEL>>% da \",
  \"curva (R² = \", com_virgula(ajuste$r2, 3), \"; *n* = \", amostra$usadas, \").\"
)",
    ALERTA_DOS_RESIDUOS = trecho_alerta_dos_residuos,
    NUMEROS_CURVA       = trecho_numeros_curva
  ))
}

# A logística: a assíntota, o ponto médio e a taxa.
receitas_textos$curva_logistica <- preencher_receita(receita_textos_curva, list(
  DA_CURVA = "
assintota   <- coeficientes[1, ]
taxa_r      <- coeficientes[2, ]
ponto_medio <- coeficientes[3, ]
ic_assintota <- paste0(\"IC <<NIVEL>>%: \", com_virgula(assintota$ic_inf, <<CASAS>>), \" a \",
                       com_virgula(assintota$ic_sup, <<CASAS>>))
ic_taxa      <- paste0(\"IC <<NIVEL>>%: \", com_4_algarismos(taxa_r$ic_inf), \" a \", com_4_algarismos(taxa_r$ic_sup))
ic_ponto     <- paste0(\"IC <<NIVEL>>%: \", com_virgula(ponto_medio$ic_inf, <<CASAS>>), \" a \",
                       com_virgula(ponto_medio$ic_sup, <<CASAS>>))
texto_teste <- paste0(
  \"Pela curva logística, a assíntota foi \", com_virgula(assintota$estimativa, <<CASAS>>), \" (\", ic_assintota,
  \"), a taxa *r* foi \", com_4_algarismos(taxa_r$estimativa), \" (\", ic_taxa, \") e o ponto médio foi \",
  com_virgula(ponto_medio$estimativa, <<CASAS>>), \" (\", ic_ponto, \"). No ponto médio, <<ROTULO_RESPOSTA>> é a \",
  \"metade da assíntota e cresce mais depressa.\"
)
texto_equacao <- paste0(
  \"A curva ajustada foi <<ROTULO_RESPOSTA>> = \", com_virgula(assintota$estimativa, <<CASAS>>), \" / [1 + exp(-\",
  com_4_algarismos(taxa_r$estimativa), \" × (<<ROTULO_PREDITOR>> \",
  if_else(ponto_medio$estimativa < 0, \"+ \", \"- \"), com_virgula(abs(ponto_medio$estimativa), <<CASAS>>), \"))].\"
)
texto_ajuste <- paste0(
  \"A curva explicou \", com_virgula(100 * ajuste$r2, 1), \"% da variação de <<ROTULO_RESPOSTA>> (pseudo-R² = \",
  com_virgula(ajuste$r2, 3), \"), com erro padrão dos resíduos de \", com_virgula(ajuste$erro_padrao, <<CASAS>>),
  \", na unidade da medida.\"
)",
  ALERTA = "
maior_medido <- faixa$maximo[2]
texto_alerta <- case_when(
  assintota$ic_sup > 1.5 * maior_medido ~
    paste0(\"A assíntota pode passar muito do maior valor medido (\", com_virgula(maior_medido, <<CASAS>>),
           \"): faltam observações perto do fim do crescimento, e ela sai de uma extrapolação.\"),
  any(coeficientes$ic_por == \"aproximado\") ~
    paste(\"O intervalo de confiança mais exato (de perfil) não fechou para todos os parâmetros, sinal\",
          \"de que os dados os definem mal; os intervalos são aproximados.\"),
  ponto_medio$estimativa < faixa$minimo[1] | ponto_medio$estimativa > faixa$maximo[1] ~
    paste(\"O ponto médio ficou fora da faixa medida: os dados só mostram uma parte do S, e a outra é\",
          \"extrapolação. Inclua o que falta ou compare com outra curva.\"),
  <<ALERTA_DOS_RESIDUOS>>
  .default =
    paste(\"Os testes não detectaram desvios, mas o gráfico dos resíduos continua necessário. A curva\",
          \"supõe que a resposta começa perto de zero; se ela começa num valor maior, os resíduos do\",
          \"começo se afastam.\")
)
texto_alerta <- paste(texto_alerta, \"Se o mesmo indivíduo foi medido várias vezes, as observações não são\",
                      \"independentes, e os intervalos ficam estreitos demais.\")",
  FECHO = "
texto_sintese <- paste0(
  \"Em \", amostra$usadas, \" observações, a curva logística estimou a assíntota de <<ROTULO_RESPOSTA>> em \",
  com_virgula(assintota$estimativa, <<CASAS>>), \" (\", ic_assintota, \") e o ponto médio em <<ROTULO_PREDITOR>> = \",
  com_virgula(ponto_medio$estimativa, <<CASAS>>), \" (\", ic_ponto, \"). A curva vale para a faixa medida, de \",
  com_virgula(faixa$minimo[1], <<CASAS>>), \" a \", com_virgula(faixa$maximo[1], <<CASAS>>), \".\"
)
texto_nota_tabela <- paste0(
  \"Curva y = assíntota / [1 + exp(-r × (x - ponto médio))], por mínimos quadrados não lineares. Assíntota: \",
  \"valor em que o crescimento para; r: taxa; ponto médio: x em que y é a metade da assíntota. EP: erro \",
  \"padrão; IC: intervalo de confiança de <<NIVEL>>%, \",
  if_else(all(coeficientes$ic_por == \"perfil\"), \"pelo perfil de verossimilhança\", \"aproximado\"), \".\"
)
texto_legenda_figura <- paste0(
  \"Relação entre <<ROTULO_PREDITOR>> e <<ROTULO_RESPOSTA>>. Os pontos representam as observações; a \",
  \"linha, a curva logística; a faixa sombreada, o intervalo de confiança de <<NIVEL>>% da \",
  \"curva (pseudo-R² = \", com_virgula(ajuste$r2, 3), \"; *n* = \", amostra$usadas, \").\"
)",
  ALERTA_DOS_RESIDUOS = trecho_alerta_dos_residuos,
  NUMEROS_CURVA       = trecho_numeros_curva
))

# Os diagnósticos: os resíduos do modelo ajustado (na potência, os da reta dos
# logaritmos), com o mesmo desenho da regressão.
trechos_diagnostico$preparo_curva <- "
# Resíduos e valores ajustados do modelo, ao lado de cada observação.
diagnostico <- <<RESULTADO>>$dados |>
  mutate(
    ajustado    = as.numeric(fitted(<<RESULTADO>>$modelo)),
    residuo     = as.numeric(residuals(<<RESULTADO>>$modelo)),
    padronizado = as.numeric(<<PADRONIZADO>>)
  )"

trechos_diagnostico$residuos_curva <- "
# Resíduos contra os ajustados: a linha laranja acompanha os pontos.
ggplot(diagnostico, aes(x = ajustado, y = residuo)) +
  geom_hline(yintercept = 0, linetype = \"dashed\", colour = \"grey40\") +
  geom_point(size = 2.2, alpha = 0.7, colour = \"#2E7D8F\") +
  geom_smooth(method = \"loess\", formula = y ~ x, se = FALSE, colour = \"#E76F51\") +
  labs(
    title = paste(\"Pontos espalhados em torno do zero, sem curva e sem funil:\",
                  \"a curva ajustada serve e a variância é constante.\",
                  sep = \"\\n\"),
    x     = \"<<ESCALA_AJUSTADOS>>\",
    y     = \"Resíduos\"
  ) +
  theme_classic(base_size = 12) +
  theme(plot.title = element_text(size = 10, colour = \"grey30\"),
        plot.title.position = \"plot\")"

for (curva in names(receitas_curva)) {
  preparo <- preencher_receita(trechos_diagnostico$preparo_curva, list(
    PADRONIZADO = gsub("modelo", "<<RESULTADO>>$modelo", padronizados_curva[[curva]], fixed = TRUE)))
  receitas_residuos[[paste0("curva_", curva)]] <-
    paste(trimws(c(preparo, trechos_diagnostico$residuos_curva)), collapse = "\n\n")
  receitas_qq[[paste0("curva_", curva)]] <-
    paste(trimws(c(preparo, trechos_diagnostico$qq_anova)), collapse = "\n\n")
}
rm(curva, preparo)

# As receitas de exibir_teste(): a tabela dos parâmetros. Na potência com
# referência, o t e o p ficam na linha de b.
trecho_4_algarismos <- "com_4_algarismos <- function(x) {
  sub(\",$\", \"\", formatC(x, format = \"fg\", digits = 4, flag = \"#\", decimal.mark = \",\"))
}"

receitas_tabela_teste$curva_potencia <- function(resultado) {
  colunas_do_teste <- if (is.null(resultado$teste)) "" else ",
            `t (b = <<REFERENCIA_TEXTO>>)`   = com_virgula(c(NA, <<RESULTADO>>$teste$t)),
            p             = texto_p(c(NA, <<RESULTADO>>$teste$p))"
  sub("<<COLUNAS_DO_TESTE>>", colunas_do_teste, "<<NUMEROS>>
<<QUATRO_ALGARISMOS>>

# 2. A tabela dos parâmetros: a (quatro algarismos, porque é muito pequeno) e
#    b (três casas), com o erro padrão e o intervalo de confiança.
tabela <- <<RESULTADO>>$coeficientes |>
  transmute(Parâmetro     = parametro,
            Estimativa    = c(com_4_algarismos(estimativa[1]), com_virgula(estimativa[2], 3)),
            EP            = c(com_4_algarismos(ep[1]), com_virgula(ep[2], 3)),
            `<<ROTULO_IC>>`      = c(paste(com_4_algarismos(ic_inf[1]), \"a\", com_4_algarismos(ic_sup[1])),
                              paste(com_virgula(ic_inf[2], 3), \"a\", com_virgula(ic_sup[2], 3)))<<COLUNAS_DO_TESTE>>)

# 3. A tabela no tema escolhido.
tabela |>
  <<TEMA>> <<NOTA>>", fixed = TRUE)
}

# As curvas do nls(): a taxa (k ou r) é pequena e pede mais algarismos.
tabela_dos_parametros_nls <- "<<NUMEROS>>
<<QUATRO_ALGARISMOS>>

# 2. A tabela dos parâmetros, com o erro padrão e o intervalo de confiança. O <<TAXA>>
#    vai com quatro algarismos, porque é pequeno.
tabela <- <<RESULTADO>>$coeficientes |>
  transmute(Parâmetro  = parametro,
            Estimativa = if_else(parametro == \"<<TAXA>>\", com_4_algarismos(estimativa), com_virgula(estimativa, <<CASAS>>)),
            EP         = if_else(parametro == \"<<TAXA>>\", com_4_algarismos(ep), com_virgula(ep, <<CASAS>>)),
            `<<ROTULO_IC>>`   = if_else(parametro == \"<<TAXA>>\",
                                 paste(com_4_algarismos(ic_inf), \"a\", com_4_algarismos(ic_sup)),
                                 paste(com_virgula(ic_inf, <<CASAS>>), \"a\", com_virgula(ic_sup, <<CASAS>>))))

# 3. A tabela no tema escolhido.
tabela |>
  <<TEMA>> <<NOTA>>"

receitas_tabela_teste$curva_von_bertalanffy <- gsub("<<TAXA>>", "k", tabela_dos_parametros_nls, fixed = TRUE)
receitas_tabela_teste$curva_logistica       <- gsub("<<TAXA>>", "r", tabela_dos_parametros_nls, fixed = TRUE)

receitas_tabela_teste$curva_exponencial <- "<<NUMEROS>>
<<QUATRO_ALGARISMOS>>

# 2. A tabela dos parâmetros, com o erro padrão e o intervalo de confiança, em
#    quatro algarismos: a taxa b costuma ser pequena.
tabela <- <<RESULTADO>>$coeficientes |>
  transmute(Parâmetro  = parametro,
            Estimativa = com_4_algarismos(estimativa),
            EP         = com_4_algarismos(ep),
            `<<ROTULO_IC>>`   = paste(com_4_algarismos(ic_inf), \"a\", com_4_algarismos(ic_sup)))

# 3. A tabela no tema escolhido.
tabela |>
  <<TEMA>> <<NOTA>>"

receitas_tabela_teste$curva_logaritmica <- "<<NUMEROS>>

# 2. A tabela dos parâmetros, com o erro padrão e o intervalo de confiança.
tabela <- <<RESULTADO>>$coeficientes |>
  transmute(Parâmetro  = parametro,
            Estimativa = com_virgula(estimativa, <<CASAS>>),
            EP         = com_virgula(ep, <<CASAS>>),
            `<<ROTULO_IC>>`   = paste(com_virgula(ic_inf, <<CASAS>>), \"a\", com_virgula(ic_sup, <<CASAS>>)))

# 3. A tabela no tema escolhido.
tabela |>
  <<TEMA>> <<NOTA>>"

receitas_tabela_teste$curva_polinomial <- "<<NUMEROS>>
<<QUATRO_ALGARISMOS>>

# 2. A tabela dos parâmetros, em quatro algarismos: os dos termos maiores
#    costumam ser pequenos. O t e o p ficam na última linha, a do termo de
#    maior grau.
teste  <- <<RESULTADO>>$teste
tabela <- <<RESULTADO>>$coeficientes |>
  transmute(Parâmetro  = parametro,
            Termo      = c(\"constante\", \"x\", \"x²\", \"x³\")[seq_along(parametro)],
            Estimativa = com_4_algarismos(estimativa),
            EP         = com_4_algarismos(ep),
            `<<ROTULO_IC>>`   = paste(com_4_algarismos(ic_inf), \"a\", com_4_algarismos(ic_sup)),
            t          = com_virgula(if_else(parametro == teste$parametro, teste$t, NA)),
            p          = texto_p(if_else(parametro == teste$parametro, teste$p, NA)))

# 3. A tabela no tema escolhido.
tabela |>
  <<TEMA>> <<NOTA>>"

# As receitas de exibir_resumo(): o ajuste numa linha.
receitas_tabela_resumo$curva_potencia <- "<<NUMEROS>>

# 2. O ajuste numa linha. O R² e o erro padrão são da reta dos logaritmos.
tabela <- <<RESULTADO>>$ajuste |>
  transmute(n,
            `R² (ln)`                       = com_virgula(r2, 3),
            `Erro padrão dos resíduos (ln)` = com_virgula(erro_padrao, 3),
            `GL dos resíduos`               = gl_residuos,
            `Fator de correção`             = com_virgula(fator_correcao, 3))

# 3. A tabela no tema escolhido.
tabela |>
  <<TEMA>> <<NOTA>>"

receitas_tabela_resumo$curva_von_bertalanffy <- "<<NUMEROS>>

# 2. O ajuste numa linha; o erro padrão está na unidade da resposta.
tabela <- <<RESULTADO>>$ajuste |>
  transmute(n,
            `Pseudo-R²`                = com_virgula(r2, 3),
            `Erro padrão dos resíduos` = com_virgula(erro_padrao, <<CASAS>>),
            `GL dos resíduos`          = gl_residuos,
            `Maior valor medido`       = com_virgula(<<RESULTADO>>$faixa$maximo[2], <<CASAS>>))

# 3. A tabela no tema escolhido.
tabela |>
  <<TEMA>> <<NOTA>>"

receitas_tabela_resumo$curva_exponencial <- receitas_tabela_resumo$curva_potencia
receitas_tabela_resumo$curva_logistica   <- receitas_tabela_resumo$curva_von_bertalanffy
# Na unidade da resposta, por mínimos quadrados comuns: é o R², sem o pseudo.
receitas_tabela_resumo$curva_logaritmica <- sub("`Pseudo-R²`                ", "`R²`                       ",
                                                receitas_tabela_resumo$curva_von_bertalanffy, fixed = TRUE)
receitas_tabela_resumo$curva_polinomial  <- receitas_tabela_resumo$curva_logaritmica


# Exibição no console ----------------------------------------------------------

#' @export
print.clara_curva <- function(x, ...) {
  # A equação geral e o jeito de ajustar, para cada curva.
  equacao <- c(
    potencia        = "y = a × x^b, pela reta dos logaritmos naturais",
    von_bertalanffy = "L = Linf × [1 - exp(-k × (t - t0))], por mínimos quadrados não lineares",
    exponencial     = "y = a × exp(b × x), pela reta do logaritmo natural da resposta",
    logaritmica     = "y = a + b × ln(x), por mínimos quadrados",
    polinomial      = paste0("y = a + b × x + c × x²", if (isTRUE(x$nomes$grau == 3)) " + d × x³",
                             ", por mínimos quadrados"),
    logistica       = "y = assíntota / [1 + exp(-r × (x - ponto médio))], por mínimos quadrados não lineares"
  )[[x$nomes$curva]]
  nos_logaritmos <- is.element(x$nomes$curva, curvas_nos_logaritmos)

  # Título, equação geral e tamanho da amostra.
  cat("\n", sub("^c", "C", nome_da_curva(x$nomes$curva, x$nomes$grau)), ": ", x$nomes$rotulo_resposta,
      " em função de ", x$nomes$rotulo_preditor, "\n", equacao, "\n", sep = "")
  cat(x$amostra$usadas, "observações")
  if (x$amostra$excluidas > 0) {
    cat(" (", x$amostra$excluidas, " de ", x$amostra$total,
        " excluídas por falta de resposta ou preditor)", sep = "")
  }
  cat("\n")

  # Os parâmetros; na potência, a comparação de b com a referência; na
  # polinomial, o teste do termo de maior grau e o vértice da parábola.
  cat("\n# Parâmetros\n")
  print(x$coeficientes)
  if (x$nomes$curva == "polinomial") {
    cat("\n# Teste: o termo de grau ", x$nomes$grau, " melhora a curva?\n", sep = "")
    print(x$teste)
    cat("t = ", formatar_numero(x$teste$t), "; ", formatar_p(x$teste$p, no_texto = TRUE), ": ",
        if (x$teste$p < 1 - x$nomes$confianca) "há" else "não há", " evidência de melhora.\n", sep = "")
    if (!is.null(x$vertice)) {
      cat("\n# Vértice da parábola\n")
      print(x$vertice)
      if (!x$vertice$na_faixa) cat("O intervalo do vértice sai da faixa medida: ele não descreve os dados.\n")
    }
  } else if (!is.null(x$teste)) {
    cat("\n# Teste: b difere de ", format(x$teste$referencia, decimal.mark = ","), "?\n", sep = "")
    print(x$teste)
    cat("b = ", formatar_numero(x$teste$estimativa, 3), "; ", formatar_p(x$teste$p, no_texto = TRUE), ": ",
        if (x$teste$p < 1 - x$nomes$confianca) "há" else "não há", " evidência de diferença.\n", sep = "")
  }

  # O ajuste, os pressupostos e as observações para conferir.
  cat("\n# Ajuste\n")
  cat(if (nos_logaritmos) "R² (nos logaritmos) = " else if (inherits(x$modelo, "nls")) "Pseudo-R² = " else
    "R² = ", formatar_numero(x$ajuste$r2, 3),
      "; erro padrão dos resíduos = ", formatar_numero(x$ajuste$erro_padrao, 3),
      if (nos_logaritmos) paste0("; fator de correção para a média = ",
                           formatar_numero(x$ajuste$fator_correcao, 3)), "\n", sep = "")
  cat("\n# Pressupostos\n")
  print(x$pressupostos)
  cat("\n# Extremos\n")
  if (nrow(x$extremos) == 0) {
    cat("Nenhuma observação com resíduo padronizado acima de 3.\n")
  } else {
    print(x$extremos)
    cat("Sinais para conferir na planilha, não para apagar linhas.\n")
  }

  # Um lembrete das partes que podem ser abertas com $.
  cat("\nPartes do resultado: $coeficientes ", if (!is.null(x$teste)) "$teste ",
      if (!is.null(x$vertice)) "$vertice ",
      "$ajuste $pressupostos $extremos $faixa $amostra $dados $modelo\n", sep = "")

  invisible(x)
}
