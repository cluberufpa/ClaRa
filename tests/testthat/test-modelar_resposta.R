# modelar_resposta(): a regressão linear múltipla, com os conjuntos da ClaRa; os
# números se conferem com lm(), drop1(), car e effectsize.

pinguins <- as.data.frame(carregar_dados("pinguins"))
medidas  <- c("comprimento_nadadeira_mm", "comprimento_bico_mm", "profundidade_bico_mm")
completos <- pinguins[complete.cases(pinguins[c("massa_g", medidas, "especie")]), ]
com_especie <- pinguins |>
  modelar_resposta(resposta   = massa_g,
                   preditores = c(comprimento_nadadeira_mm, comprimento_bico_mm, profundidade_bico_mm, especie),
                   referencia = c(especie = "Gentoo"),
                   rotulo_resposta = "Massa (g)", rotulos = c(especie = "Espécie"))
camarao <- carregar_dados("camarao_vannamei_biometria") |>
  modelar_resposta(resposta = peso_g, preditores = c(comprimento_cm, cefalotorax_cm))
abalone <- carregar_dados("abalone_adultos") |>
  modelar_resposta(peso_carne_g, c(comprimento_mm, diametro_mm, altura_mm))
barbo <- carregar_dados("morfometria_barbo") |>
  modelar_resposta(altura_maxima_corpo, c(distancia_dorsal_pelvica, comprimento_cabeca,
                                          diametro_horizontal_olho, comprimento_pre_anal))

test_that("os coeficientes, o ajuste e o teste de cada preditor são os do R comum", {
  completos$especie <- relevel(factor(completos$especie), ref = "Gentoo")
  m <- lm(massa_g ~ comprimento_nadadeira_mm + comprimento_bico_mm + profundidade_bico_mm + especie, completos)
  s <- summary(m)
  expect_equal(com_especie$coeficientes$estimativa, unname(coef(m)))
  expect_equal(com_especie$coeficientes$p, unname(s$coefficients[, 4]))
  expect_equal(com_especie$coeficientes$ic_sup, unname(confint(m)[, 2]))
  expect_equal(com_especie$coeficientes$categoria, c("", "", "", "", "Adelie", "Chinstrap"))
  expect_equal(com_especie$ajuste$r2_ajustado, s$adj.r.squared)
  expect_equal(com_especie$ajuste$f, unname(s$fstatistic[1]))
  a <- car::Anova(m)
  expect_equal(com_especie$preditores$f, a$`F value`[1:4])
  expect_equal(com_especie$preditores$p, a$`Pr(>F)`[1:4])
  expect_equal(com_especie$preditores$r2_parcial,
               effectsize::eta_squared(a, partial = TRUE)$Eta2_partial, tolerance = 1e-6)
  v <- car::vif(m)
  expect_equal(com_especie$preditores$gvif, unname(v[, 1]))
  expect_equal(com_especie$preditores$vif, unname(v[, 3]^2))
  expect_equal(com_especie$amostra$excluidas, 2L)
})

test_that("o padronizado é o coeficiente do modelo com tudo em desvios padrão", {
  z <- as.data.frame(scale(barbo$dados[c("altura_maxima_corpo", barbo$nomes$numericos)]))
  expect_equal(barbo$coeficientes$padronizado[-1], unname(coef(lm(altura_maxima_corpo ~ ., z))[-1]))
  expect_true(all(is.na(com_especie$coeficientes$padronizado[c(1, 5, 6)])))
})

test_that("os caminhos trazem o preditor sozinho, o p robusto e o modelo sem a linha de maior Cook", {
  d <- camarao$dados
  m <- lm(peso_g ~ comprimento_cm + cefalotorax_cm, d)
  expect_equal(camarao$caminhos$sozinho[2], unname(coef(lm(peso_g ~ cefalotorax_cm, d))[2]))
  robusto <- sqrt(diag(car::hccm(m, type = "hc3")))
  expect_equal(camarao$caminhos$p_robusto, unname(2 * pt(-abs(coef(m) / robusto), 145))[-1])
  expect_equal(camarao$influencia$linha_da_base[1], 65L)
  expect_equal(unname(camarao$influencia$cook[1]), max(cooks.distance(m)))
  sem <- lm(peso_g ~ comprimento_cm + cefalotorax_cm, d[d$linha_da_base != 65, ])
  expect_equal(camarao$caminhos$sem_a_linha, unname(coef(sem)[-1]))
  textos <- escrever_resultados(camarao)
  expect_match(textos$influencia, "A linha 65 pesa muito")
  expect_match(textos$sintese, "depende da linha 65")
  expect_match(textos$alerta, "a conclusão mudou em cefalotorax_cm")
})

test_that("a comparação traz o AIC sem cada preditor, e nada é retirado", {
  m <- lm(altura_maxima_corpo ~ distancia_dorsal_pelvica + comprimento_cabeca + diametro_horizontal_olho +
            comprimento_pre_anal, barbo$dados)
  expect_equal(barbo$comparacao$aic[1], AIC(m))
  expect_equal(barbo$comparacao$aic[4], AIC(update(m, . ~ . - diametro_horizontal_olho)))
  expect_equal(nrow(barbo$coeficientes), 5L)
  textos <- escrever_resultados(barbo)
  expect_match(textos$selecao, "sem diametro_horizontal_olho teve AIC 1,9 menor, um empate")
  expect_match(textos$sem_evidencia, "comprimento_pre_anal (*p* = 0,060)", fixed = TRUE)
})

