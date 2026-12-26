# Subamostras em comparar_medias(unidade = ), contra as contas do R comum.

antes_da_barragem <- subset(enobieta_baci, campanha == "2017-11")
no_reservatorio   <- subset(enobieta_baci, campanha == "2020-11")
salinidades       <- subset(whitefish_salinidade, dia == 252)

por_local <- function(dados, ...) {
  comparar_medias(dados, resposta = riqueza_taxons, grupos = condicao, unidade = local_id, ...)
}

test_that("equilibrado: as médias e o modelo misto dão o mesmo F, e as subamostras, outro", {
  r <- por_local(antes_da_barragem)

  medias <- aggregate(riqueza_taxons ~ condicao + local_id, data = antes_da_barragem, FUN = mean)
  comum  <- summary(aov(riqueza_taxons ~ condicao, data = medias))[[1]]
  misto  <- anova(nlme::lme(riqueza_taxons ~ condicao, random = ~ 1 | local_id,
                            data = antes_da_barragem))
  errado <- summary(aov(riqueza_taxons ~ condicao, data = antes_da_barragem))[[1]]

  expect_equal(r$nomes$analise, "subamostras")
  expect_equal(r$anova$f[1], comum$`F value`[1])
  expect_equal(r$anova$p[1], comum$`Pr(>F)`[1])
  expect_equal(r$caminhos$f, c(comum$`F value`[1], misto$`F-value`[2], errado$`F value`[1]))
  expect_equal(r$caminhos$f[1], r$caminhos$f[2], tolerance = 1e-5)
  expect_equal(r$caminhos$gl_residuos, c(6, 6, 38))
  expect_equal(r$resumo$n, c(4L, 4L))
  expect_equal(r$resumo$subamostras, c(20L, 20L))
  expect_true(r$amostra$equilibrado)
})

test_that("as variâncias e a correlação intraclasse batem com os quadrados médios", {
  r  <- por_local(antes_da_barragem)
  qm <- summary(aov(riqueza_taxons ~ condicao + local_id, data = antes_da_barragem))[[1]]$`Mean Sq`
  entre <- (qm[2] - qm[3]) / 5
  expect_equal(r$variancias$variancia, c(entre, qm[3]), tolerance = 1e-4)
  expect_equal(r$cci$valor, entre / (entre + qm[3]), tolerance = 1e-4)

  # O intervalo exato de Searle, com 5 subamostras por unidade.
  f <- qm[2] / qm[3] / qf(c(0.975, 0.025), 6, 32)
  expect_equal(c(r$cci$ic_inf, r$cci$ic_sup), (f - 1) / (f + 4))
})

test_that("com a variância entre unidades em zero, as médias seguem dando a conclusão", {
  r <- comparar_medias(no_reservatorio, resposta = shannon, grupos = condicao, unidade = local_id)
  expect_equal(r$cci$valor, 0)
  expect_equal(r$cci$ic_inf, 0)
  expect_equal(round(r$caminhos$f, 2), c(8.20, 7.24, 7.24))
  expect_equal(round(r$caminhos$p[1:2], 3), c(0.012, 0.016))

  medias <- aggregate(shannon ~ condicao + local_id, data = no_reservatorio, FUN = mean)
  tukey  <- TukeyHSD(aov(shannon ~ factor(condicao), data = medias))[[1]]
  expect_equal(r$pares$p_ajustado, unname(tukey[, "p adj"]))
  expect_equal(unname(r$resumo$letra), c("ab", "b", "a"))

  textos <- escrever_resultados(r)
  expect_match(textos$misto, "estimada em zero")
  expect_match(textos$correlacao, "não torna as subamostras independentes")
})

test_that("subamostras desiguais: cada unidade vale um voto, e as faltas são contadas", {
  r <- comparar_medias(salinidades, resposta = osmolaridade_total_mosm, grupos = salinidade_ppt,
                       unidade = id_tanque)
  expect_equal(round(r$caminhos$f[1:2], 2), c(1.77, 2.08))
  expect_equal(round(r$caminhos$p[1:2], 3), c(0.232, 0.187))
  expect_equal(c(r$amostra$total, r$amostra$usadas, r$amostra$unidades), c(30, 27, 11))
  expect_false(r$amostra$equilibrado)

  # O n típico do intervalo, pela esperança dos quadrados médios.
  n0 <- (27 - sum(tapply(r$unidades$subamostras^2, r$unidades$salinidade_ppt, sum) /
                    tapply(r$unidades$subamostras, r$unidades$salinidade_ppt, sum))) / 8
  qm <- summary(aov(osmolaridade_total_mosm ~ salinidade_ppt + factor(id_tanque), data = r$dados))[[1]]
  f  <- qm$`F value`[2] / qf(0.025, 8, 16)
  expect_equal(r$cci$ic_sup, (f - 1) / (f + n0 - 1))

  textos <- escrever_resultados(r)
  expect_match(textos$amostra, "de 2 a 3 por unidade")
  expect_match(textos$amostra, "3 linhas foram excluídas")
  expect_match(textos$misto, "números diferentes de subamostras")
})

