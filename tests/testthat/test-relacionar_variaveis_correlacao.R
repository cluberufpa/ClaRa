# relacionar_variaveis(correlacao = ): a correlação de Pearson e a de
# Spearman, com os conjuntos da ClaRa; os números se conferem com cor.test().

solhas <- as.data.frame(carregar_dados("solha_baltico_2008_t4"))

pearson <- solhas |>
  relacionar_variaveis(variavel_x = profundidade_m, variavel_y = temperatura_fundo_c,
                       correlacao = "pearson",
                       rotulo_x = "Profundidade (m)", rotulo_y = "Temperatura (°C)")
spearman <- solhas |>
  relacionar_variaveis(variavel_x = oxigenio_dissolvido_mg_l, variavel_y = cpue_g,
                       correlacao = "spearman",
                       rotulo_x = "Oxigênio (mg/L)", rotulo_y = "CPUE (g)")

# Uma linha por recife: o mapa repete o recife em cada combinação do estudo.
recifes <- carregar_dados("recifes_ostras_heatmap") |>
  dplyr::distinct(id_recife, area_2d, rugosidade)

test_that("o Pearson dá os números do cor.test()", {
  r <- cor.test(solhas$profundidade_m, solhas$temperatura_fundo_c)
  expect_equal(pearson$teste$coeficiente, unname(r$estimate))
  expect_equal(c(pearson$teste$ic_inf, pearson$teste$ic_sup), as.numeric(r$conf.int))
  expect_equal(pearson$teste$t, unname(r$statistic))
  expect_equal(pearson$teste$gl, unname(r$parameter))
  expect_equal(pearson$teste$p, r$p.value)
  expect_equal(pearson$nomes$analise, "correlacao_pearson")
  expect_equal(pearson$pressupostos$p[1], shapiro.test(solhas$profundidade_m)$p.value)
})

test_that("o Spearman dá os números do cor.test() e o intervalo de Bonett-Wright", {
  s <- suppressWarnings(cor.test(solhas$oxigenio_dissolvido_mg_l, solhas$cpue_g,
                                 method = "spearman", exact = FALSE))
  rho <- unname(s$estimate)
  expect_equal(spearman$teste$coeficiente, rho)
  expect_equal(spearman$teste$s, unname(s$statistic))
  expect_equal(spearman$teste$p, s$p.value)
  expect_equal(spearman$teste$p_por, "aproximação t")
  ep <- sqrt((1 + rho^2 / 2) / (179 - 3))
  expect_equal(spearman$teste$ic_inf, tanh(atanh(rho) - qnorm(0.975) * ep))
  expect_equal(spearman$teste$ic_sup, tanh(atanh(rho) + qnorm(0.975) * ep))
  # O ρ é o r calculado nos postos.
  expect_equal(rho, cor(rank(solhas$oxigenio_dissolvido_mg_l), rank(solhas$cpue_g)))
})

test_that("os recifes, um por linha, também conferem com o R", {
  expect_false(anyDuplicated(recifes$id_recife) > 0)
  resultado <- recifes |>
    relacionar_variaveis(variavel_x = area_2d, variavel_y = rugosidade, correlacao = "spearman")
  empates <- anyDuplicated(recifes$area_2d) > 0 || anyDuplicated(recifes$rugosidade) > 0
  s <- cor.test(recifes$area_2d, recifes$rugosidade, method = "spearman", exact = !empates)
  expect_equal(resultado$teste$p, s$p.value)
  expect_equal(resultado$amostra$usadas, nrow(recifes))
  expect_lt(resultado$teste$coeficiente, 0)
})

test_that("sem empates e com poucas observações, o p do Spearman é exato", {
  poucos <- data.frame(a = c(1.2, 3.4, 2.2, 5.1, 4.8, 6.3, 7.7), b = c(2, 1, 4, 3, 6, 5, 7))
  resultado <- poucos |>
    relacionar_variaveis(variavel_x = a, variavel_y = b, correlacao = "spearman")
  expect_equal(resultado$teste$p_por, "exato")
  expect_equal(resultado$teste$p, cor.test(poucos$a, poucos$b, method = "spearman", exact = TRUE)$p.value)
  expect_match(escrever_resultados(resultado)$nota_tabela, "p exato")
  expect_match(escrever_resultados(resultado)$alerta, "Com só 7")
})

