# =============================================================================
#  ClaRa: a resposta às doses, por polinômios ortogonais
# =============================================================================
#
#  modelar_doses() analisa o experimento de um fator com níveis numéricos (doses,
#  densidades, temperaturas). Com níveis assim, a pergunta é a forma da resposta
#  ao longo da dose, e não quais médias diferem entre si.
#
#  A conta é a da ANOVA, com o efeito das doses dividido em linear, quadrático e
#  cúbico, todos testados com o erro da ANOVA. Quatro cuidados:
#
#  - o grau vai escrito na chamada; $sugestao diz o que os testes indicam;
#  - $falta_de_ajuste mostra o que a curva escolhida deixa de fora. Quando o grau é
#    o número de doses menos um, a curva passa por todas as médias, e não sobra nada
#    para testar;
#  - o máximo e o mínimo só se relatam com evidência de curva e com o intervalo
#    inteiro dentro da faixa testada ($conclusao);
#  - a repetição é a unidade que recebeu a dose. Com unidade =, os peixes do mesmo
#    tanque viram uma média antes da análise.
#
#  A figura é grafico_dispersao(), desenhada por grafico_dispersao_doses().
# =============================================================================


# As conferências --------------------------------------------------------------

# Confere se as colunas servem. Cada mensagem diz o que fazer.
conferir_colunas_doses <- function(dados, resposta, doses, blocos, unidade) {
  if (!is.data.frame(dados)) stop("dados precisa ser uma tabela.", call. = FALSE)
  if (is.null(resposta)) stop("Diga a coluna medida, como resposta = peso_g.", call. = FALSE)
  if (is.null(doses)) stop("Diga a coluna das doses, como doses = dose_g_kg.", call. = FALSE)
  colunas <- c(resposta, doses, blocos, unidade)
  faltam  <- setdiff(colunas, names(dados))
  if (length(faltam)) {
    stop("Coluna não encontrada nos dados: ", toString(faltam), ".", call. = FALSE)
  }
  if (any(make.names(colunas) != colunas)) {
    stop("Use nomes de coluna sem espaços nem símbolos, como dose_g_kg. Renomeie com rename().", call. = FALSE)
  }
  if (anyDuplicated(colunas)) {
    stop("A mesma coluna aparece em dois argumentos: ", toString(unique(colunas[duplicated(colunas)])), ".",
         call. = FALSE)
  }
  usados <- intersect(colunas, c("nivel_da_dose", "codificada", "subamostras"))
  if (length(usados)) {
    stop("A ClaRa usa o nome ", usados[1], " na análise. Renomeie essa coluna com rename().", call. = FALSE)
  }
  if (!is.numeric(dados[[resposta]])) {
    stop("A resposta precisa ser numérica. Confira o tipo da coluna no preparo.", call. = FALSE)
  }
  if (!is.numeric(dados[[doses]])) {
    textos  <- unique(stats::na.omit(as.character(dados[[doses]])))
    numeros <- suppressWarnings(as.numeric(textos))
    if (length(textos) && !anyNA(numeros)) {
      stop("As doses estão guardadas como texto. Converta-as no preparo: mutate(", doses, " = as.numeric(as.character(",
           doses, "))).", call. = FALSE)
    }
    stop(doses, " tem categorias (", toString(utils::head(textos, 3)), "), e não quantidades: não há uma linha de doses ",
         "para a curva seguir. Para saber que médias diferem, use comparar_medias().", call. = FALSE)
  }
}

# Confere as linhas completas: as doses, as repetições e o que sobra para o erro.
conferir_desenho_doses <- function(dados, resposta, doses, blocos, unidade) {
  base <- as.data.frame(dados)[c(resposta, doses, blocos, unidade)]
  base <- base[stats::complete.cases(base), , drop = FALSE]
  if (any(is.infinite(base[[resposta]])) || any(is.infinite(base[[doses]]))) {
    stop("Há valor infinito na resposta ou nas doses; o logaritmo de zero, por exemplo, dá -Inf. Confira a ",
         "transformação no preparo.", call. = FALSE)
  }

  # Com subamostras, quem conta como repetição é a unidade.
  if (!is.null(unidade)) {
    onde  <- paste(base[[doses]], if (!is.null(blocos)) base[[blocos]])
    codigo <- as.character(base[[unidade]])
    vezes <- tapply(onde, codigo, dplyr::n_distinct)
    em_varias <- names(vezes)[vezes > 1]
    if (length(em_varias)) {
      stop("Há unidade em mais de uma dose", if (!is.null(blocos)) " ou bloco", " (",
           toString(utils::head(em_varias, 3)), if (length(em_varias) > 3) "...", "). Se são unidades diferentes com ",
           "o mesmo código, como o tanque 1 de cada dose, crie um código único, com mutate() e paste(). Se a mesma ",
           "unidade recebeu todas as doses, use blocos =.", call. = FALSE)
    }
    if (!anyDuplicated(codigo)) {
      stop("Cada unidade tem uma linha só: não há subamostras. Tire unidade =.", call. = FALSE)
    }
    medias <- tapply(base[[resposta]], codigo, mean)
    base   <- base[!duplicated(codigo), , drop = FALSE]
    base[[resposta]] <- as.numeric(medias[as.character(base[[unidade]])])
  }

  niveis <- sort(unique(base[[doses]]))
  if (length(niveis) < 3) {
    stop("São precisas três doses diferentes ou mais, e só há ", length(niveis), " com dados. Com duas, não se vê ",
         "curva: use comparar_medias().", call. = FALSE)
  }
  if (length(niveis) > 12) {
    stop(doses, " tem ", length(niveis), " valores diferentes: parece uma medida, e não doses escolhidas pelo ",
         "pesquisador. Para uma relação entre duas medidas, use relacionar_variaveis() ou modelar_curva().",
         call. = FALSE)
  }
  if (is.null(blocos) && all(table(base[[doses]]) < 2)) {
    stop("Cada dose só tem uma ", if (is.null(unidade)) "observação" else "unidade",
         ": sem repetição, não se sabe quanto a resposta varia por si, e a ANOVA não se faz. ",
         "Para descrever a tendência, use relacionar_variaveis() ou modelar_curva(), com curva = \"polinomial\".",
         call. = FALSE)
  }

  # Os termos do modelo se separam, e sobra algo para o erro?
  nivel  <- factor(base[[doses]])
  matriz <- if (is.null(blocos)) stats::model.matrix(~ nivel) else {
    bloco <- factor(as.character(base[[blocos]]))
    if (nlevels(bloco) < 2) {
      stop("Só há um bloco com dados. Tire blocos =.", call. = FALSE)
    }
    stats::model.matrix(~ bloco + nivel)
  }
  if (qr(matriz)$rank < ncol(matriz)) {
    stop("As doses e os blocos não se separam: há dose que só aparece em blocos sem as outras. Confira a coluna ",
         "dos blocos.", call. = FALSE)
  }
  if (nrow(matriz) - ncol(matriz) < 2) {
    stop("Só sobra", if (nrow(matriz) - ncol(matriz) == 1) " 1 grau" else "m 0 graus",
         " de liberdade para o erro: são precisas mais repetições de cada dose.", call. = FALSE)
  }
  residuos <- stats::lm.fit(matriz, base[[resposta]])$residuals
  if (sum(residuos^2) < 1e-16 * max(sum((base[[resposta]] - mean(base[[resposta]]))^2), 1e-300)) {
    stop("Dentro de cada dose, a resposta não varia nada: sem essa variação, não há erro contra o qual testar. ",
         "Confira se a tabela já não é a das médias.", call. = FALSE)
  }
  codificada <- (niveis - mean(range(niveis))) / (diff(range(niveis)) / 2)
  if (qr(outer(codificada, 0:min(3, length(niveis) - 1), "^"))$rank < min(4, length(niveis))) {
    stop("Há doses quase iguais entre si, e a curva não as separa. Confira os valores de ", doses, ".", call. = FALSE)
  }
  length(niveis)
}

# Confere o grau, que vai sempre escrito na chamada.
conferir_grau_doses <- function(grau, niveis) {
  maior  <- min(3, niveis - 1)
  opcoes <- paste0("0 (sem curva: a média geral), 1 (reta), 2 (parábola)", if (maior == 3) " ou 3 (cúbica)")
  if (is.null(grau)) {
    stop("Escreva o grau da curva: ", opcoes, ". Se ainda não sabe, comece com grau = 1 e leia resultado$sugestao, ",
         "que diz o que os testes indicam.", call. = FALSE)
  }
  if (!is.numeric(grau) || length(grau) != 1 || is.na(grau) || !is.element(grau, 0:3)) {
    stop("grau aceita ", opcoes, ".", call. = FALSE)
  }
  if (grau > maior) {
    stop("Com ", niveis, " doses, o maior grau é ", maior, ": essa curva já passa por todas as médias.", call. = FALSE)
  }
}


