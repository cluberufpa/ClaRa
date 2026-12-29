# explorar_semelhancas(metodo = "pcoa" | "nmds") e as distâncias entre espécies,
# também em formar_grupos():
# contra vegan, cmdscale() e contas feitas à mão.

library(vegan, warn.conflicts = FALSE)

enobieta <- as.data.frame(carregar_dados("enobieta_baci"))
especies <- grep("^n_", names(enobieta), value = TRUE)
locais   <- stats::aggregate(enobieta[especies], enobieta[c("local_id", "campanha", "condicao")], mean)
pinguins <- carregar_dados("pinguins")

mapa <- function(metodo = "pcoa", dados = locais, distancia = "bray_curtis", transformar = "raiz", dimensoes = 2, ...) {
  explorar_semelhancas(dados, variaveis = starts_with("n_"), metodo = metodo, distancia = distancia,
                       transformar = transformar, dimensoes = dimensoes, ...)
}
arvore <- function(distancia = "bray_curtis", transformar = "raiz", ...) {
  formar_grupos(locais, variaveis = starts_with("n_"), metodo = "hierarquico", distancia = distancia,
                transformar = transformar, ...)
}
medidas_pinguins <- function(metodo, ...) {
  explorar_semelhancas(pinguins, c(comprimento_bico_mm, profundidade_bico_mm, comprimento_nadadeira_mm, massa_g),
                       metodo = metodo, ...)
}

test_that("a PCoA bate com cmdscale() sobre a distância do vegan", {
  r  <- mapa()
  d  <- vegdist(sqrt(locais[especies]), "bray")
  cm <- cmdscale(d, k = 2, eig = TRUE)
  expect_equal(as.vector(r$distancias), as.vector(d))
  expect_equal(r$variancia$proporcao[1:2], cm$eig[1:2] / sum(cm$eig[cm$eig > 0]))
  expect_equal(round(100 * r$variancia$proporcao[1:2], 1), c(28.8, 15.8))
  expect_equal(abs(r$escores$PCoA1), unname(abs(cm$points[, 1])))
  expect_equal(r$verificacoes$valor[2], 100 * sum(-cm$eig[cm$eig < 0]) / sum(abs(cm$eig)))
  expect_equal(r$distancia$no_mapa, as.vector(dist(cm$points)))
})

test_that("com a distância euclidiana, a PCoA é a PCA", {
  r <- medidas_pinguins("pcoa", distancia = "euclidiana", padronizar = TRUE, dimensoes = 2)
  p <- medidas_pinguins("pca", padronizar = TRUE, componentes = 2)
  expect_equal(r$variancia$proporcao, p$variancia$proporcao)
  expect_equal(r$cargas$correlacao, p$cargas$correlacao, tolerance = 1e-6)
  expect_equal(r$verificacoes$valor[2], 0)
  expect_match(escrever_resultados(r)$ajuste, "mesmo mapa da PCA")
})

test_that("o NMDS bate com metaMDS() e não mexe no sorteio de quem chama", {
  set.seed(42); antes <- runif(1)
  set.seed(42); r <- mapa("nmds"); depois <- runif(1)
  expect_equal(antes, depois)
  d <- vegdist(sqrt(locais[especies]), "bray")
  set.seed(1)
  m <- suppressWarnings(metaMDS(d, k = 2, trymax = 50, trace = 0))
  expect_equal(r$verificacoes$valor[1], m$stress)
  expect_equal(round(m$stress, 3), 0.104)
  expect_true(all(is.na(r$variancia$proporcao)))
  expect_equal(r$caminhos$dimensoes, c(2, 2, 3))
  expect_equal(r$caminhos$concordancia[2], sqrt(1 - procrustes(m, cmdscale(d), symmetric = TRUE)$ss), tolerance = 1e-6)
})

test_that("o stress perto de zero vira alerta, e não elogio", {
  r <- mapa("nmds", distancia = "jaccard", transformar = NULL)
  expect_lt(r$verificacoes$valor[1], 0.001)
  textos <- escrever_resultados(r)
  expect_match(textos$alerta, "Stress perto de zero")
  expect_match(textos$ajuste, "menos de 0,001")
  expect_match(textos$sintese, "PCoA")
})

