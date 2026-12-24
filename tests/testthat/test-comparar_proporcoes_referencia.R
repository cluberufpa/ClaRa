# Razão sexual: uma contagem por sexo.
sexos <- data.frame(sexo = c("Fêmea", "Macho"), peixes = c(68, 42))
sexos_bruta <- data.frame(sexo = rep(sexos$sexo, sexos$peixes))

test_that("uma proporção é o binom.test() do R, nas três hipóteses", {
  for (i in names(alternativas_r)) {
    resultado  <- comparar_proporcoes(sexos, resposta = sexo, frequencia = peixes,
                                      referencia = 0.4, evento = "Fêmea", teste = "exato",
                                      alternativa = i)
    referencia <- binom.test(68, 110, p = 0.4, alternative = alternativas_r[[i]])
    expect_equal(resultado$teste$p, referencia$p.value)
    expect_equal(c(resultado$teste$ic_inf, resultado$teste$ic_sup),
                 as.numeric(referencia$conf.int))
  }
  expect_s3_class(resultado, "clara_proporcoes")
  # O intervalo de $proporcoes é sempre dos dois lados.
  expect_equal(c(resultado$proporcoes$ic_inf[1], resultado$proporcoes$ic_sup[1]),
               as.numeric(binom.test(68, 110)$conf.int))
})

test_that("sem escrever o teste, uma proporção usa o exato e recusa os outros", {
  resultado <- comparar_proporcoes(sexos_bruta, resposta = sexo, referencia = 0.5, evento = "Fêmea")
  expect_equal(resultado$nomes$teste, "exato")
  expect_equal(resultado$teste$p, binom.test(68, 110)$p.value)
  expect_error(comparar_proporcoes(sexos_bruta, resposta = sexo, referencia = 0.5,
                                   evento = "Fêmea", teste = "qui_quadrado"), "binomial exato")
})

test_that("zero ocorrências do evento também é um resultado", {
  parasitos <- data.frame(situacao = factor(rep("sadio", 20), levels = c("sadio", "infectado")))
  resultado <- comparar_proporcoes(parasitos, resposta = situacao, referencia = 0.1,
                                   evento = "infectado")
  expect_equal(resultado$teste$n, 0)
  expect_equal(resultado$teste$p, binom.test(0, 20, p = 0.1)$p.value)
  expect_match(escrever_resultados(resultado)$proporcoes, "0,0% \\(0 de 20")
})

test_that("a aderência é o chisq.test() do R, e a razão vira proporção", {
  observadas <- c(liso = 90, rugoso = 32, anao = 28, albino = 10)
  base <- data.frame(tipo = names(observadas), n_peixes = observadas)
  resultado  <- comparar_proporcoes(base, resposta = tipo, frequencia = n_peixes,
                                    referencia = c(liso = 9, rugoso = 3, anao = 3, albino = 1),
                                    teste = "qui_quadrado")
  referencia <- chisq.test(observadas, p = c(9, 3, 3, 1) / 16)
  expect_equal(resultado$teste$p, referencia$p.value)
  expect_equal(resultado$teste$estatistica, unname(referencia$statistic))
  expect_equal(resultado$teste$gl, 3)
  expect_equal(resultado$celulas$residuo_ajustado, unname(referencia$stdres))
  expect_equal(as.character(resultado$proporcoes$tipo), names(observadas))

  w <- medir_efeito(resultado)
  expect_equal(w$valor, sqrt(unname(referencia$statistic) / 160))
  expect_match(escrever_resultados(resultado)$amostra, "56,25% de liso")

  # Com duas categorias, o exato é o binomial, e a frase traz a razão.
  dois <- comparar_proporcoes(sexos, resposta = sexo, frequencia = peixes,
                              referencia = c("Macho" = 1, "Fêmea" = 1), teste = "exato")
  expect_equal(dois$teste$p, binom.test(42, 110)$p.value)
  expect_match(escrever_resultados(dois)$proporcoes, "razão Macho:Fêmea foi de 0,62:1")
})

