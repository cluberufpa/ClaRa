# =============================================================================
#  ClaRa: comparar proporções em pares (McNemar)
# =============================================================================
#
#  Pergunta: a proporção de um evento muda entre duas medidas do mesmo
#  indivíduo? São o antes e o depois de um tratamento, ou dois exames feitos
#  no mesmo peixe. Quem responde é comparar_proporcoes(antes = , depois = ).
#
#  Os pares que deram o mesmo resultado nas duas medidas não dizem nada sobre
#  a mudança. O teste olha só os discordantes: se nada mudou, tantos passam a
#  ter o evento quantos deixam de ter.
#
#  Aqui ficam a conferência das colunas, a receita da análise, as receitas que
#  as funções para qualquer análise usam com ela, a figura principal
#  (desenhada por grafico_proporcoes()) e o relatório no console.
# =============================================================================


# A análise --------------------------------------------------------------------

# Confere as escolhas antes de calcular e devolve as duas categorias, na
# ordem dos níveis.
conferir_proporcoes_pares <- function(dados, antes, depois, frequencia, teste, evento, outros) {
  parar <- function(...) stop(..., call. = FALSE)
  if (is.null(antes) || is.null(depois)) {
    parar("Nos pares, diga as duas colunas: antes = e depois =.")
  }
  if (length(outros)) {
    parar("Nos pares, as colunas são antes = e depois =: tire ", paste0(outros, " =", collapse = ", "), ".")
  }
  colunas <- c(antes, depois, frequencia)
  faltam  <- setdiff(colunas, names(dados))
  if (length(faltam)) parar("Coluna não encontrada nos dados: ", toString(faltam), ".")
  if (any(make.names(colunas) != colunas)) {
    parar("Use nomes de coluna sem espaços nem símbolos, como exame_pcr. Renomeie com rename().")
  }
  if (anyDuplicated(colunas) > 0) {
    parar("antes, depois e frequencia precisam ser colunas diferentes.")
  }
  if (teste == "monte_carlo") {
    parar("Nos pares, o teste é \"qui_quadrado\" (McNemar) ou \"exato\". O exato já dispensa o ",
          "Monte Carlo.")
  }

  # Os pares completos, com contagem maior que zero.
  usadas <- !is.na(dados[[antes]]) & !is.na(dados[[depois]])
  if (!is.null(frequencia)) {
    conferir_contagens(dados[[frequencia]], frequencia)
    usadas <- usadas & !is.na(dados[[frequencia]]) & dados[[frequencia]] > 0
  }
  valores    <- lapply(c(antes, depois), function(coluna) as.character(dados[[coluna]][usadas]))
  presentes  <- unique(unlist(valores))
  ordem      <- union(levels(as.factor(dados[[antes]])), levels(as.factor(dados[[depois]])))
  categorias <- ordem[is.element(ordem, presentes)]
  entre_aspas <- function(x) paste0("\"", x, "\"", collapse = ", ")

  if (length(categorias) != 2) {
    parar("As duas medidas precisam das mesmas duas categorias (o evento aconteceu ou não); aqui há ",
          length(categorias), if (length(categorias)) paste0(": ", entre_aspas(categorias)), ".")
  }
  if (length(evento) != 1 || !is.element(as.character(evento), categorias)) {
    parar("Diga de qual categoria é a proporção: evento = uma destas, ", entre_aspas(categorias), ".")
  }
  if (all(valores[[1]] == valores[[2]])) {
    parar("Nenhum par mudou de uma medida para a outra: sem pares discordantes, não há o que testar.")
  }
  categorias
}

