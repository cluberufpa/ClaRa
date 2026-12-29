# =============================================================================
#  ClaRa: comparar médias num experimento com controle local
# =============================================================================
#
#  comparar_medias() com blocos (delineamento em blocos casualizados, DBC) ou
#  com linhas e colunas (delineamento em quadrado latino, DQL). A pergunta é a
#  mesma da ANOVA de um fator: a média difere entre os tratamentos? O que muda
#  é o modelo, que desconta a variação dos blocos (ou das linhas e colunas)
#  antes de comparar os tratamentos. Por isso a análise mora em
#  comparar_medias(), como argumento, e não numa função nova.
#
#  Aqui ficam a receita da análise (anova_blocos) e as receitas das funções
#  para qualquer análise. As que só mudam num detalhe da ANOVA de um fator
#  são feitas a partir dela, trocando trechos (trocar_trechos()).
# =============================================================================


# O delineamento ---------------------------------------------------------------

# Lê uma coluna opcional (blocos, linhas, colunas): sem ela, NULL; com ela, o
# nome da coluna, escrito com ou sem aspas.
coluna_opcional <- function(quosure) {
  if (rlang::quo_is_null(quosure)) return(NULL)
  rlang::as_name(quosure)
}

# Os textos de cada delineamento: como chamar o controle local nas frases e
# o nome das fontes na tabela da ANOVA.
textos_delineamento <- list(
  dbc = list(
    nome         = "blocos",
    os_controles = "os blocos",
    faltante     = "bloco",
    fontes       = "\"Blocos\","
  ),
  dql = list(
    nome         = "linhas e colunas",
    os_controles = "as linhas e as colunas",
    faltante     = "linha ou coluna",
    fontes       = "\"Linhas\", \"Colunas\","
  )
)

# Os textos do delineamento de um resultado; vazio (NULL) fora dos
# experimentos com controle local.
textos_do_resultado <- function(resultado) {
  textos_delineamento[[ou_entao(resultado$nomes$delineamento, "dic")]]
}

# Confere as colunas do controle local e devolve o delineamento, com os
# trechos que a receita da análise usa.
delineamento_das_medias <- function(dados, blocos, linhas, colunas, colunas_da_analise) {
  controle <- c(blocos, linhas, colunas)

  problema <- dplyr::case_when(
    !is.null(blocos) && (!is.null(linhas) || !is.null(colunas)) ~
      "Escolha um controle local: blocos (DBC) ou linhas e colunas (DQL), não os dois.",
    xor(is.null(linhas), is.null(colunas)) ~
      "O quadrado latino (DQL) precisa das duas colunas: linhas e colunas.",
    length(setdiff(controle, names(dados))) > 0 ~
      paste("Coluna não encontrada nos dados:", toString(setdiff(controle, names(dados)))),
    any(make.names(controle) != controle) ~
      "Use nomes de coluna sem espaços nem símbolos, como tanque. Renomeie com rename().",
    any(is.element(controle, colunas_da_analise)) || anyDuplicated(controle) > 0 ~
      "O controle local precisa de colunas próprias, diferentes da resposta e dos grupos.",
    any(vapply(controle, function(coluna) dplyr::n_distinct(dados[[coluna]], na.rm = TRUE),
               integer(1)) < 2) ~
      "Cada coluna do controle local precisa de pelo menos dois níveis com dados.",
    .default = "nenhum"
  )
  if (problema != "nenhum") stop(problema, call. = FALSE)

  delineamento <- dplyr::case_when(!is.null(blocos) ~ "dbc",
                                   !is.null(linhas) ~ "dql",
                                   .default         = "dic")
  if (delineamento == "dic") {
    return(list(delineamento = "dic", nome = "nenhum controle local"))
  }

  textos <- textos_delineamento[[delineamento]]
  list(
    delineamento = delineamento,
    nome         = textos$nome,
    blocos       = blocos,
    linhas       = linhas,
    colunas      = colunas,
    # Os trechos da receita: o filtro dos casos completos, os fatores e os
    # termos do modelo, que entram antes dos grupos.
    marcadores = list(
      FILTRO_CONTROLE  = paste0(", !is.na(", controle, ")", collapse = ""),
      FATORES_CONTROLE = paste0(",\n         ", controle, " = factor(", controle, ")",
                                collapse = ""),
      TERMOS_CONTROLE  = paste0(controle, " + ", collapse = ""),
      # Equilibrado: cada grupo aparece o mesmo número de vezes em cada
      # bloco (ou em cada linha e em cada coluna); falta de parcela desfaz isso.
      EQUILIBRADO      = paste0("n_distinct(c(table(dados_analise$<<GRUPOS>>, dados_analise$",
                                controle, "))) == 1", collapse = " &\n                "),
      OS_CONTROLES     = textos$os_controles,
      FALTANTE         = textos$faltante,
      TITULO_MODELO    = titulos_modelo[[delineamento]]
    )
  )
}

