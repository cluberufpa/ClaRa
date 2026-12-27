# explorar_semelhancas(metodo = "kmeans"): contra kmeans() e silhouette(), e
# contas feitas à mão.

numericas <- function(d) names(d)[vapply(d, is.numeric, logical(1))]
dividir <- function(dados, variaveis, k, padronizar = TRUE, conhecido = NULL, ...) {
  eval(bquote(explorar_semelhancas(
    dados, .(as.call(c(as.name("c"), lapply(variaveis, as.name)))), metodo = "kmeans",
    padronizar = padronizar, numero_grupos = k,
    grupo_conhecido = .(if (!is.null(conhecido)) as.name(conhecido)), ...)))
}
pelo_r <- function(x, k) {
  set.seed(1)
  kmeans(x, k, nstart = 50, iter.max = 100)
}
crabs   <- as.data.frame(carregar_dados("crabs_morfometria"))
medidas <- names(crabs)[5:9]
barbos  <- as.data.frame(carregar_dados("morfometria_barbo"))
peixes  <- as.data.frame(carregar_dados("peixes_morfometria_multivariada"))
trutas  <- as.data.frame(carregar_dados("truta_acidos_graxos"))
acidos  <- grep("_pct$", names(trutas), value = TRUE)

test_that("os grupos, os centros e a silhueta batem com o R comum", {
  for (padronizar in c(TRUE, FALSE)) {
    r <- dividir(barbos, numericas(barbos), 3, padronizar)
    x <- as.matrix(barbos[numericas(barbos)])
    if (padronizar) x <- scale(x)
    k <- pelo_r(x, 3)
    g <- r$observacoes$grupo
    expect_true(all(rowSums(table(k$cluster, g) > 0) == 1))
    expect_equal(r$modelo$tot.withinss, k$tot.withinss)
    # O centro é a média do grupo, e cada um está no grupo do centro mais próximo.
    centros <- apply(x, 2, function(v) tapply(v, g, mean))
    expect_equal(unname(r$modelo$centers), unname(centros))
    ate <- sapply(1:3, function(i) sqrt(rowSums(sweep(x, 2, centros[i, ])^2)))
    expect_equal(max.col(-ate, ties.method = "first"), unname(g))
    expect_equal(unname(r$observacoes$distancia_ao_centro), ate[cbind(1:100, g)])
    expect_equal(unname(r$grupos$espalhamento), as.vector(sqrt(tapply(ate[cbind(1:100, g)]^2, g, mean))))
    esperado <- lapply(2:8, function(n) pelo_r(x, n))
    expect_equal(r$avaliacao$silhueta,
                 vapply(esperado, function(m) mean(cluster::silhouette(m$cluster, dist(x))[, 3]), numeric(1)))
    expect_equal(r$avaliacao$entre_grupos, vapply(esperado, function(m) 100 * m$betweenss / m$totss, numeric(1)))
  }
})

test_that("os números são os conferidos nos conjuntos", {
  p <- dividir(peixes, numericas(peixes), 3, conhecido = "especie", rotulo_conhecido = "a espécie")
  expect_equal(sort(p$grupos$n), c(73, 100, 126))
  expect_equal(round(p$avaliacao$silhueta[1:2], 2), c(0.61, 0.62))
  expect_equal(p$sugestao$numero_grupos, 3)
  expect_equal(round(p$concordancia, 2), 0.60)
  # Um começo só para, muitas vezes, numa solução pior.
  expect_gt(max(p$comecos$vezes_a_melhor), 2)
  expect_gt(p$verificacoes$valor[6], 40)
  expect_match(escrever_resultados(p)$comecos, "2,5 vezes", fixed = TRUE)

  t7 <- dividir(trutas, acidos, 7, conhecido = "dieta")
  expect_equal(round(t7$concordancia, 2), 0.75)
  t2 <- dividir(trutas, acidos, 2)
  expect_equal(sort(t2$grupos$n), c(3, 18))
  expect_equal(t2$caminhos$concordancia[t2$caminhos$metodo == "hierarquico"], 1)
  expect_match(escrever_resultados(dividir(trutas, acidos, 2, padronizar = FALSE))$caminhos, "mudam com a escala")

  forma <- crabs
  forma[medidas] <- log(crabs[medidas]) - rowMeans(log(crabs[medidas]))
  forma$forma_sexo <- paste(crabs$forma_cor, crabs$sexo)
  f <- dividir(forma, medidas, 4, conhecido = "forma_sexo")
  expect_equal(sort(f$grupos$n), c(36, 42, 57, 65))
  expect_equal(round(f$concordancia, 2), 0.73)
  expect_equal(f$sugestao$numero_grupos, 4)
})

test_that("os grupos vão da esquerda para a direita do mapa, e a semente do aluno não muda", {
  set.seed(7); a <- runif(1)
  set.seed(7); r <- dividir(trutas, acidos, 4); expect_equal(runif(1), a)
  expect_false(is.unsorted(tapply(r$escores$CP1, r$observacoes$grupo, mean)))
  expect_equal(r$modelo$size, r$grupos$n)
  # Noutra ordem das linhas, os mesmos grupos com os mesmos números.
  ordem <- sample(nrow(trutas))
  outra <- dividir(trutas[ordem, ], acidos, 4)
  expect_equal(outra$observacoes$grupo, r$observacoes$grupo[ordem], ignore_attr = TRUE)
})

