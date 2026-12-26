# =============================================================================
#  ClaRa: relacionar variáveis com uma reta por grupo
# =============================================================================
#
#  relacionar_variaveis() com grupos =: a relação entre a resposta e o
#  preditor muda de um grupo para outro? Cada grupo ganha a sua reta, num
#  modelo só (resposta ~ preditor * grupos), e duas perguntas são feitas em
#  ordem:
#
#    1. As inclinações diferem? É o teste da interação preditor × grupos.
#    2. Se não diferem, as alturas das retas diferem?
#
#  As respostas levam a uma de três leituras: inclinações diferentes, retas
#  paralelas ou uma reta só. O modelo guardado é sempre o que o aluno pediu,
#  com uma reta por grupo; a inclinação comum e a reta única vão ao lado.
#
#  A ANCOVA (clara_ancova.R) faz outra pergunta: ela supõe as retas paralelas
#  e compara as médias dos grupos com a covariável no mesmo valor.
#
#  A figura continua sendo grafico_reta(), que mora em clara_regressao.R; os
#  trechos dela para as retas por grupo ficam aqui.
# =============================================================================


# As conferências --------------------------------------------------------------

# Confere, antes de ajustar, se a coluna dos grupos serve: cada grupo precisa
# de observações e de variação no preditor para ter a sua reta.
conferir_grupos_reta <- function(dados, coluna_resposta, coluna_preditor, coluna_grupos) {
  if (!is.element(coluna_grupos, names(dados))) {
    stop("Coluna não encontrada nos dados: ", coluna_grupos, call. = FALSE)
  }
  completas <- !is.na(dados[[coluna_resposta]]) & !is.na(dados[[coluna_preditor]]) &
    !is.na(dados[[coluna_grupos]])
  grupos    <- as.character(dados[[coluna_grupos]][completas])
  distintos <- function(coluna) {
    tapply(dados[[coluna]][completas], grupos, dplyr::n_distinct)
  }
  # Os nomes dos grupos que falham numa conferência, para a mensagem.
  quais <- function(falhou) toString(names(falhou)[falhou])
  poucos   <- c(table(grupos)) < 3
  sem_x    <- distintos(coluna_preditor) < 2
  sem_y    <- distintos(coluna_resposta) < 2

  problema <- dplyr::case_when(
    make.names(coluna_grupos) != coluna_grupos ~
      "Use nomes de coluna sem espaços nem símbolos, como local_coleta. Renomeie com rename().",
    is.element(coluna_grupos, c(coluna_resposta, coluna_preditor)) ~
      "Os grupos precisam de uma coluna própria, diferente da resposta e do preditor.",
    length(unique(grupos)) < 2 ~
      paste("As retas por grupo precisam de pelo menos dois grupos com dados.",
            "Para uma reta só, retire grupos =."),
    any(grepl("-", grupos, fixed = TRUE)) ~
      "Há hífen no nome de um grupo; ele atrapalha as letras das comparações. Renomeie os grupos.",
    any(poucos) ~
      paste0("Cada grupo precisa de pelo menos 3 observações com resposta e preditor. ",
             "Com menos: ", quais(poucos), "."),
    any(sem_x) ~
      paste0("Num grupo com um valor só do preditor não há reta para ajustar: ", quais(sem_x), "."),
    any(sem_y) ~
      paste0("Num grupo, a resposta tem um valor só, sem variação para a reta explicar: ",
             quais(sem_y), "."),
    .default = "nenhum"
  )
  if (problema != "nenhum") stop(problema, call. = FALSE)
}

# Casas decimais das inclinações: as pedidas ou, com uma inclinação pequena,
# as que mostram dois algarismos dela. Com o preditor em gramas, 0,0032 mm por
# grama sairia como 0,00.
casas_da_inclinacao <- function(resultado, casas) {
  if (!inherits(resultado, "clara_regressao")) return(NULL)
  inclinacoes <- if (inherits(resultado, "clara_retas")) resultado$retas$inclinacao else
    resultado$coeficientes$estimativa[2]
  maior <- max(abs(inclinacoes))
  if (!is.finite(maior) || maior == 0) return(casas)
  max(casas, 1 - floor(log10(maior)))
}


# A receita da análise ---------------------------------------------------------

# Uma reta por grupo. relacionar_variaveis() a usa quando recebe grupos.
receita_retas <- "
# 1. As observações da análise: só as linhas com resposta, preditor e grupo.
#    linha_da_base guarda a posição de cada observação na tabela original,
#    para achá-la de novo se ela merecer conferência.
dados_analise <- <<DADOS>> |>
  mutate(linha_da_base = row_number()) |>
  filter(!is.na(<<RESPOSTA>>), !is.na(<<PREDITOR>>), !is.na(<<GRUPOS>>)) |>
  mutate(<<GRUPOS>> = factor(<<GRUPOS>>)) |>
  droplevels()

# Quantas observações havia, quantas entraram e quantas ficaram de fora.
amostra <- tibble(
  total     = nrow(<<DADOS>>),
  usadas    = nrow(dados_analise),
  excluidas = total - usadas
)