test_that("as escolhas vão escritas, e as que não combinam são recusadas", {
  expect_error(explorar_semelhancas(locais, starts_with("n_"), metodo = "pcoa", dimensoes = 2), "Escreva a distância")
  expect_error(mapa(transformar = NULL), "transformar")
  expect_error(mapa(dimensoes = NULL), "quantas dimensões")
  expect_error(mapa(dimensoes = 4), "2 ou 3")
  expect_error(mapa(padronizar = TRUE), "não se usa com variáveis padronizadas")
  expect_error(mapa(distancia = "jaccard"), "só olha se a espécie está presente")
  expect_error(explorar_semelhancas(locais, starts_with("n_"), metodo = "kmeans"), "use formar_grupos")
  expect_error(mapa(componentes = 2), "escreva dimensoes")
  expect_error(medidas_pinguins("pcoa", distancia = "euclidiana", dimensoes = 2), "padronizar")
  expect_error(medidas_pinguins("pca", padronizar = TRUE, componentes = 2, dimensoes = 2), "dimensoes")
  expect_error(formar_grupos(pinguins, c(massa_g, comprimento_bico_mm), metodo = "kmeans", padronizar = TRUE,
                             numero_grupos = 2, transformar = "raiz"), "transformar")
  expect_error(explorar_semelhancas(locais, starts_with("zz"), metodo = "pcoa"), "Nenhuma coluna")
})

test_that("negativos, linhas vazias e presenças iguais são recusados com a saída", {
  com_negativo <- locais; com_negativo$n_baetis[1] <- -1
  expect_error(mapa(dados = com_negativo), "valor negativo em n_baetis")
  com_vazia <- locais; com_vazia[4, especies] <- 0
  expect_error(mapa(dados = com_vazia), "Só há zeros em uma linha da base \\(4\\)")
  iguais <- data.frame(n_a = 1:8, n_b = 8:1, n_c = c(2, 5, 1, 9, 3, 4, 7, 6))
  expect_error(mapa(dados = iguais, distancia = "jaccard", transformar = NULL), "mesmas espécies")
})

test_that("a espécie ausente das linhas usadas sai da conta, sem erro", {
  com_ausente <- locais; com_ausente$n_nenhuma <- 0
  r <- mapa(dados = com_ausente)
  expect_equal(nrow(r$variaveis), length(especies))
  expect_equal(r$variancia$proporcao, mapa()$variancia$proporcao)
})

test_that("figuras, tabela e frases saem nos dois métodos", {
  for (metodo in c("pcoa", "nmds")) {
    r <- mapa(metodo)
    expect_s3_class(grafico_semelhancas(r, colorir_por = condicao, contorno = TRUE), "ggplot")
    expect_no_warning(ggplot2::ggplot_build(grafico_residuos(r)))
    expect_s3_class(exibir_resumo(r), "flextable")
    expect_no_match(paste(unlist(escrever_resultados(r)), collapse = " "), "NA|NaN")
    expect_output(print(r), "PERMANOVA")
    expect_error(medir_efeito(r), "não faz teste")
  }
  expect_error(grafico_semelhancas(mapa(), contorno = TRUE), "colorir_por")
})

test_that("Bray-Curtis e Jaccard entram no hierárquico, sem Ward", {
  r <- arvore(ligacao = "media", numero_grupos = 3)
  d <- vegdist(sqrt(locais[especies]), "bray")
  h <- hclust(d, "average")
  expect_equal(r$modelo$height, h$height)
  expect_equal(r$avaliacao$silhueta[1], mean(cluster::silhouette(cutree(h, 2), d)[, "sil_width"]))
  expect_equal(r$caminhos$transformar, c("raiz", "raiz", "nenhuma"))
  expect_equal(as.character(r$variancia$componente[1]), "PCoA1")
  expect_s3_class(grafico_semelhancas(r), "ggplot")
  expect_s3_class(grafico_dendrograma(r), "ggplot")
  expect_no_match(paste(unlist(escrever_resultados(r)), collapse = " "), "padroniz")
  expect_error(arvore(ligacao = "ward", numero_grupos = 3), "Ward")
  j <- arvore(distancia = "jaccard", transformar = NULL, ligacao = "completa",
            numero_grupos = 2)
  expect_equal(j$modelo$height, hclust(vegdist(locais[especies], "jaccard", binary = TRUE), "complete")$height)
})

test_that("o código mostrado roda sozinho, sem a ClaRa", {
  for (metodo in c("pcoa", "nmds")) {
    saida <- capture.output(r <- mapa(metodo, mostrar_codigo = TRUE))
    copiado <- rodar_receita_copiada(receita_mostrada(saida), list(dados = locais))
    expect_equal(copiado$escores, r$escores)
    saida <- capture.output(f <- grafico_residuos(r, mostrar_codigo = TRUE))
    expect_true(ggplot2::is_ggplot(rodar_receita_copiada(receita_mostrada(saida), list(r = r))))
  }
})

test_that("a PCoA não se compara com um NMDS degenerado", {
  rios <- carregar_dados("enobieta_baci") |>
    dplyr::summarise(dplyr::across(dplyr::starts_with("n_"), mean), .by = c(local_id, campanha, condicao))
  r <- explorar_semelhancas(rios, variaveis = starts_with("n_"), metodo = "pcoa", distancia = "jaccard", dimensoes = 2)
  expect_lt(r$caminhos$stress[2], 0.01)
  expect_match(escrever_resultados(r)$caminhos, "degenerado")
})
