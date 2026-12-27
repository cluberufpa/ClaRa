# =============================================================================
#  ClaRa: vários preditores juntos (a regressão linear múltipla)
# =============================================================================
#
#  modelar_resposta() ajusta um modelo com dois ou mais preditores, numéricos ou
#  de categorias, e responde: o que acompanha a resposta quando se olham todos
#  juntos? Cada coeficiente se lê com os outros preditores no mesmo valor.
#
#  Quatro cuidados que o resultado põe sempre à vista:
#
#  - o coeficiente depende de quem mais está no modelo: $caminhos mostra cada
#    preditor sozinho e com os outros;
#  - preditores que medem quase a mesma coisa deixam os coeficientes imprecisos:
#    o VIF está em $preditores;
#  - a ClaRa não tira nem escolhe preditores: $comparacao mostra o que o modelo
#    perde sem cada um, e a escolha é de quem conhece o assunto;
#  - uma linha só pode mudar tudo: $caminhos refaz a conta sem a de maior Cook.
#
#  A figura principal é grafico_dispersao(), com um painel por preditor numérico.
# =============================================================================


# As conferências --------------------------------------------------------------

# Confere se as colunas servem ao modelo. Cada mensagem diz o que fazer.
conferir_colunas_multipla <- function(dados, resposta, preditores, referencia) {
  if (!is.data.frame(dados)) stop("dados precisa ser uma tabela.", call. = FALSE)
  if (is.null(resposta)) {
    stop("Diga a coluna que se quer explicar, como resposta = massa_g.", call. = FALSE)
  }
  colunas <- c(resposta, preditores)
  faltam  <- setdiff(colunas, names(dados))
  if (length(faltam)) {
    stop("Coluna não encontrada nos dados: ", toString(faltam), ".", call. = FALSE)
  }
  if (any(make.names(colunas) != colunas)) {
    stop("Use nomes de coluna sem espaços nem símbolos, como peso_g. Renomeie com rename().",
         call. = FALSE)
  }
  if (is.element(resposta, preditores)) {
    stop("A resposta (", resposta, ") não pode estar entre os preditores.", call. = FALSE)
  }
  if (anyDuplicated(preditores)) {
    stop("A mesma coluna aparece duas vezes: ", toString(unique(preditores[duplicated(preditores)])),
         ".", call. = FALSE)
  }
  if (length(preditores) < 2) {
    stop("A regressão múltipla usa dois ou mais preditores. Com um só, use relacionar_variaveis().",
         call. = FALSE)
  }
  if (!is.numeric(dados[[resposta]])) {
    stop("A resposta precisa ser numérica. Confira o tipo da coluna no preparo; se ela tem duas ",
         "categorias, como madura e imatura, use prever_ocorrencia().", call. = FALSE)
  }
  base <- as.data.frame(dados)[colunas]
  numericos  <- preditores[vapply(base[preditores], is.numeric, logical(1))]
  categorias <- setdiff(preditores, numericos)
  if (any(vapply(base[c(resposta, numericos)], function(x) any(is.infinite(x)), logical(1)))) {
    stop("Há valor infinito numa das colunas; o logaritmo de zero, por exemplo, dá -Inf. ",
         "Confira a transformação no preparo.", call. = FALSE)
  }
  if (!length(numericos)) {
    stop("Todos os preditores são de categorias. Para dois fatores, use comparar_fatores(); para um, ",
         "comparar_medias().", call. = FALSE)
  }
  base <- base[stats::complete.cases(base), , drop = FALSE]
  if (nrow(base) < 6) {
    stop("Só ", nrow(base), " linhas têm a resposta e todos os preditores: é pouco para ajustar o ",
         "modelo. Veja no preparo que colunas têm mais falhas.", call. = FALSE)
  }
  y <- base[[resposta]]
  if (dplyr::n_distinct(y) < 2) {
    stop("A resposta tem um valor só; sem variação nela, não há o que explicar.", call. = FALSE)
  }
  if (all(is.element(y, c(0, 1)))) {
    stop("A resposta só tem 0 e 1: é presença ou ausência, e não uma medida. Use prever_ocorrencia().",
         call. = FALSE)
  }
  for (coluna in preditores) {
    contagem <- table(as.character(base[[coluna]]))
    if (length(contagem) < 2) {
      stop(coluna, " tem um valor só nas linhas completas: sem variação, não explica nada. Tire-a de ",
           "preditores.", call. = FALSE)
    }
    if (is.element(coluna, numericos)) {
      if (max(contagem) >= nrow(base) - 1) {
        stop(coluna, " só muda em uma linha: o coeficiente dela seria o dessa linha. Tire-a de ",
             "preditores.", call. = FALSE)
      }
      next
    }
    if (length(contagem) > 12) {
      stop(coluna, " tem ", length(contagem), " categorias. Um código de indivíduo ou de amostra não é ",
           "preditor; se forem grupos de verdade, reúna-os no preparo.", call. = FALSE)
    }
    if (any(contagem < 3)) {
      stop("Cada categoria de ", coluna, " precisa de pelo menos 3 observações completas. Com menos: ",
           toString(names(contagem)[contagem < 3]), ".", call. = FALSE)
    }
  }
  conferir_referencia_multipla(base, categorias, referencia)

  # O modelo cabe nos dados, e nenhum preditor é a soma dos outros?
  base[categorias] <- lapply(base[categorias], function(x) factor(as.character(x)))
  matriz <- stats::model.matrix(stats::reformulate(preditores), base)
  if (nrow(matriz) - ncol(matriz) < 3) {
    stop("O modelo pede ", ncol(matriz), " coeficientes (um por preditor numérico, um por categoria além ",
         "da referência e o intercepto), e só há ", nrow(matriz), " linhas completas. Escolha menos ",
         "preditores: uma boa medida são 10 linhas ou mais por coeficiente.", call. = FALSE)
  }
  decomposta <- qr(matriz)
  if (decomposta$rank < ncol(matriz)) {
    posicoes <- decomposta$pivot[-seq_len(decomposta$rank)]
    repetido <- unique(preditores[attr(matriz, "assign")[posicoes]])
    stop(toString(repetido), " já está inteiro nos outros preditores (é a soma, a média ou a cópia deles, ",
         "ou uma categoria que os outros determinam), e o modelo não tem como separar os efeitos. Tire ",
         "um deles de preditores.", call. = FALSE)
  }
  numericos
}

# A categoria de referência vai sempre escrita: é com ela que as outras se
# comparam, e a ordem alfabética não é uma razão para escolhê-la.
conferir_referencia_multipla <- function(base, categorias, referencia) {
  if (!length(categorias)) {
    if (!is.null(referencia)) {
      stop("referencia só vale com um preditor de categorias, e aqui todos são numéricos.", call. = FALSE)
    }
    return(invisible(NULL))
  }
  listar <- function(coluna) paste0("\"", sort(unique(as.character(base[[coluna]]))), "\"", collapse = ", ")
  exemplo <- paste0("referencia = c(", paste0(categorias, " = \"", vapply(categorias, function(coluna) {
    sort(unique(as.character(base[[coluna]])))[1]
  }, character(1)), "\"", collapse = ", "), ")")
  sem <- setdiff(categorias, names(referencia))
  if (length(sem)) {
    stop("Escreva a categoria de referência de ", toString(sem), ", aquela com que as outras se comparam, ",
         "como ", exemplo, ". As categorias são: ",
         paste(vapply(sem, function(x) paste0(x, ": ", listar(x)), character(1)), collapse = "; "), ".",
         call. = FALSE)
  }
  sobram <- setdiff(names(referencia), categorias)
  if (length(sobram)) {
    stop("referencia traz uma coluna que não é um preditor de categorias: ", toString(sobram), ".",
         call. = FALSE)
  }
  for (coluna in categorias) {
    if (!is.element(as.character(referencia[[coluna]]), as.character(base[[coluna]]))) {
      stop("\"", referencia[[coluna]], "\" não é uma categoria de ", coluna, ". As categorias são: ",
           listar(coluna), ".", call. = FALSE)
    }
  }
}


# A análise --------------------------------------------------------------------

