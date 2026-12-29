# explorar_semelhancas(metodo = "pca"): contra prcomp() e contas feitas à mão.

crabs <- carregar_dados("crabs_morfometria")
pca_crabs <- function(componentes = 3, padronizar = TRUE, dados = crabs, ...) {
  dados |>
    explorar_semelhancas(c(largura_lobo_frontal_mm, largura_posterior_mm, comprimento_carapaca_mm,
                           largura_carapaca_mm, profundidade_corpo_mm),
                         metodo = "pca", padronizar = padronizar, componentes = componentes, ...)
}
medidas <- crabs[5:9]

test_that("a PCA bate com prcomp(), com e sem padronizar", {
  for (padronizar in c(TRUE, FALSE)) {
    r <- pca_crabs(padronizar = padronizar)
    p <- prcomp(medidas, scale. = padronizar)
    expect_equal(r$variancia$autovalor, p$sdev^2)
    expect_equal(r$variancia$proporcao, p$sdev^2 / sum(p$sdev^2))
    for (i in 1:5) {
      cp <- paste0("CP", i)
      carga <- r$cargas[r$cargas$componente == cp, ]
      expect_equal(as.character(carga$variavel), names(medidas))
      expect_equal(abs(carga$coeficiente), unname(abs(p$rotation[, i])))
      expect_equal(carga$correlacao, as.vector(cor(medidas, r$escores[[cp]])))
      expect_equal(sum(carga$contribuicao), 100)
      # O sinal: a variável de maior coeficiente fica positiva.
      expect_gt(carga$coeficiente[which.max(abs(carga$coeficiente))], 0)
      expect_equal(abs(r$escores[[cp]]), unname(abs(p$x[, i])))
    }
  }
})

test_that("a representação soma 1 com todas as componentes", {
  expect_equal(unname(pca_crabs(5)$variaveis$representacao), rep(1, 5))
  p <- prcomp(medidas, scale. = TRUE)
  expect_equal(unname(pca_crabs(2)$variaveis$representacao),
               unname(rowSums(cor(medidas, p$x[, 1:2])^2)))
})

test_that("a retenção dá os números conferidos nos conjuntos", {
  expect_equal(pca_crabs()$retencao$componentes, c(1, 1))
  barbo <- morfometria_barbo |>
    explorar_semelhancas(c(comprimento_cabeca, comprimento_pre_anal, focinho_occipital, distancia_pre_peitoral,
                           distancia_dorsal_pelvica, focinho_operculo_ventral, distancia_pre_dorsal,
                           distancia_dorsal_peitoral, diametro_horizontal_olho, altura_maxima_corpo),
                         metodo = "pca", padronizar = TRUE, componentes = 2)
  expect_equal(barbo$retencao$componentes, c(2, 3))
  expect_equal(round(100 * barbo$variancia$proporcao[1:3], 1), c(54.3, 17.0, 10.5))
  expect_equal(round(barbo$verificacoes$valor[2], 2), 0.76)
  # A semente do aluno não muda.
  set.seed(7); a <- runif(1)
  set.seed(7); pca_crabs(); expect_equal(runif(1), a)
})

test_that("com mais variáveis que linhas e soma fixa, a PCA roda e avisa", {
  truta <- carregar_dados("truta_acidos_graxos")
  colunas <- lapply(grep("_pct$", names(truta), value = TRUE), as.name)
  r <- eval(bquote(explorar_semelhancas(truta, .(as.call(c(as.name("c"), colunas))), metodo = "pca",
                                        padronizar = TRUE, componentes = 2)))
  expect_equal(nrow(r$variancia), 20)
  expect_equal(r$retencao$componentes, c(2, 5))
  expect_equal(round(100 * r$variancia$proporcao[1:2], 1), c(46.5, 21.7))
  expect_true(is.na(r$verificacoes$valor[2]))
  alerta <- escrever_resultados(r)$alerta
  expect_match(alerta, "total fixo")
  expect_match(alerta, "mais variáveis que observações")
})

test_that("sem padronizar, a variável de maior variância domina, e o texto avisa", {
  r <- lago_vitoria |>
    explorar_semelhancas(c(temperatura_c, nitrogenio_total_ugl, fosforo_total_ugl, nitrato_ugl, nitrito_ugl,
                           fosforo_reativo_ugl, silica_ugl, amonio_ugl, clorofila_a, alcalinidade_mgl,
                           dureza_mgl, oxigenio_dissolvido_mgl, condutividade_uscm),
                         metodo = "pca", padronizar = FALSE, componentes = 2, rotulos = c(amonio_ugl = "Amônio"))
  expect_equal(round(100 * r$caminhos$cp1, 1), c(27.9, 51.8))
  expect_equal(r$caminhos$principal_cp1, c("condutividade_uscm", "amonio_ugl"))
  expect_match(escrever_resultados(r)$alerta, "Amônio domina a CP1")
  expect_match(escrever_resultados(r)$alerta, "fosforo_reativo_ugl")
})

test_that("as linhas incompletas saem e são contadas; nada é estimado", {
  com_falta <- crabs
  com_falta$largura_posterior_mm[c(3, 8)] <- NA
  com_falta$profundidade_corpo_mm[8] <- NA
  r <- pca_crabs(2, dados = com_falta)
  expect_equal(unlist(r$amostra), c(total = 200, usadas = 198, excluidas = 2))
  expect_equal(r$variaveis$faltantes, c(0, 2, 0, 0, 1))
  expect_false(any(r$escores$linha_da_base %in% c(3, 8)))
  expect_equal(r$variancia$autovalor, prcomp(na.omit(com_falta[5:9]), scale. = TRUE)$sdev^2)
  expect_match(escrever_resultados(r)$amostra, "2 ficaram de fora")
})

