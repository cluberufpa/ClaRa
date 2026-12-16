# comparar_medias() com covariavel: a ANCOVA. Os números são conferidos
# contra o lm(), o car::Anova() (Tipo II) e o emmeans.

# Peso final de tilápias com três rações, com o peso inicial como
# covariável: R2 rende mais com o mesmo peso inicial.
dados_tilapias <- function() {
  data.frame(
    racao        = rep(c("R1", "R2", "R3"), each = 6),
    peso_inicial = c(10.2, 11.5, 12.1, 9.8, 13.0, 11.1,
                     12.4, 10.9, 9.5, 13.3, 11.8, 10.4,
                     11.0, 12.7, 10.1, 9.9, 13.5, 12.2),
    peso_final   = c(41.3, 44.0, 45.9, 40.1, 47.2, 43.4,
                     49.8, 46.2, 43.7, 52.4, 48.9, 45.8,
                     42.9, 47.1, 41.0, 40.8, 49.0, 46.1)
  )
}

# Retas que não são paralelas: a inclinação muda de um grupo para o outro.
dados_sem_paralelismo <- function() {
  set.seed(7)
  d <- data.frame(grupo = rep(c("A", "B"), each = 15),
                  x     = rep(seq(1, 15), times = 2))
  d$y <- ifelse(d$grupo == "A", 5 + 1 * d$x, 5 + 3 * d$x) + stats::rnorm(30, sd = 1)
  d
}

ancova_tilapias <- function() {
  comparar_medias(dados_tilapias(), resposta = peso_final, grupos = racao,
                  covariavel = peso_inicial)
}

# A análise -------------------------------------------------------------------

test_that("a tabela é a Tipo II do car, e a inclinação, a do lm()", {
  d <- dados_tilapias()
  resultado <- ancova_tilapias()
  modelo <- stats::lm(peso_final ~ peso_inicial + racao, data = d)
  referencia <- as.data.frame(car::Anova(modelo, type = 2))

  expect_s3_class(resultado, "clara_ancova")
  expect_s3_class(resultado, "clara_medias")
  expect_equal(resultado$nomes$analise, "ancova")
  expect_equal(resultado$anova$fonte, c("peso_inicial", "racao", "Resíduos"))
  expect_equal(resultado$anova$f[1:2], referencia$`F value`[1:2])
  expect_equal(resultado$anova$p[1:2], referencia$`Pr(>F)`[1:2])
  expect_equal(resultado$anova$gl, referencia$Df)
  expect_equal(resultado$inclinacao$estimativa, unname(stats::coef(modelo)["peso_inicial"]))
  expect_equal(resultado$covariavel_media, mean(d$peso_inicial))
})

test_that("as médias ajustadas e o Tukey são os do emmeans", {
  d <- dados_tilapias()
  resultado <- ancova_tilapias()
  d$racao <- factor(d$racao)
  modelo <- stats::lm(peso_final ~ peso_inicial + racao, data = d)
  medias <- summary(emmeans::emmeans(modelo, ~ racao))
  pares  <- summary(graphics::pairs(emmeans::emmeans(modelo, ~ racao)))

  expect_equal(resultado$resumo$media_ajustada, medias$emmean)
  expect_equal(resultado$resumo$ic_inf, medias$lower.CL)
  expect_equal(resultado$pares$p_ajustado, pares$p.value)
  expect_equal(resultado$pares$comparacao, c("R1 - R2", "R1 - R3", "R2 - R3"))
  expect_equal(unname(resultado$resumo$letra), c("b", "a", "b"))
  # O resumo guarda também a média observada e a da covariável.
  expect_equal(resultado$resumo$media, as.vector(tapply(d$peso_final, d$racao, mean)))
  expect_equal(resultado$resumo$covariavel, as.vector(tapply(d$peso_inicial, d$racao, mean)))
})

test_that("o paralelismo é o teste da interação covariável × grupos", {
  d <- dados_sem_paralelismo()
  resultado <- comparar_medias(d, resposta = y, grupos = grupo, covariavel = x)
  d$grupo <- factor(d$grupo)
  referencia <- stats::anova(stats::lm(y ~ x + grupo, data = d),
                             stats::lm(y ~ x * grupo, data = d))

  paralelismo <- resultado$pressupostos[resultado$pressupostos$pressuposto == "Paralelismo das retas", ]
  expect_equal(paralelismo$p, referencia$`Pr(>F)`[2])
  expect_lt(paralelismo$p, 0.05)
  # Com dois grupos, a ANCOVA continua sendo a ANCOVA, e não o teste t.
  expect_equal(resultado$nomes$analise, "ancova")
  expect_match(escrever_resultados(resultado)$alerta, "retas não são paralelas")
})

