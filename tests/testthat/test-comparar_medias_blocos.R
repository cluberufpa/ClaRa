# comparar_medias() com controle local: blocos (DBC) e quadrado latino (DQL).
# Os números são conferidos contra o aov() e o TukeyHSD() do R base.

# Cinco rações em quatro tanques (os blocos), uma parcela por ração e tanque.
dados_dbc <- function() {
  set.seed(11)
  dbc <- expand.grid(racao = paste0("R", 1:5), tanque = paste0("B", 1:4),
                     stringsAsFactors = FALSE)
  dbc$ganho_g <- 50 + c(0, 3, 6, 6.5, 10)[match(dbc$racao, paste0("R", 1:5))] +
    c(-4, -1, 1, 4)[match(dbc$tanque, paste0("B", 1:4))] + stats::rnorm(20, 0, 1.5)
  dbc
}

# Quadrado latino 4 x 4: cada ração uma vez em cada linha e em cada coluna.
dados_dql <- function() {
  set.seed(2)
  quadrado <- outer(0:3, 0:3, function(i, j) (i + j) %% 4) + 1
  dql <- data.frame(linha  = rep(paste0("L", 1:4), 4),
                    coluna = rep(paste0("C", 1:4), each = 4))
  dql$racao <- paste0("T", quadrado[cbind(match(dql$linha, paste0("L", 1:4)),
                                          match(dql$coluna, paste0("C", 1:4)))])
  dql$peso_g <- 100 + c(0, 5, 10, 12)[match(dql$racao, paste0("T", 1:4))] +
    2 * match(dql$linha, paste0("L", 1:4)) + stats::rnorm(16, 0, 2)
  dql
}


# DBC ------------------------------------------------------------------------------

test_that("com blocos, a ANOVA dá os números do aov() com o bloco antes", {
  dbc       <- dados_dbc()
  resultado <- comparar_medias(dbc, resposta = ganho_g, grupos = racao, blocos = tanque)

  expect_equal(resultado$nomes$analise, "anova_blocos")
  expect_equal(resultado$nomes$delineamento, "dbc")
  expect_equal(resultado$nomes$blocos, "tanque")

  modelo     <- aov(ganho_g ~ tanque + racao, data = dbc)
  referencia <- summary(modelo)[[1]]
  expect_equal(resultado$anova$fonte, c("tanque", "racao", "Resíduos"))
  expect_equal(resultado$anova$gl, unname(referencia$Df))
  expect_equal(resultado$anova$f[1:2], unname(referencia$`F value`[1:2]))
  expect_equal(resultado$anova$p[1:2], unname(referencia$`Pr(>F)`[1:2]))
  expect_equal(resultado$cv, 100 * sqrt(referencia$`Mean Sq`[3]) / mean(dbc$ganho_g))

  # Completo, o Tukey das médias do modelo é o do TukeyHSD(), par a par.
  tukey <- TukeyHSD(modelo, which = "racao")$racao
  pares <- resultado$pares[match(rownames(tukey), resultado$pares$comparacao), ]
  expect_equal(pares$p_ajustado, unname(tukey[, "p adj"]))
  expect_equal(pares$diferenca, unname(tukey[, "diff"]))
  expect_equal(pares$ic_inf, unname(tukey[, "lwr"]))
  expect_true(resultado$amostra$equilibrado)
  expect_equal(unname(resultado$resumo$letra), c("c", "b", "b", "b", "a"))
})

test_that("com parcela perdida, o Tukey compara as médias do modelo e a frase avisa", {
  dbc       <- dados_dbc()[-3, ]
  resultado <- comparar_medias(dbc, resposta = ganho_g, grupos = racao, blocos = tanque)

  referencia <- emmeans::emmeans(lm(ganho_g ~ tanque + racao, data = dbc), "racao") |>
    pairs(adjust = "tukey", reverse = TRUE) |>
    as.data.frame()
  expect_false(resultado$amostra$equilibrado)
  expect_equal(resultado$pares$comparacao, sub(" - ", "-", as.character(referencia$contrast)))
  expect_equal(resultado$pares$diferenca, referencia$estimate)
  expect_equal(resultado$pares$p_ajustado, referencia$p.value)
  expect_match(escrever_resultados(resultado)$comparacoes, "médias ajustadas pelo modelo")
  # Completo, a frase não fala disso.
  completo <- comparar_medias(dados_dbc(), resposta = ganho_g, grupos = racao, blocos = tanque)
  expect_no_match(escrever_resultados(completo)$comparacoes, "ajustadas")
})

test_that("no quadrado latino, equilibrado olha as linhas e as colunas", {
  dql <- dados_dql()
  expect_true(comparar_medias(dql, peso_g, racao, linhas = linha, colunas = coluna)$amostra$equilibrado)
  expect_false(comparar_medias(dql[-1, ], peso_g, racao, linhas = linha,
                               colunas = coluna)$amostra$equilibrado)
})

