# Câmbio manual (am = 1) pelo peso (wt): dados do próprio R, sempre à mão.
ajustar_carros <- function(...) {
  prever_ocorrencia(mtcars, resposta = am, preditor = wt, evento = 1, ...)
}

test_that("os coeficientes e a razão de chances são os do glm()", {
  resultado  <- ajustar_carros()
  referencia <- glm(am ~ wt, family = binomial, data = mtcars)

  expect_s3_class(resultado, "clara_logistica")
  expect_equal(resultado$coeficientes$estimativa, unname(coef(referencia)))
  expect_equal(resultado$coeficientes$ep,
               unname(summary(referencia)$coefficients[, "Std. Error"]))
  expect_equal(resultado$coeficientes$termo, c("intercepto", "wt"))
  expect_equal(resultado$coeficientes$razao_chances[2], exp(unname(coef(referencia)[2])))
  expect_true(is.na(resultado$coeficientes$razao_chances[1]))
  expect_equal(resultado$coeficientes$rc_ic_inf[2],
               exp(resultado$coeficientes$ic_inf[2]))
})

test_that("o teste da razão de verossimilhança e a AUC conferem com o R", {
  resultado  <- ajustar_carros()
  referencia <- glm(am ~ wt, family = binomial, data = mtcars)
  nulo       <- glm(am ~ 1, family = binomial, data = mtcars)
  rv         <- anova(nulo, referencia, test = "Chisq")

  expect_equal(resultado$ajuste$qui2, rv$Deviance[2])
  expect_equal(resultado$ajuste$p, rv$`Pr(>Chi)`[2])

  # A AUC pelos postos é a estatística de Mann-Whitney dividida por n1 × n0.
  prevista <- fitted(referencia)
  w <- suppressWarnings(wilcox.test(prevista[mtcars$am == 1], prevista[mtcars$am == 0]))
  expect_equal(resultado$ajuste$auc, unname(w$statistic) / (13 * 19))
})

test_that("o L50 e o seu erro padrão são os do MASS::dose.p()", {
  skip_if_not_installed("MASS")
  resultado  <- ajustar_carros(probabilidades = c(0.5, 0.9), nome_pontos = "P")
  referencia <- glm(am ~ wt, family = binomial, data = mtcars)
  dose       <- MASS::dose.p(referencia, p = c(0.5, 0.9))

  expect_equal(resultado$pontos$nome, c("P50", "P90"))
  expect_equal(resultado$pontos$valor, as.numeric(dose), ignore_attr = TRUE)
  expect_equal(resultado$pontos$ep, as.numeric(attr(dose, "SE")), ignore_attr = TRUE)
  expect_true(all(resultado$pontos$dentro_da_faixa))
})

test_that("os pressupostos trazem a calibração, a forma e os eventos", {
  resultado <- ajustar_carros()
  expect_equal(resultado$pressupostos$teste,
               c("Hosmer-Lemeshow", "Box-Tidwell", "Regra de 10 eventos por preditor"))
  expect_equal(resultado$pressupostos$estatistica[3], 13)
  expect_equal(resultado$pressupostos$leitura[3], "eventos suficientes")
  expect_equal(sum(resultado$calibracao$n), 32)

  # Com valores zero ou negativos no preditor, o Box-Tidwell sai da receita.
  carros <- transform(mtcars, wt_centrado = wt - mean(wt))
  centrado <- prever_ocorrencia(carros, resposta = am, preditor = wt_centrado, evento = 1)
  expect_false(is.element("Box-Tidwell", centrado$pressupostos$teste))
})

test_that("o evento é escrito na chamada e conferido", {
  carros <- transform(mtcars, cambio = ifelse(am == 1, "manual", "automatico"))

  expect_error(prever_ocorrencia(carros, resposta = cambio, preditor = wt),
               "Diga qual categoria")
  expect_error(prever_ocorrencia(carros, resposta = cambio, preditor = wt, evento = "Manual"),
               "não é uma categoria")
  expect_error(prever_ocorrencia(mtcars, resposta = cyl, preditor = wt, evento = 4),
               "3 categorias")
  expect_error(prever_ocorrencia(carros, resposta = cambio, preditor = wt, evento = "manual",
                                 probabilidades = 1.5),
               "probabilidades")

  # O evento escolhido vira o 1: trocar o evento inverte o sinal da inclinação.
  manual     <- prever_ocorrencia(carros, resposta = cambio, preditor = wt, evento = "manual")
  automatico <- prever_ocorrencia(carros, resposta = cambio, preditor = wt, evento = "automatico")
  expect_equal(manual$coeficientes$estimativa, ajustar_carros()$coeficientes$estimativa)
  expect_equal(automatico$coeficientes$estimativa[2], -manual$coeficientes$estimativa[2])
})

