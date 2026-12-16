# comparar_fatores(): o fatorial com dois fatores, em DIC e em blocos.
# Os números são conferidos contra o car::Anova() (Tipo II) e o emmeans.

# Três rações em duas temperaturas, quatro tanques por combinação, com
# interação: a ração R2 rende mais só na temperatura alta.
dados_com_interacao <- function() {
  data.frame(
    racao       = rep(c("R1", "R2", "R3"), each = 8),
    temperatura = rep(rep(c("26C", "30C"), each = 4), times = 3),
    ganho       = c(50.2, 52.1, 48.7, 51.5, 55.8, 57.3, 54.1, 56.0,
                    53.4, 55.9, 52.8, 54.6, 64.7, 62.5, 66.1, 63.9,
                    51.3, 49.8, 52.6, 53.0, 56.9, 54.7, 57.5, 58.4)
  )
}

# Sem interação: os dois fatores somam os seus efeitos.
dados_sem_interacao <- function() {
  set.seed(3)
  d <- expand.grid(densidade = c("D1", "D2", "D3"), salinidade = c("S0", "S5"),
                   repeticao = 1:4, stringsAsFactors = FALSE)
  d$peso <- 10 + match(d$densidade, c("D1", "D2", "D3")) +
    2 * match(d$salinidade, c("S0", "S5")) + stats::rnorm(nrow(d))
  d
}

# Fatorial em blocos: duas rações, três temperaturas, quatro blocos.
dados_em_blocos <- function() {
  set.seed(4)
  d <- expand.grid(racao = c("A1", "A2"), temperatura = c("T1", "T2", "T3"),
                   bloco = paste0("K", 1:4), stringsAsFactors = FALSE)
  d$ganho <- 20 + match(d$racao, c("A1", "A2")) * match(d$temperatura, c("T1", "T2", "T3")) +
    match(d$bloco, paste0("K", 1:4)) + stats::rnorm(nrow(d), sd = 0.5)
  d
}

# A tabela Tipo II do car, para comparar com a da ClaRa.
anova_tipo_2 <- function(formula, dados) {
  dados[] <- lapply(dados, function(x) if (is.character(x)) factor(x) else x)
  as.data.frame(car::Anova(stats::aov(formula, data = dados), type = 2))
}


# Com interação ---------------------------------------------------------------

test_that("a ANOVA é a Tipo II do car, com o CV do experimento", {
  d <- dados_com_interacao()
  resultado <- comparar_fatores(d, resposta = ganho, fator_a = racao, fator_b = temperatura)
  referencia <- anova_tipo_2(ganho ~ racao * temperatura, d)

  expect_s3_class(resultado, "clara_fatores")
  expect_equal(resultado$nomes$analise, "fatorial")
  expect_equal(resultado$anova$fonte, c("racao", "temperatura", "racao:temperatura", "Resíduos"))
  expect_equal(resultado$anova$f[1:3], referencia$`F value`[1:3])
  expect_equal(resultado$anova$p[1:3], referencia$`Pr(>F)`[1:3])
  expect_equal(resultado$anova$gl, referencia$Df)
  qm_residuo <- referencia$`Sum Sq`[4] / referencia$Df[4]
  expect_equal(resultado$cv, 100 * sqrt(qm_residuo) / mean(d$ganho))
})

test_that("com interação, o desdobramento dá letras minúsculas e maiúsculas", {
  d <- dados_com_interacao()
  resultado <- comparar_fatores(d, resposta = ganho, fator_a = racao, fator_b = temperatura)

  expect_true(resultado$interacao_significativa)
  expect_null(resultado$principais)
  expect_equal(resultado$resumo$letra, c("bB", "bA", "aB", "aA", "abB", "bA"))

  # Os p de Tukey são os do emmeans, dentro de cada nível do outro fator.
  d$racao <- factor(d$racao)
  d$temperatura <- factor(d$temperatura)
  modelo <- stats::aov(ganho ~ racao * temperatura, data = d)
  a_em_b <- summary(graphics::pairs(emmeans::emmeans(modelo, ~ racao | temperatura)))
  b_em_a <- summary(graphics::pairs(emmeans::emmeans(modelo, ~ temperatura | racao)))
  expect_equal(resultado$pares$p_ajustado, c(a_em_b$p.value, b_em_a$p.value))
  expect_equal(resultado$pares$comparacao[1:3], c("R1 - R2", "R1 - R3", "R2 - R3"))
  expect_equal(unique(resultado$pares$dentro_de),
               c("temperatura = 26C", "temperatura = 30C",
                 "racao = R1", "racao = R2", "racao = R3"))
})

test_that("a receita copiada dá o mesmo resultado", {
  d     <- dados_com_interacao()
  saida <- capture.output(
    resultado <- comparar_fatores(d, resposta = ganho, fator_a = racao,
                                  fator_b = temperatura, mostrar_codigo = TRUE)
  )
  copia <- rodar_receita_copiada(receita_mostrada(saida), list(d = d))

  expect_equal(copia$anova, resultado$anova)
  expect_equal(copia$resumo, resultado$resumo)
  expect_equal(copia$pares, resultado$pares)
})


# Sem interação ---------------------------------------------------------------

test_that("sem interação, cada fator é comparado pela média sobre o outro", {
  d <- dados_sem_interacao()
  resultado <- comparar_fatores(d, resposta = peso, fator_a = densidade, fator_b = salinidade)

  expect_false(resultado$interacao_significativa)
  expect_false("letra" %in% names(resultado$resumo))
  expect_equal(resultado$principais$fator, c(rep("densidade", 3), rep("salinidade", 2)))
  expect_equal(resultado$principais$letra, c("b", "a", "a", "b", "a"))
  expect_true(all(is.na(resultado$pares$dentro_de)))

  d$densidade <- factor(d$densidade)
  d$salinidade <- factor(d$salinidade)
  modelo <- stats::aov(peso ~ densidade * salinidade, data = d)
  medias <- suppressMessages(summary(emmeans::emmeans(modelo, ~ densidade)))
  expect_equal(resultado$principais$media[1:3], medias$emmean)
})


