# McNemar: dois exames nos mesmos peixes.
garoupas <- carregar_dados("garoupa_pcr_histologia")
replica1 <- subset(garoupas, replica == "1")
replica2 <- subset(garoupas, replica == "2")

test_that("o qui-quadrado é o mcnemar.test() sem correção", {
  resultado <- comparar_proporcoes(replica1, antes = histologia, depois = pcr, evento = "positivo")
  do_r <- mcnemar.test(table(replica1$histologia, replica1$pcr), correct = FALSE)
  expect_equal(resultado$teste$p, do_r$p.value)
  expect_equal(resultado$teste$estatistica, unname(do_r$statistic))
  expect_equal(resultado$amostra$ganharam, 50)
  expect_equal(resultado$amostra$perderam, 2)
  expect_equal(resultado$diferenca$diferenca, 48 / 74)
  expect_equal(resultado$proporcoes$n, c(20, 68))
  expect_equal(c(resultado$proporcoes$ic_inf[1], resultado$proporcoes$ic_sup[1]),
               as.numeric(binom.test(20, 74)$conf.int))
})

test_that("o exato é o binomial nos discordantes, e a unilateral segue o sentido", {
  for (i in names(alternativas_r)) {
    exato <- comparar_proporcoes(replica2, antes = histologia, depois = pcr, evento = "positivo",
                                 teste = "exato", alternativa = i)
    expect_equal(exato$teste$p, binom.test(28, 31, alternative = alternativas_r[[i]])$p.value)
  }
  bilateral <- comparar_proporcoes(replica2, antes = histologia, depois = pcr, evento = "positivo")
  maior <- comparar_proporcoes(replica2, antes = histologia, depois = pcr, evento = "positivo",
                               alternativa = "maior")
  menor <- comparar_proporcoes(replica2, antes = histologia, depois = pcr, evento = "positivo",
                               alternativa = "menor")
  expect_equal(maior$teste$p, bilateral$teste$p / 2)
  expect_equal(menor$teste$p, 1 - bilateral$teste$p / 2)

  # Trocar o evento troca o sinal, não o p.
  negativo <- comparar_proporcoes(replica2, antes = histologia, depois = pcr, evento = "negativo")
  expect_equal(negativo$teste$p, bilateral$teste$p)
  expect_equal(negativo$diferenca$diferenca, -bilateral$diferenca$diferenca)
  expect_equal(negativo$diferenca$ic_inf, -bilateral$diferenca$ic_sup)
})

test_that("a tabela contada e as linhas dão o mesmo resultado", {
  contada <- as.data.frame(table(histologia = replica1$histologia, pcr = replica1$pcr),
                           responseName = "peixes")
  das_linhas <- comparar_proporcoes(replica1, antes = histologia, depois = pcr, evento = "positivo")
  da_tabela  <- comparar_proporcoes(contada, antes = histologia, depois = pcr, frequencia = peixes,
                                    evento = "positivo")
  expect_equal(da_tabela$teste, das_linhas$teste)
  expect_equal(da_tabela$diferenca, das_linhas$diferenca)
})

test_that("0 e 1 servem, e uma medida pode ter uma categoria só", {
  base <- data.frame(antes = rep(0, 12), depois = rep(c(0, 1), c(4, 8)))
  resultado <- comparar_proporcoes(base, antes = antes, depois = depois, evento = 1,
                                   rotulo_evento = "peixes infectados", teste = "exato")
  expect_equal(resultado$teste$p, binom.test(8, 8)$p.value)
  expect_match(escrever_resultados(resultado)$proporcoes, "peixes infectados foi de 0,0% em antes")
})

test_that("as funções para qualquer análise servem aos pares", {
  resultado <- comparar_proporcoes(replica1, antes = histologia, depois = pcr, evento = "positivo",
                                   rotulo_antes = "Histologia", rotulo_depois = "PCR",
                                   rotulo_evento = "peixes positivos")
  efeito <- medir_efeito(resultado)
  expect_equal(efeito$valor, 50 / 52 - 0.5)
  expect_equal(abs(efeito$valor),
               effectsize::cohens_g(table(replica1$histologia, replica1$pcr))$Cohens_g)
  textos <- escrever_resultados(resultado)
  expect_false(any(grepl("<<|\\bNA\\b", unlist(textos))))
  expect_false(grepl("*", textos$nota_teste, fixed = TRUE))
  expect_match(textos$teste, "peixes positivos difere entre Histologia e PCR")
  expect_match(textos$proporcoes, "PCR menos Histologia, foi de 64,9 pontos percentuais")
  resumo <- exibir_resumo(resultado, nota = textos$nota_tabela)$body$dataset
  expect_equal(resumo$`PCR: positivo`, c("50 (67,6%)", "18 (24,3%)", "68 (91,9%)"))
  expect_s3_class(exibir_teste(resultado, nota = textos$nota_teste), "flextable")
  expect_s3_class(grafico_proporcoes(resultado), "ggplot")
  expect_no_error(ggplot2::ggplot_build(grafico_proporcoes(resultado, mostrar_geral = FALSE)))
  expect_error(grafico_proporcoes(resultado, evento = "negativo"), "nos pares")
  expect_error(grafico_qq(resultado), "discordantes")
  expect_output(print(resultado), "Bonett-Price")
})

test_that("poucos discordantes no qui-quadrado viram alerta", {
  base <- data.frame(a = rep(c("s", "n", "n"), c(10, 6, 10)), d = rep(c("s", "s", "n"), c(10, 6, 10)))
  resultado <- comparar_proporcoes(base, antes = a, depois = d, evento = "s")
  expect_match(escrever_resultados(resultado)$alerta, "exato")
  expect_output(print(resultado), "Poucos pares discordantes")
})

test_that("a receita copiada dos pares dá o mesmo resultado, sem a ClaRa", {
  for (i in c("qui_quadrado", "exato")) {
    saida <- capture.output(
      resultado <- comparar_proporcoes(replica1, antes = histologia, depois = pcr, teste = i,
                                       evento = "positivo", alternativa = "maior",
                                       mostrar_codigo = TRUE)
    )
    copiado <- rodar_receita_copiada(receita_mostrada(saida), list(replica1 = replica1))
    expect_equal(copiado$teste, resultado$teste)
    expect_equal(copiado$diferenca, resultado$diferenca)
  }
})

test_that("as mensagens dos pares dizem o que falta", {
  comparar <- function(...) comparar_proporcoes(garoupas, antes = histologia, depois = pcr, ...)
  expect_error(comparar(), "evento = uma destas")
  expect_error(comparar(evento = "Positivo"), "evento = uma destas")
  expect_error(comparar(evento = "positivo", teste = "monte_carlo"), "Monte Carlo")
  expect_error(comparar(evento = "positivo", referencia = 0.5), "tire referencia =")
  expect_error(comparar(evento = "positivo", grupos = replica), "tire grupos =")
  expect_error(comparar_proporcoes(garoupas, antes = histologia, evento = "positivo"), "depois =")
  expect_error(comparar_proporcoes(garoupas, antes = histologia, depois = replica,
                                   evento = "positivo"), "mesmas duas categorias")
  expect_error(comparar_proporcoes(data.frame(a = c("s", "n"), d = c("s", "n")), antes = a,
                                   depois = d, evento = "s"), "Nenhum par mudou")
  expect_error(comparar_proporcoes(garoupas, resposta = pcr, grupos = replica,
                                   rotulo_antes = "x"), "McNemar")
})
