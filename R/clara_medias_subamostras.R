# =============================================================================
#  ClaRa: comparar médias com subamostras
# =============================================================================
#
#  comparar_medias() com unidade =: em cada tanque, rio ou praia (a unidade
#  independente) mediram-se vários peixes ou amostras (as subamostras), e a
#  pergunta é se a média difere entre os grupos. O tratamento foi dado ao
#  tanque, e não ao peixe: a réplica é o tanque.
#
#  O teste é a ANOVA das médias por unidade. Ao lado dela vão dois outros
#  caminhos: o modelo misto, com a unidade como efeito aleatório, que confere a
#  conclusão, e a ANOVA que conta cada subamostra como réplica, que está errada
#  (pseudorreplicação) e aparece só para se ver o tamanho do erro.
#
#  Por que as médias, e não o modelo misto, dão a conclusão:
#    - com o mesmo número de subamostras em cada unidade, o teste das médias é
#      exato, e o misto dá o mesmo F, a não ser quando estima em zero a
#      variância entre as unidades; aí ele troca o erro do teste, e as médias não;
#    - com poucas unidades, essa variância é mal estimada, e o misto depende
#      dela. Em simulações com 3 ou 4 unidades por grupo e de 1 a 20 subamostras
#      por unidade, o misto errou até 10% das vezes em que não havia diferença, no
#      lugar dos 5% prometidos; as médias ficaram perto de 5%;
#    - é a ANOVA que o aluno já conhece, com o mesmo Tukey e o mesmo η².
#
#  Não é o DBC nem são medidas repetidas: no bloco e no indivíduo, a mesma
#  unidade passa por todos os grupos; aqui, cada unidade está num grupo só.
#
#  Aqui ficam a conferência da unidade, a receita da análise, as receitas das
#  funções para qualquer análise e o relatório no console.
# =============================================================================


# A unidade --------------------------------------------------------------------

# Confere a coluna da unidade: cada uma num grupo só, pelo menos duas por grupo
# e alguma com mais de uma subamostra.
conferir_unidade <- function(dados, coluna_resposta, coluna_grupos, coluna_unidade, outros) {
  if (length(outros) > 0) {
    stop("Com unidade =, não se usa ", paste(outros, collapse = ", "), ": ",
         if (length(outros) == 1) "esse argumento é" else "esses argumentos são",
         " de outra análise. Com subamostras, a ClaRa faz a ANOVA das médias por unidade. ",
         "Para outra análise, resuma antes uma média por unidade, com group_by() e ",
         "summarise(), e tire unidade =.", call. = FALSE)
  }
  if (!is.element(coluna_unidade, names(dados))) {
    stop("Coluna não encontrada nos dados: ", coluna_unidade, call. = FALSE)
  }
  colunas <- c(coluna_resposta, coluna_grupos, coluna_unidade)

  validas  <- dados[stats::complete.cases(dados[colunas]), , drop = FALSE]
  vezes    <- table(as.character(validas[[coluna_unidade]]),
                    as.character(validas[[coluna_grupos]]))
  em_varios <- rownames(vezes)[rowSums(vezes > 0) > 1]
  por_grupo <- colSums(vezes > 0)
  sozinhos  <- names(por_grupo)[por_grupo < 2]

  # A variação das subamostras em torno da média da sua unidade.
  desvios <- validas[[coluna_resposta]] -
    stats::ave(validas[[coluna_resposta]], as.character(validas[[coluna_unidade]]))
  sem_variacao <- !length(desvios) ||
    max(abs(desvios)) <= 1e-10 * max(1, abs(validas[[coluna_resposta]]))

  problema <- dplyr::case_when(
    make.names(coluna_unidade) != coluna_unidade ~
      "Use nomes de coluna sem espaços nem símbolos, como id_tanque. Renomeie com rename().",
    is.element(coluna_unidade, c(coluna_resposta, coluna_grupos)) ~
      "A unidade precisa de uma coluna própria, diferente da resposta e dos grupos.",
    is.element("subamostras", colunas) ~
      "A ClaRa usa o nome subamostras na análise. Renomeie essa coluna com rename().",
    length(em_varios) > 0 ~
      paste0("Há unidade em mais de um grupo (", toString(utils::head(em_varios, 3)),
             if (length(em_varios) > 3) "...", "). Se são unidades diferentes com o mesmo ",
             "código, como o tanque 1 de cada tratamento, crie um código único, com ",
             "mutate() e paste(). Se a mesma unidade recebeu todos os grupos, a análise é ",
             "outra: blocos = (DBC) ou comparar_medidas_repetidas()."),
    ncol(vezes) < 2 ~
      "A comparação precisa de pelo menos dois grupos com dados.",
    length(sozinhos) > 0 ~
      paste0("Só há uma unidade em: ", toString(sozinhos), ". Cada grupo precisa de pelo ",
             "menos 2 unidades independentes. Muitas subamostras da mesma unidade não ",
             "substituem outra unidade: elas não mostram o quanto as unidades variam."),
    all(vezes <= 1) ~
      paste0("Cada unidade tem uma linha só: não há subamostras. Tire unidade = e use ",
             "comparar_medias() com a resposta e os grupos."),
    sem_variacao ~
      paste0("Todas as subamostras de cada unidade têm o mesmo valor: a resposta já é da ",
             "unidade. Deixe uma linha por unidade, com distinct(), e tire unidade =."),
    .default = "nenhum"
  )
  if (problema != "nenhum") stop(problema, call. = FALSE)
}


