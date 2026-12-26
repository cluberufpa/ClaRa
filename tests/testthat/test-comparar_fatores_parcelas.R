# Parcelas subdivididas em comparar_fatores(parcela = ), contra o R comum.

verao   <- subset(recifes_ostras_heatmap, estacao == "verão" & ano == 2021)
inverno <- subset(recifes_ostras_heatmap, estacao == "inverno" & ano == 2020 & sitio != "OP-CR")

# Os recifes com as três zonas contadas: 21 dos 33 do verão.
completos <- verao[ave(rep(1, nrow(verao)), verao$id_recife, FUN = sum) == 3, ]

por_recife <- function(dados, ...) {
  comparar_fatores(dados, resposta = riqueza_especies_zona, fator_a = sitio,
                   fator_b = zona_recife, parcela = id_recife, ...)
}

# Um valor por local e período: a média das amostras de cada campanha.
barragem <- function() {
  aggregate(riqueza_taxons ~ local_id + condicao + periodo, data = droplevels(subset(enobieta_baci, baci_elegivel)), FUN = mean)
}
por_local <- function(dados, ...) {
  comparar_fatores(dados, resposta = riqueza_taxons, fator_a = condicao, fator_b = periodo,
                   parcela = local_id, ...)
}

# Rações em tanques, duas densidades por tanque, quatro blocos: dados simulados.
em_blocos <- function(densidades = c("baixa", "alta")) {
  set.seed(7)
  d <- expand.grid(densidade = densidades, racao = c("A", "B", "C"), bloco = 1:4,
                   stringsAsFactors = FALSE)
  d$tanque <- paste0("B", d$bloco, d$racao)
  d$ganho  <- 20 + 2 * d$bloco + rep(rnorm(12, sd = 2), each = length(densidades)) +
    4 * (d$racao == "C") - 3 * (d$densidade == "alta") + rnorm(nrow(d))
  d
}
por_tanque <- function(dados, ...) {
  comparar_fatores(dados, resposta = ganho, fator_a = racao, fator_b = densidade,
                   parcela = tanque, blocos = bloco, ...)
}


# Os números -------------------------------------------------------------------

test_that("com interação: o aov com Error e o modelo misto dão os mesmos F", {
  r <- por_recife(completos)
  expect_equal(r$nomes$analise, "parcelas_subdivididas")
  expect_equal(r$anova$fonte, c("sitio", "Erro entre parcelas", "zona_recife",
                                "sitio:zona_recife", "Erro entre subparcelas"))

  comum <- summary(aov(riqueza_especies_zona ~ sitio * zona_recife + Error(factor(id_recife)),
                       data = completos))
  expect_equal(r$anova$f[1], comum[[1]][[1]]$`F value`[1])
  expect_equal(r$anova$f[3:4], comum[[2]][[1]]$`F value`[1:2])
  expect_equal(round(r$caminhos$f[1:3], 2), c(45.62, 21.11, 4.92))
  expect_equal(r$caminhos$gl_erro[1:3], c(18, 36, 36))
  expect_equal(r$caminhos$f[4:6], r$caminhos$f[1:3], tolerance = 1e-5)

  unico <- anova(lm(riqueza_especies_zona ~ sitio * zona_recife, data = completos))
  expect_equal(r$caminhos$f[7:9], unico$`F value`[1:3])
  expect_true(r$interacao_significativa)
})

test_that("sem interação: cada fator vai com o seu erro", {
  r <- por_recife(inverno)
  expect_false(r$interacao_significativa)
  expect_equal(round(r$caminhos$f[1:3], 2), c(14.87, 11.48, 1.60))

  # Com dois sítios, o Tukey entre eles é o próprio F do erro entre parcelas.
  do_sitio <- r$pares[r$pares$fator == "sitio", ]
  expect_equal(do_sitio$p_ajustado, r$anova$p[1])
  expect_equal(sort(unique(r$principais$fator)), c("sitio", "zona_recife"))
})

test_that("na barragem, o erro único acharia um efeito que os locais não sustentam", {
  r <- por_local(barragem())
  expect_equal(round(r$caminhos$f[c(1, 7)], 2), c(3.67, 6.07))
  expect_equal(round(r$caminhos$p[c(1, 7)], 3), c(0.104, 0.024))
  expect_match(escrever_resultados(r)$erro_unico, "8 parcelas não sustentam")
})