test_that("as frases dizem quem é a réplica e onde está a pseudorreplicação", {
  textos <- escrever_resultados(por_local(antes_da_barragem, rotulo_unidade = "Local"))
  expect_match(textos$teste, "das médias por unidade não revelou")
  expect_match(textos$misto, "deu o mesmo resultado")
  expect_match(textos$pseudorreplicacao, "*F*(1, 38) = 16,87", fixed = TRUE)
  expect_match(textos$pseudorreplicacao, "8 unidades não sustentam")
  expect_match(textos$correlacao, "59% da variação")
  expect_match(textos$poder, "e não mais subamostras")
  expect_match(textos$nota_anova, "(Local): 8 unidades e 40 subamostras", fixed = TRUE)
  expect_no_match(textos$nota_anova, "*", fixed = TRUE)
})

test_that("quando os dois caminhos discordam, o alerta manda relatar os dois", {
  # Três locais por grupo com números muito diferentes de amostras.
  casos <- lapply(1:60, function(i) {
    set.seed(i)
    n <- c(1, 2, 12, 2, 10, 1)
    dados <- data.frame(rio   = rep(paste0("r", 1:6), n),
                        local = rep(c("a", "b"), c(15, 13)))
    dados$valor <- rnorm(28) + rep(rnorm(6, sd = 0.5), n) + (dados$local == "b") * 1.2
    dados
  })
  resultados <- lapply(casos, comparar_medias, resposta = valor, grupos = local, unidade = rio)
  opostos <- Filter(function(r) (r$caminhos$p[1] < 0.05) != (r$caminhos$p[2] < 0.05), resultados)
  expect_gt(length(opostos), 0)
  textos <- escrever_resultados(opostos[[1]])
  expect_match(textos$misto, "conclusão contrária")
  expect_match(textos$alerta, "Relate os dois")
  expect_match(textos$alerta, "muito desiguais")
})

test_that("com duas unidades por grupo, o Levene fica sem teste", {
  poucos <- subset(antes_da_barragem, is.element(local_id, c("C1", "C2", "I1", "I2")))
  r <- por_local(poucos)
  expect_true(is.na(r$pressupostos$p[2]))
  textos <- escrever_resultados(r)
  expect_match(textos$pressupostos, "pelo Levene: sem como testar")
  expect_match(textos$alerta, "só duas unidades")
})

test_that("efeito, tabelas, figuras e impressão funcionam", {
  r <- por_local(antes_da_barragem, rotulo_unidade = "Local")
  efeito <- medir_efeito(r)
  expect_equal(efeito$medida, c("η²", "ω²", "correlação intraclasse"))
  expect_equal(efeito$valor[1], r$anova$sq[1] / sum(r$anova$sq))
  expect_true(is.element("Subamostras", exibir_resumo(r)$col_keys))
  expect_s3_class(exibir_teste(r), "flextable")
  for (figura in list(grafico_medias(r), grafico_medias(r, mostrar_pontos = FALSE),
                      grafico_medias(r, angulo_rotulo = 90), grafico_boxplot(r),
                      grafico_pares(r), grafico_residuos(r), grafico_qq(r))) {
    expect_no_error(ggplot2::ggplot_build(figura))
  }
  expect_match(grafico_medias(r)$labels$subtitle, "média de cada unidade")
  expect_output(print(r), "8 unidades independentes (Local), com 40 subamostras", fixed = TRUE)
  expect_output(por_local(antes_da_barragem, mostrar_codigo = TRUE), "lme(riqueza_taxons ~ condicao",
                fixed = TRUE)
})

test_that("os erros dizem o que fazer", {
  dados <- data.frame(tanque = rep(1:6, each = 3), racao = rep(c("a", "b"), each = 9),
                      peso = c(5, 7, 6, 8, 9, 7, 4, 6, 5, 9, 8, 7, 10, 12, 11, 8, 9, 7))
  medir <- function(dados, ...) {
    comparar_medias(dados, resposta = peso, grupos = racao, unidade = tanque, ...)
  }

  # O tanque 1 de cada ração, com o mesmo código.
  repetido <- dados
  repetido$tanque <- rep(rep(1:3, each = 3), 2)
  expect_error(medir(repetido), "código único")

  expect_error(medir(subset(dados, tanque < 5)), "Só há uma unidade em: b")
  expect_error(medir(dados[!duplicated(dados$tanque), ]), "não há subamostras")
  iguais <- dados
  iguais$peso <- iguais$tanque
  expect_error(medir(iguais), "já é da unidade")
  expect_error(medir(dados, variancias_iguais = FALSE), "variancias_iguais")
  expect_error(medir(dados, alternativa = "maior"))
  expect_error(medir(subset(dados, racao == "a")), "dois grupos")
  expect_error(comparar_medias(dados, resposta = peso, grupos = racao, unidade = nao_existe),
               "Coluna não encontrada")
  expect_error(comparar_medias(dados, resposta = peso, grupos = racao, unidade = racao),
               "coluna própria")
  expect_error(comparar_medias(dados, resposta = peso, grupos = racao, rotulo_unidade = "Tanque"),
               "unidade =")
  expect_error(comparar_medias(dados, resposta = peso, grupos = racao, individuo = tanque,
                               unidade = tanque), "unidade")
})
