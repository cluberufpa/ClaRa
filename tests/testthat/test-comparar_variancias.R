# comparar_variancias(), contra as contas do R comum.

femeas <- subset(pinguins, especie == "Adelie" & sexo == "fêmea")
machos <- subset(pinguins, especie == "Adelie" & sexo == "macho")

# O intervalo de Bonett (2006) escrito à parte, para um DP e para a razão.
bonett_dp <- function(x, z = qnorm(0.975)) {
  n  <- length(x)
  g  <- n * sum((x - mean(x, trim = 1 / (2 * sqrt(n - 4))))^4) / sum((x - mean(x))^2)^2
  ep <- n / (n - z) * sqrt((g - (n - 3) / n) / (n - 1))
  sqrt(exp(log(n / (n - z) * var(x)) + c(-1, 1) * z * ep))
}

test_that("duas variâncias: o F é o do var.test() e o Levene, o do car", {
  casos <- list(
    list(camarao_vannamei_biometria, "peso_g", "origem", 15.64),
    list(captura_pescada_amarela, "peso_balanca", "periodo_sazonal", 1.46),
    list(artemia_racao, "taxa_crescimento_mg_dia", "racao", 0.97)
  )
  for (caso in casos) {
    dados   <- caso[[1]]
    formula <- reformulate(caso[[3]], caso[[2]])
    r <- comparar_variancias(dados, resposta = !!caso[[2]], grupos = !!caso[[3]], normalidade = TRUE)
    f      <- var.test(formula, data = dados)
    levene <- car::leveneTest(formula, data = transform(dados, g = 1))
    expect_equal(r$teste$f, unname(f$statistic))
    expect_equal(round(r$teste$f, 2), caso[[4]])
    expect_equal(r$teste$p, f$p.value)
    expect_equal(c(r$teste$gl1, r$teste$gl2), unname(f$parameter))
    expect_equal(c(r$teste$ic_inf, r$teste$ic_sup), as.numeric(f$conf.int))
    expect_equal(r$teste$razao_dp^2, r$teste$razao)
    expect_equal(r$caminhos$f[2], levene$`F value`[1])
    expect_equal(r$caminhos$p[2], levene$`Pr(>F)`[1])
    expect_equal(r$caminhos$papel, c("conclusão", "conferência"))
  }
})

test_that("normalidade = FALSE troca o caminho que conclui, sem mudar os números", {
  com <- comparar_variancias(camarao_vannamei_biometria, peso_g, origem, normalidade = TRUE)
  sem <- comparar_variancias(camarao_vannamei_biometria, peso_g, origem, normalidade = FALSE)
  expect_equal(sem$teste$teste, "Levene")
  expect_equal(sem$caminhos[-3], com$caminhos[-3])
  expect_equal(sem$teste$f, sem$caminhos$f[2])
  expect_equal(round(c(sem$teste$ic_inf, sem$teste$ic_sup), 2), c(4.13, 55.28))
  dp <- bonett_dp(subset(camarao_vannamei_biometria, origem == "viveiro_academico")$peso_g)
  expect_equal(c(sem$resumo$dp_inf[2], sem$resumo$dp_sup[2]), dp)

  expect_match(escrever_resultados(com)$alerta, "normalidade = FALSE")
  expect_no_match(escrever_resultados(sem)$alerta, "normalidade = FALSE")
  expect_output(print(com), "Prefira normalidade = FALSE")
})

test_that("uma variância: o qui-quadrado e o intervalo do DP batem com a conta à mão", {
  r <- comparar_variancias(femeas, resposta = massa_g, dp_referencia = 300, normalidade = TRUE)
  x <- femeas$massa_g
  q <- 72 * var(x) / 300^2
  expect_equal(r$teste$estatistica, q)
  expect_equal(round(q, 2), 58.05)
  expect_equal(r$teste$p, 2 * pchisq(q, 72))
  expect_equal(c(r$teste$ic_inf, r$teste$ic_sup), sqrt(72 * var(x) / qchisq(c(0.975, 0.025), 72)))
  expect_equal(c(r$caminhos$ic_inf[2], r$caminhos$ic_sup[2]), bonett_dp(x))

  m <- comparar_variancias(machos, resposta = massa_g, dp_referencia = 300, normalidade = TRUE)
  expect_equal(round(c(m$teste$estatistica, m$teste$p), 3), c(96.223, 0.060))
})