test_that("os textos acompanham o número de componentes", {
  uma <- escrever_resultados(pca_crabs(1))
  expect_match(uma$variancia, "95,8%")
  expect_match(uma$alerta, "eixo geral")
  tres <- escrever_resultados(pca_crabs(3))
  expect_match(tres$retencao, "pode ser acaso")
  expect_match(tres$cargas, "Na CP2, todas as correlações ficam abaixo")
  expect_no_match(tres$cargas, "outras componentes")
  expect_match(escrever_resultados(pca_crabs(4))$cargas, "outras componentes estão na tabela")
  # Variáveis sorteadas não têm o que resumir.
  set.seed(3)
  ruido <- as.data.frame(matrix(rnorm(400), 100, dimnames = list(NULL, c("a", "b", "c", "d"))))
  r <- explorar_semelhancas(ruido, c(a, b, c, d), metodo = "pca", padronizar = TRUE, componentes = 1)
  if (r$retencao$componentes[1] == 0) expect_match(escrever_resultados(r)$alerta, "Nenhuma componente passou")
  expect_match(escrever_resultados(r)$alerta, "Sem correlação de 0,3")
})

test_that("uma observação que domina o mapa é apontada", {
  estranho <- crabs
  estranho$largura_posterior_mm[50] <- 400
  expect_match(escrever_resultados(pca_crabs(2, dados = estranho))$alerta, "linha 50 da base")
  expect_no_match(escrever_resultados(pca_crabs(2))$alerta, "Uma observação só")
})

test_that("a tabela traz as cargas e a variação explicada", {
  tabela <- exibir_resumo(pca_crabs(2, rotulos = c(largura_posterior_mm = "Largura posterior (mm)")))$body$dataset
  expect_equal(names(tabela), c("Variável", "CP1", "CP2", "Representação (%)"))
  expect_equal(tabela$Variável[c(2, 6:8)],
               c("Largura posterior (mm)", "Autovalor", "Variação explicada (%)", "Variação acumulada (%)"))
  expect_equal(tabela$CP1[7], "95,8")
  expect_equal(tabela$CP2[8], "98,8")
  expect_no_match(escrever_resultados(pca_crabs(2))$nota_tabela, "*", fixed = TRUE)
})

test_that("o mapa usa os eixos, as setas e as cores pedidos", {
  r <- pca_crabs()
  g <- grafico_semelhancas(r, eixos = c(2, 3), setas = 2, colorir_por = forma_cor)
  expect_match(g$labels$x, "CP2 (3,0% da variação)", fixed = TRUE)
  expect_equal(sd(g$data$x), 1)
  expect_equal(cor(g$data$x, r$escores$CP2), 1)
  expect_equal(nrow(ggplot2::layer_data(g, 4)), 2)
  # Sem setas, só o zero e os pontos.
  expect_length(grafico_semelhancas(r, setas = 0)$layers, 3)
  # Um grupo faltando não tira a observação do mapa.
  sem <- crabs
  sem$sexo[1] <- NA
  g <- grafico_semelhancas(pca_crabs(2, dados = sem), colorir_por = "sexo")
  expect_equal(sum(g$data$sexo == "sem informação"), 1)
  expect_equal(nrow(g$data), 200)
  expect_error(grafico_semelhancas(r, eixos = c(1, 9)), "de 1 a 5")
  v <- grafico_proporcoes(r)
  expect_equal(v$data$lida, c(TRUE, TRUE, TRUE, FALSE, FALSE))
  expect_equal(v$data$acaso, r$variancia$limite_acaso / 5)
})

test_that("a receita impressa roda sozinha, sem a ClaRa", {
  codigo <- capture.output(r <- pca_crabs(2, mostrar_codigo = TRUE))
  ambiente <- new.env(parent = globalenv())
  assign("dados", crabs, ambiente)
  suppressMessages(suppressWarnings(eval(parse(text = codigo), ambiente)))
  expect_equal(get("variancia", ambiente), r$variancia)
  assign("r", r, ambiente)
  codigo <- capture.output(grafico_semelhancas(r, colorir_por = sexo, mostrar_codigo = TRUE))
  expect_s3_class(eval(parse(text = codigo), ambiente), "ggplot")
})

test_that("os erros dizem o que fazer", {
  expect_error(crabs |> explorar_semelhancas(c(largura_posterior_mm, largura_carapaca_mm), metodo = "pca",
                                             padronizar = TRUE, componentes = 1), "use correlacionar")
  expect_error(crabs |> explorar_semelhancas(c(sexo, largura_posterior_mm, largura_carapaca_mm), metodo = "pca",
                                             padronizar = TRUE, componentes = 1), "colorir_por")
  expect_error(explorar_semelhancas(crabs, c(a, b, c)), "Escreva o método")
  expect_error(explorar_semelhancas(crabs, c(a, b, c), metodo = "pca"), "Escreva padronizar")
  expect_error(explorar_semelhancas(crabs, c(a, b, c), metodo = "pca", padronizar = TRUE), "Escreva quantas")
  expect_error(pca_crabs(6), "de 1 a 5")
  fixo <- crabs
  fixo$largura_posterior_mm <- 3
  expect_error(pca_crabs(2, dados = fixo), "Sem variação")
  r <- pca_crabs(2)
  expect_error(exibir_teste(r), "não faz teste")
  expect_error(medir_efeito(r), "não faz teste")
  expect_error(grafico_residuos(r), "não faz teste")
  expect_error(grafico_medias(r), "grafico_semelhancas")
})
