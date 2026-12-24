# Duas proporções: os dois sexos dos lebistes, com e sem parasitos.
lebistes <- subset(carregar_dados("lebistes_parasitos"), sexo != "juvenil")

test_that("com dois grupos, duas categorias e evento, a diferença é a de Newcombe", {
  # Exemplo publicado de Newcombe (1998): 56 de 70 contra 48 de 80.
  base <- data.frame(grupo = c("a", "a", "b", "b"), resposta = c("sim", "não", "sim", "não"),
                     n_peixes = c(56, 14, 48, 32))
  resultado <- comparar_proporcoes(base, resposta = resposta, grupos = grupo,
                                   frequencia = n_peixes, evento = "sim")
  expect_equal(resultado$diferenca$diferenca, 0.2)
  expect_equal(round(c(resultado$diferenca$ic_inf, resultado$diferenca$ic_sup), 4),
               c(0.0524, 0.3339))

  # Sem evento, ou com mais categorias, não há uma diferença a estimar.
  expect_null(comparar_proporcoes(base, resposta = resposta, grupos = grupo,
                                  frequencia = n_peixes)$diferenca)
})

test_that("o p é o do prop.test() e o do fisher.test(), nas três hipóteses", {
  n     <- c(722, 501)
  total <- c(1951, 1520)
  for (i in names(alternativas_r)) {
    qui <- comparar_proporcoes(lebistes, resposta = presenca_parasito, grupos = sexo,
                               evento = 1, teste = "qui_quadrado", alternativa = i)
    exato <- comparar_proporcoes(lebistes, resposta = presenca_parasito, grupos = sexo,
                                 evento = 1, teste = "exato", alternativa = i)
    do_r <- prop.test(n, total, correct = FALSE, alternative = alternativas_r[[i]])
    expect_equal(qui$teste$p, do_r$p.value)
    expect_equal(qui$teste$estatistica, unname(do_r$statistic))
    do_r <- fisher.test(cbind(n, total - n), alternative = alternativas_r[[i]])
    expect_equal(exato$teste$p, unname(do_r$p.value))
  }
})

test_that("rotulo_evento vai aos textos e à figura, e o IC da diferença não é unilateral", {
  resultado <- comparar_proporcoes(lebistes, resposta = presenca_parasito, grupos = sexo,
                                   evento = 1, rotulo_evento = "peixes parasitados",
                                   alternativa = "maior")
  textos <- escrever_resultados(resultado)
  expect_match(textos$teste, "peixes parasitados é maior em fêmea que em macho")
  expect_match(textos$proporcoes, "A diferença, fêmea menos macho, foi de 4,0 pontos percentuais")
  expect_match(textos$residuos, "peixes parasitados em fêmea")
  expect_false(any(grepl("<<|\\bNA\\b", unlist(textos))))
  expect_true(is.element("IC 95%", names(exibir_teste(resultado)$body$dataset)))
  expect_equal(grafico_proporcoes(resultado)$labels$x, "Proporção de peixes parasitados")
  expect_output(print(resultado), "Newcombe")
})

test_that("a receita copiada de duas proporções dá o mesmo resultado", {
  saida <- capture.output(
    resultado <- comparar_proporcoes(lebistes, resposta = presenca_parasito, grupos = sexo,
                                     evento = 1, teste = "exato", alternativa = "menor",
                                     mostrar_codigo = TRUE)
  )
  copiado <- rodar_receita_copiada(receita_mostrada(saida), list(lebistes = lebistes))
  expect_equal(copiado$teste, resultado$teste)
  expect_equal(copiado$diferenca, resultado$diferenca)
})

test_that("a unilateral pede duas proporções e um teste que tenha lado", {
  comparar <- function(...) comparar_proporcoes(lebistes, resposta = presenca_parasito,
                                                grupos = sexo, alternativa = "maior", ...)
  expect_error(comparar(), "duas proporções")
  expect_error(comparar(evento = 1, teste = "monte_carlo"), "sempre bilateral")
  expect_error(comparar_proporcoes(lebistes, resposta = presenca_parasito, grupos = sexo,
                                   rotulo_evento = "x"), "escreva também evento")
  expect_error(comparar_proporcoes(lebistes, grupos = sexo), "resposta =")
})