# modelar_resposta() -----------------------------------------------------------
#' O que acompanha a resposta, quando se olham vários preditores juntos?
#'
#' Ajusta uma regressão linear múltipla: a resposta em função de dois ou mais preditores, numéricos (comprimento, temperatura) ou de categorias (sexo, espécie). Cada coeficiente diz quanto a resposta muda, em média, a cada unidade daquele preditor, **com os outros preditores no mesmo valor**.
#'
#' - **O coeficiente depende da companhia.** Um preditor pode mostrar relação sozinho e nenhuma com os outros no modelo, ou o contrário. `resultado$caminhos` traz os dois números lado a lado.
#' - **Categorias.** Cada uma é comparada com a de referência, que vai sempre escrita: `referencia = c(especie = "Adelie")`.
#' - **Colinearidade.** Quando dois preditores medem quase a mesma coisa, o modelo não sabe a qual deles dar o crédito, e os coeficientes ficam imprecisos. O VIF diz quantas vezes a variância do coeficiente cresceu por causa disso: até 5, em geral não preocupa; acima de 10, os coeficientes não se leem um a um. O F do modelo, o R² e a previsão dentro da faixa medida continuam valendo.
#' - **Escolher preditores.** A ClaRa ajusta o modelo pedido, inteiro, e não tira os de p alto. O passo a passo (*stepwise*) testa muitos modelos nos mesmos dados e relata só o vencedor, com p e intervalos otimistas. `resultado$comparacao` mostra o R² ajustado e o AIC do modelo sem cada preditor, para comparar, e não para escolher sozinha. Os preditores vêm da pergunta.
#' - **Causa e efeito.** Sem sorteio dos tratamentos, o coeficiente descreve uma associação. Uma variável que ficou de fora pode explicar parte dela.
#'
#' Um grupo e uma covariável, com a pergunta nos grupos, é a ANCOVA: [comparar_medias()], com `covariavel = `, dá as médias ajustadas e as comparações duas a duas. Para saber se a inclinação muda de um grupo para outro, use [relacionar_variaveis()], com `grupos = `: aqui, a inclinação de cada preditor é a mesma em todas as categorias. Com um preditor só, use [relacionar_variaveis()]; se a resposta é uma contagem, ela também, com `familia = `. Quando a resposta sobe e depois desce, ou o efeito de um preditor numérico muda com o valor do outro, a reta não basta: use [modelar_superficie()], com os dois.
#'
#' @param dados a tabela, com uma linha por observação
#' @param resposta a coluna numérica que se quer explicar (peso, CPUE em logaritmo...)
#' @param preditores duas ou mais colunas, numéricas ou de categorias, como c(comprimento_mm, altura_mm, sexo)
#' @param referencia a categoria de referência de cada preditor de categorias, como c(sexo = "fêmea"); obrigatória quando há um deles
#' @param rotulo_resposta como chamar a resposta nos gráficos e nos textos (ex.: "Massa (g)"); sem ele, vai o nome da coluna
#' @param rotulos os nomes dos preditores nas tabelas, figuras e frases, como c(altura_mm = "Altura (mm)"); os que faltarem vão com o nome da coluna
#' @param confianca nível de confiança dos intervalos (padrão 0.95); a significância dos testes é 1 - confianca
#' @param avaliar_autocorrelacao TRUE testa a independência pela ordem das linhas (Durbin-Watson). Use só quando a ordem das linhas é a ordem da coleta; FALSE (padrão) deixa a independência para o delineamento
#' @param mostrar_codigo TRUE imprime o código R antes do resultado
#'
#' @return Devolve uma lista. Cada parte se abre com $:
#'
#' - `resultado$coeficientes`: o intercepto e cada coeficiente, com erro padrão, intervalo de confiança, t, p e, nos numéricos, o coeficiente padronizado (em desvios padrão)
#' - `resultado$preditores`: o teste F de cada preditor com os outros no modelo, o R² parcial (a parte do que os outros deixaram sem explicar que ele explica) e o VIF. Nas categorias, o VIF é o GVIF elevado a 1/GL, na mesma régua dos outros
#' - `resultado$ajuste`: n, R², R² ajustado, erro padrão dos resíduos e o teste F do modelo inteiro
#' - `resultado$caminhos`: cada coeficiente com os outros, sozinho, com o p robusto (HC3, que dispensa a variância constante) e sem a linha de maior distância de Cook
#' - `resultado$comparacao`: o R² ajustado e o AIC do modelo e do modelo sem cada preditor
#' - `resultado$correlacoes`: a correlação entre os preditores numéricos, dois a dois
#' - `resultado$pressupostos`: relação em linha reta, normalidade e variância dos resíduos, com a leitura de cada teste
#' - `resultado$influencia`: as observações que merecem conferência e por quê
#' - `resultado$faixa`: o menor e o maior valor de cada preditor numérico; fora dela, a previsão é extrapolação
#' - `resultado$amostra` e `resultado$faltantes`: observações usadas e excluídas, e em que colunas faltavam
#' - `resultado$dados`: as observações usadas, com `linha_da_base`
#' - `resultado$modelo`: o modelo do R (lm), para quem quiser ir além, como em `predict()`
#'
#' @references
#' Fox, J.; Monette, G. (1992). Generalized collinearity diagnostics. *Journal of the American Statistical Association*, 87(417), 178-183.
#'
#' Long, J. S.; Ervin, L. H. (2000). Using heteroscedasticity consistent standard errors in the linear regression model. *The American Statistician*, 54(3), 217-224.
#'
#' @examples
#' # Que medidas do corpo acompanham a altura do barbo?
#' resultado <- carregar_dados("morfometria_barbo") |>
#'   modelar_resposta(resposta        = altura_maxima_corpo,
#'                    preditores      = c(distancia_dorsal_pelvica, comprimento_cabeca,
#'                                        comprimento_pre_anal),
#'                    rotulo_resposta = "Altura do corpo (mm)")
#'
#' resultado
#' resultado$preditores
#'
#' resultado |>
#'   grafico_dispersao()
#'
#' # Com a espécie entre os preditores, a referência vai escrita.
#' carregar_dados("pinguins") |>
#'   modelar_resposta(resposta   = massa_g,
#'                    preditores = c(comprimento_nadadeira_mm, comprimento_bico_mm, especie),
#'                    referencia = c(especie = "Adelie"))
#'
#' @concept Relacionar variáveis
#' @export
modelar_resposta <- function(dados,
                             resposta               = NULL,
                             preditores,
                             referencia             = NULL,
                             rotulo_resposta        = NULL,
                             rotulos                = NULL,
                             confianca              = 0.95,
                             avaliar_autocorrelacao = FALSE,
                             mostrar_codigo         = FALSE) {

  # Guardamos os nomes como o aluno os escreveu.
  nome_dados      <- nome_do_objeto(substitute(dados), padrao = "dados")
  coluna_resposta <- coluna_opcional(rlang::enquo(resposta))
  if (missing(preditores)) {
    stop("Diga os preditores, dois ou mais, como preditores = c(comprimento_mm, altura_mm).",
         call. = FALSE)
  }
  preditores <- nomes_das_colunas(substitute(preditores), "preditores", dados)

  # Antes de calcular, conferimos se as colunas e as escolhas servem.
  numericos  <- conferir_colunas_multipla(dados, coluna_resposta, preditores, referencia)
  categorias <- setdiff(preditores, numericos)
  conferir_rotulo(rotulo_resposta, "rotulo_resposta")
  rotulos <- completar_rotulos(rotulos, preditores)
  conferir_sim_ou_nao(avaliar_autocorrelacao, "avaliar_autocorrelacao")
  conferir_sim_ou_nao(mostrar_codigo, "mostrar_codigo")

  # Os trechos que dependem das escolhas entram primeiro; depois, os nomes.
  t <- trechos_multipla
  receita <- preencher_receita(receita_multipla, list(
    CATEGORIAS    = if (length(categorias)) t$categorias else "",
    CORRELACOES   = if (length(numericos) > 1) t$correlacoes else t$sem_correlacoes,
    INDEPENDENCIA = variantes_regressao[[if (avaliar_autocorrelacao) "com_durbin_watson" else
      "sem_durbin_watson"]]
  ))
  receita <- preencher_receita(numerar_passos(receita), list(
    REFERENCIAS = paste0("    ", categorias, " = relevel(factor(", categorias, ", ordered = FALSE), ref = ",
                         encodeString(as.character(referencia[categorias]), quote = "\""), ")",
                         collapse = ",\n"),
    DADOS       = nome_dados,
    RESPOSTA    = coluna_resposta,
    PREDITORES  = escrever_colunas(preditores),
    FORMA       = "Relação em linha reta",
    NUMERICOS   = escrever_colunas(numericos),
    FORMULA     = paste(strwrap(paste(preditores, collapse = " + "), width = 70), collapse = "\n               "),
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
    dados                  = nome_dados,
    resposta               = coluna_resposta,
    # Não se chama "preditores": resultado$nomes$preditor, que as funções comuns
    # leem, casaria com o começo do nome.
    explicadoras           = preditores,
    numericos              = numericos,
    categorias             = categorias,
    referencia             = if (length(categorias)) vapply(referencia[categorias], as.character, ""),
    rotulo_resposta        = ou_entao(rotulo_resposta, coluna_resposta),
    rotulos                = rotulos,
    confianca              = confianca,
    avaliar_autocorrelacao = avaliar_autocorrelacao,
    analise                = "regressao_multipla"
  )
  structure(resultado, class = "clara_multipla")
}


# A receita de modelar_resposta() ----------------------------------------------

# Trechos que servem a todo modelo com mais de um preditor: aqui e na superfície de
# resposta (clara_superficie.R).

# As linhas completas.
trecho_linhas_completas <- "# 1. As observações da análise: só as linhas com a resposta e todos os
#    preditores. linha_da_base guarda a posição de cada uma na tabela original.
dados_analise <- <<DADOS>> |>
  mutate(linha_da_base = row_number()) |>
  filter(!is.na(<<RESPOSTA>>), if_all(<<PREDITORES>>, ~ !is.na(.x)))"

# A amostra e as falhas.
trecho_amostra_completa <- "amostra <- tibble(
  total     = nrow(<<DADOS>>),
  usadas    = nrow(dados_analise),
  excluidas = total - usadas
)