test_that("com blocos, os pressupostos trazem a aditividade de Tukey", {
  resultado <- comparar_medias(dados_dbc(), resposta = ganho_g, grupos = racao, blocos = tanque)

  expect_equal(resultado$pressupostos$teste,
               c("Shapiro-Wilk", "Levene", "teste de não aditividade de Tukey"))
  expect_true(all(is.finite(resultado$pressupostos$p)))
})

test_that("com blocos, efeito, textos, tabela e gráficos funcionam", {
  resultado <- comparar_medias(dados_dbc(), resposta = ganho_g, grupos = racao,
                               blocos = tanque, rotulo_grupos = "Ração")

  efeito <- medir_efeito(resultado)
  expect_equal(efeito$medida, c("η² parcial", "ω² parcial"))

  textos <- escrever_resultados(resultado)
  expect_match(textos$teste, "descontada a variação entre os blocos")
  expect_match(textos$teste, "coeficiente de variação")
  expect_match(textos$nota_anova, "CV")
  expect_match(textos$efeito, "parcial")

  tabela <- exibir_teste(resultado, nota = textos$nota_anova)
  expect_equal(tabela$body$dataset$Fonte, c("Blocos", "Ração", "Resíduo"))

  expect_s3_class(grafico_medias(resultado), "ggplot")
  expect_s3_class(grafico_pares(resultado), "ggplot")
  expect_s3_class(grafico_residuos(resultado), "ggplot")
  expect_s3_class(grafico_qq(resultado), "ggplot")
  expect_s3_class(exibir_resumo(resultado), "flextable")
})

test_that("com blocos, a receita copiada dá o mesmo resultado", {
  dbc   <- dados_dbc()
  saida <- capture.output(
    resultado <- comparar_medias(dbc, resposta = ganho_g, grupos = racao,
                                 blocos = tanque, mostrar_codigo = TRUE)
  )
  copia <- rodar_receita_copiada(receita_mostrada(saida), list(dbc = dbc))

  expect_equal(copia$anova, resultado$anova)
  expect_equal(copia$resumo, resultado$resumo)
})

test_that("com dois tratamentos em blocos, a análise continua a ANOVA", {
  dbc <- dados_dbc()
  dois <- dbc[is.element(dbc$racao, c("R1", "R5")), ]
  resultado <- comparar_medias(dois, resposta = ganho_g, grupos = racao, blocos = tanque)

  expect_equal(resultado$nomes$analise, "anova_blocos")
  expect_equal(nrow(resultado$pares), 1)
})

test_that("uma parcela perdida sai da análise e é contada", {
  dbc <- dados_dbc()
  dbc$ganho_g[3] <- NA
  resultado <- comparar_medias(dbc, resposta = ganho_g, grupos = racao, blocos = tanque)

  expect_equal(resultado$amostra$excluidas, 1)
  expect_match(escrever_resultados(resultado)$amostra, "bloco")
})


# DQL ------------------------------------------------------------------------------

test_that("com linhas e colunas, a ANOVA é a do quadrado latino", {
  dql       <- dados_dql()
  resultado <- comparar_medias(dql, resposta = peso_g, grupos = racao,
                               linhas = linha, colunas = coluna)

  expect_equal(resultado$nomes$delineamento, "dql")
  referencia <- summary(aov(peso_g ~ linha + coluna + racao, data = dql))[[1]]
  expect_equal(resultado$anova$fonte, c("linha", "coluna", "racao", "Resíduos"))
  expect_equal(resultado$anova$f[1:3], unname(referencia$`F value`[1:3]))

  textos <- escrever_resultados(resultado)
  expect_match(textos$teste, "as linhas e as colunas")
  expect_equal(exibir_teste(resultado)$body$dataset$Fonte,
               c("Linhas", "Colunas", "racao", "Resíduo"))
})

test_that("as colunas do controle também podem vir entre aspas", {
  dql <- dados_dql()
  com_aspas <- comparar_medias(dql, resposta = "peso_g", grupos = "racao",
                               linhas = "linha", colunas = "coluna")
  sem_aspas <- comparar_medias(dql, resposta = peso_g, grupos = racao,
                               linhas = linha, colunas = coluna)
  expect_equal(com_aspas$anova, sem_aspas$anova)
})


# Escolhas recusadas, com mensagem em português ------------------------------------

test_that("controle local mal escolhido dá mensagem em português", {
  dbc <- dados_dbc()
  dql <- dados_dql()

  expect_error(comparar_medias(dql, peso_g, racao, linhas = linha),
               "precisa das duas colunas")
  expect_error(comparar_medias(dql, peso_g, racao, blocos = linha, linhas = linha,
                               colunas = coluna),
               "Escolha um controle local")
  expect_error(comparar_medias(dbc, ganho_g, racao, blocos = viveiro),
               "não encontrada")
  expect_error(comparar_medias(dbc, ganho_g, racao, blocos = racao),
               "colunas próprias")
  expect_error(comparar_medias(dbc, ganho_g, racao, blocos = tanque,
                               variancias_iguais = FALSE),
               "só a ANOVA clássica")
  expect_error(comparar_medias(dbc, ganho_g, racao, blocos = tanque,
                               alternativa = "maior"),
               "sempre bilateral")
})
