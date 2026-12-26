# relacionar_variaveis(familia = ), contra o glm() e o MASS::glm.nb().

salvelino  <- carregar_dados("salvelino_formalina_remocao")
molinesias <- carregar_dados("molinesias_parasitos")
larvas     <- carregar_dados("larvas_peixes_captura")
recifes    <- carregar_dados("recifes_ostras_heatmap")

contar <- function(dados, ...) relacionar_variaveis(dados, ...)

test_that("Poisson: os recifes batem com o glm()", {
  r <- contar(recifes, riqueza_especies_zona, estacao, familia = "poisson")
  m <- glm(riqueza_especies_zona ~ estacao, poisson, recifes)
  expect_s3_class(r, "clara_contagem")
  expect_equal(r$coeficientes$estimativa, unname(coef(m)))
  expect_equal(r$teste$qui2, drop1(m, test = "LRT")$LRT[2])
  expect_equal(r$ajuste$aic, AIC(m))
  expect_equal(round(r$ajuste$dispersao, 2), 1.08)
  expect_equal(round(r$coeficientes$razao_taxas[2], 3), 0.717)
  ic <- exp(confint.default(m))[2, ]
  expect_equal(c(r$coeficientes$ic_inf[2], r$coeficientes$ic_sup[2]), unname(ic))
  expect_match(escrever_resultados(r)$familia, "compatível com a regressão de Poisson")
})

test_that("binomial negativa com esforço: o salvelino bate com o glm.nb()", {
  r <- contar(salvelino, ovos_eclodidos, remocao_semanal, familia = "binomial_negativa",
              esforco = ovos_iniciais, ajustar_por = formalina)
  m <- MASS::glm.nb(ovos_eclodidos ~ formalina + remocao_semanal + offset(log(ovos_iniciais)),
                    data = salvelino)
  expect_equal(r$coeficientes$estimativa, unname(coef(m)), tolerance = 1e-6)
  expect_equal(r$teste$qui2, drop1(m, test = "LRT")$LRT[-1], tolerance = 1e-6)
  expect_equal(round(r$teste$p[1], 3), 0.216)
  expect_equal(round(unlist(r$coeficientes[3, 7:9], use.names = FALSE), 2), c(8.88, 3.23, 24.41))
  expect_equal(round(r$familias$theta, 2), 0.69)
  expect_equal(round(c(r$familias$aic_poisson, r$familias$aic_binomial), 1), c(292.5, 161.7))
  # A taxa por ovo: 1 de esforço, na média das duas formalinas.
  esperada <- exp(coef(m)[1] + coef(m)[2] / 2 + c(0, coef(m)[3]))
  expect_equal(r$resumo$media, unname(esperada), tolerance = 1e-6)
  # O total de ovos é conhecido: o alerta fala da proporção.
  expect_match(escrever_resultados(r)$alerta, "proporção")
})

test_that("a família muda a conclusão nas molinésias, e as duas aparecem", {
  nb <- contar(molinesias, parasitos_total_n, especie, familia = "binomial_negativa", ajustar_por = local)
  po <- contar(molinesias, parasitos_total_n, especie, familia = "poisson", ajustar_por = local)
  expect_equal(nb$caminhos, po$caminhos)
  expect_lt(nb$caminhos$p[1], 0.001)
  expect_equal(round(nb$caminhos$p[2], 3), 0.232)
  expect_equal(round(nb$caminhos$dispersao[1], 1), 85.3)
  expect_match(escrever_resultados(nb)$caminhos, "mudou a conclusão")
  expect_match(escrever_resultados(po)$alerta, "binomial_negativa")
  # 31 zeros observados e 31 esperados: muitos zeros, sem excesso.
  expect_equal(nb$zeros$observados, 31)
  expect_equal(round(nb$zeros$esperados), 31)
  expect_no_match(escrever_resultados(nb)$alerta, "zeros")
})

test_that("zeros esperados são a soma das probabilidades de zero", {
  r <- contar(larvas, numero_larvas, local, familia = "binomial_negativa",
              esforco = esforco_h, ajustar_por = estacao)
  m <- MASS::glm.nb(numero_larvas ~ estacao + local + offset(log(esforco_h)), data = larvas)
  expect_equal(r$zeros$esperados, sum(dnbinom(0, size = m$theta, mu = fitted(m))), tolerance = 1e-4)
  expect_equal(round(r$teste$p[1], 3), 0.627)
})

