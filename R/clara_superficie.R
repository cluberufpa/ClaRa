# =============================================================================
#  ClaRa: a superfície de resposta
# =============================================================================
#
#  modelar_superficie() ajusta o modelo quadrático completo com dois preditores
#  numéricos (os dois, os seus quadrados e a interação) e responde: que
#  combinação dos dois acompanha a maior, ou a menor, resposta?
#
#  Quatro cuidados que o resultado põe sempre à vista:
#
#  - a curva é necessária? $testes compara a superfície com o plano, com os três
#    termos de segunda ordem juntos;
#  - o cálculo sempre devolve um ponto estacionário, até quando não há ótimo:
#    $ponto diz se é máximo, mínimo ou sela, e $conclusao, se ele se relata;
#  - o modelo só vale onde há pontos: $regiao guarda o contorno deles, e a figura
#    fica em branco fora dela;
#  - só quem fez a coleta sabe se duas linhas iguais são repetições de verdade: a
#    falta de ajuste só é testada com avaliar_falta_de_ajuste = TRUE.
#
#  A figura principal é grafico_contornos(). Os pressupostos, a influência e
#  parte das frases são os trechos de clara_multipla.R.
# =============================================================================


# As conferências --------------------------------------------------------------

# Confere se as colunas servem à superfície. Cada mensagem diz o que fazer.
conferir_colunas_superficie <- function(dados, resposta, preditores, avaliar_falta_de_ajuste) {
  if (length(preditores) != 2) {
    stop("A superfície de resposta usa dois preditores, e foram escritos ", length(preditores), ". ",
         if (length(preditores) > 2) paste0("Escolha os dois da pergunta; se um terceiro também variou, analise um ",
                                            "valor dele de cada vez, filtrando os dados no preparo, ou use modelar_resposta().") else
           "Com um só, use modelar_curva(), com curva = \"polinomial\" e grau = 2.", call. = FALSE)
  }
  if (is.data.frame(dados) && all(is.element(preditores, names(dados)))) {
    textos <- preditores[!vapply(as.data.frame(dados)[preditores], is.numeric, logical(1))]
    if (length(textos)) {
      stop(toString(textos), if (length(textos) == 1) " é de categorias" else " são de categorias",
           ", e a superfície pede dois preditores numéricos. Com dois fatores, use comparar_fatores(); com um ",
           "numérico e um de categorias, relacionar_variaveis(), com grupos =.", call. = FALSE)
    }
  }
  conferir_colunas_multipla(dados, resposta, preditores, NULL)
  base <- as.data.frame(dados)[c(resposta, preditores)]
  base <- base[stats::complete.cases(base), , drop = FALSE]
  for (coluna in preditores) {
    valores <- sort(unique(base[[coluna]]))
    if (length(valores) < 3) {
      stop(coluna, " só tem ", length(valores), " valores diferentes (",
           paste(format(valores, decimal.mark = ",", trim = TRUE), collapse = " e "),
           "): com dois não se vê curva, só reta. A superfície pede três ou mais em cada preditor. Com estes ",
           "dados, use modelar_resposta(), ou comparar_fatores() se forem tratamentos.", call. = FALSE)
    }
  }
  if (nrow(base) < 9) {
    stop("A superfície tem seis coeficientes, e só há ", nrow(base), " linhas completas. São precisas pelo menos 9, ",
         "e o bom são três ou mais níveis de cada preditor, cruzados, com repetições.", call. = FALSE)
  }
  # As combinações medidas bastam para separar os seis termos?
  regua  <- function(x) (x - mean(range(x))) / (diff(range(x)) / 2)
  a      <- regua(base[[preditores[1]]])
  b      <- regua(base[[preditores[2]]])
  matriz <- cbind(1, a, b, a^2, b^2, a * b)
  if (qr(matriz)$rank < 6) {
    stop("As combinações medidas de ", preditores[1], " e ", preditores[2], " não bastam para a superfície: são ",
         nrow(unique(base[preditores])), " combinações diferentes, e os quadrados e a interação não se separam. É ",
         "preciso cruzar os valores, com os extremos e o meio de um em mais de um valor do outro.", call. = FALSE)
  }
  ajuste <- stats::lm.fit(matriz, base[[resposta]])
  if (sum(ajuste$residuals^2) < 1e-16 * sum((base[[resposta]] - mean(base[[resposta]]))^2)) {
    stop("A resposta cai exatamente na superfície, sem nenhuma variação em volta: parece calculada, e não medida. ",
         "Não há o que testar.", call. = FALSE)
  }
  if (avaliar_falta_de_ajuste) {
    combinacoes <- nrow(unique(base[preditores]))
    if (combinacoes == nrow(base)) {
      stop("Não há combinações repetidas de ", preditores[1], " e ", preditores[2], ": sem elas não se sabe quanto a ",
           "resposta varia por si, e a falta de ajuste não se testa. Tire avaliar_falta_de_ajuste.", call. = FALSE)
    }
    if (combinacoes <= 6) {
      stop("Só há 6 combinações diferentes, o mesmo número de coeficientes: a superfície passa por todas as médias, ",
           "e não sobra falta de ajuste para testar. Tire avaliar_falta_de_ajuste.", call. = FALSE)
    }
  }
}


# A análise --------------------------------------------------------------------

# modelar_superficie() ---------------------------------------------------------
#' Que combinação de dois preditores acompanha a maior ou a menor resposta?
#'
#' Ajusta uma superfície de resposta: a resposta em função de dois preditores numéricos, com os quadrados deles e a interação. É o modelo dos experimentos que cruzam níveis de dois fatores (temperatura e salinidade, tempo e concentração) para achar a melhor combinação.
#'
#' - **A curva é necessária?** Os três termos de segunda ordem (os dois quadrados e a interação) são testados juntos, contra o plano. Sem evidência deles, o plano de [modelar_resposta()] descreve os dados com menos coeficientes, e não se fala em ponto ótimo.
#' - **O ponto estacionário.** O cálculo sempre devolve um, e quase nunca basta. Pode ser um máximo, um mínimo ou uma sela, que sobe numa direção e desce na outra. `resultado$conclusao` só vale `"maximo"` ou `"minimo"` quando há evidência de curva, o ponto está onde há dados e a região de confiança dele também.
#' - **Os coeficientes não se leem um a um.** O efeito de um preditor está em três termos e muda com o valor do outro. Leia os testes de `resultado$testes` e a figura.
#' - **A escala.** O ajuste usa os preditores de -1 (o menor valor medido) a 1 (o maior), o que deixa os coeficientes comparáveis; `resultado$coeficientes` traz também os da unidade original, e o ponto sai nessa unidade.
#' - **Onde o modelo vale.** Só na região cercada pelos pontos medidos. Dois preditores que andam juntos deixam partes do retângulo sem nenhum dado, e ali a superfície é invenção.
#' - **Experimento e campo.** Com os níveis sorteados, a superfície ajuda a escolher uma combinação. Com dados de campo, ela descreve onde a resposta foi maior, e não o que aconteceria se alguém mudasse os preditores.
#'
#' Para planejar o experimento (composto central, Box-Behnken), a ClaRa não tem função: ela analisa os dados já colhidos, de qualquer um deles, com dois fatores.
#'
#' @param dados a tabela, com uma linha por observação
#' @param resposta a coluna numérica que se quer explicar (peso, sobrevivência, rendimento...)
#' @param preditores as duas colunas numéricas, como c(temperatura_c, salinidade); a primeira vai ao eixo horizontal da figura. Cada uma precisa de três valores diferentes ou mais
#' @param rotulo_resposta como chamar a resposta nos gráficos e nos textos (ex.: "Eclosão (%)"); sem ele, vai o nome da coluna
#' @param rotulos os nomes dos preditores nas tabelas, figuras e frases, como c(temperatura_c = "Temperatura (°C)")
#' @param confianca nível de confiança dos intervalos (padrão 0.95); a significância dos testes é 1 - confianca
#' @param avaliar_falta_de_ajuste TRUE testa se a superfície acompanha as médias das combinações repetidas. Use só quando as linhas com os mesmos valores são unidades separadas (tanques, lotes, frascos), que passaram pelo experimento inteiro. Duas medidas do mesmo tanque, ou dois arrastos quase iguais, não são: variam pouco entre si, e o teste acusaria falta de ajuste em qualquer modelo
#' @param avaliar_autocorrelacao TRUE testa a independência pela ordem das linhas (Durbin-Watson). Use só quando a ordem das linhas é a ordem da coleta
#' @param mostrar_codigo TRUE imprime o código R antes do resultado
#'
#' @return Devolve uma lista. Cada parte se abre com $:
#'
#' - `resultado$testes`: os testes F, nesta ordem: o modelo; os termos de segunda ordem juntos; a interação; e cada preditor inteiro, com os seus três termos. O R² parcial é a parte do que o resto deixou sem explicar
#' - `resultado$ajuste`: n, R², R² ajustado, o R² do plano, sem a curva, e o erro padrão dos resíduos
#' - `resultado$ponto`: o ponto estacionário, na unidade dos preditores: o tipo, os autovalores, a resposta estimada, se está dentro da região medida e se a região de confiança também está; os limites são os dessa região
#' - `resultado$conclusao`: `"maximo"` ou `"minimo"`, quando o ponto se relata, ou o motivo de não relatar: `"sem_curva"`, `"sela"`, `"fora_da_regiao"` ou `"impreciso"`
#' - `resultado$extremos`: a menor e a maior resposta estimadas dentro da região medida, e onde
#' - `resultado$coeficientes`: os seis coeficientes, na unidade original e de -1 a 1; o erro padrão, o intervalo, o t e o p são os de -1 a 1
#' - `resultado$falta_de_ajuste`: o teste, se pedido, com os graus de liberdade das repetições
#' - `resultado$caminhos`: as mesmas respostas com o p robusto (HC3, que dispensa a variância constante) e sem a linha de maior distância de Cook
#' - `resultado$pressupostos` e `resultado$influencia`: como em [modelar_resposta()]
#' - `resultado$escala`, `resultado$regiao` e `resultado$regiao_do_ponto`: a faixa e o centro de cada preditor, o contorno dos pontos medidos e o da região de confiança do ponto
#' - `resultado$amostra`, `resultado$faltantes` e `resultado$dados`: as observações usadas e as excluídas
#' - `resultado$modelo`: o modelo do R (lm), na unidade original, para quem quiser ir além, como em `predict()`; `resultado$modelo_codificado` é o mesmo, de -1 a 1
#'
#' @references
#' Box, G. E. P.; Hunter, J. S. (1954). A confidence region for the solution of a set of simultaneous equations with an application to experimental design. *Biometrika*, 41(1/2), 190-199.
#'
#' Myers, R. H.; Montgomery, D. C.; Anderson-Cook, C. M. (2016). *Response Surface Methodology: Process and Product Optimization Using Designed Experiments*. 4. ed. Hoboken: Wiley.
#'
#' @examples
#' # A CPUE da solha pela temperatura do fundo e pela salinidade, no Báltico.
#' resultado <- carregar_dados("solha_baltico_2008_t4") |>
#'   modelar_superficie(resposta        = log_cpue_g,
#'                      preditores      = c(temperatura_fundo_c, salinidade),
#'                      rotulo_resposta = "ln(CPUE)",
#'                      rotulos         = c(temperatura_fundo_c = "Temperatura (°C)",
#'                                          salinidade          = "Salinidade"))
#'
#' # A curva é necessária, mas o ponto é uma sela: não há ótimo a relatar.
#' resultado
#' resultado$ponto
#'
#' resultado |>
#'   grafico_contornos()
#'
#' @concept Relacionar variáveis
#' @export
modelar_superficie <- function(dados,
                               resposta                = NULL,
                               preditores,
                               rotulo_resposta         = NULL,
                               rotulos                 = NULL,
                               confianca               = 0.95,
                               avaliar_falta_de_ajuste = FALSE,
                               avaliar_autocorrelacao  = FALSE,
                               mostrar_codigo          = FALSE) {

  # Guardamos os nomes como o aluno os escreveu.
  nome_dados      <- nome_do_objeto(substitute(dados), padrao = "dados")
  coluna_resposta <- coluna_opcional(rlang::enquo(resposta))
  if (missing(preditores)) {
    stop("Diga os dois preditores, como preditores = c(temperatura_c, salinidade).", call. = FALSE)
  }
  preditores <- nomes_das_colunas(substitute(preditores), "preditores", dados)

  # Antes de calcular, conferimos se as colunas e as escolhas servem.
  conferir_sim_ou_nao(avaliar_falta_de_ajuste, "avaliar_falta_de_ajuste")
  conferir_sim_ou_nao(avaliar_autocorrelacao, "avaliar_autocorrelacao")
  conferir_sim_ou_nao(mostrar_codigo, "mostrar_codigo")
  conferir_colunas_superficie(dados, coluna_resposta, preditores, avaliar_falta_de_ajuste)
  conferir_rotulo(rotulo_resposta, "rotulo_resposta")
  rotulos <- completar_rotulos(rotulos, preditores)

  # Os trechos que dependem das escolhas entram primeiro; depois, os nomes.
  receita <- preencher_receita(receita_superficie, list(
    FALTA_DE_AJUSTE = trechos_superficie[[if (avaliar_falta_de_ajuste) "com_falta" else "sem_falta"]],
    INDEPENDENCIA   = variantes_regressao[[if (avaliar_autocorrelacao) "com_durbin_watson" else
      "sem_durbin_watson"]]
  ))
  receita <- preencher_receita(numerar_passos(receita), list(
    DADOS       = nome_dados,
    RESPOSTA    = coluna_resposta,
    PREDITORES  = escrever_colunas(preditores),
    PREDITOR_1  = preditores[1],
    PREDITOR_2  = preditores[2],
    FORMA       = "Forma da superfície",
    CONFIANCA   = confianca,
    ALFA        = format(1 - confianca)
  ))

  # Rodamos a receita, mostrando o código antes, se o aluno pediu.
  resultado <- executar_receita(
    receita        = receita,
    objetos        = rlang::set_names(list(dados), nome_dados),
    pacotes        = c("car", "broom", "dplyr"),
    mostrar_codigo = mostrar_codigo
  )

  # Anotamos no resultado o que foi analisado; as outras funções vão precisar.
  resultado$nomes <- list(
    dados                   = nome_dados,
    resposta                = coluna_resposta,
    explicadoras            = preditores,
    rotulo_resposta         = ou_entao(rotulo_resposta, coluna_resposta),
    rotulos                 = rotulos,
    confianca               = confianca,
    avaliar_falta_de_ajuste = avaliar_falta_de_ajuste,
    avaliar_autocorrelacao  = avaliar_autocorrelacao,
    analise                 = "superficie"
  )
  structure(resultado, class = "clara_superficie")
}


