# =============================================================================
#  ClaRa: comparar médias sem grupos (teste t de uma amostra e pareado)
# =============================================================================
#
#  Duas perguntas que comparar_medias() responde sem a coluna dos grupos:
#
#  - com referencia = : a média da resposta difere de um valor de
#    referência (uma norma, um valor da literatura, a meta da produção)?
#    É o teste t de uma amostra;
#  - com antes = e depois = : a média mudou entre duas medidas do mesmo
#    indivíduo (antes e depois, ou dois métodos na mesma unidade)? É o teste
#    t pareado, sobre a diferença de cada par (depois menos antes).
#
#  Aqui ficam a conferência das colunas, as receitas das duas análises, as
#  receitas que as funções para qualquer análise usam com elas, a figura
#  principal (desenhada por grafico_medias()) e o relatório no console.
# =============================================================================


# A análise --------------------------------------------------------------------

# Os nomes das duas análises, como ficam em resultado$nomes$analise.
analises_sem_grupos <- c("teste_t_uma_amostra", "teste_t_pareado")

# Confere as escolhas do teste t de uma amostra e do pareado, antes de
# calcular. Os argumentos de outras análises (grupos, controle local,
# covariável, variâncias) não têm papel aqui: a mensagem diz o porquê.
conferir_medias_sem_grupos <- function(dados, coluna_resposta, coluna_grupos, referencia,
                                       coluna_antes, coluna_depois, outros) {
  pareado <- is.null(referencia)
  nome <- if (pareado) "No teste t pareado" else "No teste t de uma amostra"
  colunas <- if (pareado) c(coluna_antes, coluna_depois) else coluna_resposta
  existem <- all(is.element(colunas, names(dados)))
  completas <- if (!existem) 0L else sum(stats::complete.cases(dados[, colunas, drop = FALSE]))

  problema <- dplyr::case_when(
    !pareado && (!is.null(coluna_antes) || !is.null(coluna_depois)) ~
      "Escolha uma comparação: referencia = (uma amostra) ou antes = e depois = (pareado), não as duas.",
    pareado && xor(is.null(coluna_antes), is.null(coluna_depois)) ~
      "O teste t pareado precisa das duas colunas: antes = e depois =.",
    !pareado && is.null(coluna_resposta) ~
      "Com referencia =, diga também a resposta: resposta = a coluna medida.",
    pareado && !is.null(coluna_resposta) ~
      paste("No teste t pareado, as duas medidas estão em antes = e depois =: tire resposta =.",
            "Para dar nome à medida nos gráficos, use rotulo_resposta =."),
    !is.null(coluna_grupos) ~
      paste0(nome, " não há grupos: tire grupos =. Para comparar as médias de grupos, ",
             "use resposta = e grupos = sem ", if (pareado) "antes = e depois =." else "referencia =."),
    length(outros) > 0 ~
      paste0(nome, " não se usa ", paste(outros, collapse = ", "), ": ",
             if (length(outros) == 1) "esse argumento é" else "esses argumentos são",
             " da comparação entre grupos."),
    !pareado && (!is.numeric(referencia) || length(referencia) != 1 || !is.finite(referencia)) ~
      "referencia aceita um número só, como 500 ou 7.5: o valor com que a média é comparada.",
    !existem ~
      paste("Coluna não encontrada nos dados:", toString(setdiff(colunas, names(dados)))),
    any(make.names(colunas) != colunas) ~
      "Use nomes de coluna sem espaços nem símbolos, como peso_g. Renomeie com rename().",
    pareado && identical(coluna_antes, coluna_depois) ~
      "antes e depois precisam ser colunas diferentes: as duas medidas de cada indivíduo.",
    !all(vapply(colunas, function(coluna) is.numeric(dados[[coluna]]), logical(1))) ~
      if (pareado) "As duas medidas precisam ser numéricas. Confira o tipo das colunas no preparo."
      else "A resposta precisa ser numérica. Confira o tipo da coluna no preparo.",
    completas < 3 ~
      if (pareado) "O teste t pareado precisa de pelo menos 3 pares com as duas medidas."
      else "O teste t de uma amostra precisa de pelo menos 3 observações com resposta.",
    .default = "nenhum"
  )
  if (problema != "nenhum") stop(problema, call. = FALSE)
}

# Faz o teste t de uma amostra ou o pareado; comparar_medias() chama esta
# função quando recebe referencia =, ou antes = e depois =.
comparar_medias_sem_grupos <- function(dados, nome_dados, coluna_resposta, coluna_grupos,
                                       referencia, coluna_antes, coluna_depois,
                                       rotulo_resposta, rotulo_antes, rotulo_depois,
                                       confianca, alternativa, outros, mostrar_codigo) {

  conferir_medias_sem_grupos(dados, coluna_resposta, coluna_grupos, referencia,
                             coluna_antes, coluna_depois, outros)
  pareado <- is.null(referencia)
  if (!pareado && (!is.null(rotulo_antes) || !is.null(rotulo_depois))) {
    stop("rotulo_antes e rotulo_depois são do teste t pareado: com referencia =, use só rotulo_resposta.",
         call. = FALSE)
  }
  conferir_rotulo(rotulo_antes, "rotulo_antes")
  conferir_rotulo(rotulo_depois, "rotulo_depois")

  # Uma amostra ou pares: a hipótese unilateral existe nos dois.
  alternativa <- escolher_alternativa(alternativa, 2L, dois = "teste t", varios = "")
  analise <- if (pareado) "teste_t_pareado" else "teste_t_uma_amostra"

  # Trocamos os marcadores da receita escolhida pelos nomes desta análise.
  receita <- preencher_receita(receitas_medias[[analise]], list(
    DADOS       = nome_dados,
    RESPOSTA    = coluna_resposta,
    ANTES       = coluna_antes,
    DEPOIS      = coluna_depois,
    REFERENCIA  = if (!pareado) format(referencia, digits = 15),
    CONFIANCA   = confianca,
    ALFA        = 1 - confianca,
    QUANTIL     = 1 - (1 - confianca) / 2,
    ALTERNATIVE = alternativas_r[[alternativa]]
  ))

  # Rodamos a receita, mostrando o código antes, se o aluno pediu.
  resultado <- executar_receita(
    receita        = receita,
    objetos        = rlang::set_names(list(dados), nome_dados),
    pacotes        = pacotes_medias[[analise]],
    mostrar_codigo = mostrar_codigo
  )

  # Anotamos no resultado o que foi analisado; as outras funções vão precisar.
  resultado$nomes <- list(
    dados           = nome_dados,
    resposta        = coluna_resposta,
    rotulo_resposta = ou_entao(rotulo_resposta, if (pareado) "Valor medido" else coluna_resposta),
    rotulo_resposta_informado = !is.null(rotulo_resposta),
    confianca       = confianca,
    analise         = analise,
    alternativa     = alternativa,
    referencia      = referencia,
    antes           = coluna_antes,
    depois          = coluna_depois,
    rotulo_antes    = if (pareado) ou_entao(rotulo_antes, coluna_antes),
    rotulo_depois   = if (pareado) ou_entao(rotulo_depois, coluna_depois)
  )

  structure(resultado, class = "clara_medias")
}


