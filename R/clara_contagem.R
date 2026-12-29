# =============================================================================
#  ClaRa: as contagens
# =============================================================================
#
#  modelar_contagem(), para uma resposta que é uma contagem (parasitos num
#  peixe, larvas num arrasto): familia = "poisson" ou
#  "binomial_negativa". Aqui moram a análise, as figuras (grafico_medias() com
#  categorias, grafico_dispersao() com um preditor numérico), as receitas que
#  as funções para qualquer análise usam e o relatório no console.
# =============================================================================


# As contagens -----------------------------------------------------------------
#
# Pergunta: a contagem muda com o preditor?
# Uma contagem é um número inteiro, nunca é negativa e varia mais quando a
# média é maior. A regressão de Poisson supõe que a variância é igual à média;
# a binomial negativa aceita uma variância maior, a regra na pesca e na
# aquicultura. As duas modelam o logaritmo da contagem média, e por isso o
# efeito é uma multiplicação: a razão de taxas (RT).

# modelar_contagem() -----------------------------------------------------------
#' A contagem muda com o grupo ou com o preditor?
#'
#' Uma contagem é um número inteiro, que nunca é negativo: parasitos num peixe, larvas num arrasto, espécies num quadrado. Esta função ajusta uma regressão de contagens. O preditor pode ser numérico ou de categorias. As contagens não têm variância constante nem distribuição normal, e por isso a reta não serve a elas.
#'
#' - `familia = "poisson"`: supõe que a variância é igual à média;
#' - `familia = "binomial_negativa"`: aceita uma variância maior que a média, a regra nas contagens da pesca. Usar o Poisson nesse caso (superdispersão) dá um p pequeno demais.
#'
#' A família vai sempre escrita: `$caminhos` mostra as duas lado a lado, e os textos avisam quando a escolhida não serve, mas a ClaRa não escolhe. O efeito é a razão de taxas (RT): por quanto a contagem média se multiplica. Quando o esforço, a área ou o volume muda de uma linha para outra, ele entra em `esforco = `, com o valor medido, e as estimativas saem por unidade de esforço; a resposta continua a ser a contagem bruta, e nunca a CPUE. `ajustar_por = ` desconta o efeito de uma segunda coluna. Para uma proporção com total conhecido (ovos eclodidos entre os incubados), a pergunta é outra: veja [comparar_proporcoes()].
#'
#' Se a resposta é uma medida, como o peso, use [comparar_medias()] ou [relacionar_variaveis()]; se só tem dois valores, presença ou ausência, [prever_ocorrencia()].
#'
#' @param dados a tabela, com uma linha por observação
#' @param resposta a coluna com a contagem bruta
#' @param preditor a coluna que se quer relacionar com a contagem: de categorias (espécie, local) ou numérica (dose, comprimento)
#' @param familia sempre escrita: "poisson" (variância igual à média) ou "binomial_negativa" (variância maior que a média)
#' @param esforco a coluna com o esforço, a área ou o volume de cada linha (horas de arrasto, m², litros), maior que zero e sem transformar; sem ela (NULL, o padrão), todas as linhas têm o mesmo esforço
#' @param ajustar_por uma segunda coluna, numérica ou de categorias, cujo efeito se desconta (local, comprimento)
#' @param rotulo_resposta como chamar a contagem nos gráficos e nos textos (ex.: "Parasitos por peixe"); sem ele, vai o nome da coluna
#' @param rotulo_preditor como chamar o preditor nos gráficos e nos textos (ex.: "Espécie"); sem ele, vai o nome da coluna
#' @param rotulo_esforco a unidade do esforço, no singular, como em "taxa por ..." (ex.: "hora de arrasto")
#' @param rotulo_ajuste como chamar a coluna de ajustar_por nos textos e nas tabelas; sem ele, vai o nome da coluna
#' @param confianca nível de confiança dos intervalos (padrão 0.95); a significância dos testes é 1 - confianca
#' @param mostrar_codigo TRUE imprime o código R antes do resultado
#'
#' @return Devolve uma lista. Cada parte se abre com $:
#'
#' - `resultado$teste`: o teste da razão de verossimilhança de cada termo
#' - `resultado$coeficientes`: os coeficientes na escala do logaritmo e a razão de taxas, com o intervalo de confiança
#' - `resultado$resumo`: a contagem média (ou a taxa) estimada em cada categoria, com o intervalo e a letra; com um preditor numérico, no menor valor, na mediana e no maior
#' - `resultado$pares`: as razões de taxas entre as categorias, duas a duas (Tukey, com três ou mais)
#' - `resultado$caminhos` e `resultado$familias`: as duas famílias lado a lado e o teste entre elas
#' - `resultado$pressupostos` e `resultado$zeros`: a dispersão e os zeros, comparados com 1000 sorteios do próprio modelo
#' - `resultado$ajuste`, `$influencia`, `$amostra`, `$dados` e `$modelo`: o ajuste do modelo inteiro, as observações que merecem conferência, a contagem delas, as usadas na análise e o modelo do R; os dados trazem `esperada` e `residuo` (quantílico)
#'
#' @references
#' Dunn, P. K.; Smyth, G. K. (1996). Randomized quantile residuals. *Journal of Computational and Graphical Statistics*, 5(3), 236-244.
#'
#' @examples
#' # Contagem: as duas espécies de molinésia têm o mesmo número de parasitos,
#' # descontado o local da coleta?
#' carregar_dados("molinesias_parasitos") |>
#'   modelar_contagem(resposta    = parasitos_total_n,
#'                    preditor    = especie,
#'                    familia     = "binomial_negativa",
#'                    ajustar_por = local)
#'
#' @concept Relacionar variáveis
#' @export
modelar_contagem <- function(dados,
                             resposta        = NULL,
                             preditor        = NULL,
                             familia         = NULL,
                             esforco         = NULL,
                             ajustar_por     = NULL,
                             rotulo_resposta = NULL,
                             rotulo_preditor = NULL,
                             rotulo_esforco  = NULL,
                             rotulo_ajuste   = NULL,
                             confianca       = 0.95,
                             mostrar_codigo  = FALSE) {

  # Guardamos o nome da tabela e os das colunas, como o aluno os escreveu.
  nome_dados      <- nome_do_objeto(substitute(dados), padrao = "dados")
  coluna_resposta <- coluna_opcional(rlang::enquo(resposta))
  coluna_preditor <- coluna_opcional(rlang::enquo(preditor))
  coluna_esforco  <- coluna_opcional(rlang::enquo(esforco))
  coluna_ajuste   <- coluna_opcional(rlang::enquo(ajustar_por))
  if (is.null(coluna_resposta) || is.null(coluna_preditor)) {
    stop("modelar_contagem() precisa da contagem, em resposta =, e do preditor, em preditor =.",
         call. = FALSE)
  }

  # Conferimos as colunas e as escolhas antes de calcular.
  conferir_familia(familia)
  conferir_colunas_contagem(dados, coluna_resposta, coluna_preditor, coluna_esforco, coluna_ajuste)
  conferir_rotulo(rotulo_resposta, "rotulo_resposta")
  conferir_rotulo(rotulo_preditor, "rotulo_preditor")
  conferir_rotulo(rotulo_esforco, "rotulo_esforco")
  conferir_rotulo(rotulo_ajuste, "rotulo_ajuste")
  if (is.null(coluna_esforco) && !is.null(rotulo_esforco)) {
    stop("rotulo_esforco só vale com esforco =, a coluna do esforço, da área ou do volume.",
         call. = FALSE)
  }
  if (is.null(coluna_ajuste) && !is.null(rotulo_ajuste)) {
    stop("rotulo_ajuste só vale com ajustar_por =, a coluna cujo efeito se desconta.",
         call. = FALSE)
  }

  # Sem variação além da que o Poisson espera, a binomial negativa não tem o
  # que ajustar: a receita fica só com o Poisson.
  colunas    <- c(coluna_resposta, coluna_preditor, coluna_esforco, coluna_ajuste)
  completas  <- dados[stats::complete.cases(as.data.frame(dados)[colunas]), , drop = FALSE]
  dispersao  <- dispersao_do_poisson(completas, coluna_resposta, coluna_preditor,
                                     coluna_esforco, coluna_ajuste)
  com_as_duas <- dispersao$tem_binomial
  if (familia == "binomial_negativa" && !com_as_duas) {
    stop("Estas contagens não variam mais do que o Poisson espera (dispersão de Pearson de ",
         formatar_numero(dispersao$valor), "; o Poisson espera 1), e a binomial negativa não ",
         "tem superdispersão para estimar. Use familia = \"poisson\".", call. = FALSE)
  }

  # O preditor é numérico (uma dose, uma temperatura) ou de categorias.
  numerico <- is.numeric(dados[[coluna_preditor]])
  tres_ou_mais <- !numerico && dplyr::n_distinct(completas[[coluna_preditor]]) > 2
  v <- trechos_da_contagem

  # Trocamos os marcadores da receita: primeiro os trechos, que também têm
  # marcadores; depois os nomes desta análise.
  receita <- preencher_receita(receita_contagem, list(
    CATEGORIAS  = if (numerico) v$preditor_numerico else v$preditor_categorias,
    MODELOS     = if (com_as_duas) v$dois_modelos else v$um_modelo,
    TAXAS       = if (numerico) v$taxas_numerico else v$taxas_categorias
  ))
  receita <- preencher_receita(receita, list(
    LETRAS = if (tres_ou_mais) v$letras_tukey else v$letras_duas
  ))
  # Sem esforço, a coluna dele não entra no resumo.
  receita <- gsub("<<SOMA_ESFORCO>>", if (is.null(coluna_esforco)) "" else
    paste0("esforco   = sum(", coluna_esforco, "),\n            "), receita, fixed = TRUE)
  receita <- preencher_receita(receita, list(
    MODELO_ESCOLHIDO = if (familia == "poisson") "modelo_poisson" else "modelo_binomial",
    ACUMULADA        = acumulada_da_familia[[familia]]
  ))
  receita <- preencher_receita(receita, list(
    FORMULA   = paste0(coluna_resposta, " ~ ", if (!is.null(coluna_ajuste)) paste(coluna_ajuste, "+ "),
                       coluna_preditor,
                       if (!is.null(coluna_esforco)) paste0(" + offset(log(", coluna_esforco, "))")),
    SEM_FALTAS = paste0("!is.na(", colunas, ")", collapse = ", "),
    OBSERVADA = if (is.null(coluna_esforco)) paste0("mean(", coluna_resposta, ")") else
      paste0("sum(", coluna_resposta, ") / sum(", coluna_esforco, ")"),
    DADOS     = nome_dados,
    RESPOSTA  = coluna_resposta,
    PREDITOR  = coluna_preditor,
    CONFIANCA = confianca,
    ALFA      = 1 - confianca
  ))

  # Rodamos a receita, mostrando o código antes, se o aluno pediu. O MASS vem
  # primeiro porque também tem um select(): vale o do dplyr, carregado depois.
  resultado <- executar_receita(
    receita        = receita,
    objetos        = rlang::set_names(list(dados), nome_dados),
    pacotes        = c("MASS", "emmeans", "multcompView", "broom", "dplyr"),
    mostrar_codigo = mostrar_codigo
  )

  # Anotamos no resultado o que foi analisado; as outras funções vão precisar.
  resultado$nomes <- list(
    dados           = nome_dados,
    resposta        = coluna_resposta,
    preditor        = coluna_preditor,
    esforco         = coluna_esforco,
    ajuste          = coluna_ajuste,
    familia         = familia,
    numerico        = numerico,
    rotulo_resposta = ou_entao(rotulo_resposta, coluna_resposta),
    rotulo_preditor = ou_entao(rotulo_preditor, coluna_preditor),
    rotulo_esforco  = ou_entao(rotulo_esforco, if (!is.null(coluna_esforco)) paste("unidade de", coluna_esforco)),
    rotulo_ajuste   = ou_entao(rotulo_ajuste, coluna_ajuste),
    confianca       = confianca,
    analise         = "contagem"
  )
  structure(resultado, class = "clara_contagem")
}