# A receita de modelar_superficie() -------------------------------------------

receita_superficie <- paste0("
", trecho_linhas_completas, "

", trecho_amostra_completa, '

# 2. A régua de -1 a 1: o menor valor medido de cada preditor vira -1; o meio da
#    faixa, 0; e o maior, 1. Assim os coeficientes dos dois se comparam, e o
#    quadrado deixa de repetir o que a coluna já diz.
escala <- tibble(
  preditor   = c("<<PREDITOR_1>>", "<<PREDITOR_2>>"),
  minimo     = c(min(dados_analise$<<PREDITOR_1>>), min(dados_analise$<<PREDITOR_2>>)),
  maximo     = c(max(dados_analise$<<PREDITOR_1>>), max(dados_analise$<<PREDITOR_2>>)),
  centro     = (minimo + maximo) / 2,
  meia_faixa = (maximo - minimo) / 2
)

dados_analise <- dados_analise |>
  mutate(cod_1 = (<<PREDITOR_1>> - escala$centro[1]) / escala$meia_faixa[1],
         cod_2 = (<<PREDITOR_2>> - escala$centro[2]) / escala$meia_faixa[2])

# 3. A superfície: os dois preditores, os quadrados e a interação. O segundo
#    modelo é o mesmo, na unidade original: os ajustados são iguais.
modelo <- lm(<<RESPOSTA>> ~ cod_1 + cod_2 + I(cod_1^2) + I(cod_2^2) + cod_1:cod_2,
             data = dados_analise)

na_unidade <- lm(<<RESPOSTA>> ~ <<PREDITOR_1>> + <<PREDITOR_2>> + I(<<PREDITOR_1>>^2) +
                   I(<<PREDITOR_2>>^2) + <<PREDITOR_1>>:<<PREDITOR_2>>,
                 data = dados_analise, tol = 1e-14)

# 4. Os coeficientes nas duas escalas. O erro padrão, o intervalo, o t e o p são
#    os de -1 a 1; os dos quadrados e da interação valem nas duas.
coeficientes <- modelo |>
  tidy(conf.int = TRUE, conf.level = <<CONFIANCA>>) |>
  transmute(
    termo      = c("intercepto", "<<PREDITOR_1>>", "<<PREDITOR_2>>", "<<PREDITOR_1>>²", "<<PREDITOR_2>>²",
                   "<<PREDITOR_1>> × <<PREDITOR_2>>"),
    estimativa = unname(coef(na_unidade)),
    codificado = estimate,
    ep         = std.error,
    ic_inf     = conf.low,
    ic_sup     = conf.high,
    t          = statistic,
    p          = p.value
  )

# 5. Os testes, em ordem. Cada um compara a superfície com um modelo menor, sem
#    os termos da pergunta: só a média; o plano, sem os três termos de segunda
#    ordem; sem a interação; e sem cada preditor inteiro.
plano    <- lm(<<RESPOSTA>> ~ cod_1 + cod_2, data = dados_analise)
menores  <- list(
  modelo                  = lm(<<RESPOSTA>> ~ 1, data = dados_analise),
  segunda_ordem           = plano,
  interacao               = lm(<<RESPOSTA>> ~ cod_1 + cod_2 + I(cod_1^2) + I(cod_2^2), data = dados_analise),
  <<PREDITOR_1>> = lm(<<RESPOSTA>> ~ cod_2 + I(cod_2^2), data = dados_analise),
  <<PREDITOR_2>> = lm(<<RESPOSTA>> ~ cod_1 + I(cod_1^2), data = dados_analise)
)

testes <- lapply(menores, function(menor) {
  comparado <- anova(menor, modelo)[2, ]
  tibble(gl          = as.integer(comparado$Df),
         gl_residuos = as.integer(comparado$Res.Df),
         f           = comparado$F,
         p           = comparado$`Pr(>F)`,
         r2_parcial  = comparado$`Sum of Sq` / (comparado$`Sum of Sq` + comparado$RSS))
}) |>
  bind_rows(.id = "teste")

ajuste <- modelo |>
  glance() |>
  transmute(
    n           = nobs,
    r2          = r.squared,
    r2_ajustado = adj.r.squared,
    r2_plano    = summary(plano)$r.squared,
    erro_padrao = sigma,
    f           = unname(statistic),
    gl_modelo   = as.integer(df),
    gl_residuos = as.integer(df.residual),
    p           = unname(p.value)
  )

<<FALTA_DE_AJUSTE>>

# 7. A região medida: a linha que cerca os pontos, como um elástico. Fora dela não
#    há dado. dentro() percorre os lados: um ponto de dentro fica sempre do mesmo
#    lado deles. cobertura é a parte do retângulo das duas faixas que ela ocupa.
borda  <- dados_analise[chull(dados_analise$cod_1, dados_analise$cod_2), ]
x1     <- borda$cod_1
y1     <- borda$cod_2
x2     <- c(x1[-1], x1[1])
y2     <- c(y1[-1], y1[1])
dentro <- function(x, y) {
  lados <- lapply(seq_along(x1), function(i) {
    (x2[i] - x1[i]) * (y - y1[i]) - (y2[i] - y1[i]) * (x - x1[i]) <= 1e-9
  })
  Reduce(`&`, lados)
}
regiao    <- select(borda, <<PREDITOR_1>>, <<PREDITOR_2>>)
cobertura <- abs(sum(x1 * y2 - x2 * y1)) / 2 / 4

# 8. O ponto estacionário: onde a superfície fica plana, sem subir nem descer. Os
#    autovalores dizem o que ele é: os dois negativos, máximo; os dois
#    positivos, mínimo; um de cada, sela, que sobe numa direção e desce na outra.
achar_ponto <- function(um_modelo) {
  b           <- unname(coef(um_modelo))
  curvas      <- matrix(c(b[4], b[6] / 2, b[6] / 2, b[5]), nrow = 2)
  lugar       <- solve(curvas, -b[2:3] / 2, tol = 0)
  autovalores <- eigen(curvas)$values
  tibble(
    tipo = case_when(all(autovalores < 0) ~ "máximo",
                     all(autovalores > 0) ~ "mínimo",
                     .default             = "sela"),
    cod_1       = lugar[1],
    cod_2       = lugar[2],
    autovalor_1 = autovalores[1],
    autovalor_2 = autovalores[2]
  )
}
ponto <- achar_ponto(modelo)

# 9. A região de confiança do ponto (Box e Hunter, 1954): os lugares em que as
#    duas inclinações da superfície poderiam ser zero. Conferimos numa grade três
#    vezes maior que a faixa medida: se a região sai de onde há pontos, os dados
#    não dizem onde está o ótimo.
b <- coef(modelo)
v <- vcov(modelo)
regiao_possivel <- function(grade) {
  bind_rows(grade, select(ponto, cod_1, cod_2)) |>
    mutate(
      # A inclinação em cada direção e a variância dela.
      d1  = b[2] + 2 * b[4] * cod_1 + b[6] * cod_2,
      d2  = b[3] + 2 * b[5] * cod_2 + b[6] * cod_1,
      v1  = v[2, 2] + 4 * cod_1^2 * v[4, 4] + cod_2^2 * v[6, 6] +
        4 * cod_1 * v[2, 4] + 2 * cod_2 * v[2, 6] + 4 * cod_1 * cod_2 * v[4, 6],
      v2  = v[3, 3] + 4 * cod_2^2 * v[5, 5] + cod_1^2 * v[6, 6] +
        4 * cod_2 * v[3, 5] + 2 * cod_1 * v[3, 6] + 4 * cod_1 * cod_2 * v[5, 6],
      v12 = v[2, 3] + 2 * cod_2 * v[2, 5] + cod_1 * v[2, 6] +
        2 * cod_1 * v[3, 4] + 4 * cod_1 * cod_2 * v[4, 5] + 2 * cod_1^2 * v[4, 6] +
        cod_2 * v[3, 6] + 2 * cod_2^2 * v[5, 6] + cod_1 * cod_2 * v[6, 6],
      f   = (d1^2 * v2 - 2 * d1 * d2 * v12 + d2^2 * v1) / (v1 * v2 - v12^2) / 2
    ) |>
    filter(f <= qf(<<CONFIANCA>>, 2, df.residual(modelo)))
}
possiveis <- regiao_possivel(expand.grid(cod_1 = seq(-3, 3, by = 0.025), cod_2 = seq(-3, 3, by = 0.025)))
#    Com erro pequeno, a região cabe entre dois pontos dessa grade. Repetimos com uma
#    grade fina, só na volta da região, até os limites pararem de mudar.
na_volta <- function(valores, folga) {
  seq(max(min(valores) - folga, -3), min(max(valores) + folga, 3), length.out = 241)
}
folga <- c(0.025, 0.025)
for (rodada in 1:4) {
  possiveis <- regiao_possivel(expand.grid(cod_1 = na_volta(possiveis$cod_1, folga[1]),
                                           cod_2 = na_volta(possiveis$cod_2, folga[2])))
  largura <- c(diff(range(possiveis$cod_1)), diff(range(possiveis$cod_2)))
  folga   <- if_else(largura > 0, largura, folga) / 100
}
precisa   <- all(dentro(possiveis$cod_1, possiveis$cod_2))

# De volta à unidade original.
na_escala <- function(cod, i) escala$centro[i] + escala$meia_faixa[i] * cod
estimada  <- predict(modelo, newdata = ponto, interval = "confidence", level = <<CONFIANCA>>)

ponto <- ponto |>
  mutate(
    <<PREDITOR_1>> = na_escala(cod_1, 1),
    <<PREDITOR_2>> = na_escala(cod_2, 2),
    resposta    = estimada[1, "fit"],
    resposta_inf = estimada[1, "lwr"],
    resposta_sup = estimada[1, "upr"],
    dentro      = dentro(cod_1, cod_2),
    precisa     = precisa,
    # Os limites só existem quando a região de confiança cabe onde há pontos.
    inf_1       = if_else(precisa, na_escala(min(possiveis$cod_1), 1), NA),
    sup_1       = if_else(precisa, na_escala(max(possiveis$cod_1), 1), NA),
    inf_2       = if_else(precisa, na_escala(min(possiveis$cod_2), 2), NA),
    sup_2       = if_else(precisa, na_escala(max(possiveis$cod_2), 2), NA)
  )

regiao_do_ponto <- possiveis[chull(possiveis$cod_1, possiveis$cod_2), ] |>
  transmute(<<PREDITOR_1>> = na_escala(cod_1, 1), <<PREDITOR_2>> = na_escala(cod_2, 2))

# 10. O ponto se relata? Só com evidência de curva, sem ser sela, dentro da região
#     medida e com a região de confiança dentro dela também.
conclusao <- case_when(
  testes$p[2] >= <<ALFA>> ~ "sem_curva",
  ponto$tipo == "sela"    ~ "sela",
  !ponto$dentro           ~ "fora_da_regiao",
  !ponto$precisa          ~ "impreciso",
  ponto$tipo == "máximo"  ~ "maximo",
  .default                = "minimo"
)

# 11. A menor e a maior resposta estimadas onde há pontos, e em que combinação.
extremos <- expand.grid(cod_1 = seq(-1, 1, by = 0.01), cod_2 = seq(-1, 1, by = 0.01)) |>
  bind_rows(select(borda, cod_1, cod_2), select(ponto, cod_1, cod_2)) |>
  filter(dentro(cod_1, cod_2))
extremos <- extremos |>
  mutate(resposta = unname(predict(modelo, newdata = extremos)),
         <<PREDITOR_1>> = na_escala(cod_1, 1),
         <<PREDITOR_2>> = na_escala(cod_2, 2)) |>
  slice(which.min(resposta), which.max(resposta)) |>
  mutate(extremo = c("menor", "maior")) |>
  select(extremo, resposta, <<PREDITOR_1>>, <<PREDITOR_2>>)

# 12. As mesmas respostas por outros caminhos: o p com o erro padrão robusto
#     (HC3), que dispensa a variância constante, e o modelo sem a linha de maior
#     distância de Cook.
cook    <- cooks.distance(modelo)
sem_ela <- lm(formula(modelo), data = dados_analise[-which.max(cook), ])

# Uma linha sozinha no seu canto (alavancagem 1) não deixa calcular o HC3.
p_robusto <- function(termos) {
  if (max(hatvalues(modelo)) > 0.9999) return(NA)
  linearHypothesis(modelo, termos, vcov. = hccm(modelo, type = "hc3"))$`Pr(>F)`[2]
}
segunda_ordem <- names(coef(modelo))[4:6]
sem_a_linha   <- if (anyNA(coef(sem_ela))) tibble(tipo = NA) else achar_ponto(sem_ela)

caminhos <- tibble(
  caminho         = c("como ajustada", "erro robusto (HC3)", "sem a linha de maior Cook"),
  p_segunda_ordem = c(testes$p[2], p_robusto(segunda_ordem),
                      if (is.na(sem_a_linha$tipo)) NA else
                        anova(update(sem_ela, . ~ cod_1 + cod_2), sem_ela)$`Pr(>F)`[2]),
  p_interacao     = c(testes$p[3], p_robusto(segunda_ordem[3]),
                      if (is.na(sem_a_linha$tipo)) NA else coef(summary(sem_ela))[6, 4])
) |>
  bind_cols(
    bind_rows(ponto, ponto, sem_a_linha) |>
      transmute(tipo,
                <<PREDITOR_1>> = na_escala(cod_1, 1),
                <<PREDITOR_2>> = na_escala(cod_2, 2),
                dentro         = dentro(cod_1, cod_2))
  )

', gsub("A relação é em linha reta?", "A superfície basta?", trecho_pressupostos_lm, fixed = TRUE), "

", trecho_influencia_lm, '

# 14. Tudo junto, numa lista com partes nomeadas.
list(
  testes            = testes,
  ajuste            = ajuste,
  ponto             = select(ponto, -cod_1, -cod_2),
  conclusao         = conclusao,
  extremos          = extremos,
  coeficientes      = coeficientes,
  repeticoes        = repeticoes,
  falta_de_ajuste   = falta_de_ajuste,
  caminhos          = caminhos,
  pressupostos      = pressupostos,
  influencia        = influencia,
  escala            = escala,
  cobertura         = cobertura,
  regiao            = regiao,
  regiao_do_ponto   = regiao_do_ponto,
  amostra           = amostra,
  faltantes         = faltantes,
  dados             = select(dados_analise, -cod_1, -cod_2),
  modelo            = na_unidade,
  modelo_codificado = modelo
)')

trechos_superficie <- list(
  sem_falta = '# 6. As combinações repetidas. Só quem fez a coleta sabe se são unidades separadas
#    (tanques, lotes); por isso não há aqui o teste da falta de ajuste.
repeticoes <- tibble(
  combinacoes = nrow(distinct(dados_analise, <<PREDITOR_1>>, <<PREDITOR_2>>)),
  repetidas   = nrow(dados_analise) - combinacoes
)
falta_de_ajuste <- NULL',
  com_falta = '# 6. A falta de ajuste. As combinações repetidas dizem quanto a resposta varia por
#    si; se as médias delas se afastam da superfície mais do que isso, a forma
#    quadrática não basta. O modelo maior dá uma média a cada combinação.
combinacao <- factor(paste(dados_analise$<<PREDITOR_1>>, "e", dados_analise$<<PREDITOR_2>>))
repeticoes <- tibble(
  combinacoes = nlevels(combinacao),
  repetidas   = nrow(dados_analise) - combinacoes
)
uma_media_cada  <- lm(<<RESPOSTA>> ~ combinacao, data = dados_analise)
comparado       <- anova(modelo, uma_media_cada)[2, ]
falta_de_ajuste <- tibble(
  f             = comparado$F,
  gl            = as.integer(comparado$Df),
  gl_repeticoes = as.integer(comparado$Res.Df),
  p             = comparado$`Pr(>F)`
)'
)


# A figura principal -----------------------------------------------------------

# grafico_contornos() ----------------------------------------------------------
#' Como mostrar numa figura a resposta a dois preditores?
#'
#' A figura principal da superfície de resposta, vista de cima, como um mapa de relevo: cada eixo é um preditor, e a cor diz a resposta estimada. Dentro de uma faixa de cor, a resposta é quase a mesma.
#'
#' Os pontos são as combinações medidas, por cima das cores, para se ver onde há dado e onde não há; quando uma combinação se repete, o ponto cresce. **A superfície só aparece na região cercada pelos pontos**: fora dela, o modelo não tem em que se apoiar, e a figura fica em branco.
#'
#' O losango marca o ponto de máximo ou de mínimo, com a sua região de confiança tracejada. Ele só aparece quando se pode relatar, isto é, quando `resultado$conclusao` é `"maximo"` ou `"minimo"`.
#'
#' @param resultado o que modelar_superficie() devolveu
#' @param rotulo_x,rotulo_y textos dos eixos; sem eles, vão os da análise
#' @param rotulo_cores título da legenda das cores; sem ele, vai o rótulo da resposta
#' @param titulo título da figura (padrão: sem título)
#' @param explicacao TRUE (padrão) escreve no topo o que cada elemento mostra; FALSE tira, para a explicação ir para a legenda do artigo
#' @param mostrar_ponto TRUE (padrão) marca o máximo ou o mínimo, quando ele se relata, com a região de confiança
#' @param faixas quantas faixas de cor, aproximadamente (padrão 8)
#' @param cores "ocean" (padrão), "cinza" (para impressão em preto e branco) ou duas ou mais cores, da menor resposta à maior, como c("white", "darkgreen")
#' @param tamanho_texto tamanho base do texto (padrão 12); a explicação acompanha
#' @param fonte "sans" (padrão; Arial no Windows) ou "serif" (Times New Roman no Windows), para todos os textos
#' @param mostrar_codigo TRUE imprime o código R antes do gráfico
#'
#' @return Devolve um gráfico do ggplot2; ajustes extras entram com +.
#'
#' @examples
#' # O peso do camarão pelo comprimento e pelo cefalotórax: as duas medidas andam
#' # juntas, e boa parte do quadro fica sem nenhum dado.
#' carregar_dados("camarao_vannamei_biometria") |>
#'   modelar_superficie(resposta        = peso_g,
#'                      preditores      = c(comprimento_cm, cefalotorax_cm),
#'                      rotulo_resposta = "Peso (g)",
#'                      rotulos         = c(comprimento_cm = "Comprimento (cm)",
#'                                          cefalotorax_cm = "Cefalotórax (cm)")) |>
#'   grafico_contornos()
#'
#' @concept Relacionar variáveis
#' @export
grafico_contornos <- function(resultado,
                              rotulo_x       = NULL,
                              rotulo_y       = NULL,
                              rotulo_cores   = NULL,
                              titulo         = NULL,
                              explicacao     = TRUE,
                              mostrar_ponto  = TRUE,
                              faixas         = 8,
                              cores          = c("ocean", "cinza"),
                              tamanho_texto  = 12,
                              fonte          = c("sans", "serif"),
                              mostrar_codigo = FALSE) {

  # Guardamos o nome do resultado, como o aluno o chamou.
  nome_resultado <- nome_do_objeto(substitute(resultado), padrao = "resultado")
  conferir_resultado(resultado, "clara_superficie",
                     "grafico_contornos() desenha a superfície de modelar_superficie().")

  # Conferimos as escolhas antes de desenhar.
  fonte <- escolher_opcao(fonte, c("sans", "serif"), "fonte")
  conferir_sim_ou_nao(explicacao,     "explicacao")
  conferir_sim_ou_nao(mostrar_ponto,  "mostrar_ponto")
  conferir_sim_ou_nao(mostrar_codigo, "mostrar_codigo")
  conferir_rotulo(rotulo_x, "rotulo_x")
  conferir_rotulo(rotulo_y, "rotulo_y")
  conferir_rotulo(rotulo_cores, "rotulo_cores")
  conferir_rotulo(titulo, "titulo")
  if (!is.numeric(faixas) || length(faixas) != 1 || is.na(faixas) || faixas < 3 || faixas > 20) {
    stop("faixas aceita um número de 3 a 20, como 8.", call. = FALSE)
  }
  vetor_cores <- cores_da_superficie(cores)

  nomes     <- resultado$nomes
  marcar    <- mostrar_ponto && is.element(resultado$conclusao, c("maximo", "minimo"))
  repetidos <- resultado$repeticoes$repetidas > 0
  texto_explicacao <- paste(strwrap(paste0(
    "Cores: ", nomes$rotulo_resposta, ", pela superfície ajustada; pontos: combinações medidas; em branco: sem dados",
    if (marcar) paste0("; losango: ponto de ", resultado$ponto$tipo, "; tracejado: a sua região de confiança de ",
                       format(nomes$confianca * 100), "%"), "."), width = 78), collapse = "\\n")

  t <- trechos_grafico_contornos
  preparo <- c(t$grade, t$faixas, t$branco, t$pontos, if (marcar) t$ponto, trechos_grafico_dispersao$eixos)
  linhas_labs <- c(
    if (!is.null(titulo)) "    title    = \"<<TITULO>>\",",
    if (explicacao) "    subtitle = \"<<EXPLICACAO>>\",",
    "    fill     = \"<<ROTULO_CORES>>\",",
    if (repetidos) "    size     = \"Observações\",",
    "    x        = \"<<ROTULO_X>>\",",
    "    y        = \"<<ROTULO_Y>>\""
  )
  camadas <- c(
    "ggplot(grade, aes(x = <<PREDITOR_1>>, y = <<PREDITOR_2>>))",
    "  geom_contour_filled(aes(z = estimada), breaks = quebras, show.legend = c(fill = TRUE, size = FALSE))",
    "  geom_contour(aes(z = estimada), breaks = quebras, colour = \"white\", linewidth = 0.3)",
    "  geom_polygon(data = branco, aes(subgroup = parte), fill = \"white\", rule = \"evenodd\")",
    "  geom_polygon(data = <<RESULTADO>>$regiao, fill = NA, colour = \"grey60\", linewidth = 0.3)",
    if (repetidos) "  geom_point(data = pontos, aes(size = n), shape = 21, fill = \"white\", colour = \"#0B2B45\", alpha = 0.8)" else
      "  geom_point(data = pontos, shape = 21, size = <<TAMANHO_PONTO>>, fill = \"white\", colour = \"#0B2B45\", alpha = 0.8)",
    if (marcar) c(
      "  geom_polygon(data = <<RESULTADO>>$regiao_do_ponto, fill = NA, colour = \"#E76F51\", linetype = \"dashed\", linewidth = 0.8)",
      "  geom_point(data = <<RESULTADO>>$ponto, shape = 23, size = 4.5, fill = \"#E89B3C\", colour = \"#0B2B45\")"),
    "  scale_fill_manual(values = tons, labels = nomes_das_faixas, drop = FALSE)",
    if (repetidos) "  scale_size_area(max_size = 5, breaks = tamanhos)",
    "  scale_x_continuous(labels = numeros_do_eixo)",
    "  scale_y_continuous(labels = numeros_do_eixo)",
    if (repetidos) "  guides(fill = guide_legend(reverse = TRUE, order = 1), size = guide_legend(order = 2))" else
      "  guides(fill = guide_legend(reverse = TRUE))",
    paste(c("  labs(", linhas_labs, "  )"), collapse = "\n"),
    trechos_grafico_reta$tema
  )
  receita <- paste(c(trimws(preparo), paste0("# A figura, camada por camada.\n",
                                             paste(camadas, collapse = " +\n"))), collapse = "\n\n")
  receita <- preencher_receita(receita, list(
    RESULTADO    = nome_resultado,
    PREDITOR_1   = nomes$explicadoras[1],
    PREDITOR_2   = nomes$explicadoras[2],
    ROTULO_X     = ou_entao(rotulo_x, nomes$rotulos[[1]]),
    ROTULO_Y     = ou_entao(rotulo_y, nomes$rotulos[[2]]),
    ROTULO_CORES = ou_entao(rotulo_cores, nomes$rotulo_resposta),
    TITULO       = ou_entao(titulo, ""),
    EXPLICACAO   = texto_explicacao,
    FAIXAS       = faixas,
    CORES        = paste0("c(", paste0("\"", vetor_cores, "\"", collapse = ", "), ")"),
    TAMANHO_PONTO = if (nrow(resultado$dados) > 60) 1.6 else 2.4,
    TAMANHO      = tamanho_texto,
    FAMILIA_TEMA = if (fonte == "serif") ", base_family = \"serif\"" else "",
    TAMANHO_EXPLICACAO = round(10 * tamanho_texto / 12, 1)
  ))
  executar_receita(
    receita        = receita,
    objetos        = rlang::set_names(list(resultado), nome_resultado),
    pacotes        = c("dplyr", "ggplot2"),
    mostrar_codigo = mostrar_codigo
  )
}

trechos_grafico_contornos <- list(
  grade = '
# A resposta estimada numa grade que cobre a faixa medida dos dois preditores.
escala <- <<RESULTADO>>$escala
grade  <- expand.grid(
  <<PREDITOR_1>> = seq(escala$minimo[1], escala$maximo[1], length.out = 150),
  <<PREDITOR_2>> = seq(escala$minimo[2], escala$maximo[2], length.out = 150)
)
grade$estimada <- predict(<<RESULTADO>>$modelo, newdata = grade)',
  faixas = '
# As faixas de cor, em números redondos, do menor ao maior valor estimado onde há
# pontos, com a vírgula decimal na legenda.
quebras <- pretty(<<RESULTADO>>$extremos$resposta, n = <<FAIXAS>>)
tons    <- colorRampPalette(<<CORES>>)(length(quebras) - 1)
numeros <- format(quebras, decimal.mark = ",", scientific = FALSE, trim = TRUE)
nomes_das_faixas <- paste(head(numeros, -1), "a", tail(numeros, -1))',
  branco = '
# O que fica em branco: o quadro inteiro, com uma folga (parte 1), menos a região cercada pelos
# pontos medidos (parte 2).
branco <- bind_rows(
  tibble(<<PREDITOR_1>> = escala$minimo[1] + c(-0.01, 1.01, 1.01, -0.01) * (escala$maximo[1] - escala$minimo[1]),
         <<PREDITOR_2>> = escala$minimo[2] + c(-0.01, -0.01, 1.01, 1.01) * (escala$maximo[2] - escala$minimo[2]),
         parte = 1),
  mutate(<<RESULTADO>>$regiao, parte = 2)
)',
  pontos = '
# As combinações medidas e quantas observações há em cada uma.
pontos   <- count(<<RESULTADO>>$dados, <<PREDITOR_1>>, <<PREDITOR_2>>)
tamanhos <- unique(round(seq(min(pontos$n), max(pontos$n), length.out = 3)))'
)


# A figura em 3D ---------------------------------------------------------------

# grafico_superficie() ---------------------------------------------------------
#' Que forma tem a resposta a dois preditores?
#'
#' A superfície de resposta em três dimensões: os dois preditores no chão, e a altura é a resposta estimada. Mostra de relance se há um morro, uma sela ou uma rampa. Para ler valores e para o artigo, prefira [grafico_contornos()]: em três dimensões, uma parte pode esconder a outra.
#'
#' **A superfície só aparece na região cercada pelos pontos medidos.** No chão, as mesmas faixas de cor, em curvas. Cada ponto é uma observação, ligada à superfície por uma haste, que é o resíduo: laranja, acima da superfície; branco, abaixo. Os pontos ficam sempre à vista, até os que estariam atrás dela.
#'
#' O losango marca o ponto de máximo ou de mínimo, e só aparece quando se pode relatar, isto é, quando `resultado$conclusao` é `"maximo"` ou `"minimo"`.
#'
#' @param resultado o que modelar_superficie() devolveu
#' @param giro de que lado se olha, em graus, de -180 a 180 (padrão -40); mude até ver bem a forma
#' @param altura de que altura se olha, em graus, de 0 (de lado) a 90 (de cima) (padrão 20)
#' @param rotulo_x,rotulo_y textos dos eixos do chão; sem eles, vão os da análise
#' @param rotulo_cores título da barra de cores e do eixo vertical; sem ele, vai o rótulo da resposta
#' @param titulo título da figura (padrão: sem título)
#' @param explicacao TRUE (padrão) escreve no topo o que cada elemento mostra
#' @param mostrar_ponto TRUE (padrão) marca o máximo ou o mínimo, quando ele se relata
#' @param faixas quantas faixas de cor, aproximadamente (padrão 8)
#' @param cores "ocean" (padrão), "cinza" ou duas ou mais cores, da menor resposta à maior, como c("white", "darkgreen")
#' @param tamanho_texto tamanho base do texto (padrão 12)
#' @param fonte "sans" (padrão; Arial no Windows) ou "serif" (Times New Roman no Windows)
#' @param mostrar_codigo TRUE imprime o código R antes do gráfico
#'
#' @return Devolve a figura, que se desenha ao ser impressa e se grava com [salvar_figuras()]. Ela é feita com persp(), do próprio R, e não com o ggplot2: não aceita ajustes com +.
#'
#' @examples
#' eclosao <- carregar_dados("artemia_eclosao") |>
#'   modelar_superficie(resposta        = eclosao_pct,
#'                      preditores      = c(fotoperiodo_h, temperatura_c),
#'                      rotulo_resposta = "Eclosão (%)",
#'                      rotulos         = c(fotoperiodo_h = "Luz (h/dia)",
#'                                          temperatura_c = "Temperatura (°C)"))
#'
#' eclosao |>
#'   grafico_superficie(giro = -40, altura = 20)
#'
#' # A mesma superfície, vista de outro lado e mais do alto.
#' eclosao |>
#'   grafico_superficie(giro = 30, altura = 35)
#'
#' @concept Relacionar variáveis
#' @export
grafico_superficie <- function(resultado,
                               giro           = -40,
                               altura         = 20,
                               rotulo_x       = NULL,
                               rotulo_y       = NULL,
                               rotulo_cores   = NULL,
                               titulo         = NULL,
                               explicacao     = TRUE,
                               mostrar_ponto  = TRUE,
                               faixas         = 8,
                               cores          = c("ocean", "cinza"),
                               tamanho_texto  = 12,
                               fonte          = c("sans", "serif"),
                               mostrar_codigo = FALSE) {

  # Guardamos o nome do resultado, como o aluno o chamou.
  nome_resultado <- nome_do_objeto(substitute(resultado), padrao = "resultado")
  conferir_resultado(resultado, "clara_superficie",
                     "grafico_superficie() desenha a superfície de modelar_superficie().")

  # Conferimos as escolhas antes de desenhar.
  fonte <- escolher_opcao(fonte, c("sans", "serif"), "fonte")
  conferir_sim_ou_nao(explicacao,     "explicacao")
  conferir_sim_ou_nao(mostrar_ponto,  "mostrar_ponto")
  conferir_sim_ou_nao(mostrar_codigo, "mostrar_codigo")
  conferir_rotulo(rotulo_x, "rotulo_x")
  conferir_rotulo(rotulo_y, "rotulo_y")
  conferir_rotulo(rotulo_cores, "rotulo_cores")
  conferir_rotulo(titulo, "titulo")
  numero_entre <- function(x, menor, maior) {
    is.numeric(x) && length(x) == 1 && !is.na(x) && x >= menor && x <= maior
  }
  if (!numero_entre(giro, -180, 180)) {
    stop("giro aceita um número de -180 a 180, em graus, como -40.", call. = FALSE)
  }
  if (!numero_entre(altura, 0, 90)) {
    stop("altura aceita um número de 0 (de lado) a 90 (de cima), em graus, como 20.", call. = FALSE)
  }
  if (!numero_entre(faixas, 3, 20)) {
    stop("faixas aceita um número de 3 a 20, como 8.", call. = FALSE)
  }
  if (!numero_entre(tamanho_texto, 4, 40)) {
    stop("tamanho_texto aceita um número de 4 a 40, como 12.", call. = FALSE)
  }
  vetor_cores <- cores_da_superficie(cores)

  nomes  <- resultado$nomes
  marcar <- mostrar_ponto && is.element(resultado$conclusao, c("maximo", "minimo"))
  topo   <- c(
    if (!is.null(titulo)) titulo,
    if (explicacao) paste0(
      "Altura e cores: ", nomes$rotulo_resposta, ", pela superfície ajustada, só onde há dados; pontos: observações, ",
      "acima (laranja) ou abaixo (branco) dela; hastes: resíduos; no chão: as mesmas faixas",
      if (marcar) paste0("; losango: ponto de ", resultado$ponto$tipo), ".")
  )
  aspas <- function(x) encodeString(x, quote = "\"")

  t <- trechos_grafico_superficie
  receita <- paste(trimws(c(t$grade, t$cores, t$caixa, t$chao, t$superficie, t$pontos,
                            if (marcar) t$ponto, if (length(topo)) t$topo, t$barra)), collapse = "\n\n")
  receita <- preencher_receita(receita, list(
    RESULTADO    = nome_resultado,
    PREDITOR_1   = nomes$explicadoras[1],
    PREDITOR_2   = nomes$explicadoras[2],
    RESPOSTA     = nomes$resposta,
    ROTULO_X     = aspas(paste0("\n", ou_entao(rotulo_x, nomes$rotulos[[1]]))),
    ROTULO_Y     = aspas(paste0("\n", ou_entao(rotulo_y, nomes$rotulos[[2]]))),
    ROTULO_Z     = aspas(paste0("\n", ou_entao(rotulo_cores, nomes$rotulo_resposta))),
    ROTULO_CORES = aspas(ou_entao(rotulo_cores, nomes$rotulo_resposta)),
    GIRO         = format(giro),
    ALTURA       = format(altura),
    FAIXAS       = faixas,
    CORES        = paste0("c(", paste0("\"", vetor_cores, "\"", collapse = ", "), ")"),
    ESCALA_TEXTO = format(round(tamanho_texto / 12, 2)),
    FAMILIA      = aspas(fonte),
    TOPO         = if (length(topo)) paste0("c(", paste(aspas(topo), collapse = ",\n            "), ")") else "character()",
    TAMANHO_PONTO = if (nrow(resultado$dados) > 60) "0.7" else "1.1"
  ))
  objetos <- rlang::set_names(list(resultado), nome_resultado)
  if (mostrar_codigo) mostrar_receita(resolver_nomes(receita, names(objetos)))
  # persp() desenha na hora e não devolve um gráfico. Guardamos a receita, que
  # roda quando a figura é impressa ou gravada.
  structure(list(receita = receita, objetos = objetos), class = "clara_figura_3d")
}

# As cores de uma escala, da menor resposta à maior, e não uma por grupo.
cores_da_superficie <- function(cores) {
  if (identical(cores, c("ocean", "cinza"))) cores <- "ocean"
  if (length(cores) == 1 && !is.element(cores, c("ocean", "cinza"))) {
    stop("cores aceita \"ocean\", \"cinza\" ou duas ou mais cores, da menor resposta à maior, como ",
         "c(\"white\", \"darkgreen\").", call. = FALSE)
  }
  if (identical(cores, "ocean")) return(c("#EAF4F2", "#62B6B7", "#2E7D8F", "#0F3B5F"))
  if (identical(cores, "cinza")) return(c("grey95", "grey30"))
  escolher_cores(cores)
}

#' @export
print.clara_figura_3d <- function(x, ...) {
  # Se algo falhar no meio do desenho, a vírgula decimal não fica ligada na sessão.
  withr::with_options(list(OutDec = getOption("OutDec")),
                      executar_receita(x$receita, x$objetos, pacotes = character(), mostrar_codigo = FALSE))
  invisible(x)
}

#' @export
plot.clara_figura_3d <- function(x, ...) print(x)

# ggsave(), que salvar_figuras() usa, desenha por grid.draw().
#' @exportS3Method grid::grid.draw
grid.draw.clara_figura_3d <- function(x, recording = TRUE) print(x)

trechos_grafico_superficie <- list(
  grade = '
# A resposta estimada numa grade que cobre a faixa medida dos dois preditores.
escala <- <<RESULTADO>>$escala
lados  <- 201
eixo_x <- seq(escala$minimo[1], escala$maximo[1], length.out = lados)
eixo_y <- seq(escala$minimo[2], escala$maximo[2], length.out = lados)
grade  <- expand.grid(<<PREDITOR_1>> = eixo_x, <<PREDITOR_2>> = eixo_y)
altura <- predict(<<RESULTADO>>$modelo, newdata = grade)

# Fora da região cercada pelos pontos não há dados: ali, nada se desenha. Um ponto está
# dentro quando fica do mesmo lado de todas as bordas (as contas vão de 0 a 1).
de_0_a_1 <- function(valor, eixo) (valor - min(eixo)) / diff(range(eixo))
borda_x  <- de_0_a_1(<<RESULTADO>>$regiao$<<PREDITOR_1>>, eixo_x)
borda_y  <- de_0_a_1(<<RESULTADO>>$regiao$<<PREDITOR_2>>, eixo_y)
grade_x  <- de_0_a_1(grade$<<PREDITOR_1>>, eixo_x)
grade_y  <- de_0_a_1(grade$<<PREDITOR_2>>, eixo_y)
lado <- sapply(seq_along(borda_x), function(i) {
  j <- i %% length(borda_x) + 1
  (borda_x[j] - borda_x[i]) * (grade_y - borda_y[i]) - (borda_y[j] - borda_y[i]) * (grade_x - borda_x[i])
})
dentro <- rowSums(lado < -1e-9) == 0 | rowSums(lado > 1e-9) == 0
altura[!dentro] <- NA
altura <- matrix(altura, lados)',
  cores = '
# As faixas de cor, em números redondos. Cada quadradinho leva a cor da sua altura média,
# e uma linha em cada dez, um pouco mais escura, desenha a malha.
quebras <- pretty(<<RESULTADO>>$extremos$resposta, n = <<FAIXAS>>)
tons    <- colorRampPalette(<<CORES>>)(length(quebras) - 1)
media   <- (altura[-1, -1] + altura[-1, -lados] + altura[-lados, -1] + altura[-lados, -lados]) / 4
faixa   <- cut(media, quebras, labels = FALSE, include.lowest = TRUE)
malha   <- row(media) %% 10 == 1 | col(media) %% 10 == 1
escuros <- rgb(t(col2rgb(tons)) * 0.8, maxColorValue = 255)
pintura <- ifelse(malha, escuros[faixa], tons[faixa])',
  caixa = '
# A caixa, com os eixos. O chão fica abaixo da menor resposta, para caberem as curvas.
opcoes  <- options(OutDec = ",")
margens <- par(no.readonly = TRUE)
# O texto de cima, em linhas que cabem na largura da figura (par("din"), em polegadas).
topo <- strwrap(<<TOPO>>,
                width = max(20, 15 * (par("din")[1] - 1) / <<ESCALA_TEXTO>>))
layout(matrix(1:2, nrow = 1), widths = c(1, lcm(3 * <<ESCALA_TEXTO>>)))
par(mar = c(1.5, 3, length(topo) + 0.5, 0), family = <<FAMILIA>>, cex = <<ESCALA_TEXTO>>)
observada <- <<RESULTADO>>$dados$<<RESPOSTA>>
limites   <- range(quebras, observada)
chao      <- limites[1] - 0.35 * diff(limites)
desenhar  <- function(...) {
  persp(eixo_x, eixo_y, altura, zlim = c(chao, limites[2]), theta = <<GIRO>>, phi = <<ALTURA>>,
        d = 6, expand = 0.8, border = NA, ...)
}
vista <- desenhar(col = NA, ticktype = "detailed", cex.axis = 0.75, cex.lab = 0.95,
                  xlab = <<ROTULO_X>>, ylab = <<ROTULO_Y>>, zlab = <<ROTULO_Z>>)',
  chao = '
# No chão, as curvas de mesma resposta e o contorno da região com dados.
for (curva in contourLines(eixo_x, eixo_y, altura, levels = quebras)) {
  lines(trans3d(curva$x, curva$y, chao, vista), lwd = 1.6,
        col = tons[max(1, which(quebras == curva$level) - 1)])
}
polygon(trans3d(<<RESULTADO>>$regiao$<<PREDITOR_1>>, <<RESULTADO>>$regiao$<<PREDITOR_2>>, chao, vista),
        border = "grey60", lty = "dotted")',
  superficie = '
# A superfície, por cima do chão. A segunda passada fecha as frestas entre os quadradinhos.
for (passada in 1:2) {
  par(new = TRUE)
  desenhar(col = pintura, box = FALSE, axes = FALSE, shade = 0.25, ltheta = -60, lphi = 40)
}',
  pontos = '
# As observações, cada uma ligada à superfície pelo seu resíduo.
estimada <- fitted(<<RESULTADO>>$modelo)
medidas  <- trans3d(<<RESULTADO>>$dados$<<PREDITOR_1>>, <<RESULTADO>>$dados$<<PREDITOR_2>>, observada, vista)
ajuste   <- trans3d(<<RESULTADO>>$dados$<<PREDITOR_1>>, <<RESULTADO>>$dados$<<PREDITOR_2>>, estimada, vista)
segments(medidas$x, medidas$y, ajuste$x, ajuste$y, col = "#E76F51", lwd = 1.3)
points(medidas, pch = 21, cex = <<TAMANHO_PONTO>>, col = "#0B2B45",
       bg = ifelse(observada >= estimada, "#E89B3C", "white"))',
  ponto = '
# O ponto de máximo ou de mínimo, na superfície.
otimo <- <<RESULTADO>>$ponto
points(trans3d(otimo$<<PREDITOR_1>>, otimo$<<PREDITOR_2>>, predict(<<RESULTADO>>$modelo, newdata = otimo), vista),
       pch = 23, cex = 1.9, bg = "#E76F51", col = "#0B2B45", lwd = 1.5)',
  topo = '
mtext(paste(topo, collapse = "\n"), side = 3, line = 0, at = par("usr")[1], adj = 0, padj = 0, cex = 0.8 * <<ESCALA_TEXTO>>, col = "grey30")',
  barra = '
# A barra de cores.
par(mar = c(6, 0.5, 7, 0))
plot.new()
plot.window(xlim = c(0, 4), ylim = range(quebras), xaxs = "i", yaxs = "i")
rect(0, head(quebras, -1), 1, tail(quebras, -1), col = tons, border = "white")
text(1.2, quebras, format(quebras, trim = TRUE), adj = 0, cex = 0.8, xpd = NA)
mtext(<<ROTULO_CORES>>, side = 3, line = 0.6, adj = 0, cex = 0.8 * <<ESCALA_TEXTO>>, font = 2)
layout(1)
par(margens)
options(opcoes)'
)


# As receitas para qualquer análise --------------------------------------------

# Os marcadores que só a superfície usa.
marcadores_superficie <- function(resultado) {
  if (!inherits(resultado, "clara_superficie")) return(NULL)
  nomes <- resultado$nomes
  list(
    ROTULOS    = escrever_nomeados(nomes$rotulos),
    PREDITOR_1 = nomes$explicadoras[1],
    PREDITOR_2 = nomes$explicadoras[2],
    ROTULO_1   = nomes$rotulos[[1]],
    ROTULO_2   = nomes$rotulos[[2]],
    CASAS_ERRO = max(2, 1 - floor(log10(resultado$ajuste$erro_padrao)))
  )
}

receitas_efeito$superficie <- paste0(trecho_limites_do_f, '
# Tamanho de efeito, a partir dos testes F. R²: a fração da variação da
# resposta que a superfície explica. R² parcial: a parte do que o resto do modelo
# deixou sem explicar. Eles não se somam.
testes <- <<RESULTADO>>$testes
r2     <- F_to_eta2(testes$f, df = testes$gl, df_error = testes$gl_residuos, ci = NULL)

# Os limites de Cohen para a regressão múltipla (f² de 0,02; 0,15; 0,35),
# escritos como R²: 0,02; 0,13; 0,26.
tibble(
  medida = c("R² da superfície", "R² parcial da segunda ordem", "R² parcial da interação",
             "R² parcial de <<ROTULO_1>>, inteiro", "R² parcial de <<ROTULO_2>>, inteiro"),
  valor  = r2$Eta2_partial,
  limites_do_f(valor, gl = testes$gl, gl_erro = testes$gl_residuos)
) |>
  mutate(leitura = case_when(
    valor < 0.02 ~ "muito pequeno",
    valor < 0.13 ~ "pequeno",
    valor < 0.26 ~ "médio",
    .default     = "grande"
  ))')

receitas_textos$superficie <- paste0("
", trecho_texto_numeros, '
# Um valor de preditor vai com quatro algarismos.
quatro   <- function(x) sapply(signif(x, 4), format, decimal.mark = ",", scientific = FALSE)
teste_f  <- function(um) paste0("*F*(", um$gl, ", ", um$gl_residuos, ") = ", com_virgula(um$f), "; ", texto_p(um$p))

# 2. As peças do resultado que as frases usam.
alfa         <- <<ALFA>>
rotulos      <- <<ROTULOS>>
amostra      <- <<RESULTADO>>$amostra
faltantes    <- <<RESULTADO>>$faltantes
ajuste       <- <<RESULTADO>>$ajuste
testes       <- split(<<RESULTADO>>$testes, <<RESULTADO>>$testes$teste)
preditores   <- tibble(preditor = names(rotulos), rotulo = unname(rotulos))
coeficientes <- <<RESULTADO>>$coeficientes
ponto        <- <<RESULTADO>>$ponto
conclusao    <- <<RESULTADO>>$conclusao
extremos     <- <<RESULTADO>>$extremos
repeticoes   <- <<RESULTADO>>$repeticoes
falta        <- <<RESULTADO>>$falta_de_ajuste
caminhos     <- <<RESULTADO>>$caminhos
pressupostos <- <<RESULTADO>>$pressupostos
influencia   <- <<RESULTADO>>$influencia
escala       <- <<RESULTADO>>$escala
cobertura    <- <<RESULTADO>>$cobertura
ha_curva     <- testes$segunda_ordem$p < alfa
ha_interacao <- testes$interacao$p < alfa
relata       <- conclusao == "maximo" | conclusao == "minimo"
lugar        <- function(um) paste0("<<ROTULO_1>> = ", quatro(um$<<PREDITOR_1>>), " e <<ROTULO_2>> = ",
                                    quatro(um$<<PREDITOR_2>>))

', trecho_texto_amostra, '

# 4. O teste da superfície inteira.
texto_teste <- paste0(
  "Pela superfície de resposta, com os dois preditores, os seus quadrados e a interação, ",
  if (ajuste$p < alfa) "houve evidência de que <<ROTULO_1>> e <<ROTULO_2>>, em conjunto, acompanham <<ROTULO_RESPOSTA>> (" else
    "não houve evidência de que <<ROTULO_1>> e <<ROTULO_2>>, em conjunto, acompanhem <<ROTULO_RESPOSTA>> (",
  teste_f(testes$modelo), "; R² = ", com_virgula(ajuste$r2, 3), "; R² ajustado = ",
  com_virgula(ajuste$r2_ajustado, 3), ").")

# 5. A curva é necessária? Os três termos de segunda ordem, juntos.
texto_curva <- if (ha_curva) paste0(
  "Os três termos de segunda ordem, testados juntos, melhoraram o ajuste em relação a um plano (",
  teste_f(testes$segunda_ordem), "), e o R² foi de ", com_virgula(ajuste$r2_plano, 3), " para ",
  com_virgula(ajuste$r2, 3), ": a superfície não é plana.") else paste0(
  "Não houve evidência de que os três termos de segunda ordem, juntos, melhorem o ajuste em relação a um plano (",
  teste_f(testes$segunda_ordem), "; o R² foi de ", com_virgula(ajuste$r2_plano, 3), " para ",
  com_virgula(ajuste$r2, 3), "). Um plano, com um coeficiente por preditor, descreve estes dados com menos ",
  "termos. Isso não prova que a relação seja plana.")

# 6. A interação: a curva de um muda com o valor do outro?
texto_interacao <- if (ha_interacao) paste0(
  "Houve interação (", teste_f(testes$interacao), "): o modo como <<ROTULO_RESPOSTA>> muda com <<ROTULO_1>> depende do ",
  "valor de <<ROTULO_2>>, e o contrário também.") else paste0(
  "Não houve evidência de interação (", teste_f(testes$interacao), "), o que não prova que ela não exista.")

# 7. Cada preditor inteiro, com os seus três termos.
de_cada <- tibble(rotulo = unname(rotulos), teste = testes[names(rotulos)]) |>
  mutate(p = sapply(teste, function(um) um$p), numeros = paste0(rotulo, " (", sapply(teste, teste_f), ")"))
contam     <- filter(de_cada, p < alfa)
nao_contam <- filter(de_cada, p >= alfa)
texto_preditores <- str_squish(paste0(
  if (nrow(contam) > 0) paste0("Com os seus três termos juntos, houve evidência de efeito de ", juntar(contam$numeros), ".") else "",
  if (nrow(nao_contam) > 0) paste0(" ", if (nrow(contam) > 0) "Não" else "Com os seus três termos juntos, não",
                                   " houve evidência de efeito de ", juntar(nao_contam$numeros), ".") else ""))

# 8. O ponto estacionário: quando se relata e, se não, por quê.
texto_ponto <- switch(conclusao,
  maximo =, minimo = paste0(
    "O ponto de ", ponto$tipo, " da superfície fica em <<ROTULO_1>> = ", quatro(ponto$<<PREDITOR_1>>), " (IC <<NIVEL>>%: ",
    quatro(ponto$inf_1), " a ", quatro(ponto$sup_1), ") e <<ROTULO_2>> = ", quatro(ponto$<<PREDITOR_2>>), " (IC <<NIVEL>>%: ",
    quatro(ponto$inf_2), " a ", quatro(ponto$sup_2), "). Nele, a média estimada de <<ROTULO_RESPOSTA>> é ",
    com_virgula(ponto$resposta, <<CASAS>>), " (IC <<NIVEL>>%: ", com_virgula(ponto$resposta_inf, <<CASAS>>), " a ",
    com_virgula(ponto$resposta_sup, <<CASAS>>), "). Os limites de cada preditor são os da região de confiança conjunta, ",
    "que cai inteira onde há dados."),
  sem_curva = paste0(
    "Sem evidência de curva, não se relata ponto de máximo nem de mínimo: o cálculo sempre devolve um, mas aqui ele ",
    "descreveria o acaso da amostra."),
  sela = paste0(
    "O ponto estacionário é uma sela (", lugar(ponto), "): a partir dele, <<ROTULO_RESPOSTA>> sobe numa direção e desce na ",
    "outra. Não é um ótimo, e a superfície não tem ponto de máximo nem de mínimo."),
  fora_da_regiao = paste0(
    "O ponto de ", ponto$tipo, " calculado (", lugar(ponto), ") fica fora da região medida, onde não há dados. Ele não se ",
    "relata como ótimo: os dados mostram para que lado a resposta vai, e não onde ela para."),
  impreciso = paste0(
    "O ponto de ", ponto$tipo, " calculado (", lugar(ponto), ") fica entre os dados, mas a sua região de confiança de ",
    "<<NIVEL>>% sai deles: a curva existe, e os dados não dizem com segurança onde ela vira.")
)

# 9. O que se pode dizer: a menor e a maior resposta estimadas onde há pontos.
na_borda <- ponto$tipo == "sela" | !ponto$dentro
texto_extremos <- paste0(
  "Na região medida, a superfície vai de ", com_virgula(extremos$resposta[1], <<CASAS>>), " (", lugar(extremos[1, ]),
  ") a ", com_virgula(extremos$resposta[2], <<CASAS>>), " (", lugar(extremos[2, ]), ").",
  if (na_borda) paste0(" Os dois extremos ficam na borda dos dados: para saber se a resposta continua além dela, é preciso ",
                       "medir ali.") else "")

# 10. A falta de ajuste, quando há repetições de verdade.
texto_falta <- if (!is.null(falta)) {
  numeros <- paste0("*F*(", falta$gl, ", ", falta$gl_repeticoes, ") = ", com_virgula(falta$f), "; ", texto_p(falta$p))
  paste0(
    if (falta$p < alfa) paste0(
      "Houve falta de ajuste (", numeros, "): as médias das combinações se afastam da superfície mais do que as ",
      "repetições variam entre si. A forma quadrática é uma aproximação, e o que se lê nela também.") else paste0(
      "Não houve evidência de falta de ajuste (", numeros, "), o que não prova que a forma quadrática seja a certa."),
    if (falta$gl_repeticoes < 5) paste0(" Com só ", falta$gl_repeticoes, " GL entre as repetições, esse teste detecta pouco.") else "")
} else if (repeticoes$repetidas > 0) {
  paste0("A falta de ajuste não foi testada: há ", repeticoes$repetidas,
         if (repeticoes$repetidas == 1) " linha que repete" else " linhas que repetem",
         " uma combinação já medida, e o teste só vale se forem unidades separadas, como tanques ou lotes diferentes.")
} else {
  "Nenhuma combinação se repete, e por isso a falta de ajuste não pode ser testada."
}

# 11. A equação, na unidade original, e por que não se lê um coeficiente sozinho.
nomes_dos_termos <- c("", "<<ROTULO_1>>", "<<ROTULO_2>>", "<<ROTULO_1>>²", "<<ROTULO_2>>²", "<<ROTULO_1>> × <<ROTULO_2>>")
parcelas <- paste0(if_else(coeficientes$estimativa < 0, " - ", " + "), quatro(abs(coeficientes$estimativa)), " × ",
                   nomes_dos_termos)[-1]
texto_equacao <- paste0("A superfície ajustada foi <<ROTULO_RESPOSTA>> = ", quatro(coeficientes$estimativa[1]),
                        paste(parcelas, collapse = ""), ".")
texto_coeficientes <- paste0(
  "Os coeficientes não se leem um a um: o efeito de <<ROTULO_1>> está em três termos e muda com o valor de <<ROTULO_2>>. ",
  "Quem responde são os testes dos termos juntos e a figura.")

# 12. Tamanho de efeito, nos limites de Cohen.
classe <- case_when(
  ajuste$r2 < 0.02 ~ "muito pequeno",
  ajuste$r2 < 0.13 ~ "pequeno",
  ajuste$r2 < 0.26 ~ "médio",
  .default         = "grande"
)
texto_efeito <- paste0(
  "A superfície explicou ", com_virgula(100 * ajuste$r2, 1), "% da variação de <<ROTULO_RESPOSTA>>, um efeito ", classe,
  " pelos critérios de referência de Cohen, e o erro típico da previsão foi de ",
  com_virgula(ajuste$erro_padrao, <<CASAS_ERRO>>), ". O R² parcial dos termos de segunda ordem foi de ",
  com_virgula(testes$segunda_ordem$r2_parcial, 3), ".")

', trecho_texto_pressupostos, '

', trecho_texto_sinais, '
texto_influencia <- texto_sinais

# 14. As mesmas respostas com o erro robusto e sem a linha de maior Cook.
muda <- function(antes, depois) !is.na(depois) & (antes < alfa) != (depois < alfa)
trocas <- function(i, com) c(
  if (muda(caminhos$p_segunda_ordem[1], caminhos$p_segunda_ordem[i])) paste0(
    "a conclusão sobre a curva muda (de ", texto_p(caminhos$p_segunda_ordem[1]), " para ", texto_p(caminhos$p_segunda_ordem[i]), ")"),
  if (muda(caminhos$p_interacao[1], caminhos$p_interacao[i])) paste0(
    "a conclusão sobre a interação muda (de ", texto_p(caminhos$p_interacao[1]), " para ", texto_p(caminhos$p_interacao[i]), ")"),
  # O lugar do ponto só interessa quando há curva para falar dele.
  if (i == 3 && ha_curva && !is.na(caminhos$tipo[3]) &&
        (caminhos$tipo[3] != caminhos$tipo[1] || relata && !caminhos$dentro[3])) paste0(
    "o ponto estacionário, de ", caminhos$tipo[1], ", passa a ", caminhos$tipo[3],
    if (caminhos$dentro[3]) "" else ", fora da região medida")
)
robusto   <- trocas(2)
sem_linha <- trocas(3)
linha     <- <<RESULTADO>>$dados$linha_da_base[which.max(cooks.distance(<<RESULTADO>>$modelo_codificado))]
texto_caminhos <- if (length(c(robusto, sem_linha)) == 0) paste0(
  "As respostas são as mesmas com o erro padrão robusto (HC3), que dispensa a variância constante, e sem a linha ", linha,
  " da base, a de maior distância de Cook.") else paste0(
  if (length(robusto) > 0) paste0("Com o erro padrão robusto (HC3), que dispensa a variância constante, ", juntar(robusto), ". ") else "",
  if (length(sem_linha) > 0) paste0("Sem a linha ", linha, " da base, a de maior distância de Cook, ", juntar(sem_linha), ". ") else "",
  "Relate os dois resultados.")

# 15. Alerta: o que pede cuidado antes de concluir, do mais grave ao menos.
rejeitou <- function(nome) any(pressupostos$p[pressupostos$teste == nome] < alfa, na.rm = TRUE)
niveis   <- sapply(names(rotulos), function(um) n_distinct(<<RESULTADO>>$dados[[um]]))
avisos <- c(
  if (rejeitou("Durbin-Watson")) paste0(
    "Os resíduos mostraram dependência na ordem das linhas (Durbin-Watson). Observações vizinhas parecidas tornam os ",
    "intervalos e os *p* otimistas; confira o delineamento antes de concluir."),
  if (length(sem_linha) > 0) paste0("Uma linha só, a ", linha, ", muda o que se conclui: confira-a na planilha."),
  if (!is.null(falta) && max(niveis) > 10) paste0(
    "Os preditores têm muitos valores diferentes, como em dados de campo. Confira se as linhas com valores iguais são ",
    "mesmo unidades separadas: medidas quase repetidas variam pouco, e o teste da falta de ajuste acusa qualquer modelo."),
  if (cobertura < 0.5) paste0(
    "Os dois preditores não foram cruzados por inteiro: os pontos ocupam ", com_virgula(100 * cobertura, 0),
    "% do quadro formado pelas duas faixas. No resto, em branco na figura, a superfície não diz nada."),
  if (rejeitou("Tukey")) paste0(
    "Sobrou uma forma que a superfície quadrática não acompanha. Veja-a no gráfico dos resíduos; o logaritmo da ",
    "resposta costuma ajudar em pesos, contagens e capturas."),
  if (rejeitou("Breusch-Pagan")) paste0(
    "A variância dos resíduos mudou com o valor ajustado (Breusch-Pagan). ",
    if (length(robusto) == 0) "Com o erro robusto, porém, as respostas foram as mesmas." else
      "Com o erro robusto, nem todas as respostas se mantêm."),
  if (rejeitou("Shapiro-Wilk")) paste0(
    "Os resíduos se afastaram da normalidade",
    if (amostra$usadas >= 30) "; com 30 ou mais observações, os testes são pouco sensíveis a esse desvio, mas confira no gráfico Q-Q se há valores extremos." else
      ". Avalie o tamanho do desvio no gráfico Q-Q."),
  if (ajuste$gl_residuos < 6) paste0(
    "Sobram só ", ajuste$gl_residuos, " graus de liberdade nos resíduos: o R² sai otimista, e os testes detectam pouco.")
)
texto_alerta <- if (length(avisos)) paste(avisos, collapse = " ") else paste0(
  "Os testes formais não detectaram os desvios examinados, mas o gráfico dos resíduos e o delineamento continuam ",
  "necessários: observações do mesmo tanque, do mesmo lote ou vizinhas não são independentes.")

# 16. O que o modelo não diz.
texto_limites <- paste0(
  "A superfície vale entre os pontos medidos (<<ROTULO_1>>, de ", quatro(escala$minimo[1]), " a ", quatro(escala$maximo[1]),
  "; <<ROTULO_2>>, de ", quatro(escala$minimo[2]), " a ", quatro(escala$maximo[2]), "), e não além deles. Se os valores dos ",
  "preditores foram sorteados num experimento, ela ajuda a escolher uma combinação, que ainda se confirma com um novo ",
  "ensaio. Se vieram do campo, ela descreve onde a resposta foi maior ou menor, e não o que aconteceria se alguém os mudasse.")

# 17. Síntese, notas das tabelas e legenda da figura.
texto_sintese <- paste0(
  "Em ", amostra$usadas, " observações, a superfície explicou ", com_virgula(100 * ajuste$r2, 1),
  "% da variação de <<ROTULO_RESPOSTA>> (", texto_p(ajuste$p), "). ",
  if (ha_curva) paste0("Os termos de segunda ordem foram necessários (", texto_p(testes$segunda_ordem$p), "). ") else
    paste0("Os termos de segunda ordem não acrescentaram o que se pudesse detectar (", texto_p(testes$segunda_ordem$p), "), e um plano basta. "),
  switch(conclusao,
    maximo =, minimo = paste0("O ponto de ", ponto$tipo, " fica em ", lugar(ponto), "."),
    sem_curva      = "Não há ponto ótimo a relatar.",
    sela           = "O ponto estacionário é uma sela: não há ótimo a relatar.",
    fora_da_regiao = paste0("O ponto de ", ponto$tipo, " calculado fica fora dos dados: não há ótimo a relatar."),
    impreciso      = paste0("Os dados não dizem com segurança onde fica o ponto de ", ponto$tipo, ".")))
texto_nota_tabela <- paste0(
  "Cada teste compara a superfície com o modelo sem os termos da linha. Segunda ordem: os dois quadrados e a interação; ",
  "preditor inteiro: o termo dele, o quadrado e a interação. R² parcial: a parte do que o resto do modelo deixou sem ",
  "explicar. Superfície: n = ", ajuste$n, "; R² = ", com_virgula(ajuste$r2, 3), "; R² ajustado = ",
  com_virgula(ajuste$r2_ajustado, 3), "; R² do plano = ", com_virgula(ajuste$r2_plano, 3), ".")
texto_nota_resumo <- paste0(
  "B: coeficiente na unidade original, para a equação. B de -1 a 1: com cada preditor de -1 (menor valor) a 1 (maior), o ",
  "que os torna comparáveis; EP, IC (<<NIVEL>>%) e p são os dessa escala. Os coeficientes não se leem um a um.")
texto_legenda_figura <- paste0(
  "Superfície de resposta de <<ROTULO_RESPOSTA>> em função de <<ROTULO_1>> e <<ROTULO_2>>. As cores são a resposta estimada; ",
  "os pontos, as combinações medidas",
  if (repeticoes$repetidas > 0) ", maiores onde há mais observações" else "", "; em branco, a região sem dados.",
  if (relata) paste0(" O losango é o ponto de ", ponto$tipo, "; a linha tracejada, a sua região de confiança de <<NIVEL>>%.") else "")

# 18. Todas as frases, numa lista com partes nomeadas.
list(
  amostra         = texto_amostra,
  teste           = texto_teste,
  curva           = texto_curva,
  interacao       = texto_interacao,
  preditores      = texto_preditores,
  ponto           = texto_ponto,
  extremos        = texto_extremos,
  falta_de_ajuste = texto_falta,
  coeficientes    = texto_coeficientes,
  equacao         = texto_equacao,
  efeito          = texto_efeito,
  pressupostos    = texto_pressupostos,
  influencia      = texto_influencia,
  caminhos        = texto_caminhos,
  alerta          = texto_alerta,
  limites         = texto_limites,
  sintese         = texto_sintese,
  nota_tabela     = texto_nota_tabela,
  nota_resumo     = texto_nota_resumo,
  legenda_figura  = texto_legenda_figura
) |>
  lapply(as.character)')

# Os resíduos vêm do modelo, como na regressão múltipla.
receitas_residuos$superficie <- gsub("as linhas retas servem", "a superfície serve",
                                     receitas_residuos$regressao_multipla, fixed = TRUE)
receitas_qq$superficie <- receitas_qq$regressao

# As duas tabelas: os testes, em ordem, e os coeficientes nas duas escalas.
receitas_tabela_teste$superficie <- '<<NUMEROS>>

# 2. A tabela dos testes, na ordem em que se leem; a falta de ajuste, se testada,
#    vai na última linha.
falta  <- <<RESULTADO>>$falta_de_ajuste
tabela <- <<RESULTADO>>$testes |>
  mutate(teste = c("Superfície inteira", "Segunda ordem", "Interação", "<<ROTULO_1>>, inteiro", "<<ROTULO_2>>, inteiro")) |>
  bind_rows(if (!is.null(falta)) tibble(teste = "Falta de ajuste", gl = falta$gl, gl_residuos = falta$gl_repeticoes,
                                        f = falta$f, p = falta$p, r2_parcial = NA)) |>
  transmute(Teste        = teste,
            GL           = paste0(gl, "; ", gl_residuos),
            F            = com_virgula(f),
            p            = texto_p(p),
            `R² parcial` = if_else(is.na(r2_parcial), "", com_virgula(r2_parcial, 3)))

# 3. A tabela no tema escolhido.
tabela |>
  <<TEMA>> <<NOTA>>'

receitas_tabela_resumo$superficie <- '<<NUMEROS>>
# Um coeficiente pequeno ganha as casas que mostram dois algarismos dele; na
# unidade original, vão quatro algarismos.
casas_de <- function(x) pmin(pmax(<<CASAS>>, 1 - floor(log10(abs(x)))), 8)
medida   <- function(x, referencia) mapply(com_virgula, x, casas_de(referencia))
quatro   <- function(x) sapply(signif(x, 4), format, decimal.mark = ",", scientific = FALSE)

# 2. Os seis coeficientes, na unidade original e de -1 a 1.
tabela <- <<RESULTADO>>$coeficientes |>
  transmute(Termo         = c("Intercepto", "<<ROTULO_1>>", "<<ROTULO_2>>", "<<ROTULO_1>>²", "<<ROTULO_2>>²",
                              "Interação"),
            B             = quatro(estimativa),
            `B de -1 a 1` = medida(codificado, codificado),
            EP            = medida(ep, codificado),
            IC            = paste(medida(ic_inf, codificado), "a", medida(ic_sup, codificado)),
            p             = texto_p(p))

# 3. A tabela no tema escolhido.
tabela |>
  <<TEMA>> <<NOTA>>'


# Exibição no console ----------------------------------------------------------

#' @export
print.clara_superficie <- function(x, ...) {
  rotulos <- x$nomes$rotulos
  cat("\nSuperfície de resposta:", x$nomes$rotulo_resposta, "em função de", paste(rotulos, collapse = " e "), "\n")
  cat(x$amostra$usadas, "observações")
  if (x$amostra$excluidas > 0) {
    cat(" (", x$amostra$excluidas, " de ", x$amostra$total, " excluídas por falta de alguma variável)", sep = "")
  }
  cat(", em ", x$repeticoes$combinacoes, " combinações\n", sep = "")

  cat("\n# Os testes, em ordem (cada um contra o modelo sem aqueles termos)\n")
  print(x$testes)
  cat("R² = ", formatar_numero(x$ajuste$r2, 3), "; R² ajustado = ", formatar_numero(x$ajuste$r2_ajustado, 3),
      "; R² do plano = ", formatar_numero(x$ajuste$r2_plano, 3), "\n", sep = "")

  if (!is.null(x$falta_de_ajuste)) {
    cat("\n# Falta de ajuste, contra as repetições\n")
    print(x$falta_de_ajuste)
  } else if (x$repeticoes$repetidas > 0) {
    cat("Linhas que repetem uma combinação: ", x$repeticoes$repetidas, ". Se forem unidades separadas (tanques, lotes), ",
        "avaliar_falta_de_ajuste = TRUE testa a falta de ajuste.\n", sep = "")
  }

  cat("\n# O ponto estacionário\n")
  print(x$ponto[c("tipo", x$nomes$explicadoras, "resposta", "dentro", "precisa")])
  cat(c(maximo         = "Máximo, dentro da região medida: pode ser relatado, com a região de confiança.",
        minimo         = "Mínimo, dentro da região medida: pode ser relatado, com a região de confiança.",
        sem_curva      = "Sem evidência de curva: não relate este ponto.",
        sela           = "É uma sela: não há ótimo a relatar.",
        fora_da_regiao = "Fora da região medida: não há ótimo a relatar.",
        impreciso      = "A região de confiança sai dos dados: não se sabe onde está o ótimo.")[[x$conclusao]], "\n")

  cat("\n# Coeficientes (não se leem um a um)\n")
  print(x$coeficientes)

  cat("\n# As mesmas respostas por outros caminhos\n")
  print(x$caminhos)

  cat("\n# Pressupostos\n")
  print(x$pressupostos)

  cat("\n# Influência\n")
  if (nrow(x$influencia) == 0) {
    cat("Nenhuma observação passou dos limites de resíduo, alavancagem ou Cook.\n")
  } else {
    print(x$influencia)
    cat("Sinais para conferir na planilha, não para apagar linhas.\n")
  }

  cat("\nPartes do resultado: $testes $ajuste $ponto $conclusao $extremos $coeficientes $repeticoes",
      "$falta_de_ajuste $caminhos $pressupostos $influencia $escala $cobertura $regiao $regiao_do_ponto",
      "$amostra $faltantes $dados $modelo $modelo_codificado\n")
  invisible(x)
}