test_that("sem grupos claros, a sugestão é não dividir, e tudo diz isso", {
  r <- dividir(crabs, medidas, 2)
  expect_equal(sort(r$grupos$n), c(92, 108))
  expect_equal(r$sugestao$numero_grupos, 1)
  expect_match(escrever_resultados(r)$alerta, "não mostram grupos claros")
  expect_match(escrever_resultados(r)$alerta, "é o tamanho")

  um <- dividir(barbos, numericas(barbos), 1, conhecido = "populacao")
  expect_equal(um$sugestao$numero_grupos, 1)
  expect_equal(um$grupos$n, 100)
  textos <- escrever_resultados(um)
  expect_match(textos$quantos, "não foram divididas")
  expect_equal(textos$sintese, "As observações não formam grupos claros.")
  expect_equal(c(textos$perfil, textos$comecos, textos$forma), c("", "", ""))
  expect_equal(names(exibir_resumo(um)$body$dataset), c("Variável", "Todas (n = 100)"))
  mapa <- grafico_dispersao(um, setas = 0)
  expect_null(mapa$labels$colour)
  expect_no_match(mapa$labels$subtitle, "centros")
  expect_output(print(um), "não há grupos claros")
})

test_that("os grupos que o método parte mal são apontados", {
  # Duas faixas compridas e paralelas: o k-means corta as duas ao meio.
  set.seed(5)
  faixas <- data.frame(a = rep(seq(0, 40, length.out = 60), 2), b = rep(c(0, 4), each = 60) + rnorm(120, 0, 0.3),
                       faixa = rep(c("baixo", "alto"), each = 60))
  faixas$c <- faixas$a + rnorm(120, 0, 0.3)
  r <- dividir(faixas, c("a", "b", "c"), 2, padronizar = FALSE, conhecido = "faixa")
  expect_lt(r$concordancia, 0.1)
  expect_gt(r$verificacoes$valor[9], 3)
  expect_match(escrever_resultados(r)$alerta, "compridos")
  # O valor extremo puxa o centro: a linha é a da base.
  falta <- barbos
  falta$comprimento_cabeca[c(3, 8)] <- NA
  falta[50, numericas(barbos)[1:3]] <- 10 * falta[50, numericas(barbos)[1:3]]
  r <- dividir(falta, numericas(barbos), 2, padronizar = TRUE)
  expect_equal(unlist(r$amostra), c(total = 100, usadas = 98, excluidas = 2))
  expect_match(escrever_resultados(r)$alerta, "linha 50 da base")
})

test_that("o mapa traz os centros e o tamanho de cada grupo", {
  r <- dividir(peixes, numericas(peixes), 3)
  mapa <- grafico_dispersao(r, setas = 0)
  camadas <- lapply(seq_along(mapa$layers), function(i) ggplot2::layer_data(mapa, i))
  rotulos <- Filter(function(d) "label" %in% names(d), camadas)[[1]]
  expect_equal(sort(as.character(rotulos$label)), c("1", "2", "3"))
  expect_false(is.unsorted(rotulos$x[order(rotulos$label)]))
  legenda <- ggplot2::ggplot_build(mapa)$plot$scales$get_scales("colour")$get_labels()
  expect_equal(legenda, paste0(1:3, " (n = ", r$grupos$n, ")"))
  expect_match(figura_principal(r), "grafico_dispersao")
  # Colorido por outra coluna, o mapa não fala em centros.
  expect_no_match(grafico_dispersao(r, colorir_por = especie)$labels$subtitle, "centros")
})

test_that("as receitas impressas rodam sozinhas, sem a ClaRa", {
  codigo <- capture.output(r <- dividir(trutas, acidos, 3, conhecido = "dieta", mostrar_codigo = TRUE))
  ambiente <- new.env(parent = globalenv())
  assign("dados", trutas, ambiente)
  suppressMessages(suppressWarnings(eval(parse(text = codigo), ambiente)))
  expect_equal(get("avaliacao", ambiente), r$avaliacao)
  expect_equal(get("sugestao", ambiente), r$sugestao)
  expect_equal(get("comecos", ambiente), r$comecos)
  assign("r", r, ambiente)
  codigo <- capture.output(grafico_dispersao(r, mostrar_codigo = TRUE))
  expect_s3_class(eval(parse(text = codigo), ambiente), "ggplot")
})

test_that("os erros dizem o que fazer", {
  d <- crabs
  expect_error(dividir(d, medidas, 3, distancia = "euclidiana"), "euclidiana")
  expect_error(dividir(d, medidas, 3, distancia = "manhattan"), "euclidiana")
  expect_error(dividir(d, medidas, 3, ligacao = "ward"), "hierárquico")
  expect_error(explorar_semelhancas(d, c(largura_posterior_mm, largura_carapaca_mm), metodo = "kmeans",
                                    padronizar = TRUE), "quantos grupos")
  expect_error(explorar_semelhancas(d, c(largura_posterior_mm, largura_carapaca_mm), metodo = "kmeans",
                                    numero_grupos = 2), "padronizar")
  expect_error(dividir(d, medidas, 200), "a 199")
  expect_error(dividir(d, medidas, 3, componentes = 2), "componentes é da PCA")
  repetidas <- data.frame(a = rep(1:4, 10), b = rep(c(2, 1, 4, 3), 10))
  expect_error(dividir(repetidas, c("a", "b"), 6), "4 observações diferentes")
  r <- dividir(d, medidas, 2)
  expect_error(exibir_teste(r), "não faz teste")
  expect_error(medir_efeito(r), "não faz teste")
  expect_error(grafico_medias(r), "grafico_dispersao")
  expect_error(grafico_dendrograma(r), "hierarquico")
})
