# explorar_semelhancas(metodo = "hierarquico"): contra dist(), hclust(),
# cutree() e silhouette(), e contas feitas à mão.

numericas <- function(d) names(d)[vapply(d, is.numeric, logical(1))]
agrupar <- function(dados, variaveis, k, ligacao = "ward", padronizar = TRUE, distancia = "euclidiana",
                    conhecido = NULL, ...) {
  eval(bquote(explorar_semelhancas(
    dados, .(as.call(c(as.name("c"), lapply(variaveis, as.name)))), metodo = "hierarquico",
    padronizar = padronizar, distancia = distancia, ligacao = ligacao, numero_grupos = k,
    grupo_conhecido = .(if (!is.null(conhecido)) as.name(conhecido)), ...)))
}
crabs   <- as.data.frame(carregar_dados("crabs_morfometria"))
medidas <- names(crabs)[5:9]
barbos  <- as.data.frame(carregar_dados("morfometria_barbo"))
peixes  <- as.data.frame(carregar_dados("peixes_morfometria_multivariada"))
trutas  <- as.data.frame(carregar_dados("truta_acidos_graxos"))
acidos  <- grep("_pct$", names(trutas), value = TRUE)

test_that("a árvore, os grupos e a silhueta batem com o R comum", {
  r_ligacoes  <- c(ward = "ward.D2", media = "average", completa = "complete")
  r_distancia <- c(euclidiana = "euclidean", manhattan = "manhattan")
  for (caso in list(c("ward", "euclidiana"), c("media", "manhattan"), c("completa", "euclidiana"))) {
    for (padronizar in c(TRUE, FALSE)) {
      r <- agrupar(barbos, numericas(barbos), 3, caso[1], padronizar, caso[2])
      x <- as.matrix(barbos[numericas(barbos)])
      d <- dist(if (padronizar) scale(x) else x, method = r_distancia[[caso[2]]])
      h <- hclust(d, r_ligacoes[[caso[1]]])
      expect_equal(r$modelo$height, h$height)
      expect_equal(r$modelo$merge, h$merge)
      # Os mesmos grupos, numerados da esquerda para a direita da árvore.
      expect_true(all(rowSums(table(cutree(h, 3), r$observacoes$grupo) > 0) == 1))
      expect_equal(unique(r$observacoes$grupo[h$order]), 1:3)
      esperada <- vapply(2:8, function(k) mean(cluster::silhouette(cutree(h, k), d)[, 3]), numeric(1))
      expect_equal(r$avaliacao$silhueta, esperada)
      expect_equal(mean(r$observacoes$silhueta), esperada[2])
      expect_equal(r$verificacoes$valor[6], cor(d, cophenetic(h)))
    }
  }
})

test_that("os números são os conferidos nos conjuntos", {
  p <- agrupar(peixes, numericas(peixes), 3, conhecido = "especie", rotulo_conhecido = "a espécie")
  expect_equal(round(p$verificacoes$valor[6], 2), 0.87)
  expect_equal(round(p$avaliacao$silhueta[1:3], 2), c(0.61, 0.61, 0.60))
  expect_equal(round(p$concordancia, 2), 0.62)
  expect_equal(sort(p$conhecido$n), c(21, 29, 71, 78, 100))
  expect_match(escrever_resultados(p)$conhecido, "100 de Lepomis gibbosus", fixed = TRUE)
  expect_no_match(escrever_resultados(p)$conhecido, "..", fixed = TRUE)

  t7 <- agrupar(trutas, acidos, 7, conhecido = "dieta")
  expect_equal(round(t7$concordancia, 2), 0.75)
  expect_equal(t7$sugestao$melhor_corte, 2)
  expect_equal(sort(agrupar(trutas, acidos, 2)$grupos$n), c(3, 18))

  forma <- crabs
  forma[medidas] <- log(crabs[medidas]) - rowMeans(log(crabs[medidas]))
  forma$forma_sexo <- paste(crabs$forma_cor, crabs$sexo)
  f <- agrupar(forma, medidas, 4, conhecido = "forma_sexo")
  expect_equal(round(f$concordancia, 2), 0.75)
  expect_equal(f$sugestao$numero_grupos, 4)
})

