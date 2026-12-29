# Fraude na venda de espadarte por local (Dufflocq et al., 2022, Tabela 1):
# a tabela já contada, uma linha por combinação de local e situação.
espadarte <- data.frame(
  local    = factor(rep(c("Mercado de peixe", "Feira livre", "Supermercado"), each = 2),
                    levels = c("Mercado de peixe", "Feira livre", "Supermercado")),
  situacao = factor(rep(c("fraude", "correta"), times = 3), levels = c("fraude", "correta")),
  amostras = c(3, 19, 1, 19, 0, 5)
)

# A mesma tabela como dados brutos: uma linha por amostra.
espadarte_bruta <- espadarte[rep(seq_len(nrow(espadarte)), espadarte$amostras), c("local", "situacao")]

comparar_espadarte <- function(...) {
  comparar_proporcoes(espadarte, resposta = situacao, grupos = local, frequencia = amostras, ...)
}

test_that("a tabela, o qui-quadrado e o exato são os do R", {
  resultado  <- comparar_espadarte(teste = "exato", evento = "fraude")
  tabela     <- xtabs(amostras ~ local + situacao, data = espadarte)
  pearson    <- suppressWarnings(chisq.test(tabela, correct = FALSE))

  expect_s3_class(resultado, "clara_proporcoes")
  expect_equal(unclass(resultado$tabela), unclass(tabela), ignore_attr = TRUE)
  expect_equal(resultado$teste$estatistica, unname(pearson$statistic))
  expect_equal(resultado$teste$gl, unname(pearson$parameter))
  expect_equal(resultado$teste$p, fisher.test(tabela)$p.value)
  expect_equal(resultado$teste$teste, "Exato de Fisher-Freeman-Halton")
  expect_equal(resultado$celulas$esperadas[resultado$celulas$situacao == "fraude"],
               unname(pearson$expected[, "fraude"]))
  expect_equal(resultado$amostra$n, 47)

  qui <- comparar_espadarte(teste = "qui_quadrado")
  expect_equal(qui$teste$p, pearson$p.value)

  # Na tabela 2 × 2, o nome é o do teste de Fisher.
  dois <- comparar_proporcoes(subset(espadarte, local != "Supermercado"),
                              resposta = situacao, grupos = local, frequencia = amostras,
                              teste = "exato")
  expect_equal(dois$teste$teste, "Exato de Fisher")
})

test_that("dados brutos e tabela contada dão o mesmo resultado", {
  contada <- comparar_espadarte(teste = "exato")
  bruta   <- comparar_proporcoes(espadarte_bruta, resposta = situacao, grupos = local,
                                 teste = "exato")
  expect_equal(bruta$proporcoes, contada$proporcoes)
  expect_equal(bruta$teste, contada$teste)
  expect_equal(bruta$amostra$n, contada$amostra$n)
  expect_equal(bruta$amostra$usadas, 47)
})

test_that("as proporções têm o intervalo exato do binom.test()", {
  resultado <- comparar_espadarte(teste = "exato")
  fraude    <- resultado$proporcoes[resultado$proporcoes$situacao == "fraude", ]
  for (i in seq_len(nrow(fraude))) {
    referencia <- binom.test(fraude$n[i], fraude$total[i])$conf.int
    expect_equal(c(fraude$ic_inf[i], fraude$ic_sup[i]), as.numeric(referencia))
  }
  geral <- resultado$geral[resultado$geral$situacao == "fraude", ]
  expect_equal(c(geral$ic_inf, geral$ic_sup), as.numeric(binom.test(4, 47)$conf.int))
  # Com zero no grupo, o intervalo começa em zero.
  expect_equal(fraude$ic_inf[fraude$local == "Supermercado"], 0)
})

test_that("a regra de Cochran e o alerta acompanham o teste escolhido", {
  qui <- comparar_espadarte(teste = "qui_quadrado")
  expect_equal(qui$pressupostos$abaixo_de_5, 4 / 6)
  expect_match(qui$pressupostos$leitura, "não é confiável")
  expect_match(escrever_resultados(qui)$alerta, "teste exato")

  exato  <- comparar_espadarte(teste = "exato", evento = "fraude")
  textos <- escrever_resultados(exato)
  expect_match(textos$teste, "\\*p\\* exato = 0,754")
  expect_match(textos$pressupostos, "por isso o p veio do teste exato")
  expect_match(textos$alerta, "só 4 observações na categoria mais rara")
  expect_match(textos$proporcoes, "13,6% \\(3 de 22; IC 95%: 2,9% a 34,9%\\) em Mercado de peixe")
})

test_that("o Monte Carlo repete o p e devolve a semente do aluno", {
  set.seed(1)
  antes  <- runif(1)
  set.seed(1)
  um     <- comparar_espadarte(teste = "monte_carlo")
  depois <- runif(1)
  dois   <- comparar_espadarte(teste = "monte_carlo")
  expect_equal(um$teste$p, dois$teste$p)
  expect_equal(antes, depois)
  expect_match(um$teste$p_por, "Monte Carlo")
})