# Compara as proporções de duas medidas pareadas; comparar_proporcoes() chama
# esta função quando recebe antes = e depois =.
comparar_proporcoes_pares <- function(dados, nome_dados, coluna_antes, coluna_depois,
                                      coluna_frequencia, teste, evento, alternativa,
                                      rotulo_antes, rotulo_depois, rotulo_evento, confianca,
                                      outros, mostrar_codigo) {

  categorias <- conferir_proporcoes_pares(dados, coluna_antes, coluna_depois, coluna_frequencia,
                                          teste, evento, outros)
  evento        <- as.character(evento)
  rotulo_antes  <- ou_entao(rotulo_antes, coluna_antes)
  rotulo_depois <- ou_entao(rotulo_depois, coluna_depois)
  if (rotulo_antes == rotulo_depois) {
    stop("rotulo_antes e rotulo_depois precisam ser diferentes.", call. = FALSE)
  }

  # A receita tem duas escolhas: como contar e de onde vem o p.
  contar  <- variantes_contagem_pares[[if (is.null(coluna_frequencia)) "linhas" else "contadas"]]
  unilateral <- if (teste == "qui_quadrado" && alternativa != "bilateral") "_unilateral" else ""
  receita <- preencher_receita(receita_proporcoes_pares, list(
    FILTRO_FREQUENCIA = contar$filtro,
    FILTRO_CODIGO     = contar$codigo,
    CONTAGEM          = contar$contagem,
    TESTE             = variantes_teste_pares[[paste0(teste, unilateral)]]
  ))
  receita <- preencher_receita(receita, list(
    DADOS         = nome_dados,
    ANTES         = coluna_antes,
    DEPOIS        = coluna_depois,
    FREQUENCIA    = coluna_frequencia,
    CATEGORIAS    = paste0("c(", paste(vapply(categorias, deparse, ""), collapse = ", "), ")"),
    EVENTO        = deparse(evento),
    OUTRA         = deparse(setdiff(categorias, evento)),
    ROTULO_ANTES  = rotulo_antes,
    ROTULO_DEPOIS = rotulo_depois,
    ALTERNATIVE   = alternativas_r[[alternativa]],
    LADO          = if (alternativa == "menor") "TRUE" else "FALSE",
    CONFIANCA     = confianca,
    ALFA          = 1 - confianca
  ))

  # Rodamos a receita, mostrando o código antes, se o aluno pediu.
  resultado <- executar_receita(
    receita        = receita,
    objetos        = rlang::set_names(list(dados), nome_dados),
    pacotes        = c("dplyr"),
    mostrar_codigo = mostrar_codigo
  )

  # Anotamos no resultado o que foi analisado; as outras funções vão precisar.
  resultado$nomes <- list(
    dados         = nome_dados,
    antes         = coluna_antes,
    depois        = coluna_depois,
    frequencia    = coluna_frequencia,
    teste         = teste,
    evento        = evento,
    rotulo_evento = ou_entao(rotulo_evento, evento),
    alternativa   = alternativa,
    rotulo_antes  = rotulo_antes,
    rotulo_depois = rotulo_depois,
    confianca     = confianca,
    analise       = "mcnemar"
  )

  structure(resultado, class = "clara_proporcoes")
}


# A receita da análise --------------------------------------------------------

receita_proporcoes_pares <- "
# 1. Os pares da análise: só as linhas com <<FILTRO_FREQUENCIA>>
#    As duas colunas ficam com as mesmas categorias, na mesma ordem.
categorias <- <<CATEGORIAS>>
dados_analise <- <<DADOS>> |>
  filter(!is.na(<<ANTES>>), !is.na(<<DEPOIS>>)<<FILTRO_CODIGO>>) |>
  mutate(<<ANTES>>  = factor(<<ANTES>>, levels = categorias),
         <<DEPOIS>> = factor(<<DEPOIS>>, levels = categorias))

# 2. Quantos pares há em cada combinação das duas medidas (.drop = FALSE
#    guarda as combinações com zero).
<<CONTAGEM>>