# A análise --------------------------------------------------------------------

# modelar_doses() --------------------------------------------------------------
#' Como a resposta muda com a dose?
#'
#' Analisa um experimento de um fator com níveis numéricos: doses de um aditivo, densidades de estocagem, temperaturas, teores de proteína. "Dose" vale aqui para qualquer quantidade que o pesquisador escolheu e sorteou entre as unidades. A análise é a ANOVA, com o efeito das doses dividido em linear, quadrático e cúbico: os **polinômios ortogonais**.
#'
#' - **Por que não o Tukey.** O Tukey pergunta quais médias diferem, como se as doses fossem nomes. Com quantidades, a pergunta é a forma da resposta: sobe, desce, vira? A curva usa a ordem e o espaço entre as doses, e responde também pelas doses que ficaram entre as testadas. Para categorias, como tipos de ração, use [comparar_medias()].
#' - **O grau vai escrito.** `grau = 0` é a média geral, sem curva; `1`, a reta; `2`, a parábola; `3`, a cúbica. `resultado$sugestao` diz o que os testes indicam: há efeito quando o F das doses ou o termo linear dá p abaixo da significância; então, o grau é o do maior termo significativo. O grau previsto no planejamento vale mais do que a sugestão.
#' - **A falta de ajuste** testa o que as médias têm além da curva escolhida. Se der significativa, o grau é pouco. Com o grau igual ao número de doses menos um, a curva passa por todas as médias: o R² das doses vale 1 por construção, e não por mérito. Com três doses, isso já acontece na parábola.
#' - **A dose de máxima ou de mínima** só se relata quando o termo quadrático é significativo e o intervalo de confiança dela cabe na faixa testada. O cálculo sempre devolve um ponto; `resultado$conclusao` diz se ele serve.
#' - **As doses podem ter espaços diferentes** (0, 10, 50), e as repetições também podem ser desiguais: os coeficientes são calculados para as doses do experimento, e não tirados de uma tabela. Com repetições desiguais, cada termo é testado depois dos anteriores: linear, quadrático, cúbico.
#'
#' **A repetição é a unidade que recebeu a dose.** Se a ração foi sorteada entre tanques, a repetição é o tanque, e não o peixe. Com vários peixes medidos por tanque, escreva `unidade = tanque`: entra na conta a média de cada um.
#'
#' **O que não é dose.** Medir os mesmos animais em vários dias não sorteia os dias: são medidas repetidas, de `comparar_medias(individuo = )`. E uma relação entre duas medidas de campo é regressão, de [relacionar_variaveis()] ou [modelar_curva()]. A polinomial de [modelar_curva()] ajusta a mesma curva, mas testa com o resíduo da regressão; aqui, o erro vem das repetições, e por isso se sabe se a curva basta.
#'
#' @param dados a tabela, com uma linha por unidade ou, com unidade =, por subamostra
#' @param resposta a coluna numérica medida (peso, sobrevivência, conversão...)
#' @param doses a coluna numérica das doses, com três valores diferentes ou mais
#' @param blocos a coluna dos blocos, no delineamento em blocos casualizados; sem ela, o delineamento é inteiramente casualizado
#' @param unidade a coluna da unidade que recebeu a dose (tanque, viveiro), quando há várias medidas em cada uma; entra na análise a média por unidade
#' @param grau o grau da curva: 0, 1, 2 ou 3, no máximo o número de doses menos um
#' @param rotulo_resposta como chamar a resposta nos gráficos e nos textos (ex.: "Peso final (g)"); sem ele, vai o nome da coluna
#' @param rotulo_doses como chamar as doses (ex.: "Saponina (g/kg)")
#' @param rotulo_unidade como chamar a unidade nos textos (ex.: "tanque")
#' @param confianca nível de confiança dos intervalos (padrão 0.95); a significância dos testes é 1 - confianca
#' @param mostrar_codigo TRUE imprime o código R antes do resultado
#'
#' @return Devolve uma lista. Cada parte se abre com $:
#'
#' - `resultado$anova`: a ANOVA: os blocos, se houver, as doses e os resíduos
#' - `resultado$termos`: o efeito das doses dividido em linear, quadrático, cúbico e, com cinco doses ou mais, os demais graus; `parte` é a fração da variação entre as doses
#' - `resultado$falta_de_ajuste`: o que as médias têm além da curva escolhida; NULL quando a curva passa por todas elas
#' - `resultado$sugestao`: o grau que os testes indicam
#' - `resultado$ajuste`: o grau usado, o R² das doses (quanto da variação entre as médias a curva acompanha), o R², sem a parte dos blocos, o erro padrão e os graus de liberdade do erro
#' - `resultado$coeficientes`: os da curva, na unidade das doses, com o erro da ANOVA
#' - `resultado$ponto`: com grau 2, a dose de máxima ou de mínima, o intervalo dela (Fieller) e a resposta estimada
#' - `resultado$conclusao`: `"maximo"` ou `"minimo"`, quando a dose se relata, ou por que não: `"sem_curva"` (sem termo quadrático que se sustente), `"fora_da_faixa"`, `"impreciso"` ou `"cubica"`
#' - `resultado$extremos`: a menor e a maior resposta da curva na faixa testada, e em que dose
#' - `resultado$resumo`: por dose, a média, o DP, o intervalo da média (com o erro da ANOVA) e a média que a curva estima
#' - `resultado$contrastes`: os coeficientes ortogonais destas doses, os mesmos das tabelas dos livros quando os espaços são iguais
#' - `resultado$cv` e `resultado$pressupostos`: o coeficiente de variação e os testes dos resíduos da ANOVA
#' - `resultado$amostra` e `resultado$dados`: as observações usadas e as excluídas; com unidade =, as médias por unidade
#' - `resultado$modelo` e `resultado$modelo_anova`: a curva (lm) e a ANOVA (aov), para quem quiser ir além
#'
#' @references
#' Fieller, E. C. (1954). Some problems in interval estimation. *Journal of the Royal Statistical Society: Series B*, 16(2), 175-185.
#'
#' Pimentel-Gomes, F. (2009). *Curso de estatística experimental*. 15. ed. Piracicaba: FEALQ.
#'
#' @examples
#' # Sobrevivência de tilápias com 0, 25 e 50% de Nannochloropsis na ração, em
#' # três tanques por dose.
#' tilapias <- carregar_dados("tilapia_microalgas") |>
#'   dplyr::filter(tipo_microalga != "tetraselmis")
#'
#' resultado <- tilapias |>
#'   modelar_doses(resposta        = sobrevivencia_pct,
#'                 doses           = nivel_substituicao_pct,
#'                 grau            = 2,
#'                 rotulo_resposta = "Sobrevivência (%)",
#'                 rotulo_doses    = "Microalga na ração (%)")
#'
#' resultado
#'
#' resultado |>
#'   grafico_dispersao()
#'
#' @concept Comparar médias
#' @export
modelar_doses <- function(dados,
                          resposta        = NULL,
                          doses           = NULL,
                          blocos          = NULL,
                          unidade         = NULL,
                          grau            = NULL,
                          rotulo_resposta = NULL,
                          rotulo_doses    = NULL,
                          rotulo_unidade  = NULL,
                          confianca       = 0.95,
                          mostrar_codigo  = FALSE) {

  # Guardamos os nomes como o aluno os escreveu.
  nome_dados      <- nome_do_objeto(substitute(dados), padrao = "dados")
  coluna_resposta <- coluna_opcional(rlang::enquo(resposta))
  coluna_doses    <- coluna_opcional(rlang::enquo(doses))
  coluna_blocos   <- coluna_opcional(rlang::enquo(blocos))
  coluna_unidade  <- coluna_opcional(rlang::enquo(unidade))

  # Antes de calcular, conferimos se as colunas e as escolhas servem.
  conferir_sim_ou_nao(mostrar_codigo, "mostrar_codigo")
  conferir_rotulo(rotulo_resposta, "rotulo_resposta")
  conferir_rotulo(rotulo_doses, "rotulo_doses")
  conferir_rotulo(rotulo_unidade, "rotulo_unidade")
  if (!is.null(rotulo_unidade) && is.null(coluna_unidade)) {
    stop("rotulo_unidade só vale com unidade =, a coluna da unidade que recebeu a dose.", call. = FALSE)
  }
  conferir_colunas_doses(dados, coluna_resposta, coluna_doses, coluna_blocos, coluna_unidade)
  niveis <- conferir_desenho_doses(dados, coluna_resposta, coluna_doses, coluna_blocos, coluna_unidade)
  conferir_grau_doses(grau, niveis)

  # Os trechos que dependem do delineamento e do grau entram primeiro; depois,
  # os nomes.
  t           <- trechos_doses
  com_blocos  <- !is.null(coluna_blocos)
  com_unidade <- !is.null(coluna_unidade)
  ate         <- min(3, niveis - 1)
  receita <- preencher_receita(receita_doses, list(
    OBSERVACOES  = if (com_unidade) t$com_unidade else t$sem_unidade,
    CONTRASTE_DOS_BLOCOS = if (com_blocos) t$contraste_dos_blocos else "",
    PONTO        = if (grau == 2) t$ponto else if (grau == 3) t$sem_ponto_cubica else t$sem_ponto,
    ADITIVIDADE  = if (com_blocos) t$aditividade else "",
    PRESSUPOSTOS = if (com_blocos) t$pressupostos_blocos else t$pressupostos,
    FALTA        = if (grau < niveis - 1) t$falta else t$sem_falta
  ))
  receita <- gsub("<<MAIS_BLOCOS>>", if (com_blocos) " + <<BLOCOS>>" else "", receita, fixed = TRUE)
  receita <- gsub("<<BLOCOS_MAIS>>", if (com_blocos) "<<BLOCOS>> + " else "", receita, fixed = TRUE)
  receita <- gsub("<<VIRGULA_BLOCOS>>", if (com_blocos) ", <<BLOCOS>>" else "", receita, fixed = TRUE)
  receita <- gsub("<<FILTRO_BLOCOS>>", if (com_blocos) ", !is.na(<<BLOCOS>>)" else "", receita, fixed = TRUE)
  receita <- gsub("<<TIRA_BLOCOS>>", if (com_blocos) ", term != \"<<BLOCOS>>\"" else "", receita, fixed = TRUE)
  receita <- gsub("<<FORA_OS_BLOCOS>>", if (com_blocos) ", fora a dos blocos" else "", receita, fixed = TRUE)
  receita <- gsub("<<FATOR_BLOCOS>>", if (com_blocos) ",\n         <<BLOCOS>> = factor(<<BLOCOS>>)" else "", receita,
                  fixed = TRUE)
  receita <- preencher_receita(numerar_passos(receita), list(
    DADOS       = nome_dados,
    RESPOSTA    = coluna_resposta,
    PREDITOR    = coluna_doses,
    BLOCOS      = coluna_blocos,
    UNIDADE     = coluna_unidade,
    GRAU        = grau,
    POTENCIAS_CODIFICADAS = paste(c("codificada", "I(codificada^2)", "I(codificada^3)")[seq_len(ate)], collapse = " + "),
    TERMOS      = paste0("\"", c("linear", "quadrático", "cúbico", if (niveis > 4) "demais graus")[
      seq_len(ate + (niveis > 4))], "\"", collapse = ", "),
    CONTRASTES  = paste0("\"", c("linear", "quadratico", "cubico")[seq_len(ate)], "\"", collapse = ", "),
    CURVA       = if (grau == 0) "1" else
      paste(c("<<X>>", "I(<<X>>^2)", "I(<<X>>^3)")[seq_len(grau)], collapse = " + "),
    X           = coluna_doses,
    CONFIANCA   = confianca,
    ALFA        = format(1 - confianca)
  ))

  # Rodamos a receita, mostrando o código antes, se o aluno pediu.
  resultado <- executar_receita(
    receita        = receita,
    objetos        = rlang::set_names(list(dados), nome_dados),
    pacotes        = c("car", "broom", "emmeans", "dplyr"),
    mostrar_codigo = mostrar_codigo
  )

  # Anotamos no resultado o que foi analisado; as outras funções vão precisar.
  resultado$nomes <- list(
    dados           = nome_dados,
    resposta        = coluna_resposta,
    preditor        = coluna_doses,
    blocos          = coluna_blocos,
    unidade         = coluna_unidade,
    grau            = grau,
    rotulo_resposta = ou_entao(rotulo_resposta, coluna_resposta),
    rotulo_preditor = ou_entao(rotulo_doses, coluna_doses),
    rotulo_unidade  = if (com_unidade) ou_entao(rotulo_unidade, coluna_unidade),
    confianca       = confianca,
    analise         = "doses"
  )
  structure(resultado, class = "clara_doses")
}