test_that("a receita copiada dá o mesmo resultado", {
  d     <- dados_tilapias()
  saida <- capture.output(
    resultado <- comparar_medias(d, resposta = peso_final, grupos = racao,
                                 covariavel = peso_inicial, mostrar_codigo = TRUE)
  )
  copia <- rodar_receita_copiada(receita_mostrada(saida), list(d = d))

  expect_equal(copia$anova, resultado$anova)
  expect_equal(copia$resumo, resultado$resumo)
  expect_equal(copia$pares, resultado$pares)
})


# As funções para qualquer análise ----------------------------------------------

test_that("efeito, textos, tabelas e gráficos servem à ANCOVA", {
  resultado <- comparar_medias(dados_tilapias(), resposta = peso_final, grupos = racao,
                               covariavel = peso_inicial,
                               rotulo_resposta = "Peso final (g)", rotulo_grupos = "Ração",
                               rotulo_covariavel = "Peso inicial (g)")

  efeito <- medir_efeito(resultado)
  expect_equal(efeito$medida, c("η² parcial", "ω² parcial"))
  linha <- resultado$anova[resultado$anova$fonte == "racao", ]
  expect_equal(efeito$valor[1], effectsize::F_to_eta2(linha$f, linha$gl, 14)$Eta2_partial)

  textos <- escrever_resultados(resultado, tabela_anova = "@tbl-anova", destacar = "R3")
  expect_false(any(grepl("<<", unlist(textos), fixed = TRUE)))
  expect_match(textos$teste, "análise de covariância (@tbl-anova)", fixed = TRUE)
  expect_match(textos$comparacoes, "diferiram R1 e R2")
  expect_match(textos$destaque, "^A média ajustada de Peso final \\(g\\) em R3")
  expect_match(textos$nota_tabela, "Peso inicial (g) na média geral (11,41)", fixed = TRUE)

  teste <- exibir_teste(resultado)
  expect_equal(teste$body$dataset$Fonte, c("Peso inicial (g)", "Ração", "Resíduo"))
  resumo <- exibir_resumo(resultado)
  expect_equal(names(resumo$body$dataset),
               c("Ração", "n", "Peso inicial (g)", "Média observada ± DP", "Média ajustada", "IC 95%"))

  expect_s3_class(grafico_retas_paralelas(resultado), "ggplot")
  expect_s3_class(grafico_retas_paralelas(resultado, mostrar_retas_livres = TRUE), "ggplot")
  expect_s3_class(grafico_residuos(resultado), "ggplot")
  expect_s3_class(grafico_qq(resultado), "ggplot")
  expect_s3_class(grafico_pares(resultado), "ggplot")
  expect_error(grafico_medias(resultado), "grafico_retas_paralelas")
  expect_error(grafico_interacao(resultado), "a figura é grafico_retas_paralelas")
  expect_error(grafico_reta(resultado), "a figura é grafico_retas_paralelas")
  expect_output(print(resultado), "ANCOVA")
})

test_that("as mensagens explicam o que não combina com a covariável", {
  d <- dados_tilapias()
  expect_error(comparar_medias(d, peso_final, racao, covariavel = racao),
               "coluna própria")
  expect_error(comparar_medias(d, peso_final, racao, covariavel = peso),
               "não encontrada")
  d$lote <- rep(c("L1", "L2"), 9)
  expect_error(comparar_medias(d, peso_final, racao, covariavel = lote), "numérica")
  expect_error(comparar_medias(d, peso_final, racao, covariavel = peso_inicial, blocos = lote),
               "sem controle local")
  expect_error(comparar_medias(d, peso_final, racao, covariavel = peso_inicial,
                               variancias_iguais = FALSE),
               "não há versão de Welch")
  expect_error(grafico_retas_paralelas(comparar_medias(d, peso_final, racao)),
               "a figura é grafico_medias")
})