test_that("sem grupos claros, a sugestão é não cortar, e o texto diz por quê", {
  # O tamanho dos caranguejos dá silhueta 0,52, mas uma nuvem só daria o mesmo.
  r <- agrupar(crabs, medidas, 2, conhecido = "sexo")
  expect_equal(round(r$sugestao$silhueta, 2), 0.52)
  expect_gt(r$sugestao$limite_acaso, r$sugestao$silhueta)
  expect_equal(r$sugestao$numero_grupos, 1)
  textos <- escrever_resultados(r)
  expect_match(textos$alerta, "não mostram grupos claros")
  expect_match(textos$alerta, "é o tamanho")
  expect_match(textos$quantos, "sem passar da nuvem")
  expect_equal(agrupar(barbos, numericas(barbos), 2)$sugestao$numero_grupos, 1)
  set.seed(3)
  ruido <- as.data.frame(matrix(rnorm(400), 100, dimnames = list(NULL, c("a", "b", "c", "d"))))
  expect_equal(agrupar(ruido, names(ruido), 3)$sugestao$numero_grupos, 1)
  # Três nuvens afastadas são achadas.
  tres <- ruido + rep(c(0, 8, 16), length.out = 100)
  achadas <- agrupar(tres, names(tres), 3)
  expect_equal(achadas$sugestao$numero_grupos, 3)
  expect_equal(sort(achadas$grupos$n), c(33, 33, 34))
  # A semente do aluno não muda.
  set.seed(7); a <- runif(1)
  set.seed(7); agrupar(ruido, names(ruido), 3); expect_equal(runif(1), a)
})

test_that("com numero_grupos = 1, a árvore fica inteira em tudo", {
  r <- agrupar(barbos, numericas(barbos), 1, conhecido = "populacao")
  expect_equal(r$grupos$n, 100)
  expect_true(all(is.na(r$observacoes$silhueta)))
  textos <- escrever_resultados(r)
  expect_match(textos$quantos, "não foi cortada")
  expect_equal(textos$perfil, "")
  expect_equal(textos$sintese, "As observações não formam grupos claros.")
  expect_equal(names(exibir_resumo(r)$body$dataset), c("Variável", "Todas (n = 100)"))
  expect_null(grafico_dendrograma(r)$labels$colour)
  expect_null(grafico_dispersao(r)$labels$colour)
  expect_output(print(r), "não há grupos claros")
})

test_that("o perfil e o índice de Rand são os da conta feita à mão", {
  r <- agrupar(trutas, acidos, 3, conhecido = "dieta")
  g <- r$observacoes$grupo
  x <- trutas[[acidos[5]]]
  linhas <- r$perfil[r$perfil$variavel == acidos[5], ]
  expect_equal(linhas$media, unname(as.vector(tapply(x, g, mean))))
  expect_equal(linhas$afastamento, (linhas$media - mean(x)) / sd(x))
  expect_equal(r$variaveis$separacao[5], 100 * summary(lm(x ~ factor(g)))$r.squared)
  # Rand ajustado, contando par a par.
  pares <- combn(21, 2)
  mesmo <- function(v) v[pares[1, ]] == v[pares[2, ]]
  a <- mesmo(g); b <- mesmo(as.character(trutas$dieta))
  esperado <- sum(a) * sum(b) / ncol(pares)
  expect_equal(r$concordancia, (sum(a & b) - esperado) / ((sum(a) + sum(b)) / 2 - esperado))
  expect_equal(r$caminhos$concordancia[r$caminhos$ligacao == "ward" & r$caminhos$padronizar], 1)
})

test_that("linhas incompletas saem, e a observação isolada é apontada pela linha da base", {
  falta <- barbos
  falta$comprimento_cabeca[c(3, 8)] <- NA
  falta$comprimento_cabeca[50] <- 300
  falta$populacao[1] <- NA
  r <- agrupar(falta, numericas(barbos), 2, "media", conhecido = "populacao")
  expect_equal(unlist(r$amostra), c(total = 100, usadas = 98, excluidas = 2))
  expect_false(any(c(3, 8) %in% r$observacoes$linha_da_base))
  expect_equal(sum(r$conhecido$n), 97)
  textos <- escrever_resultados(r)
  expect_match(textos$alerta, "linha 50 da base")
  expect_match(textos$amostra, "2 ficaram de fora")
})

test_that("uma coluna chamada grupo pode ser o grupo conhecido", {
  d <- barbos
  names(d)[names(d) == "populacao"] <- "grupo"
  r <- agrupar(d, numericas(barbos), 2, conhecido = "grupo")
  expect_equal(sort(unique(as.character(r$conhecido$conhecido))), sort(unique(as.character(barbos$populacao))))
  expect_s3_class(ggplot2::ggplot_build(grafico_dendrograma(r)), "ggplot_built")
})

test_that("a tabela traz as vinte variáveis que mais separam", {
  r <- agrupar(peixes, numericas(peixes), 3, rotulos = c(ev = "Altura ev"))
  tabela <- exibir_resumo(r)$body$dataset
  expect_equal(nrow(tabela), 20)
  expect_equal(names(tabela), c("Variável", "Grupo 1 (n = 100)", "Grupo 2 (n = 107)", "Grupo 3 (n = 92)",
                                "Separação (%)"))
  expect_true("Altura ev" %in% tabela$Variável[1:2])
  expect_match(escrever_resultados(r)$nota_tabela, "as 20 que mais separam, de 35")
  # Com muitos grupos, só as médias e um cabeçalho curto, para caber na página.
  muitos <- exibir_resumo(agrupar(peixes, numericas(peixes), 6))$body$dataset
  expect_no_match(muitos[1, 2], "(", fixed = TRUE)
  expect_match(names(muitos)[2], "^1 \\([0-9]+\\)$")
})