# A análise --------------------------------------------------------------------

# Faz a ANOVA com subamostras; comparar_medias() chama esta função quando
# recebe unidade =.
comparar_medias_subamostras <- function(dados, nome_dados, coluna_resposta, coluna_grupos,
                                        coluna_unidade, rotulo_resposta, rotulo_grupos,
                                        rotulo_unidade, confianca, alternativa, outros,
                                        mostrar_codigo) {

  conferir_unidade(dados, coluna_resposta, coluna_grupos, coluna_unidade, outros)
  conferir_rotulo(rotulo_unidade, "rotulo_unidade")

  # A ANOVA é sempre bilateral, mesmo com dois grupos.
  escolher_alternativa(alternativa, 3L, dois = "teste t", varios = "a ANOVA")

  # Trocamos os marcadores da receita pelos nomes desta análise.
  receita <- preencher_receita(receitas_medias$subamostras, list(
    DADOS     = nome_dados,
    RESPOSTA  = coluna_resposta,
    GRUPOS    = coluna_grupos,
    UNIDADE   = coluna_unidade,
    CONFIANCA = confianca,
    ALFA      = 1 - confianca,
    QUANTIL   = 1 - (1 - confianca) / 2
  ))

  # Rodamos a receita, mostrando o código antes, se o aluno pediu.
  resultado <- executar_receita(
    receita        = receita,
    objetos        = rlang::set_names(list(dados), nome_dados),
    pacotes        = pacotes_medias$subamostras,
    mostrar_codigo = mostrar_codigo
  )

  # Anotamos no resultado o que foi analisado; as outras funções vão precisar.
  resultado$nomes <- list(
    dados           = nome_dados,
    resposta        = coluna_resposta,
    grupos          = coluna_grupos,
    unidade         = coluna_unidade,
    rotulo_resposta = ou_entao(rotulo_resposta, coluna_resposta),
    rotulo_grupos   = ou_entao(rotulo_grupos, coluna_grupos),
    rotulo_unidade  = ou_entao(rotulo_unidade, coluna_unidade),
    confianca       = confianca,
    analise         = "subamostras",
    alternativa     = "bilateral"
  )

  structure(resultado, class = "clara_medias")
}


# A receita da análise ---------------------------------------------------------

receitas_medias$subamostras <- "
# 1. As subamostras da análise: só as linhas com resposta, grupo e unidade.
#    O droplevels() tira da lista os grupos e as unidades sem dados.
dados_analise <- <<DADOS>> |>
  filter(!is.na(<<RESPOSTA>>), !is.na(<<GRUPOS>>), !is.na(<<UNIDADE>>)) |>
  mutate(<<GRUPOS>>  = factor(<<GRUPOS>>),
         <<UNIDADE>> = factor(<<UNIDADE>>)) |>
  droplevels()

