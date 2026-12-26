# =============================================================================
#  ClaRa: comparar dois fatores em parcelas subdivididas
# =============================================================================
#
#  comparar_fatores() com parcela =: o fator A foi aplicado à parcela inteira
#  (o tanque), e o fator B, às partes dela (as gaiolas dentro do tanque). São
#  dois tamanhos de unidade, e por isso dois erros:
#
#    - o fator A se testa com o erro entre parcelas: a réplica dele é a parcela;
#    - o fator B e a interação se testam com o erro entre subparcelas: eles se
#      comparam dentro da mesma parcela, e a diferença entre parcelas sai da conta.
#
#  O fatorial comum tem um erro só. Aqui ele estaria errado: contaria cada
#  subparcela como uma réplica do fator A.
#
#  Por que aov() com Error(), e não o modelo misto, dá a conclusão:
#    - com as parcelas completas, os dois testes são exatos, e o misto dá o mesmo
#      F, a não ser quando estima em zero a variância entre as parcelas; aí ele
#      junta os dois erros, e o aov() não;
#    - a tabela mostra os dois erros, um embaixo do outro, que é o que se quer ver.
#  A parcela sem alguma subparcela sai inteira do aov(). O modelo misto a
#  aproveita e confere a conclusão: se os dois discordarem, relatam-se os dois.
#
#  A conta é a mesma das medidas repetidas com um fator entre os indivíduos. A
#  diferença está no sorteio: as subparcelas são sorteadas dentro da parcela, e
#  os períodos ou as zonas de um recife, não. Por isso entram a esfericidade
#  (Mauchly) e o p corrigido por Greenhouse-Geisser, que confere o teste.
#
#  Aqui ficam a conferência da parcela, a receita da análise, as receitas das
#  funções para qualquer análise e o relatório no console.
# =============================================================================


# A parcela --------------------------------------------------------------------

# Confere a coluna da parcela: cada uma num nível só do fator A (e num bloco
# só), com uma medida de cada nível do fator B, e pelo menos duas parcelas
# completas em cada nível de A.
conferir_parcela <- function(dados, coluna_resposta, coluna_a, coluna_b, coluna_parcela, blocos) {
  if (!is.element(coluna_parcela, names(dados))) {
    stop("Coluna não encontrada nos dados: ", coluna_parcela, call. = FALSE)
  }
  colunas  <- c(coluna_resposta, coluna_a, coluna_b, coluna_parcela, blocos)
  validas  <- dados[stats::complete.cases(dados[colunas]), , drop = FALSE]
  parcela  <- as.character(validas[[coluna_parcela]])
  fator_a  <- as.character(validas[[coluna_a]])
  fator_b  <- as.character(validas[[coluna_b]])

  # Quantos níveis de cada fator (e quantos blocos) cada parcela tem.
  niveis_por_parcela <- function(coluna) rowSums(table(parcela, coluna) > 0)
  niveis_a <- niveis_por_parcela(fator_a)
  niveis_b <- niveis_por_parcela(fator_b)
  no_bloco <- if (is.null(blocos)) niveis_a * 0 + 1 else
    niveis_por_parcela(as.character(validas[[blocos]]))
  listar   <- function(quais) paste0(toString(utils::head(names(quais)[quais], 3)),
                                     if (sum(quais) > 3) "...")

  vezes     <- table(parcela, fator_b)
  repetidas <- rowSums(vezes > 1) > 0
  completas <- rownames(vezes)[rowSums(vezes > 0) == ncol(vezes)]
  # Parcelas completas em cada nível do fator A.
  por_nivel <- table(factor(fator_a[!duplicated(parcela)], levels = unique(fator_a)),
                     is.element(parcela[!duplicated(parcela)], completas))
  por_nivel <- if (is.element("TRUE", colnames(por_nivel))) por_nivel[, "TRUE"] else
    stats::setNames(rep(0L, nrow(por_nivel)), rownames(por_nivel))
  poucas    <- names(por_nivel)[por_nivel < 2]

  codigo_unico <- paste0("Se são parcelas diferentes com o mesmo código, como o tanque 1 de ",
                         "cada tratamento, crie um código único, com mutate() e paste().")
  problema <- dplyr::case_when(
    make.names(coluna_parcela) != coluna_parcela ~
      "Use nomes de coluna sem espaços nem símbolos, como id_tanque. Renomeie com rename().",
    is.element(coluna_parcela, c(coluna_resposta, coluna_a, coluna_b, blocos)) ~
      paste0("A parcela precisa de uma coluna própria, diferente da resposta, dos fatores e do ",
             "bloco. Se a planilha não a tem, crie com mutate(), juntando o bloco e o fator A ",
             "com paste()."),
    all(niveis_b == 1) && any(niveis_a > 1) ~
      paste0("Os fatores parecem trocados: em cada parcela, ", coluna_b, " tem um nível só, e ",
             coluna_a, " muda. O fator da parcela vai em fator_a, e o da subparcela, em fator_b."),
    all(niveis_b == 1) ~
      paste0("Cada parcela tem um nível só de ", coluna_b, ": não há subparcelas. Os dois fatores ",
             "foram aplicados à parcela inteira, e a análise é o fatorial: tire parcela =. Se há ",
             "várias medidas na mesma parcela, resuma antes uma média por parcela."),
    any(niveis_a > 1) ~
      paste0("Há parcela com mais de um nível de ", coluna_a, " (", listar(niveis_a > 1), "). ",
             codigo_unico, " Se os dois fatores mudam dentro da mesma parcela, ela é um bloco: ",
             "use blocos = e tire parcela =."),
    any(no_bloco > 1) ~
      paste0("Há parcela em mais de um bloco (", listar(no_bloco > 1), "). ", codigo_unico),
    any(repetidas) ~
      paste0("Há mais de uma medida da mesma subparcela (parcela ", listar(repetidas), "). ",
             "Resuma antes, com group_by() e summarise(), para ficar um valor por parcela e nível ",
             "de ", coluna_b, "."),
    length(poucas) > 0 ~
      paste0("São precisas pelo menos 2 parcelas completas, com os ", ncol(vezes), " níveis de ",
             coluna_b, ", em cada nível de ", coluna_a, ", e faltam em: ", toString(poucas),
             ". Quem não tem alguma das subparcelas sai da análise. Se for o caso, tire esse ",
             "nível com filter() e diga isso no texto."),
    .default = "nenhum"
  )
  if (problema != "nenhum") stop(problema, call. = FALSE)

  # Sem variação entre as parcelas ou dentro delas, não há erro para os testes.
  usadas <- validas[is.element(parcela, completas), , drop = FALSE]
  y      <- usadas[[coluna_resposta]]
  id     <- as.character(usadas[[coluna_parcela]])
  a      <- as.character(usadas[[coluna_a]])
  bloco  <- if (is.null(blocos)) rep("todos", nrow(usadas)) else as.character(usadas[[blocos]])
  medias <- stats::ave(y, id)
  # O erro entre subparcelas: o que sobra da resposta sem a parcela e a combinação.
  dentro <- y - medias - stats::ave(y, a, as.character(usadas[[coluna_b]])) + stats::ave(y, a)
  # O erro entre parcelas: as médias delas, com o bloco e o fator A.
  uma    <- !duplicated(id)
  termos <- if (length(unique(bloco)) > 1) medias[uma] ~ bloco[uma] + a[uma] else medias[uma] ~ a[uma]
  entre  <- stats::lm(termos)
  if (stats::df.residual(entre) < 2) {
    stop("Faltam parcelas: descontados os blocos e o fator A, não sobram graus de liberdade ",
         "para o erro entre parcelas. São precisos mais blocos ou mais parcelas.", call. = FALSE)
  }
  minimo <- 1e-10 * max(1, abs(y))
  if (max(abs(dentro)) <= minimo || max(abs(stats::residuals(entre))) <= minimo) {
    stop("Não há variação ", if (max(abs(dentro)) <= minimo) "dentro das parcelas" else
      "entre as parcelas do mesmo tratamento", ": sem ela, não há erro para os testes. Confira ",
      "se os valores não foram copiados de uma linha para outra.", call. = FALSE)
  }
}


