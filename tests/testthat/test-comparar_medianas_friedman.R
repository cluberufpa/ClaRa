# Friedman em comparar_medianas(), contra as contas do R comum.

empilhar <- function(sentido) {
  tidyr::pivot_longer(tilapia_sensorial, cols = dplyr::starts_with(sentido),
                      names_to = "file", values_to = "nota")
}
aromas <- empilhar("aroma")

test_that("X², p e W batem com friedman.test()", {
  r <- aromas |> comparar_medianas(resposta = nota, grupos = file, individuo = id_avaliador)
  comum <- friedman.test(as.matrix(tilapia_sensorial[c("aroma_controle", "aroma_lippia", "aroma_ocimum")]))
  expect_equal(r$nomes$analise, "friedman")
  expect_equal(unname(r$teste$x2), unname(comum$statistic))
  expect_equal(unname(r$teste$x2), 18, tolerance = 0.001)
  expect_equal(r$teste$p, comum$p.value)
  expect_equal(medir_efeito(r)$valor, unname(r$teste$x2) / (122 * 2))

  sabores <- empilhar("sabor") |>
    comparar_medianas(resposta = nota, grupos = file, individuo = id_avaliador)
  expect_equal(sabores$teste$p, 0.194, tolerance = 0.005)
  expect_equal(unique(sabores$resumo$letra), "a")
})

test_that("sem empates, os pares usam o erro padrão clássico, k(k + 1) / 6n", {
  notas <- data.frame(
    tanque = rep(1:8, 3),
    racao  = rep(c("A", "B", "C"), each = 8),
    ganho  = c(1, 2, 3, 4, 5, 6, 7, 8, 2.5, 3.5, 2.6, 5.5, 6.5, 7.5, 8.5, 9.5,
               3.1, 4.1, 5.1, 6.1, 7.1, 6.6, 9.1, 10.1)
  )
  r  <- notas |> comparar_medianas(resposta = ganho, grupos = racao, individuo = tanque,
                                   ajuste_p = "bonferroni")
  ep <- sqrt(3 * 4 / (6 * 8))
  expect_equal(r$pares$z, r$pares$diferenca_postos / ep)
  expect_equal(r$pares$p_ajustado, pmin(1, 3 * 2 * pnorm(-abs(r$pares$z))))
  expect_match(r$pressupostos$leitura[1], "poucos")
  expect_match(escrever_resultados(r)$nota_tabela, "Bonferroni")
})

test_that("incompleto sai inteiro, e os erros dizem o que fazer", {
  falta <- aromas
  falta$nota[1] <- NA
  r <- falta |> comparar_medianas(resposta = nota, grupos = file, individuo = id_avaliador)
  expect_equal(r$amostra$individuos, 121)
  expect_match(escrever_resultados(r)$amostra, "saiu da análise por não ter todas")

  iguais <- aromas
  iguais$nota <- as.numeric(factor(iguais$id_avaliador))
  expect_error(comparar_medianas(iguais, resposta = nota, grupos = file, individuo = id_avaliador),
               "não há o que ordenar")
  expect_error(comparar_medianas(rbind(aromas, aromas[1, ]), resposta = nota, grupos = file,
                                 individuo = id_avaliador), "Resuma antes")
  expect_error(comparar_medianas(subset(aromas, file != "aroma_lippia"), resposta = nota,
                                 grupos = file, individuo = id_avaliador), "Wilcoxon pareado")
})

test_that("tabelas, figuras, textos e console funcionam", {
  r <- aromas |> comparar_medianas(resposta = nota, grupos = file, individuo = id_avaliador,
                                   rotulo_resposta = "Nota do aroma", rotulo_grupos = "Filé")
  expect_output(print(r), "Friedman")
  expect_s3_class(exibir_teste(r), "flextable")
  expect_true(is.element("Posto médio", exibir_resumo(r)$col_keys))
  expect_no_error(ggplot2::ggplot_build(grafico_medianas(r)))
  expect_no_error(ggplot2::ggplot_build(grafico_medianas(r, mostrar_pontos = FALSE)))
  expect_no_error(ggplot2::ggplot_build(grafico_boxplot(r)))
  expect_error(grafico_qq(r), "Friedman")
  expect_error(grafico_pares(r), "Dunn")
  expect_match(escrever_resultados(r)$teste, "χ²(2) = 18,00", fixed = TRUE)
})