test_that("o dendrograma desenha todas as uniões, o corte e a faixa", {
  r <- agrupar(peixes, numericas(peixes), 3, conhecido = "especie")
  g <- grafico_dendrograma(r)
  # Três segmentos por união: acima e abaixo do corte.
  expect_equal(nrow(ggplot2::layer_data(g, 1)) + nrow(ggplot2::layer_data(g, 2)), 3 * 298)
  corte <- ggplot2::layer_data(g, 3)$yintercept
  expect_equal(sum(r$modelo$height > corte), 2)
  expect_equal(nrow(ggplot2::layer_data(g, 4)), 299)
  expect_length(grafico_dendrograma(r, mostrar_conhecido = FALSE)$layers, 3)
  # A altura em que duas pontas se encontram é a distância cofenética.
  t2 <- agrupar(trutas, acidos, 2)
  segmentos <- rbind(ggplot2::layer_data(grafico_dendrograma(t2), 1)[c("x", "xend", "y", "yend")],
                     ggplot2::layer_data(grafico_dendrograma(t2), 2)[c("x", "xend", "y", "yend")])
  expect_equal(sort(unique(segmentos$yend)), sort(unique(t2$modelo$height)))
  expect_equal(sort(unique(segmentos$x[segmentos$y == 0])), 1:21)
  expect_error(grafico_dendrograma(r, nomes_por = especie), "até 80")
  mapa <- grafico_dispersao(r, setas = 3)
  expect_equal(mapa$labels$colour, "Grupo")
  expect_match(mapa$labels$subtitle, "grupos formados")
  expect_equal(r$variancia$proporcao, {
    p <- prcomp(peixes[numericas(peixes)], scale. = TRUE)$sdev^2
    p / sum(p)
  })
})

test_that("as receitas impressas rodam sozinhas, sem a ClaRa", {
  codigo <- capture.output(r <- agrupar(trutas, acidos, 3, conhecido = "dieta", mostrar_codigo = TRUE))
  ambiente <- new.env(parent = globalenv())
  assign("dados", trutas, ambiente)
  suppressMessages(suppressWarnings(eval(parse(text = codigo), ambiente)))
  expect_equal(get("avaliacao", ambiente), r$avaliacao)
  expect_equal(get("sugestao", ambiente), r$sugestao)
  assign("r", r, ambiente)
  codigo <- capture.output(grafico_dendrograma(r, mostrar_codigo = TRUE))
  expect_s3_class(eval(parse(text = codigo), ambiente), "ggplot")
})

test_that("os erros dizem o que fazer", {
  d <- crabs
  expect_error(explorar_semelhancas(d, c(a, b), metodo = "kmeans"), "hierarquico")
  expect_error(explorar_semelhancas(d, c(largura_posterior_mm, largura_carapaca_mm), metodo = "hierarquico",
                                    padronizar = TRUE), "Escreva a distância")
  expect_error(explorar_semelhancas(d, c(largura_posterior_mm, largura_carapaca_mm), metodo = "hierarquico",
                                    padronizar = TRUE, distancia = "euclidiana"), "Escreva a ligação")
  expect_error(explorar_semelhancas(d, c(largura_posterior_mm, largura_carapaca_mm), metodo = "hierarquico",
                                    padronizar = TRUE, distancia = "euclidiana", ligacao = "ward"), "quantos grupos")
  expect_error(agrupar(d, medidas, 3, "ward", distancia = "manhattan"), "pede a distância euclidiana")
  expect_error(agrupar(d, medidas, 3, "simples"), "encadeia")
  expect_error(agrupar(d, medidas, 200), "a 199")
  expect_error(agrupar(d, medidas, 3, conhecido = "id_caranguejo"), "2 a 20 categorias")
  expect_error(agrupar(d, medidas, 3, componentes = 2), "componentes é da PCA")
  expect_error(agrupar(d, c("sexo", medidas), 3), "grupo_conhecido")
  expect_error(explorar_semelhancas(d, c(largura_posterior_mm, largura_carapaca_mm, profundidade_corpo_mm),
                                    metodo = "pca", padronizar = TRUE, componentes = 2, ligacao = "ward"),
               "são dos agrupamentos")
  r <- agrupar(d, medidas, 2)
  expect_error(exibir_teste(r), "não faz teste")
  expect_error(medir_efeito(r), "não faz teste")
  expect_error(grafico_proporcoes(r), "grafico_dendrograma")
  expect_error(grafico_medias(r), "grafico_dendrograma")
  expect_error(grafico_dendrograma(lm(a ~ b, data.frame(a = 1:5, b = 1:5))), "hierarquico")
})