# A família não tem padrão: a ClaRa mostra as duas lado a lado, sem escolher.
conferir_familia <- function(familia) {
  if (!is.character(familia) || length(familia) != 1 ||
      !is.element(familia, c("poisson", "binomial_negativa"))) {
    stop("familia aceita só \"poisson\" (a variância da contagem é igual à média) ou ",
         "\"binomial_negativa\" (a variância é maior que a média).", call. = FALSE)
  }
}

# Confere se as colunas servem para uma regressão de contagens. Cada mensagem
# diz o que fazer quando a resposta não é uma contagem.
conferir_colunas_contagem <- function(dados, resposta, preditor, esforco, ajuste) {
  colunas <- c(resposta, preditor, esforco, ajuste)
  faltam  <- setdiff(colunas, names(dados))
  if (length(faltam) > 0) {
    stop("Coluna não encontrada nos dados: ", toString(faltam), call. = FALSE)
  }
  if (any(make.names(colunas) != colunas)) {
    stop("Use nomes de coluna sem espaços nem símbolos, como peso_g. Renomeie com rename().",
         call. = FALSE)
  }
  if (anyDuplicated(colunas)) {
    stop("A resposta, o preditor, o esforço e o ajuste precisam ser colunas diferentes.",
         call. = FALSE)
  }
  completas <- stats::complete.cases(as.data.frame(dados)[colunas])
  y <- dados[[resposta]][completas]
  if (!is.numeric(y)) {
    stop("A contagem precisa ser numérica. Confira o tipo da coluna no preparo.", call. = FALSE)
  }
  if (length(y) < 6) {
    stop("A regressão de contagens precisa de pelo menos 6 observações completas.", call. = FALSE)
  }
  if (any(!is.finite(y)) || any(y < 0) || any(abs(y - round(y)) > 1e-8)) {
    stop("A resposta ", resposta, " tem valores que não são contagens (com decimais ou ",
         "negativos). Uma contagem é um número inteiro, como 0, 3 ou 12. Se for uma CPUE ou ",
         "uma densidade, use a contagem bruta como resposta e o esforço, a área ou o volume em ",
         "esforco =. Se for uma medida, como peso, use comparar_medias() ou a regressão linear.",
         call. = FALSE)
  }
  if (sum(y) == 0) stop("Todas as contagens são zero: não há o que comparar.", call. = FALSE)
  if (dplyr::n_distinct(y) < 2) {
    stop("A contagem tem um valor só; sem variação nela, não há o que explicar.", call. = FALSE)
  }
  if (all(y <= 1)) {
    stop("A resposta só tem 0 e 1: é presença ou ausência, e não uma contagem. Use ",
         "prever_ocorrencia() ou comparar_proporcoes().", call. = FALSE)
  }
  if (!is.null(esforco)) {
    e <- dados[[esforco]][completas]
    if (!is.numeric(e) || any(!is.finite(e)) || any(e <= 0)) {
      stop("O esforço (", esforco, ") precisa ser numérico e maior que zero em todas as linhas. ",
           "Escreva o valor medido (horas, m², litros); o logaritmo é a ClaRa que calcula.",
           call. = FALSE)
    }
  }
  for (coluna in c(preditor, ajuste)) {
    x <- dados[[coluna]][completas]
    if (dplyr::n_distinct(x) < 2) {
      stop(coluna, " tem um valor só nas linhas completas; não há o que comparar.", call. = FALSE)
    }
    if (is.numeric(x)) next
    tamanhos <- table(as.character(x))
    if (coluna == preditor && any(tamanhos < 3)) {
      stop("Cada categoria de ", coluna, " precisa de pelo menos 3 observações. Com menos: ",
           toString(names(tamanhos)[tamanhos < 3]), ".", call. = FALSE)
    }
    somas <- tapply(y, as.character(x), sum)
    if (any(somas == 0)) {
      stop("Todas as contagens são zero em ", coluna, " = ", toString(names(somas)[somas == 0]),
           ". Sem nenhum indivíduo contado, a razão de taxas não tem estimativa. Descreva essa ",
           "categoria no texto e tire-a do modelo no preparo, com filter().", call. = FALSE)
    }
  }
  if (!is.null(ajuste)) {
    termos <- stats::model.matrix(stats::reformulate(c(ajuste, preditor)),
                                  as.data.frame(dados)[completas, ])
    if (qr(termos)$rank < ncol(termos)) {
      stop(preditor, " e ", ajuste, " estão confundidos: um determina o outro nestes dados, e ",
           "não há como separar os seus efeitos. Fique com um deles.", call. = FALSE)
    }
    if (nrow(termos) - ncol(termos) < 3) {
      stop("Há poucas observações para tantos termos. Tire ajustar_por = ou reúna mais dados.",
           call. = FALSE)
    }
  }
}

# A dispersão de Pearson no Poisson, e se a binomial negativa se ajusta.
dispersao_do_poisson <- function(dados, resposta, preditor, esforco, ajuste) {
  formula <- stats::reformulate(
    c(ajuste, preditor, if (!is.null(esforco)) paste0("offset(log(", esforco, "))")), resposta)
  modelo <- suppressWarnings(stats::glm(formula, family = stats::poisson(), data = dados))
  valor  <- sum(stats::residuals(modelo, type = "pearson")^2) / stats::df.residual(modelo)
  ajusta <- valor > 1 && !inherits(
    try(suppressWarnings(MASS::glm.nb(formula, data = dados)), silent = TRUE), "try-error")
  list(valor = valor, tem_binomial = ajusta)
}

# A probabilidade acumulada de cada família, para os resíduos quantílicos.
acumulada_da_familia <- list(
  poisson           = "ppois(contagem, lambda = esperada)",
  binomial_negativa = "pnbinom(contagem, mu = esperada, size = modelo$theta)"
)


# A receita das contagens ------------------------------------------------------

receita_contagem <- "
# 1. As observações da análise: só as linhas completas. linha_da_base guarda
#    a posição de cada uma na tabela original.
dados_analise <- <<DADOS>> |>
  mutate(linha_da_base = row_number()) |>
  filter(<<SEM_FALTAS>>)
<<CATEGORIAS>>

amostra <- tibble(
  total     = nrow(<<DADOS>>),
  usadas    = nrow(dados_analise),
  excluidas = total - usadas,
  contados  = sum(dados_analise$<<RESPOSTA>>),
  zeros     = sum(dados_analise$<<RESPOSTA>> == 0)
)

# 2. O modelo. As duas famílias descrevem o logaritmo da contagem média.
<<MODELOS>>

# O modelo escolhido na chamada: é dele que saem os resultados.
modelo <- <<MODELO_ESCOLHIDO>>