# O passo 3 da receita, conforme o delineamento.
titulos_modelo <- list(
  dbc = paste(
    "ANOVA em blocos casualizados (DBC): o bloco entra no modelo antes dos",
    "grupos e tira do resíduo a variação entre os blocos. Sem interação:",
    "supõe-se que o efeito dos grupos seja o mesmo em todos os blocos.",
    sep = "\n#    "
  ),
  dql = paste(
    "ANOVA em quadrado latino (DQL): as linhas e as colunas entram no modelo",
    "antes dos grupos e tiram do resíduo a variação nas duas direções. Sem",
    "interação: supõe-se que o efeito dos grupos seja o mesmo em toda parte.",
    sep = "\n#    "
  )
)

# Troca trechos de uma receita por outros. Cada trecho precisa estar lá:
# se a receita de origem mudar, o pacote nem chega a ser instalado, em vez
# de a receita derivada sair errada em silêncio.
trocar_trechos <- function(receita, trocas) {
  for (trecho in names(trocas)) {
    if (!grepl(trecho, receita, fixed = TRUE)) {
      stop("trocar_trechos(): trecho não encontrado na receita de origem: ", trecho,
           call. = FALSE)
    }
    receita <- sub(trecho, trocas[[trecho]], receita, fixed = TRUE)
  }
  receita
}


# A receita da análise ---------------------------------------------------------

# Blocos, ou linhas e colunas: ANOVA com o controle local, pressupostos
# (com a aditividade de Tukey), Tukey, letras e o coeficiente de variação.
receitas_medias$anova_blocos <- "
# 1. As observações da análise: só as linhas com resposta, grupo e
#    <<OS_CONTROLES>>. O droplevels() tira da lista os níveis sem dados.
dados_analise <- <<DADOS>> |>
  filter(!is.na(<<RESPOSTA>>), !is.na(<<GRUPOS>>)<<FILTRO_CONTROLE>>) |>
  mutate(<<GRUPOS>> = factor(<<GRUPOS>>)<<FATORES_CONTROLE>>) |>
  droplevels()

# Quantas observações havia, quantas entraram e quantas ficaram de fora.
# equilibrado diz se cada grupo aparece o mesmo número de vezes em cada
# <<FALTANTE>>, como no experimento planejado, ou se faltou parcela.
amostra <- tibble(
  total       = nrow(<<DADOS>>),
  usadas      = nrow(dados_analise),
  excluidas   = total - usadas,
  equilibrado = <<EQUILIBRADO>>
)

# 2. Resumo de cada grupo: tamanho, centro e dispersão da resposta.
resumo <- dados_analise |>
  group_by(<<GRUPOS>>) |>
  summarise(
    n      = n(),
    media  = mean(<<RESPOSTA>>),
    dp     = sd(<<RESPOSTA>>),
    ep     = dp / sqrt(n),
    ic_inf = media - qt(<<QUANTIL>>, df = n - 1) * ep,
    ic_sup = media + qt(<<QUANTIL>>, df = n - 1) * ep
  )

# 3. <<TITULO_MODELO>>
modelo <- aov(<<RESPOSTA>> ~ <<TERMOS_CONTROLE>> <<GRUPOS>>, data = dados_analise)