test_that("a hipótese unilateral muda o p, não o intervalo nem o coeficiente", {
  menor <- solhas |>
    relacionar_variaveis(variavel_x = profundidade_m, variavel_y = temperatura_fundo_c,
                         correlacao = "pearson", alternativa = "menor")
  expect_equal(menor$teste$p, pearson$teste$p / 2)
  expect_equal(menor$teste$ic_sup, pearson$teste$ic_sup)
  expect_match(escrever_resultados(menor)$teste, "teste unilateral", fixed = TRUE)
  expect_false(any(grepl("unilateral", exibir_teste(menor)$col_keys)))
  maior <- solhas |>
    relacionar_variaveis(variavel_x = profundidade_m, variavel_y = temperatura_fundo_c,
                         correlacao = "pearson", alternativa = "maior")
  expect_match(escrever_resultados(maior)$teste, "Não houve evidência de correlação positiva")
})

test_that("trocar as variáveis de lugar não muda o coeficiente nem o p", {
  trocada <- solhas |>
    relacionar_variaveis(variavel_x = cpue_g, variavel_y = oxigenio_dissolvido_mg_l,
                         correlacao = "spearman")
  expect_equal(trocada$teste$coeficiente, spearman$teste$coeficiente)
  expect_equal(trocada$teste$p, spearman$teste$p)
})

test_that("a confiança pedida muda o intervalo e o texto", {
  noventa <- solhas |>
    relacionar_variaveis(variavel_x = profundidade_m, variavel_y = temperatura_fundo_c,
                         correlacao = "pearson", confianca = 0.90)
  r <- cor.test(solhas$profundidade_m, solhas$temperatura_fundo_c, conf.level = 0.90)
  expect_equal(c(noventa$teste$ic_inf, noventa$teste$ic_sup), as.numeric(r$conf.int))
  expect_match(escrever_resultados(noventa)$teste, "IC 90%", fixed = TRUE)
  expect_true("IC 90%" %in% exibir_teste(noventa)$col_keys)
})

test_that("as linhas sem uma das medidas ficam fora e são contadas", {
  com_faltas <- solhas
  com_faltas$cpue_g[c(3, 10)] <- NA
  resultado <- com_faltas |>
    relacionar_variaveis(variavel_x = oxigenio_dissolvido_mg_l, variavel_y = cpue_g,
                         correlacao = "spearman")
  expect_equal(resultado$amostra$excluidas, 2)
  expect_false(any(resultado$dados$linha_da_base %in% c(3, 10)))
  expect_match(escrever_resultados(resultado)$amostra, "2 foram excluídas")
})

test_that("o efeito, as frases e as tabelas servem às duas correlações", {
  efeito <- medir_efeito(pearson)
  expect_equal(efeito$medida, c("r de Pearson", "r²"))
  expect_equal(efeito$valor[2], pearson$teste$coeficiente^2)
  expect_equal(c(efeito$ic_inf[2], efeito$ic_sup[2]),
               sort(c(pearson$teste$ic_inf^2, pearson$teste$ic_sup^2)))
  expect_equal(medir_efeito(spearman)$leitura, "grande")

  textos <- escrever_resultados(spearman)
  expect_match(textos$teste, "Houve correlação positiva entre Oxigênio (mg/L) e CPUE (g)", fixed = TRUE)
  expect_match(textos$teste, "ρ de Spearman = 0,69", fixed = TRUE)
  expect_match(textos$sintese, "não demonstra que uma cause a outra")
  expect_match(escrever_resultados(pearson)$teste, "t*(177) = -11,64", fixed = TRUE)
  expect_false(any(grepl("<<", c(unlist(textos), unlist(escrever_resultados(pearson))), fixed = TRUE)))

  expect_equal(exibir_teste(pearson)$col_keys, c("Variáveis", "n", "r", "IC 95%", "t", "GL", "p"))
  expect_equal(exibir_teste(spearman)$col_keys, c("Variáveis", "n", "ρ", "IC 95%", "p"))
  expect_equal(nrow(exibir_resumo(spearman)$body$dataset), 2)
  # As duas variáveis em duas linhas: numa só, a tabela não cabe na página.
  expect_match(exibir_teste(pearson)$body$dataset[[1]], "Profundidade (m)\ne Temperatura (°C)", fixed = TRUE)
  expect_true("Média ± DP" %in% exibir_resumo(pearson)$col_keys)
})