# 3. O teste de cada termo, pela razão de verossimilhança: quanto o modelo
#    piora quando só aquele termo sai (Tipo II).
teste <- drop1(modelo, test = \"LRT\") |>
  as_tibble(rownames = \"termo\") |>
  filter(termo != \"<none>\") |>
  transmute(termo, qui2 = LRT, gl = Df, p = `Pr(>Chi)`)

# 4. Os coeficientes, na escala do logaritmo. A razão de taxas (RT),
#    exp(estimativa), diz por quanto a contagem média se multiplica: 1 = nada
#    muda; 2 = o dobro; 0,5 = a metade. O intervalo é o de Wald.
z_critico <- qnorm(1 - <<ALFA>> / 2)
termos    <- c(\"intercepto\", labels(terms(modelo)))

coeficientes <- tidy(modelo) |>
  mutate(variavel  = termos[attr(model.matrix(modelo), \"assign\") + 1],
         categoria = if_else(variavel == \"intercepto\", \"\",
                             substring(term, nchar(variavel) + 1))) |>
  transmute(
    variavel, categoria,
    estimativa  = unname(estimate),
    ep          = std.error,
    z           = statistic,
    p           = p.value,
    razao_taxas = if_else(variavel == \"intercepto\", NA, exp(estimativa)),
    ic_inf      = if_else(variavel == \"intercepto\", NA, exp(estimativa - z_critico * ep)),
    ic_sup      = if_else(variavel == \"intercepto\", NA, exp(estimativa + z_critico * ep))
  )

# 5. As contagens médias (ou taxas, com esforço) que o modelo estima, com o
#    intervalo de confiança.
<<TAXAS>>

# 6. O ajuste do modelo inteiro. A dispersão de Pearson perto de 1 diz que os
#    dados variam o que o modelo espera; D² é a fração do desvio explicada.
ajuste <- tibble(
  n         = nobs(modelo),
  aic       = AIC(modelo),
  dispersao = sum(residuals(modelo, type = \"pearson\")^2) / df.residual(modelo),
  gl        = df.residual(modelo),
  d2        = 1 - deviance(modelo) / modelo$null.deviance
)

# 7. O que o modelo diz dos dados? Sorteamos 1000 conjuntos do próprio modelo e
#    vemos se a dispersão e os zeros observados caberiam entre eles.
dados_analise <- dados_analise |>
  mutate(esperada = fitted(modelo))

sorteios  <- as.matrix(simulate(modelo, nsim = 1000, seed = 1))
variancia <- modelo$family$variance(dados_analise$esperada)

dispersao_sorteada <- colMeans((sorteios - dados_analise$esperada)^2 / variancia)
zeros_sorteados    <- colSums(sorteios == 0)

# A probabilidade de uma contagem até este valor, segundo o modelo. Somando a
# do zero em todas as linhas, temos quantos zeros ele espera.
acumulada <- function(contagem, esperada) {
  <<ACUMULADA>>
}

zeros <- tibble(
  observados = amostra$zeros,
  esperados  = sum(acumulada(0, dados_analise$esperada)),
  p          = (sum(zeros_sorteados >= observados) + 1) / 1001
)

pressupostos <- tibble(
  pressuposto = c(\"Variação das contagens\", \"Quantidade de zeros\", \"Poisson ou binomial negativa\"),
  teste       = c(\"Dispersão de Pearson, por simulação\", \"Zeros observados, por simulação\",
                  \"Razão de verossimilhança\"),
  estatistica = c(ajuste$dispersao, zeros$observados, familias$qui2),
  p           = c((sum(dispersao_sorteada >= ajuste$dispersao) + 1) / 1001, zeros$p, familias$p)
) |>
  mutate(leitura = case_when(
    teste == \"Razão de verossimilhança\" & p < <<ALFA>> ~ \"há superdispersão: a binomial negativa descreve melhor\",
    teste == \"Razão de verossimilhança\"               ~ \"sem evidência de superdispersão: o Poisson basta\",
    pressuposto == \"Variação das contagens\" & p < <<ALFA>> ~ \"variam mais do que o modelo espera\",
    pressuposto == \"Variação das contagens\" & p > 1 - <<ALFA>> ~ \"variam menos do que o modelo espera\",
    pressuposto == \"Variação das contagens\" ~ \"compatível com o modelo\",
    p < <<ALFA>> ~ \"há mais zeros do que o modelo espera\",
    .default    = \"compatível com o modelo\"
  ))

# 8. Os resíduos quantílicos: onde cada contagem cai na distribuição que o
#    modelo prevê para ela, na escala da normal. Como a contagem anda aos
#    saltos, sorteia-se um ponto dentro do salto. Se o modelo serve, eles
#    seguem a normal, também com muitos zeros.
set.seed(1)
dados_analise <- dados_analise |>
  mutate(
    sorteio = runif(n(), acumulada(<<RESPOSTA>> - 1, esperada), acumulada(<<RESPOSTA>>, esperada)),
    residuo = qnorm(pmin(pmax(sorteio, 1e-10), 1 - 1e-10))
  ) |>
  select(-sorteio)

# 9. Influência: resíduo acima de 3 ou distância de Cook acima de 4/n. São
#    sinais para conferir na planilha, nunca ordens para apagar linhas.
influencia <- dados_analise |>
  mutate(cook            = cooks.distance(modelo),
         residuo_extremo = abs(residuo) > 3,
         cook_alto       = cook > 4 / n()) |>
  filter(residuo_extremo | cook_alto) |>
  select(linha_da_base, <<PREDITOR>>, <<RESPOSTA>>, esperada, residuo, cook,
         residuo_extremo, cook_alto)

# 10. Tudo junto, numa lista com partes nomeadas.
list(
  teste        = teste,
  coeficientes = coeficientes,
  resumo       = resumo,
  pares        = pares,
  curva        = curva,
  ajuste       = ajuste,
  caminhos     = caminhos,
  familias     = familias,
  pressupostos = pressupostos,
  zeros        = zeros,
  influencia   = influencia,
  amostra      = amostra,
  dados        = dados_analise,
  modelo       = modelo
)"

trechos_da_contagem <- list(
  preditor_categorias = "
# As categorias como fator, na ordem delas; a primeira é a de referência.
dados_analise <- dados_analise |>
  mutate(<<PREDITOR>> = droplevels(as.factor(<<PREDITOR>>)))",
  preditor_numerico = "",

  dois_modelos = "#    O Poisson supõe variância igual à média. A binomial negativa acrescenta
#    um parâmetro, θ (theta): variância = média + média² / θ. Quanto menor o θ,
#    mais os dados variam além do Poisson. Quando θ é muito grande, as duas
#    coincidem e o R avisa que parou de procurar: o suppressWarnings() cala isso.
modelo_poisson  <- glm(<<FORMULA>>,
                       family = poisson, data = dados_analise)
modelo_binomial <- glm.nb(<<FORMULA>>,
                          data = dados_analise) |>
  suppressWarnings()

# As duas lado a lado, com o teste do preditor em cada uma: assim se vê o que a
# escolha da família muda na conclusão.
resumir_familia <- function(modelo, familia) {
  linha   <- drop1(modelo, test = \"LRT\")[\"<<PREDITOR>>\", ]
  ultimo  <- tail(coef(summary(modelo)), 1)   # o coeficiente do preditor
  uma_so  <- linha$Df == 1                    # com 3 ou mais categorias, há várias razões
  tibble(
    familia     = familia,
    dispersao   = sum(residuals(modelo, type = \"pearson\")^2) / df.residual(modelo),
    aic         = AIC(modelo),
    qui2        = linha$LRT,
    gl          = linha$Df,
    p           = linha$`Pr(>Chi)`,
    razao_taxas = if (uma_so) exp(ultimo[, 1]) else NA,
    ic_inf      = if (uma_so) exp(ultimo[, 1] - qnorm(1 - <<ALFA>> / 2) * ultimo[, 2]) else NA,
    ic_sup      = if (uma_so) exp(ultimo[, 1] + qnorm(1 - <<ALFA>> / 2) * ultimo[, 2]) else NA
  )
}
caminhos <- bind_rows(
  resumir_familia(modelo_poisson,  \"poisson\"),
  resumir_familia(modelo_binomial, \"binomial_negativa\")
)

# O teste entre as duas: a binomial negativa descreve melhor os dados? O p vai
# pela metade porque o Poisson fica na borda (θ infinito) da binomial negativa.
familias <- tibble(
  dispersao_poisson = caminhos$dispersao[1],
  theta             = modelo_binomial$theta,
  aic_poisson       = AIC(modelo_poisson),
  aic_binomial      = AIC(modelo_binomial),
  qui2              = max(0, 2 * as.numeric(logLik(modelo_binomial) - logLik(modelo_poisson))),
  p                 = pchisq(qui2, df = 1, lower.tail = FALSE) / 2
)",
  um_modelo = "#    O Poisson supõe variância igual à média. Aqui as contagens não variam
#    mais do que isso, e a binomial negativa, que serve à superdispersão, não
#    teria o que estimar.
modelo_poisson <- glm(<<FORMULA>>,
                      family = poisson, data = dados_analise)

linha    <- drop1(modelo_poisson, test = \"LRT\")[\"<<PREDITOR>>\", ]
ultimo   <- tail(coef(summary(modelo_poisson)), 1)   # o coeficiente do preditor
uma_so   <- linha$Df == 1                            # com 3 ou mais categorias, há várias razões
caminhos <- tibble(
  familia     = \"poisson\",
  dispersao   = sum(residuals(modelo_poisson, type = \"pearson\")^2) / df.residual(modelo_poisson),
  aic         = AIC(modelo_poisson),
  qui2        = linha$LRT,
  gl          = linha$Df,
  p           = linha$`Pr(>Chi)`,
  razao_taxas = if (uma_so) exp(ultimo[, 1]) else NA,
  ic_inf      = if (uma_so) exp(ultimo[, 1] - qnorm(1 - <<ALFA>> / 2) * ultimo[, 2]) else NA,
  ic_sup      = if (uma_so) exp(ultimo[, 1] + qnorm(1 - <<ALFA>> / 2) * ultimo[, 2]) else NA
)
familias <- tibble(
  dispersao_poisson = caminhos$dispersao,
  theta             = NA_real_,
  aic_poisson       = AIC(modelo_poisson),
  aic_binomial      = NA_real_,
  qui2              = 0,
  p                 = 1
)",

  taxas_categorias = "#    offset = 0 é o logaritmo de 1: a estimativa sai para uma unidade de esforço.
medias <- emmeans(modelo, ~ <<PREDITOR>>, type = \"response\", offset = 0, level = <<CONFIANCA>>)
# O emmeans chama a estimativa de rate no Poisson e de response na binomial negativa.
estimativas <- summary(medias) |>
  as_tibble() |>
  rename(media = any_of(c(\"rate\", \"response\")), ic_inf = asymp.LCL, ic_sup = asymp.UCL)

# As categorias duas a duas, como razões de taxas (categoria / contra); com três
# ou mais, o p e o intervalo levam o ajuste de Tukey. O emmeans lista os pares
# na ordem 2/1, 3/1, 3/2, 4/1..., a do triângulo de cima de uma matriz.
categorias <- levels(dados_analise$<<PREDITOR>>)
ordem      <- which(upper.tri(diag(length(categorias))), arr.ind = TRUE)
pares <- pairs(medias, reverse = TRUE, adjust = \"tukey\") |>
  summary(infer = TRUE, level = <<CONFIANCA>>) |>
  as_tibble() |>
  transmute(categoria = categorias[ordem[, \"col\"]], contra = categorias[ordem[, \"row\"]],
            razao_taxas = ratio,
            ic_inf = asymp.LCL, ic_sup = asymp.UCL, z = z.ratio, p_ajustado = p.value)
<<LETRAS>>

# O que se contou em cada categoria, ao lado do que o modelo estima.
resumo <- dados_analise |>
  group_by(<<PREDITOR>>) |>
  summarise(n         = n(),
            contados  = sum(<<RESPOSTA>>),
            <<SOMA_ESFORCO>>zeros     = sum(<<RESPOSTA>> == 0),
            observada = <<OBSERVADA>>) |>
  bind_cols(estimativas |> select(media, ic_inf, ic_sup)) |>
  mutate(letra = unname(letras[as.character(<<PREDITOR>>)]))
curva <- NULL",
  letras_duas = "
# As letras: com duas categorias, vale o teste da razão de verossimilhança.
p_preditor <- teste$p[teste$termo == \"<<PREDITOR>>\"]
maior      <- which.max(estimativas$media)
letras     <- setNames(rep(\"a\", 2), categorias)
if (p_preditor < <<ALFA>>) letras[-maior] <- \"b\"",
  letras_tukey = "
# As letras: categorias com a mesma letra não diferem. Saem da matriz dos p,
# com as categorias da maior para a menor contagem média.
matriz_p <- matrix(1, length(categorias), length(categorias),
                   dimnames = list(categorias, categorias))
matriz_p[upper.tri(matriz_p)] <- pares$p_ajustado
matriz_p[lower.tri(matriz_p)] <- t(matriz_p)[lower.tri(matriz_p)]
da_maior <- categorias[order(estimativas$media, decreasing = TRUE)]
letras   <- multcompLetters(matriz_p[da_maior, da_maior], threshold = <<ALFA>>)$Letters",

  taxas_numerico = "#    offset = 0 é o logaritmo de 1: a estimativa sai para uma unidade de esforço.
estimar_em <- function(valores) {
  emmeans(modelo, ~ <<PREDITOR>>, at = list(<<PREDITOR>> = valores),
          type = \"response\", offset = 0, level = <<CONFIANCA>>) |>
    summary() |>
    as_tibble() |>
    select(<<PREDITOR>>, media = any_of(c(\"rate\", \"response\")),   # Poisson: rate
           ic_inf = asymp.LCL, ic_sup = asymp.UCL)
}
faixa  <- range(dados_analise$<<PREDITOR>>)
curva  <- estimar_em(seq(faixa[1], faixa[2], length.out = 100))   # para a figura
resumo <- estimar_em(c(faixa[1], median(dados_analise$<<PREDITOR>>), faixa[2])) |>
  mutate(ponto = c(\"mínimo\", \"mediana\", \"máximo\"), .before = 1)
pares  <- NULL"
)


# As figuras -------------------------------------------------------------------
#
# Com categorias, grafico_medias() chama a primeira; com um preditor numérico,
# grafico_dispersao() chama a segunda. As duas mostram as contagens (ou as
# taxas, contagem dividida pelo esforço) e o que o modelo estima.

# O que a figura escreve no eixo y: a contagem ou a taxa por unidade.
eixo_da_contagem <- function(resultado, rotulo_resposta) {
  if (is.null(resultado$nomes$esforco)) return(rotulo_resposta)
  paste0(rotulo_resposta, " por ", resultado$nomes$rotulo_esforco)
}

# Os valores que a figura desenha: a contagem ou a contagem pelo esforço.
valores_da_contagem <- function(resultado) {
  y <- resultado$dados[[resultado$nomes$resposta]]
  if (is.null(resultado$nomes$esforco)) y else y / resultado$dados[[resultado$nomes$esforco]]
}

# Poucas contagens enormes espremem as outras contra o zero: a escala passa a
# ser a logarítmica, que aceita o zero (log de 1 + y).
contagem_em_log <- function(valores) {
  max(valores) >= 20 && max(valores) > 8 * mean(valores)
}

grafico_medias_contagem <- function(resultado, nome_resultado, rotulo_resposta, rotulo_grupos,
                                    titulo, explicacao, mostrar_pontos, mostrar_media, casas,
                                    mostrar_letras, vetor_cores, tamanho_texto, fonte,
                                    mostrar_codigo) {
  valores <- valores_da_contagem(resultado)
  em_log  <- contagem_em_log(valores)
  taxa    <- !is.null(resultado$nomes$esforco)
  medida  <- if (taxa) "taxa" else "contagem média"
  partes  <- c(if (mostrar_pontos) "Pontos: observações",
               paste0(if (mostrar_pontos) "losango: " else "Losango: ", medida, " estimada",
                      if (!is.null(resultado$nomes$ajuste))
                        paste0(", descontando ", resultado$nomes$rotulo_ajuste)),
               paste0(if (!is.null(resultado$nomes$ajuste)) "\\nhastes: IC " else "hastes: IC ",
                      format(resultado$nomes$confianca * 100), "%"))
  texto_explicacao <- paste0(
    gsub("; \\n", ";\\n", paste(partes, collapse = "; "), fixed = TRUE), ".",
    if (mostrar_letras) if (is.null(resultado$nomes$ajuste)) "\\n" else " ",
    if (mostrar_letras) "Letras iguais: sem diferença significativa.",
    if (em_log) paste0(if (mostrar_letras && is.null(resultado$nomes$ajuste)) " " else "\\n", "Eixo y em escala logarítmica."))

  t <- trechos_grafico_contagem
  preparo <- c(
    if (mostrar_pontos) trecho_de_cores(vetor_cores),
    if (mostrar_pontos) t$pontos,
    t$medias,
    if (mostrar_media) t$rotulo_media,
    if (mostrar_letras) if (mostrar_pontos) t$altura_com_pontos else t$altura_sem_pontos,
    t$eixos
  )
  linhas_labs <- c(
    if (!is.null(titulo)) "    title    = \"<<TITULO>>\",",
    if (explicacao) "    subtitle = \"<<EXPLICACAO>>\",",
    "    x        = \"<<ROTULO_GRUPOS>>\",",
    "    y        = \"<<EIXO_Y>>\""
  )
  camadas <- c(
    "ggplot(medias, aes(x = <<GRUPOS>>))",
    if (mostrar_pontos) t$camada_pontos,
    t$haste,
    trechos_grafico_medias$media,
    if (mostrar_media) t$texto_media,
    if (mostrar_letras) t$letras,
    if (mostrar_pontos) trechos_grafico_medias$escala_cor,
    trechos_grafico_medias$escala_x,
    if (em_log) t$escala_log else t$escala_comum,
    paste(c("  labs(", linhas_labs, "  )"), collapse = "\n"),
    trechos_grafico_medias$tema
  )
  receita <- paste(c(trimws(preparo),
                     paste0("# A figura, camada por camada.\n", paste(camadas, collapse = " +\n"))),
                   collapse = "\n\n")
  receita <- preencher_receita(receita, list(
    OBSERVADO          = if (taxa) paste0(resultado$nomes$resposta, " / ", resultado$nomes$esforco) else
      resultado$nomes$resposta,
    TRANSPARENCIA      = if (length(valores) > 500) 0.25 else 0.6,
    TAMANHO_PONTO      = if (length(valores) > 500) 1.2 else 2.2,
    RESULTADO          = nome_resultado,
    GRUPOS             = resultado$nomes$preditor,
    ROTULO_GRUPOS      = rotulo_grupos,
    EIXO_Y             = eixo_da_contagem(resultado, rotulo_resposta),
    TITULO             = ou_entao(titulo, ""),
    EXPLICACAO         = texto_explicacao,
    CASAS              = casas_da_taxa(resultado, casas),
    TAMANHO            = tamanho_texto,
    FAMILIA_TEXTO      = if (fonte == "serif") ", family = \"serif\"" else "",
    FAMILIA_TEMA       = if (fonte == "serif") ", base_family = \"serif\"" else "",
    TAMANHO_ROTULO     = round(3.6 * tamanho_texto / 12, 1),
    TAMANHO_LETRAS     = round(6 * tamanho_texto / 12, 1),
    TAMANHO_EXPLICACAO = round(10 * tamanho_texto / 12, 1)
  ))
  executar_receita(
    receita        = receita,
    objetos        = rlang::set_names(list(resultado), nome_resultado),
    pacotes        = c("dplyr", "ggplot2"),
    mostrar_codigo = mostrar_codigo
  )
}

grafico_dispersao_contagem <- function(resultado, nome_resultado, rotulo_x, rotulo_y, titulo,
                                       explicacao, mostrar_tendencia, mostrar_coeficiente,
                                       mostrar_faixa, coluna_cores, rotulo_cores, vetor_cores,
                                       casas, tamanho_texto, fonte, mostrar_codigo) {
  valores <- valores_da_contagem(resultado)
  em_log  <- contagem_em_log(valores)
  taxa    <- !is.null(resultado$nomes$esforco)
  texto_explicacao <- paste0(
    "Pontos: observações",
    if (mostrar_tendencia) paste0("; linha: ", if (taxa) "taxa" else "contagem média", " estimada",
                                  if (!is.null(resultado$nomes$ajuste))
                                    paste0(", descontando ", resultado$nomes$rotulo_ajuste)),
    if (mostrar_tendencia && mostrar_faixa)
      paste0(if (is.null(resultado$nomes$ajuste)) "; faixa: IC " else ";\\nfaixa: IC ", format(resultado$nomes$confianca * 100), "%"), ".",
    if (em_log) paste0("\\n", "Eixo y em escala logarítmica."))

  t <- trechos_grafico_contagem
  preparo <- c(
    if (!is.null(coluna_cores)) trecho_de_cores(vetor_cores),
    t$pontos,
    if (mostrar_tendencia) t$curva,
    if (mostrar_coeficiente) t$texto_razao,
    t$eixos
  )
  linhas_labs <- c(
    if (!is.null(titulo)) "    title    = \"<<TITULO>>\",",
    if (explicacao) "    subtitle = \"<<EXPLICACAO>>\",",
    if (!is.null(coluna_cores)) "    colour   = \"<<ROTULO_CORES>>\",",
    "    x        = \"<<ROTULO_X>>\",",
    "    y        = \"<<EIXO_Y>>\""
  )
  camadas <- c(
    "ggplot(pontos, aes(x = <<PREDITOR>>, y = observado))",
    if (is.null(coluna_cores)) trechos_grafico_dispersao$pontos_uma_cor else
      trechos_grafico_dispersao$pontos_coloridos,
    if (mostrar_tendencia && mostrar_faixa) t$camada_faixa,
    if (mostrar_tendencia) t$camada_curva,
    if (mostrar_coeficiente) t$camada_razao,
    "  scale_x_continuous(labels = numeros_do_eixo)",
    if (em_log) t$escala_log else t$escala_comum,
    if (!is.null(coluna_cores)) trechos_grafico_reta$escala_cor,
    paste(c("  labs(", linhas_labs, "  )"), collapse = "\n"),
    trechos_grafico_reta$tema
  )
  receita <- paste(c(trimws(preparo),
                     paste0("# A figura, camada por camada.\n", paste(camadas, collapse = " +\n"))),
                   collapse = "\n\n")
  desce   <- resultado$coeficientes$estimativa[nrow(resultado$coeficientes)] < 0
  receita <- preencher_receita(receita, list(
    OBSERVADO           = if (taxa) paste0(resultado$nomes$resposta, " / ", resultado$nomes$esforco) else
      resultado$nomes$resposta,
    LADO                = if (desce) "max" else "min",
    ALINHAR             = if (desce) 1 else 0,
    RESULTADO           = nome_resultado,
    PREDITOR            = resultado$nomes$preditor,
    GRUPOS              = coluna_cores,
    CORES_POR           = coluna_cores,
    ROTULO_CORES        = ou_entao(rotulo_cores, ou_entao(coluna_cores, "")),
    ROTULO_X            = ou_entao(rotulo_x, resultado$nomes$rotulo_preditor),
    EIXO_Y              = ou_entao(rotulo_y, eixo_da_contagem(resultado, resultado$nomes$rotulo_resposta)),
    TITULO              = ou_entao(titulo, ""),
    EXPLICACAO          = texto_explicacao,
    NIVEL               = format(resultado$nomes$confianca * 100),
    CASAS_RT            = max(casas, 3),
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

trechos_grafico_contagem <- list(
  pontos = "
# O que se observou em cada linha.
pontos <- <<RESULTADO>>$dados |>
  mutate(observado = <<OBSERVADO>>)",
  medias = "
# O que o modelo estima em cada categoria, com o intervalo de confiança.
medias <- <<RESULTADO>>$resumo",
  rotulo_media = "
# O valor estimado, com vírgula decimal.
medias <- medias |>
  mutate(texto = formatC(media, format = \"f\", digits = <<CASAS>>, decimal.mark = \",\"))",
  altura_com_pontos = "
# Todas as letras na mesma altura, acima do ponto ou da haste mais alta.
altura_letras <- max(pontos$observado, medias$ic_sup)",
  altura_sem_pontos = "
# Todas as letras na mesma altura, acima da haste mais alta.
altura_letras <- max(medias$ic_sup)",
  curva = "
# A curva que o modelo estima, com o intervalo de confiança.
curva <- <<RESULTADO>>$curva",
  texto_razao = "
# A razão de taxas por unidade do preditor, o intervalo e o p do teste.
com_virgula <- function(x, casas = <<CASAS_RT>>) {
  formatC(x, format = \"f\", digits = casas, decimal.mark = \",\")
}
razao <- <<RESULTADO>>$coeficientes |> slice_tail(n = 1)
teste <- <<RESULTADO>>$teste |> slice_tail(n = 1)
texto_razao <- paste0(
  \"RT = \", com_virgula(razao$razao_taxas), \" por unidade (IC <<NIVEL>>%: \",
  com_virgula(razao$ic_inf), \" a \", com_virgula(razao$ic_sup), \")\\n\",
  if_else(teste$p < 0.001, \"p < 0,001\", paste(\"p =\", com_virgula(teste$p, 3))),
  \"; n = \", nrow(pontos)
)",
  eixos = trimws("
# Os números dos eixos com vírgula decimal e o ponto dos milhares.
numeros_do_eixo <- function(x) {
  milhar <- if (any(abs(x) >= 10000, na.rm = TRUE)) \".\" else \"\"
  trimws(format(x, big.mark = milhar, decimal.mark = \",\", scientific = FALSE, drop0trailing = TRUE))
}"),
  camada_pontos = "  geom_point(
    data     = pontos,
    aes(y = observado, colour = <<GRUPOS>>),
    position = position_jitter(width = 0.15, height = 0, seed = 1),
    size     = <<TAMANHO_PONTO>>,
    alpha    = <<TRANSPARENCIA>>
  )",
  haste = "  geom_errorbar(
    aes(ymin = ic_inf, ymax = ic_sup),
    width = 0.08, linewidth = 0.8, colour = \"#0F3B5F\"
  )",
  texto_media = "  geom_text(
    aes(y = media, label = texto),
    nudge_x = 0.2, hjust = 0,
    size = <<TAMANHO_ROTULO>>, fontface = \"bold\", colour = \"#0F3B5F\"<<FAMILIA_TEXTO>>
  )",
  letras = "  geom_text(
    aes(y = altura_letras, label = letra),
    vjust = -1, size = <<TAMANHO_LETRAS>>, fontface = \"bold\",
    colour = \"#0F3B5F\"<<FAMILIA_TEXTO>>
  )",
  camada_faixa = "  geom_ribbon(
    data = curva, aes(x = <<PREDITOR>>, ymin = ic_inf, ymax = ic_sup),
    inherit.aes = FALSE, fill = \"#62B6B7\", alpha = 0.3
  )",
  camada_curva = "  geom_line(data = curva, aes(y = media), colour = \"#0F3B5F\", linewidth = 1)",
  camada_razao = "  annotate(
    \"text\", label = texto_razao,
    x = <<LADO>>(pontos$<<PREDITOR>>), y = Inf,
    hjust = <<ALINHAR>>, vjust = 1.2, lineheight = 1.1,
    size = <<TAMANHO_COEFICIENTE>>, colour = \"#0F3B5F\"<<FAMILIA_TEXTO>>
  )",
  escala_comum = "  scale_y_continuous(
    labels = numeros_do_eixo,
    expand = expansion(mult = c(0.03, 0.22))
  )",
  escala_log = "  scale_y_continuous(
    transform = \"log1p\",   # log(1 + y): aceita as contagens zero
    breaks    = c(0, 1, 10, 100, 1000, 10000, 100000, 1000000),
    labels    = numeros_do_eixo,
    expand    = expansion(mult = c(0.03, 0.22))
  )"
)


# As receitas das contagens para qualquer análise ------------------------------

# As casas decimais das médias e taxas: uma taxa pequena (0,0042 por ovo)
# ganha as casas que mostram dois algarismos dela.
casas_da_taxa <- function(resultado, casas) {
  if (!inherits(resultado, "clara_contagem")) return(NULL)
  menor <- min(resultado$resumo$media)
  if (!is.finite(menor) || menor <= 0) return(casas)
  min(8, max(casas, 1 - floor(log10(menor))))
}

# Os marcadores próprios das contagens, que as funções gerais acrescentam.
marcadores_contagem <- function(resultado) {
  if (!inherits(resultado, "clara_contagem")) return(list())
  n    <- resultado$nomes
  taxa <- !is.null(n$esforco)
  list(
    FAMILIA         = n$familia,
    NOME_FAMILIA    = if (n$familia == "poisson") "de Poisson" else "binomial negativa",
    # "a contagem média de parasitos" ou "a taxa de larvas por hora".
    O_QUE           = paste0(if (taxa) "taxa de " else "contagem média de ", n$rotulo_resposta,
                             if (taxa) paste0(" por ", n$rotulo_esforco)),
    MEDIDA          = if (taxa) "taxa" else "contagem média",
    COLUNA_MEDIDA   = if (taxa) paste0("Taxa por ", n$rotulo_esforco) else "Contagem média",
    ESFORCO         = ou_entao(n$esforco, ""),
    ROTULO_ESFORCO  = ou_entao(n$rotulo_esforco, ""),
    ROTULO_AJUSTE   = ou_entao(n$rotulo_ajuste, ""),
    COLUNA_AJUSTE   = ou_entao(n$ajuste, ""),
    DESCONTO        = if (is.null(n$ajuste)) "" else paste0(", descontado o efeito de ", n$rotulo_ajuste),
    TOTAL_CONHECIDO = total_conhecido(resultado),
    # exibir_resumo() não usa rótulos; os do preditor vêm daqui.
    ROTULO_PREDITOR = n$rotulo_preditor,
    ROTULO_RESPOSTA = n$rotulo_resposta,
    ROTULO_CONTAGEM = n$rotulo_resposta,
    PREDITOR_COLUNA = n$preditor,
    PREDITOR        = n$preditor
  )
}

# O esforço parece um total conhecido (ovos incubados, peixes examinados)?
# Então toda contagem cabe nele, e os dois são inteiros.
total_conhecido <- function(resultado) {
  n <- resultado$nomes
  if (is.null(n$esforco)) return(FALSE)
  e <- resultado$dados[[n$esforco]]
  all(abs(e - round(e)) < 1e-8) && all(resultado$dados[[n$resposta]] <= e) && max(e) > 1
}

# A razão de taxas que resume o efeito, igual em medir_efeito() e nas frases.
trecho_razao_principal <- "
if (is.null(<<RESULTADO>>$pares)) {
  # Preditor numérico: a razão de taxas a cada unidade dele.
  razao <- <<RESULTADO>>$coeficientes |>
    slice_tail(n = 1) |>
    mutate(comparacao = \"por unidade do preditor\")
} else {
  # Categorias: a de maior estimativa sobre a de menor. Com duas, a segunda
  # sobre a primeira, como na tabela dos coeficientes.
  extremos <- as.character(<<RESULTADO>>$resumo$<<PREDITOR>>[
    c(which.max(<<RESULTADO>>$resumo$media), which.min(<<RESULTADO>>$resumo$media))])
  if (nrow(<<RESULTADO>>$resumo) == 2) extremos <- rev(as.character(<<RESULTADO>>$resumo$<<PREDITOR>>))
  razao <- <<RESULTADO>>$pares |>
    filter(is.element(categoria, extremos), is.element(contra, extremos))
  # Se o par foi guardado ao contrário, a razão se inverte.
  if (razao$categoria != extremos[1]) {
    razao <- razao |>
      mutate(razao_taxas = 1 / razao_taxas, limite = 1 / ic_inf, ic_inf = 1 / ic_sup, ic_sup = limite)
  }
  razao$comparacao <- paste(extremos, collapse = \" / \")
}"

receitas_efeito$contagem <- paste0("
# O tamanho de efeito das contagens é a razão de taxas (RT): por quanto a
# <<MEDIDA>> se multiplica (1 = nada muda). O D² é a fração do desvio que o
# modelo inteiro explica, o parente do R² nas contagens.", trecho_razao_principal, "

tibble(
  medida  = c(paste0(\"Razão de taxas (\", razao$comparacao, \")\"), \"D² (desvio explicado pelo modelo)\"),
  valor   = c(razao$razao_taxas, <<RESULTADO>>$ajuste$d2),
  ic_inf  = c(razao$ic_inf, NA),
  ic_sup  = c(razao$ic_sup, NA),
  leitura = c(
    case_when(
      razao$ic_inf <= 1 & razao$ic_sup >= 1 ~ \"o intervalo inclui o 1: compatível com nenhum efeito\",
      razao$razao_taxas >= 2 ~ paste(formatC(razao$razao_taxas, format = \"f\", digits = 1, decimal.mark = \",\"), \"vezes\"),
      razao$razao_taxas > 1  ~ paste0(formatC(100 * (razao$razao_taxas - 1), format = \"f\", digits = 1, decimal.mark = \",\"), \"% a mais\"),
      .default = paste0(formatC(100 * (1 - razao$razao_taxas), format = \"f\", digits = 1, decimal.mark = \",\"), \"% a menos\")
    ),
    paste0(formatC(100 * <<RESULTADO>>$ajuste$d2, format = \"f\", digits = 1, decimal.mark = \",\"),
           \"% do desvio\")
  )
)")

receitas_textos$contagem <- paste0("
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
ajuste       <- <<RESULTADO>>$ajuste
resumo       <- <<RESULTADO>>$resumo
familias     <- <<RESULTADO>>$familias
caminhos     <- <<RESULTADO>>$caminhos
zeros        <- <<RESULTADO>>$zeros
pressupostos <- <<RESULTADO>>$pressupostos
influencia   <- <<RESULTADO>>$influencia
teste        <- <<RESULTADO>>$teste |> filter(termo == \"<<PREDITOR>>\")
poisson      <- \"<<FAMILIA>>\" == \"poisson\"
numerico     <- is.null(<<RESULTADO>>$pares)
evidente     <- teste$p < alfa", trecho_razao_principal, "

# 3. A amostra: quantas observações, quantos indivíduos contados, quantos zeros.
uma_ou_mais <- function(n, uma, varias) if (n == 1) uma else paste(n, varias)
texto_amostra <- paste0(
  if (amostra$excluidas == 0) paste0(\"O conjunto final de dados reuniu \", amostra$usadas) else
    paste0(\"De \", amostra$total, \" observações, \",
           uma_ou_mais(amostra$excluidas, \"1 foi excluída\", \"foram excluídas\"),
           \" por falta de dados; o conjunto final reuniu \", amostra$usadas),
  \" observações, com \", amostra$contados, \" no total da contagem (<<ROTULO_RESPOSTA>>)\",
  if (amostra$zeros == 0) \" e nenhum zero.\" else
    paste0(\" e zero em \", uma_ou_mais(amostra$zeros, \"uma delas\", \"delas\"), \" (\",
           com_virgula(100 * amostra$zeros / amostra$usadas, 1), \"%).\")
)

# 4. A família: por que Poisson ou binomial negativa.
comparacao <- paste0(\"teste da razão de verossimilhança entre as duas: χ² = \",
                     com_virgula(familias$qui2), \"; \", texto_p(familias$p))
aic <- paste0(\"AIC de \", com_virgula(familias$aic_poisson, 1), \" no Poisson e \",
              com_virgula(familias$aic_binomial, 1), \" na binomial negativa\")
sobra <- familias$p < alfa
texto_familia <- case_when(
  is.na(familias$theta) ~
    paste0(\"As contagens não variaram mais do que a regressão de Poisson espera (dispersão de Pearson = \",
           com_virgula(familias$dispersao_poisson), \"; o esperado é 1), e por isso ela foi usada.\"),
  poisson & !sobra ~
    paste0(\"A variação das contagens foi compatível com a regressão de Poisson (dispersão de Pearson = \",
           com_virgula(familias$dispersao_poisson), \"; o esperado é 1), e não houve evidência de que a \",
           \"binomial negativa as descreva melhor (\", comparacao, \").\"),
  poisson ~
    paste0(\"Usou-se a regressão de Poisson, mas as contagens variaram mais do que ela espera \",
           \"(dispersão de Pearson = \", com_virgula(familias$dispersao_poisson), \"; o esperado é 1; \",
           comparacao, \").\"),
  sobra ~
    paste0(\"As contagens variaram mais do que a regressão de Poisson espera (dispersão de Pearson = \",
           com_virgula(familias$dispersao_poisson), \"; o esperado é 1). Usou-se, por isso, a \",
           \"binomial negativa, que estima essa variação a mais (θ = \", com_virgula(familias$theta),
           \"; \", aic, \"; \", comparacao, \").\"),
  .default =
    paste0(\"Usou-se a binomial negativa, embora não haja evidência de que as contagens variem mais \",
           \"do que o Poisson espera (dispersão de Pearson = \", com_virgula(familias$dispersao_poisson),
           \"; \", comparacao, \"). Nesse caso, as duas famílias dão resultados parecidos.\")
)

# 5. O esforço, a área ou o volume, quando há.
texto_esforco <- case_when(
  nzchar(\"<<ESFORCO>>\") ~
    paste(\"Como o esforço mudou de uma observação para outra, o modelo compara taxas por\",
          \"<<ROTULO_ESFORCO>>: a contagem fica inteira, e o logaritmo do esforço entra como *offset*, o\",
          \"que supõe que o dobro do esforço dá, em média, o dobro da contagem.\"),
  .default = \"\"
)

# 6. O teste do preditor.
estatistica_rv <- paste0(\"teste da razão de verossimilhança: χ²(\", teste$gl, \") = \",
                         com_virgula(teste$qui2), \"; \", texto_p(teste$p))
texto_teste <- case_when(
  evidente & numerico ~
    paste0(\"Pela regressão <<NOME_FAMILIA>>, a <<O_QUE>> \",
           if_else(razao$razao_taxas > 1, \"aumentou\", \"diminuiu\"), \" com <<ROTULO_PREDITOR>><<DESCONTO>> (\",
           estatistica_rv, \").\"),
  evidente ~
    paste0(\"Pela regressão <<NOME_FAMILIA>>, a <<O_QUE>> diferiu entre as categorias de \",
           \"<<ROTULO_PREDITOR>><<DESCONTO>> (\", estatistica_rv, \").\"),
  .default =
    paste0(\"Pela regressão <<NOME_FAMILIA>>, não houve evidência de que a <<O_QUE>> \",
           if_else(numerico, \"mude com <<ROTULO_PREDITOR>>\",
                   \"difira entre as categorias de <<ROTULO_PREDITOR>>\"),
           \"<<DESCONTO>> (\", estatistica_rv, \").\")
)

# 7. A razão de taxas em palavras, com as estimativas de cada categoria.
rt        <- razao$razao_taxas
casas_rt  <- if (numerico) 3 else 2
intervalo <- paste0(\"razão de taxas = \", com_virgula(rt, casas_rt), \"; IC <<NIVEL>>%: \",
                    com_virgula(razao$ic_inf, casas_rt), \" a \", com_virgula(razao$ic_sup, casas_rt))
if (numerico) {
  mudanca <- case_when(rt >= 2 ~ paste0(\"se multiplicou por \", com_virgula(rt)),
                       rt >  1 ~ paste0(\"aumentou \", com_virgula(100 * (rt - 1), 1), \"%\"),
                       .default = paste0(\"diminuiu \", com_virgula(100 * (1 - rt), 1), \"%\"))
  texto_razao <- paste0(\"A cada unidade de <<ROTULO_PREDITOR>>, a <<MEDIDA>> estimada \", mudanca,
                        \" (\", intervalo, \").\")
} else {
  estimativa <- function(categoria) {
    linha <- resumo[resumo$<<PREDITOR>> == categoria, ]
    paste0(categoria, \", \", com_virgula(linha$media, <<CASAS_TAXA>>), \" (IC <<NIVEL>>%: \",
           com_virgula(linha$ic_inf, <<CASAS_TAXA>>), \" a \", com_virgula(linha$ic_sup, <<CASAS_TAXA>>), \")\")
  }
  mudanca <- case_when(rt >= 2 ~ paste(com_virgula(rt), \"vezes a segunda\"),
                       rt >  1 ~ paste0(com_virgula(100 * (rt - 1), 1), \"% maior que a segunda\"),
                       .default = paste0(com_virgula(100 * (1 - rt), 1), \"% menor que a segunda\"))
  texto_razao <- paste0(\"A <<MEDIDA>> estimada\", if (nrow(resumo) > 2) \", nos dois extremos\", \": \",
                        estimativa(extremos[1]), \"; \", estimativa(extremos[2]),
                        \". A primeira foi \", mudanca, \" (\", intervalo,
                        if (nrow(resumo) > 2) \", com o ajuste de Tukey\", \").\")
}
# O teste e o intervalo saem de aproximações diferentes e podem discordar no limite.
cruza  <- razao$ic_inf <= 1 & razao$ic_sup >= 1
limite <- (numerico | nrow(resumo) == 2) & evidente == cruza

# 8. O tamanho de efeito do modelo inteiro.
texto_efeito <- paste0(\"O modelo explicou \", com_virgula(100 * ajuste$d2, 1),
                       \"% do desvio das contagens (*D*²).\")

# 9. As duas famílias lado a lado: o que a escolha muda na conclusão.
outra <- caminhos[caminhos$familia != \"<<FAMILIA>>\", ]
nome_outra <- if (poisson) \"a binomial negativa\" else \"o Poisson\"
texto_caminhos <- case_when(
  nrow(caminhos) == 1 ~ \"\",
  (caminhos$p[1] < alfa) != (tail(caminhos$p, 1) < alfa) ~
    paste0(\"A família mudou a conclusão: com \", nome_outra, \", o teste daria χ²(\", teste$gl, \") = \",
           com_virgula(sum(outra$qui2)), \"; \", texto_p(sum(outra$p)), \". \",
           if_else(sobra,
                   paste(\"O Poisson trata a variação a mais como se ela não existisse e, por isso,\",
                         \"dá um *p* em que não se pode confiar: vale a binomial negativa.\"),
                   \"Sem sinal de superdispersão, vale o Poisson.\")),
  .default = paste0(\"As duas famílias levam à mesma conclusão (com \", nome_outra, \": χ²(\", teste$gl, \") = \",
                    com_virgula(sum(outra$qui2)), \"; \", texto_p(sum(outra$p)), \").\")
)

# 10. Pressupostos: a dispersão e os zeros no modelo usado.
p_dispersao <- pressupostos$p[1]
excesso     <- zeros$p < alfa
texto_pressupostos <- paste0(
  \"No modelo usado, a dispersão de Pearson foi \", com_virgula(ajuste$dispersao),
  case_when(p_dispersao < alfa     ~ \", acima do que ele produz em simulações\",
            p_dispersao > 1 - alfa ~ \", abaixo do que ele produz em simulações\",
            .default               = \", dentro do que ele produz em simulações\"),
  \" (\", texto_p(min(p_dispersao, 1)), \"). \", if (zeros$observados == 0) \"Não houve zeros\" else
    if (zeros$observados == 1) \"Houve 1 zero\" else paste(\"Houve\", zeros$observados, \"zeros\"),
  \", e o modelo espera \", com_virgula(zeros$esperados, if (zeros$esperados < 10) 1 else 0),
  if (excesso) paste0(\": há mais zeros do que ele explica (\", texto_p(zeros$p), \").\") else
    \": não há excesso de zeros.\",
  \" A independência das observações vem do delineamento, e nenhuma das duas famílias corrige a falta dela.\"
)

# 11. Influência: quantas observações merecem conferência.
texto_influencia <- case_when(
  nrow(influencia) == 0 ~
    \"Nenhuma observação ultrapassou os limites de resíduo (3) ou de distância de Cook (4/n).\",
  nrow(influencia) > 10 ~
    paste(nrow(influencia), \"observações ultrapassaram os limites de resíduo ou de distância de Cook\",
          \"(a lista está em resultado$influencia); elas merecem conferência na planilha, sem exclusão automática.\"),
  .default =
    paste0(if (nrow(influencia) == 1) \"Uma observação (linha \" else paste0(nrow(influencia), \" observações (linhas \"),
           paste(influencia$linha_da_base, collapse = \", \"),
           if (nrow(influencia) == 1) \" da base) ultrapassou\" else \" da base) ultrapassaram\",
           \" os limites de resíduo ou de distância de Cook, para conferir na planilha, sem exclusão automática.\")
)

# 12. Alertas: tudo o que pede cuidado antes de concluir.
alertas <- c(
  if (poisson & sobra)
    paste(\"As contagens variam mais do que o Poisson espera: os intervalos saem estreitos demais, e o *p*,\",
          \"pequeno demais. Use familia = \\\"binomial_negativa\\\".\"),
  if (poisson & p_dispersao > 1 - alfa)
    paste(\"As contagens variam menos do que o Poisson espera. O *p* fica maior do que deveria; veja se a\",
          \"contagem não tem um teto (um número fixo de ovos ou de peixes por unidade).\"),
  if (p_dispersao < alfa & (!poisson | !sobra))
    paste(\"As contagens ainda variam mais do que o modelo usado espera: poucas contagens\",
          \"muito altas podem estar puxando o resultado. Confira-as na planilha e nos resíduos.\"),
  if (excesso & (!poisson | !sobra))
    paste(\"Há mais zeros do que o modelo espera. Pergunte se parte deles não vem de unidades em que a contagem\",
          \"nem seria possível (um local sem a espécie): esses pedem um modelo próprio para os zeros.\"),
  if (\"<<TOTAL_CONHECIDO>>\" == \"TRUE\")
    paste(\"Toda contagem coube no esforço, que é um número inteiro. Se ele for o total de indivíduos\",
          \"(ovos incubados, peixes examinados), a pergunta é sobre uma proporção: calcule-a em cada unidade e\",
          \"compare-a, ou confira se as duas análises concordam.\"),
  if (!poisson & ajuste$gl < 30)
    paste(\"Com poucas observações, o *p* da binomial negativa sai um pouco menor do que deveria: leia com cautela\",
          \"um valor perto de\", paste0(com_virgula(alfa), \".\")),
  if (limite)
    paste(\"O teste e o intervalo de confiança discordam por pouco, porque usam aproximações diferentes: o\",
          \"resultado está no limite, e é assim que deve ser relatado.\")
)
texto_alerta <- if (length(alertas)) paste(alertas, collapse = \" \") else
  paste(\"Medidas repetidas do mesmo local, tanque ou animal não são independentes: se for o caso, o *p* fica\",
        \"pequeno demais, e a unidade de análise precisa ser revista.\")

# 13. Síntese: o resultado principal numa frase só.
texto_sintese <- paste0(
  \"Nas \", amostra$usadas, \" observações, \", if_else(evidente, \"houve\", \"não houve\"),
  \" evidência de que a <<O_QUE>> \",
  if (numerico) if_else(evidente, \"muda com <<ROTULO_PREDITOR>>\", \"mude com <<ROTULO_PREDITOR>>\") else
    if_else(evidente, \"difere entre as categorias de <<ROTULO_PREDITOR>>\",
            \"difira entre as categorias de <<ROTULO_PREDITOR>>\"),
  \"<<DESCONTO>> (\", if (!numerico) paste0(razao$comparacao, \": \"), intervalo, \"; \", texto_p(teste$p),
  \"; regressão <<NOME_FAMILIA>>).\"
)

# 14. As notas das tabelas e a legenda da figura.
referencia <- if (numerico) \"\" else paste0(
  \"A referência de <<ROTULO_PREDITOR>> é \", as.character(resumo$<<PREDITOR>>[1]), \". \")
texto_nota_tabela <- paste0(
  \"B: coeficiente na escala do logaritmo; EP: erro padrão; RT: razão de taxas, exp(B), com o intervalo \",
  \"de confiança de <<NIVEL>>%. \", referencia, \"O *z* e o *p* de cada linha são do teste de Wald; o teste do \",
  \"efeito, pela razão de verossimilhança, está no texto. Regressão <<NOME_FAMILIA>>\",
  if (!poisson) paste0(\" (θ = \", com_virgula(familias$theta), \")\"), \"; *n* = \", amostra$usadas, \".\"
)
# As tabelas não leem o itálico do Markdown.
texto_nota_tabela <- gsub(\"*\", \"\", texto_nota_tabela, fixed = TRUE)
texto_nota_resumo <- paste0(
  \"IC: intervalo de confiança de <<NIVEL>>%, pela regressão <<NOME_FAMILIA>>\",
  if (nzchar(\"<<ROTULO_AJUSTE>>\")) \". As estimativas descontam o efeito de <<ROTULO_AJUSTE>>\",
  if (!numerico) paste0(\". Categorias com a mesma letra não diferem entre si (α = \", com_virgula(alfa),
                        if (nrow(resumo) > 2) \", com o ajuste de Tukey\", \")\"), \".\"
)
texto_legenda_figura <- paste0(
  \"<<ROTULO_CONTAGEM>>\", if (nzchar(\"<<ESFORCO>>\")) \" por <<ROTULO_ESFORCO>>\",
  if (numerico) \" em função de <<ROTULO_PREDITOR>>. Os pontos são as observações; a linha é a <<MEDIDA>> estimada\" else
    \" segundo <<ROTULO_PREDITOR>>. Os pontos são as observações; o losango é a <<MEDIDA>> estimada\",
  \" pela regressão <<NOME_FAMILIA>><<DESCONTO>>, e \", if (numerico) \"a faixa\" else \"a haste\",
  \", o intervalo de confiança de <<NIVEL>>%.\",
  if (!numerico) \" Letras iguais: sem diferença significativa.\"
)

texto_legenda_figura <- paste0(toupper(substr(texto_legenda_figura, 1, 1)),
                               substring(texto_legenda_figura, 2))

# 15. Todas as frases, numa lista com partes nomeadas.
list(
  amostra        = texto_amostra,
  teste          = texto_teste,
  razao          = texto_razao,
  familia        = texto_familia,
  caminhos       = texto_caminhos,
  esforco        = texto_esforco,
  efeito         = texto_efeito,
  pressupostos   = texto_pressupostos,
  influencia     = texto_influencia,
  alerta         = texto_alerta,
  poder          = \"\",
  sintese        = texto_sintese,
  nota_tabela    = texto_nota_tabela,
  nota_resumo    = texto_nota_resumo,
  legenda_figura = texto_legenda_figura
) |>
  lapply(as.character)")

# Com poucos valores esperados (categorias sem ajuste numérico), os pontos se
# empilhariam: a figura mostra uma coluna por categoria.
receitas_residuos$contagem <- function(resultado) {
  por_categoria <- !resultado$nomes$numerico && dplyr::n_distinct(round(resultado$dados$esperada, 8)) <= 10
  gsub("<<EIXO_X>>", if (por_categoria) trechos_residuos_contagem$por_categoria else
    trechos_residuos_contagem$por_esperada, trechos_residuos_contagem$figura, fixed = TRUE)
}

trechos_residuos_contagem <- list(
  figura = "
# Os resíduos quantílicos do modelo. O sorteio de cada um usa sempre a mesma
# semente, e a figura não muda de uma vez para outra.
<<EIXO_X>>
  geom_hline(yintercept = 0, linetype = \"dashed\", colour = \"grey40\") +
  geom_hline(yintercept = c(-3, 3), linetype = \"dotted\", colour = \"grey60\") +
  labs(
    title = paste(\"Nuvem espalhada por igual em torno do zero, entre -3 e 3: o modelo serve.\",
                  \"Muitos pontos fora dessa faixa indicam variação que ele não explica.\",
                  sep = \"\\n\"),
    y     = \"Resíduo quantílico\"
  ) +
  theme_classic(base_size = 12) +
  theme(plot.title = element_text(size = 10, colour = \"grey30\"),
        plot.title.position = \"plot\")",
  por_categoria = "ggplot(<<RESULTADO>>$dados, aes(x = <<PREDITOR>>, y = residuo)) +
  geom_point(size = 1.8, alpha = 0.4, colour = \"#2E7D8F\",
             position = position_jitter(width = 0.2, height = 0, seed = 27)) +
  xlab(\"<<ROTULO_PREDITOR>>\") +",
  por_esperada = "ggplot(<<RESULTADO>>$dados, aes(x = esperada, y = residuo)) +
  geom_point(size = 1.8, alpha = 0.5, colour = \"#2E7D8F\") +
  # O eixo x vai em logaritmo, a escala do modelo.
  scale_x_log10(labels = function(x) trimws(format(x, decimal.mark = \",\", scientific = FALSE,
                                                   drop0trailing = TRUE))) +
  xlab(\"Contagem esperada pelo modelo\") +"
)

receitas_qq$contagem <- "
# Q-Q dos resíduos quantílicos. Não se pede contagem com distribuição normal:
# são os resíduos quantílicos que seguem a normal quando a família serve.
ggplot(<<RESULTADO>>$dados, aes(sample = residuo)) +
  stat_qq(size = 1.8, alpha = 0.5, colour = \"#2E7D8F\") +
  geom_abline(intercept = 0, slope = 1, colour = \"#E76F51\") +
  labs(
    title = paste(\"Pontos perto da reta: a família descreve bem as contagens.\",
                  \"Pontas que se afastam: contagens mais extremas do que o modelo espera.\",
                  sep = \"\\n\"),
    x     = \"Quantis teóricos\",
    y     = \"Resíduo quantílico\"
  ) +
  theme_classic(base_size = 12) +
  theme(plot.title = element_text(size = 10, colour = \"grey30\"),
        plot.title.position = \"plot\")"

receitas_tabela_teste$contagem <- "<<NUMEROS>>

# 2. Os coeficientes: B (na escala do logaritmo), o erro padrão, o teste de
#    Wald (z e p) e a razão de taxas, exp(B), com o intervalo de confiança.
tabela <- <<RESULTADO>>$coeficientes |>
  mutate(nome = case_when(variavel == \"intercepto\"   ~ \"Intercepto\",
                          variavel == \"<<PREDITOR_COLUNA>>\" ~ \"<<ROTULO_PREDITOR>>\",
                          .default                   = \"<<ROTULO_AJUSTE>>\")) |>
  transmute(Termo               = if_else(categoria == \"\", nome, paste0(nome, \": \", categoria)),
            B                   = com_virgula(estimativa, 3),
            EP                  = com_virgula(ep, 3),
            z                   = com_virgula(z),
            p                   = texto_p(p),
            RT                  = com_virgula(razao_taxas, 3),
            `RT, <<ROTULO_IC>>` = if_else(is.na(razao_taxas), \"\",
                                          paste(com_virgula(ic_inf, 3), \"a\", com_virgula(ic_sup, 3))))

# 3. A tabela no tema escolhido.
tabela |>
  <<TEMA>> <<NOTA>>"

# O resumo depende do preditor (categorias ou número) e do esforço.
receitas_tabela_resumo$contagem <- function(resultado) {
  if (resultado$nomes$numerico) return("<<NUMEROS>>

# 2. A <<MEDIDA>> que o modelo estima no menor valor do preditor, na mediana e
#    no maior.
tabela <- <<RESULTADO>>$resumo |>
  transmute(Ponto                 = ponto,
            `<<ROTULO_PREDITOR>>` = trimws(format(<<PREDITOR_COLUNA>>, decimal.mark = \",\", digits = 6)),
            `<<COLUNA_MEDIDA>>`   = com_virgula(media, <<CASAS_TAXA>>),
            `<<ROTULO_IC>>`       = paste(com_virgula(ic_inf, <<CASAS_TAXA>>), \"a\", com_virgula(ic_sup, <<CASAS_TAXA>>)))

# 3. A tabela no tema escolhido.
tabela |>
  <<TEMA>> <<NOTA>>")
  esforco <- if (is.null(resultado$nomes$esforco)) "" else
    paste0("\n            Esforço               = com_virgula(esforco, ",
           if (all(resultado$resumo$esforco %% 1 == 0)) 0 else 1, "),")
  paste0("<<NUMEROS>>

# 2. Uma linha por categoria: o que se contou e o que o modelo estima.
tabela <- <<RESULTADO>>$resumo |>
  transmute(`<<ROTULO_PREDITOR>>` = <<PREDITOR_COLUNA>>,
            n,
            Total                 = com_virgula(contados, 0),", esforco, "
            Zeros                 = zeros,
            `<<COLUNA_MEDIDA>>`   = com_virgula(media, <<CASAS_TAXA>>),
            `<<ROTULO_IC>>`       = paste(com_virgula(ic_inf, <<CASAS_TAXA>>), \"a\", com_virgula(ic_sup, <<CASAS_TAXA>>)))

# 3. A tabela no tema escolhido, com a letra das comparações sobrescrita:
#    categorias com a mesma letra não diferem.
tabela |>
  <<TEMA>> |>
  compose(j     = \"<<COLUNA_MEDIDA>>\",
          value = as_paragraph(`<<COLUNA_MEDIDA>>`, as_sup(<<RESULTADO>>$resumo$letra))) <<NOTA>>")
}


# Exibição no console ----------------------------------------------------------

#' @export
print.clara_contagem <- function(x, ...) {
  poisson <- x$nomes$familia == "poisson"

  # Título e tamanho da amostra.
  cat("\nRegressão ", if (poisson) "de Poisson" else "binomial negativa", ": ",
      eixo_da_contagem(x, x$nomes$rotulo_resposta), " e ", x$nomes$rotulo_preditor,
      if (!is.null(x$nomes$ajuste)) paste0(", descontando ", x$nomes$rotulo_ajuste), "\n", sep = "")
  cat(x$amostra$usadas, " observações; ", x$amostra$contados, " no total da contagem; ",
      x$amostra$zeros, " zeros", sep = "")
  if (x$amostra$excluidas > 0) {
    cat(" (", x$amostra$excluidas, " de ", x$amostra$total, " linhas excluídas por falta de dados)", sep = "")
  }
  cat("\n")

  # O teste de cada termo, com a conclusão sobre o preditor.
  cat("\n# Teste (razão de verossimilhança)\n")
  print(x$teste)
  p <- x$teste$p[x$teste$termo == x$nomes$preditor]
  cat(x$nomes$rotulo_preditor, ": ", formatar_p(p, no_texto = TRUE), ": ",
      if (p < 1 - x$nomes$confianca) "há" else "não há", " evidência de efeito na contagem.\n", sep = "")

  # A razão de taxas e as estimativas.
  cat("\n# Coeficientes e razão de taxas\n")
  print(x$coeficientes)
  cat("\n# ", if (is.null(x$nomes$esforco)) "Contagens médias" else
    paste("Taxas por", x$nomes$rotulo_esforco), " estimadas\n", sep = "")
  print(x$resumo)

  # As duas famílias, para ver o que a escolha muda.
  cat("\n# As duas famílias\n")
  print(x$caminhos)
  cat("Dispersão perto de 1: a família dá conta da variação das contagens.\n")

  # Os pressupostos.
  cat("\n# Pressupostos\n")
  print(x$pressupostos)
  cat("Zeros esperados pelo modelo: ", formatar_numero(x$zeros$esperados, 1), "\n", sep = "")
  cat("A independência vem do delineamento.\n")

  # Um lembrete das partes que podem ser abertas com $.
  cat("\nPartes do resultado: $teste $coeficientes $resumo $pares $ajuste $caminhos $familias",
      "\n$pressupostos $zeros $influencia $amostra $dados $modelo\n")

  invisible(x)
}