# As receitas da análise -------------------------------------------------------

# Uma amostra: resumo, teste t contra a referência e normalidade da resposta.
receitas_medias$teste_t_uma_amostra <- "
# 1. As observações da análise: só as linhas com resposta.
dados_analise <- <<DADOS>> |>
  filter(!is.na(<<RESPOSTA>>))

# Quantas observações havia, quantas entraram e quantas ficaram de fora.
amostra <- tibble(
  total     = nrow(<<DADOS>>),
  usadas    = nrow(dados_analise),
  excluidas = total - usadas
)

# 2. Resumo da amostra: tamanho, centro e dispersão da resposta.
resumo <- dados_analise |>
  summarise(
    n      = n(),
    media  = mean(<<RESPOSTA>>),
    dp     = sd(<<RESPOSTA>>),
    ep     = dp / sqrt(n),
    ic_inf = media - qt(<<QUANTIL>>, df = n - 1) * ep,
    ic_sup = media + qt(<<QUANTIL>>, df = n - 1) * ep
  )

# 3. Teste t de uma amostra: a média de <<RESPOSTA>> contra a referência,
#    <<REFERENCIA>>. A diferença é a média menos a referência.
#    alternative: \"two.sided\" (a média difere da referência), \"greater\"
#    (é maior) ou \"less\" (é menor). No unilateral, o IC é aberto de um
#    lado (-Inf ou Inf).
teste_t <- t.test(dados_analise$<<RESPOSTA>>,
                  mu          = <<REFERENCIA>>,
                  alternative = \"<<ALTERNATIVE>>\",
                  conf.level  = <<CONFIANCA>>)

teste <- teste_t |>
  tidy() |>
  transmute(
    referencia = <<REFERENCIA>>,
    media      = estimate,
    diferenca  = estimate - referencia,
    ic_inf     = conf.low - referencia,
    ic_sup     = conf.high - referencia,
    t          = statistic,
    gl         = parameter,
    p          = p.value
  )

# 4. Pressuposto: normalidade da resposta.
pressupostos <- shapiro.test(dados_analise$<<RESPOSTA>>) |>
  tidy() |>
  transmute(
    pressuposto = \"Normalidade da resposta\",
    teste       = \"Shapiro-Wilk\",
    estatistica = statistic,
    p           = p.value
  ) |>
  mutate(leitura = case_when(
    p >= <<ALFA>> ~ \"sem evidência contra o pressuposto\",
    p <  <<ALFA>> ~ \"pressuposto rejeitado: interpretar com cautela\"
  ))

# 5. Tudo junto, numa lista com partes nomeadas.
list(
  resumo       = resumo,
  teste        = teste,
  pressupostos = pressupostos,
  amostra      = amostra,
  dados        = dados_analise
)"

# Pareado: a diferença de cada par, resumo das duas medidas e da diferença,
# teste t pareado e normalidade das diferenças.
receitas_medias$teste_t_pareado <- "
# 1. Os pares da análise: só as linhas com as duas medidas. A diferença de
#    cada par é <<DEPOIS>> menos <<ANTES>>.
dados_analise <- <<DADOS>> |>
  filter(!is.na(<<ANTES>>), !is.na(<<DEPOIS>>)) |>
  mutate(diferenca = <<DEPOIS>> - <<ANTES>>)

# Quantas linhas havia, quantos pares entraram e quantas ficaram de fora.
amostra <- tibble(
  total     = nrow(<<DADOS>>),
  usadas    = nrow(dados_analise),
  excluidas = total - usadas
)