test_that("o intervalo do r² começa em zero quando o do r passa pelo zero", {
  set.seed(4)
  ruido <- data.frame(a = rnorm(20), b = rnorm(20))
  resultado <- relacionar_variaveis(ruido, variavel_x = a, variavel_y = b, correlacao = "pearson")
  expect_gt(resultado$teste$p, 0.05)
  expect_equal(medir_efeito(resultado)$ic_inf[2], 0)
  textos <- escrever_resultados(resultado)
  expect_match(textos$teste, "Não houve evidência de correlação entre a e b")
  expect_match(textos$poder, "poder do teste foi de apenas")
})

test_that("os alertas apontam a curva, o ponto extremo e a correlação perfeita", {
  curva <- data.frame(a = 1:40, b = exp((1:40) / 4))
  expect_match(escrever_resultados(relacionar_variaveis(
    curva, variavel_x = a, variavel_y = b, correlacao = "pearson"))$alerta, "pode ser curva")
  extremo <- data.frame(a = c(1:10, 60), b = c(5, 3, 6, 2, 7, 4, 6, 3, 5, 4, 80))
  expect_match(escrever_resultados(relacionar_variaveis(
    extremo, variavel_x = a, variavel_y = b, correlacao = "pearson"))$alerta, "pontos extremos")
  perfeita <- data.frame(a = c(1, 2, 4, 7, 9), b = 2 * c(1, 2, 4, 7, 9))
  for (metodo in c("pearson", "spearman")) {
    resultado <- suppressWarnings(relacionar_variaveis(
      perfeita, variavel_x = a, variavel_y = b, correlacao = metodo))
    expect_match(escrever_resultados(resultado)$alerta, "calculada a partir da outra")
    expect_false(anyNA(resultado$teste))
  }
})

test_that("a figura e o Q-Q desenham sem avisos, com as partes pedidas", {
  for (resultado in list(pearson, spearman)) {
    figura <- grafico_dispersao(resultado)
    expect_s3_class(figura, "ggplot")
    expect_no_warning(ggplot2::ggplot_build(figura))
  }
  completa <- grafico_dispersao(pearson)
  expect_length(completa$layers, 3)
  expect_equal(completa$labels$x, "Profundidade (m)")
  so_pontos <- grafico_dispersao(pearson, mostrar_tendencia = FALSE, mostrar_coeficiente = FALSE)
  expect_length(so_pontos$layers, 1)
  expect_equal(so_pontos$labels$subtitle, "Pontos: observações.")
  expect_no_warning(ggplot2::ggplot_build(grafico_qq(pearson)))

  # Poucos valores diferentes em x: sem a curva suave, e a explicação acompanha.
  notas <- data.frame(nota = rep(1:5, each = 6), valor = rep(1:5, each = 6) + seq(0, 1, length.out = 30))
  figura <- relacionar_variaveis(notas, variavel_x = nota, variavel_y = valor,
                                 correlacao = "spearman") |> grafico_dispersao()
  expect_length(figura$layers, 2)
  expect_no_match(figura$labels$subtitle, "tendência")
})

test_that("os pontos se colorem por uma coluna, sem mudar o coeficiente", {
  pinguins <- as.data.frame(carregar_dados("pinguins"))
  grupo  <- names(pinguins)[!vapply(pinguins, is.numeric, logical(1))][1]
  medidas <- names(pinguins)[vapply(pinguins, is.numeric, logical(1))][1:2]
  resultado <- relacionar_variaveis(pinguins, variavel_x = !!medidas[1], variavel_y = !!medidas[2],
                                    correlacao = "pearson")
  figura <- grafico_dispersao(resultado, colorir_por = !!grupo, rotulo_cores = "Grupo")
  expect_equal(figura$labels$colour, "Grupo")
  expect_no_warning(ggplot2::ggplot_build(figura))
  expect_error(grafico_dispersao(resultado, colorir_por = nao_existe), "Coluna não encontrada")
})