anova <- modelo |>
  tidy() |>
  transmute(
    fonte = if_else(term == \"Residuals\", \"Resíduos\", term),
    gl    = df,
    sq    = sumsq,
    qm    = meansq,
    f     = statistic,
    p     = p.value
  )

# Coeficiente de variação do experimento (%): a raiz do QM do resíduo sobre
# a média geral. Quanto menor, mais preciso o experimento.
qm_residuo <- anova |> filter(fonte == \"Resíduos\") |> pull(qm)
cv         <- 100 * sqrt(qm_residuo) / mean(dados_analise$<<RESPOSTA>>)

# 4. Pressupostos: normalidade dos resíduos, igualdade das variâncias entre
#    os grupos e aditividade. O Levene usa os resíduos, porque a resposta
#    ainda carrega a diferença entre <<OS_CONTROLES>>.
diagnostico <- dados_analise |>
  mutate(residuo   = residuals(modelo),
         ajustado2 = fitted(modelo)^2)

normalidade <- shapiro.test(diagnostico$residuo) |> tidy()
variancias  <- leveneTest(residuo ~ <<GRUPOS>>, data = diagnostico) |> tidy()

#    Aditividade (teste de não aditividade de Tukey, 1 grau de liberdade):
#    o efeito dos grupos é o mesmo entre <<OS_CONTROLES>>? O quadrado dos
#    valores ajustados só melhora o modelo quando não é.
sem_termo   <- lm(<<RESPOSTA>> ~ <<TERMOS_CONTROLE>> <<GRUPOS>>, data = diagnostico)
com_termo   <- lm(<<RESPOSTA>> ~ <<TERMOS_CONTROLE>> <<GRUPOS>> + ajustado2, data = diagnostico)
aditividade <- anova(sem_termo, com_termo) |> tidy() |> slice(2)

pressupostos <- tibble(
  pressuposto = c(\"Normalidade dos resíduos\", \"Homogeneidade das variâncias\",
                  \"Aditividade do modelo\"),
  teste       = c(\"Shapiro-Wilk\", \"Levene\", \"teste de não aditividade de Tukey\"),
  estatistica = c(normalidade$statistic, variancias$statistic, aditividade$statistic),
  p           = c(normalidade$p.value, variancias$p.value, aditividade$p.value)
) |>
  mutate(leitura = case_when(
    p >= <<ALFA>> ~ \"sem evidência contra o pressuposto\",
    p <  <<ALFA>> ~ \"pressuposto rejeitado: interpretar com cautela\"
  ))

# 5. Tukey: todos os pares de grupos, com as médias do modelo (emmeans),
#    isto é, já sem a variação entre <<OS_CONTROLES>>. No experimento
#    completo, elas são as médias simples e o resultado é o do TukeyHSD();
#    se faltou parcela, só as médias do modelo comparam os grupos de forma
#    justa. reverse = TRUE escreve cada par como no TukeyHSD(): B - A é B menos A.
niveis <- levels(dados_analise$<<GRUPOS>>)
dupla  <- which(upper.tri(diag(length(niveis))), arr.ind = TRUE)

pares <- emmeans(modelo, specs = \"<<GRUPOS>>\") |>
  pairs(adjust = \"tukey\", reverse = TRUE) |>
  summary(infer = TRUE, level = <<CONFIANCA>>) |>
  as_tibble() |>
  transmute(
    comparacao = paste(niveis[dupla[, \"col\"]], \"-\", niveis[dupla[, \"row\"]]),
    diferenca  = estimate,
    ic_inf     = lower.CL,
    ic_sup     = upper.CL,
    p_ajustado = p.value
  )

# 6. Letras: grupos com a mesma letra não diferiram. A maior média leva \"a\".
#    As letras saem dos p do Tukey, com os grupos da maior para a menor média.
matriz_p <- matrix(1, length(niveis), length(niveis), dimnames = list(niveis, niveis))
matriz_p[upper.tri(matriz_p)] <- pares$p_ajustado
matriz_p[lower.tri(matriz_p)] <- t(matriz_p)[lower.tri(matriz_p)]
ordem    <- resumo |> arrange(desc(media)) |> pull(<<GRUPOS>>) |> as.character()
letras   <- multcompLetters(matriz_p[ordem, ordem], threshold = <<ALFA>>)$Letters

resumo <- resumo |>
  mutate(letra = letras[as.character(<<GRUPOS>>)])

# 7. Tudo junto, numa lista com partes nomeadas.
list(
  resumo       = resumo,
  anova        = anova,
  cv           = cv,
  pressupostos = pressupostos,
  pares        = pares,
  modelo       = modelo,
  amostra      = amostra,
  dados        = dados_analise
)"

pacotes_medias$anova_blocos <- c("dplyr", "broom", "car", "emmeans", "multcompView")


# As receitas para qualquer análise --------------------------------------------

# Tamanho de efeito: η² e ω² parciais dos grupos. Parciais porque a variação
# de <<OS_CONTROLES>> sai da conta: o efeito é medido sobre o que sobra.
receitas_efeito$anova_blocos <- paste0(trecho_limites_do_f, "
# Tamanho de efeito dos grupos, com intervalo de confiança. Parcial: a
# variação de <<OS_CONTROLES>> sai da conta.
eta   <- eta_squared(<<RESULTADO>>$modelo,
                     partial     = TRUE, ci = NULL) |>
  filter(Parameter == \"<<GRUPOS>>\")
omega <- omega_squared(<<RESULTADO>>$modelo,
                       partial     = TRUE, ci = NULL) |>
  filter(Parameter == \"<<GRUPOS>>\")

tibble(
  medida = c(\"η² parcial\", \"ω² parcial\"),
  valor  = c(eta$Eta2_partial, omega$Omega2_partial),
  limites_do_f(valor,
               gl      = <<RESULTADO>>$anova |> filter(fonte == \"<<GRUPOS>>\") |> pull(gl),
               gl_erro = df.residual(<<RESULTADO>>$modelo))
) |>
  mutate(leitura = case_when(
    valor < 0.01 ~ \"muito pequeno\",
    valor < 0.06 ~ \"pequeno\",
    valor < 0.14 ~ \"médio\",
    .default     = \"grande\"
  ))")

# As frases: as da ANOVA de um fator, com a linha dos grupos procurada pelo
# nome (a tabela tem as linhas do controle antes dela), o controle local
# citado, o CV, os efeitos parciais e a aditividade no alerta.
receitas_textos$anova_blocos <- trocar_trechos(receitas_textos$anova, c(
  "linha_f      <- <<RESULTADO>>$anova[1, ]" =
    "linha_f      <- <<RESULTADO>>$anova |> filter(fonte == \"<<GRUPOS>>\")",
  "gl_residuos  <- <<RESULTADO>>$anova$gl[2]" =
    "gl_residuos  <- <<RESULTADO>>$anova |> filter(fonte == \"Resíduos\") |> pull(gl)",
  "\"1 foi excluída por não ter resposta ou grupo\"" =
    "\"1 foi excluída por não ter resposta, grupo ou <<FALTANTE>>\"",
  "\"foram excluídas por não terem resposta ou grupo\"" =
    "\"foram excluídas por não terem resposta, grupo ou <<FALTANTE>>\"",
  "\"de <<ROTULO_GRUPOS>> sobre <<ROTULO_RESPOSTA>> \"," =
    "\"de <<ROTULO_GRUPOS>> sobre <<ROTULO_RESPOSTA>>, descontada a variação entre <<OS_CONTROLES>> \",",
  "  \"{citacao}.\"\n)" =
    paste0("  \"{citacao}. O coeficiente de variação do experimento foi de \",\n",
           "  \"{com_virgula(<<RESULTADO>>$cv, 1)}%.\"\n)"),
  "eta2   <- eta_squared(<<RESULTADO>>$modelo, partial = FALSE)$Eta2" =
    paste0("eta2   <- eta_squared(<<RESULTADO>>$modelo, partial = TRUE) |>\n",
           "  filter(Parameter == \"<<GRUPOS>>\") |>\n",
           "  pull(Eta2_partial)"),
  "omega2 <- omega_squared(<<RESULTADO>>$modelo, partial = FALSE)$Omega2" =
    paste0("omega2 <- omega_squared(<<RESULTADO>>$modelo, partial = TRUE) |>\n",
           "  filter(Parameter == \"<<GRUPOS>>\") |>\n",
           "  pull(Omega2_partial)"),
  "(η² = {com_virgula(eta2, 3)}; ω² = {com_virgula(omega2, 3)})" =
    "(η² parcial = {com_virgula(eta2, 3)}; ω² parcial = {com_virgula(omega2, 3)})",
  "η² = {com_virgula(eta2, 3)}). A interpretação" =
    "η² parcial = {com_virgula(eta2, 3)}). A interpretação",
  "\"compare com a ANOVA de Welch, que não supõe variâncias iguais (variancias_iguais = FALSE).\"" =
    paste0("\"avalie uma transformação da resposta (logaritmo ou raiz quadrada): a \",\n",
           "           \"ANOVA de Welch não tem versão que desconte <<OS_CONTROLES>>.\""),
  "\"no gráfico Q-Q e, se for preciso, uma alternativa como o teste de Kruskal-Wallis.\"" =
    "\"no gráfico Q-Q e, se for preciso, uma transformação da resposta.\"",
  "p_shapiro <- pressupostos$p[pressupostos$teste == \"Shapiro-Wilk\"]" =
    paste0("p_shapiro <- pressupostos$p[pressupostos$teste == \"Shapiro-Wilk\"]\n",
           "p_aditivo <- pressupostos$p[pressupostos$teste == \"teste de não aditividade de Tukey\"]"),
  "  .default =\n    \"Os testes formais não detectaram" =
    paste0("  any(p_aditivo < alfa) ~\n",
           "    paste0(\"O teste de não aditividade de Tukey indicou que o efeito dos grupos \",\n",
           "           \"pode mudar entre <<OS_CONTROLES>>. Confira o gráfico dos resíduos e \",\n",
           "           \"avalie uma transformação da resposta.\"),\n",
           "  .default =\n    \"Os testes formais não detectaram"),
  "# 7. Pressupostos: o que cada teste mostrou" =
    paste0("# 6d. A nota da tabela da ANOVA: o coeficiente de variação do experimento.\n",
           "texto_nota_anova <- str_glue(\n",
           "  \"CV: coeficiente de variação do experimento \",\n",
           "  \"({com_virgula(<<RESULTADO>>$cv, 1)}%).\"\n",
           ")\n\n",
           "# 7. Pressupostos: o que cada teste mostrou"),
  "  nota_tabela  = texto_nota_tabela," =
    "  nota_tabela  = texto_nota_tabela,\n  nota_anova   = texto_nota_anova,",
  "# 6b. O destaque:" =
    paste0("# 6a. Se faltou parcela, o Tukey comparou as médias do modelo, que\n",
           "#     podem diferir das médias simples da tabela; a frase avisa.\n",
           "texto_comparacoes <- if_else(\n",
           "  amostra$equilibrado, texto_comparacoes,\n",
           "  paste(texto_comparacoes, \"Como faltaram parcelas, o teste comparou as médias\",\n",
           "        \"ajustadas pelo modelo, que podem diferir das médias simples da tabela.\")\n",
           ")\n\n",
           "# 6b. O destaque:")
))

# Os resíduos vêm do modelo, como na ANOVA de um fator; só o valor ajustado
# deixa de ser a média do grupo (o controle local também entra nele).
receitas_residuos$anova_blocos <- trocar_trechos(receitas_residuos$anova, c(
  "\"Valores ajustados (médias dos grupos)\"" = "\"Valores ajustados pelo modelo\""
))
receitas_qq$anova_blocos <- receitas_qq$anova

# A tabela da ANOVA, com as linhas do controle local antes da dos grupos.
receitas_tabela_teste$anova_blocos <- trocar_trechos(receitas_tabela_teste$anova, c(
  "# 2. A tabela da ANOVA, com os nomes em português." =
    "# 2. A tabela da ANOVA, com os nomes em português e o controle local primeiro.",
  "transmute(Fonte = c(\"<<ROTULO_GRUPOS>>\", \"Resíduo\")," =
    "transmute(Fonte = c(<<FONTES_CONTROLE>> \"<<ROTULO_GRUPOS>>\", \"Resíduo\"),"
))
receitas_tabela_resumo$anova_blocos <- receitas_tabela_resumo$anova