# A receita de modelar_doses() -------------------------------------------------

receita_doses <- '
<<OBSERVACOES>>

# 2. As doses em duas formas: como fator (nivel_da_dose), para a ANOVA; e de -1, a
#    menor, a 1, a maior (codificada), para as contas da curva saírem precisas.
dados_analise <- dados_analise |>
  mutate(nivel_da_dose = factor(<<PREDITOR>>),
         codificada    = (<<PREDITOR>> - mean(range(<<PREDITOR>>))) / (diff(range(<<PREDITOR>>)) / 2)<<FATOR_BLOCOS>>)
niveis <- sort(unique(dados_analise$<<PREDITOR>>))
<<CONTRASTE_DOS_BLOCOS>>

# 3. A ANOVA: a resposta difere entre as doses? O erro vem das repetições.
modelo_anova <- aov(<<RESPOSTA>> ~ <<BLOCOS_MAIS>>nivel_da_dose, data = dados_analise)

anova <- modelo_anova |>
  tidy() |>
  transmute(
    fonte = case_when(term == "Residuals"     ~ "Resíduos",
                      term == "nivel_da_dose" ~ "<<PREDITOR>>",
                      .default                = term),
    gl    = df,
    sq    = sumsq,
    qm    = meansq,
    f     = statistic,
    p     = p.value
  )
doses   <- filter(anova, fonte == "<<PREDITOR>>")
erro    <- filter(anova, fonte == "Resíduos")
cv      <- 100 * sqrt(erro$qm) / mean(dados_analise$<<RESPOSTA>>)

# 4. A mesma ANOVA, com o efeito das doses dividido: a parte da reta; o que a
#    parábola acrescenta a ela; o que a cúbica acrescenta à parábola; e o resto. São
#    os polinômios ortogonais: as partes somam o efeito das doses, e todas são
#    testadas com o mesmo erro.
dividida <- anova(lm(<<RESPOSTA>> ~ <<BLOCOS_MAIS>><<POTENCIAS_CODIFICADAS>> + nivel_da_dose,
                     data = dados_analise)) |>
  tidy() |>
  filter(term != "Residuals"<<TIRA_BLOCOS>>)

termos <- dividida |>
  transmute(
    termo = c(<<TERMOS>>),
    gl    = as.integer(df),
    sq    = sumsq,
    f     = statistic,
    p     = p.value,
    parte = sq / doses$sq
  )

# 5. O grau que os testes indicam. Há efeito quando o F das doses ou o termo linear
#    dá p < <<ALFA>>; então, vale o maior termo, até o cúbico, com p < <<ALFA>>.
ha_efeito <- doses$p < <<ALFA>> | termos$p[1] < <<ALFA>>
contam    <- which(head(termos$p, 3) < <<ALFA>>)
sugestao  <- if (ha_efeito & length(contam) > 0) max(contam) else 0

<<FALTA>>

# 7. A curva de grau <<GRAU>>, na unidade das doses. O erro padrão usa o erro da ANOVA
#    (as repetições), e não o resíduo da curva.
modelo <- lm(<<RESPOSTA>> ~ <<CURVA>><<MAIS_BLOCOS>>, data = dados_analise, tol = 1e-14)
da_curva <- seq_len(<<GRAU>> + 1)
b        <- unname(coef(modelo)[da_curva])
v        <- unname((summary(modelo)$cov.unscaled * erro$qm)[da_curva, da_curva, drop = FALSE])
t_limite <- qt(1 - <<ALFA>> / 2, erro$gl)

coeficientes <- tibble(
  termo      = c("intercepto", "<<PREDITOR>>", "<<PREDITOR>>²", "<<PREDITOR>>³")[da_curva],
  estimativa = b,
  ep         = sqrt(diag(v)),
  ic_inf     = b - t_limite * ep,
  ic_sup     = b + t_limite * ep,
  t          = b / ep,
  p          = 2 * pt(abs(t), erro$gl, lower.tail = FALSE)
)

# A média que a curva estima em qualquer dose, com o intervalo.
curva_em <- function(x) {
  potencias <- outer(x, 0:<<GRAU>>, "^")
  tibble(<<PREDITOR>> = x,
         estimada = drop(potencias %*% b),
         ic_inf   = estimada - t_limite * sqrt(rowSums((potencias %*% v) * potencias)),
         ic_sup   = estimada + t_limite * sqrt(rowSums((potencias %*% v) * potencias)))
}

# 8. Quanto a curva acompanha: da variação entre as doses (r2_doses) e de toda a
#    variação<<FORA_OS_BLOCOS>> (r2).
sq_curva <- sum(head(termos$sq, <<GRAU>>))
ajuste <- tibble(
  grau        = <<GRAU>>,
  r2_doses    = sq_curva / doses$sq,
  r2          = sq_curva / (doses$sq + erro$sq),
  erro_padrao = sqrt(erro$qm),
  gl_erro     = as.integer(erro$gl)
)

<<PONTO>>