# Um par é concordante quando deu o mesmo nas duas medidas.
pares <- pares |>
  mutate(proporcao = n / sum(n),
         par       = if_else(as.character(<<ANTES>>) == as.character(<<DEPOIS>>),
                             \"concordante\", \"discordante\"))

# A tabela 2 × 2: a medida de antes nas linhas, a de depois nas colunas.
tabela <- xtabs(n ~ <<ANTES>> + <<DEPOIS>>, data = pares)

# 3. Os pares discordantes: os que passaram a ter o evento e os que
#    deixaram de ter. Só eles informam se a proporção mudou.
ganharam     <- tabela[<<OUTRA>>, <<EVENTO>>]
perderam     <- tabela[<<EVENTO>>, <<OUTRA>>]
discordantes <- ganharam + perderam

# Quantas linhas havia, quantas entraram e quantos pares elas somam.
amostra <- tibble(
  linhas       = nrow(<<DADOS>>),
  usadas       = nrow(dados_analise),
  excluidas    = linhas - usadas,
  n            = sum(tabela),
  discordantes = discordantes,
  ganharam     = ganharam,
  perderam     = perderam
)

<<TESTE>>

# 5. O p do qui-quadrado é uma aproximação, que pede pelo menos 25 pares
#    discordantes. O teste exato não tem essa exigência.
pressupostos <- tibble(
  pressuposto = \"Pares discordantes suficientes para o qui-quadrado\",
  teste       = \"Contagem (pelo menos 25)\",
  estatistica = discordantes,
  p           = NA_real_,
  leitura     = if_else(discordantes >= 25,
                        \"discordantes suficientes para o qui-quadrado\",
                        \"poucos discordantes: prefira o teste exato\")
)

# 6. A proporção de <<EVENTO>> em cada medida, com o intervalo de
#    confiança exato de Clopper-Pearson (os limites vêm da distribuição beta).
medidas <- c(\"<<ROTULO_ANTES>>\", \"<<ROTULO_DEPOIS>>\")
proporcoes <- tibble(
  medida = factor(medidas, levels = medidas),
  n      = c(sum(tabela[<<EVENTO>>, ]), sum(tabela[, <<EVENTO>>])),
  total  = sum(tabela)
) |>
  mutate(proporcao = n / total,
         ic_inf    = if_else(n == 0,     0, qbeta(<<ALFA>> / 2, n, total - n + 1)),
         ic_sup    = if_else(n == total, 1, qbeta(1 - <<ALFA>> / 2, n + 1, total - n)))

# 7. A diferença entre as duas proporções, depois menos antes. O intervalo é
#    o de Bonett-Price, próprio para pares: soma 1 a cada contagem de
#    discordantes, e por isso vale também com contagens pequenas ou com
#    zero. Ele é sempre dos dois lados, e não passa de -1 nem de 1.
p_ganharam <- (ganharam + 1) / (amostra$n + 2)
p_perderam <- (perderam + 1) / (amostra$n + 2)
margem     <- qnorm(1 - <<ALFA>> / 2) *
  sqrt((p_ganharam + p_perderam - (p_ganharam - p_perderam)^2) / (amostra$n + 2))

diferenca <- tibble(
  comparacao = \"<<ROTULO_DEPOIS>> - <<ROTULO_ANTES>>\",
  diferenca  = (ganharam - perderam) / amostra$n,
  ic_inf     = max(-1, p_ganharam - p_perderam - margem),
  ic_sup     = min( 1, p_ganharam - p_perderam + margem)
)

# 8. Tudo junto, numa lista com partes nomeadas.
list(
  teste        = teste,
  tabela       = tabela,
  pares        = pares,
  proporcoes   = proporcoes,
  diferenca    = diferenca,
  pressupostos = pressupostos,
  amostra      = amostra,
  dados        = dados_analise
)"

# Como contar: cada linha é um par, ou a coluna traz as contagens.
variantes_contagem_pares <- list(
  linhas = list(
    filtro   = "as duas medidas.",
    codigo   = "",
    contagem = "pares <- dados_analise |>
  count(<<ANTES>>, <<DEPOIS>>, name = \"n\", .drop = FALSE)"
  ),
  contadas = list(
    filtro   = "as duas medidas e a contagem.",
    codigo   = ", !is.na(<<FREQUENCIA>>)",
    contagem = "#    Cada linha já traz a sua contagem em <<FREQUENCIA>>: wt = soma as
#    contagens de cada combinação, em vez de contar as linhas.
pares <- dados_analise |>
  count(<<ANTES>>, <<DEPOIS>>, wt = <<FREQUENCIA>>, name = \"n\", .drop = FALSE)"
  )
)

# De onde vem o p: o teste e a hipótese escritos na chamada.
variantes_teste_pares <- list(
  qui_quadrado = "
# 4. O teste de McNemar: o qui-quadrado compara os que ganharam com os que
#    perderam o evento, (ganharam - perderam)² / discordantes. correct = FALSE
#    dispensa a correção de continuidade, que deixa o p maior do que devia.
mcnemar <- mcnemar.test(tabela, correct = FALSE)

teste <- tibble(
  teste       = \"McNemar\",
  estatistica = unname(mcnemar$statistic),
  gl          = unname(mcnemar$parameter),
  p           = mcnemar$p.value,
  p_por       = \"da distribuição qui-quadrado\"
)",
  qui_quadrado_unilateral = "
# 4. O teste de McNemar: o qui-quadrado compara os que ganharam com os que
#    perderam o evento, (ganharam - perderam)² / discordantes. A hipótese é
#    unilateral: o p vem da raiz dele com sinal, z, que segue a normal
#    padrão, e olha um lado só (lower.tail = FALSE: a proporção de depois é
#    maior; TRUE: é menor).
mcnemar <- mcnemar.test(tabela, correct = FALSE)
z       <- (ganharam - perderam) / sqrt(discordantes)

teste <- tibble(
  teste       = \"McNemar\",
  estatistica = unname(mcnemar$statistic),
  gl          = unname(mcnemar$parameter),
  p           = pnorm(z, lower.tail = <<LADO>>),
  p_por       = \"da distribuição normal (unilateral)\"
)",
  exato = "
# 4. O teste exato de McNemar: se nada mudou, um par discordante tem 50% de
#    chance de ter ganhado o evento. É o teste binomial exato nos
#    discordantes. alternative: \"two.sided\" (a proporção mudou), \"greater\"
#    (a de depois é maior) ou \"less\" (é menor). O qui-quadrado fica na
#    tabela como a medida da mudança.
mcnemar <- mcnemar.test(tabela, correct = FALSE)
exato   <- binom.test(ganharam, discordantes, p = 0.5, alternative = \"<<ALTERNATIVE>>\")

teste <- tibble(
  teste       = \"McNemar exato\",
  estatistica = unname(mcnemar$statistic),
  gl          = unname(mcnemar$parameter),
  p           = exato$p.value,
  p_por       = \"do teste exato\"
)"
)


# A figura principal -----------------------------------------------------------

# Desenha a proporção do evento nas duas medidas; grafico_proporcoes() chama
# esta função.
grafico_proporcoes_pares <- function(resultado, nome_resultado, rotulo_grupos, titulo, explicacao,
                                     mostrar_linha, mostrar_contagens, casas, tamanho_texto,
                                     fonte, mostrar_codigo) {
  nome_evento <- resultado$nomes$rotulo_evento
  partes <- c(paste("pontos: proporção de", nome_evento, "em cada medida"),
              paste0("barras: intervalo de confiança exato de ",
                     format(resultado$nomes$confianca * 100), "%"),
              if (mostrar_linha) "linha cinza: a mudança de uma medida para a outra")
  texto <- paste0(paste(partes, collapse = "; "), ".")
  texto <- paste0(toupper(substr(texto, 1, 1)), substring(texto, 2))
  texto <- paste(strwrap(texto, width = round(95 * 12 / tamanho_texto)), collapse = "\\n")

  t <- trechos_grafico_proporcoes
  linhas_labs <- c(
    if (!is.null(titulo)) "    title    = \"<<TITULO>>\",",
    if (explicacao) "    subtitle = \"<<EXPLICACAO>>\",",
    "    x        = \"<<EIXO_X>>\",",
    "    y        = \"<<ROTULO_GRUPOS>>\""
  )
  camadas <- c(
    t$base_evento,
    if (mostrar_linha) "  geom_line(aes(group = 1), orientation = \"y\", colour = \"grey70\", linewidth = 0.6)",
    t$barras_evento,
    t$circulos_evento,
    if (mostrar_contagens) t$rotulos_evento,
    t$escala_x,
    t$escala_y,
    paste(c("  labs(", linhas_labs, "  )"), collapse = "\n"),
    # Perto de 100%, o texto precisa de mais espaço na margem da direita.
    sub("5.5, 80, 5.5", "5.5, 105, 5.5", t$tema, fixed = TRUE)
  )
  receita <- paste(c(trimws(c(trecho_pontos_pares, if (mostrar_contagens) t$texto)),
                     paste0("# A figura, camada por camada.\n",
                            paste(camadas, collapse = " +\n"))),
                   collapse = "\n\n")

  receita <- preencher_receita(receita, list(
    RESULTADO          = nome_resultado,
    # As camadas comuns usam <<GRUPOS>> no eixo y: aqui, são as medidas.
    GRUPOS             = "medida",
    NOME               = nome_evento,
    ROTULO_GRUPOS      = ou_entao(rotulo_grupos, "Medida"),
    EIXO_X             = paste("Proporção de", nome_evento),
    TITULO             = ou_entao(titulo, ""),
    EXPLICACAO         = texto,
    CASAS              = casas,
    TAMANHO            = tamanho_texto,
    FAMILIA_TEXTO      = if (fonte == "serif") ", family = \"serif\"" else "",
    FAMILIA_TEMA       = if (fonte == "serif") ", base_family = \"serif\"" else "",
    TAMANHO_MARCAS     = round(3.6 * tamanho_texto / 12, 1),
    TAMANHO_EXPLICACAO = round(10 * tamanho_texto / 12, 1)
  ))

  executar_receita(
    receita        = receita,
    objetos        = rlang::set_names(list(resultado), nome_resultado),
    pacotes        = c("dplyr", "ggplot2"),
    mostrar_codigo = mostrar_codigo
  )
}

trecho_pontos_pares <- "
# A proporção de <<NOME>> em cada medida, com o intervalo exato. A
# primeira medida fica em cima: o eixo y começa por baixo, por isso os
# níveis entram em ordem invertida, com rev().
pontos <- <<RESULTADO>>$proporcoes |>
  mutate(medida = factor(medida, levels = rev(levels(medida))))"


# As receitas para qualquer análise --------------------------------------------

# Os marcadores que as receitas dos pares usam a mais.
marcadores_pares <- function(resultado) {
  nomes <- resultado$nomes
  if (!identical(nomes$analise, "mcnemar")) return(list())
  list(
    ANTES         = nomes$antes,
    DEPOIS        = nomes$depois,
    ROTULO_ANTES  = nomes$rotulo_antes,
    ROTULO_DEPOIS = nomes$rotulo_depois
  )
}

# g de Cohen: o quanto os discordantes se afastam da divisão meio a meio.
receitas_efeito$mcnemar <- "
# Tamanho de efeito dos pares: o g de Cohen. Se nada mudou, metade dos
# pares discordantes ganhou o evento; g é a parte que ganhou menos 0,5. Vai
# de -0,5 (todos perderam) a 0,5 (todos ganharam). O intervalo é o exato da
# distribuição binomial.
amostra <- <<RESULTADO>>$amostra
exato   <- binom.test(amostra$ganharam, amostra$discordantes, conf.level = <<CONFIANCA>>)

tibble(
  medida  = \"g de Cohen\",
  valor   = amostra$ganharam / amostra$discordantes - 0.5,
  ic_inf  = exato$conf.int[1] - 0.5,
  ic_sup  = exato$conf.int[2] - 0.5,
  leitura = case_when(abs(valor) < 0.05 ~ \"desprezível\",
                      abs(valor) < 0.15 ~ \"pequeno\",
                      abs(valor) < 0.25 ~ \"médio\",
                      .default          = \"grande\")
)"

receitas_textos$mcnemar <- "
# 1. Números com vírgula decimal, e o p como se escreve em texto científico.
com_virgula <- function(x, casas = 2) {
  formatC(x, format = \"f\", digits = casas, decimal.mark = \",\")
}
porcentagem <- function(x) paste0(com_virgula(100 * x, 1), \"%\")

# 2. As peças do resultado que as frases usam.
alfa        <- <<ALFA>>
nome_evento <- <<NOME_EVENTO>>
alternativa <- \"<<ALTERNATIVA>>\"
amostra     <- <<RESULTADO>>$amostra
teste       <- <<RESULTADO>>$teste
proporcoes  <- <<RESULTADO>>$proporcoes
diferenca   <- <<RESULTADO>>$diferenca

nome_p  <- if_else(teste$p_por == \"do teste exato\", \"*p* exato\", \"*p*\")
texto_p <- if_else(teste$p < 0.001, paste(nome_p, \"< 0,001\"),
                   paste(nome_p, \"=\", com_virgula(teste$p, 3)))
estatistica <- paste0(\"χ²(\", teste$gl, \") = \", com_virgula(teste$estatistica), \"; \", texto_p)

# 3. A amostra: quantos pares, e quantos mudaram.
texto_amostra <- paste0(
  case_when(amostra$excluidas == 0 ~ \"\",
            amostra$excluidas == 1 ~ \"Uma linha da base ficou de fora por falta de uma das medidas ou da contagem. \",
            .default = paste0(amostra$excluidas, \" linhas da base ficaram de fora por falta de \",
                              \"uma das medidas ou da contagem. \")),
  \"A amostra reuniu \", amostra$n, \" pares, cada um com as duas medidas (<<ROTULO_ANTES>> e \",
  \"<<ROTULO_DEPOIS>>). Elas discordaram em \", amostra$discordantes, \" (\",
  porcentagem(amostra$discordantes / amostra$n), \").\"
)

# 4. O teste: a proporção é a mesma nas duas medidas?
pelo <- if_else(teste$p_por == \"do teste exato\", \"Pelo teste exato de McNemar\", \"Pelo teste de McNemar\")
ha    <- teste$p < alfa
o_que <- case_when(alternativa == \"bilateral\" ~
                     paste(if_else(ha, \"difere\", \"difira\"), \"entre <<ROTULO_ANTES>> e <<ROTULO_DEPOIS>>\"),
                   .default = paste(if_else(ha, \"é\", \"seja\"), alternativa,
                                    \"em <<ROTULO_DEPOIS>> que em <<ROTULO_ANTES>>\"))
texto_teste <- paste0(
  pelo, if_else(alternativa == \"bilateral\", \"\", \", com hipótese unilateral\"), \", \",
  if_else(ha, \"houve evidência\", \"não houve evidência\"),
  \" de que a proporção de \", nome_evento, \" \", o_que, \" (\", estatistica, \").\"
)

# 5. As duas proporções e a diferença entre elas, em pontos percentuais
#    (de 10% para 12% são 2 pontos percentuais).
texto_diferenca <- paste0(com_virgula(100 * diferenca$diferenca, 1), \" pontos percentuais (IC <<NIVEL>>%: \",
                          com_virgula(100 * diferenca$ic_inf, 1), \" a \",
                          com_virgula(100 * diferenca$ic_sup, 1), \")\")
texto_proporcoes <- paste0(
  \"A proporção de \", nome_evento, \" foi de \",
  str_flatten(paste0(porcentagem(proporcoes$proporcao), \" em \", proporcoes$medida, \" (\",
                     proporcoes$n, \" de \", proporcoes$total, \"; IC <<NIVEL>>%: \",
                     porcentagem(proporcoes$ic_inf), \" a \", porcentagem(proporcoes$ic_sup), \")\"),
              collapse = \" e de \"),
  \". A diferença, <<ROTULO_DEPOIS>> menos <<ROTULO_ANTES>>, foi de \", texto_diferenca, \".\"
)

# 6. Os pares discordantes: para que lado foi a mudança.
texto_pares <- paste0(
  \"Dos \", amostra$discordantes, \" pares discordantes, \", amostra$ganharam, \" tiveram \", nome_evento,
  \" só em <<ROTULO_DEPOIS>> e \", amostra$perderam, \", só em <<ROTULO_ANTES>>.\"
)

# 7. Efeito: o g de Cohen, a distância da divisão meio a meio.
g      <- amostra$ganharam / amostra$discordantes - 0.5
limite <- binom.test(amostra$ganharam, amostra$discordantes, conf.level = <<NIVEL>> / 100)$conf.int - 0.5
classe <- case_when(abs(g) < 0.05 ~ \"desprezível\",
                    abs(g) < 0.15 ~ \"pequeno\",
                    abs(g) < 0.25 ~ \"médio\",
                    .default      = \"grande\")
texto_efeito <- paste0(
  \"O g de Cohen, a distância entre os pares discordantes e uma divisão meio a meio, foi de \",
  com_virgula(g), \" (IC <<NIVEL>>%: \", com_virgula(limite[1]), \" a \", com_virgula(limite[2]),
  \"), um efeito \", classe, \" pela convenção de Cohen.\"
)

# 8. Pressupostos: os discordantes bastam para o qui-quadrado? A
#    independência entre os pares vem do delineamento.
bastam   <- amostra$discordantes >= 25
pelo_qui <- teste$p_por != \"do teste exato\"
texto_pressupostos <- paste(
  case_when(
    bastam & pelo_qui ~
      paste0(\"Os \", amostra$discordantes, \" pares discordantes bastaram para a aproximação do \",
             \"qui-quadrado (pelo menos 25).\"),
    pelo_qui ~
      paste0(\"Houve só \", amostra$discordantes, \" pares discordantes, menos que os 25 que a \",
             \"aproximação do qui-quadrado pede.\"),
    .default = \"O teste exato vale com qualquer número de pares discordantes.\"
  ),
  \"Os pares precisam ser independentes entre si, o que vem do delineamento: cada indivíduo\",
  \"entra uma vez só, com as suas duas medidas.\"
)

# 9. Alerta: o que pede cuidado antes de concluir.
texto_alerta <- case_when(
  !bastam & pelo_qui ~
    \"Com tão poucos pares discordantes, o p do qui-quadrado não é confiável; use teste = \\\"exato\\\".\",
  teste$p >= alfa ~
    paste0(\"Não ter evidência de diferença não mostra que as proporções sejam iguais: com \",
           amostra$n, \" pares, a diferença ainda pode estar entre \",
           com_virgula(100 * diferenca$ic_inf, 1), \" e \", com_virgula(100 * diferenca$ic_sup, 1),
           \" pontos percentuais.\"),
  .default =
    paste0(\"O teste mostra que as proporções diferem, não o motivo. No antes e depois, sem um grupo \",
           \"controle, o tempo também pode explicar a mudança. Entre dois métodos, detectar mais \",
           \"não é o mesmo que acertar mais.\")
)

# 10. Síntese: o resultado principal numa frase só.
texto_sintese <- paste0(
  \"Em \", amostra$n, \" pares, a proporção de \", nome_evento, \" foi de \",
  porcentagem(proporcoes$proporcao[1]), \" em <<ROTULO_ANTES>> e de \",
  porcentagem(proporcoes$proporcao[2]), \" em <<ROTULO_DEPOIS>>, uma diferença de \", texto_diferenca,
  \", \", if_else(ha, \"com evidência\", \"sem evidência\"), \" de que a proporção \", o_que,
  \" (\", estatistica, \").\"
)

# 11. As notas das tabelas e a legenda da figura principal.
texto_nota_teste <- paste0(
  \"χ²: qui-quadrado de McNemar, sem correção de continuidade; GL: graus de liberdade. O p vem \",
  teste$p_por, \" (α = \", com_virgula(alfa), \").\",
  case_when(alternativa == \"maior\" ~ \" Hipótese unilateral: proporção maior em <<ROTULO_DEPOIS>>.\",
            alternativa == \"menor\" ~ \" Hipótese unilateral: proporção menor em <<ROTULO_DEPOIS>>.\",
            .default = \"\"),
  \" Diferença: <<ROTULO_DEPOIS>> menos <<ROTULO_ANTES>>, em pontos percentuais (p.p.), com o \",
  \"intervalo de confiança de Bonett-Price, dos dois lados.\"
)
texto_nota_tabela <- paste0(
  \"Número de pares (% do total de pares). Nas linhas, <<ROTULO_ANTES>>; nas colunas, <<ROTULO_DEPOIS>>.\"
)
texto_legenda_figura <- paste0(
  \"Proporção de \", nome_evento, \" em <<ROTULO_ANTES>> e em <<ROTULO_DEPOIS>> (pontos), nos mesmos \",
  amostra$n, \" indivíduos, com o intervalo de confiança exato de <<NIVEL>>% (barras). Ao lado, a \",
  \"porcentagem e a contagem.\"
)

# 12. Todas as frases, numa lista com partes nomeadas.
list(
  amostra        = texto_amostra,
  teste          = texto_teste,
  proporcoes     = texto_proporcoes,
  pares          = texto_pares,
  efeito         = texto_efeito,
  pressupostos   = texto_pressupostos,
  alerta         = texto_alerta,
  poder          = \"\",
  sintese        = texto_sintese,
  nota_teste     = texto_nota_teste,
  nota_tabela    = texto_nota_tabela,
  legenda_figura = texto_legenda_figura
) |>
  lapply(as.character)"

# A tabela do teste já traz a diferença entre as duas proporções.
receitas_tabela_teste$mcnemar <- receitas_tabela_teste$proporcoes

receitas_tabela_resumo$mcnemar <- "<<NUMEROS>>

# 2. A tabela 2 × 2 dos pares, com os totais: o número de pares e a
#    porcentagem do total.
contagens <- addmargins(<<RESULTADO>>$tabela)
total     <- <<RESULTADO>>$amostra$n
celula    <- function(n) paste0(n, \" (\", com_virgula(100 * n / total, 1), \"%)\")
categorias <- rownames(<<RESULTADO>>$tabela)

tabela <- tibble(`<<ROTULO_ANTES>>` = c(categorias, \"Total\"))
for (i in 1:2) {
  tabela[[paste0(\"<<ROTULO_DEPOIS>>: \", categorias[i])]] <- celula(contagens[, i])
}
tabela$Total <- celula(contagens[, 3])

# 3. A tabela no tema escolhido.
tabela |>
  <<TEMA>> <<NOTA>>"


# Exibição no console ----------------------------------------------------------

# print.clara_proporcoes() chama esta função nos pares.
mostrar_proporcoes_pares <- function(x) {
  nomes <- x$nomes
  cat("\nProporções em pares: ", nomes$rotulo_evento, ", ", nomes$rotulo_antes, " e ",
      nomes$rotulo_depois, "\n", sep = "")
  cat(x$amostra$n, " pares, ", x$amostra$discordantes, " discordantes", sep = "")
  if (x$amostra$excluidas > 0) {
    cat("; ", x$amostra$excluidas, " de ", x$amostra$linhas,
        " linhas excluídas por falta de uma das medidas ou da contagem", sep = "")
  }
  cat("\n\n# Tabela dos pares\n")
  print(x$tabela)
  cat("\n# Teste\n")
  lado <- switch(nomes$alternativa,
                 bilateral = if (x$teste$p < 1 - nomes$confianca) "mudou" else "tenha mudado",
                 paste(if (x$teste$p < 1 - nomes$confianca) "é" else "seja", nomes$alternativa,
                       "em", nomes$rotulo_depois))
  cat(x$teste$teste, ": qui-quadrado = ", formatar_numero(x$teste$estatistica), "; GL = ",
      x$teste$gl, "; ", formatar_p(x$teste$p, no_texto = TRUE), " (", x$teste$p_por, "): ",
      if (x$teste$p < 1 - nomes$confianca) "há" else "não há", " evidência de que a proporção ",
      lado, ".\n", sep = "")
  cat("\n# Proporções (", rotulo_ic(nomes$confianca), " exato)\n", sep = "")
  print(x$proporcoes)
  cat("\n# Diferença, depois menos antes (", rotulo_ic(nomes$confianca), " de Bonett-Price)\n", sep = "")
  print(x$diferenca)
  cat("\n# Pressupostos\n")
  print(x$pressupostos)
  if (x$amostra$discordantes < 25 && nomes$teste == "qui_quadrado") {
    cat("Poucos pares discordantes: o p do qui-quadrado não é confiável; use teste = \"exato\".\n")
  }
  cat("A independência entre os pares vem do delineamento.\n")
  cat("\nPartes do resultado: $teste $tabela $pares $proporcoes $diferenca $pressupostos",
      "$amostra $dados\n")
  invisible(x)
}