# A análise --------------------------------------------------------------------

# Faz a análise em parcelas subdivididas; comparar_fatores() chama esta função
# quando recebe parcela =.
comparar_fatores_parcelas <- function(dados, nome_dados, coluna_resposta, coluna_a, coluna_b,
                                      coluna_parcela, controle, rotulos, confianca,
                                      mostrar_codigo) {

  conferir_parcela(dados, coluna_resposta, coluna_a, coluna_b, coluna_parcela, controle$blocos)

  # Trocamos os marcadores da receita pelos nomes desta análise. Sem blocos,
  # os trechos do controle ficam vazios.
  receita <- preencher_receita(receitas_medias$parcelas_subdivididas, c(
    list(TITULO_MODELO = titulos_parcelas[[controle$delineamento]]),
    controle$marcadores,
    list(
      FILTRO_CONTROLE  = "",
      FATORES_CONTROLE = "",
      TERMOS_CONTROLE  = "",
      DADOS     = nome_dados,
      RESPOSTA  = coluna_resposta,
      FATOR_A   = coluna_a,
      FATOR_B   = coluna_b,
      COLUNAS_PARCELA = paste(c(controle$blocos, coluna_a, coluna_parcela), collapse = ", "),
      PARCELA   = coluna_parcela,
      CONFIANCA = confianca,
      ALFA      = 1 - confianca,
      QUANTIL   = 1 - (1 - confianca) / 2
    )
  ))

  # Rodamos a receita, mostrando o código antes, se o aluno pediu.
  resultado <- executar_receita(
    receita        = receita,
    objetos        = rlang::set_names(list(dados), nome_dados),
    pacotes        = pacotes_medias$parcelas_subdivididas,
    mostrar_codigo = mostrar_codigo
  )

  # Anotamos no resultado o que foi analisado; as outras funções vão precisar.
  resultado$nomes <- c(
    list(dados = nome_dados, resposta = coluna_resposta, grupos = coluna_a,
         fator_a = coluna_a, fator_b = coluna_b, parcela = coluna_parcela),
    rotulos,
    list(confianca = confianca, analise = "parcelas_subdivididas",
         delineamento = controle$delineamento, blocos = controle$blocos)
  )

  structure(resultado, class = "clara_fatores")
}

# O passo do modelo, conforme o delineamento das parcelas.
titulos_parcelas <- list(
  dic = paste(
    "O teste: a ANOVA com dois erros. Error(<<PARCELA>>) separa a variação",
    "entre as parcelas da variação dentro delas. <<FATOR_A>> se testa com o erro",
    "entre parcelas; <<FATOR_B>> e a interação, com o erro entre subparcelas.",
    sep = "\n#    "
  ),
  dbc = paste(
    "O teste: a ANOVA com dois erros, com as parcelas em blocos. Error(<<PARCELA>>)",
    "separa a variação entre as parcelas da variação dentro delas, e o bloco sai do",
    "erro entre parcelas. <<FATOR_A>> se testa com esse erro; <<FATOR_B>> e a",
    "interação, com o erro entre subparcelas.",
    sep = "\n#    "
  )
)


# A receita da análise ---------------------------------------------------------