test_that("o código mostrado roda sozinho e dá o mesmo resultado", {
  for (metodo in c("pearson", "spearman")) {
    saida <- capture.output(resultado <- solhas |>
      relacionar_variaveis(variavel_x = oxigenio_dissolvido_mg_l, variavel_y = cpue_g,
                           correlacao = metodo, mostrar_codigo = TRUE))
    copia <- rodar_receita_copiada(receita_mostrada(saida), list(solhas = solhas))
    expect_equal(copia$teste, resultado$teste)

    saida <- capture.output(figura <- grafico_dispersao(resultado, mostrar_codigo = TRUE))
    copia <- rodar_receita_copiada(receita_mostrada(saida), list(resultado = resultado))
    expect_s3_class(copia, "ggplot")
    expect_equal(length(copia$layers), length(figura$layers))

    for (funcao in list(medir_efeito, escrever_resultados, exibir_teste, exibir_resumo)) {
      saida <- capture.output(funcao(resultado, mostrar_codigo = TRUE))
      expect_no_error(rodar_receita_copiada(receita_mostrada(saida), list(resultado = resultado)))
    }
  }
})

test_that("a figura e o diagnóstico errados são recusados, com a saída certa", {
  expect_error(grafico_reta(pearson), "a figura é grafico_dispersao()", fixed = TRUE)
  expect_error(grafico_residuos(pearson), "não tem resíduos")
  expect_error(grafico_residuos(spearman), "não tem resíduos")
  expect_error(grafico_qq(spearman), "não supõe distribuição normal")
  reta <- relacionar_variaveis(mtcars, resposta = mpg, preditor = wt)
  expect_error(grafico_dispersao(reta), "a figura é grafico_reta()", fixed = TRUE)
})

test_that("as mensagens explicam o que falta", {
  expect_error(relacionar_variaveis(solhas, variavel_x = profundidade_m, variavel_y = cpue_g),
               "Escreva qual correlação usar")
  expect_error(relacionar_variaveis(solhas, variavel_x = profundidade_m, variavel_y = cpue_g,
                                    correlacao = "kendall"), "aceita só")
  expect_error(relacionar_variaveis(solhas, variavel_x = profundidade_m, correlacao = "pearson"),
               "precisa das duas variáveis")
  expect_error(relacionar_variaveis(solhas, resposta = cpue_g, preditor = profundidade_m,
                                    correlacao = "pearson"), "têm o mesmo papel")
  expect_error(relacionar_variaveis(solhas, resposta = cpue_g), "precisa da resposta e do preditor")
  expect_error(relacionar_variaveis(solhas, resposta = cpue_g, preditor = profundidade_m,
                                    alternativa = "maior"), "Só a correlação usa alternativa")
  expect_error(relacionar_variaveis(solhas, variavel_x = nao_ha, variavel_y = cpue_g,
                                    correlacao = "pearson"), "Coluna não encontrada")
  ruins <- data.frame(a = c(1, 1, 1, 1), b = 1:4, c = letters[1:4], d = c(-Inf, 1, 2, 3))
  expect_error(relacionar_variaveis(ruins, variavel_x = a, variavel_y = b, correlacao = "pearson"),
               "um valor só")
  expect_error(relacionar_variaveis(ruins, variavel_x = c, variavel_y = b, correlacao = "pearson"),
               "duas variáveis numéricas")
  expect_error(relacionar_variaveis(ruins, variavel_x = d, variavel_y = b, correlacao = "pearson"),
               "infinito")
  expect_error(relacionar_variaveis(ruins[1:3, ], variavel_x = b, variavel_y = d, correlacao = "pearson"),
               "infinito|pelo menos 4")
  expect_error(relacionar_variaveis(ruins, variavel_x = b, variavel_y = b, correlacao = "pearson"),
               "colunas diferentes")
})

test_that("o console conta o teste numa frase", {
  saida <- capture.output(print(spearman))
  expect_true(any(grepl("Correlação de Spearman: Oxigênio (mg/L) e CPUE (g)", saida, fixed = TRUE)))
  expect_true(any(grepl("há evidência de correlação", saida)))
})