test_that("linhas sem resposta ou preditor ficam de fora e são contadas", {
  carros <- mtcars
  carros$wt[c(1, 4)] <- NA
  resultado <- prever_ocorrencia(carros, resposta = am, preditor = wt, evento = 1)

  expect_equal(resultado$amostra$total, 32)
  expect_equal(resultado$amostra$usadas, 30)
  expect_equal(resultado$amostra$excluidas, 2)
  expect_equal(resultado$amostra$eventos + resultado$amostra$nao_eventos, 30)
  expect_false(is.element(1, resultado$dados$linha_da_base))
})

test_that("a receita copiada dá o mesmo resultado, sem a ClaRa", {
  saida <- capture.output(
    resultado <- ajustar_carros(mostrar_codigo = TRUE)
  )
  copiado <- rodar_receita_copiada(receita_mostrada(saida), list(mtcars = mtcars))

  expect_equal(copiado$coeficientes, resultado$coeficientes)
  expect_equal(copiado$ajuste, resultado$ajuste)
  expect_equal(copiado$pontos, resultado$pontos)
  expect_equal(copiado$pressupostos, resultado$pressupostos)
})

test_that("as funções para qualquer análise servem à logística", {
  resultado <- ajustar_carros()

  efeito <- medir_efeito(resultado)
  expect_equal(efeito$valor, c(resultado$coeficientes$razao_chances[2], resultado$ajuste$auc))

  textos <- escrever_resultados(resultado)
  expect_s3_class(textos, "clara_textos")
  expect_true(all(nzchar(unlist(textos[c("teste", "chances", "pontos", "efeito", "sintese")]))))
  expect_match(textos$teste, "razão de verossimilhança")

  expect_s3_class(exibir_teste(resultado, nota = textos$nota_tabela), "flextable")
  # B e EP com 4 casas, quaisquer que sejam as casas pedidas: por unidade do
  # preditor, o coeficiente costuma ser pequeno (0,0335 por milímetro).
  coeficientes <- exibir_teste(resultado, casas = 1)$body$dataset
  expect_equal(coeficientes$B[2],
               formatC(resultado$coeficientes$estimativa[2], format = "f", digits = 4, decimal.mark = ","))
  expect_equal(coeficientes$EP[2],
               formatC(resultado$coeficientes$ep[2], format = "f", digits = 4, decimal.mark = ","))
  expect_s3_class(exibir_resumo(resultado, nota = textos$nota_pontos), "flextable")
  expect_s3_class(grafico_probabilidade(resultado, classes = 5), "ggplot")
  expect_s3_class(grafico_residuos(resultado), "ggplot")
  expect_error(grafico_qq(resultado), "grafico_residuos")
  expect_error(grafico_reta(resultado), "grafico_probabilidade")
})

test_that("o print mostra o relatório da logística", {
  saida <- capture.output(print(ajustar_carros()))
  expect_true(any(grepl("Regressão logística", saida)))
  expect_true(any(grepl("Pontos da curva", saida)))
})

test_that("o cabezon dá o L50 de maturação", {
  skip_if_not_installed("FSAdata")
  cabezon <- carregar_dados("cabezon_maturidade")
  cabezon <- cabezon[cabezon$maturidade != "desconhecida", ]
  resultado <- prever_ocorrencia(cabezon,
                                 resposta       = maturidade,
                                 preditor       = comprimento_total_cm,
                                 evento         = "madura",
                                 probabilidades = 0.5,
                                 nome_pontos    = "L")
  expect_equal(resultado$amostra$eventos, 453)
  expect_equal(resultado$pontos$nome, "L50")
  expect_equal(round(resultado$pontos$valor, 2), 43.87)
})