# 2. Três modelos, do mais simples ao mais livre. O último, com uma reta por
#    grupo, é o da análise; os outros dois servem de comparação.
uma_reta  <- lm(<<RESPOSTA>> ~ <<PREDITOR>>, data = dados_analise)
paralelas <- lm(<<RESPOSTA>> ~ <<PREDITOR>> + <<GRUPOS>>, data = dados_analise)
modelo    <- lm(<<RESPOSTA>> ~ <<PREDITOR>> * <<GRUPOS>>, data = dados_analise)

# 3. As duas perguntas, em ordem. Inclinações: as retas livres ajustam melhor
#    que as paralelas? É o teste da interação preditor × grupos. Alturas: as
#    paralelas ajustam melhor que uma reta só?
inclinacoes <- anova(paralelas, modelo) |> tidy() |> slice(2)
alturas     <- anova(uma_reta, paralelas) |> tidy() |> slice(2)

teste <- bind_rows(Inclinações = inclinacoes, Alturas = alturas, .id = \"comparacao\") |>
  transmute(
    comparacao,
    f           = statistic,
    gl          = df,
    gl_residuos = df.residual,
    p           = p.value,
    leitura     = case_when(p < <<ALFA>> ~ \"diferem entre os grupos\",
                            .default     = \"sem evidência de diferença\")
  )

conclusao <- case_when(
  teste$p[1] < <<ALFA>> ~ \"inclinacoes_diferentes\",
  teste$p[2] < <<ALFA>> ~ \"paralelas\",
  .default              = \"uma_reta\"
)

#    Com inclinações diferentes, a distância entre as retas muda com o
#    preditor: não há uma altura para comparar, e a segunda linha sai.
if (conclusao == \"inclinacoes_diferentes\") teste <- slice(teste, 1)

# 4. A reta de cada grupo. A inclinação, o erro padrão e o intervalo vêm do
#    modelo com todos os grupos (emtrends(), do emmeans); t e p testam se a
#    inclinação do grupo difere de zero. O R² é o da reta dentro do grupo.
inclinacoes_modelo <- emtrends(modelo, specs = \"<<GRUPOS>>\", var = \"<<PREDITOR>>\",
                               level = <<CONFIANCA>>)
niveis <- levels(dados_analise$<<GRUPOS>>)

retas <- summary(inclinacoes_modelo, infer = TRUE) |>
  as_tibble() |>
  transmute(
    <<GRUPOS>>,
    intercepto = predict(modelo, newdata = tibble(<<GRUPOS>> = niveis, <<PREDITOR>> = 0)),
    inclinacao = <<PREDITOR>>.trend,
    ep         = SE,
    ic_inf     = lower.CL,
    ic_sup     = upper.CL,
    t          = t.ratio,
    p          = p.value
  )

resumo_grupos <- dados_analise |>
  group_by(<<GRUPOS>>) |>
  summarise(
    n     = n(),
    r2    = cor(<<PREDITOR>>, <<RESPOSTA>>)^2,
    menor = min(<<PREDITOR>>),
    maior = max(<<PREDITOR>>)
  )

# 5. As inclinações duas a duas, com o ajuste de Tukey. O emmeans lista os
#    pares na ordem de combn(): 1-2, 1-3, 2-3...
dupla <- combn(niveis, 2)

pares <- pairs(inclinacoes_modelo, adjust = \"tukey\") |>
  summary(infer = TRUE, level = <<CONFIANCA>>) |>
  as_tibble() |>
  transmute(
    comparacao = paste(dupla[1, ], \"-\", dupla[2, ]),
    diferenca  = estimate,
    ic_inf     = lower.CL,
    ic_sup     = upper.CL,
    p_ajustado = p.value
  )

#    Letras: inclinações com a mesma letra não diferiram. A maior leva \"a\".
matriz_p <- matrix(1, length(niveis), length(niveis), dimnames = list(niveis, niveis))
matriz_p[lower.tri(matriz_p)] <- pares$p_ajustado
matriz_p[upper.tri(matriz_p)] <- t(matriz_p)[upper.tri(matriz_p)]
ordem  <- retas |> arrange(desc(inclinacao)) |> pull(<<GRUPOS>>) |> as.character()
letras <- multcompLetters(matriz_p[ordem, ordem], threshold = <<ALFA>>)$Letters

retas <- resumo_grupos |>
  left_join(retas, by = \"<<GRUPOS>>\") |>
  mutate(letra = letras[as.character(<<GRUPOS>>)]) |>
  select(<<GRUPOS>>, n, intercepto, inclinacao, ep, ic_inf, ic_sup, t, p, r2,
         menor, maior, letra)

# 6. As retas mais simples, para quando as livres não ajudam: a inclinação
#    comum das paralelas, com a altura de cada grupo, e a reta única.
inclinacao_comum <- paralelas |>
  tidy(conf.int = TRUE, conf.level = <<CONFIANCA>>) |>
  filter(term == \"<<PREDITOR>>\") |>
  transmute(estimativa = estimate, ep = std.error, ic_inf = conf.low,
            ic_sup = conf.high, t = statistic, p = p.value)

alturas_paralelas <- tibble(
  <<GRUPOS>> = niveis,
  intercepto = predict(paralelas, newdata = tibble(<<GRUPOS>> = niveis, <<PREDITOR>> = 0))
)

reta_unica <- uma_reta |>
  tidy(conf.int = TRUE, conf.level = <<CONFIANCA>>) |>
  transmute(
    termo      = c(\"intercepto\", \"<<PREDITOR>>\"),
    estimativa = estimate, ep = std.error, ic_inf = conf.low,
    ic_sup     = conf.high, t = statistic, p = p.value
  )

# 7. O ajuste do modelo com uma reta por grupo: R², o erro padrão dos
#    resíduos (na unidade da resposta) e o teste F.
ajuste <- modelo |>
  glance() |>
  transmute(
    n           = nobs,
    r2          = r.squared,
    r2_ajustado = adj.r.squared,
    erro_padrao = sigma,
    f           = statistic,
    gl_modelo   = df,
    gl_residuos = df.residual,
    p           = p.value
  )

# 8. Pressupostos dos resíduos: distribuição normal (Shapiro-Wilk), variância
#    constante ao longo das retas (Breusch-Pagan) e igual nos grupos (Levene).
diagnostico <- dados_analise |>
  mutate(residuo = residuals(modelo))

normalidade <- shapiro.test(diagnostico$residuo) |> tidy()
variancia   <- ncvTest(modelo)
entre_grupos <- leveneTest(residuo ~ <<GRUPOS>>, data = diagnostico) |> tidy()

pressupostos <- tibble(
  pressuposto = c(\"Normalidade dos resíduos\", \"Variância constante dos resíduos\",
                  \"Variâncias iguais nos grupos\"),
  teste       = c(\"Shapiro-Wilk\", \"Breusch-Pagan\", \"Levene\"),
  estatistica = c(normalidade$statistic, variancia$ChiSquare, entre_grupos$statistic),
  p           = c(normalidade$p.value, variancia$p, entre_grupos$p.value)
)
<<INDEPENDENCIA>>

pressupostos <- pressupostos |>
  mutate(leitura = case_when(
    p >= <<ALFA>> ~ \"sem evidência contra o pressuposto\",
    p <  <<ALFA>> ~ \"pressuposto rejeitado\"
  ))

# 9. Influência: observações que puxam a reta do seu grupo ou ficam longe
#    dela. São sinais para conferir na planilha, nunca ordens para apagar
#    linhas. Limites usuais: resíduo padronizado acima de 3, alavancagem acima
#    de 2p/n (p = 2 coeficientes por grupo) e distância de Cook acima de 4/n.
n_usadas <- nrow(dados_analise)
n_coef   <- 2 * length(niveis)

influencia <- dados_analise |>
  mutate(
    residuo_padronizado = rstandard(modelo),
    alavancagem         = hatvalues(modelo),
    cook                = cooks.distance(modelo),
    residuo_extremo     = abs(residuo_padronizado) > 3,
    alavancagem_alta    = alavancagem > 2 * n_coef / n_usadas,
    cook_alto           = cook > 4 / n_usadas
  ) |>
  filter(residuo_extremo | alavancagem_alta | cook_alto) |>
  select(linha_da_base, <<GRUPOS>>, <<PREDITOR>>, <<RESPOSTA>>, residuo_padronizado,
         alavancagem, cook, residuo_extremo, alavancagem_alta, cook_alto)

# 10. Tudo junto, numa lista com partes nomeadas.
list(
  retas             = retas,
  teste             = teste,
  conclusao         = conclusao,
  pares             = pares,
  inclinacao_comum  = inclinacao_comum,
  alturas_paralelas = alturas_paralelas,
  reta_unica        = reta_unica,
  ajuste            = ajuste,
  pressupostos      = pressupostos,
  influencia        = influencia,
  amostra           = amostra,
  dados             = dados_analise,
  modelo            = modelo
)"

pacotes_retas <- c("car", "dplyr", "broom", "emmeans", "multcompView")


# A figura: os trechos de grafico_reta() para as retas por grupo ---------------

trechos_grafico_retas_grupo <- list()

trechos_grafico_retas_grupo$retas <- "
# A reta de cada grupo numa grade de 100 valores do preditor, do menor ao
# maior que o grupo teve: nenhuma reta é prolongada além dos seus dados.
grade <- pontos |>
  group_by(<<GRUPOS>>) |>
  reframe(<<PREDITOR>> = seq(min(<<PREDITOR>>), max(<<PREDITOR>>), length.out = 100))
reta  <- bind_cols(grade, as_tibble(predict(<<RESULTADO>>$modelo,
                                            newdata  = grade,
                                            interval = \"confidence\",
                                            level    = <<CONFIANCA>>)))"

trechos_grafico_retas_grupo$legenda_equacao <- "
# A legenda: o nome do grupo, a equação da sua reta e o R², com vírgula decimal.
com_virgula <- function(x, casas = 2) {
  formatC(x, format = \"f\", digits = casas, decimal.mark = \",\")
}
legenda <- <<RESULTADO>>$retas |>
  mutate(texto = paste0(<<GRUPOS>>, \": y = \", com_virgula(intercepto, <<CASAS>>),
                        if_else(inclinacao < 0, \" - \", \" + \"),
                        com_virgula(abs(inclinacao), <<CASAS_INCLINACAO>>), \"x (R² = \",
                        com_virgula(r2, 3), \")\")) |>
  pull(texto)"

trechos_grafico_retas_grupo$legenda_nomes <- "
# A legenda: o nome de cada grupo.
legenda <- as.character(<<RESULTADO>>$retas$<<GRUPOS>>)"

trechos_grafico_retas_grupo$base <- "ggplot(reta, aes(x = <<PREDITOR>>, colour = <<GRUPOS>>))"

trechos_grafico_retas_grupo$faixa <- "  geom_ribbon(aes(ymin = lwr, ymax = upr, fill = <<GRUPOS>>), alpha = 0.2, colour = NA)"

trechos_grafico_retas_grupo$pontos <- "  geom_point(data = pontos, aes(y = <<RESPOSTA>>), size = 2, alpha = 0.5)"

trechos_grafico_retas_grupo$linha <- "  geom_line(aes(y = fit), linewidth = 1)"

trechos_grafico_retas_grupo$escala_cor <- "  scale_colour_manual(values = cores, labels = legenda)"

trechos_grafico_retas_grupo$escala_faixa <- "  scale_fill_manual(values = cores, guide = \"none\")"

# Uma linha da legenda por grupo, para as equações ficarem alinhadas; com mais
# de quatro grupos, duas colunas.
trechos_grafico_retas_grupo$tema <- "  guides(colour = guide_legend(ncol = <<COLUNAS_LEGENDA>>)) +
  theme(legend.position = \"top\", legend.justification = \"left\")"


# As receitas para qualquer análise --------------------------------------------

# R² do modelo e η² parcial das inclinações (e das alturas, quando elas são a
# pergunta).
receitas_efeito$regressao_grupos <- "
# Tamanho de efeito, com intervalo de confiança, a partir de cada F. R²: a
# fração da variação da resposta que as retas explicam, todas juntas. η²
# parcial: o quanto deixar cada grupo com a sua inclinação (ou a sua altura)
# reduz do que o modelo mais simples não explicava. alternative = \"two.sided\"
# dá os dois limites.
ajuste <- <<RESULTADO>>$ajuste
teste  <- <<RESULTADO>>$teste

r2  <- F_to_eta2(ajuste$f, ajuste$gl_modelo, ajuste$gl_residuos,
                 ci = <<CONFIANCA>>, alternative = \"two.sided\")
eta <- F_to_eta2(teste$f, teste$gl, teste$gl_residuos,
                 ci = <<CONFIANCA>>, alternative = \"two.sided\")

tibble(
  medida = c(\"R²\", paste(\"η² parcial das\", tolower(teste$comparacao))),
  valor  = c(r2$Eta2_partial, eta$Eta2_partial),
  ic_inf = c(r2$CI_low,       eta$CI_low),
  ic_sup = c(r2$CI_high,      eta$CI_high)
) |>
  mutate(leitura = case_when(
    valor < 0.01                             ~ \"muito pequeno\",
    valor < if_else(medida == \"R²\", 0.09, 0.06) ~ \"pequeno\",
    valor < if_else(medida == \"R²\", 0.25, 0.14) ~ \"médio\",
    .default                                 = \"grande\"
  ))"

# As frases das retas por grupo.
receitas_textos$regressao_grupos <- "
# 1. Números com vírgula decimal, e o p como se escreve em texto científico.
com_virgula <- function(x, casas = 2) {
  # O + 0 evita escrever -0,00 quando o arredondamento dá zero.
  formatC(round(x, casas) + 0, format = \"f\", digits = casas, decimal.mark = \",\")
}
texto_p <- function(p) {
  case_when(p < 0.001 ~ \"*p* < 0,001\",
            .default  = paste(\"*p* =\", com_virgula(p, 3)))
}
# Uma enumeração em português: \"a, b e c\".
enumerar <- function(x) {
  if (length(x) < 2) return(paste0(x, \"\"))
  paste(paste(x[-length(x)], collapse = \"; \"), \"e\", x[length(x)])
}

# 2. As peças do resultado que as frases usam.
alfa         <- <<ALFA>>
amostra      <- <<RESULTADO>>$amostra
retas        <- <<RESULTADO>>$retas
teste        <- <<RESULTADO>>$teste
conclusao    <- <<RESULTADO>>$conclusao
pares        <- <<RESULTADO>>$pares
comum        <- <<RESULTADO>>$inclinacao_comum
alturas      <- <<RESULTADO>>$alturas_paralelas
reta_unica   <- <<RESULTADO>>$reta_unica
ajuste       <- <<RESULTADO>>$ajuste
pressupostos <- <<RESULTADO>>$pressupostos
influencia   <- <<RESULTADO>>$influencia
grupos       <- as.character(retas$<<GRUPOS>>)

# Uma inclinação com o seu intervalo, e o F de cada comparação.
inclinacao_ic <- function(estimativa, ic_inf, ic_sup) {
  paste0(com_virgula(estimativa, <<CASAS_INCLINACAO>>), \" (IC <<NIVEL>>%: \",
         com_virgula(ic_inf, <<CASAS_INCLINACAO>>), \" a \",
         com_virgula(ic_sup, <<CASAS_INCLINACAO>>), \")\")
}
texto_f <- paste0(\"*F*(\", teste$gl, \", \", teste$gl_residuos, \") = \",
                  com_virgula(teste$f), \"; \", texto_p(teste$p))

# Uma equação, com os rótulos da análise.
equacao <- function(intercepto, inclinacao) {
  paste0(\"<<ROTULO_RESPOSTA>> = \", com_virgula(intercepto, <<CASAS>>),
         if_else(inclinacao < 0, \" - \", \" + \"),
         com_virgula(abs(inclinacao), <<CASAS_INCLINACAO>>), \" × <<ROTULO_PREDITOR>>\")
}

# 3. A amostra: quantas observações entraram, em quantos grupos.
excluidas <- case_when(
  amostra$excluidas == 1 ~ \"1 foi excluída por não ter resposta, preditor ou grupo\",
  .default = paste(amostra$excluidas,
                   \"foram excluídas por não terem resposta, preditor ou grupo\")
)
por_grupo <- enumerar(paste0(grupos, \" (n = \", retas$n, \")\"))
texto_amostra <- case_when(
  amostra$excluidas == 0 ~
    paste0(\"O conjunto final de dados reuniu \", amostra$usadas, \" observações com \",
           \"<<ROTULO_RESPOSTA>> e <<ROTULO_PREDITOR>>, em \", nrow(retas),
           \" grupos de <<ROTULO_GRUPOS>>: \", por_grupo, \".\"),
  .default =
    paste0(\"De \", amostra$total, \" observações, \", excluidas, \"; o conjunto final reuniu \",
           amostra$usadas, \", em \", nrow(retas), \" grupos de <<ROTULO_GRUPOS>>: \",
           por_grupo, \".\")
)

# 4. O teste, conforme a conclusão: inclinações diferentes, retas paralelas
#    ou uma reta só.
mais_alta  <- alturas[which.max(alturas$intercepto), ]
mais_baixa <- alturas[which.min(alturas$intercepto), ]
texto_teste <- case_when(
  conclusao == \"inclinacoes_diferentes\" ~
    paste0(\"A relação entre <<ROTULO_PREDITOR>> e <<ROTULO_RESPOSTA>> mudou com \",
           \"<<ROTULO_GRUPOS>>: as inclinações das retas diferiram (\", texto_f[1],
           \"). A cada unidade de <<ROTULO_PREDITOR>>, <<ROTULO_RESPOSTA>> variou, em média, \",
           enumerar(paste(inclinacao_ic(retas$inclinacao, retas$ic_inf, retas$ic_sup),
                          \"em\", grupos)), \".\"),
  conclusao == \"paralelas\" ~
    paste0(\"Não houve evidência de que a inclinação da reta mude com <<ROTULO_GRUPOS>> (\",
           texto_f[1], \"): retas paralelas descrevem os grupos. A cada unidade de \",
           \"<<ROTULO_PREDITOR>>, <<ROTULO_RESPOSTA>> variou, em média, \",
           inclinacao_ic(comum$estimativa, comum$ic_inf, comum$ic_sup),
           \", a mesma inclinação em todos eles. As alturas das retas diferiram (\", texto_f[2],
           \"): com <<ROTULO_PREDITOR>> no mesmo valor, a reta mais alta foi a de \",
           mais_alta$<<GRUPOS>>, \" e a mais baixa, a de \", mais_baixa$<<GRUPOS>>,
           \", a \", com_virgula(mais_alta$intercepto - mais_baixa$intercepto, <<CASAS>>),
           \" de distância.\"),
  .default =
    paste0(\"Não houve evidência de que a inclinação da reta (\", texto_f[1],
           \") nem a sua altura (\", texto_f[2], \") mudem com <<ROTULO_GRUPOS>>: uma reta só \",
           \"descreve os grupos, \", equacao(reta_unica$estimativa[1], reta_unica$estimativa[2]),
           \", com inclinação de \",
           inclinacao_ic(reta_unica$estimativa[2], reta_unica$ic_inf[2], reta_unica$ic_sup[2]), \".\")
)

# 5. A equação da reta de cada grupo.
texto_equacao <- paste0(
  \"As retas ajustadas em cada grupo foram: \",
  paste0(grupos, \", \", equacao(retas$intercepto, retas$inclinacao), collapse = \"; \"), \".\"
)

# 6. Tamanho de efeito: o R² das retas e o η² parcial das inclinações.
eta2   <- F_to_eta2(teste$f[1], teste$gl[1], teste$gl_residuos[1])$Eta2_partial
classe <- case_when(
  eta2 < 0.01 ~ \"muito pequeno\",
  eta2 < 0.06 ~ \"pequeno\",
  eta2 < 0.14 ~ \"médio\",
  .default    = \"grande\"
)
texto_efeito <- paste0(
  \"Com uma reta por grupo, o modelo explicou \", com_virgula(100 * ajuste$r2, 1),
  \"% da variação de <<ROTULO_RESPOSTA>> (R² = \", com_virgula(ajuste$r2, 3),
  \"); o efeito da diferença entre as inclinações (η² parcial \",
  if_else(eta2 < 0.001, \"< 0,001\", paste(\"=\", com_virgula(eta2, 3))),
  \") foi \", classe, \" pelos critérios de referência de Cohen.\"
)

# 7. As inclinações duas a duas. Sem diferença no teste geral, vale olhar o
#    intervalo da maior diferença: é o que os dados ainda permitem.
diferenca_ic <- paste0(com_virgula(pares$diferenca, <<CASAS_INCLINACAO>>), \" (IC <<NIVEL>>%: \",
                       com_virgula(pares$ic_inf, <<CASAS_INCLINACAO>>), \" a \",
                       com_virgula(pares$ic_sup, <<CASAS_INCLINACAO>>), \")\")
diferentes   <- which(pares$p_ajustado < alfa)
maior_par    <- which.max(abs(pares$diferenca))
texto_comparacoes <- case_when(
  nrow(pares) == 1 ~
    paste0(\"A diferença entre as duas inclinações (\", pares$comparacao[1], \") foi de \",
           diferenca_ic[1], \".\"),
  conclusao != \"inclinacoes_diferentes\" ~
    paste0(\"A maior diferença entre duas inclinações (\", pares$comparacao[maior_par],
           \") foi de \", diferenca_ic[maior_par], \", com o ajuste de Tukey.\"),
  length(diferentes) == 0 ~
    paste(\"O teste geral indicou diferença entre as inclinações, mas nenhum par, isolado,\",
          \"diferiu pelo teste de Tukey.\"),
  .default =
    paste0(\"Pelo teste de Tukey, diferiram as inclinações de \",
           paste0(str_replace(pares$comparacao[diferentes], \" - \", \" e \"), \" (\",
                  texto_p(pares$p_ajustado[diferentes]), \")\", collapse = \"; \"), \".\")
)

# 8. Pressupostos: o que cada teste mostrou, sem transformar p alto em prova.
frases <- pressupostos |>
  mutate(
    avaliacao = case_when(p >= alfa ~ \"sem evidência contra o pressuposto\",
                          .default  = \"o teste rejeitou o pressuposto\"),
    frase = str_glue(\"{pressuposto}, pelo {teste} (estatística = \",
                     \"{com_virgula(estatistica, 3)}; {texto_p(p)}): {avaliacao}.\")
  )
texto_pressupostos <- paste(
  paste(frases$frase, collapse = \" \"),
  \"Esses testes não comprovam os pressupostos; os gráficos dos resíduos e o delineamento completam a avaliação.\"
)

# 9. Influência: quantas observações merecem conferência. Com muitas, as
#    linhas ficam na tabela $influencia, e não no texto.
quantas <- nrow(influencia)
linhas  <- paste(influencia$linha_da_base, collapse = \", \")
texto_influencia <- case_when(
  quantas == 0 ~
    \"Nenhuma observação ultrapassou os limites usuais de resíduo, alavancagem ou distância de Cook.\",
  quantas == 1 ~
    paste0(\"Uma observação (linha \", linhas, \" da base) ultrapassou um dos limites usuais de \",
           \"resíduo, alavancagem ou distância de Cook; ela merece conferência na planilha \",
           \"antes de qualquer decisão, sem exclusão automática.\"),
  .default =
    paste0(quantas, \" observações\", if_else(quantas <= 15, paste0(\" (linhas \", linhas, \" da base)\"), \"\"),
           \" ultrapassaram algum dos limites usuais de resíduo, alavancagem ou distância de \",
           \"Cook; elas merecem conferência na planilha antes de qualquer decisão, sem \",
           \"exclusão automática.\")
)

# 10. Alerta: o que pede cuidado antes de concluir. Primeiro, a faixa do
#     preditor: sem um trecho comum, comparar os grupos é extrapolar.
p_de <- function(nome) pressupostos$p[pressupostos$teste == nome]
sem_trecho_comum <- max(retas$menor) >= min(retas$maior)
texto_alerta <- case_when(
  sem_trecho_comum ~
    paste0(\"Os grupos não têm uma faixa de <<ROTULO_PREDITOR>> comum a todos: onde um termina, \",
           \"outro começa. A diferença entre as retas pode vir da faixa medida, e não de \",
           \"<<ROTULO_GRUPOS>>; compare com cautela.\"),
  any(p_de(\"Durbin-Watson\") < alfa) ~
    paste0(\"Os resíduos mostraram dependência na ordem das linhas (Durbin-Watson). \",
           \"Observações vizinhas parecidas tornam os intervalos e o p otimistas; confira \",
           \"o delineamento antes de concluir.\"),
  p_de(\"Breusch-Pagan\") < alfa ~
    paste0(\"A variância dos resíduos mudou ao longo das retas (Breusch-Pagan). Os intervalos \",
           \"e o p podem ficar otimistas; confira o funil no gráfico dos resíduos e \",
           \"considere uma transformação, como o logaritmo das duas medidas.\"),
  p_de(\"Levene\") < alfa ~
    paste0(\"A variância dos resíduos diferiu entre os grupos (Levene), e o modelo supõe uma \",
           \"só para todos. Os intervalos dos grupos mais variáveis podem ficar estreitos \",
           \"demais; confira o gráfico dos resíduos.\"),
  p_de(\"Shapiro-Wilk\") < alfa & amostra$usadas >= 30 ~
    paste0(\"Os resíduos se afastaram da normalidade, mas com 30 ou mais observações \",
           \"as retas são pouco sensíveis a esse desvio. Confira no gráfico Q-Q se não há \",
           \"assimetria forte ou valores extremos.\"),
  p_de(\"Shapiro-Wilk\") < alfa ~
    paste0(\"Os resíduos se afastaram da normalidade. Avalie o tamanho do desvio no \",
           \"gráfico Q-Q e confira se a relação não é curva.\"),
  .default =
    paste0(\"Os testes formais não detectaram os desvios examinados, mas o gráfico dos \",
           \"resíduos continua necessário, porque é nele que aparece uma relação curva, \",
           \"assim como o delineamento.\")
)

# 11. O que a ausência de evidência não diz: só entra quando muda a leitura.
texto_poder <- case_when(
  conclusao == \"inclinacoes_diferentes\" ~ \"\",
  .default =
    paste0(\"A ausência de evidência não prova que as inclinações sejam iguais: o intervalo \",
           \"da diferença mostra o quanto elas ainda podem diferir.\")
)

# 12. O próximo passo, conforme a conclusão, e a relação com a ANCOVA.
texto_proximo_passo <- case_when(
  conclusao == \"inclinacoes_diferentes\" ~
    paste0(\"Como as inclinações diferem, a distância entre os grupos muda com \",
           \"<<ROTULO_PREDITOR>>. Por isso, não cabe resumi-la numa diferença só, como faz a \",
           \"análise de covariância (ANCOVA), que supõe retas paralelas.\"),
  conclusao == \"paralelas\" ~
    paste0(\"Para comparar os grupos dois a dois, com <<ROTULO_PREDITOR>> no mesmo valor, o \",
           \"próximo passo é a análise de covariância (ANCOVA), que supõe retas paralelas.\"),
  .default =
    paste0(\"Como os grupos não se distinguiram, a regressão linear simples, com todas as \",
           \"observações juntas, basta para descrever a relação.\")
)

# 13. Síntese: o resultado principal numa frase só.
texto_sintese <- paste0(
  \"Na amostra de \", amostra$usadas, \" observações em \", nrow(retas), \" grupos, \",
  case_when(
    conclusao == \"inclinacoes_diferentes\" ~
      paste0(\"a relação entre <<ROTULO_PREDITOR>> e <<ROTULO_RESPOSTA>> mudou com \",
             \"<<ROTULO_GRUPOS>>, com inclinações diferentes (\", texto_f[1], \")\"),
    conclusao == \"paralelas\" ~
      paste0(\"<<ROTULO_RESPOSTA>> acompanhou <<ROTULO_PREDITOR>> com inclinação semelhante nos \",
             \"grupos de <<ROTULO_GRUPOS>>, em retas de alturas diferentes (\", texto_f[2], \")\"),
    .default =
      paste0(\"uma reta só descreveu a relação entre <<ROTULO_PREDITOR>> e <<ROTULO_RESPOSTA>>, \",
             \"sem evidência de diferença entre os grupos de <<ROTULO_GRUPOS>>\")
  ),
  \". A interpretação deve considerar os pressupostos, a faixa observada de \",
  \"<<ROTULO_PREDITOR>> em cada grupo e o delineamento.\"
)

# 14. As notas das duas tabelas e a legenda da figura principal.
texto_nota_tabela <- paste0(
  \"IC: intervalo de confiança de <<NIVEL>>% da inclinação, pelo modelo com todos os grupos. \",
  \"Inclinações seguidas pela mesma letra não diferem entre si pelo teste de Tukey (α = \",
  com_virgula(alfa), \"). R²: o da reta dentro do grupo.\"
)
texto_nota_teste <- paste0(
  \"Inclinações: uma reta por grupo comparada com retas paralelas (interação).\",
  if_else(nrow(teste) == 2, \" Alturas: retas paralelas comparadas com uma reta só.\", \"\"),
  \" GL: graus de liberdade da comparação e dos resíduos.\"
)
texto_legenda_figura <- paste0(
  \"Relação entre <<ROTULO_PREDITOR>> e <<ROTULO_RESPOSTA>> em cada grupo de <<ROTULO_GRUPOS>>. \",
  \"Os pontos representam as observações; as linhas, a reta de cada grupo, na faixa em que ele \",
  \"foi medido; as faixas sombreadas, os intervalos de confiança de <<NIVEL>>% das retas.\"
)

# 15. Todas as frases, numa lista com partes nomeadas.
list(
  amostra        = texto_amostra,
  teste          = texto_teste,
  equacao        = texto_equacao,
  efeito         = texto_efeito,
  comparacoes    = texto_comparacoes,
  pressupostos   = texto_pressupostos,
  influencia     = texto_influencia,
  alerta         = texto_alerta,
  poder          = texto_poder,
  proximo_passo  = texto_proximo_passo,
  sintese        = texto_sintese,
  nota_tabela    = texto_nota_tabela,
  nota_teste     = texto_nota_teste,
  legenda_figura = texto_legenda_figura
) |>
  lapply(as.character)"

# Resíduos contra ajustados: a nuvem da regressão, com uma cor por grupo.
receitas_residuos$regressao_grupos <- paste(trimws(c(
  trecho_cores,
  trechos_diagnostico$preparo_regressao,
  trocar_trechos(trechos_diagnostico$residuos_regressao, c(
    "geom_point(size = 2.2, alpha = 0.7, colour = \"#2E7D8F\") +" =
      "geom_point(aes(colour = <<GRUPOS>>), size = 2.2, alpha = 0.7) +",
    "\"a reta serve e a variância é constante.\"" =
      "\"as retas servem e a variância é constante.\"",
    "\"Valores ajustados (pela reta)\"" = "\"Valores ajustados (pela reta de cada grupo)\"",
    "    y     = \"Resíduos\"\n  ) +" =
      "    y     = \"Resíduos\",\n    colour = \"<<ROTULO_GRUPOS>>\"\n  ) +\n  scale_colour_manual(values = cores) +"
  )))), collapse = "\n\n")
receitas_qq$regressao_grupos <- receitas_qq$regressao

# A tabela do teste: as inclinações e, se elas não diferem, as alturas.
receitas_tabela_teste$regressao_grupos <- "
<<NUMEROS>>

# 2. Uma linha por pergunta: as inclinações e, se elas não diferem, as alturas.
tabela <- <<RESULTADO>>$teste |>
  transmute(`O que se comparou` = paste(comparacao, \"das retas\"),
            F                   = com_virgula(f),
            GL                  = paste0(gl, \"; \", gl_residuos),
            p                   = texto_p(p),
            Leitura             = leitura)

# 3. A tabela no tema escolhido.
tabela |>
  <<TEMA>> <<NOTA>>"

# A tabela das retas, uma por grupo, com a letra das comparações.
receitas_tabela_resumo$regressao_grupos <- "
<<NUMEROS>>

# 2. Uma linha por grupo: n, o intercepto, a inclinação com o seu intervalo e
#    o R² da reta.
tabela <- <<RESULTADO>>$retas |>
  transmute(`<<ROTULO_GRUPOS>>` = <<GRUPOS>>,
            n,
            Intercepto      = com_virgula(intercepto, <<CASAS>>),
            Inclinação      = com_virgula(inclinacao, <<CASAS_INCLINACAO>>),
            `<<ROTULO_IC>>` = paste(com_virgula(ic_inf, <<CASAS_INCLINACAO>>), \"a\",
                                    com_virgula(ic_sup, <<CASAS_INCLINACAO>>)),
            `R²`            = com_virgula(r2, 3))

# 3. A tabela no tema escolhido, com a letra das comparações sobrescrita à
#    inclinação: grupos com a mesma letra não diferem.
tabela |>
  <<TEMA>> |>
  compose(j     = \"Inclinação\",
          value = as_paragraph(Inclinação, as_sup(<<RESULTADO>>$retas$letra))) <<NOTA>>"


# Exibição no console ----------------------------------------------------------

#' @export
print.clara_retas <- function(x, ...) {
  nomes <- x$nomes

  # Título e tamanho da amostra.
  cat("\nRegressão com uma reta por grupo:", nomes$rotulo_resposta, "em função de",
      nomes$rotulo_preditor, "por", nomes$rotulo_grupos, "\n")
  cat(nrow(x$dados), "observações em", nrow(x$retas), "grupos")
  if (x$amostra$excluidas > 0) {
    cat(" (", x$amostra$excluidas, " de ", x$amostra$total,
        " excluídas por falta de resposta, preditor ou grupo)", sep = "")
  }
  cat("\n")

  cat("\n# As retas são iguais?\n")
  print(x$teste)
  cat(concluir_retas(x), "\n", sep = "")

  cat("\n# A reta de cada grupo\n")
  print(x$retas)

  cat("\n# Comparações das inclinações (Tukey)\n")
  print(x$pares)

  cat("\n# Ajuste\n")
  cat("R² = ", formatar_numero(x$ajuste$r2, 3), "; R² ajustado = ",
      formatar_numero(x$ajuste$r2_ajustado, 3), "; erro padrão dos resíduos = ",
      formatar_numero(x$ajuste$erro_padrao), "\n", sep = "")

  cat("\n# Pressupostos\n")
  print(x$pressupostos)
  if (!nomes$avaliar_autocorrelacao) {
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

  cat("\nPartes do resultado: $retas $teste $conclusao $pares $inclinacao_comum",
      "$alturas_paralelas $reta_unica\n$ajuste $pressupostos $influencia $amostra",
      "$dados $modelo\n")
  invisible(x)
}

# A conclusão, com a função que responde à próxima pergunta.
concluir_retas <- function(x) {
  nomes <- x$nomes
  dplyr::case_when(
    x$conclusao == "inclinacoes_diferentes" ~
      "As inclinações diferem: a relação muda de um grupo para outro.",
    x$conclusao == "paralelas" ~
      paste0("Retas paralelas, com alturas diferentes. Para comparar os grupos dois a dois ",
             "(ANCOVA):\n  comparar_medias(resposta = ", nomes$resposta, ", grupos = ", nomes$grupos,
             ", covariavel = ", nomes$preditor, ")"),
    .default =
      "Uma reta só descreve os grupos: relacionar_variaveis() sem grupos = a ajusta."
  )
}