test_that("a hipótese unilateral soma um com a oposta e abre o intervalo de um lado", {
  for (normal in c(TRUE, FALSE)) {
    dois <- lapply(c("maior", "menor"), function(lado)
      comparar_variancias(captura_pescada_amarela, peso_balanca, periodo_sazonal,
                          normalidade = normal, alternativa = lado))
    uma <- lapply(c("maior", "menor"), function(lado)
      comparar_variancias(femeas, massa_g, dp_referencia = 300,
                          normalidade = normal, alternativa = lado))
    expect_equal(dois[[1]]$teste$p + dois[[2]]$teste$p, 1)
    expect_equal(uma[[1]]$teste$p + uma[[2]]$teste$p, 1)
    for (par in list(dois, uma)) {
      expect_equal(par[[1]]$teste$ic_sup, Inf)
      expect_equal(par[[2]]$teste$ic_inf, 0)
    }
    expect_lt(dois[[1]]$teste$p, 0.05)
    expect_match(escrever_resultados(dois[[1]])$teste, "a variância de chuvoso é maior que a de seco")
    expect_match(escrever_resultados(dois[[2]])$precisao, "sentido contrário")
  }
})

test_that("o p de Bonett e o intervalo dele dizem a mesma coisa", {
  for (referencia in c(230, 239, 240, 300, 311, 312, 350)) {
    r <- comparar_variancias(femeas, massa_g, dp_referencia = referencia, normalidade = FALSE)
    fora <- referencia < r$teste$ic_inf || referencia > r$teste$ic_sup
    expect_equal(r$teste$p < 0.05, fora)
  }
})

test_that("médias muito diferentes trazem o CV; médias parecidas, não", {
  textos <- escrever_resultados(comparar_variancias(camarao_vannamei_biometria, peso_g, origem, normalidade = TRUE))
  expect_match(textos$cv, "18,9% e 16,3%", fixed = TRUE)
  textos <- escrever_resultados(comparar_variancias(captura_pescada_amarela, peso_balanca,
                                                    periodo_sazonal, normalidade = TRUE))
  expect_equal(textos$cv, "")

  # Com valores negativos, não há CV nem coluna dele.
  frio <- transform(artemia_racao, taxa = taxa_crescimento_mg_dia - 4)
  r <- comparar_variancias(frio, taxa, racao, normalidade = TRUE)
  expect_true(all(is.na(r$resumo$cv)))
  expect_false(is.element("CV (%)", exibir_resumo(r)$col_keys))
  expect_equal(nrow(medir_efeito(r)), 2)
  expect_equal(escrever_resultados(r)$cv, "")
})

test_that("sem evidência, a precisão mostra o que os dados não excluem", {
  textos <- escrever_resultados(comparar_variancias(artemia_racao, taxa_crescimento_mg_dia, racao, normalidade = TRUE))
  expect_match(textos$precisao, "entre 0,49 e 1,98 vezes", fixed = TRUE)
  expect_match(textos$alerta, "não detectou desvio")
})

test_that("caminhos opostos: o alerta depende da normalidade", {
  # Um valor extremo em cada caso separa o F do Levene.
  dados <- data.frame(y = c(1:19 / 10, 6, 1:20 / 10), g = rep(c("a", "b"), each = 20))
  com <- comparar_variancias(dados, y, g, normalidade = TRUE)
  expect_true(com$caminhos$p[1] < 0.05 && com$caminhos$p[2] > 0.05)
  expect_match(escrever_resultados(com)$alerta, "não se sustenta")
  sem <- comparar_variancias(dados, y, g, normalidade = FALSE)
  expect_match(escrever_resultados(sem)$alerta, "fica a do Levene")
})