# 10. A menor e a maior resposta da curva na faixa testada.
extremos <- curva_em(c(seq(min(niveis), max(niveis), length.out = 1001), ponto$<<PREDITOR>>)) |>
  filter(<<PREDITOR>> >= min(niveis), <<PREDITOR>> <= max(niveis)) |>
  slice(which.min(estimada), which.max(estimada)) |>
  mutate(extremo = c("menor", "maior"), .before = 1)

# 11. O resumo de cada dose. O intervalo da média usa o erro da ANOVA, que reúne as
#     repetições de todas as doses; estimada é a média pela curva.
resumo <- dados_analise |>
  group_by(<<PREDITOR>>) |>
  summarise(n = n(), dp = sd(<<RESPOSTA>>))
medias <- emmeans(modelo_anova, specs = "nivel_da_dose", level = <<CONFIANCA>>) |>
  as_tibble()
resumo <- resumo |>
  mutate(media    = medias$emmean,
         ep       = medias$SE,
         ic_inf   = medias$lower.CL,
         ic_sup   = medias$upper.CL,
         estimada = curva_em(<<PREDITOR>>)$estimada) |>
  relocate(media, .after = n)

# 12. Os coeficientes ortogonais destas doses, calculados do espaço entre elas. Cada
#     coluna é multiplicada até dar números inteiros pequenos, como nas tabelas.
em_inteiros <- function(x) {
  x       <- x / min(abs(x[abs(x) > 1e-9]))
  inteiro <- Filter(function(k) all(abs(k * x - round(k * x)) < 1e-6), 1:60)
  if (length(inteiro) > 0) round(inteiro[1] * x) else round(x, 3)
}
contrastes <- contr.poly(length(niveis), scores = niveis)[, seq_along(c(<<CONTRASTES>>)), drop = FALSE] |>
  apply(2, em_inteiros) |>
  as.data.frame() |>
  setNames(c(<<CONTRASTES>>)) |>
  as_tibble() |>
  mutate(<<PREDITOR>> = niveis, .before = 1)

# 13. Pressupostos, nos resíduos da ANOVA: normalidade e variâncias parecidas entre as
#     doses.
diagnostico <- dados_analise |>
  mutate(residuo   = residuals(modelo_anova),
         ajustado2 = fitted(modelo_anova)^2)
normalidade <- shapiro.test(diagnostico$residuo) |> tidy()
variancias  <- leveneTest(residuo ~ nivel_da_dose, data = diagnostico) |> tidy()
<<ADITIVIDADE>>
<<PRESSUPOSTOS>>

# 14. Tudo junto, numa lista com partes nomeadas.
list(
  anova           = anova,
  termos          = termos,
  falta_de_ajuste = falta_de_ajuste,
  sugestao        = sugestao,
  ajuste          = ajuste,
  coeficientes    = coeficientes,
  ponto           = ponto,
  conclusao       = conclusao,
  extremos        = extremos,
  resumo          = resumo,
  contrastes      = contrastes,
  cv              = cv,
  pressupostos    = pressupostos,
  amostra         = amostra,
  dados           = select(dados_analise, -codificada),
  modelo          = modelo,
  modelo_anova    = modelo_anova
)'

trechos_doses <- list(
  sem_unidade = '# 1. As observações da análise: só as linhas completas. Cada linha é uma unidade que
#    recebeu a dose (um tanque, um viveiro).
dados_analise <- <<DADOS>> |>
  as_tibble() |>
  filter(!is.na(<<RESPOSTA>>), !is.na(<<PREDITOR>>)<<FILTRO_BLOCOS>>)
amostra <- tibble(
  total       = nrow(<<DADOS>>),
  usadas      = nrow(dados_analise),
  excluidas   = total - usadas,
  unidades    = usadas,
  equilibrado = n_distinct(c(table(select(dados_analise, <<PREDITOR>><<VIRGULA_BLOCOS>>)))) == 1
)',
  com_unidade = '# 1. As observações da análise. A dose foi dada à unidade (<<UNIDADE>>), e não a cada
#    subamostra: entra na conta a média de cada unidade.
subamostras <- <<DADOS>> |>
  as_tibble() |>
  filter(!is.na(<<RESPOSTA>>), !is.na(<<PREDITOR>>), !is.na(<<UNIDADE>>)<<FILTRO_BLOCOS>>)
dados_analise <- subamostras |>
  group_by(<<PREDITOR>><<VIRGULA_BLOCOS>>, <<UNIDADE>>) |>
  summarise(<<RESPOSTA>> = mean(<<RESPOSTA>>), subamostras = n(), .groups = "drop")
amostra <- tibble(
  total       = nrow(<<DADOS>>),
  usadas      = nrow(subamostras),
  excluidas   = total - usadas,
  unidades    = nrow(dados_analise),
  equilibrado = n_distinct(c(table(select(dados_analise, <<PREDITOR>><<VIRGULA_BLOCOS>>)))) == 1
)',
  contraste_dos_blocos = '
# Com este contraste, o intercepto da curva é o do bloco médio, e não o do primeiro.
contrasts(dados_analise$<<BLOCOS>>) <- "contr.sum"',
  falta = '# 6. A falta de ajuste do grau <<GRAU>>: tudo o que as médias têm além da curva. Se for
#    significativa, a curva é simples demais.
alem <- slice(termos, (<<GRAU>> + 1):n())
falta_de_ajuste <- tibble(
  gl = sum(alem$gl),
  sq = sum(alem$sq),
  f  = (sq / gl) / erro$qm,
  p  = pf(f, gl, erro$gl, lower.tail = FALSE)
)',
  sem_falta = '# 6. Com <<GRAU>> + 1 doses, a curva de grau <<GRAU>> passa por todas as médias: não sobra falta de
#    ajuste para testar.
falta_de_ajuste <- NULL',
  sem_ponto = '# 9. A reta e a média geral não têm dose de máxima nem de mínima.
ponto     <- NULL
conclusao <- "sem_curva"',
  sem_ponto_cubica = '# 9. A cúbica pode subir e descer mais de uma vez: não se relata uma dose ótima dela, só
#    a menor e a maior resposta na faixa testada.
ponto     <- NULL
conclusao <- "cubica"',
  ponto = '# 9. A dose em que a parábola para de subir ou de descer. O intervalo é o de Fieller: as
#    doses em que a inclinação, b + 2cx, poderia ser zero. Ele só tem dois limites
#    quando o termo quadrático é significativo.
f_limite  <- t_limite^2
abertura  <- 4 * (b[3]^2 - f_limite * v[3, 3])
meio      <- 4 * (b[2] * b[3] - f_limite * v[2, 3])
sobra     <- b[2]^2 - f_limite * v[2, 2]
limites   <- if (abertura > 0) (-meio + c(-1, 1) * sqrt(meio^2 - 4 * abertura * sobra)) / (2 * abertura) else c(NA, NA)
vertice   <- -b[2] / (2 * b[3])
no_ponto  <- curva_em(vertice)

ponto <- tibble(
  tipo         = if_else(b[3] < 0, "máximo", "mínimo"),
  <<PREDITOR>> = vertice,
  ic_inf       = limites[1],
  ic_sup       = limites[2],
  resposta     = no_ponto$estimada,
  resposta_inf = no_ponto$ic_inf,
  resposta_sup = no_ponto$ic_sup,
  na_faixa     = vertice > min(niveis) & vertice < max(niveis),
  preciso      = !is.na(ic_inf) & ic_inf > min(niveis) & ic_sup < max(niveis)
)

# A dose se relata? Só com evidência de curva, dentro da faixa testada e com o
# intervalo inteiro dentro dela.
conclusao <- case_when(
  termos$p[2] >= <<ALFA>> ~ "sem_curva",
  !ponto$na_faixa         ~ "fora_da_faixa",
  !ponto$preciso          ~ "impreciso",
  ponto$tipo == "máximo"  ~ "maximo",
  .default                = "minimo"
)',
  aditividade = '
# Aditividade (teste de não aditividade de Tukey): o efeito das doses é o mesmo em todos
# os blocos? O quadrado dos ajustados só melhora o modelo quando não é.
sem_termo   <- lm(<<RESPOSTA>> ~ <<BLOCOS>> + nivel_da_dose, data = diagnostico)
com_termo   <- lm(<<RESPOSTA>> ~ <<BLOCOS>> + nivel_da_dose + ajustado2, data = diagnostico)
aditividade <- anova(sem_termo, com_termo) |> tidy() |> slice(2)',
  pressupostos = '
pressupostos <- tibble(
  pressuposto = c("Normalidade dos resíduos", "Homogeneidade das variâncias"),
  teste       = c("Shapiro-Wilk", "Levene"),
  estatistica = c(normalidade$statistic, variancias$statistic),
  p           = c(normalidade$p.value, variancias$p.value)
) |>
  mutate(leitura = if_else(p >= <<ALFA>>, "sem evidência contra o pressuposto",
                           "pressuposto rejeitado: interpretar com cautela"))',
  pressupostos_blocos = '
pressupostos <- tibble(
  pressuposto = c("Normalidade dos resíduos", "Homogeneidade das variâncias", "Aditividade do modelo"),
  teste       = c("Shapiro-Wilk", "Levene", "não aditividade de Tukey"),
  estatistica = c(normalidade$statistic, variancias$statistic, aditividade$statistic),
  p           = c(normalidade$p.value, variancias$p.value, aditividade$p.value)
) |>
  mutate(leitura = if_else(p >= <<ALFA>>, "sem evidência contra o pressuposto",
                           "pressuposto rejeitado: interpretar com cautela"))'
)