# 2. Uma média por unidade: a unidade é a réplica, e cada uma vale um voto,
#    com muitas ou com poucas subamostras.
unidades <- dados_analise |>
  group_by(<<GRUPOS>>, <<UNIDADE>>) |>
  summarise(subamostras = n(),
            <<RESPOSTA>> = mean(<<RESPOSTA>>),
            .groups     = \"drop\")

# Quantas linhas havia, quantas entraram e quantas unidades elas formam.
# equilibrado diz se todas as unidades têm o mesmo número de subamostras.
amostra <- tibble(
  total       = nrow(<<DADOS>>),
  usadas      = nrow(dados_analise),
  excluidas   = total - usadas,
  equilibrado = n_distinct(unidades$subamostras) == 1,
  unidades    = nrow(unidades)
)

# 3. Resumo de cada grupo. O n conta as unidades; a média, o DP e o IC são os
#    das médias por unidade.
resumo <- unidades |>
  group_by(<<GRUPOS>>) |>
  summarise(
    n           = n(),
    subamostras = sum(subamostras),
    media       = mean(<<RESPOSTA>>),
    dp          = sd(<<RESPOSTA>>),
    ep          = dp / sqrt(n),
    ic_inf      = media - qt(<<QUANTIL>>, df = n - 1) * ep,
    ic_sup      = media + qt(<<QUANTIL>>, df = n - 1) * ep
  )

# 4. O teste: a ANOVA de um fator com as médias por unidade.
modelo <- aov(<<RESPOSTA>> ~ <<GRUPOS>>, data = unidades)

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

# 5. A conferência: o modelo misto usa todas as subamostras e diz, no efeito
#    aleatório, de que unidade é cada uma.
misto <- lme(<<RESPOSTA>> ~ <<GRUPOS>>,
             random = ~ 1 | <<UNIDADE>>,
             data   = dados_analise,
             method = \"REML\")
teste_misto <- anova(misto)[\"<<GRUPOS>>\", ]

# 6. O erro: a ANOVA que conta cada subamostra como réplica. Ela não serve
#    para concluir; está aqui para se ver quanto muda.
ingenuo <- aov(<<RESPOSTA>> ~ <<GRUPOS>>, data = dados_analise) |>
  tidy()

caminhos <- tibble(
  caminho     = c(\"médias por unidade\", \"modelo misto\", \"cada subamostra como réplica\"),
  replicas    = c(amostra$unidades, amostra$unidades, amostra$usadas),
  f           = c(anova$f[1], teste_misto$`F-value`, ingenuo$statistic[1]),
  gl          = c(anova$gl[1], teste_misto$numDF, ingenuo$df[1]),
  gl_residuos = c(anova$gl[2], teste_misto$denDF, ingenuo$df[2]),
  p           = c(anova$p[1], teste_misto$`p-value`, ingenuo$p.value[1]),
  uso         = c(\"a conclusão\", \"a conferência\", \"errado: pseudorreplicação\")
)

# 7. Onde está a variação: entre as unidades do mesmo grupo ou entre as
#    subamostras da mesma unidade? As variâncias vêm do modelo misto. Uma
#    variância entre unidades desprezível é escrita como zero.
var_unidades    <- getVarCov(misto)[1]
var_subamostras <- misto$sigma^2
var_unidades    <- if_else(var_unidades < 1e-6 * var_subamostras, 0, var_unidades)

variancias <- tibble(
  origem    = c(\"entre unidades\", \"entre subamostras da mesma unidade\"),
  variancia = c(var_unidades, var_subamostras),
  parte     = variancia / sum(variancia)
)

#    A correlação intraclasse é a parte das unidades: 0, as subamostras da
#    mesma unidade não se parecem mais que as outras; 1, são iguais entre si.
#    O intervalo vem do F das unidades contra as subamostras: é exato com o
#    mesmo número de subamostras em cada unidade e aproximado sem isso.
quadros <- aov(<<RESPOSTA>> ~ <<GRUPOS>> + <<UNIDADE>>, data = dados_analise) |>
  tidy() |>
  filter(term != \"<<GRUPOS>>\")
f_unidades <- quadros$meansq[1] / quadros$meansq[2]
f_limites  <- f_unidades / qf(c(<<QUANTIL>>, 1 - <<QUANTIL>>), quadros$df[1], quadros$df[2])

soma_quadrados <- unidades |>
  group_by(<<GRUPOS>>) |>
  summarise(parcela = sum(subamostras^2) / sum(subamostras))
n_tipico <- (amostra$usadas - sum(soma_quadrados$parcela)) / quadros$df[1]

cci <- tibble(
  valor  = variancias$parte[1],
  ic_inf = max(0, (f_limites[1] - 1) / (f_limites[1] + n_tipico - 1)),
  ic_sup = max(0, (f_limites[2] - 1) / (f_limites[2] + n_tipico - 1))
)

# 8. Pressupostos, nas médias por unidade: normalidade dos resíduos e
#    igualdade das variâncias. O Levene precisa de 3 unidades em cada grupo.
normalidade    <- shapiro.test(residuals(modelo)) |> tidy()
homogeneidade  <- if (min(resumo$n) >= 3) {
  leveneTest(<<RESPOSTA>> ~ <<GRUPOS>>, data = unidades) |> tidy()
} else {
  tibble(statistic = NA_real_, p.value = NA_real_)
}

pressupostos <- tibble(
  pressuposto = c(\"Normalidade dos resíduos\", \"Homogeneidade das variâncias\"),
  teste       = c(\"Shapiro-Wilk\", \"Levene\"),
  estatistica = c(normalidade$statistic, homogeneidade$statistic[1]),
  p           = c(normalidade$p.value, homogeneidade$p.value[1])
) |>
  mutate(leitura = case_when(
    is.na(p)  ~ \"sem como testar: há grupo com menos de 3 unidades\",
    p >= <<ALFA>> ~ \"sem evidência contra o pressuposto\",
    .default  = \"pressuposto rejeitado: interpretar com cautela\"
  ))

# 9. Tukey: todos os pares de grupos, com as médias por unidade.
niveis <- levels(dados_analise$<<GRUPOS>>)
dupla  <- combn(niveis, 2)

pares <- TukeyHSD(modelo, conf.level = <<CONFIANCA>>) |>
  tidy() |>
  transmute(
    comparacao = paste(dupla[2, ], \"-\", dupla[1, ]),
    diferenca  = estimate,
    ic_inf     = conf.low,
    ic_sup     = conf.high,
    p_ajustado = adj.p.value
  )

# 10. Letras: grupos com a mesma letra não diferiram. A maior média leva \"a\".
matriz_p <- matrix(1, length(niveis), length(niveis), dimnames = list(niveis, niveis))
matriz_p[lower.tri(matriz_p)] <- pares$p_ajustado
matriz_p[upper.tri(matriz_p)] <- t(matriz_p)[upper.tri(matriz_p)]
ordem    <- resumo |> arrange(desc(media)) |> pull(<<GRUPOS>>) |> as.character()
letras   <- multcompLetters(matriz_p[ordem, ordem], threshold = <<ALFA>>)$Letters

resumo <- resumo |>
  mutate(letra = letras[as.character(<<GRUPOS>>)])

# 11. Tudo junto, numa lista com partes nomeadas.
list(
  resumo       = resumo,
  anova        = anova,
  caminhos     = caminhos,
  variancias   = variancias,
  cci          = cci,
  pressupostos = pressupostos,
  pares        = pares,
  modelo       = modelo,
  misto        = misto,
  amostra      = amostra,
  unidades     = unidades,
  dados        = dados_analise
)"

pacotes_medias$subamostras <- c("dplyr", "broom", "car", "nlme", "multcompView")


# As receitas para qualquer análise --------------------------------------------

# Os marcadores próprios das subamostras (ver marcadores_da_analise()).
marcadores_unidade <- function(resultado) {
  if (is.null(resultado$nomes$unidade)) return(list())
  list(UNIDADE        = resultado$nomes$unidade,
       ROTULO_UNIDADE = resultado$nomes$rotulo_unidade)
}

# As camadas próprias de grafico_medias(): as subamostras, pequenas, em
# colunas, uma por unidade, com a média da unidade, grande, por cima.
trechos_grafico_medias$pontos_unidades <- "
# As subamostras e a média de cada unidade.
pontos   <- <<RESULTADO>>$dados
unidades <- <<RESULTADO>>$unidades"

trechos_grafico_medias$camada_unidades <- "  geom_point(
    data     = pontos,
    aes(y = <<RESPOSTA>>, colour = <<GRUPOS>>, group = <<UNIDADE>>),
    position = position_dodge(width = <<LARGURA>> * 0.8),
    size     = 1.3,
    alpha    = 0.4
  ) +
  geom_point(
    data     = unidades,
    aes(y = <<RESPOSTA>>, colour = <<GRUPOS>>, group = <<UNIDADE>>),
    position = position_dodge(width = <<LARGURA>> * 0.8),
    size     = 3
  )"

# A receita de grafico_boxplot(): uma caixa por unidade, um painel por grupo.
receita_boxplot_unidades <- trocar_trechos(receita_grafico_boxplot, c(
  "# Caixas com as observações por cima: mediana, metade central dos dados e\n# cada observação de cada grupo." =
    "# Uma caixa por unidade, com as subamostras por cima, e um painel por grupo.",
  "aes(x = <<GRUPOS>>, y = <<RESPOSTA>>)) +" = "aes(x = <<UNIDADE>>, y = <<RESPOSTA>>)) +",
  "    alpha    = 0.5\n  ) +" =
    "    alpha    = 0.5\n  ) +\n  facet_grid(cols = vars(<<GRUPOS>>), scales = \"free_x\", space = \"free_x\") +",
  "x        = \"<<ROTULO_GRUPOS>>\"" = "x        = \"<<ROTULO_UNIDADE>> (painéis: <<ROTULO_GRUPOS>>)\"",
  "        plot.title.position = \"plot\")" =
    "        plot.title.position = \"plot\",\n        strip.background    = element_blank(),\n        strip.text          = element_text(face = \"bold\", colour = \"#0F3B5F\"))"
))

explicacao_do_boxplot_unidades <- "paste(\"Caixa: mediana e metade central das subamostras de uma unidade; pontos: as subamostras.\",
                     \"Caixas em alturas diferentes no mesmo painel: as unidades variam entre si.\",
                     sep = \"\\n\")"

# Tamanho de efeito: η² e ω² das médias por unidade e a correlação intraclasse.
receitas_efeito$subamostras <- trocar_trechos(receitas_efeito$anova, c(
  "# Tamanho de efeito da ANOVA, com intervalo de confiança." =
    paste0("# Tamanho de efeito da ANOVA das médias por unidade, com intervalo de\n",
           "# confiança: a parte da variação entre as médias que acompanha os grupos.\n",
           "# Não se compara com o η² de um estudo sem subamostras, porque a média da\n",
           "# unidade já descontou parte da variação das subamostras."),
  "    .default     = \"grande\"\n  ))" =
    paste0("    .default     = \"grande\"\n  )) |>\n",
           "  # A correlação intraclasse não é um efeito dos grupos: diz o quanto as\n",
           "  # subamostras da mesma unidade se parecem.\n",
           "  bind_rows(<<RESULTADO>>$cci |>\n",
           "              mutate(medida  = \"correlação intraclasse\",\n",
           "                     leitura = paste0(round(100 * valor), \"% da variação dentro dos grupos \",\n",
           "                                      \"está entre as unidades\"),\n",
           "                     .before = 1))")
))

# As frases: as da ANOVA de um fator, com a unidade como réplica, a conferência
# pelo modelo misto, o erro da pseudorreplicação e a correlação intraclasse.
receitas_textos$subamostras <- local({
  receita <- receitas_textos$anova

  receita <- trocar_secao(receita, "# 3. A amostra", "# 4. A ANOVA", "
# 3. A amostra: quantas unidades independentes, e quantas subamostras em cada.
unidades <- <<RESULTADO>>$unidades
caminhos <- <<RESULTADO>>$caminhos
cci      <- <<RESULTADO>>$cci
excluidas <- case_when(
  amostra$excluidas == 0 ~ \"\",
  amostra$excluidas == 1 ~ \" Uma linha foi excluída por não ter resposta, grupo ou unidade.\",
  .default = paste0(\" \", amostra$excluidas,
                    \" linhas foram excluídas por não terem resposta, grupo ou unidade.\")
)
por_unidade <- if_else(
  amostra$equilibrado,
  paste(min(unidades$subamostras), \"em cada unidade\"),
  paste(\"de\", min(unidades$subamostras), \"a\", max(unidades$subamostras), \"por unidade\")
)
texto_amostra <- str_glue(
  \"A análise reuniu {amostra$unidades} unidades independentes (<<ROTULO_UNIDADE>>), \",
  \"distribuídas entre os {nrow(resumo)} grupos de <<ROTULO_GRUPOS>>, com \",
  \"{amostra$usadas} subamostras ({por_unidade}).{excluidas} \",
  \"A réplica é a unidade, e não a subamostra.\"
)")

  receita <- trocar_secao(receita, "# 8. Alerta", "# 9. Poder", "
# 7b. Os três caminhos. O modelo misto confere a conclusão; a ANOVA das
#     subamostras mostra o tamanho do erro da pseudorreplicação.
f_do_caminho <- function(i) {
  str_glue(\"*F*({caminhos$gl[i]}, {caminhos$gl_residuos[i]}) = {com_virgula(caminhos$f[i])}; \",
           \"{texto_p(caminhos$p[i])}\")
}
concordam     <- (caminhos$p[1] < alfa) == (caminhos$p[2] < alfa)
mesmo_numero  <- abs(caminhos$f[1] - caminhos$f[2]) < 0.005 * max(1, caminhos$f[1])
variancia_nula <- cci$valor == 0
motivo_misto <- case_when(
  variancia_nula ~
    paste0(\" Os números não coincidem porque a variância entre as unidades foi estimada em zero, \",
           \"e o erro do modelo misto passa a ser o das subamostras. O teste das médias não \",
           \"depende dessa estimativa, e por isso é ele que dá a conclusão.\"),
  !amostra$equilibrado ~
    paste0(\" Os números não coincidem porque as unidades têm números diferentes de subamostras: \",
           \"o modelo misto dá mais peso a quem tem mais, e nas médias cada unidade vale um voto.\"),
  .default = \"\"
)
texto_misto <- case_when(
  concordam & mesmo_numero ~
    paste0(\"O modelo misto, com a unidade como efeito aleatório, deu o mesmo resultado (\",
           f_do_caminho(2), \").\"),
  concordam ~
    paste0(\"O modelo misto, com a unidade como efeito aleatório, levou à mesma conclusão (\",
           f_do_caminho(2), \").\", motivo_misto),
  .default =
    paste0(\"O modelo misto, com a unidade como efeito aleatório, levou à conclusão contrária (\",
           f_do_caminho(2), \").\", motivo_misto)
)

# O p das subamostras costuma sair menor do que devia; quando as unidades
# quase não variam entre si, isso pode não acontecer, e a conta continua errada.
texto_pseudorreplicacao <- paste0(
  \"Se cada subamostra contasse como réplica, a ANOVA daria \", f_do_caminho(3), \". \",
  case_when(
    caminhos$p[3] < alfa & caminhos$p[1] >= alfa ~
      paste0(\"Haveria uma diferença significativa que as \", amostra$unidades, \" unidades não \",
             \"sustentam: é o erro da pseudorreplicação.\"),
    .default =
      paste0(\"Essa conta não se usa: ela trata \", amostra$usadas, \" subamostras como se fossem \",
             amostra$usadas, \" unidades independentes, e há \", amostra$unidades,
             \" (pseudorreplicação).\")
  )
)

texto_correlacao <- paste0(
  case_when(
    variancia_nula ~
      paste0(\"A variância entre as unidades do mesmo grupo foi estimada em zero (correlação \",
             \"intraclasse = 0,00; IC <<NIVEL>>% de \"),
    .default =
      paste0(\"Dentro dos grupos, \", com_virgula(100 * cci$valor, 0), \"% da variação está entre \",
             \"as unidades (correlação intraclasse = \", com_virgula(cci$valor), \"; IC <<NIVEL>>% de \")
  ),
  com_virgula(cci$ic_inf), \" a \", com_virgula(cci$ic_sup), \").\",
  if_else(variancia_nula,
          paste0(\" As médias das unidades não variaram mais do que se espera só pela variação das \",
                 \"subamostras. Isso não torna as subamostras independentes: com \", amostra$unidades,
                 \" unidades, a estimativa é imprecisa, e a réplica continua a ser a unidade.\"), \"\")
)

# 8. Alerta: o que pede cuidado antes de concluir.
p_levene  <- pressupostos$p[pressupostos$teste == \"Levene\"]
p_shapiro <- pressupostos$p[pressupostos$teste == \"Shapiro-Wilk\"]
desigual  <- max(unidades$subamostras) / min(unidades$subamostras)
texto_alerta <- case_when(
  !concordam ~
    paste0(\"As médias por unidade e o modelo misto não levaram à mesma conclusão: o resultado \",
           \"está no limite. Relate os dois, sem escolher o de menor *p*, e não trate a diferença \",
           \"como estabelecida nem como descartada.\"),
  !is.na(p_levene) & p_levene < alfa ~
    paste0(\"As variâncias das médias por unidade diferiram entre os grupos. Avalie uma \",
           \"transformação da resposta, ou resuma uma média por unidade e use a ANOVA de Welch.\"),
  p_shapiro < alfa ~
    paste0(\"Os resíduos das médias por unidade se afastaram da normalidade. Avalie o tamanho do \",
           \"desvio no gráfico Q-Q e, se for preciso, uma transformação da resposta.\"),
  .default =
    paste0(\"Os testes formais não detectaram os desvios examinados, mas, com \", amostra$unidades,
           \" unidades, eles detectam pouco: os gráficos e o delineamento continuam necessários.\")
)
texto_alerta <- paste0(
  texto_alerta,
  if_else(desigual >= 4,
          paste0(\" Os números de subamostras são muito desiguais (de \", min(unidades$subamostras),
                 \" a \", max(unidades$subamostras), \" por unidade): a média de uma unidade com poucas \",
                 \"subamostras é menos precisa, e diferenças reais ficam mais difíceis de detectar.\"), \"\"),
  if_else(min(resumo$n) == 2,
          \" Há grupo com só duas unidades: a variação entre elas é mal conhecida.\", \"\")
)")

  # O vocabulário: a réplica é a unidade.
  trocas <- c(
    "A análise de variância {efeito_global}" =
      "A análise de variância das médias por unidade {efeito_global}",
    "Pelo teste de Tukey," = "Pelo teste de Tukey, com as médias por unidade,",
    "\"O tamanho de efeito foi classificado" =
      "\"O tamanho de efeito, nas médias por unidade, foi classificado",
    "DP: desvio padrão; IC: intervalo de confiança \",\n  \"de <<NIVEL>>% da média.\"" =
      "n: unidades independentes. A média, o DP (desvio \",\n  \"padrão) e o IC (intervalo de confiança de <<NIVEL>>%) são os das médias por unidade.\"",
    "representam as médias dos grupos; os \",\n  \"pontos representam as observações individuais." =
      "representam as médias dos grupos; os \",\n  \"pontos grandes, a média de cada unidade (<<ROTULO_UNIDADE>>), e os pequenos, as suas subamostras.",
    "Os valores inscritos nas barras correspondem à média ± desvio \",\n  \"padrão (DP)." =
      "Os valores ao lado das barras correspondem à média ± desvio \",\n  \"padrão (DP) das médias por unidade.",
    "\"os desvios padrão dos grupos\"" = "\"os desvios padrão das médias por unidade\"",
    "Uma amostra maior daria mais segurança à conclusão." =
      "Mais unidades, e não mais subamostras em cada uma, dariam mais segurança à conclusão.",
    "\"Na amostra de {amostra$usadas} observações em {nrow(resumo)} grupos, {evidencia} \"" =
      "\"Com {amostra$unidades} unidades independentes em {nrow(resumo)} grupos, {evidencia} \"",
    "# 11. Todas as frases" =
      paste0("# 10b. A nota da tabela da ANOVA, com a conferência pelo modelo misto.\n",
             "#      A tabela não lê o itálico do Markdown: a nota vai sem os asteriscos.\n",
             "misto_sem_italico <- gsub(\"*\", \"\", f_do_caminho(2), fixed = TRUE)\n",
             "texto_nota_anova <- str_glue(\n",
             "  \"ANOVA das médias por unidade (<<ROTULO_UNIDADE>>): {amostra$unidades} unidades e \",\n",
             "  \"{amostra$usadas} subamostras. Pelo modelo misto, {misto_sem_italico}.\"\n",
             ")\n\n# 11. Todas as frases"),
    "  efeito       = texto_efeito," =
      paste0("  misto        = texto_misto,\n",
             "  correlacao   = texto_correlacao,\n",
             "  pseudorreplicacao = texto_pseudorreplicacao,\n",
             "  efeito       = texto_efeito,"),
    "  nota_tabela  = texto_nota_tabela," =
      "  nota_tabela  = texto_nota_tabela,\n  nota_anova   = texto_nota_anova,",
    "    avaliacao = case_when(p >= alfa ~" =
      "    avaliacao = case_when(is.na(p) ~ \"sem como testar, com menos de 3 unidades em algum grupo\",\n                          p >= alfa ~",
    "    frase = str_glue(\"{pressuposto}, pelo {teste} (estatística = \",\n                     \"{com_virgula(estatistica, 3)}; {texto_p(p)}): {avaliacao}.\")" =
      "    numeros = if_else(is.na(p), \"\", paste0(\" (estatística = \", com_virgula(estatistica, 3),\n                                            \"; \", texto_p(p), \")\")),\n    frase = str_glue(\"{pressuposto}, pelo {teste}{numeros}: {avaliacao}.\")"
  )
  for (trecho in names(trocas)) {
    if (!grepl(trecho, receita, fixed = TRUE)) {
      stop("Subamostras: trecho não encontrado nas frases da ANOVA: ", trecho, call. = FALSE)
    }
    receita <- gsub(trecho, trocas[[trecho]], receita, fixed = TRUE)
  }
  receita
})

# Os resíduos e o Q-Q são os da ANOVA das médias: um ponto por unidade.
receitas_residuos$subamostras <- trocar_trechos(receitas_residuos$anova, c(
  "# Resíduos e valores ajustados do modelo, ao lado de cada observação.\ndiagnostico <- <<RESULTADO>>$dados |>" =
    "# Resíduos e valores ajustados do modelo, ao lado de cada unidade.\ndiagnostico <- <<RESULTADO>>$unidades |>",
  "\"Faixas de alturas parecidas indicam variâncias parecidas entre os grupos.\"" =
    "\"Um ponto por unidade. Faixas parecidas: variâncias parecidas entre os grupos.\""
))
receitas_qq$subamostras <- trocar_trechos(receitas_qq$anova, c(
  "# Resíduos e valores ajustados do modelo, ao lado de cada observação.\ndiagnostico <- <<RESULTADO>>$dados |>" =
    "# Resíduos e valores ajustados do modelo, ao lado de cada unidade.\ndiagnostico <- <<RESULTADO>>$unidades |>",
  "\"Pontos perto da reta: resíduos compatíveis com a normal.\"" =
    "\"Um ponto por unidade. Pontos perto da reta: resíduos compatíveis com a normal.\""
))

# A tabela da ANOVA: o resíduo é a variação entre as unidades.
receitas_tabela_teste$subamostras <- trocar_trechos(receitas_tabela_teste$anova, c(
  "\"Resíduo\")," = "\"Entre unidades (resíduo)\"),"
))
receitas_tabela_resumo$subamostras <- trocar_trechos(receitas_tabela_resumo$anova, c(
  "# 2. Uma linha por grupo: n, média" = "# 2. Uma linha por grupo: unidades, subamostras, média",
  "            n,\n" = "            n,\n            Subamostras = subamostras,\n"
))


# Exibição no console ----------------------------------------------------------

# O relatório no console da ANOVA com subamostras.
imprimir_subamostras <- function(x) {
  linha_f <- x$anova[1, ]
  amostra <- x$amostra

  cat("\nComparação de médias com subamostras:", x$nomes$rotulo_resposta, "por",
      x$nomes$rotulo_grupos, "\n")
  cat(amostra$unidades, " unidades independentes (", x$nomes$rotulo_unidade, "), com ",
      amostra$usadas, " subamostras", sep = "")
  if (amostra$excluidas > 0) {
    cat(" (", amostra$excluidas, " de ", amostra$total,
        " linhas excluídas por falta de resposta, grupo ou unidade)", sep = "")
  }
  cat("\n")

  cat("\n# Resumo dos grupos (n: unidades; média e DP das médias por unidade)\n")
  print(x$resumo)

  cat("\n# ANOVA das médias por unidade\n")
  cat("F(", linha_f$gl, ", ", x$anova$gl[2], ") = ", formatar_numero(linha_f$f), "; ",
      formatar_p(linha_f$p, no_texto = TRUE), ": ",
      concluir_medias(linha_f$p, x$nomes$confianca), "\n", sep = "")

  cat("\n# Os três caminhos\n")
  print(x$caminhos)

  cat("\n# Onde está a variação, dentro dos grupos\n")
  print(x$variancias)
  cat("Correlação intraclasse: ", formatar_numero(x$cci$valor), " (",
      rotulo_ic(x$nomes$confianca), ": ", formatar_numero(x$cci$ic_inf), " a ",
      formatar_numero(x$cci$ic_sup), ")\n", sep = "")

  cat("\n# Pressupostos (nas médias por unidade)\n")
  print(x$pressupostos)

  cat("\n# Comparações de Tukey\n")
  print(x$pares)

  cat("\nPartes do resultado: $resumo $anova $caminhos $variancias $cci $pressupostos $pares",
      "$modelo $misto $amostra $unidades $dados\n")
}
