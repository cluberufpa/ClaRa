# comparar_medias(variaveis = ), a PERMANOVA: contra adonis2(), betadisper() e a
# ANOVA.

library(vegan, warn.conflicts = FALSE)

pinguins <- carregar_dados("pinguins")
enobieta <- as.data.frame(carregar_dados("enobieta_baci"))
especies <- grep("^n_", names(enobieta), value = TRUE)
quatro   <- c("comprimento_bico_mm", "profundidade_bico_mm", "comprimento_nadadeira_mm", "massa_g")

de_pinguins <- function(dados = pinguins, ..., permutacoes = 199) {
  comparar_medias(dados, variaveis = c(comprimento_bico_mm, profundidade_bico_mm, comprimento_nadadeira_mm, massa_g),
                  grupos = especie, distancia = "euclidiana", padronizar = TRUE, permutacoes = permutacoes,
                  semente = 1, ...)
}
de_enobieta <- function(dados = enobieta, ..., permutacoes = 999) {
  comparar_medias(dados, variaveis = starts_with("n_"), grupos = condicao, distancia = "bray_curtis",
                  transformar = "raiz", permutacoes = permutacoes, semente = 1, ...)
}

test_that("bate com adonis2() e betadisper()", {
  r <- de_pinguins()
  p <- pinguins[stats::complete.cases(pinguins[quatro]), ]
  d <- dist(scale(p[quatro]))
  set.seed(1); a <- adonis2(d ~ p$especie, permutations = 199)
  b <- betadisper(d, p$especie)
  set.seed(1); t <- permutest(b, permutations = 199)$tab
  expect_equal(r$permanova$f[1], a$F[1])
  expect_equal(r$permanova$r2, a$R2)
  expect_equal(r$permanova$p[1], a[["Pr(>F)"]][1])
  expect_equal(r$dispersao$f[1], t$F[1])
  expect_equal(r$dispersao$p[1], t[["Pr(>F)"]][1])
  expect_equal(r$resumo$distancia_ao_centro, as.vector(b$group.distances))
  expect_equal(round(c(r$permanova$f[1], r$permanova$r2[1]), 2), c(412.71, 0.71))
  expect_equal(r$conclusao, "posicao")
})

test_that("a soma de quadrados é a da ANOVA de cada variável, somada", {
  r <- de_pinguins()
  z <- as.data.frame(scale(r$dados[quatro]))
  entre <- sum(vapply(z, function(x) summary(aov(x ~ r$dados$especie))[[1]][["Sum Sq"]][1], numeric(1)))
  expect_equal(r$permanova$sq[1], entre)
})

test_that("com a unidade, as médias por local são a análise", {
  r <- de_enobieta(unidade = local_id, rotulo_unidade = "Local")
  m <- stats::aggregate(enobieta[especies], enobieta[c("local_id", "condicao")], mean)
  a <- adonis2(vegdist(sqrt(m[especies]), "bray") ~ m$condicao, permutations = 9)
  expect_equal(r$permanova$f[1], a$F[1])
  expect_equal(round(r$permanova$f[1], 2), 3.52)
  expect_equal(r$amostra$unidades, 11L)
  expect_equal(r$resumo$subamostras, c(60, 60, 15))
  # O caminho errado, com as 135 linhas, fica ao lado e fora das frases principais.
  errado <- r$caminhos[grepl("errado", r$caminhos$caminho), ]
  expect_equal(errado$n, 135)
  expect_equal(round(errado$f, 2), 7.55)
  textos <- escrever_resultados(r)
  expect_match(textos$pseudorreplicacao, "não vale")
  expect_no_match(textos$caminhos, "errado")
})

test_that("poucas unidades prendem o p dos pares, e o alerta diz isso", {
  r <- de_enobieta(unidade = local_id)
  # 4 contra 4: 35 divisões; 4 contra 3: 35. O melhor p corrigido é 3/35.
  expect_equal(r$pares$p_minimo, rep(3 / 35, 3))
  expect_true(all(r$pares$p_ajustado >= r$pares$p_minimo - 0.02))
  expect_match(escrever_resultados(r)$alerta, "não poderia ficar abaixo de 0,05")
})

test_that("as quatro conclusões", {
  set.seed(3)
  sortear <- function(media, dp) data.frame(a = rnorm(20, media, dp), b = rnorm(20, media, dp), c = rnorm(20, media, dp))
  casos <- list(posicao = list(3, 1), so_espalhamento = list(0, 6), posicao_ou_espalhamento = list(8, 6),
                sem_evidencia = list(0, 1))
  for (nome in names(casos)) {
    base <- rbind(cbind(g = "A", sortear(0, 1)), cbind(g = "B", sortear(casos[[nome]][[1]], casos[[nome]][[2]])))
    r <- comparar_medias(base, variaveis = c(a, b, c), grupos = g, distancia = "euclidiana", padronizar = FALSE,
                         permutacoes = 199, semente = 1)
    expect_equal(r$conclusao, nome)
    textos <- escrever_resultados(r)
    expect_no_match(paste(unlist(textos), collapse = " "), "NA|NaN")
    expect_equal(textos$comparacoes, "")
  }
})