# Em blocos e com parcela perdida -----------------------------------------------

test_that("com blocos, o bloco entra no modelo antes dos fatores", {
  d <- dados_em_blocos()
  resultado <- comparar_fatores(d, resposta = ganho, fator_a = racao,
                                fator_b = temperatura, blocos = bloco)
  referencia <- anova_tipo_2(ganho ~ bloco + racao * temperatura, d)

  expect_equal(resultado$nomes$delineamento, "dbc")
  expect_equal(resultado$anova$fonte,
               c("bloco", "racao", "temperatura", "racao:temperatura", "Resíduos"))
  expect_equal(resultado$anova$f[1:4], referencia$`F value`[1:4])

  tabela <- exibir_teste(resultado)
  expect_equal(tabela$body$dataset$Fonte,
               c("Blocos", "racao", "temperatura", "racao × temperatura", "Resíduo"))
  expect_match(escrever_resultados(resultado)$teste, "descontada a variação entre os blocos,")
})

test_that("com parcela perdida, a Tipo II não depende da ordem dos fatores", {
  d <- dados_com_interacao()[-c(1, 14), ]
  ab <- comparar_fatores(d, resposta = ganho, fator_a = racao, fator_b = temperatura)
  ba <- comparar_fatores(d, resposta = ganho, fator_a = temperatura, fator_b = racao)

  expect_equal(ab$amostra$usadas, 22)
  expect_equal(ab$anova$f[1], ba$anova$f[2])
  expect_equal(ab$anova$f[2], ba$anova$f[1])
})


# As funções para qualquer análise ----------------------------------------------

test_that("efeito, textos, tabelas e gráficos servem ao fatorial", {
  d <- dados_com_interacao()
  resultado <- comparar_fatores(d, resposta = ganho, fator_a = racao, fator_b = temperatura,
                                rotulo_resposta = "Ganho (g)", rotulo_fator_a = "Ração",
                                rotulo_fator_b = "Temperatura")

  efeito <- medir_efeito(resultado)
  expect_equal(efeito$efeito[1:3], c("Ração", "Temperatura", "Ração × Temperatura"))
  f <- resultado$anova$f[1:3]
  gl <- resultado$anova$gl[1:3]
  expect_equal(efeito$valor[1:3], f * gl / (f * gl + 18))

  textos <- escrever_resultados(resultado, tabela_anova = "@tbl-anova")
  expect_s3_class(textos, "clara_textos")
  expect_true(all(c("teste", "comparacoes", "nota_tabela", "nota_anova",
                    "legenda_figura") %in% names(textos)))
  expect_match(textos$teste, "indicou interação significativa")
  expect_match(textos$teste, "(@tbl-anova)", fixed = TRUE)
  expect_match(textos$nota_anova, "CV")
  expect_false(any(grepl("<<", unlist(textos), fixed = TRUE)))

  teste <- exibir_teste(resultado, nota = textos$nota_anova)
  expect_s3_class(teste, "flextable")
  expect_equal(teste$body$dataset$Fonte,
               c("Ração", "Temperatura", "Ração × Temperatura", "Resíduo"))

  resumo <- exibir_resumo(resultado, nota = textos$nota_tabela)
  expect_equal(names(resumo$body$dataset), c("Ração", "Temperatura 26C", "Temperatura 30C"))
  expect_match(resumo$body$dataset[["Temperatura 30C"]][2], "aA$")

  expect_s3_class(grafico_interacao(resultado), "ggplot")
  expect_s3_class(grafico_residuos(resultado), "ggplot")
  expect_s3_class(grafico_qq(resultado), "ggplot")
  expect_error(grafico_medias(resultado), "comparar_medias")
  # A recusa aponta a figura do fatorial, e não a de outra análise.
  expect_error(grafico_medias(resultado), "a figura é grafico_interacao")
  expect_error(grafico_medianas(resultado), "a figura é grafico_interacao")
  expect_error(grafico_reta(resultado), "a figura é grafico_interacao")
  expect_error(escrever_resultados(resultado, destacar = "R1"), "maior")
})

test_that("sem interação, a tabela mostra as médias de cada fator", {
  d <- dados_sem_interacao()
  resultado <- comparar_fatores(d, resposta = peso, fator_a = densidade, fator_b = salinidade)
  tabela <- exibir_resumo(resultado)

  expect_equal(names(tabela$body$dataset), c("Fator", "Nível", "Média", "IC 95%"))
  expect_match(escrever_resultados(resultado)$teste, "não indicou interação")
  expect_s3_class(grafico_interacao(resultado, haste = "ep", mostrar_pontos = FALSE), "ggplot")
})


# Mensagens de erro ---------------------------------------------------------------

test_that("as mensagens explicam o que falta", {
  d <- dados_com_interacao()
  expect_error(comparar_fatores(d, ganho, racao, racao), "colunas diferentes")
  expect_error(comparar_fatores(d[!(d$racao == "R2" & d$temperatura == "30C"), ],
                                ganho, racao, temperatura),
               "R2 e 30C não tem dados")
  expect_error(comparar_fatores(d, ganho, racao, temperatura, blocos = racao),
               "colunas próprias")
  sem_repeticao <- d[!duplicated(d[c("racao", "temperatura")]), ]
  expect_error(comparar_fatores(sem_repeticao, ganho, racao, temperatura), "observações")
})