test_that("a receita copiada dá o mesmo resultado, sem a ClaRa", {
  saida <- capture.output(
    resultado <- comparar_espadarte(teste = "exato", mostrar_codigo = TRUE)
  )
  copiado <- rodar_receita_copiada(receita_mostrada(saida), list(espadarte = espadarte))
  expect_equal(copiado$teste, resultado$teste)
  expect_equal(copiado$proporcoes, resultado$proporcoes)
  expect_equal(copiado$celulas, resultado$celulas)

  saida <- capture.output(
    bruta <- comparar_proporcoes(espadarte_bruta, resposta = situacao, grupos = local,
                                 teste = "qui_quadrado", mostrar_codigo = TRUE)
  )
  copiado <- rodar_receita_copiada(receita_mostrada(saida),
                                   list(espadarte_bruta = espadarte_bruta))
  expect_equal(copiado$teste, bruta$teste)
})

test_that("as funções para qualquer análise servem às proporções", {
  resultado <- comparar_espadarte(teste = "exato", evento = "fraude",
                                  rotulo_grupos = "Local de venda")
  tabela    <- xtabs(amostras ~ local + situacao, data = espadarte)

  efeito <- medir_efeito(resultado)
  expect_equal(efeito$valor, sqrt(unname(suppressWarnings(chisq.test(tabela))$statistic) / 47))
  expect_equal(efeito$leitura, "pequeno")

  textos <- escrever_resultados(resultado)
  expect_s3_class(textos, "clara_textos")
  expect_true(all(nzchar(unlist(textos[c("amostra", "teste", "proporcoes", "efeito",
                                          "residuos", "pressupostos", "alerta", "sintese",
                                          "nota_teste", "nota_tabela", "legenda_figura")]))))

  expect_s3_class(exibir_teste(resultado, nota = textos$nota_teste), "flextable")
  resumo <- exibir_resumo(resultado, nota = textos$nota_tabela)$body$dataset
  expect_equal(resumo$`Local de venda`, c("Mercado de peixe", "Feira livre", "Supermercado", "Total"))
  expect_equal(resumo$fraude[1], "3 (13,6%)")
  expect_equal(resumo$Total[4], "47")
  expect_equal(resumo$`IC 95% (fraude)`[3], "0,0 a 52,2%")

  expect_error(grafico_residuos(resultado), "tabela de contingência")
  expect_error(grafico_qq(resultado), "tabela de contingência")
})

test_that("o gráfico mostra o evento ou todas as categorias", {
  resultado <- comparar_espadarte(teste = "exato", evento = "fraude")
  grafico   <- grafico_proporcoes(resultado)
  expect_s3_class(grafico, "ggplot")
  expect_equal(nrow(grafico$data), 3)

  todas <- grafico_proporcoes(comparar_espadarte(teste = "exato"))
  expect_equal(nrow(todas$data), 6)

  # O evento do gráfico vale só para ele.
  correta <- grafico_proporcoes(resultado, evento = "correta")
  expect_true(all(correta$data$situacao == "correta"))

  expect_error(grafico_proporcoes(resultado, evento = "Fraude"), "uma das categorias")
  expect_error(grafico_proporcoes(comparar_medias(PlantGrowth, weight, group)),
               "comparar_proporcoes")
})

test_that("as conferências explicam o que fazer", {
  expect_error(comparar_espadarte(evento = "Fraude"), "\"correta\", \"fraude\"")
  expect_error(comparar_proporcoes(espadarte, situacao, lugar), "Coluna não encontrada")
  expect_error(comparar_proporcoes(espadarte, situacao, local, frequencia = local),
               "colunas diferentes")
  ruim <- transform(espadarte, amostras = amostras + 0.5)
  expect_error(comparar_proporcoes(ruim, situacao, local, frequencia = amostras), "inteiros")
  uma <- subset(espadarte, situacao == "fraude")
  expect_error(comparar_proporcoes(uma, situacao, local, frequencia = amostras),
               "duas categorias")
  expect_error(comparar_espadarte(teste = "fisher"), "teste aceita só")
})

test_that("as colunas aceitam aspas e o console resume a análise", {
  com_aspas <- comparar_proporcoes(espadarte, "situacao", "local", frequencia = "amostras",
                                   teste = "exato")
  expect_equal(com_aspas$teste, comparar_espadarte(teste = "exato")$teste)
  saida <- capture.output(print(comparar_espadarte(teste = "exato", evento = "fraude")))
  expect_true(any(grepl("Exato de Fisher-Freeman-Halton", saida)))
  expect_true(any(grepl("Partes do resultado", saida)))
})

test_that("as notas das tabelas não trazem Markdown, que a flextable não lê", {
  reta <- relacionar_variaveis(mtcars, resposta = mpg, preditor = wt)
  curva <- prever_ocorrencia(mtcars, resposta = am, preditor = wt, evento = 1)
  tabela <- data.frame(local = rep(c("a", "b"), each = 20),
                       situacao = rep(c("sim", "nao", "sim", "nao"), c(8, 12, 14, 6)))
  proporcoes <- comparar_proporcoes(tabela, resposta = situacao, grupos = local, teste = "qui_quadrado")
  for (resultado in list(reta, curva, proporcoes)) {
    textos <- unclass(escrever_resultados(resultado))
    notas <- unlist(textos[startsWith(names(textos), "nota_")])
    expect_gt(length(notas), 0)
    expect_false(any(grepl("*", notas, fixed = TRUE)))
  }
})

test_that("a figura tem uma cor para cada categoria da resposta, mesmo com mais de oito", {
  base <- expand.grid(especie = factor(LETTERS[1:10]), pais = factor(c("a", "b", "c")), vez = 1:4)
  figura <- comparar_proporcoes(base, especie, pais, teste = "qui_quadrado") |>
    grafico_proporcoes()
  cores <- unique(ggplot2::layer_data(figura, 2)$colour)
  expect_length(cores, 10)
})