test_that("o que está mais perto do próprio centro deixa a observação de fora", {
  r <- de_pinguins()
  z <- scale(r$dados[quatro])
  g <- r$dados$especie
  mais_perto <- vapply(seq_len(nrow(z)), function(i) {
    ate <- vapply(levels(g), function(k) {
      quem <- setdiff(which(g == k), i)
      sum((z[i, ] - colMeans(z[quem, ]))^2)
    }, numeric(1))
    names(which.min(ate))
  }, character(1))
  expect_equal(r$verificacoes$valor[3], 100 * mean(mais_perto == g))
})

test_that("as escolhas vão escritas, e os erros dizem o que fazer", {
  expect_error(comparar_medias(pinguins, variaveis = c(massa_g, comprimento_bico_mm), grupos = especie,
                               distancia = "euclidiana", padronizar = TRUE, semente = 1), "permutacoes = 999")
  expect_error(comparar_medias(pinguins, variaveis = c(massa_g, comprimento_bico_mm), grupos = especie,
                               distancia = "euclidiana", padronizar = TRUE, permutacoes = 999), "semente = 1")
  expect_error(comparar_medias(pinguins, variaveis = c(massa_g, comprimento_bico_mm), grupos = especie,
                               permutacoes = 99, semente = 1), "Escreva a distância")
  expect_error(comparar_medias(pinguins, variaveis = massa_g, grupos = especie, distancia = "euclidiana",
                               padronizar = TRUE, permutacoes = 99, semente = 1), "é a ANOVA")
  expect_error(de_pinguins(blocos = ilha), "ainda não faz")
  expect_error(de_pinguins(resposta = massa_g), "não se usa resposta")
  expect_error(comparar_medias(pinguins, resposta = massa_g, grupos = especie, permutacoes = 99), "só vale com variaveis")
  expect_error(de_enobieta(unidade = campanha), "medidas repetidas ou blocos")
  so_um <- pinguins[pinguins$especie != "Gentoo" | seq_len(nrow(pinguins)) == 200, ]
  expect_error(de_pinguins(so_um), "Só há uma observação em: Gentoo")
})

test_that("tabelas, figuras, efeito e console", {
  r <- de_enobieta(unidade = local_id)
  textos <- escrever_resultados(r)
  expect_s3_class(exibir_teste(r, nota = textos$nota_teste), "flextable")
  expect_true(is.element("Subamostras", names(exibir_resumo(r)$body$dataset)))
  expect_s3_class(grafico_dispersao(r), "ggplot")
  expect_s3_class(grafico_boxplot(r), "ggplot")
  expect_equal(medir_efeito(r)$valor[1], r$permanova$r2[1])
  expect_error(grafico_residuos(r), "permutações")
  expect_error(grafico_medias(r), "grafico_dispersao")
  expect_output(print(r), "11 unidades independentes")
})

test_that("a presença igual em todas não derruba a Bray-Curtis", {
  base <- data.frame(g = rep(c("A", "B"), each = 6), x = 1:12, y = c(3, 5, 4, 6, 2, 5, 9, 8, 7, 9, 8, 6))
  r <- comparar_medias(base, variaveis = c(x, y), grupos = g, distancia = "bray_curtis", transformar = "nenhuma",
                       permutacoes = 99, semente = 1)
  expect_equal(nrow(r$caminhos), 2)
})

test_that("subamostras vazias não derrubam o caminho por linha, e o código mostrado roda sozinho", {
  saida <- capture.output(
    r <- comparar_medias(enobieta, variaveis = c(n_baetis, n_leuctra, n_elmis), grupos = condicao, unidade = local_id,
                         distancia = "bray_curtis", transformar = "raiz", permutacoes = 99, semente = 1,
                         mostrar_codigo = TRUE))
  expect_lt(r$caminhos$n[nrow(r$caminhos)], 135)
  expect_false(anyNA(r$caminhos))
  copiado <- rodar_receita_copiada(receita_mostrada(saida), list(enobieta = enobieta))
  expect_equal(copiado$permanova, r$permanova)
  saida <- capture.output(f <- grafico_dispersao(r, mostrar_codigo = TRUE))
  expect_true(ggplot2::is_ggplot(rodar_receita_copiada(receita_mostrada(saida), list(r = r))))
})