test_that("com blocos, batem os números publicados da aveia de Yates (1935)", {
  aveia <- as.data.frame(nlme::Oats)
  aveia$talhao <- paste(aveia$Block, aveia$Variety)
  r <- comparar_fatores(aveia, resposta = yield, fator_a = Variety, fator_b = nitro,
                        parcela = talhao, blocos = Block)
  expect_equal(r$anova$fonte[1], "Block")
  expect_equal(round(r$caminhos$f[1:3], 3), c(1.485, 37.686, 0.303))
  expect_equal(r$caminhos$gl_erro[1:3], c(10, 45, 45))
  expect_equal(r$caminhos$f[4:6], r$caminhos$f[1:3], tolerance = 1e-4)
})

test_that("o Tukey usa o erro certo em cada comparação, também no desdobramento", {
  r     <- por_recife(completos)
  dados <- transform(completos, sitio = factor(sitio), zona_recife = factor(zona_recife),
                     id_recife = factor(id_recife))
  misto <- nlme::lme(riqueza_especies_zona ~ sitio * zona_recife, random = ~ 1 | id_recife,
                     data = dados)
  medias <- emmeans::emmeans(misto, ~ sitio * zona_recife)
  ep <- function(...) unique(round(summary(pairs(medias, ...))$SE, 5))

  # O erro-padrão sai da largura do intervalo de Tukey (três médias).
  ep_do_par <- function(fator, gl) {
    p <- r$pares[r$pares$fator == fator, ]
    unique(round((p$ic_sup - p$ic_inf) / 2 / (qtukey(0.95, 3, gl) / sqrt(2)), 5))
  }
  expect_equal(ep_do_par("sitio", r$erros$gl[3]), ep(by = "zona_recife"), tolerance = 1e-4)
  expect_equal(ep_do_par("zona_recife", r$erros$gl[2]), ep(by = "sitio"), tolerance = 1e-4)
  expect_gt(mean(ep(by = "zona_recife")), mean(ep(by = "sitio")))
})

test_that("com blocos e parcela perdida, as médias e o erro-padrão são os do modelo", {
  d <- em_blocos()[-3, ]
  r <- por_tanque(d)
  expect_equal(c(r$amostra$parcelas, r$amostra$parcelas_excluidas), c(11, 1))
  expect_equal(as.character(r$incompletas$tanque), d$tanque[3])

  completo <- r$dados
  medias   <- aggregate(ganho ~ racao + bloco + tanque, data = completo, FUN = mean)
  esperado <- summary(emmeans::emmeans(lm(ganho ~ bloco + racao, data = medias), "racao"))
  obtido   <- r$principais[r$principais$fator == "racao", ]
  expect_equal(obtido$media, esperado$emmean)
  expect_equal(obtido$ic_inf, esperado$lower.CL)
  expect_match(escrever_resultados(r)$misto, "aproveita também as parcelas incompletas")
})

test_that("a esfericidade e o p corrigido batem com o anova.mlm", {
  r     <- por_recife(completos)
  largo <- reshape(completos[c("id_recife", "sitio", "zona_recife", "riqueza_especies_zona")],
                   idvar = c("id_recife", "sitio"), timevar = "zona_recife", direction = "wide")
  modelo <- lm(as.matrix(largo[, 3:5]) ~ factor(largo$sitio))
  expect_equal(r$pressupostos$p[5], mauchly.test(modelo, X = ~ 1)$p.value)
  comum <- anova(modelo, X = ~ 1, test = "Spherical")
  expect_equal(r$esfericidade$p_corrigido, comum$`G-G Pr`[1:2], tolerance = 1e-6)
  expect_match(escrever_resultados(r)$alerta, "Greenhouse-Geisser")
})

test_that("os dois erros têm CV, e o Levene das subparcelas usa um valor por parcela", {
  r <- por_tanque(em_blocos())
  expect_equal(r$erros$cv[1:2], 100 * sqrt(r$erros$qm[1:2]) / mean(r$dados$ganho))

  dentro  <- r$residuos[r$residuos$erro == "entre subparcelas", ]
  desvios <- aggregate(abs(residuo) ~ tanque + racao, data = dentro, FUN = mean)
  esperado <- anova(lm(desvios[[3]] ~ desvios$racao))
  expect_equal(r$pressupostos$p[4], esperado$`Pr(>F)`[1])

  # Com duas subparcelas, não há esfericidade a conferir.
  expect_true(is.na(r$pressupostos$p[5]))
  expect_equal(r$esfericidade$epsilon, c(1, 1))
})