# As comparações são as do fatorial (a mesma função, o mesmo desdobramento),
# com o erro certo em cada uma: o trecho vem da receita dele.
trecho_comparacoes_parcelas <- local({
  receita <- receitas_medias$fatorial
  inicio  <- regexpr("# 5. Uma função para não repetir", receita, fixed = TRUE)
  fim     <- regexpr("# 7. Tudo junto", receita, fixed = TRUE)
  if (inicio < 0 || fim < inicio) stop("Parcelas subdivididas: receita do fatorial mudou.", call. = FALSE)
  trocar_trechos(substr(receita, inicio, fim - 1), c(
    "# 5. Uma função para não repetir o mesmo passo:" =
      "# 10. Uma função para não repetir o mesmo passo:",
    "#    como ela já foi testada, o suppressMessages() cala esse lembrete." =
      paste0("#    como ela já foi testada, o suppressMessages() cala esse lembrete.\n",
             "#    gl são os graus de liberdade do erro das diferenças; gl_media, os do\n",
             "#    intervalo de cada média."),
    "comparar <- function(fator, dentro = NULL) {" =
      "comparar <- function(fator, dentro = NULL, gl, gl_media = gl) {",
    "  medias_modelo <- emmeans(modelo, specs = fator, by = dentro, level = <<CONFIANCA>>) |>\n    suppressMessages()" =
      paste0("  estimar <- function(gl) {\n",
             "    emmeans(erro_unico, specs = fator, by = dentro, level = <<CONFIANCA>>,\n",
             "            vcov. = covariancia, df = gl) |>\n",
             "      suppressMessages()\n",
             "  }"),
    "summary(medias_modelo) |>" = "summary(estimar(gl_media)) |>",
    "pairs(medias_modelo, adjust = \"tukey\") |>" = "pairs(estimar(gl), adjust = \"tukey\") |>",
    "# 6. A interação decide" = "# 11. A interação decide",
    "  a_dentro_de_b <- comparar(\"<<FATOR_A>>\", dentro = \"<<FATOR_B>>\")" =
      paste0("  # A primeira compara parcelas diferentes, com o erro combinado; a segunda,\n",
             "  # partes da mesma parcela, com o erro entre subparcelas.\n",
             "  a_dentro_de_b <- comparar(\"<<FATOR_A>>\", dentro = \"<<FATOR_B>>\", gl = gl_combinado)"),
    "comparar(\"<<FATOR_B>>\", dentro = \"<<FATOR_A>>\")" =
      "comparar(\"<<FATOR_B>>\", dentro = \"<<FATOR_A>>\",\n                            gl = gl_subparcela, gl_media = gl_combinado)",
    "  so_a <- comparar(\"<<FATOR_A>>\")\n  so_b <- comparar(\"<<FATOR_B>>\")" =
      paste0("  # <<FATOR_A>> se compara com o erro entre parcelas; <<FATOR_B>>, com o erro\n",
             "  # entre subparcelas.\n",
             "  so_a <- comparar(\"<<FATOR_A>>\", gl = gl_parcela)\n",
             "  so_b <- comparar(\"<<FATOR_B>>\", gl = gl_subparcela, gl_media = gl_combinado)")
  ))
})