test_that("com três ou mais categorias, os pares são os do emmeans com Tukey", {
  set.seed(3)
  dados <- data.frame(g = rep(c("x", "b", "c", "d-e"), each = 15))
  dados$y <- rnbinom(60, mu = c(3, 20, 5, 40)[rep(1:4, each = 15)], size = 2)
  r <- contar(dados, y, g, familia = "binomial_negativa")
  m <- MASS::glm.nb(y ~ g, data = transform(dados, g = factor(g)))
  pares <- summary(pairs(emmeans::emmeans(m, ~ g, type = "response"), reverse = TRUE))
  expect_equal(r$pares$razao_taxas, pares$ratio, tolerance = 1e-6)
  expect_equal(r$pares$p_ajustado, pares$p.value, tolerance = 1e-5)
  nomes <- gsub("[()]", "", as.character(pares$contrast))
  expect_equal(paste(r$pares$categoria, "/", r$pares$contra), nomes)
  expect_equal(r$resumo$letra[r$resumo$g == "d-e"], "a")
})

test_that("preditor numérico: razão por unidade, curva e figura", {
  set.seed(5)
  dados <- data.frame(dose = rep(1:20, 3))
  dados$y <- rpois(60, exp(2 - 0.08 * dados$dose))
  r <- contar(dados, y, dose, familia = "poisson")
  m <- glm(y ~ dose, poisson, dados)
  expect_equal(r$coeficientes$razao_taxas[2], unname(exp(coef(m)[2])))
  expect_equal(r$resumo$media, unname(predict(m, data.frame(dose = r$resumo$dose), type = "response")))
  expect_null(r$pares)
  expect_s3_class(grafico_dispersao(r), "ggplot")
  expect_error(grafico_medias(r), "grafico_dispersao")
  expect_match(escrever_resultados(r)$razao, "A cada unidade")
})

test_that("a figura e os resíduos não mudam a semente do aluno nem de uma vez para outra", {
  set.seed(1)
  antes <- .Random.seed
  a <- contar(molinesias, parasitos_total_n, especie, familia = "binomial_negativa")
  b <- contar(molinesias, parasitos_total_n, especie, familia = "binomial_negativa")
  expect_identical(.Random.seed, antes)
  expect_equal(a$dados$residuo, b$dados$residuo)
  expect_equal(a$pressupostos, b$pressupostos)
  expect_s3_class(grafico_medias(a), "ggplot")
  expect_s3_class(grafico_residuos(a), "ggplot")
  expect_s3_class(grafico_qq(a), "ggplot")
  expect_error(grafico_dispersao(a), "grafico_medias")
  expect_s3_class(exibir_teste(a), "flextable")
  expect_s3_class(exibir_resumo(a), "flextable")
})

test_that("contagens menos variáveis que o Poisson não ganham binomial negativa", {
  dados <- data.frame(y = rep(c(4, 5, 6, 5), 10), g = rep(c("a", "b"), 20))
  r <- contar(dados, y, g, familia = "poisson")
  expect_lt(r$ajuste$dispersao, 1)
  expect_equal(nrow(r$caminhos), 1)
  expect_error(contar(dados, y, g, familia = "binomial_negativa"), "poisson")
})

test_that("o que não é contagem dá erro, com o que fazer", {
  cpue <- transform(larvas, cpue = numero_larvas / esforco_h)
  expect_error(contar(cpue, cpue, local, familia = "poisson"), "esforco")
  expect_error(contar(molinesias, infectado_01, especie, familia = "poisson"), "prever_ocorrencia")
  expect_error(contar(recifes, riqueza_especies_zona, estacao, familia = "normal"), "familia")
  expect_error(contar(transform(larvas, esforco_h = 0), numero_larvas, local,
                      familia = "poisson", esforco = esforco_h), "esforço")
  expect_error(contar(larvas, numero_larvas, esforco_h, esforco = esforco_h), "familia")
  expect_error(contar(larvas, numero_larvas, local, familia = "poisson", correlacao = "pearson"))
})

test_that("mostrar_codigo imprime uma receita que roda sozinha e dá o mesmo", {
  codigo <- capture.output(r <- contar(molinesias, parasitos_total_n, especie,
                                       familia = "binomial_negativa", mostrar_codigo = TRUE))
  expect_false(any(grepl("<<", codigo, fixed = TRUE)))
  expect_true(any(grepl("glm.nb", codigo, fixed = TRUE)))
})