# A figura, em grafico_dispersao() ---------------------------------------------

# As unidades, as médias de cada dose e a curva. grafico_dispersao() confere as
# escolhas e chama esta função.
grafico_dispersao_doses <- function(resultado, nome_resultado, rotulo_x, rotulo_y, titulo, explicacao,
                                    mostrar_tendencia, mostrar_coeficiente, mostrar_faixa, coluna_cores,
                                    rotulo_cores, vetor_cores, casas, tamanho_texto, fonte, mostrar_codigo) {
  nomes    <- resultado$nomes
  com_cor  <- !is.null(coluna_cores)
  grau     <- nomes$grau
  marcar   <- mostrar_tendencia && is.element(resultado$conclusao, c("maximo", "minimo"))
  a_linha  <- c("média geral", "reta", "parábola", "curva cúbica")[grau + 1]
  uma_unidade <- if (is.null(nomes$unidade)) "observações" else paste0("médias por ", nomes$rotulo_unidade)
  texto_explicacao <- paste(strwrap(paste0(
    "Pontos claros: ", uma_unidade, "; pontos escuros: média de cada dose",
    if (mostrar_tendencia) paste0("; linha: ", a_linha),
    if (mostrar_tendencia && mostrar_faixa) paste0("; faixa: IC de ", format(nomes$confianca * 100), "%"),
    if (marcar) paste0("; losango: ponto de ", resultado$ponto$tipo), "."), width = 82), collapse = "\\n")

  # As doses testadas nas marcas do eixo, se couberem sem se encostar.
  niveis  <- resultado$resumo[[nomes$preditor]]
  cabem   <- min(diff(niveis)) > 0.07 * diff(range(niveis))
  medias  <- resultado$resumo$media
  # O canto livre para a equação: o lado em que as médias são menores.
  a_direita <- medias[length(medias)] < medias[1]

  t <- trechos_grafico_doses
  preparo <- c(
    if (com_cor) trecho_de_cores(vetor_cores),
    t$pontos,
    if (mostrar_tendencia) t$curva,
    if (mostrar_coeficiente) if (grau == 0) t$texto_media else t$texto_equacao,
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
    "ggplot(pontos, aes(x = <<VARIAVEL_X>>, y = <<VARIAVEL_Y>>))",
    if (mostrar_tendencia && mostrar_faixa) trechos_curva_grafico$faixa,
    if (com_cor) "  geom_point(aes(colour = factor(<<CORES_POR>>)), size = 2, alpha = 0.7)" else
      "  geom_point(size = 2, alpha = 0.45, colour = \"#2E7D8F\")",
    if (mostrar_tendencia) trechos_curva_grafico$linha,
    "  geom_point(data = medias, aes(y = media), size = 3.4, colour = \"#0F3B5F\")",
    if (marcar) t$losango,
    if (mostrar_coeficiente) trechos_curva_grafico$texto,
    if (cabem) "  scale_x_continuous(labels = numeros_do_eixo, breaks = medias$<<VARIAVEL_X>>)" else
      "  scale_x_continuous(labels = numeros_do_eixo)",
    if (mostrar_coeficiente)
      "  scale_y_continuous(labels = numeros_do_eixo, expand = expansion(mult = c(0.05, 0.22)))" else
        "  scale_y_continuous(labels = numeros_do_eixo)",
    if (com_cor) "  scale_colour_manual(values = cores)",
    paste(c("  labs(", linhas_labs, "  )"), collapse = "\n"),
    trechos_grafico_reta$tema
  )
  receita <- paste(c(trimws(preparo), paste0("# A figura, camada por camada.\n",
                                             paste(camadas, collapse = " +\n"))), collapse = "\n\n")
  # Quando a curva passa por todas as médias, o R² das doses vale 1 e não diz nada.
  com_r2  <- !is.null(resultado$falta_de_ajuste)
  receita <- gsub("<<R2_NA_FIGURA>>", if (com_r2)
    "\"R² das doses = \", com_virgula(<<RESULTADO>>$ajuste$r2_doses, 3), \"; \",\n                      " else "",
    receita, fixed = TRUE)
  receita <- preencher_receita(receita, list(
    TITULO_EQUACAO      = if (com_r2) "A equação, o R² das doses e o número de unidades" else
      "A equação e o número de unidades",
    NUMEROS_CURVA       = trecho_numeros_curva,
    LADO_DO_TEXTO       = if (a_direita) "max" else "min",
    ALINHAR_TEXTO       = if (a_direita) 1 else 0,
    RESULTADO           = nome_resultado,
    GRAU                = grau,
    CONFIANCA           = nomes$confianca,
    VARIAVEL_X          = nomes$preditor,
    VARIAVEL_Y          = nomes$resposta,
    GRUPOS              = coluna_cores,
    CORES_POR           = coluna_cores,
    ROTULO_X            = ou_entao(rotulo_x, nomes$rotulo_preditor),
    ROTULO_Y            = ou_entao(rotulo_y, nomes$rotulo_resposta),
    ROTULO_CORES        = ou_entao(rotulo_cores, ou_entao(coluna_cores, "")),
    TITULO              = ou_entao(titulo, ""),
    EXPLICACAO          = texto_explicacao,
    CASAS               = casas,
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

trechos_grafico_doses <- list(
  pontos = '
# As unidades usadas na análise e a média de cada dose.
pontos <- <<RESULTADO>>$dados
medias <- <<RESULTADO>>$resumo',
  curva = '
# A curva em 200 doses, da menor à maior testada. O intervalo usa o erro da ANOVA, que
# vem das repetições, e não o resíduo da curva.
da_curva  <- seq_len(<<GRAU>> + 1)
erro      <- <<RESULTADO>>$ajuste
b         <- <<RESULTADO>>$coeficientes$estimativa
v         <- summary(<<RESULTADO>>$modelo)$cov.unscaled[da_curva, da_curva, drop = FALSE] * erro$erro_padrao^2
valores_x <- seq(min(pontos$<<VARIAVEL_X>>), max(pontos$<<VARIAVEL_X>>), length.out = 200)
potencias <- outer(valores_x, 0:<<GRAU>>, "^")
margem    <- qt(1 - (1 - <<CONFIANCA>>) / 2, erro$gl_erro) * sqrt(rowSums((potencias %*% v) * potencias))
linha_da_curva <- tibble(<<VARIAVEL_X>> = valores_x,
                         fit = drop(potencias %*% b),
                         lwr = fit - margem,
                         upr = fit + margem)',
  texto_equacao = '
# <<TITULO_EQUACAO>>, com vírgula decimal.
<<NUMEROS_CURVA>>
parametros  <- <<RESULTADO>>$coeficientes$estimativa
termos      <- paste0(if_else(parametros[-1] < 0, " - ", " + "),
                      com_4_algarismos(abs(parametros[-1])),
                      c("x", "x²", "x³")[seq_along(parametros[-1])])
texto_curva <- paste0("y = ", com_4_algarismos(parametros[1]), paste(termos, collapse = ""), "\\n",
                      <<R2_NA_FIGURA>>"n = ", nrow(pontos))',
  texto_media = '
# A média geral e o número de unidades, com vírgula decimal.
<<NUMEROS_CURVA>>
texto_curva <- paste0("média geral = ", com_virgula(<<RESULTADO>>$coeficientes$estimativa[1], <<CASAS>>),
                      "; n = ", nrow(pontos))',
  losango = '  geom_point(data = <<RESULTADO>>$ponto, aes(y = resposta), shape = 23, size = 4.5,
             fill = "#E89B3C", colour = "#0B2B45")'
)


# As receitas para qualquer análise --------------------------------------------

# Os marcadores que só as doses usam.
marcadores_doses <- function(resultado) {
  if (!inherits(resultado, "clara_doses")) return(NULL)
  nomes  <- resultado$nomes
  com_blocos <- !is.null(nomes$blocos)
  list(
    PREDITOR        = nomes$preditor,
    ROTULO_PREDITOR = nomes$rotulo_preditor,
    GRAU            = nomes$grau,
    LINHA_BLOCOS    = if (com_blocos) "\"Blocos\", " else "",
    BLOCOS          = ou_entao(nomes$blocos, ""),
    UNIDADE         = ou_entao(nomes$unidade, ""),
    ROTULO_UNIDADE  = ou_entao(nomes$rotulo_unidade, "")
  )
}

receitas_efeito$doses <- '
# Tamanho de efeito, a partir dos testes F. η² parcial: do que não é dos blocos, a
# fração da variação que vem das doses. ω² parcial: o mesmo, corrigido do otimismo das
# amostras pequenas. O de cada termo compara só a parte dele com o erro.
anova  <- <<RESULTADO>>$anova
das_doses <- filter(anova, fonte == "<<PREDITOR>>")
erro   <- filter(anova, fonte == "Resíduos")
termos <- <<RESULTADO>>$termos
eta    <- F_to_eta2(c(das_doses$f, termos$f), df = c(das_doses$gl, termos$gl), df_error = erro$gl,
                    ci = <<CONFIANCA>>, alternative = "two.sided")
omega  <- F_to_omega2(das_doses$f, df = das_doses$gl, df_error = erro$gl,
                      ci = <<CONFIANCA>>, alternative = "two.sided")

# Os limites de Cohen: 0,01; 0,06; 0,14.
tibble(
  medida = c("η² parcial das doses", "ω² parcial das doses", paste("η² parcial:", termos$termo)),
  valor  = c(eta$Eta2_partial[1], omega$Omega2_partial, eta$Eta2_partial[-1]),
  ic_inf = c(eta$CI_low[1], omega$CI_low, eta$CI_low[-1]),
  ic_sup = c(eta$CI_high[1], omega$CI_high, eta$CI_high[-1])
) |>
  mutate(leitura = case_when(
    valor < 0.01 ~ "muito pequeno",
    valor < 0.06 ~ "pequeno",
    valor < 0.14 ~ "médio",
    .default     = "grande"
  ))'

receita_textos_doses <- paste0("
", trecho_texto_numeros, '
quatro  <- function(x) sapply(signif(x, 4), format, decimal.mark = ",", scientific = FALSE)
teste_f <- function(um) paste0("*F*(", um$gl, ", ", gl_erro, ") = ", com_virgula(um$f), "; ", texto_p(um$p))

# 2. As peças do resultado que as frases usam.
alfa         <- <<ALFA>>
grau         <- <<GRAU>>
com_blocos   <- "<<BLOCOS>>" != ""
com_unidade  <- "<<UNIDADE>>" != ""
amostra      <- <<RESULTADO>>$amostra
das_doses    <- filter(<<RESULTADO>>$anova, fonte == "<<PREDITOR>>")
gl_erro      <- <<RESULTADO>>$ajuste$gl_erro
termos       <- <<RESULTADO>>$termos
falta        <- <<RESULTADO>>$falta_de_ajuste
sugestao     <- <<RESULTADO>>$sugestao
ajuste       <- <<RESULTADO>>$ajuste
coeficientes <- <<RESULTADO>>$coeficientes
ponto        <- <<RESULTADO>>$ponto
conclusao    <- <<RESULTADO>>$conclusao
extremos     <- <<RESULTADO>>$extremos
resumo       <- <<RESULTADO>>$resumo
pressupostos <- <<RESULTADO>>$pressupostos
cv           <- <<RESULTADO>>$cv
unidades     <- <<RESULTADO>>$dados
niveis       <- resumo$<<PREDITOR>>
nomes_graus  <- c("a média geral, sem curva", "uma reta", "uma parábola", "uma curva cúbica")
da_forma     <- c("da média geral", "de uma reta", "de uma parábola", "de uma curva cúbica")[grau + 1]
pela_forma   <- c("pela média geral", "por uma reta", "por uma parábola", "por uma curva cúbica")[grau + 1]
ha_efeito    <- das_doses$p < alfa | termos$p[1] < alfa
relata       <- conclusao == "maximo" | conclusao == "minimo"

# 3. A amostra e o delineamento.
por_dose <- if (min(resumo$n) == max(resumo$n)) resumo$n[1] else paste(min(resumo$n), "a", max(resumo$n))
texto_amostra <- paste0(
  if (amostra$excluidas > 0) paste0(
    "Das ", amostra$total, " linhas, ", amostra$excluidas,
    if (amostra$excluidas == 1) " foi excluída" else " foram excluídas", " por falta de valores. ") else "",
  "O experimento comparou ", length(niveis), " níveis de <<ROTULO_PREDITOR>> (", juntar(quatro(niveis)), "), com ",
  por_dose, if (com_unidade) " unidades (<<ROTULO_UNIDADE>>)" else " repetições", " em cada um",
  if (com_blocos) paste0(", em ", n_distinct(unidades[["<<BLOCOS>>"]]), " blocos") else "", ".",
  if (com_unidade) paste0(" As ", amostra$usadas, " subamostras viraram ", amostra$unidades,
                          " médias, uma por unidade, porque foi a unidade que recebeu a dose.") else "")

# 4. A ANOVA: a resposta difere entre as doses?
texto_teste <- paste0(
  if (das_doses$p < alfa) "Houve evidência de efeito de <<ROTULO_PREDITOR>> sobre <<ROTULO_RESPOSTA>> (" else
    "O teste geral das doses não mostrou evidência de efeito de <<ROTULO_PREDITOR>> sobre <<ROTULO_RESPOSTA>> (",
  teste_f(das_doses), ")", if (com_blocos) ", descontada a variação entre os blocos" else "",
  ". O coeficiente de variação do experimento foi de ", com_virgula(cv, 1), "%.")

# 5. O efeito das doses, dividido.
partes <- termos |>
  mutate(numeros = paste0(termo, " (", sapply(seq_len(n()), function(i) teste_f(termos[i, ])), ")"))
dos        <- function(quais) if (nrow(quais) == 1) "do componente " else "dos componentes "
contam     <- filter(partes, p < alfa)
nao_contam <- filter(partes, p >= alfa)
texto_termos <- str_squish(paste0(
  "Dividido o efeito das doses, ",
  if (nrow(contam) > 0) paste0("houve evidência ", dos(contam), juntar(contam$numeros), ".") else "",
  if (nrow(nao_contam) > 0) paste0(if (nrow(contam) > 0) " Não houve evidência " else "não houve evidência ", dos(nao_contam), juntar(nao_contam$numeros), ".") else ""))
# Um termo alto sozinho, sem efeito no teste geral nem no linear, não basta.
if (!ha_efeito & nrow(contam) > 0) texto_termos <- paste(
  texto_termos, "Sem evidência no teste geral das doses nem no componente linear, esse resultado isolado não basta para",
  "afirmar uma forma: com vários testes, um deles dá significativo por acaso com frequência.")

# 6. O grau usado, a falta de ajuste e o que os testes indicam.
texto_falta <- if (is.null(falta)) paste0(
  "Com ", length(niveis), " doses, a curva de grau ", grau, " passa por todas as médias: não sobra falta de ajuste para testar, ",
  "e o R² das doses vale 1 por construção.") else if (falta$p < alfa) paste0(
  "Houve falta de ajuste (", teste_f(falta), "): as médias se afastam ", da_forma,
  " mais do que as repetições variam entre si, e essa forma é simples demais.") else paste0(
  "Não houve evidência de falta de ajuste (", teste_f(falta), "): o que as médias se afastam ", da_forma,
  " cabe na variação entre as repetições.")
texto_grau <- paste0(
  "A forma usada foi ", nomes_graus[grau + 1], " (grau ", grau, "). ",
  if (sugestao == grau) "É também a que os testes indicam." else paste0(
    "Os testes indicam ", nomes_graus[sugestao + 1], " (grau ", sugestao, "): ",
    if (sugestao > grau) "a forma usada deixa de fora um componente significativo." else
      "o último termo da forma usada não se distingue do acaso. Mantenha-a só se ela foi prevista no planejamento."))

# 7. A equação e o que ela diz.
parcelas <- paste0(if_else(coeficientes$estimativa < 0, " - ", " + "), quatro(abs(coeficientes$estimativa)), " × ",
                   c("", "<<ROTULO_PREDITOR>>", "<<ROTULO_PREDITOR>>²", "<<ROTULO_PREDITOR>>³")[seq_len(grau + 1)])[-1]
texto_equacao <- if (grau == 0) paste0(
  "Sem curva, o resumo é a média geral de <<ROTULO_RESPOSTA>>: ", com_virgula(coeficientes$estimativa, <<CASAS>>),
  " (IC <<NIVEL>>%: ", com_virgula(coeficientes$ic_inf, <<CASAS>>), " a ", com_virgula(coeficientes$ic_sup, <<CASAS>>), ").") else
  paste0("A curva ajustada foi <<ROTULO_RESPOSTA>> = ", quatro(coeficientes$estimativa[1]), paste(parcelas, collapse = ""),
         if (com_blocos) ", no bloco médio" else "", ".",
         if (is.null(falta)) "" else paste0(" Ela acompanha ", com_virgula(100 * ajuste$r2_doses, 1),
                                            "% da variação entre as doses."))
inclinacao <- coeficientes[min(2, grau + 1), ]
texto_inclinacao <- if (grau == 1) paste0(
  "A cada unidade a mais de <<ROTULO_PREDITOR>>, a média de <<ROTULO_RESPOSTA>> ",
  if (inclinacao$estimativa > 0) "aumentou " else "diminuiu ", medida(abs(inclinacao$estimativa)), " (IC <<NIVEL>>% do coeficiente: ",
  medida(inclinacao$ic_inf, inclinacao$estimativa), " a ", medida(inclinacao$ic_sup, inclinacao$estimativa), "; ", texto_p(inclinacao$p), ").")

# 8. A dose de máxima ou de mínima: quando se relata e, se não, por quê.
texto_ponto <- switch(conclusao,
  maximo =, minimo = paste0(
    "A resposta estimada é ", if (conclusao == "maximo") "máxima" else "mínima", " em <<ROTULO_PREDITOR>> = ",
    quatro(ponto$<<PREDITOR>>), " (IC <<NIVEL>>%: ", quatro(ponto$ic_inf), " a ", quatro(ponto$ic_sup),
    "). Nela, a média estimada de <<ROTULO_RESPOSTA>> é ", com_virgula(ponto$resposta, <<CASAS>>), " (IC <<NIVEL>>%: ",
    com_virgula(ponto$resposta_inf, <<CASAS>>), " a ", com_virgula(ponto$resposta_sup, <<CASAS>>), ")."),
  sem_curva = if (grau == 2) paste0(
    "O termo quadrático não se distingue do acaso (", texto_p(termos$p[2]), "), e por isso não se relata dose de máxima nem ",
    "de mínima: o cálculo sempre devolve uma.") else if (grau == 1) paste0(
    "Uma reta não tem dose de máxima nem de mínima: na faixa testada, a maior e a menor resposta ficam nas doses extremas.") else
    "Sem efeito das doses que se possa afirmar, não há dose a recomendar.",
  fora_da_faixa = paste0(
    "O ponto de ", ponto$tipo, " calculado (<<ROTULO_PREDITOR>> = ", quatro(ponto$<<PREDITOR>>), ") fica fora da faixa testada, de ",
    quatro(min(niveis)), " a ", quatro(max(niveis)), ". Ele não se relata: os dados mostram para que lado a resposta vai, e ",
    "não onde ela vira."),
  impreciso = paste0(
    "O ponto de ", ponto$tipo, " calculado (<<ROTULO_PREDITOR>> = ", quatro(ponto$<<PREDITOR>>), ") cai entre as doses testadas, ",
    "mas o seu intervalo de <<NIVEL>>% (", quatro(ponto$ic_inf), " a ", quatro(ponto$ic_sup), ") sai delas: a curva existe, e ",
    "os dados não dizem com segurança onde ela vira."),
  cubica = paste0(
    "A curva cúbica pode subir e descer mais de uma vez, e por isso não se relata uma dose ótima com intervalo. Com poucas ",
    "doses, ela costuma só seguir as médias: procure uma razão biológica para essa forma."))
texto_extremos <- if (grau > 0) paste0(
  "Na faixa testada, a curva vai de ", com_virgula(extremos$estimada[1], <<CASAS>>), " (em ", quatro(extremos$<<PREDITOR>>[1]),
  ") a ", com_virgula(extremos$estimada[2], <<CASAS>>), " (em ", quatro(extremos$<<PREDITOR>>[2]), ").")

# 9. Tamanho de efeito, nos limites de Cohen para o η².
eta2 <- das_doses$sq / (das_doses$sq + ajuste$erro_padrao^2 * gl_erro)
classe <- case_when(eta2 < 0.01 ~ "muito pequeno",
                    eta2 < 0.06 ~ "pequeno",
                    eta2 < 0.14 ~ "médio",
                    .default    = "grande")
texto_efeito <- paste0(
  "As doses responderam por ", com_virgula(100 * eta2, 1), "% da variação de <<ROTULO_RESPOSTA>>",
  if (com_blocos) " que não era dos blocos" else "", " nesta amostra (η² parcial = ", com_virgula(eta2, 3),
  "), um efeito ", classe, " pelos critérios de referência de Cohen.",
  if (das_doses$p >= alfa) " Sem evidência no teste, esse número pode ser só o acaso: com poucas repetições, o η² sai alto mesmo sem efeito." else "")

', sub("# 12.", "# 10.", trecho_texto_pressupostos, fixed = TRUE), '

# 11. Alerta: o que pede cuidado antes de concluir, do mais grave ao menos.
rejeitou <- function(nome) any(pressupostos$p[pressupostos$teste == nome] < alfa, na.rm = TRUE)
repetidas_no_bloco <- com_blocos && !com_unidade &&
  max(table(select(unidades, any_of(c("<<PREDITOR>>", "<<BLOCOS>>"))))) > 1
avisos <- c(
  if (repetidas_no_bloco) paste0(
    "Há mais de uma linha da mesma dose no mesmo bloco. Se forem peixes ou amostras do mesmo tanque, e não tanques ",
    "separados, escreva unidade = com a coluna do tanque: sem isso, os *p* saem otimistas."),
  if (!is.null(falta) && falta$p < alfa) paste0(
    "A curva escolhida não acompanha as médias (falta de ajuste)",
    if (sugestao > grau) paste0("; experimente grau = ", sugestao) else "", "."),
  if (length(niveis) > 4 && termos$p[4] < alfa) paste0(
    "As médias mudam de um jeito que nem a cúbica acompanha. Descreva as médias de cada dose e procure no experimento o ",
    "que pode ter acontecido numa delas."),
  if (rejeitou("não aditividade de Tukey")) paste0(
    "O efeito das doses pode mudar de um bloco para outro (não aditividade de Tukey). Avalie o logaritmo da resposta."),
  if (rejeitou("Levene")) paste0(
    "As doses variaram de modo diferente (Levene), e o erro da ANOVA é uma média de todas. Veja o gráfico dos resíduos; ",
    "o logaritmo da resposta costuma ajudar em pesos e contagens."),
  if (rejeitou("Shapiro-Wilk")) paste0(
    "Os resíduos se afastaram da normalidade. Procure no gráfico Q-Q um valor extremo e confira-o na planilha."),
  if (gl_erro < 10) paste0(
    "Sobram só ", gl_erro, " graus de liberdade para o erro: um efeito moderado pode passar despercebido, e os testes dos ",
    "pressupostos quase nunca rejeitam."))
texto_alerta <- if (length(avisos)) paste(avisos, collapse = " ") else paste0(
  "Os testes formais não detectaram os desvios examinados, mas o gráfico dos resíduos e o delineamento continuam ",
  "necessários.")

# 12. O que a análise supõe, por que não há Tukey e o que ela não diz.
texto_tukey <- paste0(
  "As médias não levam letras do Tukey: as doses são quantidades numa mesma escala, e a pergunta é a forma da resposta, e ",
  "não quais pares de doses diferem.")
texto_limites <- paste0(
  if (grau > 0) "A curva vale de " else "O resultado vale de ", quatro(min(niveis)), " a ", quatro(max(niveis)), ", a faixa testada, e não além dela. A conclusão supõe ",
  "que as doses foram sorteadas entre as unidades e que cada repetição é uma unidade que recebeu a dose sozinha, como um ",
  "tanque; peixes do mesmo tanque são subamostras, e medidas do mesmo animal em vários dias são medidas repetidas.")

# 13. Síntese, notas das tabelas e legenda da figura.
texto_sintese <- paste0(
  if (ha_efeito) "Houve evidência de que <<ROTULO_RESPOSTA>> muda com <<ROTULO_PREDITOR>>" else
    "Não houve evidência de que <<ROTULO_RESPOSTA>> mude com <<ROTULO_PREDITOR>>",
  " (doses: ", teste_f(das_doses), "). ",
  if (ha_efeito) paste0("Os testes indicam ", nomes_graus[sugestao + 1],
                        if (sugestao > 0) paste0(" (", termos$termo[sugestao], ": ", texto_p(termos$p[sugestao]), ")") else "", ". ") else
    "Isso não prova que a dose não tenha efeito. ",
  if (grau != sugestao) paste0("A curva mostrada é ", nomes_graus[grau + 1], ". ") else "",
  switch(conclusao,
    maximo =, minimo = paste0("A dose de ", if (conclusao == "maximo") "máxima" else "mínima", " resposta é ", quatro(ponto$<<PREDITOR>>), " (IC <<NIVEL>>%: ",
                              quatro(ponto$ic_inf), " a ", quatro(ponto$ic_sup), ")."),
    fora_da_faixa = paste0("O ponto de ", ponto$tipo, " calculado cai fora da faixa testada e não se relata."),
    impreciso     = paste0("Os dados não dizem com segurança qual é a dose de ", ponto$tipo, "."),
    sem_curva     =, cubica = ""))
texto_nota_tabela <- paste0(
  "Os componentes dividem o efeito das doses e são testados com o mesmo resíduo",
  if (com_blocos) ", já sem a variação dos blocos" else "", ". ",
  if (!is.null(falta)) paste0("Falta de ajuste: o que as médias têm além ", da_forma, ". ") else
    paste0("A curva de grau ", grau, " passa por todas as médias: não há falta de ajuste a testar. "),
  "CV = ", com_virgula(cv, 1), "%.")
texto_nota_resumo <- paste0(
  "DP: desvio padrão das ", if (com_unidade) "médias por unidade" else "repetições", "; IC: intervalo da média, com o erro da ANOVA (",
  gl_erro, " graus de liberdade); curva: a média estimada ", pela_forma, ". As médias não levam letras, porque ",
  "as doses são quantidades.")
texto_legenda_figura <- str_squish(paste0(
  "<<ROTULO_RESPOSTA>> em função de <<ROTULO_PREDITOR>>. Pontos claros: ",
  if (com_unidade) "médias por <<ROTULO_UNIDADE>>" else "observações", "; pontos escuros: média de cada dose; linha: ",
  nomes_graus[grau + 1], ", com a faixa do intervalo de confiança de <<NIVEL>>%.",
  if (relata) paste0(" O losango marca o ponto de ", ponto$tipo, " da curva.") else ""))

# 14. Todas as frases, numa lista com partes nomeadas.
list(
  amostra         = texto_amostra,
  teste           = texto_teste,
  termos          = texto_termos,
  grau            = texto_grau,
  falta_de_ajuste = texto_falta,
  equacao         = str_squish(paste(c(texto_equacao, texto_inclinacao), collapse = " ")),
  ponto           = texto_ponto,
  extremos        = texto_extremos,
  efeito          = texto_efeito,
  pressupostos    = texto_pressupostos,
  alerta          = texto_alerta,
  tukey           = texto_tukey,
  limites         = texto_limites,
  sintese         = str_squish(texto_sintese),
  nota_tabela     = texto_nota_tabela,
  nota_resumo     = texto_nota_resumo,
  legenda_figura  = texto_legenda_figura
) |>
  Filter(f = length) |>
  lapply(as.character)')
receitas_textos$doses <- receita_textos_doses

# Os resíduos são os da ANOVA, e não os da curva: eles não dependem do grau.
trecho_residuos_doses <- '# Os resíduos da ANOVA: cada observação menos a média da sua dose<<E_DO_BLOCO>>.
diagnostico <- <<RESULTADO>>$dados |>
  mutate(ajustado    = fitted(<<RESULTADO>>$modelo_anova),
         residuo     = residuals(<<RESULTADO>>$modelo_anova),
         padronizado = rstandard(<<RESULTADO>>$modelo_anova))'

receitas_residuos$doses <- function(resultado) {
  paste0(sub("<<E_DO_BLOCO>>", if (is.null(resultado$nomes$blocos)) "" else ", descontado o bloco",
             trecho_residuos_doses, fixed = TRUE), '

# Resíduos contra a dose: a altura das faixas deve ser parecida.
ggplot(diagnostico, aes(x = <<PREDITOR>>, y = residuo)) +
  geom_hline(yintercept = 0, linetype = "dashed", colour = "grey40") +
  geom_point(size = 2.2, alpha = 0.7, colour = "#2E7D8F") +
  labs(
    title = "Faixas de alturas parecidas indicam variâncias parecidas entre as doses.",
    x     = "<<ROTULO_PREDITOR>>",
    y     = "Resíduos da ANOVA"
  ) +
  theme_classic(base_size = 12) +
  theme(plot.title = element_text(size = 10, colour = "grey30"),
        plot.title.position = "plot")')
}
receitas_qq$doses <- function(resultado) {
  paste0(sub("<<E_DO_BLOCO>>", if (is.null(resultado$nomes$blocos)) "" else ", descontado o bloco",
             trecho_residuos_doses, fixed = TRUE), "\n\n", trimws(trechos_diagnostico$qq_anova))
}

# As duas tabelas: a ANOVA com o efeito dividido e o resumo por dose.
receitas_tabela_teste$doses <- '<<NUMEROS>>

# 2. A ANOVA, com o efeito das doses dividido logo abaixo dele.
anova  <- <<RESULTADO>>$anova
falta  <- <<RESULTADO>>$falta_de_ajuste
partes <- <<RESULTADO>>$termos |>
  transmute(fonte = paste0("   ", termo), gl, sq, qm = sq / gl, f, p)
if (!is.null(falta)) {
  partes <- bind_rows(partes, mutate(falta, fonte = "   falta de ajuste (grau <<GRAU>>)", qm = sq / gl))
}
tabela <- bind_rows(
  filter(anova, fonte != "Resíduos") |>
    mutate(fonte = if_else(fonte == "<<PREDITOR>>", "<<ROTULO_PREDITOR>>", "Blocos")),
  partes,
  filter(anova, fonte == "Resíduos") |> mutate(fonte = "Resíduo")
) |>
  transmute(Fonte = fonte,
            GL    = com_virgula(gl, 0),
            SQ    = com_virgula(sq),
            QM    = com_virgula(qm),
            F     = com_virgula(f),
            p     = texto_p(p))

# 3. A tabela no tema escolhido.
tabela |>
  <<TEMA>> <<NOTA>>'

receitas_tabela_resumo$doses <- '<<NUMEROS>>

# 2. O resumo de cada dose, com a média que a curva estima.
tabela <- <<RESULTADO>>$resumo |>
  transmute(`<<ROTULO_PREDITOR>>` = sapply(<<PREDITOR>>, format, decimal.mark = ",", scientific = FALSE),
            n                     = n,
            `Média`               = com_virgula(media, <<CASAS>>),
            DP                    = com_virgula(dp, <<CASAS>>),
            `<<ROTULO_IC>>`       = paste(com_virgula(ic_inf, <<CASAS>>), "a", com_virgula(ic_sup, <<CASAS>>)),
            `Pela curva`          = com_virgula(estimada, <<CASAS>>))

# 3. A tabela no tema escolhido.
tabela |>
  <<TEMA>> <<NOTA>>'


# Exibição no console ----------------------------------------------------------

#' @export
print.clara_doses <- function(x, ...) {
  nomes <- x$nomes
  cat("\nResposta às doses:", nomes$rotulo_resposta, "em função de", nomes$rotulo_preditor, "\n")
  cat(x$amostra$unidades, if (is.null(nomes$unidade)) "observações" else
    paste0("médias por ", nomes$rotulo_unidade, " (", x$amostra$usadas, " subamostras)"))
  if (x$amostra$excluidas > 0) cat(";", x$amostra$excluidas, "de", x$amostra$total, "linhas excluídas")
  cat("; ", nrow(x$resumo), " doses", if (!is.null(nomes$blocos)) ", em blocos", "\n", sep = "")

  cat("\n# ANOVA\n")
  print(x$anova)
  cat("\n# O efeito das doses, dividido (polinômios ortogonais)\n")
  print(x$termos)

  cat("\n# Grau usado: ", nomes$grau, "; grau que os testes indicam: ", x$sugestao, "\n", sep = "")
  if (is.null(x$falta_de_ajuste)) {
    cat("A curva passa por todas as médias: não há falta de ajuste para testar.\n")
  } else {
    cat("Falta de ajuste:\n")
    print(x$falta_de_ajuste)
  }
  cat("\n# A curva (R² das doses = ", formatar_numero(x$ajuste$r2_doses, 3), ")\n", sep = "")
  print(x$coeficientes)

  if (!is.null(x$ponto)) {
    cat("\n# O ponto de ", x$ponto$tipo, " calculado\n", sep = "")
    print(x$ponto[c("tipo", nomes$preditor, "ic_inf", "ic_sup", "resposta")])
  }
  cat(c(maximo        = "Máximo dentro da faixa testada: pode ser relatado, com o intervalo.",
        minimo        = "Mínimo dentro da faixa testada: pode ser relatado, com o intervalo.",
        sem_curva     = "Sem evidência de curvatura na forma usada: não há dose de máxima ou mínima a relatar.",
        fora_da_faixa = "Fora da faixa testada: não relate este ponto.",
        impreciso     = "O intervalo sai da faixa testada: não se sabe onde está o ótimo.",
        cubica        = "Curva cúbica: não se relata dose ótima.")[[x$conclusao]], "\n")

  cat("\n# Resumo por dose\n")
  print(x$resumo)
  cat("\n# Pressupostos (CV = ", formatar_numero(x$cv, 1), "%)\n", sep = "")
  print(x$pressupostos)

  cat("\nPartes do resultado: $anova $termos $falta_de_ajuste $sugestao $ajuste $coeficientes $ponto $conclusao",
      "$extremos $resumo $contrastes $cv $pressupostos $amostra $dados $modelo $modelo_anova\n")
  invisible(x)
}