# 2. Resumo das duas medidas e da diferença: tamanho, centro e dispersão.
#    pivot_longer() põe as três colunas uma embaixo da outra, para resumir
#    cada uma do mesmo jeito.
resumo <- dados_analise |>
  pivot_longer(c(<<ANTES>>, <<DEPOIS>>, diferenca),
               names_to = \"medida\", values_to = \"valor\") |>
  mutate(medida = factor(medida, levels = c(\"<<ANTES>>\", \"<<DEPOIS>>\", \"diferenca\"))) |>
  group_by(medida) |>
  summarise(
    n      = n(),
    media  = mean(valor),
    dp     = sd(valor),
    ep     = dp / sqrt(n),
    ic_inf = media - qt(<<QUANTIL>>, df = n - 1) * ep,
    ic_sup = media + qt(<<QUANTIL>>, df = n - 1) * ep
  )

# 3. Teste t pareado: a média das diferenças contra zero. A ordem
#    (<<DEPOIS>> primeiro) faz a diferença ser <<DEPOIS>> menos <<ANTES>>.
#    alternative: \"two.sided\" (as médias diferem), \"greater\" (a de
#    <<DEPOIS>> é maior) ou \"less\" (é menor). No unilateral, o IC é aberto
#    de um lado (-Inf ou Inf).
teste_t <- t.test(dados_analise$<<DEPOIS>>,
                  dados_analise$<<ANTES>>,
                  paired      = TRUE,
                  alternative = \"<<ALTERNATIVE>>\",
                  conf.level  = <<CONFIANCA>>)

teste <- teste_t |>
  tidy() |>
  transmute(
    comparacao = \"<<DEPOIS>> - <<ANTES>>\",
    diferenca  = estimate,
    ic_inf     = conf.low,
    ic_sup     = conf.high,
    t          = statistic,
    gl         = parameter,
    p          = p.value
  )

# 4. Pressuposto: normalidade das diferenças. O teste pareado não supõe
#    nada sobre as duas medidas, só sobre a diferença de cada par.
pressupostos <- shapiro.test(dados_analise$diferenca) |>
  tidy() |>
  transmute(
    pressuposto = \"Normalidade das diferenças\",
    teste       = \"Shapiro-Wilk\",
    estatistica = statistic,
    p           = p.value
  ) |>
  mutate(leitura = case_when(
    p >= <<ALFA>> ~ \"sem evidência contra o pressuposto\",
    p <  <<ALFA>> ~ \"pressuposto rejeitado: interpretar com cautela\"
  ))

# 5. Tudo junto, numa lista com partes nomeadas.
list(
  resumo       = resumo,
  teste        = teste,
  pressupostos = pressupostos,
  amostra      = amostra,
  dados        = dados_analise
)"

pacotes_medias$teste_t_uma_amostra <- c("dplyr", "broom")
pacotes_medias$teste_t_pareado     <- c("dplyr", "tidyr", "broom")


# As receitas para qualquer análise --------------------------------------------

# Os marcadores que as funções para qualquer análise passam às receitas do
# teste t de uma amostra, do pareado e do Wilcoxon pareado; vazio para as
# outras análises.
marcadores_medias_sem_grupos <- function(resultado) {
  if (!is.element(ou_entao(resultado$nomes$analise, ""),
                  c(analises_sem_grupos, "wilcoxon_pareado"))) return(list())
  list(
    ROTULO_RESPOSTA = resultado$nomes$rotulo_resposta,
    REFERENCIA    = if (!is.null(resultado$nomes$referencia))
                      format(resultado$nomes$referencia, digits = 15),
    TEXTO_REFERENCIA = if (!is.null(resultado$nomes$referencia))
                      format(resultado$nomes$referencia, digits = 15, decimal.mark = ","),
    ANTES         = resultado$nomes$antes,
    DEPOIS        = resultado$nomes$depois,
    # No pareado, a frase do teste e a legenda citam a medida só quando o
    # aluno lhe deu um rótulo (sem ele, ela se chama "Valor medido").
    ABERTURA      = if (isTRUE(resultado$nomes$rotulo_resposta_informado))
                      paste0("Em ", resultado$nomes$rotulo_resposta, ",") else "",
    DE_RESPOSTA   = if (isTRUE(resultado$nomes$rotulo_resposta_informado))
                      paste("de", resultado$nomes$rotulo_resposta) else "",
    ROTULO_ANTES  = resultado$nomes$rotulo_antes,
    ROTULO_DEPOIS = resultado$nomes$rotulo_depois
  )
}

# Tamanho de efeito da amostra: a distância entre a média e a referência,
# em desvios padrão.
receitas_efeito$teste_t_uma_amostra <- "
# Tamanho de efeito do teste t de uma amostra, com intervalo de confiança:
# a distância entre a média e a referência, em desvios padrão. O g de
# Hedges corrige o viés das amostras pequenas.
d <- cohens_d(<<RESULTADO>>$dados$<<RESPOSTA>>, mu = <<REFERENCIA>>, ci = <<CONFIANCA>>)
g <- hedges_g(<<RESULTADO>>$dados$<<RESPOSTA>>, mu = <<REFERENCIA>>, ci = <<CONFIANCA>>)

tibble(
  medida = c(\"d de Cohen\", \"g de Hedges\"),
  valor  = c(d$Cohens_d, g$Hedges_g),
  ic_inf = c(d$CI_low, g$CI_low),
  ic_sup = c(d$CI_high, g$CI_high)
) |>
  mutate(leitura = case_when(
    abs(valor) < 0.2 ~ \"muito pequeno\",
    abs(valor) < 0.5 ~ \"pequeno\",
    abs(valor) < 0.8 ~ \"médio\",
    .default         = \"grande\"
  ))"

# Tamanho de efeito dos pares: o dz, a média das diferenças em desvios
# padrão das diferenças.
receitas_efeito$teste_t_pareado <- "
# Tamanho de efeito do teste t pareado, com intervalo de confiança: o dz, a
# média das diferenças dividida pelo desvio padrão delas. adjust = TRUE
# corrige o viés das amostras pequenas (o gz, como o g de Hedges).
d <- repeated_measures_d(<<RESULTADO>>$dados$<<DEPOIS>>, <<RESULTADO>>$dados$<<ANTES>>,
                         method = \"z\", adjust = FALSE, ci = <<CONFIANCA>>)
g <- repeated_measures_d(<<RESULTADO>>$dados$<<DEPOIS>>, <<RESULTADO>>$dados$<<ANTES>>,
                         method = \"z\", adjust = TRUE, ci = <<CONFIANCA>>)

tibble(
  medida = c(\"dz de Cohen\", \"gz de Hedges\"),
  valor  = c(d$d_z, g$d_z),
  ic_inf = c(d$CI_low, g$CI_low),
  ic_sup = c(d$CI_high, g$CI_high)
) |>
  mutate(leitura = case_when(
    abs(valor) < 0.2 ~ \"muito pequeno\",
    abs(valor) < 0.5 ~ \"pequeno\",
    abs(valor) < 0.8 ~ \"médio\",
    .default         = \"grande\"
  ))"

# Os passos das frases que as duas análises escrevem do mesmo jeito: os
# números com vírgula, o tamanho de efeito e os pressupostos.
trechos_textos_sem_grupos <- list()

trechos_textos_sem_grupos$numeros <- "
# 1. Números com vírgula decimal, e o p como se escreve em texto científico.
com_virgula <- function(x, casas = 2) {
  formatC(x, format = \"f\", digits = casas, decimal.mark = \",\")
}
texto_p <- function(p) {
  case_when(p < 0.001 ~ \"*p* < 0,001\",
            .default  = paste(\"*p* =\", com_virgula(p, 3)))
}"

trechos_textos_sem_grupos$classe_e_pressupostos <- "
classe <- case_when(
  abs(d) < 0.2 ~ \"muito pequeno\",
  abs(d) < 0.5 ~ \"pequeno\",
  abs(d) < 0.8 ~ \"médio\",
  .default     = \"grande\"
)

# 6. Pressuposto: o que o teste mostrou, sem transformar p alto em prova.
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

#    O IC da diferença; no unilateral, aberto de um lado.
texto_ic <- case_when(
  alternativa == \"maior\" ~ paste0(\"IC <<NIVEL>>% unilateral de \",
                                    com_virgula(teste$ic_inf), \" a +∞\"),
  alternativa == \"menor\" ~ paste0(\"IC <<NIVEL>>% unilateral de -∞ a \",
                                    com_virgula(teste$ic_sup)),
  .default = paste0(\"IC <<NIVEL>>% de \", com_virgula(teste$ic_inf), \" a \",
                    com_virgula(teste$ic_sup))
)

#    A haste da figura, para a legenda: a mesma de grafico_medias().
haste <- \"<<HASTE>>\"
texto_haste <- case_when(
  haste == \"ic\" ~ \"<<O_IC>>\",
  haste == \"ep\" ~ \"<<O_EP>>\",
  .default      = \"<<O_DP>>\"
)"

# Uma amostra: amostra, t com a diferença e o IC, d e g, pressuposto,
# alerta, poder e síntese.
receitas_textos$teste_t_uma_amostra <- paste0(trechos_textos_sem_grupos$numeros, "

# 2. As peças do resultado que as frases usam.
alfa         <- <<ALFA>>
amostra      <- <<RESULTADO>>$amostra
resumo       <- <<RESULTADO>>$resumo
teste        <- <<RESULTADO>>$teste
pressupostos <- <<RESULTADO>>$pressupostos
alternativa  <- \"<<ALTERNATIVA>>\"
referencia   <- \"<<TEXTO_REFERENCIA>>\"

# 3. A amostra: quantas observações entraram e quantas ficaram de fora.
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

# 4. O teste numa frase: a média, a referência e o IC da diferença.
#    alternativa: \"bilateral\", \"maior\" (a média é maior que a
#    referência) ou \"menor\".
evidencia <- case_when(
  alternativa == \"bilateral\" & teste$p <  alfa ~
    paste0(\"houve evidência de que a média difere do valor de referência, igual a \", referencia),
  alternativa == \"bilateral\" & teste$p >= alfa ~
    paste0(\"não houve evidência de que a média difira do valor de referência, igual a \", referencia),
  teste$p <  alfa ~
    paste0(\"houve evidência de que a média é \", alternativa, \" que o valor de referência, \",
           \"igual a \", referencia),
  .default =
    paste0(\"não houve evidência de que a média seja \", alternativa, \" que o valor de \",
           \"referência, igual a \", referencia)
)
nome_teste <- if_else(alternativa == \"bilateral\", \"teste t de uma amostra\",
                      \"teste t de uma amostra unilateral\")
d <- cohens_d(<<RESULTADO>>$dados$<<RESPOSTA>>, mu = <<REFERENCIA>>)$Cohens_d
g <- hedges_g(<<RESULTADO>>$dados$<<RESPOSTA>>, mu = <<REFERENCIA>>)$Hedges_g
", trechos_textos_sem_grupos$classe_e_pressupostos, "

texto_teste <- str_glue(
  \"Em <<ROTULO_RESPOSTA>>, {evidencia}, pelo {nome_teste} \",
  \"(t({com_virgula(teste$gl, 0)}) = {com_virgula(teste$t)}; {texto_p(teste$p)}). \",
  \"A média foi {com_virgula(teste$media)}, e a média menos a referência, \",
  \"{com_virgula(teste$diferenca)}, com {texto_ic}.\"
)

# 5. Tamanho de efeito, com a leitura de Cohen: a distância entre a média e
#    a referência, em desvios padrão.
texto_efeito <- str_glue(
  \"O tamanho de efeito foi {classe} pela convenção de Cohen \",
  \"(d = {com_virgula(d)}; g = {com_virgula(g)}), \",
  \"uma referência estatística, não biológica.\"
)

# 7. Alerta: o que pede cuidado antes de concluir. Com 30 ou mais
#    observações, o teste t é pouco sensível a desvios moderados da
#    normalidade.
texto_alerta <- case_when(
  pressupostos$p < alfa & resumo$n >= 30 ~
    paste0(\"A resposta se afastou da normalidade, mas com 30 ou mais observações o \",
           \"teste t é pouco sensível a esse desvio. Confira no gráfico Q-Q se não há \",
           \"assimetria forte ou valores extremos.\"),
  pressupostos$p < alfa ~
    paste0(\"A resposta se afastou da normalidade. Avalie o tamanho do desvio no gráfico \",
           \"Q-Q e, se for preciso, uma alternativa como o teste de Wilcoxon de uma amostra.\"),
  .default =
    \"O teste formal não detectou desvio da normalidade, mas o gráfico Q-Q e o delineamento continuam necessários.\"
)

# 8. Poder do teste: só entra no texto quando muda a leitura, isto é, sem
#    evidência e com poder abaixo de 80%.
poder <- pwr.t.test(
  n           = resumo$n,
  d           = if_else(alternativa == \"bilateral\", abs(d), d),
  sig.level   = alfa,
  type        = \"one.sample\",
  alternative = \"<<ALTERNATIVE>>\"
)$power
contrario <- (alternativa == \"maior\" & teste$diferenca < 0) |
             (alternativa == \"menor\" & teste$diferenca > 0)
texto_poder <- case_when(
  contrario ~
    paste0(\"A diferença observada foi no sentido contrário ao da hipótese: a média foi \",
           if_else(teste$diferenca < 0, \"menor\", \"maior\"), \" que o valor de referência.\"),
  teste$p >= alfa & poder < 0.80 ~
    paste0(\"A ausência de evidência não deve ser lida como ausência de efeito: \",
           \"para o tamanho de efeito observado, o poder do teste foi de apenas \",
           com_virgula(100 * poder, 0), \"%. Uma amostra maior daria mais segurança à conclusão.\"),
  .default = \"\"
)

# 9. Síntese: o resultado principal numa frase só.
texto_sintese <- str_glue(
  \"Na amostra de {amostra$usadas} observações, {evidencia} \",
  \"(t({com_virgula(teste$gl, 0)}) = {com_virgula(teste$t)}; {texto_p(teste$p)}; \",
  \"d = {com_virgula(d)}). A interpretação deve considerar o pressuposto e o delineamento.\"
)

# 10. A nota da tabela da amostra e a legenda da figura principal.
texto_nota_tabela <- str_glue(
  \"DP: desvio padrão; IC: intervalo de confiança de <<NIVEL>>% da média. \",
  \"A média foi comparada com o valor de referência ({referencia}) pelo {nome_teste} \",
  \"(α = {com_virgula(alfa)}).\"
)
texto_legenda_figura <- str_glue(
  \"Cada ponto é uma observação de <<ROTULO_RESPOSTA>>; o losango marca a média, e a \",
  \"barra de erro, {texto_haste}. A linha tracejada marca o valor de referência \",
  \"({referencia}).\"
)

# 11. Todas as frases, numa lista com partes nomeadas.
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
  lapply(as.character)")

# Na amostra, a haste da legenda é de uma média só.
receitas_textos$teste_t_uma_amostra <- preencher_receita(receitas_textos$teste_t_uma_amostra, list(
  O_IC = "o intervalo de confiança de <<NIVEL>>% da média",
  O_EP = "o erro padrão da média",
  O_DP = "o desvio padrão"
))

# Pareado: pares, t com a média das diferenças e o IC, dz e gz,
# pressuposto, alerta, poder e síntese.
receitas_textos$teste_t_pareado <- paste0(trechos_textos_sem_grupos$numeros, "

# 2. As peças do resultado que as frases usam.
alfa         <- <<ALFA>>
amostra      <- <<RESULTADO>>$amostra
resumo       <- <<RESULTADO>>$resumo
teste        <- <<RESULTADO>>$teste
pressupostos <- <<RESULTADO>>$pressupostos
alternativa  <- \"<<ALTERNATIVA>>\"

# 3. A amostra: quantos pares entraram e quantas linhas ficaram de fora.
texto_amostra <- case_when(
  amostra$excluidas == 0 ~
    paste0(\"O conjunto final de dados reuniu \", amostra$usadas, \" pares de medidas \",
           \"(<<ROTULO_ANTES>> e <<ROTULO_DEPOIS>>).\"),
  amostra$excluidas == 1 ~
    paste0(\"De \", amostra$total, \" linhas, 1 foi excluída por não ter as duas medidas; \",
           \"o conjunto final reuniu \", amostra$usadas, \" pares.\"),
  .default =
    paste0(\"De \", amostra$total, \" linhas, \", amostra$excluidas, \" foram excluídas por \",
           \"não terem as duas medidas; o conjunto final reuniu \", amostra$usadas, \" pares.\")
)

# 4. O teste numa frase: a média das diferenças e o seu IC.
#    alternativa: \"bilateral\", \"maior\" (a média de <<ROTULO_DEPOIS>> é
#    maior que a de <<ROTULO_ANTES>>) ou \"menor\".
evidencia <- case_when(
  alternativa == \"bilateral\" & teste$p <  alfa ~
    \"houve evidência de diferença entre <<ROTULO_ANTES>> e <<ROTULO_DEPOIS>>\",
  alternativa == \"bilateral\" & teste$p >= alfa ~
    \"não houve evidência de diferença entre <<ROTULO_ANTES>> e <<ROTULO_DEPOIS>>\",
  teste$p <  alfa ~
    paste0(\"houve evidência de que a média de <<ROTULO_DEPOIS>> é \", alternativa,
           \" que a de <<ROTULO_ANTES>>\"),
  .default =
    paste0(\"não houve evidência de que a média de <<ROTULO_DEPOIS>> seja \", alternativa,
           \" que a de <<ROTULO_ANTES>>\")
)
nome_teste <- if_else(alternativa == \"bilateral\", \"teste t pareado\",
                      \"teste t pareado unilateral\")
d <- repeated_measures_d(<<RESULTADO>>$dados$<<DEPOIS>>, <<RESULTADO>>$dados$<<ANTES>>,
                         method = \"z\", adjust = FALSE)$d_z
g <- repeated_measures_d(<<RESULTADO>>$dados$<<DEPOIS>>, <<RESULTADO>>$dados$<<ANTES>>,
                         method = \"z\", adjust = TRUE)$d_z
", trechos_textos_sem_grupos$classe_e_pressupostos, "

# A abertura cita a medida só quando ela ganhou um rótulo; a primeira
# letra da frase vai em maiúscula.
abertura <- trimws(paste(\"<<ABERTURA>>\", evidencia))
abertura <- paste0(toupper(substr(abertura, 1, 1)), substring(abertura, 2))
texto_teste <- str_glue(
  \"{abertura}, pelo {nome_teste} \",
  \"(t({com_virgula(teste$gl, 0)}) = {com_virgula(teste$t)}; {texto_p(teste$p)}). \",
  \"A média das diferenças (<<ROTULO_DEPOIS>> menos <<ROTULO_ANTES>>, em cada par) foi \",
  \"{com_virgula(teste$diferenca)}, com {texto_ic}.\"
)

# 5. Tamanho de efeito, com a leitura de Cohen: a média das diferenças, em
#    desvios padrão das diferenças.
texto_efeito <- str_glue(
  \"O tamanho de efeito foi {classe} pela convenção de Cohen \",
  \"(dz = {com_virgula(d)}; gz = {com_virgula(g)}), \",
  \"uma referência estatística, não biológica.\"
)

# 7. Alerta: o que pede cuidado antes de concluir. Com 30 ou mais pares, o
#    teste t é pouco sensível a desvios moderados da normalidade.
texto_alerta <- case_when(
  pressupostos$p < alfa & amostra$usadas >= 30 ~
    paste0(\"As diferenças se afastaram da normalidade, mas com 30 ou mais pares o \",
           \"teste t é pouco sensível a esse desvio. Confira no gráfico Q-Q se não há \",
           \"assimetria forte ou valores extremos.\"),
  pressupostos$p < alfa ~
    paste0(\"As diferenças se afastaram da normalidade. Avalie o tamanho do desvio no \",
           \"gráfico Q-Q e, se for preciso, uma alternativa como o teste de Wilcoxon pareado.\"),
  .default =
    \"O teste formal não detectou desvio da normalidade das diferenças, mas o gráfico Q-Q e o delineamento continuam necessários.\"
)

# 8. Poder do teste: só entra no texto quando muda a leitura, isto é, sem
#    evidência e com poder abaixo de 80%.
poder <- pwr.t.test(
  n           = amostra$usadas,
  d           = if_else(alternativa == \"bilateral\", abs(d), d),
  sig.level   = alfa,
  type        = \"paired\",
  alternative = \"<<ALTERNATIVE>>\"
)$power
contrario <- (alternativa == \"maior\" & teste$diferenca < 0) |
             (alternativa == \"menor\" & teste$diferenca > 0)
texto_poder <- case_when(
  contrario ~
    paste0(\"A diferença observada foi no sentido contrário ao da hipótese: a média de \",
           \"<<ROTULO_DEPOIS>> foi \", if_else(teste$diferenca < 0, \"menor\", \"maior\"),
           \" que a de <<ROTULO_ANTES>>.\"),
  teste$p >= alfa & poder < 0.80 ~
    paste0(\"A ausência de evidência não deve ser lida como ausência de efeito: \",
           \"para o tamanho de efeito observado, o poder do teste foi de apenas \",
           com_virgula(100 * poder, 0), \"%. Mais pares dariam mais segurança à conclusão.\"),
  .default = \"\"
)

# 9. Síntese: o resultado principal numa frase só.
texto_sintese <- str_glue(
  \"Nos {amostra$usadas} pares de medidas, {evidencia} \",
  \"(t({com_virgula(teste$gl, 0)}) = {com_virgula(teste$t)}; {texto_p(teste$p)}; \",
  \"dz = {com_virgula(d)}). A interpretação deve considerar o pressuposto e o delineamento.\"
)

# 10. A nota da tabela e a legenda da figura principal.
texto_nota_tabela <- str_glue(
  \"DP: desvio padrão; IC: intervalo de confiança de <<NIVEL>>% da média. A diferença \",
  \"é <<ROTULO_DEPOIS>> menos <<ROTULO_ANTES>>, calculada em cada par; o {nome_teste} \",
  \"compara a média das diferenças com zero (α = {com_virgula(alfa)}).\"
)
observacao <- trimws(paste(\"observação\", \"<<DE_RESPOSTA>>\"))
texto_legenda_figura <- str_glue(
  \"Cada ponto é uma {observacao}, em <<ROTULO_ANTES>> e em \",
  \"<<ROTULO_DEPOIS>>; as linhas ligam as duas medidas de cada indivíduo, os losangos \",
  \"marcam as médias, e as barras de erro, {texto_haste}.\"
)

# 11. Todas as frases, numa lista com partes nomeadas.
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
  lapply(as.character)")

# Nos pares, a haste da legenda é das duas médias.
receitas_textos$teste_t_pareado <- preencher_receita(receitas_textos$teste_t_pareado, list(
  O_IC = "os intervalos de confiança de <<NIVEL>>% das médias",
  O_EP = "os erros padrão das médias",
  O_DP = "os desvios padrão"
))

# O pressuposto das duas análises é a normalidade: das observações, numa
# amostra; das diferenças, nos pares. O gráfico é o Q-Q delas.
receitas_qq$teste_t_uma_amostra <- "
# Q-Q: as observações contra os quantis da distribuição normal.
ggplot(<<RESULTADO>>$dados, aes(sample = <<RESPOSTA>>)) +
  stat_qq(size = 2.2, alpha = 0.7, colour = \"#2E7D8F\") +
  stat_qq_line(colour = \"#E76F51\") +
  labs(
    title = paste(\"Pontos perto da reta: observações compatíveis com a normal.\",
                  \"Caudas que se afastam indicam assimetria ou valores extremos.\",
                  sep = \"\\n\"),
    x     = \"Quantis teóricos\",
    y     = \"Observações\"
  ) +
  theme_classic(base_size = 12) +
  theme(plot.title = element_text(size = 10, colour = \"grey30\"),
        plot.title.position = \"plot\")"

receitas_qq$teste_t_pareado <- "
# Q-Q: a diferença de cada par contra os quantis da distribuição normal.
ggplot(<<RESULTADO>>$dados, aes(sample = diferenca)) +
  stat_qq(size = 2.2, alpha = 0.7, colour = \"#2E7D8F\") +
  stat_qq_line(colour = \"#E76F51\") +
  labs(
    title = paste(\"Pontos perto da reta: diferenças compatíveis com a normal.\",
                  \"Caudas que se afastam indicam assimetria ou valores extremos.\",
                  sep = \"\\n\"),
    x     = \"Quantis teóricos\",
    y     = \"Diferença em cada par (depois menos antes)\"
  ) +
  theme_classic(base_size = 12) +
  theme(plot.title = element_text(size = 10, colour = \"grey30\"),
        plot.title.position = \"plot\")"

# As receitas de exibir_teste(): a diferença e o seu intervalo, como no
# teste t de duas amostras.
receitas_tabela_teste$teste_t_uma_amostra <- "<<NUMEROS>>

# 2. A tabela do teste t de uma amostra: a média, a referência e a
#    diferença entre elas, com o seu intervalo.
tabela <- <<RESULTADO>>$teste |>
  transmute(Média         = com_virgula(media),
            Referência    = com_virgula(referencia),
            Diferença     = com_virgula(diferenca),
            `<<ROTULO_IC>>` = paste(com_virgula(ic_inf), \"a\", com_virgula(ic_sup)),
            t             = com_virgula(t),
            GL            = com_virgula(gl, 0),
            p             = texto_p(p))

# 3. A tabela no tema escolhido.
tabela |>
  <<TEMA>> <<NOTA>>"

receitas_tabela_teste$teste_t_pareado <- "<<NUMEROS>>

# 2. A tabela do teste t pareado: a média das diferenças e o seu intervalo.
tabela <- <<RESULTADO>>$teste |>
  transmute(Comparação    = \"<<ROTULO_DEPOIS>> − <<ROTULO_ANTES>>\",
            `Diferença média` = com_virgula(diferenca),
            `<<ROTULO_IC>>` = paste(com_virgula(ic_inf), \"a\", com_virgula(ic_sup)),
            t             = com_virgula(t),
            GL            = com_virgula(gl, 0),
            p             = texto_p(p))

# 3. A tabela no tema escolhido.
tabela |>
  <<TEMA>> <<NOTA>>"

# As receitas de exibir_resumo(): sem grupos, sem letras.
receitas_tabela_resumo$teste_t_uma_amostra <- "<<NUMEROS>>

# 2. Uma linha: n, média ± desvio padrão e o intervalo de confiança da média.
tabela <- <<RESULTADO>>$resumo |>
  transmute(Variável     = \"<<ROTULO_RESPOSTA>>\",
            n,
            `Média ± DP` = paste(com_virgula(media, <<CASAS>>), \"±\", com_virgula(dp, <<CASAS>>)),
            `<<ROTULO_IC>>` = paste(com_virgula(ic_inf, <<CASAS>>), \"a\", com_virgula(ic_sup, <<CASAS>>)))

# 3. A tabela no tema escolhido.
tabela |>
  <<TEMA>> <<NOTA>>"

receitas_tabela_resumo$teste_t_pareado <- "<<NUMEROS>>

# 2. Uma linha para cada medida e uma para a diferença de cada par: n,
#    média ± desvio padrão e o intervalo de confiança da média.
tabela <- <<RESULTADO>>$resumo |>
  transmute(Medida       = c(\"<<ROTULO_ANTES>>\", \"<<ROTULO_DEPOIS>>\",
                             \"Diferença (<<ROTULO_DEPOIS>> − <<ROTULO_ANTES>>)\"),
            n,
            `Média ± DP` = paste(com_virgula(media, <<CASAS>>), \"±\", com_virgula(dp, <<CASAS>>)),
            `<<ROTULO_IC>>` = paste(com_virgula(ic_inf, <<CASAS>>), \"a\", com_virgula(ic_sup, <<CASAS>>)))

# 3. A tabela no tema escolhido.
tabela |>
  <<TEMA>> <<NOTA>>"


# A figura principal -----------------------------------------------------------
#
# grafico_medias() desenha também estas duas análises. Na amostra: os
# pontos, a média com a haste e a linha tracejada da referência. Nos pares:
# as duas medidas lado a lado, com uma linha ligando as de cada indivíduo.
# Não há letras: não há grupos para comparar.

grafico_medias_sem_grupos <- function(resultado, nome_resultado, rotulo_resposta, titulo,
                                      explicacao, haste, mostrar_barras, largura_barras,
                                      mostrar_pontos, mostrar_media_dp, casas, vetor_cores,
                                      tamanho_texto, fonte, mostrar_codigo) {
  pareado <- identical(resultado$nomes$analise, "teste_t_pareado")

  # Os limites da haste e o nome dela na explicação.
  limites <- list(
    ic = c("ic_inf",     "ic_sup",     paste0("IC ", resultado$nomes$confianca * 100, "% da média")),
    ep = c("media - ep", "media + ep", "média ± EP"),
    dp = c("media - dp", "media + dp", "média ± DP")
  )[[haste]]

  # A explicação do topo cita só as partes que aparecem na figura.
  # Nos pares, a linha dos pontos é longa e fica sozinha; na amostra, a
  # referência ganha a sua linha.
  linha_pontos <- c(if (mostrar_pontos && pareado) "Pontos: observações, ligadas por indivíduo.")
  partes <- c(if (mostrar_pontos && !pareado) "pontos: observações",
              "losango: média",
              if (mostrar_media_dp) "rótulo: média ± DP",
              paste("hastes:", limites[3]))
  linha_partes <- paste0(paste(partes, collapse = "; "), ".")
  linha_partes <- paste0(toupper(substr(linha_partes, 1, 1)), substring(linha_partes, 2))
  texto_explicacao <- paste(c(linha_pontos, linha_partes,
                              if (!pareado) "Linha tracejada: o valor de referência."),
                            collapse = "\\n")

  t <- trechos_grafico_sem_grupos
  preparo <- c(
    paste0("# As cores da figura.\ncores <- ", escrever_vetor(vetor_cores)),
    if (pareado) c(if (mostrar_pontos) t$pontos_pares, t$medias_pares)
    else c(t$coluna_amostra, if (mostrar_pontos) t$pontos_amostra, t$medias_amostra,
           t$referencia),
    if (mostrar_media_dp) trechos_grafico_medias$media_dp
  )

  linhas_labs <- c(
    if (!is.null(titulo)) "    title    = \"<<TITULO>>\",",
    if (explicacao) "    subtitle = \"<<EXPLICACAO>>\",",
    "    x        = NULL,",
    "    y        = \"<<ROTULO_RESPOSTA>>\""
  )

  camadas <- if (pareado) c(
    t$base_pares,
    if (mostrar_barras) t$barras_pares,
    if (mostrar_pontos) c(t$linhas_pares, t$pontos_pares_camada),
    trechos_grafico_medias$haste,
    trechos_grafico_medias$media,
    if (mostrar_media_dp) t$rotulo_pares,
    if (mostrar_pontos) trechos_grafico_medias$escala_cor,
    if (mostrar_barras) trechos_grafico_medias$escala_preenchimento,
    t$escala_x_pares
  ) else c(
    t$base_amostra,
    if (mostrar_barras) t$barras_amostra,
    if (mostrar_pontos) t$pontos_amostra_camada,
    t$linha_referencia,
    trechos_grafico_medias$haste,
    trechos_grafico_medias$media,
    if (mostrar_media_dp) t$rotulo_amostra,
    trechos_grafico_medias$escala_x
  )
  camadas <- c(camadas,
               trechos_grafico_medias$escala_y,
               paste(c("  labs(", linhas_labs, "  )"), collapse = "\n"),
               trechos_grafico_medias$tema)
  receita <- paste(c(trimws(preparo),
                     paste0("# A figura, camada por camada.\n",
                            paste(camadas, collapse = " +\n"))),
                   collapse = "\n\n")

  receita <- preencher_receita(receita, c(list(
    RESULTADO          = nome_resultado,
    RESPOSTA           = resultado$nomes$resposta,
    ROTULO_RESPOSTA    = rotulo_resposta,
    TITULO             = ou_entao(titulo, ""),
    EXPLICACAO         = texto_explicacao,
    NOME_HASTE         = limites[3],
    HASTE_INF          = limites[1],
    HASTE_SUP          = limites[2],
    CASAS              = casas,
    LARGURA            = largura_barras,
    TAMANHO            = tamanho_texto,
    FAMILIA_TEXTO      = dplyr::case_when(fonte == "serif" ~ ", family = \"serif\"",
                                          .default         = ""),
    FAMILIA_TEMA       = dplyr::case_when(fonte == "serif" ~ ", base_family = \"serif\"",
                                          .default         = ""),
    TAMANHO_ROTULO     = round(3.6 * tamanho_texto / 12, 1),
    TAMANHO_EXPLICACAO = round(10 * tamanho_texto / 12, 1),
    FOLGA_BAIXO        = dplyr::case_when(mostrar_barras ~ 0, .default = 0.05)
  ), marcadores_medias_sem_grupos(resultado)))

  executar_receita(
    receita        = receita,
    objetos        = rlang::set_names(list(resultado), nome_resultado),
    pacotes        = c("dplyr", if (pareado) "tidyr", "ggplot2"),
    mostrar_codigo = mostrar_codigo
  )
}

# Os trechos da figura das duas análises; o que é igual ao das médias de
# grupos (haste, losango, rótulo, escalas e tema) vem de
# trechos_grafico_medias.
trechos_grafico_sem_grupos <- list()

# Uma amostra: uma coluna só, com o tamanho da amostra no nome.
trechos_grafico_sem_grupos$coluna_amostra <- "
# O nome da coluna da figura: a amostra, com o seu tamanho.
coluna <- paste0(\"Amostra (n = \", <<RESULTADO>>$resumo$n, \")\")"

trechos_grafico_sem_grupos$pontos_amostra <- "
# As observações da amostra.
pontos <- <<RESULTADO>>$dados |>
  mutate(amostra = coluna)"

trechos_grafico_sem_grupos$medias_amostra <- "
# A média, com os limites da haste (<<NOME_HASTE>>).
medias <- <<RESULTADO>>$resumo |>
  mutate(
    amostra   = coluna,
    haste_inf = <<HASTE_INF>>,
    haste_sup = <<HASTE_SUP>>
  )"

trechos_grafico_sem_grupos$referencia <- "
# O valor de referência, a linha tracejada, e o texto que a identifica.
referencia <- <<RESULTADO>>$teste$referencia
texto_referencia <- paste(\"Referência:\", format(referencia, decimal.mark = \",\"))"

trechos_grafico_sem_grupos$base_amostra <- "ggplot(medias, aes(x = amostra))"

trechos_grafico_sem_grupos$barras_amostra <- "  geom_col(
    aes(y = media),
    fill = cores[1], width = <<LARGURA>>, alpha = 0.25
  )"

trechos_grafico_sem_grupos$pontos_amostra_camada <- "  geom_point(
    data     = pontos,
    aes(y = <<RESPOSTA>>),
    position = position_jitter(width = 0.08, height = 0, seed = 1),
    size     = 2.2,
    alpha    = 0.7,
    colour   = cores[1]
  )"

trechos_grafico_sem_grupos$linha_referencia <- "  geom_hline(
    yintercept = referencia,
    linetype = \"dashed\", linewidth = 0.8, colour = \"#E76F51\"
  ) +
  annotate(
    \"text\", x = 0.5, y = referencia, label = texto_referencia,
    hjust = 0, vjust = -0.6, size = <<TAMANHO_ROTULO>>, colour = \"#E76F51\"<<FAMILIA_TEXTO>>
  )"

trechos_grafico_sem_grupos$rotulo_amostra <- "  geom_text(
    aes(y = media, label = media_dp),
    nudge_x = 0.22, hjust = 0, vjust = -0.5,
    size = <<TAMANHO_ROTULO>>, fontface = \"bold\", colour = \"#0F3B5F\"<<FAMILIA_TEXTO>>
  )"

# Pares: as duas medidas lado a lado, na ordem antes e depois.
trechos_grafico_sem_grupos$pontos_pares <- "
# As duas medidas de cada indivíduo, uma embaixo da outra (formato
# longo), com o número do indivíduo para ligar os pares.
pontos <- <<RESULTADO>>$dados |>
  mutate(individuo = row_number()) |>
  pivot_longer(c(<<ANTES>>, <<DEPOIS>>), names_to = \"momento\", values_to = \"valor\") |>
  mutate(momento = factor(momento,
                          levels = c(\"<<ANTES>>\", \"<<DEPOIS>>\"),
                          labels = c(\"<<ROTULO_ANTES>>\", \"<<ROTULO_DEPOIS>>\")))"

trechos_grafico_sem_grupos$medias_pares <- "
# As médias das duas medidas, com os limites da haste (<<NOME_HASTE>>). A
# linha da diferença fica de fora: ela não é uma medida do indivíduo.
medias <- <<RESULTADO>>$resumo |>
  filter(medida != \"diferenca\") |>
  mutate(
    momento   = factor(medida,
                       levels = c(\"<<ANTES>>\", \"<<DEPOIS>>\"),
                       labels = c(\"<<ROTULO_ANTES>>\", \"<<ROTULO_DEPOIS>>\")),
    haste_inf = <<HASTE_INF>>,
    haste_sup = <<HASTE_SUP>>
  )"

trechos_grafico_sem_grupos$base_pares <- "ggplot(medias, aes(x = momento))"

trechos_grafico_sem_grupos$barras_pares <- "  geom_col(
    aes(y = media, fill = momento),
    width = <<LARGURA>>, alpha = 0.25
  )"

trechos_grafico_sem_grupos$linhas_pares <- "  geom_line(
    data = pontos,
    aes(y = valor, group = individuo),
    colour = \"grey70\", linewidth = 0.4
  )"

trechos_grafico_sem_grupos$pontos_pares_camada <- "  geom_point(
    data = pontos,
    aes(y = valor, colour = momento),
    size = 2.2, alpha = 0.7
  )"

# O rótulo fica do lado de fora: à esquerda na primeira medida e à direita
# na segunda, longe das linhas que ligam os pares.
trechos_grafico_sem_grupos$rotulo_pares <- "  geom_text(
    aes(y = media, label = media_dp, hjust = c(1, 0)),
    nudge_x = c(-0.08, 0.08), vjust = 0.5,
    size = <<TAMANHO_ROTULO>>, fontface = \"bold\", colour = \"#0F3B5F\"<<FAMILIA_TEXTO>>
  )"

trechos_grafico_sem_grupos$escala_x_pares <- "  scale_x_discrete(expand = expansion(add = c(0.9, 0.9)))"


# Exibição no console ----------------------------------------------------------

# O relatório no console do teste t de uma amostra e do pareado.
imprimir_medias_sem_grupos <- function(x) {
  teste       <- x$teste
  alternativa <- alternativa_do(x)
  alfa        <- 1 - x$nomes$confianca
  pareado     <- identical(x$nomes$analise, "teste_t_pareado")
  antes       <- x$nomes$rotulo_antes
  depois      <- x$nomes$rotulo_depois

  if (pareado) {
    cat("\nComparação de médias pareadas:", depois, "e", antes, "\n")
    cat(x$amostra$usadas, "pares")
    if (x$amostra$excluidas > 0) {
      cat(" (", x$amostra$excluidas, " de ", x$amostra$total,
          " linhas excluídas por falta de uma das medidas)", sep = "")
    }
  } else {
    cat("\nComparação da média com um valor de referência:", x$nomes$rotulo_resposta, "\n")
    cat(x$amostra$usadas, "observações")
    if (x$amostra$excluidas > 0) {
      cat(" (", x$amostra$excluidas, " de ", x$amostra$total,
          " excluídas por falta de resposta)", sep = "")
    }
  }
  cat("\n")

  cat(if (pareado) "\n# Resumo das medidas e da diferença (depois menos antes)\n"
      else "\n# Resumo da amostra\n")
  print(x$resumo)

  # O teste numa frase, no sentido da hipótese.
  sentido <- if (pareado) paste0("a média de ", depois, " é ", alternativa, " que a de ", antes)
             else paste0("a média é ", alternativa, " que a referência (",
                         format(x$nomes$referencia, decimal.mark = ","), ")")
  conclusao <- dplyr::case_when(
    alternativa != "bilateral" & teste$p <  alfa ~ paste0("há evidência de que ", sentido, "."),
    alternativa != "bilateral" & teste$p >= alfa ~
      paste0("não há evidência de que ", sub(" é ", " seja ", sentido, fixed = TRUE), "."),
    teste$p < alfa & pareado  ~ "há evidência de diferença entre as duas medidas.",
    teste$p >= alfa & pareado ~ "não há evidência de diferença entre as duas medidas.",
    teste$p < alfa            ~ "há evidência de que a média difere da referência.",
    .default                  = "não há evidência de que a média difira da referência."
  )
  cat(if (pareado) "\n# Teste t pareado" else "\n# Teste t de uma amostra",
      if (alternativa != "bilateral") ", unilateral", "\n", sep = "")
  cat("t(", formatar_numero(teste$gl, 0), ") = ", formatar_numero(teste$t), "; ",
      formatar_p(teste$p, no_texto = TRUE), ": ", conclusao, "\n", sep = "")
  cat(if (pareado) paste0("Média das diferenças (", depois, " - ", antes, "): ")
      else paste0("Média menos a referência: "),
      formatar_numero(teste$diferenca),
      " (", rotulo_ic(x$nomes$confianca, alternativa), ": ", formatar_numero(teste$ic_inf),
      " a ", formatar_numero(teste$ic_sup), ")\n", sep = "")

  cat("\n# Pressuposto\n")
  print(x$pressupostos)

  cat("\nPartes do resultado: $resumo $teste $pressupostos $amostra $dados\n")
}