receitas_medias$parcelas_subdivididas <- paste0("
# 1. As medidas da análise: só as linhas completas. O droplevels() tira da
#    lista os níveis sem dados.
dados_validos <- <<DADOS>> |>
  filter(!is.na(<<RESPOSTA>>), !is.na(<<FATOR_A>>), !is.na(<<FATOR_B>>),
         !is.na(<<PARCELA>>)<<FILTRO_CONTROLE>>) |>
  mutate(<<FATOR_A>> = factor(<<FATOR_A>>),
         <<FATOR_B>> = factor(<<FATOR_B>>),
         <<PARCELA>> = factor(<<PARCELA>>)<<FATORES_CONTROLE>>) |>
  droplevels()

# <<FATOR_B>> se compara dentro da parcela; por isso, a parcela sem alguma das
# subparcelas sai inteira. A tabela diz quais saíram e quantas medidas tinham.
incompletas <- dados_validos |>
  group_by(<<PARCELA>>) |>
  summarise(medidas = n()) |>
  filter(medidas < nlevels(dados_validos$<<FATOR_B>>))

dados_analise <- dados_validos |>
  anti_join(incompletas, by = \"<<PARCELA>>\") |>
  droplevels()

# Uma média por parcela: é com elas que <<FATOR_A>> se compara.
parcelas <- dados_analise |>
  group_by(<<COLUNAS_PARCELA>>) |>
  summarise(media_parcela = mean(<<RESPOSTA>>), .groups = \"drop\")

# Quantas linhas e quantas parcelas havia, e quantas entraram.
amostra <- tibble(
  total               = nrow(<<DADOS>>),
  usadas              = nrow(dados_analise),
  excluidas           = total - usadas,
  parcelas            = nrow(parcelas),
  parcelas_excluidas  = nrow(incompletas)
)

# 2. Resumo de cada combinação dos dois fatores.
resumo <- dados_analise |>
  group_by(<<FATOR_A>>, <<FATOR_B>>) |>
  summarise(
    n      = n(),
    media  = mean(<<RESPOSTA>>),
    dp     = sd(<<RESPOSTA>>),
    ep     = dp / sqrt(n),
    ic_inf = media - qt(<<QUANTIL>>, df = n - 1) * ep,
    ic_sup = media + qt(<<QUANTIL>>, df = n - 1) * ep,
    .groups = \"drop\"
  )

# 3. <<TITULO_MODELO>>
modelo <- aov(<<RESPOSTA>> ~ <<TERMOS_CONTROLE>> <<FATOR_A>> * <<FATOR_B>> + Error(<<PARCELA>>),
              data = dados_analise)

anova <- modelo |>
  tidy() |>
  transmute(
    fonte = case_when(term != \"Residuals\"     ~ term,
                      stratum == \"<<PARCELA>>\" ~ \"Erro entre parcelas\",
                      .default              = \"Erro entre subparcelas\"),
    gl    = df,
    sq    = sumsq,
    qm    = meansq,
    f     = statistic,
    p     = p.value
  )

# 4. Os dois erros, com o coeficiente de variação (CV, em %) de cada um. As
#    diferenças de <<FATOR_A>> dentro de um nível de <<FATOR_B>> misturam os dois:
#    o erro combinado é a média deles, com os graus de liberdade de Satterthwaite.
erro_parcela    <- anova |> filter(fonte == \"Erro entre parcelas\")
erro_subparcela <- anova |> filter(fonte == \"Erro entre subparcelas\")
gl_parcela      <- erro_parcela$gl
gl_subparcela   <- erro_subparcela$gl
b               <- nlevels(dados_analise$<<FATOR_B>>)

qm_combinado <- (erro_parcela$qm + (b - 1) * erro_subparcela$qm) / b
gl_combinado <- qm_combinado^2 /
  ((erro_parcela$qm / b)^2 / gl_parcela + ((b - 1) * erro_subparcela$qm / b)^2 / gl_subparcela)

erros <- tibble(
  erro    = c(\"entre parcelas\", \"entre subparcelas\", \"combinado\"),
  gl      = c(gl_parcela, gl_subparcela, gl_combinado),
  qm      = c(erro_parcela$qm, erro_subparcela$qm, qm_combinado),
  cv      = c(100 * sqrt(qm[1:2]) / mean(dados_analise$<<RESPOSTA>>), NA),
  serve_a = c(\"<<FATOR_A>>\", \"<<FATOR_B>> e a interação\",
              \"<<FATOR_A>> dentro de cada nível de <<FATOR_B>>\")
)

# 5. A conferência: o modelo misto, com a parcela como efeito aleatório. Ele
#    aproveita também as parcelas incompletas. Com elas, a ordem dos fatores
#    importa: cada um é lido no modelo em que entra depois do outro.
misto <- lme(<<RESPOSTA>> ~ <<TERMOS_CONTROLE>> <<FATOR_B>> + <<FATOR_A>> + <<FATOR_A>>:<<FATOR_B>>,
             random = ~ 1 | <<PARCELA>>, data = dados_validos)
outra_ordem <- lme(<<RESPOSTA>> ~ <<TERMOS_CONTROLE>> <<FATOR_A>> + <<FATOR_B>> + <<FATOR_A>>:<<FATOR_B>>,
                   random = ~ 1 | <<PARCELA>>, data = dados_validos)
testes_misto <- bind_rows(
  as_tibble(anova(misto)[\"<<FATOR_A>>\", ]),
  as_tibble(anova(outra_ordem)[c(\"<<FATOR_B>>\", \"<<FATOR_A>>:<<FATOR_B>>\"), ])
)

# 6. O erro: o fatorial comum, com um erro só. Os testes dele não servem para
#    concluir; estão aqui para se ver quanto mudam.
erro_unico   <- aov(<<RESPOSTA>> ~ <<TERMOS_CONTROLE>> <<FATOR_A>> * <<FATOR_B>>, data = dados_analise)
testes_unico <- Anova(erro_unico, type = 2) |> tidy()

fontes  <- c(\"<<FATOR_A>>\", \"<<FATOR_B>>\", \"<<FATOR_A>>:<<FATOR_B>>\")
do_aov  <- anova[match(fontes, anova$fonte), ]
do_unico <- testes_unico[match(fontes, testes_unico$term), ]

caminhos <- tibble(
  caminho = rep(c(\"dois erros\", \"modelo misto\", \"um erro só\"), each = 3),
  fonte   = rep(fontes, times = 3),
  f       = c(do_aov$f, testes_misto$`F-value`, do_unico$statistic),
  gl      = c(do_aov$gl, testes_misto$numDF, do_unico$df),
  gl_erro = c(gl_parcela, gl_subparcela, gl_subparcela, testes_misto$denDF,
              rep(df.residual(erro_unico), 3)),
  p       = c(do_aov$p, testes_misto$`p-value`, do_unico$p.value),
  uso     = rep(c(\"a conclusão\", \"a conferência\", \"errado: ignora as parcelas\"), each = 3)
)

# 7. Os resíduos de cada erro: o das parcelas vem das médias por parcela; o das
#    subparcelas é o que sobra dentro de cada uma.
modelo_parcelas    <- lm(media_parcela ~ <<TERMOS_CONTROLE>> <<FATOR_A>>, data = parcelas)
modelo_subparcelas <- lm(<<RESPOSTA>> ~ <<PARCELA>> + <<FATOR_A>>:<<FATOR_B>>, data = dados_analise)

residuos <- bind_rows(
  parcelas |>
    transmute(erro = \"entre parcelas\", <<PARCELA>>, <<FATOR_A>>,
              ajustado = fitted(modelo_parcelas), residuo = residuals(modelo_parcelas)),
  dados_analise |>
    transmute(erro = \"entre subparcelas\", <<PARCELA>>, <<FATOR_A>>,
              ajustado = fitted(modelo_subparcelas), residuo = residuals(modelo_subparcelas))
)
res_parcela    <- residuos |> filter(erro == \"entre parcelas\")
res_subparcela <- residuos |> filter(erro == \"entre subparcelas\")

# 8. Pressupostos dos dois erros: normalidade e igualdade das variâncias entre
#    os níveis de <<FATOR_A>>. O Levene compara o tamanho dos resíduos, sem o sinal.
#    Os da mesma parcela dependem uns dos outros; por isso, entre subparcelas
#    ele usa um valor por parcela, a média deles. Pede 3 parcelas em cada nível.
sem_teste <- tibble(statistic = NA_real_, p.value = NA_real_)
poucas_parcelas <- min(table(parcelas$<<FATOR_A>>)) < 3

levene_parcela <- if (poucas_parcelas) sem_teste else
  leveneTest(residuo ~ <<FATOR_A>>, data = res_parcela) |> tidy()

desvios <- res_subparcela |>
  group_by(<<PARCELA>>, <<FATOR_A>>) |>
  summarise(desvio = mean(abs(residuo)), .groups = \"drop\")
levene_subparcela <- if (poucas_parcelas) sem_teste else
  lm(desvio ~ <<FATOR_A>>, data = desvios) |> glance()

#    Esfericidade: as diferenças entre dois níveis de <<FATOR_B>> variam o mesmo
#    tanto, seja qual for o par? O sorteio das subparcelas a garante; sem ele
#    (períodos, profundidades), é preciso conferir. Com dois níveis, há uma
#    diferença só, e não há o que conferir.
medidas <- dados_analise |>
  select(<<PARCELA>>, <<FATOR_A>>, <<FATOR_B>>, <<RESPOSTA>>) |>
  pivot_wider(names_from = <<FATOR_B>>, values_from = <<RESPOSTA>>)
por_parcela <- lm(as.matrix(select(medidas, -<<PARCELA>>, -<<FATOR_A>>)) ~ medidas$<<FATOR_A>>)
mauchly <- if (b > 2 && df.residual(por_parcela) >= b) {
  mauchly.test(por_parcela, X = ~ 1) |> tidy()
} else {
  sem_teste
}

testes <- bind_rows(
  shapiro.test(res_parcela$residuo) |> tidy(),
  shapiro.test(res_subparcela$residuo) |> tidy(),
  levene_parcela,
  levene_subparcela,
  mauchly
)

pressupostos <- tibble(
  pressuposto = c(\"Normalidade, entre parcelas\", \"Normalidade, entre subparcelas\",
                  \"Homogeneidade, entre parcelas\", \"Homogeneidade, entre subparcelas\",
                  \"Esfericidade\"),
  teste       = c(\"Shapiro-Wilk\", \"Shapiro-Wilk\", \"Levene\", \"Levene\", \"Mauchly\"),
  estatistica = unname(testes$statistic),
  p           = unname(testes$p.value)
) |>
  mutate(leitura = case_when(
    is.na(p) & teste == \"Mauchly\" & b == 2 ~ \"não se aplica: há só duas subparcelas por parcela\",
    is.na(p)               ~ \"sem como testar: há poucas parcelas\",
    p >= <<ALFA>>              ~ \"sem evidência contra o pressuposto\",
    teste == \"Mauchly\"     ~ \"pressuposto rejeitado: veja o p corrigido\",
    .default               = \"pressuposto rejeitado: interpretar com cautela\"
  ))

#    Greenhouse-Geisser: os graus de liberdade são multiplicados pelo épsilon (1 é
#    a esfericidade perfeita). O p corrigido confere o teste das subparcelas.
covariancias <- crossprod(residuals(por_parcela)) / df.residual(por_parcela)
centradas    <- covariancias + mean(covariancias) -
  outer(rowMeans(covariancias), rowMeans(covariancias), \"+\")
epsilon      <- sum(diag(centradas))^2 / ((b - 1) * sum(centradas^2))

esfericidade <- anova |>
  filter(fonte %in% fontes[2:3]) |>
  transmute(fonte, f, epsilon = epsilon, p,
            p_corrigido = pf(f, epsilon * gl, epsilon * gl_subparcela, lower.tail = FALSE))

# 9. O erro certo em cada comparação. As médias são as do fatorial comum; o que
#    muda é a incerteza delas. A matriz abaixo parte cada coluna do modelo em
#    duas: o que muda de uma parcela para outra leva o erro entre parcelas, e o
#    que muda dentro da parcela, o erro entre subparcelas.
colunas     <- model.matrix(erro_unico)
entre       <- apply(colunas, 2, function(coluna) ave(coluna, dados_analise$<<PARCELA>>))
dentro      <- colunas - entre
inversa     <- solve(crossprod(colunas))
covariancia <- inversa %*%
  (erro_parcela$qm * crossprod(entre) + erro_subparcela$qm * crossprod(dentro)) %*%
  inversa

", trecho_comparacoes_parcelas, "# 12. Tudo junto, numa lista com partes nomeadas.
list(
  resumo       = resumo,
  principais   = principais,
  anova        = anova,
  erros        = erros,
  interacao_significativa = interacao_significativa,
  caminhos     = caminhos,
  pressupostos = pressupostos,
  esfericidade = esfericidade,
  pares        = pares,
  modelo       = modelo,
  misto        = misto,
  amostra      = amostra,
  incompletas  = incompletas,
  parcelas     = parcelas,
  residuos     = residuos,
  dados        = dados_analise
)")

pacotes_medias$parcelas_subdivididas <- c("dplyr", "tidyr", "broom", "car", "nlme", "emmeans",
                                          "multcompView")


# As receitas para qualquer análise --------------------------------------------

# Os marcadores próprios das parcelas (ver marcadores_da_analise()).
marcadores_parcela <- function(resultado) {
  if (is.null(resultado$nomes$parcela)) return(list())
  list(PARCELA        = resultado$nomes$parcela,
       ROTULO_PARCELA = resultado$nomes$rotulo_parcela)
}

# Tamanho de efeito: η² parcial, sobre o erro de cada teste, e η² generalizado,
# sobre os dois erros juntos.
receitas_efeito$parcelas_subdivididas <- "
# Tamanho de efeito de cada fator e da interação, com intervalo de confiança.
# Parcial: cada efeito é medido sobre o erro do seu próprio teste. Como os erros
# são dois, o parcial de <<FATOR_A>> não se compara com o de <<FATOR_B>>.
# Generalizado: todos são medidos sobre os dois erros juntos, e por isso se
# comparam entre si. alternative = \"two.sided\" dá um intervalo com os dois limites.
fontes  <- c(\"<<FATOR_A>>\", \"<<FATOR_B>>\", \"<<FATOR_A>>:<<FATOR_B>>\")
parcial <- eta_squared(<<RESULTADO>>$modelo, partial = TRUE,
                       ci = <<CONFIANCA>>, alternative = \"two.sided\")
geral   <- eta_squared(<<RESULTADO>>$modelo, generalized = TRUE,
                       ci = <<CONFIANCA>>, alternative = \"two.sided\")
parcial <- parcial[match(fontes, parcial$Parameter), ]
geral   <- geral[match(fontes, geral$Parameter), ]

tibble(
  efeito = rep(c(\"<<ROTULO_FATOR_A>>\", \"<<ROTULO_FATOR_B>>\",
                 \"<<ROTULO_FATOR_A>> × <<ROTULO_FATOR_B>>\"), times = 2),
  medida = rep(c(\"η² parcial\", \"η² generalizado\"), each = 3),
  valor  = c(parcial$Eta2_partial, geral$Eta2_generalized),
  ic_inf = c(parcial$CI_low, geral$CI_low),
  ic_sup = c(parcial$CI_high, geral$CI_high)
) |>
  mutate(leitura = case_when(
    valor < 0.01 ~ \"muito pequeno\",
    valor < 0.06 ~ \"pequeno\",
    valor < 0.14 ~ \"médio\",
    .default     = \"grande\"
  ))"

# As frases: as do fatorial, com o erro de cada teste, a conferência pelo modelo
# misto e o engano do erro único.
receitas_textos$parcelas_subdivididas <- local({
  receita <- receitas_textos$fatorial

  receita <- trocar_trechos(receita, c(
    "gl_residuos  <- anova |> filter(fonte == \"Resíduos\") |> pull(gl)" =
      paste0("caminhos     <- <<RESULTADO>>$caminhos\n",
             "erros        <- <<RESULTADO>>$erros\n",
             "esfericidade <- <<RESULTADO>>$esfericidade\n",
             "incompletas  <- <<RESULTADO>>$incompletas"),
    "# O F de uma linha da tabela da ANOVA, como se escreve no texto." =
      "# O F de cada termo, com os graus de liberdade do erro que o testa.",
    "texto_f  <- function(termo) {\n  linha <- linha_de(termo)\n" =
      paste0("texto_f  <- function(termo, conta = \"dois erros\") {\n",
             "  linha <- caminhos |> filter(caminho == conta, fonte == termo)\n"),
    "linha$gl, \", \", gl_residuos, \") = \"" = "linha$gl, \", \", linha$gl_erro, \") = \""
  ))

  receita <- trocar_secao(receita, "# 3. A amostra", "# 4. A ANOVA", "
# 3. A amostra: quantas parcelas e subparcelas, e o que ficou de fora.
combinacoes <- paste0(nrow(resumo), \" combinações de <<ROTULO_FATOR_A>> e <<ROTULO_FATOR_B>> (\",
                      n_distinct(resumo$<<FATOR_A>>), \" × \", n_distinct(resumo$<<FATOR_B>>), \")\")
nomes_fora <- as.character(incompletas$<<PARCELA>>)
lista_fora <- paste0(toString(head(nomes_fora, 6)), if_else(length(nomes_fora) > 6, \"...\", \"\"))
fora_por_parcela <- case_when(
  amostra$parcelas_excluidas == 0 ~ \"\",
  amostra$parcelas_excluidas == 1 ~
    paste0(\" Uma parcela não tinha todas as subparcelas e saiu inteira (\", lista_fora, \").\"),
  .default = paste0(\" \", amostra$parcelas_excluidas,
                    \" parcelas não tinham todas as subparcelas e saíram inteiras (\", lista_fora, \").\")
)
sem_valor <- amostra$excluidas - sum(incompletas$medidas)
fora_por_linha <- case_when(
  sem_valor == 0 ~ \"\",
  sem_valor == 1 ~ \" Uma linha não tinha resposta, fator ou parcela.\",
  .default = paste0(\" \", sem_valor, \" linhas não tinham resposta, fator ou parcela.\")
)
texto_amostra <- paste0(
  \"A análise reuniu \", amostra$parcelas, \" parcelas (<<ROTULO_PARCELA>>), cada uma com \",
  n_distinct(resumo$<<FATOR_B>>), \" subparcelas, num total de \", amostra$usadas,
  \" observações nas \", combinacoes, \".\", fora_por_parcela, fora_por_linha,
  \" A réplica de <<ROTULO_FATOR_A>> é a parcela; a de <<ROTULO_FATOR_B>>, a subparcela.\"
)")

  receita <- trocar_trechos(receita, c(
    "teve <- function(termo)" =
      paste0("dois_erros <- paste0(\" <<ROTULO_FATOR_A>> foi testado com o erro entre parcelas; \",\n",
             "                     \"<<ROTULO_FATOR_B>> e a interação, com o erro entre subparcelas.\")\n",
             "teve <- function(termo)"),
    "\"outro (desdobramento).\")," = "\"outro (desdobramento).\", dois_erros),",
    "\" (\", texto_f(termo_b), \").\")\n)\n\n# 5." =
      "\" (\", texto_f(termo_b), \").\", dois_erros)\n)\n\n# 5.",
    "# 5. Tamanho de efeito (η² parcial), com a leitura de Cohen." =
      "# 5. Tamanho de efeito (η² parcial, cada um sobre o seu erro), com a leitura de Cohen.",
    "efeitos <- anova |> filter(fonte %in% c(termo_a, termo_b, termo_ab))" =
      "efeitos <- caminhos |> filter(caminho == \"dois erros\")",
    "F_to_eta2(efeitos$f, efeitos$gl, gl_residuos)" = "F_to_eta2(efeitos$f, efeitos$gl, efeitos$gl_erro)",
    "\"As comparações foram feitas pelo teste de Tukey, com o erro do experimento.\"," =
      paste0("paste0(\"As comparações foram feitas pelo teste de Tukey. Entre os níveis de \",\n",
             "           \"<<ROTULO_FATOR_A>>, que estão em parcelas diferentes, com o erro combinado \",\n",
             "           \"(parcelas e subparcelas); entre os de <<ROTULO_FATOR_B>>, que estão na mesma \",\n",
             "           \"parcela, com o erro entre subparcelas.\"),"),
    "\"As comparações foram feitas pelo teste de Tukey, com as médias de cada fator.\"," =
      paste0("paste0(\"As comparações foram feitas pelo teste de Tukey, com as médias de cada \",\n",
             "           \"fator e o erro do teste de cada um.\"),")
  ))

  receita <- trocar_secao(receita, "# 6d. A nota da tabela da ANOVA", "# 7. Pressupostos", "
# 6d. A nota da tabela da ANOVA: o que cada erro testa e o CV de cada um.
texto_nota_anova <- paste0(
  \"O erro entre parcelas testa <<ROTULO_FATOR_A>>; o erro entre subparcelas testa \",
  \"<<ROTULO_FATOR_B>> e a interação. Coeficiente de variação (CV): \",
  com_virgula(erros$cv[1], 1), \"% entre parcelas e \", com_virgula(erros$cv[2], 1),
  \"% entre subparcelas.\"
)

# 6e. A conferência pelo modelo misto.
do_caminho <- function(conta) caminhos |> filter(caminho == conta)
certo <- do_caminho(\"dois erros\")
misto <- do_caminho(\"modelo misto\")
unico <- do_caminho(\"um erro só\")
nomes_fontes <- c(\"<<ROTULO_FATOR_A>>\", \"<<ROTULO_FATOR_B>>\", \"interação\")
discorda     <- (certo$p < alfa) != (misto$p < alfa)
mesmo_numero <- all(abs(certo$f - misto$f) < 0.005 * pmax(1, certo$f))
numeros_misto <- paste0(\"<<ROTULO_FATOR_A>>: \", texto_f(termo_a, \"modelo misto\"),
                        \"; <<ROTULO_FATOR_B>>: \", texto_f(termo_b, \"modelo misto\"),
                        \"; interação: \", texto_f(termo_ab, \"modelo misto\"))
motivo_misto <- case_when(
  mesmo_numero ~ \"\",
  amostra$parcelas_excluidas > 0 ~
    paste0(\" Os números não coincidem porque ele aproveita também as parcelas incompletas (\",
           amostra$parcelas_excluidas, \"), que a ANOVA deixa de fora.\"),
  .default =
    paste0(\" Os números não coincidem porque ele estimou em zero a variância entre as parcelas \",
           \"e juntou os dois erros; a ANOVA os mantém separados, e por isso é ela que dá a conclusão.\")
)
texto_misto <- case_when(
  mesmo_numero ~
    paste0(\"O modelo misto, com a parcela como efeito aleatório, deu o mesmo resultado.\"),
  !any(discorda) ~
    paste0(\"O modelo misto, com a parcela como efeito aleatório, levou às mesmas conclusões (\",
           numeros_misto, \").\", motivo_misto),
  .default =
    paste0(\"O modelo misto, com a parcela como efeito aleatório, levou a outra conclusão em \",
           paste(nomes_fontes[discorda], collapse = \" e \"), \" (\", numeros_misto, \").\", motivo_misto)
)

# 6f. O engano: o fatorial comum, com um erro só.
muda <- (certo$p < alfa) != (unico$p < alfa)
texto_erro_unico <- paste0(
  \"Com um erro só, como no fatorial comum, <<ROTULO_FATOR_A>> teria \",
  texto_f(termo_a, \"um erro só\"), \", no lugar de \", texto_f(termo_a), \". \",
  case_when(
    certo$p[1] >= alfa & unico$p[1] < alfa ~
      paste0(\"Haveria um efeito que as \", amostra$parcelas, \" parcelas não sustentam. \"),
    .default = \"\"
  ),
  if_else(any(muda[2:3]),
          paste0(\"A conclusão mudaria também em \",
                 paste(nomes_fontes[2:3][muda[2:3]], collapse = \" e \"), \". \"), \"\"),
  \"Essa conta não se usa: ela trata as \", amostra$usadas, \" observações como se fossem \",
  amostra$usadas, \" parcelas independentes, e há \", amostra$parcelas, \".\"
)")

  receita <- trocar_trechos(receita, c(
    "    avaliacao = case_when(p >= alfa ~" =
      "    avaliacao = case_when(is.na(p) ~ leitura,\n                          p >= alfa ~",
    "    frase = str_glue(\"{pressuposto}, pelo {teste} (estatística = \",\n                     \"{com_virgula(estatistica, 3)}; {texto_p(p)}): {avaliacao}.\")" =
      paste0("    numeros = if_else(is.na(p), \"\", paste0(\", pelo \", teste, \" (estatística = \",\n",
             "                                            com_virgula(estatistica, 3), \"; \", texto_p(p), \")\")),\n",
             "    frase = str_glue(\"{pressuposto}{numeros}: {avaliacao}.\")")
  ))

  receita <- trocar_secao(receita, "# 8. Alerta", "# 9. Síntese", "
# 8. Alerta: o que pede cuidado antes de concluir, um aviso por problema.
p_de <- function(nome) {
  p <- pressupostos$p[pressupostos$teste == nome]
  any(!is.na(p) & p < alfa)
}
muda_corrigido <- (esfericidade$p < alfa) != (esfericidade$p_corrigido < alfa)
avisos <- c(
  if_else(any(discorda),
    paste0(\"A ANOVA e o modelo misto não levaram às mesmas conclusões: o resultado está no \",
           \"limite. Relate os dois, sem escolher o de menor *p*.\"), \"\"),
  if_else(p_de(\"Mauchly\"),
    paste0(\"As diferenças entre os níveis de <<ROTULO_FATOR_B>> não variam o mesmo tanto \",
           \"(esfericidade). Com a correção de Greenhouse-Geisser, <<ROTULO_FATOR_B>> tem \",
           texto_p(esfericidade$p_corrigido[1]), \" e a interação, \",
           texto_p(esfericidade$p_corrigido[2]), \": \",
           if_else(any(muda_corrigido),
                   \"a conclusão muda, e é o *p* corrigido que se deve relatar.\",
                   \"as conclusões não mudam.\"),
           \" O Tukey entre os níveis de <<ROTULO_FATOR_B>> também supõe a esfericidade: leia com \",
           \"cautela os *p* perto de \", com_virgula(alfa), \".\"), \"\"),
  if_else(p_de(\"Levene\"),
    paste0(\"As variâncias diferiram entre os níveis de <<ROTULO_FATOR_A>>. Confira o gráfico dos \",
           \"resíduos e avalie uma transformação da resposta (logaritmo ou raiz quadrada).\"), \"\"),
  if_else(p_de(\"Shapiro-Wilk\"),
    paste0(\"Os resíduos se afastaram da normalidade. Avalie o tamanho do desvio no gráfico Q-Q \",
           \"e, se for preciso, uma transformação da resposta.\"), \"\"),
  if_else(amostra$parcelas_excluidas >= amostra$parcelas / 2,
    paste0(\"Muitas parcelas ficaram de fora por estarem incompletas (\", amostra$parcelas_excluidas,
           \" de \", amostra$parcelas + amostra$parcelas_excluidas, \"). Se elas faltaram por um motivo \",
           \"ligado à resposta, a comparação fica viciada.\"), \"\")
)
avisos <- avisos[nzchar(avisos)]
texto_alerta <- if (length(avisos) > 0) paste(avisos, collapse = \" \") else
  paste0(\"Os testes formais não detectaram os desvios examinados, mas, com \", amostra$parcelas,
         \" parcelas, eles detectam pouco: os gráficos e o delineamento continuam necessários.\")")

  sintese_velha <- "\"Na amostra de \", amostra$usadas, \" parcelas em \", nrow(resumo), \" combinações, \","
  sintese_nova  <- "\"Com \", amostra$parcelas, \" parcelas e \", amostra$usadas, \" observações, \","
  trocar_trechos(receita, stats::setNames(
    c(sintese_nova, sintese_nova,
      paste0("  misto          = texto_misto,\n",
             "  erro_unico     = texto_erro_unico,\n",
             "  efeito         = texto_efeito,")),
    c(sintese_velha, sintese_velha, "  efeito         = texto_efeito,")))
})

# Os resíduos e o Q-Q em dois painéis, um para cada erro.
receitas_residuos$parcelas_subdivididas <- trocar_trechos(
  paste(trimws(c(trecho_cores, trechos_diagnostico$residuos)), collapse = "\n\n"), c(
    "# Resíduos contra os ajustados: uma faixa vertical por grupo.\nggplot(diagnostico," =
      paste0("# Resíduos contra os ajustados, em dois painéis, um para cada erro: à esquerda, um\n",
             "# ponto por parcela; à direita, um por subparcela.\nggplot(<<RESULTADO>>$residuos,"),
    "  scale_colour_manual(values = cores) +" =
      paste0("  facet_wrap(vars(erro), scales = \"free_x\",\n",
             "             labeller = as_labeller(function(erro) paste(\"Erro\", erro))) +\n",
             "  scale_colour_manual(values = cores) +"),
    "\"Faixas de alturas parecidas indicam variâncias parecidas entre os grupos.\"" =
      "\"Em cada painel, cores com alturas parecidas indicam variâncias parecidas.\"",
    "\"Valores ajustados (médias dos grupos)\"" = "\"Valores ajustados pelo modelo\"",
    "        plot.title.position = \"plot\")" =
      paste0("        plot.title.position = \"plot\",\n",
             "        strip.background    = element_blank(),\n",
             "        strip.text          = element_text(face = \"bold\", colour = \"#0F3B5F\"))")
  ))

receitas_qq$parcelas_subdivididas <- "
# Q-Q em dois painéis, um para cada erro, com os resíduos padronizados.
diagnostico <- <<RESULTADO>>$residuos |>
  group_by(erro) |>
  mutate(padronizado = residuo / sd(residuo)) |>
  ungroup()

ggplot(diagnostico, aes(sample = padronizado)) +
  stat_qq(size = 2, alpha = 0.7, colour = \"#2E7D8F\") +
  stat_qq_line(colour = \"#E76F51\", linewidth = 0.8) +
  facet_wrap(vars(erro), labeller = as_labeller(function(erro) paste(\"Erro\", erro))) +
  labs(
    title = \"Pontos perto da reta: resíduos compatíveis com a normal.\",
    x     = \"Quantis da distribuição normal\",
    y     = \"Resíduos padronizados\"
  ) +
  theme_classic(base_size = 12) +
  theme(plot.title          = element_text(size = 10, colour = \"grey30\"),
        plot.title.position = \"plot\",
        strip.background    = element_blank(),
        strip.text          = element_text(face = \"bold\", colour = \"#0F3B5F\"))"

# A tabela da ANOVA, com cada erro embaixo do que ele testa. A de médias é a do
# fatorial.
receitas_tabela_teste$parcelas_subdivididas <- trocar_trechos(receitas_tabela_teste$fatorial, c(
  "\"<<ROTULO_FATOR_A>>\", \"<<ROTULO_FATOR_B>>\",\n                      \"<<ROTULO_FATOR_A>> × <<ROTULO_FATOR_B>>\", \"Resíduo\")" =
    paste0("\"<<ROTULO_FATOR_A>>\", \"Erro entre parcelas\",\n",
           "                      \"<<ROTULO_FATOR_B>>\", \"<<ROTULO_FATOR_A>> × <<ROTULO_FATOR_B>>\",\n",
           "                      \"Erro entre subparcelas\")")
))
receitas_tabela_resumo$parcelas_subdivididas <- receitas_tabela_resumo$fatorial


# Exibição no console ----------------------------------------------------------

# O relatório no console das parcelas subdivididas.
imprimir_parcelas <- function(x) {
  nomes   <- x$nomes
  amostra <- x$amostra
  rotulos <- c(nomes$rotulo_fator_a, nomes$rotulo_fator_b,
               paste("Interação", nomes$rotulo_fator_a, "×", nomes$rotulo_fator_b))

  cat("\nParcelas subdivididas:", nomes$rotulo_resposta, "por", nomes$rotulo_fator_a,
      "(parcela) e", nomes$rotulo_fator_b, "(subparcela)",
      if (identical(nomes$delineamento, "dbc")) "em blocos casualizados", "\n")
  cat(amostra$parcelas, " parcelas completas (", nomes$rotulo_parcela, ") e ", amostra$usadas,
      " observações", sep = "")
  if (amostra$parcelas_excluidas > 0) {
    cat("; ", amostra$parcelas_excluidas, " parcela(s) incompleta(s) de fora", sep = "")
  }
  cat("\n")

  cat("\n# ANOVA com dois erros\n")
  print(x$anova)
  certo <- x$caminhos[1:3, ]
  cat(paste0(rotulos, ": F(", certo$gl, ", ", certo$gl_erro, ") = ", formatar_numero(certo$f),
             "; ", formatar_p(certo$p, no_texto = TRUE)), sep = "\n")

  cat("\n# Os erros e o CV (%) de cada um\n")
  print(x$erros)

  cat("\n# A mesma pergunta por três contas (só a primeira dá a conclusão)\n")
  print(x$caminhos)

  # O caminho das comparações.
  if (x$interacao_significativa) {
    cat("\n# Médias de cada combinação (interação significativa: minúscula, ",
        nomes$rotulo_fator_a, " dentro de ", nomes$rotulo_fator_b, "; maiúscula, ",
        nomes$rotulo_fator_b, " dentro de ", nomes$rotulo_fator_a, ")\n", sep = "")
    print(x$resumo)
  } else {
    cat("\n# Médias de cada combinação\n")
    print(x$resumo)
    cat("\n# Médias de cada fator, com as letras (interação não significativa)\n")
    print(x$principais)
  }

  cat("\n# Pressupostos dos dois erros\n")
  print(x$pressupostos)

  cat("\n# Comparações de Tukey, cada uma com o seu erro\n")
  print(x$pares)

  cat("\nPartes do resultado: $resumo",
      if (!x$interacao_significativa) "$principais",
      "$anova $erros $interacao_significativa $caminhos $pressupostos $esfericidade $pares",
      "$modelo $misto $amostra $incompletas $parcelas $residuos $dados\n")
}