test_that("tabelas, figuras e frases funcionam nos dois casos", {
  casos <- list(
    comparar_variancias(captura_pescada_amarela, peso_balanca, periodo_sazonal, normalidade = TRUE),
    comparar_variancias(captura_pescada_amarela, peso_balanca, periodo_sazonal, normalidade = FALSE),
    comparar_variancias(femeas, massa_g, dp_referencia = 300, normalidade = TRUE),
    comparar_variancias(femeas, massa_g, dp_referencia = 300, normalidade = FALSE)
  )
  for (r in casos) {
    textos <- escrever_resultados(r)
    expect_s3_class(exibir_teste(r, nota = textos$nota_teste), "flextable")
    expect_s3_class(exibir_resumo(r, nota = textos$nota_tabela), "flextable")
    expect_no_match(paste(textos$nota_teste, textos$nota_tabela), "*", fixed = TRUE)
    expect_no_error(ggplot2::ggplot_build(grafico_boxplot(r, titulo = "Variação", fonte = "serif")))
    expect_no_error(ggplot2::ggplot_build(grafico_qq(r)))
    expect_output(print(r), "Os dois caminhos")
    expect_false(any(grepl("NA", unlist(textos))))
  }
  expect_no_error(ggplot2::ggplot_build(grafico_residuos(casos[[1]])))
  expect_error(grafico_residuos(casos[[3]]), "grafico_qq")
  expect_error(grafico_medias(casos[[1]]), "grafico_boxplot")
  expect_equal(medir_efeito(casos[[3]])$valor[1], sd(femeas$massa_g) / 300)
})

test_that("a receita copiada dá o mesmo resultado sem a ClaRa", {
  capturas <- captura_pescada_amarela
  saida <- capture.output(r <- capturas |>
    comparar_variancias(peso_balanca, periodo_sazonal, normalidade = FALSE, mostrar_codigo = TRUE))
  copiada <- rodar_receita_copiada(receita_mostrada(saida), list(capturas = capturas))
  expect_equal(copiada$teste, r$teste)

  saida <- capture.output(r <- femeas |>
    comparar_variancias(massa_g, dp_referencia = 300, mostrar_codigo = TRUE, normalidade = TRUE))
  copiada <- rodar_receita_copiada(receita_mostrada(saida), list(femeas = femeas))
  expect_equal(copiada$teste, r$teste)
})

test_that("as linhas sem resposta ou grupo saem e são contadas", {
  r <- comparar_variancias(subset(pinguins, especie == "Gentoo"), massa_g, sexo, normalidade = TRUE)
  expect_equal(r$amostra$total - r$amostra$usadas, r$amostra$excluidas)
  expect_gt(r$amostra$excluidas, 0)
  expect_match(escrever_resultados(r)$amostra, "foram excluídas")
})

test_that("os erros dizem o que fazer", {
  dados <- data.frame(y = c(1:6, 3:8), g = rep(c("a", "b"), each = 6), igual = 1)
  expect_error(comparar_variancias(dados, y, normalidade = TRUE), "grupos = .*dp_referencia =")
  expect_error(comparar_variancias(dados, grupos = g, normalidade = TRUE), "resposta =")
  expect_error(comparar_variancias(dados, y, g, dp_referencia = 2, normalidade = TRUE), "não as duas")
  expect_error(comparar_variancias(dados, y, dp_referencia = 0, normalidade = TRUE), "maior que zero")
  expect_error(comparar_variancias(dados, y, dp_referencia = c(1, 2), normalidade = TRUE), "sqrt")
  expect_error(comparar_variancias(dados, y, dp_referencia = NA_real_, normalidade = TRUE), "maior que zero")
  expect_error(comparar_variancias(dados, y, dp_referencia = 2, rotulo_grupos = "G", normalidade = TRUE), "não há grupos")
  expect_error(comparar_variancias(dados, y, g, normalidade = "sim"), "TRUE ou FALSE")
  expect_error(comparar_variancias(dados, nada, g, normalidade = TRUE), "Coluna não encontrada")
  expect_error(comparar_variancias(dados, g, y, normalidade = TRUE), "numérica")
  expect_error(comparar_variancias(dados, igual, g, normalidade = TRUE), "não há variação")
  expect_error(comparar_variancias(dados[1:10, ], y, g, normalidade = TRUE), "pelo menos 5.*Confira: b")
  expect_error(comparar_variancias(subset(dados, g == "a"), y, g, normalidade = TRUE), "dois grupos")
  expect_error(comparar_variancias(pinguins, massa_g, especie, normalidade = TRUE), "há 3 com dados.*Levene")
})