test_that("a colinearidade alta é dita, com o par e o que fazer", {
  textos <- escrever_resultados(abalone)
  expect_match(textos$colinearidade, "colinearidade alta")
  expect_match(textos$colinearidade, "comprimento_mm e diametro_mm (*r* = 0,97)", fixed = TRUE)
  expect_match(textos$sintese, "não devem ser lidos um a um")
  expect_match(escrever_resultados(barbo)$colinearidade, "A colinearidade não preocupa")
})

test_that("os pressupostos são os testes do car e do R", {
  m <- barbo$modelo
  expect_equal(barbo$pressupostos$p[2], shapiro.test(residuals(m))$p.value)
  d <- barbo$dados
  d$ajustado2 <- fitted(m)^2
  curva <- summary(lm(update(formula(m), . ~ . + ajustado2), d))$coefficients["ajustado2", 3]
  expect_equal(barbo$pressupostos$estatistica[1], curva^2)
  com_ordem <- carregar_dados("solha_baltico_2008_t4") |>
    modelar_resposta(log_cpue_g, c(oxigenio_dissolvido_mg_l, profundidade_m), avaliar_autocorrelacao = TRUE)
  expect_equal(com_ordem$pressupostos$teste[4], "Durbin-Watson")
})

test_that("as funções para qualquer análise servem ao modelo", {
  efeito <- medir_efeito(com_especie)
  expect_equal(efeito$valor[1], com_especie$ajuste$r2)
  expect_equal(efeito$valor[-1], com_especie$preditores$r2_parcial)
  textos <- escrever_resultados(com_especie)
  expect_match(textos$coeficientes, "em Espécie Adelie, ficou 934,89 abaixo de Gentoo, a referência")
  expect_match(textos$nota_tabela, "Categoria de referência: Espécie, Gentoo.", fixed = TRUE)
  tabela <- exibir_teste(com_especie, nota = textos$nota_tabela)
  expect_s3_class(tabela, "flextable")
  expect_equal(tabela$body$dataset$Termo[5], "Espécie: Adelie")
  expect_equal(exibir_resumo(com_especie)$body$dataset$Preditor[1], "Espécie")
  expect_s3_class(grafico_residuos(com_especie), "ggplot")
  expect_s3_class(grafico_qq(com_especie), "ggplot")
  expect_output(print(com_especie), "Regressão linear múltipla")
  expect_error(grafico_reta(com_especie), "grafico_dispersao")
})

test_that("os painéis mostram a reta do modelo com os outros na média", {
  g <- grafico_dispersao(com_especie, colorir_por = especie)
  expect_equal(nlevels(g$data$painel), 3L)
  linhas <- g$layers[[2]]$data
  # A faixa é a do predict() com as outras colunas do modelo na média.
  m <- com_especie$modelo
  X <- colMeans(model.matrix(m)); X[2] <- 172
  ep <- sqrt(drop(t(X) %*% vcov(m) %*% X))
  expect_equal(unname(linhas$y[1]), sum(X * coef(m)))
  expect_equal(unname(linhas$margem[1]), qt(0.975, 336) * ep)
  expect_error(grafico_dispersao(com_especie, rotulo_x = "x"), "rotulos")
  expect_no_error(ggplot2::ggplot_build(grafico_dispersao(barbo, mostrar_coeficiente = FALSE,
                                                         mostrar_faixa = FALSE, cores = "cinza")))
})

test_that("o código mostrado roda sozinho", {
  codigo <- capture.output(modelar_resposta(pinguins, massa_g, c(comprimento_nadadeira_mm, especie),
                                            referencia = c(especie = "Adelie"), mostrar_codigo = TRUE))
  codigo <- codigo[seq_len(which(grepl("^# -{20,}", codigo))[1])]
  ambiente <- new.env(parent = globalenv())
  ambiente$pinguins <- pinguins
  suppressMessages(suppressWarnings(
    refeito <- eval(parse(text = codigo, encoding = "UTF-8"), ambiente)))
  expect_equal(refeito$ajuste$gl_modelo, 3L)
})

test_that("o que não serve é recusado, com o que fazer", {
  d <- transform(completos, soma = comprimento_nadadeira_mm + comprimento_bico_mm, fixa = 1,
                 codigo = paste0("p", seq_len(nrow(completos))), maduro = rep(0:1, length.out = nrow(completos)))
  expect_error(modelar_resposta(d, massa_g, comprimento_bico_mm), "relacionar_variaveis")
  expect_error(modelar_resposta(d, massa_g, c(comprimento_nadadeira_mm, comprimento_bico_mm, soma)), "soma já está inteiro")
  expect_error(modelar_resposta(d, massa_g, c(comprimento_bico_mm, fixa)), "um valor só")
  expect_error(modelar_resposta(d, massa_g, c(comprimento_bico_mm, codigo), referencia = c(codigo = "p1")), "categorias")
  expect_error(modelar_resposta(d, massa_g, c(comprimento_bico_mm, especie)), "Escreva a categoria de referência")
  expect_error(modelar_resposta(d, massa_g, c(comprimento_bico_mm, especie), referencia = c(especie = "Rei")), "não é uma categoria")
  expect_error(modelar_resposta(d, massa_g, c(comprimento_bico_mm, profundidade_bico_mm), referencia = c(sexo = "a")), "todos são numéricos")
  expect_error(modelar_resposta(d, massa_g, c(massa_g, comprimento_bico_mm)), "não pode estar entre")
  expect_error(modelar_resposta(d, maduro, c(massa_g, comprimento_bico_mm)), "prever_ocorrencia")
  expect_error(modelar_resposta(d, massa_g, c(especie, ilha), referencia = c(especie = "Adelie", ilha = "Dream")), "comparar_fatores")
  expect_error(modelar_resposta(d[1:6, ], massa_g, c(comprimento_nadadeira_mm, comprimento_bico_mm, profundidade_bico_mm)), "pede 4 coeficientes")
})