test_that("uma categoria esperada sem observações entra com zero, e o Monte Carlo confere", {
  base <- data.frame(tipo = rep(c("a", "b", "c"), c(12, 3, 1)))
  referencia <- c(a = 9, b = 3, c = 3, d = 1)
  resultado  <- comparar_proporcoes(base, resposta = tipo, referencia = referencia,
                                    teste = "monte_carlo")
  expect_equal(resultado$proporcoes$n, c(12, 3, 1, 0))
  set.seed(1)
  do_r <- chisq.test(c(12, 3, 1, 0), p = referencia / 16, simulate.p.value = TRUE, B = 20000)
  expect_equal(resultado$teste$p, do_r$p.value, tolerance = 0.05)

  qui <- comparar_proporcoes(base, resposta = tipo, referencia = referencia, teste = "qui_quadrado")
  expect_match(escrever_resultados(qui)$alerta, "monte_carlo")
})

test_that("as funções para qualquer análise servem às duas comparações", {
  uma <- comparar_proporcoes(sexos, resposta = sexo, frequencia = peixes, referencia = 0.5,
                             evento = "Fêmea", rotulo_resposta = "Sexo")
  ade <- comparar_proporcoes(sexos, resposta = sexo, frequencia = peixes,
                             referencia = c("Fêmea" = 1, "Macho" = 1), rotulo_resposta = "Sexo")
  expect_equal(medir_efeito(uma)$valor, 2 * asin(sqrt(68 / 110)) - 2 * asin(sqrt(0.5)))
  for (resultado in list(uma, ade)) {
    textos <- escrever_resultados(resultado)
    expect_false(any(grepl("<<|NA", unlist(textos))))
    expect_false(grepl("*", textos$nota_teste, fixed = TRUE))
    expect_s3_class(exibir_teste(resultado, nota = textos$nota_teste), "flextable")
    resumo <- exibir_resumo(resultado, nota = textos$nota_tabela)$body$dataset
    expect_equal(resumo$Sexo, c("Fêmea", "Macho"))
    expect_s3_class(grafico_proporcoes(resultado), "ggplot")
    expect_error(grafico_qq(resultado), "referência")
    expect_output(print(resultado), "evidência")
  }
  expect_error(grafico_proporcoes(uma, evento = "Macho"), "entre grupos")
})

test_that("a receita copiada dá o mesmo resultado, sem a ClaRa", {
  chamar <- list(
    function() comparar_proporcoes(sexos, resposta = sexo, frequencia = peixes, referencia = 0.5,
                                   evento = "Fêmea", mostrar_codigo = TRUE),
    function() comparar_proporcoes(sexos, resposta = sexo, frequencia = peixes,
                                   referencia = c("Fêmea" = 1, "Macho" = 1),
                                   teste = "monte_carlo", mostrar_codigo = TRUE)
  )
  for (f in chamar) {
    saida   <- capture.output(resultado <- f())
    copiado <- rodar_receita_copiada(receita_mostrada(saida), list(sexos = sexos))
    expect_equal(copiado$teste, resultado$teste)
    expect_equal(copiado$proporcoes, resultado$proporcoes)
  }
})

test_that("as mensagens dizem o que falta", {
  comparar <- function(...) comparar_proporcoes(sexos, resposta = sexo, frequencia = peixes, ...)
  expect_error(comparar(), "Diga com o que comparar")
  expect_error(comparar(referencia = 0.5), "evento = uma destas")
  expect_error(comparar(referencia = 50, evento = "Fêmea"), "entre 0 e 1")
  expect_error(comparar(referencia = c(1, 1)), "Dê nome")
  expect_error(comparar(referencia = c("Fêmea" = 1, "macho" = 1)), "Falta em referencia")
  expect_error(comparar(referencia = c("Fêmea" = 1, "Macho" = 0)), "maiores que zero")
  expect_error(comparar(referencia = c("Fêmea" = 1, "Macho" = 1), evento = "Fêmea"), "tire evento")
  expect_error(comparar(referencia = c("Fêmea" = 1, "Macho" = 1), alternativa = "maior"), "unilateral")
  expect_error(comparar(referencia = c("Fêmea" = 1, "Macho" = 1, "Juvenil" = 1), teste = "exato"),
               "monte_carlo")
  expect_error(comparar_proporcoes(sexos_bruta, sexo, sexo, referencia = 0.5), "não as duas")
  expect_error(comparar_proporcoes(data.frame(a = c("x", "y"), b = c("u", "v")), a, b,
                                   alternativa = "maior"), "unilateral")
})