# Em que colunas faltavam valores.
colunas    <- names(select(<<DADOS>>, <<RESPOSTA>>, <<PREDITORES>>))
faltantes  <- tibble(
  coluna = colunas,
  faltam = colSums(is.na(<<DADOS>>[colunas]))
)"

# Os pressupostos de um lm().
trecho_pressupostos_lm <- "# 8. Pressupostos. A relação é em linha reta? Se o quadrado dos valores
#    ajustados melhora o modelo, sobrou uma curva (teste de Tukey). Os resíduos
#    são normais (Shapiro-Wilk, até 5000 observações) e de variância constante
#    (Breusch-Pagan)?
quadrado   <- (fitted(modelo) - mean(fitted(modelo)))^2
com_curva  <- lm(update(formula(modelo), . ~ . + quadrado), data = dados_analise)
curvatura  <- anova(modelo, com_curva)[2, ]
variancia  <- ncvTest(modelo)
normal     <- if (nobs(modelo) <= 5000) shapiro.test(residuals(modelo))

pressupostos <- tibble(
  pressuposto = c(\"<<FORMA>>\", \"Normalidade dos resíduos\", \"Variância constante dos resíduos\"),
  teste       = c(\"Tukey\", \"Shapiro-Wilk\", \"Breusch-Pagan\"),
  estatistica = c(curvatura$F, if (is.null(normal)) NA else unname(normal$statistic), variancia$ChiSquare),
  p           = c(curvatura$`Pr(>F)`, if (is.null(normal)) NA else normal$p.value, variancia$p)
)
<<INDEPENDENCIA>>

pressupostos <- pressupostos |>
  mutate(leitura = case_when(
    is.na(p)    ~ \"não testado\",
    p >= <<ALFA>> ~ \"sem evidência contra o pressuposto\",
    .default    = \"pressuposto rejeitado\"
  ))"

# As observações que merecem conferência.
trecho_influencia_lm <- "# 9. Influência: observações que puxam o modelo ou ficam longe dele. São sinais
#    para conferir na planilha, nunca ordens para apagar linhas. Limites usuais:
#    resíduo padronizado acima de 3, alavancagem acima de 2p/n (p = número de
#    coeficientes) e distância de Cook acima de 4/n.
n_usadas <- nobs(modelo)

influencia <- dados_analise |>
  mutate(
    residuo_padronizado = rstandard(modelo),
    alavancagem         = hatvalues(modelo),
    cook                = cook,
    residuo_extremo     = abs(residuo_padronizado) > 3,
    alavancagem_alta    = alavancagem > 2 * length(coef(modelo)) / n_usadas,
    cook_alto           = cook > 4 / n_usadas
  ) |>
  filter(residuo_extremo | alavancagem_alta | cook_alto) |>
  arrange(desc(cook)) |>
  select(linha_da_base, <<RESPOSTA>>, <<PREDITORES>>, residuo_padronizado, alavancagem, cook,
         residuo_extremo, alavancagem_alta, cook_alto)"

receita_multipla <- paste0("
", trecho_linhas_completas, "
<<CATEGORIAS>>

", trecho_amostra_completa, "

# 2. O modelo: resposta = intercepto + a soma de coeficiente × preditor. Cada
#    coeficiente é estimado com os outros preditores no modelo.
modelo <- lm(<<RESPOSTA>> ~ <<FORMULA>>,
             data = dados_analise)

# 3. Os coeficientes, com o intervalo de confiança. O padronizado põe todos os
#    numéricos na mesma régua: quantos desvios padrão a resposta muda quando o
#    preditor sobe um desvio padrão.
termos  <- c(\"intercepto\", labels(terms(modelo)))
desvios <- apply(model.matrix(modelo), 2, sd) / sd(dados_analise$<<RESPOSTA>>)

coeficientes <- modelo |>
  tidy(conf.int = TRUE, conf.level = <<CONFIANCA>>) |>
  mutate(preditor  = termos[modelo$assign + 1],
         categoria = if_else(preditor == \"intercepto\", \"\", substring(term, nchar(preditor) + 1))) |>
  transmute(
    preditor, categoria,
    estimativa  = estimate,
    ep          = std.error,
    ic_inf      = conf.low,
    ic_sup      = conf.high,
    t           = statistic,
    p           = p.value,
    padronizado = if_else(preditor != \"intercepto\" & categoria == \"\", unname(estimate * desvios), NA)
  )

# 4. O ajuste do modelo inteiro. O R² sobe com qualquer preditor a mais, útil ou
#    não; o ajustado desconta quantos preditores há.
ajuste <- modelo |>
  glance() |>
  transmute(
    n           = nobs,
    r2          = r.squared,
    r2_ajustado = adj.r.squared,
    erro_padrao = sigma,
    f           = unname(statistic),
    gl_modelo   = as.integer(df),
    gl_residuos = df.residual,
    p           = unname(p.value)
  )

# 5. Cada preditor com os outros no modelo: quanto o ajuste piora quando só ele
#    sai (teste F). O R² parcial é a parte do que os outros deixaram sem
#    explicar que ele explica. O VIF diz quantas vezes a variância do
#    coeficiente cresceu porque os preditores andam juntos; com categorias, a
#    primeira coluna do vif() é o GVIF, e a raiz pelos GL o põe na mesma régua.
inflacao <- matrix(vif(modelo), nrow = length(termos) - 1)[, 1]

preditores <- drop1(modelo, test = \"F\") |>
  as_tibble(rownames = \"preditor\") |>
  filter(preditor != \"<none>\") |>
  transmute(
    preditor,
    gl         = as.integer(Df),
    f          = `F value`,
    p          = `Pr(>F)`,
    r2_parcial = `Sum of Sq` / RSS,
    gvif       = inflacao,
    vif        = inflacao^(1 / gl)
  )

# 6. O modelo sem cada preditor, para comparar, e não para escolher: um AIC
#    menor descreve melhor os dados com menos coeficientes, e diferenças de até
#    2 são empate.
sem_um <- lapply(termos[-1], function(fora) {
  lm(reformulate(setdiff(termos[-1], fora), \"<<RESPOSTA>>\"), data = dados_analise)
})
modelos    <- c(list(modelo), sem_um)
comparacao <- tibble(
  modelo      = c(\"todos os preditores\", paste(\"sem\", termos[-1])),
  r2_ajustado = sapply(modelos, function(um) summary(um)$adj.r.squared),
  aic         = sapply(modelos, AIC),
  diferenca   = aic - aic[1]
)

<<CORRELACOES>>

# 7. O mesmo coeficiente por outros caminhos: o preditor sozinho, sem os outros;
#    o p com o erro padrão robusto (HC3), que dispensa a variância constante; e
#    o modelo sem a linha de maior distância de Cook.
sozinhos <- lapply(termos[-1], function(um) {
  tidy(lm(reformulate(um, \"<<RESPOSTA>>\"), data = dados_analise))[-1, ]
}) |>
  bind_rows()

cook       <- cooks.distance(modelo)
sem_ela    <- lm(formula(modelo), data = dados_analise[-which.max(cook), ])
ep_robusto <- sqrt(diag(hccm(modelo, type = \"hc3\")))
p_robusto  <- 2 * pt(-abs(coef(modelo) / ep_robusto), df.residual(modelo))

caminhos <- coeficientes |>
  filter(preditor != \"intercepto\") |>
  transmute(
    preditor, categoria,
    com_os_outros = estimativa,
    p,
    sozinho       = sozinhos$estimate,
    p_sozinho     = sozinhos$p.value,
    p_robusto     = unname(p_robusto[-1]),
    sem_a_linha   = unname(coef(sem_ela)[-1]),
    p_sem_a_linha = unname(coef(summary(sem_ela))[-1, 4])
  )

", trecho_pressupostos_lm, "

", trecho_influencia_lm, "

# 10. A faixa medida de cada preditor numérico: fora dela, prever é extrapolar.
medidos <- select(dados_analise, <<NUMERICOS>>)
faixa   <- tibble(
  preditor = names(medidos),
  minimo   = sapply(medidos, min),
  maximo   = sapply(medidos, max)
)

# 11. Tudo junto, numa lista com partes nomeadas.
list(
  coeficientes = coeficientes,
  preditores   = preditores,
  ajuste       = ajuste,
  caminhos     = caminhos,
  comparacao   = comparacao,
  correlacoes  = correlacoes,
  pressupostos = pressupostos,
  influencia   = influencia,
  faixa        = faixa,
  amostra      = amostra,
  faltantes    = faltantes,
  dados        = dados_analise,
  modelo       = modelo
)")

trechos_multipla <- list(
  categorias = "
# As categorias como fator, com a de referência em primeiro lugar: é com ela
# que as outras se comparam.
dados_analise <- dados_analise |>
  mutate(
    <<REFERENCIAS>>
  )",
  correlacoes = "# 7. A correlação entre os preditores numéricos, dois a dois, da mais forte à
#    mais fraca: é ela que está por trás de um VIF alto.
r_entre     <- cor(select(dados_analise, <<NUMERICOS>>))
acima       <- which(upper.tri(r_entre), arr.ind = TRUE)
correlacoes <- tibble(
  preditor = rownames(r_entre)[acima[, 1]],
  com      = colnames(r_entre)[acima[, 2]],
  r        = r_entre[acima]
) |>
  arrange(desc(abs(r)))",
  sem_correlacoes = "# 7. Com um preditor numérico só, não há correlação entre eles para mostrar.
correlacoes <- tibble(preditor = character(), com = character(), r = numeric())"
)


# A figura principal -----------------------------------------------------------
#
# grafico_dispersao(), num modelo com vários preditores: um painel por preditor
# numérico. O ponto é o que se observou, descontado o efeito dos outros
# preditores (o resíduo parcial, na unidade da resposta).

grafico_dispersao_multipla <- function(resultado, nome_resultado, rotulo_x, rotulo_y, titulo, explicacao,
                                       mostrar_tendencia, mostrar_coeficiente, mostrar_faixa, coluna_cores,
                                       rotulo_cores, vetor_cores, casas, tamanho_texto, fonte,
                                       mostrar_codigo) {
  if (!is.null(rotulo_x)) {
    stop("Com vários preditores, cada painel tem o nome do seu: escreva-os em rotulos =, de ",
         "modelar_resposta(), e tire rotulo_x.", call. = FALSE)
  }
  nomes <- resultado$nomes
  com_cor <- !is.null(coluna_cores)
  texto_explicacao <- paste0(
    "Pontos: observações, com os outros preditores na média",
    if (mostrar_tendencia) "; linha: efeito do preditor",
    if (mostrar_tendencia && mostrar_faixa) paste0("; faixa: IC de ", format(nomes$confianca * 100), "%"), ".")

  t <- trechos_grafico_multipla
  preparo <- c(
    if (com_cor) trecho_de_cores(vetor_cores),
    t$pontos,
    if (mostrar_tendencia) t$linhas,
    if (mostrar_coeficiente) t$coeficientes,
    trechos_grafico_dispersao$eixos
  )
  linhas_labs <- c(
    if (!is.null(titulo)) "    title    = \"<<TITULO>>\",",
    if (explicacao) "    subtitle = \"<<EXPLICACAO>>\",",
    if (com_cor) "    colour   = \"<<ROTULO_CORES>>\",",
    "    x        = NULL,",
    "    y        = \"<<ROTULO_Y>>\""
  )
  camadas <- c(
    "ggplot(pontos, aes(x = x, y = y))",
    if (com_cor) "  geom_point(aes(colour = cor_dos_pontos), size = 1.8, alpha = 0.6)" else
      "  geom_point(size = 1.8, alpha = 0.5, colour = \"#2E7D8F\")",
    if (mostrar_tendencia && mostrar_faixa)
      "  geom_ribbon(data = linhas, aes(ymin = y - margem, ymax = y + margem), fill = \"#62B6B7\", alpha = 0.4)",
    if (mostrar_tendencia) "  geom_line(data = linhas, colour = \"#0F3B5F\", linewidth = 1)",
    if (mostrar_coeficiente) t$texto,
    "  facet_wrap(vars(painel), scales = \"free_x\", ncol = <<COLUNAS>>, strip.position = \"bottom\",
             labeller = label_wrap_gen(<<LARGURA_NOME>>))",
    "  scale_x_continuous(labels = numeros_do_eixo, n.breaks = 4)",
    if (mostrar_coeficiente)
      "  scale_y_continuous(labels = numeros_do_eixo, expand = expansion(mult = c(0.05, 0.15)))" else
        "  scale_y_continuous(labels = numeros_do_eixo)",
    if (com_cor) "  scale_colour_manual(values = cores)",
    paste(c("  labs(", linhas_labs, "  )"), collapse = "\n"),
    trechos_grafico_reta$tema,
    "  theme(strip.placement = \"outside\", strip.background = element_blank(),
        strip.text = element_text(size = <<TAMANHO_PAINEL>>),
        axis.title.y = element_text(margin = margin(r = 8)),
        panel.spacing.x = unit(14, \"pt\"))"
  )
  receita <- paste(c(trimws(preparo), paste0("# A figura, camada por camada.\n",
                                             paste(camadas, collapse = " +\n"))), collapse = "\n\n")

  quantos <- length(nomes$numericos)
  # Com gsub(), porque preencher_receita() tiraria o espaço do fim.
  receita <- gsub("<<COR_DOS_PONTOS>>", if (com_cor) paste0("cor_dos_pontos = factor(", coluna_cores, "), ") else "",
                  receita, fixed = TRUE)
  receita <- preencher_receita(receita, list(
    RESULTADO          = nome_resultado,
    RESPOSTA           = nomes$resposta,
    GRUPOS             = coluna_cores,
    PAINEIS            = escrever_nomeados(nomes$rotulos[nomes$numericos]),
    LARGURA_NOME       = if (is.element(quantos, c(1, 2, 4))) 32 else 18,
    COLUNAS            = if (quantos == 1) 1 else if (is.element(quantos, c(2, 4))) 2 else 3,
    ROTULO_Y           = ou_entao(rotulo_y, nomes$rotulo_resposta),
    ROTULO_CORES       = ou_entao(rotulo_cores, if (!com_cor) "" else if (is.element(coluna_cores, nomes$explicadoras))
      nomes$rotulos[[coluna_cores]] else coluna_cores),
    TITULO             = ou_entao(titulo, ""),
    EXPLICACAO         = texto_explicacao,
    CONFIANCA          = nomes$confianca,
    CASAS              = casas,
    TAMANHO            = tamanho_texto,
    FAMILIA_TEXTO      = if (fonte == "serif") ", family = \"serif\"" else "",
    FAMILIA_TEMA       = if (fonte == "serif") ", base_family = \"serif\"" else "",
    TAMANHO_COEFICIENTE = round(3.4 * tamanho_texto / 12, 1),
    TAMANHO_PAINEL     = round(11 * tamanho_texto / 12, 1),
    TAMANHO_EXPLICACAO = round(10 * tamanho_texto / 12, 1)
  ))
  executar_receita(
    receita        = receita,
    objetos        = rlang::set_names(list(resultado), nome_resultado),
    pacotes        = c("tidyr", "dplyr", "ggplot2"),
    mostrar_codigo = mostrar_codigo
  )
}

# Um vetor com nomes como código R, um por linha.
escrever_nomeados <- function(x) {
  paste0("c(", paste0(names(x), " = ", encodeString(x, quote = "\""), collapse = ",\n             "), ")")
}

trechos_grafico_multipla <- list(
  pontos = "
# O modelo, os nomes dos painéis e, de cada preditor numérico, o coeficiente e
# o seu erro padrão.
modelo  <- <<RESULTADO>>$modelo
paineis <- <<PAINEIS>>
b       <- coef(modelo)[names(paineis)]
ep      <- sqrt(diag(vcov(modelo)))[names(paineis)]

# Cada ponto é a observação sem o efeito dos outros preditores: a média da
# resposta, mais o efeito deste preditor, mais o resíduo.
media_y <- mean(<<RESULTADO>>$dados$<<RESPOSTA>>)
pontos  <- <<RESULTADO>>$dados |>
  mutate(<<COR_DOS_PONTOS>>residuo = residuals(modelo)) |>
  pivot_longer(all_of(names(paineis)), names_to = \"preditor\", values_to = \"x\") |>
  mutate(media_x = mean(x), .by = preditor) |>
  mutate(y      = media_y + b[preditor] * (x - media_x) + residuo,
         painel = factor(paineis[preditor], levels = unique(paineis)))",
  linhas = "
# A linha de cada painel e o seu intervalo de confiança, do menor ao maior
# valor medido. A incerteza é a da média mais a da inclinação, e cresce longe do
# meio.
linhas <- pontos |>
  reframe(x = seq(min(x), max(x), length.out = 100), media_x = first(media_x),
          .by = c(preditor, painel)) |>
  mutate(y      = media_y + b[preditor] * (x - media_x),
         margem = qt((1 + <<CONFIANCA>>) / 2, df.residual(modelo)) *
           sqrt(sigma(modelo)^2 / nobs(modelo) + (x - media_x)^2 * ep[preditor]^2))",
  coeficientes = "
# O coeficiente e o p de cada painel, com vírgula decimal e, nos coeficientes
# pequenos, as casas que mostram dois algarismos.
com_virgula <- function(x, casas = 2) {
  formatC(x, format = \"f\", digits = casas, decimal.mark = \",\")
}
p <- coef(summary(modelo))[names(paineis), 4]
casas_de_b    <- pmin(pmax(1 - floor(log10(abs(b))), <<CASAS>>), 8)
textos_painel <- pontos |>
  summarise(x = if_else(first(b[preditor]) < 0, max(x), min(x)),
            direita = if_else(first(b[preditor]) < 0, 1, 0), .by = c(preditor, painel)) |>
  mutate(texto = paste0(\"b = \", mapply(com_virgula, b[preditor], casas_de_b[preditor]),
                        if_else(p[preditor] < 0.001, \"; p < 0,001\",
                                paste(\"; p =\", com_virgula(p[preditor], 3)))))",
  texto = "  geom_text(data = textos_painel, aes(x = x, y = Inf, label = texto, hjust = direita),
            vjust = 1.3, size = <<TAMANHO_COEFICIENTE>>, colour = \"#0F3B5F\"<<FAMILIA_TEXTO>>)"
)


# As receitas para qualquer análise --------------------------------------------

# Os marcadores que só o modelo com vários preditores usa.
marcadores_multipla <- function(resultado) {
  if (!inherits(resultado, "clara_multipla")) return(NULL)
  nomes <- resultado$nomes
  list(
    ROTULOS = escrever_nomeados(nomes$rotulos),
    REFERENCIA = if (length(nomes$categorias)) escrever_nomeados(nomes$referencia) else "character()",
    NOTA_REFERENCIA = if (length(nomes$categorias)) paste0(
      "Categoria de referência: ", paste0(nomes$rotulos[nomes$categorias], ", ", nomes$referencia,
                                           collapse = "; "), ".") else "",
    CASAS_ERRO = max(2, 1 - floor(log10(resultado$ajuste$erro_padrao)))
  )
}

receitas_efeito$regressao_multipla <- "
# Tamanho de efeito, a partir dos testes F. R²: a fração da variação da
# resposta que o modelo inteiro explica. R² parcial: a parte do que os outros
# preditores deixaram sem explicar que cada um explica. Eles não se somam.
ajuste     <- <<RESULTADO>>$ajuste
preditores <- <<RESULTADO>>$preditores
r2 <- F_to_eta2(c(ajuste$f, preditores$f),
                df          = c(ajuste$gl_modelo, preditores$gl),
                df_error    = ajuste$gl_residuos,
                ci          = <<CONFIANCA>>,
                alternative = \"two.sided\")

# Os limites de Cohen para a regressão múltipla (f² de 0,02; 0,15; 0,35),
# escritos como R²: 0,02; 0,13; 0,26.
tibble(
  medida = c(\"R² do modelo\", paste(\"R² parcial de\", <<ROTULOS>>[preditores$preditor])),
  valor  = r2$Eta2_partial,
  ic_inf = r2$CI_low,
  ic_sup = r2$CI_high
) |>
  mutate(leitura = case_when(
    valor < 0.02 ~ \"muito pequeno\",
    valor < 0.13 ~ \"pequeno\",
    valor < 0.26 ~ \"médio\",
    .default     = \"grande\"
  ))"

# Trechos das frases que servem também à superfície de resposta.

# Os números, como se escrevem em português.
trecho_texto_numeros <- "# 1. Números com vírgula decimal, e o p como se escreve em texto científico. Um
#    coeficiente pequeno ganha as casas que mostram dois algarismos dele.
com_virgula <- function(x, casas = 2) {
  formatC(x, format = \"f\", digits = casas, decimal.mark = \",\")
}
texto_p <- function(p) {
  case_when(p < 0.001 ~ \"*p* < 0,001\",
            .default  = paste(\"*p* =\", com_virgula(p, 3)))
}
casas_de <- function(x) pmin(pmax(<<CASAS>>, 1 - floor(log10(abs(x)))), 8)
medida   <- function(x, referencia = x) mapply(com_virgula, x, casas_de(referencia))
juntar   <- function(x) str_flatten_comma(x, last = \" e \")"

# A amostra e as linhas de fora.
trecho_texto_amostra <- "# 3. A amostra e, se linhas ficaram de fora, em que coluna faltavam valores.
onde <- faltantes |>
  filter(faltam > 0) |>
  mutate(texto = paste(faltam, \"em\", coalesce(rotulos[coluna], \"<<ROTULO_RESPOSTA>>\")))
texto_amostra <- case_when(
  amostra$excluidas == 0 ~
    paste0(\"A análise reuniu \", amostra$usadas, \" observações com <<ROTULO_RESPOSTA>> e os \",
           nrow(preditores), \" preditores: \", juntar(preditores$rotulo), \".\"),
  .default =
    paste0(\"Das \", amostra$total, \" observações, \", amostra$excluidas,
           if_else(amostra$excluidas == 1, \" foi excluída\", \" foram excluídas\"),
           \" por falta de alguma das variáveis (faltavam \", juntar(onde$texto), \"); a análise usou \", amostra$usadas,
           \", com <<ROTULO_RESPOSTA>> e os \", nrow(preditores), \" preditores: \", juntar(preditores$rotulo), \".\")
)"

# O que os testes dos pressupostos mostraram.
trecho_texto_pressupostos <- "# 12. Pressupostos: o que cada teste mostrou, sem transformar p alto em prova.
frases_testes <- pressupostos |>
  mutate(frase = case_when(
    is.na(p) ~ paste0(pressuposto, \": \", teste, \" não calculado.\"),
    .default = paste0(pressuposto, \", pelo teste de \", teste, \" (estatística = \", com_virgula(estatistica, 3), \"; \",
                      texto_p(p), \"): \", if_else(p >= alfa, \"sem evidência contra o pressuposto.\",
                                               \"o teste rejeitou o pressuposto.\"))))
texto_pressupostos <- paste(
  paste(frases_testes$frase, collapse = \" \"),
  \"Esses testes não comprovam os pressupostos; os gráficos dos resíduos e o delineamento completam a avaliação.\"
)"

# As observações que passaram dos limites.
trecho_texto_sinais <- "# 13. Influência: quantas observações conferir. maior é a maior distância de Cook.
primeiras <- head(influencia$linha_da_base, 8)
linhas    <- paste0(if_else(length(primeiras) == 1, \"linha \", \"linhas \"), juntar(primeiras), \" da base\",
                    if_else(nrow(influencia) > 8, \", entre outras\", \"\"))
maior     <- if (nrow(influencia) == 0) 0 else influencia$cook[1]
texto_sinais <- case_when(
  nrow(influencia) == 0 ~
    \"Nenhuma observação ultrapassou os limites usuais de resíduo, alavancagem ou distância de Cook.\",
  nrow(influencia) == 1 ~
    paste0(\"Uma observação (\", linhas, \") ultrapassou um dos limites usuais de resíduo, alavancagem \",
           \"ou distância de Cook; ela merece conferência na planilha, sem exclusão automática.\"),
  .default =
    paste0(nrow(influencia), \" observações (\", linhas, \") ultrapassaram algum dos limites usuais de \",
           \"resíduo, alavancagem ou distância de Cook; elas merecem conferência na planilha, sem exclusão automática.\")
)"

receitas_textos$regressao_multipla <- paste0("
", trecho_texto_numeros, "

# 2. As peças do resultado que as frases usam.
alfa         <- <<ALFA>>
rotulos      <- <<ROTULOS>>
referencia   <- <<REFERENCIA>>
amostra      <- <<RESULTADO>>$amostra
faltantes    <- <<RESULTADO>>$faltantes
ajuste       <- <<RESULTADO>>$ajuste
preditores   <- <<RESULTADO>>$preditores |>
  mutate(rotulo = rotulos[preditor])
coeficientes <- <<RESULTADO>>$coeficientes
caminhos     <- <<RESULTADO>>$caminhos |>
  mutate(rotulo = paste0(rotulos[preditor], if_else(categoria == \"\", \"\", paste0(\" (\", categoria, \")\"))))
comparacao   <- <<RESULTADO>>$comparacao
correlacoes  <- <<RESULTADO>>$correlacoes
pressupostos <- <<RESULTADO>>$pressupostos
influencia   <- <<RESULTADO>>$influencia
faixa        <- <<RESULTADO>>$faixa

", trecho_texto_amostra, "

# 4. O teste do modelo inteiro.
numeros_f <- paste0(\"(*F*(\", ajuste$gl_modelo, \", \", ajuste$gl_residuos, \") = \", com_virgula(ajuste$f),
                    \"; \", texto_p(ajuste$p), \"; R² = \", com_virgula(ajuste$r2, 3), \"; R² ajustado = \",
                    com_virgula(ajuste$r2_ajustado, 3), \")\")
texto_teste <- case_when(
  ajuste$p < alfa ~ paste0(\"Pela regressão linear múltipla, houve evidência de que os preditores, em conjunto, \",
                           \"acompanham <<ROTULO_RESPOSTA>> \", numeros_f, \".\"),
  .default = paste0(\"Pela regressão linear múltipla, não houve evidência de que os preditores, em conjunto, \",
                    \"acompanhem <<ROTULO_RESPOSTA>> \", numeros_f, \".\")
)

# 5. Os coeficientes com evidência, um a um, sempre com os outros preditores no
#    mesmo valor. Nas categorias, a comparação é com a de referência.
contam    <- filter(preditores, p < alfa)
nao_contam <- filter(preditores, p >= alfa)
frases <- coeficientes |>
  filter(preditor %in% contam$preditor) |>
  mutate(
    numeros = paste0(\"(IC <<NIVEL>>%: \", medida(ic_inf, estimativa), \" a \", medida(ic_sup, estimativa), \"; \", texto_p(p), \")\"),
    frase   = if_else(
      categoria == \"\",
      paste0(if_else(estimativa > 0, \"aumentou \", \"diminuiu \"), medida(abs(estimativa), estimativa), \" \", numeros,
             \" a cada unidade de \", rotulos[preditor]),
      paste0(\"em \", rotulos[preditor], \" \", categoria, \", ficou \", medida(abs(estimativa), estimativa),
             if_else(estimativa > 0, \" acima\", \" abaixo\"), \" de \", referencia[preditor], \", a referência \", numeros))
  )
texto_coeficientes <- if (nrow(contam) == 0) {
  \"Nenhum preditor mostrou relação com <<ROTULO_RESPOSTA>> depois de descontados os outros.\"
} else {
  paste0(\"Com os outros preditores no mesmo valor, <<ROTULO_RESPOSTA>>, em média, \",
         str_flatten(frases$frase, collapse = \"; \", last = \" e \"), \".\")
}

# 6. Os que não mostraram evidência: p alto não prova que não há relação.
texto_sem_evidencia <- if (nrow(nao_contam) == 0) \"\" else {
  paste0(\"Com os outros no modelo, não houve evidência de relação com \",
         juntar(paste0(nao_contam$rotulo, \" (\", texto_p(nao_contam$p), \")\")),
         if (ajuste$p < alfa) paste0(
           \". Isso não mostra que a relação não existe, e sim que, conhecidos os outros preditores, \",
           if (nrow(nao_contam) == 1) \"este não acrescentou\" else \"estes não acrescentaram\",
           \" informação que se pudesse detectar.\") else \".\")
}

# 7. A equação do modelo.
parcelas <- coeficientes |>
  filter(preditor != \"intercepto\") |>
  mutate(texto = paste0(if_else(estimativa < 0, \" - \", \" + \"), medida(abs(estimativa), estimativa),
                        if_else(categoria == \"\", paste0(\" × \", rotulos[preditor]),
                                paste0(\" (se \", rotulos[preditor], \" for \", categoria, \")\"))))
texto_equacao <- paste0(\"O modelo ajustado foi <<ROTULO_RESPOSTA>> = \", medida(coeficientes$estimativa[1]),
                        paste(parcelas$texto, collapse = \"\"), \".\")

# 8. Tamanho de efeito: o R² do modelo, nos limites de Cohen, e quem mais
#    acrescentou, pelo R² parcial.
classe <- case_when(
  ajuste$r2 < 0.02 ~ \"muito pequeno\",
  ajuste$r2 < 0.13 ~ \"pequeno\",
  ajuste$r2 < 0.26 ~ \"médio\",
  .default         = \"grande\"
)
em_ordem <- arrange(preditores, desc(r2_parcial))
texto_efeito <- paste0(
  \"O modelo explicou \", com_virgula(100 * ajuste$r2, 1), \"% da variação de <<ROTULO_RESPOSTA>>, um efeito \", classe,
  \" pelos critérios de referência de Cohen, e o erro típico da previsão foi de \",
  com_virgula(ajuste$erro_padrao, <<CASAS_ERRO>>), \". Pelo R² parcial, quem mais acrescentou aos outros foi \",
  em_ordem$rotulo[1], \" (\", com_virgula(em_ordem$r2_parcial[1], 3), \"), seguido de \",
  juntar(paste0(em_ordem$rotulo[-1], \" (\", com_virgula(em_ordem$r2_parcial[-1], 3), \")\")), \".\"
)

# 9. Colinearidade: o VIF e, quando ele é alto, o que fazer.
pior  <- arrange(preditores, desc(vif))
altos <- filter(pior, vif >= if (pior$vif[1] >= 10) 10 else 5)
par   <- if (nrow(correlacoes) == 0) \"\" else paste0(
  \" A correlação mais forte foi entre \", rotulos[correlacoes$preditor[1]], \" e \", rotulos[correlacoes$com[1]],
  \" (*r* = \", com_virgula(correlacoes$r[1]), \").\")
texto_colinearidade <- if (pior$vif[1] < 5) {
  paste0(\"A colinearidade não preocupa: o maior fator de inflação da variância (VIF) foi \",
         com_virgula(pior$vif[1], 1), \", em \", pior$rotulo[1], \", abaixo de 5.\")
} else if (pior$vif[1] < 10) {
  paste0(\"Há colinearidade moderada: o VIF ficou entre 5 e 10 em \",
         juntar(paste0(altos$rotulo, \" (\", com_virgula(altos$vif, 1), \")\")), \".\", par,
         \" Os intervalos desses coeficientes já saem mais largos por causa dela.\")
} else {
  paste0(\"Há colinearidade alta: o VIF passou de 10 em \",
         juntar(paste0(altos$rotulo, \" (\", com_virgula(altos$vif, 1), \")\")), \".\", par,
         \" O erro padrão desses coeficientes é cerca de \", com_virgula(sqrt(pior$vif[1]), 1),
         \" vezes o que seria sem a sobreposição, e eles não devem ser lidos um a um. O teste do modelo, o R² e a \",
         \"previsão dentro da faixa medida continuam valendo. Para falar de cada preditor, fique com um dos que \",
         \"medem a mesma coisa, escolhido pelo que se sabe do assunto, ou resuma-os numa medida só.\")
}

# 10. Sozinho e com os outros: quem muda de sinal ou de conclusão?
mudou <- caminhos |>
  filter(sign(sozinho) != sign(com_os_outros) & (p < alfa | p_sozinho < alfa) |
           (p < alfa) != (p_sozinho < alfa)) |>
  mutate(texto = paste0(rotulo, \" passou de \", medida(sozinho), \" (\", texto_p(p_sozinho), \"), sem os outros, para \",
                        medida(com_os_outros), \" (\", texto_p(p), \"), com os outros\"))
texto_caminhos <- if (nrow(mudou) == 0) {
  mais <- slice_max(caminhos, abs(log(abs(com_os_outros / sozinho))), n = 1, with_ties = FALSE)
  paste0(\"Nenhum coeficiente mudou de sinal nem de conclusão entre o preditor sozinho e o modelo com todos. O que mais \",
         \"mudou de tamanho foi o de \", mais$rotulo, \", de \", medida(mais$sozinho), \", sem os outros, para \",
         medida(mais$com_os_outros), \", com os outros.\")
} else {
  paste0(\"O coeficiente depende de quem mais está no modelo: \", str_flatten(mudou$texto, collapse = \"; \"), \".\")
}

# 11. A escolha dos preditores: a ClaRa mostra o que muda, e não escolhe.
menor <- slice_min(comparacao, aic, n = 1, with_ties = FALSE)
texto_selecao <- paste0(
  \"Todos os preditores escolhidos ficaram no modelo, com evidência ou sem ela: retirar os de *p* alto e testar de \",
  \"novo nos mesmos dados deixa os *p* e os intervalos otimistas. \",
  if (menor$modelo == \"todos os preditores\") paste0(
    \"Entre o modelo inteiro e os que perdem um preditor, o inteiro teve o menor AIC (\", com_virgula(menor$aic, 1), \").\"
  ) else paste0(
    \"O modelo \", str_replace(menor$modelo, \"^sem (.*)$\", function(x) paste(\"sem\", rotulos[str_remove(x, \"^sem \")])),
    \" teve AIC \", com_virgula(-menor$diferenca, 1), if_else(-menor$diferenca < 2, \" menor, um empate na prática.\",
    \" menor: ele descreve os dados com um preditor a menos, o que é uma comparação, e não uma ordem para tirá-lo.\"))
)

", trecho_texto_pressupostos, "

", trecho_texto_sinais, "

# Se uma observação pesa muito (Cook acima de 1), o que muda sem ela.
trocam    <- filter(caminhos, sign(sem_a_linha) != sign(com_os_outros) | (p < alfa) != (p_sem_a_linha < alfa))
sem_ela   <- caminhos |>
  mutate(texto = paste0(rotulo, \", de \", medida(com_os_outros), \" (\", texto_p(p), \") para \",
                        medida(sem_a_linha, com_os_outros), \" (\", texto_p(p_sem_a_linha), \")\"))
texto_influencia <- paste0(
  texto_sinais,
  if (isTRUE(maior > 1)) paste0(
    \" A linha \", influencia$linha_da_base[1], \" pesa muito no resultado (distância de Cook de \", com_virgula(maior),
    \", acima de 1). Sem ela, os coeficientes mudam assim: \", str_flatten(sem_ela$texto, collapse = \"; \"), \". \",
    if (nrow(trocam) > 0) \"A conclusão muda com uma linha só: relate os dois resultados.\" else
      \"As conclusões não mudam.\") else \"\"
)

# 14. Alerta: o que pede cuidado antes de concluir, do mais grave ao menos.
rejeitou <- function(nome) any(pressupostos$p[pressupostos$teste == nome] < alfa, na.rm = TRUE)
robusto  <- filter(caminhos, (p < alfa) != (p_robusto < alfa))
avisos <- c(
  if (rejeitou(\"Durbin-Watson\")) paste0(
    \"Os resíduos mostraram dependência na ordem das linhas (Durbin-Watson). Observações vizinhas parecidas tornam os \",
    \"intervalos e os *p* otimistas; confira o delineamento antes de concluir.\"),
  if (rejeitou(\"Tukey\")) paste0(
    \"Sobrou uma curva que as linhas retas não acompanham. Procure no gráfico dos resíduos e nos painéis da figura o \",
    \"preditor em que ela aparece; o logaritmo da resposta ou do preditor costuma resolver em pesos e comprimentos.\"),
  if (rejeitou(\"Breusch-Pagan\")) paste0(
    \"A variância dos resíduos mudou com o valor ajustado (Breusch-Pagan). Com o erro padrão robusto (HC3), que \",
    \"dispensa a variância constante, \",
    if (nrow(robusto) == 0) \"as conclusões sobre os coeficientes foram as mesmas.\" else paste0(
      \"a conclusão mudou em \", juntar(paste0(robusto$rotulo, \" (de \", texto_p(robusto$p), \" para \",
                                             texto_p(robusto$p_robusto), \")\")), \".\")),
  if (rejeitou(\"Shapiro-Wilk\")) paste0(
    \"Os resíduos se afastaram da normalidade\",
    if (amostra$usadas >= 30) \"; com 30 ou mais observações, os coeficientes são pouco sensíveis a esse desvio, mas confira no gráfico Q-Q se há valores extremos.\" else
      \". Avalie o tamanho do desvio no gráfico Q-Q.\"),
  if (amostra$usadas / nrow(coeficientes) < 10) paste0(
    \"Há só \", com_virgula(amostra$usadas / nrow(coeficientes), 1), \" observações por coeficiente. Com menos de 10, o \",
    \"modelo se ajusta também ao acaso da amostra, e o R² sai otimista.\")
)
texto_alerta <- if (length(avisos)) paste(avisos, collapse = \" \") else paste0(
  \"Os testes formais não detectaram os desvios examinados, mas o gráfico dos resíduos e o delineamento continuam \",
  \"necessários: observações vizinhas no espaço ou no tempo, ou do mesmo indivíduo, não são independentes.\")

# 15. O que o modelo não diz: causa e valores fora do que se mediu.
curto <- function(x) sapply(signif(x, 4), format, decimal.mark = \",\")
texto_limites <- paste0(
  \"Cada coeficiente compara observações com os mesmos valores dos outros preditores. Se os valores dos preditores não \",
  \"foram sorteados num experimento, ele descreve uma associação, e não causa e efeito: uma variável fora do modelo \",
  \"pode explicar parte dela. O modelo vale na faixa medida (\",
  str_flatten(paste0(rotulos[faixa$preditor], \", de \", curto(faixa$minimo), \" a \", curto(faixa$maximo)), collapse = \"; \"),
  \") e para combinações de valores que aparecem juntas nos dados.\"
)

# 16. Síntese, notas das tabelas e legenda da figura.
texto_sintese <- paste0(
  \"Em \", amostra$usadas, \" observações, o modelo com \", nrow(preditores), \" preditores explicou \",
  com_virgula(100 * ajuste$r2, 1), \"% da variação de <<ROTULO_RESPOSTA>> (\", texto_p(ajuste$p), \"). \",
  if (nrow(contam) == 0) \"Nenhum preditor mostrou relação com ela depois de descontados os outros.\" else paste0(
    \"Com os outros no mesmo valor, houve evidência de relação com \", juntar(contam$rotulo),
    if (nrow(nao_contam) > 0) paste0(\", e não com \", juntar(nao_contam$rotulo)) else \"\", \".\"),
  if (pior$vif[1] >= 10) \" Com a colinearidade alta, os coeficientes não devem ser lidos um a um.\" else \"\",
  if (isTRUE(maior > 1) && nrow(trocam) > 0) paste0(
    \" A conclusão sobre \", juntar(trocam$rotulo), \" depende da linha \", influencia$linha_da_base[1], \" da base.\") else \"\"
)
texto_nota_tabela <- str_squish(paste0(
  \"B: mudança média em <<ROTULO_RESPOSTA>> a cada unidade do preditor, com os outros no mesmo valor; EP: erro padrão; \",
  \"IC: intervalo de confiança de <<NIVEL>>%; β: coeficiente padronizado, em desvios padrão, só nos preditores \",
  \"numéricos. <<NOTA_REFERENCIA>>\"
))
texto_nota_resumo <- paste0(
  \"F e p: teste de cada preditor com os outros no modelo; GL dos resíduos: \", ajuste$gl_residuos, \". R² parcial: a parte \",
  \"do que os outros deixaram sem explicar que o preditor explica. VIF: fator de inflação da variância\",
  if (any(preditores$gl > 1)) \"; nas categorias, o GVIF elevado a 1/GL\" else \"\",
  \". Modelo inteiro: n = \", ajuste$n, \"; F(\", ajuste$gl_modelo, \", \", ajuste$gl_residuos, \") = \", com_virgula(ajuste$f),
  \"; R² = \", com_virgula(ajuste$r2, 3), \"; R² ajustado = \", com_virgula(ajuste$r2_ajustado, 3), \".\"
)
texto_legenda_figura <- paste0(
  \"Efeito de cada preditor numérico sobre <<ROTULO_RESPOSTA>>, com os outros preditores na média. Os pontos são as \",
  \"observações, descontado o efeito dos outros preditores; a linha, o efeito estimado; a faixa, o intervalo de \",
  \"confiança de <<NIVEL>>%.\"
)

# 17. Todas as frases, numa lista com partes nomeadas.
list(
  amostra        = texto_amostra,
  teste          = texto_teste,
  coeficientes   = texto_coeficientes,
  sem_evidencia  = texto_sem_evidencia,
  equacao        = texto_equacao,
  efeito         = texto_efeito,
  colinearidade  = texto_colinearidade,
  caminhos       = texto_caminhos,
  selecao        = texto_selecao,
  pressupostos   = texto_pressupostos,
  influencia     = texto_influencia,
  alerta         = texto_alerta,
  limites        = texto_limites,
  sintese        = texto_sintese,
  nota_tabela    = texto_nota_tabela,
  nota_resumo    = texto_nota_resumo,
  legenda_figura = texto_legenda_figura
) |>
  lapply(as.character)")

# Os resíduos vêm do modelo, como na regressão simples; muda o que se lê.
receitas_residuos$regressao_multipla <- gsub(
  "a reta serve e a variância", "as linhas retas servem e a variância",
  gsub("(pela reta)", "(pelo modelo)", receitas_residuos$regressao, fixed = TRUE), fixed = TRUE)
receitas_qq$regressao_multipla <- receitas_qq$regressao

# As duas tabelas: os coeficientes e o que cada preditor acrescenta.
receitas_tabela_teste$regressao_multipla <- "<<NUMEROS>>
# Um coeficiente pequeno ganha as casas que mostram dois algarismos dele.
casas_de <- function(x) pmin(pmax(<<CASAS>>, 1 - floor(log10(abs(x)))), 8)
medida   <- function(x, referencia) mapply(com_virgula, x, casas_de(referencia))

# 2. A tabela dos coeficientes, um por linha.
rotulos <- <<ROTULOS>>
tabela <- <<RESULTADO>>$coeficientes |>
  transmute(Termo         = case_when(preditor == \"intercepto\" ~ \"Intercepto\",
                                      categoria == \"\"          ~ rotulos[preditor],
                                      .default                 = paste0(rotulos[preditor], \": \", categoria)),
            B             = medida(estimativa, estimativa),
            EP            = medida(ep, estimativa),
            `<<ROTULO_IC>>`      = paste(medida(ic_inf, estimativa), \"a\", medida(ic_sup, estimativa)),
            β             = com_virgula(padronizado),
            t             = com_virgula(t),
            p             = texto_p(p))

# 3. A tabela no tema escolhido.
tabela |>
  <<TEMA>> <<NOTA>>"

receitas_tabela_resumo$regressao_multipla <- "<<NUMEROS>>

# 2. O que cada preditor acrescenta aos outros, do maior R² parcial ao menor.
rotulos <- <<ROTULOS>>
tabela <- <<RESULTADO>>$preditores |>
  arrange(desc(r2_parcial)) |>
  transmute(Preditor     = rotulos[preditor],
            GL           = gl,
            F            = com_virgula(f),
            p            = texto_p(p),
            `R² parcial` = com_virgula(r2_parcial, 3),
            VIF          = com_virgula(vif, 1))

# 3. A tabela no tema escolhido.
tabela |>
  <<TEMA>> <<NOTA>>"


# Exibição no console ----------------------------------------------------------

#' @export
print.clara_multipla <- function(x, ...) {
  cat("\nRegressão linear múltipla:", x$nomes$rotulo_resposta, "em função de",
      toString(x$nomes$rotulos), "\n")
  cat(x$amostra$usadas, "observações")
  if (x$amostra$excluidas > 0) {
    cat(" (", x$amostra$excluidas, " de ", x$amostra$total, " excluídas por falta de alguma variável)", sep = "")
  }
  cat("\n")
  if (length(x$nomes$categorias)) {
    cat("Categoria de referência: ", paste0(x$nomes$categorias, " = ", x$nomes$referencia, collapse = "; "),
        "\n", sep = "")
  }

  cat("\n# O modelo inteiro\n")
  cat("F(", x$ajuste$gl_modelo, ", ", x$ajuste$gl_residuos, ") = ", formatar_numero(x$ajuste$f), "; ",
      formatar_p(x$ajuste$p, no_texto = TRUE), "; R² = ", formatar_numero(x$ajuste$r2, 3), "; R² ajustado = ",
      formatar_numero(x$ajuste$r2_ajustado, 3), "\n", sep = "")

  cat("\n# Coeficientes (cada um com os outros preditores no mesmo valor)\n")
  print(x$coeficientes)

  cat("\n# O que cada preditor acrescenta aos outros\n")
  print(x$preditores)
  if (max(x$preditores$vif) >= 10) {
    cat("VIF acima de 10: há preditores que medem quase a mesma coisa. Não leia os coeficientes um a um.\n")
  }

  cat("\n# Sozinho, com os outros e sem a linha de maior Cook\n")
  print(x$caminhos)

  cat("\n# Pressupostos\n")
  print(x$pressupostos)
  if (!x$nomes$avaliar_autocorrelacao) {
    cat("A independência vem do delineamento; para testá-la pela ordem das linhas, ",
        "use avaliar_autocorrelacao = TRUE.\n", sep = "")
  }

  cat("\n# Influência\n")
  if (nrow(x$influencia) == 0) {
    cat("Nenhuma observação passou dos limites de resíduo, alavancagem ou Cook.\n")
  } else {
    print(x$influencia)
    cat("Sinais para conferir na planilha, não para apagar linhas.\n")
  }

  cat("\nPartes do resultado: $coeficientes $preditores $ajuste $caminhos $comparacao $correlacoes",
      "$pressupostos $influencia $faixa $amostra $faltantes $dados $modelo\n")
  invisible(x)
}