test_that("a receita copiada dá o mesmo resultado", {
  d     <- em_blocos()
  saida <- capture.output(r <- por_tanque(d, mostrar_codigo = TRUE))
  copia <- rodar_receita_copiada(receita_mostrada(saida), list(d = d, dados = d))
  expect_equal(copia$anova, r$anova)
  expect_equal(copia$pares, r$pares)
  expect_equal(copia$caminhos, r$caminhos)
})


# Textos, tabelas e figuras ----------------------------------------------------

test_that("as frases dizem que erro testa cada fator e quem ficou de fora", {
  textos <- escrever_resultados(por_recife(verao, rotulo_parcela = "Recife"))
  expect_match(textos$amostra, "21 parcelas (Recife)", fixed = TRUE)
  expect_match(textos$amostra, "12 parcelas não tinham todas as subparcelas")
  expect_match(textos$alerta, "Muitas parcelas ficaram de fora")
  expect_match(textos$teste, "erro entre parcelas")
  expect_match(textos$teste, "*F*(4, 36) = 4,92", fixed = TRUE)
  expect_match(textos$misto, "levou às mesmas conclusões")
  expect_match(escrever_resultados(por_recife(completos))$misto, "deu o mesmo resultado")
  expect_match(textos$comparacoes, "erro combinado")
  expect_match(textos$nota_anova, "% entre subparcelas", fixed = TRUE)
  expect_false(any(grepl("<<", unlist(textos), fixed = TRUE)))
})

test_that("efeito, tabelas, figuras e impressão funcionam", {
  for (r in list(por_recife(verao), por_local(barragem()), por_tanque(em_blocos()))) {
    efeito <- medir_efeito(r)
    certo  <- r$caminhos[1:3, ]
    expect_equal(efeito$valor[1:3], certo$f * certo$gl / (certo$f * certo$gl + certo$gl_erro))
    expect_true(all(efeito$valor[4:6] <= efeito$valor[1:3] + 1e-12))
    expect_s3_class(exibir_teste(r), "flextable")
    expect_s3_class(exibir_resumo(r), "flextable")
    for (figura in list(grafico_interacao(r), grafico_residuos(r), grafico_qq(r))) {
      expect_no_error(ggplot2::ggplot_build(figura))
    }
    expect_output(print(r), "ANOVA com dois erros")
  }
  fontes <- exibir_teste(por_tanque(em_blocos()))$body$dataset$Fonte
  expect_equal(fontes, c("Blocos", "racao", "Erro entre parcelas", "densidade",
                         "racao × densidade", "Erro entre subparcelas"))
})


# Os erros ---------------------------------------------------------------------

test_that("os erros dizem o que fazer", {
  d <- em_blocos()
  medir <- function(dados, ...) {
    comparar_fatores(dados, resposta = ganho, fator_a = racao, fator_b = densidade, ...)
  }
  expect_error(medir(d, parcela = nao_existe), "Coluna não encontrada")
  expect_error(medir(d, parcela = racao), "coluna própria")

  # O tanque 1 de cada ração, com o mesmo código.
  repetido <- transform(d, tanque = bloco)
  expect_error(medir(repetido, parcela = tanque), "código único")
  expect_error(comparar_fatores(d, resposta = ganho, fator_a = densidade, fator_b = racao,
                                parcela = tanque), "trocados")
  expect_error(medir(transform(d, tanque = seq_len(nrow(d))), parcela = tanque),
               "não há subparcelas")
  expect_error(medir(rbind(d, d[1, ]), parcela = tanque), "mesma subparcela")
  expect_error(medir(subset(d, racao != "A" | bloco == 1 | densidade == "baixa"), parcela = tanque),
               "pelo menos 2 parcelas completas")
  expect_error(medir(transform(d, bloco = seq_len(nrow(d)) %% 2), parcela = tanque,
                     blocos = bloco), "mais de um bloco")
  expect_error(medir(transform(d, ganho = match(tanque, tanque)), parcela = tanque),
               "dentro das parcelas")
})
