# relacionar_variaveis(grupos = ): uma reta por grupo, com os conjuntos da
# ClaRa; os números se conferem com lm(), anova() e emmeans.

ajustar <- function(conjunto, resposta, preditor, grupos, ...) {
  eval(bquote(relacionar_variaveis(as.data.frame(carregar_dados(.(conjunto))),
                                   resposta = .(as.name(resposta)), preditor = .(as.name(preditor)),
                                   grupos = .(as.name(grupos)), ...)))
}
siris     <- ajustar("crabs_morfometria", "largura_posterior_mm", "comprimento_carapaca_mm", "sexo",
                     rotulo_resposta = "Largura posterior (mm)",
                     rotulo_preditor = "Comprimento da carapaça (mm)", rotulo_grupos = "Sexo")
bicos     <- ajustar("pinguins", "comprimento_bico_mm", "massa_g", "especie",
                     rotulo_resposta = "Bico (mm)", rotulo_preditor = "Massa (g)",
                     rotulo_grupos = "Espécie")
abalones  <- ajustar("abalone_adultos", "diametro_mm", "comprimento_mm", "sexo")
nadadeira <- ajustar("pinguins", "massa_g", "comprimento_nadadeira_mm", "especie")
casos     <- list(siris, bicos, abalones, nadadeira)

test_that("os testes, o ajuste e as retas dão os números do R comum", {
  for (r in casos) {
    d  <- data.frame(y = r$dados[[r$nomes$resposta]], x = r$dados[[r$nomes$preditor]],
                     g = factor(r$dados[[r$nomes$grupos]]))
    uma <- lm(y ~ x, d); paralelas <- lm(y ~ x + g, d); livres <- lm(y ~ x * g, d)
    inclinacoes <- anova(paralelas, livres)
    alturas     <- anova(uma, paralelas)
    expect_equal(r$teste$f[1], inclinacoes$F[2])
    expect_equal(r$teste$p[1], inclinacoes$`Pr(>F)`[2])
    expect_equal(c(r$teste$gl[1], r$teste$gl_residuos[1]), c(inclinacoes$Df[2], inclinacoes$Res.Df[2]))
    if (nrow(r$teste) == 2) {
      expect_equal(r$teste$f[2], alturas$F[2])
      expect_equal(r$teste$p[2], alturas$`Pr(>F)`[2])
      expect_equal(r$teste$gl_residuos[2], alturas$Res.Df[2])
    }
    expect_equal(r$ajuste$r2, summary(livres)$r.squared)
    expect_equal(r$inclinacao_comum$estimativa, unname(coef(paralelas)["x"]))
    # Cada reta é a que o grupo teria sozinho; o intervalo vem do modelo conjunto.
    sozinhas <- sapply(split(d, d$g), function(p) c(coef(lm(y ~ x, p)), summary(lm(y ~ x, p))$r.squared))
    expect_equal(unname(r$retas$intercepto), unname(sozinhas[1, ]))
    expect_equal(r$retas$inclinacao, unname(sozinhas[2, ]))
    expect_equal(r$retas$r2, unname(sozinhas[3, ]))
    tendencias <- as.data.frame(emmeans::emtrends(livres, ~ g, var = "x"))
    expect_equal(r$retas$ic_inf, tendencias$lower.CL)
    expect_equal(r$retas$ic_sup, tendencias$upper.CL)
    expect_equal(r$pressupostos$p[r$pressupostos$teste == "Shapiro-Wilk"],
                 shapiro.test(residuals(livres))$p.value)
  }
})

test_that("as três conclusões saem dos dois testes", {
  expect_equal(vapply(casos, function(r) r$conclusao, ""),
               c("inclinacoes_diferentes", "paralelas", "uma_reta", "inclinacoes_diferentes"))
  # As alturas só se comparam quando as inclinações não diferem.
  expect_equal(vapply(casos, function(r) nrow(r$teste), 1L), c(1L, 2L, 2L, 1L))
  expect_s3_class(siris, "clara_regressao")
  expect_equal(siris$nomes$analise, "regressao_grupos")
})

test_that("as letras e os pares de Tukey dizem quais inclinações diferem", {
  expect_equal(unname(nadadeira$retas$letra), c("b", "b", "a"))
  expect_equal(unname(bicos$retas$letra), c("a", "a", "a"))
  livres <- lm(massa_g ~ comprimento_nadadeira_mm * especie, nadadeira$dados)
  pares  <- as.data.frame(pairs(emmeans::emtrends(livres, ~ especie, var = "comprimento_nadadeira_mm")))
  expect_equal(nadadeira$pares$p_ajustado, pares$p.value)
  expect_equal(nadadeira$pares$diferenca, pares$estimate)
})

test_that("as frases dizem a conclusão e a relação com a ANCOVA", {
  textos <- lapply(casos, escrever_resultados)
  expect_match(textos[[1]]$teste, "as inclinações das retas diferiram", fixed = TRUE)
  expect_match(textos[[1]]$proximo_passo, "não cabe resumi-la numa diferença só", fixed = TRUE)
  expect_match(textos[[2]]$teste, "retas paralelas descrevem os grupos", fixed = TRUE)
  expect_match(textos[[2]]$teste, "a de Chinstrap, 9,92 acima da mais baixa, a de Adelie.", fixed = TRUE)
  expect_match(textos[[2]]$proximo_passo, "ANCOVA), que supõe retas paralelas", fixed = TRUE)
  expect_match(textos[[2]]$poder, "não prova que as inclinações sejam iguais")
  expect_match(textos[[3]]$teste, "uma reta só descreve os grupos", fixed = TRUE)
  expect_match(textos[[3]]$proximo_passo, "regressão linear simples", fixed = TRUE)
  expect_match(textos[[4]]$comparacoes, "Adelie e Gentoo", fixed = TRUE)
  expect_equal(textos[[1]]$poder, "")
  todos <- unlist(textos)
  expect_false(any(grepl("<<|\\bNA\\b", todos)))
  expect_false(any(grepl("-0,0+\\b", todos)))
  expect_match(textos[[3]]$efeito, "η² parcial < 0,001", fixed = TRUE)
})

test_that("uma inclinação pequena ganha casas, também na reta única", {
  expect_match(escrever_resultados(bicos)$equacao, "0,0032 × Massa (g)", fixed = TRUE)
  expect_match(exibir_resumo(bicos)$body$dataset[["Inclinação"]][1], "0,0032", fixed = TRUE)
  simples <- relacionar_variaveis(as.data.frame(carregar_dados("pinguins")),
                                  resposta = comprimento_bico_mm, preditor = massa_g)
  expect_match(escrever_resultados(simples)$equacao, "0,0041", fixed = TRUE)
})

test_that("efeito, tabelas e figuras servem às retas por grupo", {
  efeito <- medir_efeito(bicos)
  expect_equal(efeito$medida, c("R²", "η² parcial das inclinações", "η² parcial das alturas"))
  expect_equal(efeito$valor[2], effectsize::F_to_eta2(bicos$teste$f[1], 2, 336)$Eta2_partial)
  expect_equal(nrow(exibir_teste(siris)$body$dataset), 1)
  expect_equal(nrow(exibir_teste(bicos)$body$dataset), 2)
  expect_equal(nrow(exibir_resumo(bicos, nota = "Nota.")$body$dataset), 3)
  expect_true("Espécie" %in% exibir_resumo(bicos)$col_keys)
  for (figura in list(grafico_reta(siris), grafico_residuos(siris), grafico_qq(siris),
                      grafico_reta(bicos, mostrar_faixa = FALSE, mostrar_equacao = FALSE))) {
    expect_s3_class(figura, "ggplot")
    expect_no_error(ggplot2::ggplotGrob(figura))
  }
  expect_error(grafico_reta(siris, colorir_por = sexo), "a cor já é a do grupo")
  expect_output(print(bicos), "comparar_medias_ajustadas(resposta = comprimento_bico_mm", fixed = TRUE)
})

test_that("os dados que não permitem uma reta por grupo são explicados", {
  base <- data.frame(y = c(1, 2.1, 2.9, 4.2, 5, 6.3), x = 1:6, g = rep(c("a", "b"), each = 3))
  tentar <- function(d) relacionar_variaveis(d, resposta = y, preditor = x, grupos = g)
  expect_error(tentar(transform(base, g = "a")), "pelo menos dois grupos")
  expect_error(tentar(transform(base, g = c("a", "a", "a", "a", "b", "b"))), "pelo menos 3")
  expect_error(tentar(transform(base, x = c(1, 1, 1, 4, 5, 6))), "um valor só do preditor")
  expect_error(tentar(transform(base, g = rep(c("a - 1", "b"), each = 3))), "traço entre espaços")
  expect_error(relacionar_variaveis(base, resposta = y, preditor = x, grupos = x), "coluna própria")
  expect_error(relacionar_variaveis(base, resposta = y, preditor = x, grupos = sexo), "não encontrada")
  expect_error(relacionar_variaveis(base, resposta = y, preditor = x, rotulo_grupos = "G"), "grupos =")
  # Grupos medidos em faixas separadas: o alerta avisa que comparar é extrapolar.
  set.seed(8)
  separados <- data.frame(x = c(1:10, 21:30), g = rep(c("a", "b"), each = 10))
  separados$y <- separados$x + rnorm(20)
  expect_match(escrever_resultados(tentar(separados))$alerta, "não têm uma faixa de x comum")
})

test_that("faltas ficam fora e são contadas; a confiança muda o intervalo", {
  dados <- as.data.frame(carregar_dados("crabs_morfometria"))
  dados$sexo[2] <- NA
  dados$largura_posterior_mm[5] <- NA
  r <- relacionar_variaveis(dados, resposta = largura_posterior_mm, preditor = comprimento_carapaca_mm,
                            grupos = sexo, confianca = 0.90)
  expect_equal(r$amostra$excluidas, 2)
  expect_false(any(r$dados$linha_da_base %in% c(2, 5)))
  expect_match(escrever_resultados(r)$teste, "IC 90%", fixed = TRUE)
  expect_equal(r$retas$ic_inf, as.data.frame(emmeans::emtrends(
    lm(largura_posterior_mm ~ comprimento_carapaca_mm * sexo, dados), ~ sexo,
    var = "comprimento_carapaca_mm", level = 0.90))$lower.CL)
})

test_that("o código mostrado roda sozinho, sem a ClaRa, e dá o mesmo resultado", {
  siris_base <- as.data.frame(carregar_dados("crabs_morfometria"))
  pinguins   <- as.data.frame(carregar_dados("pinguins"))
  saidas <- list(
    capture.output(relacionar_variaveis(siris_base, resposta = largura_posterior_mm,
                                        preditor = comprimento_carapaca_mm, grupos = sexo,
                                        avaliar_autocorrelacao = TRUE, mostrar_codigo = TRUE)),
    capture.output(relacionar_variaveis(pinguins, resposta = comprimento_bico_mm,
                                        preditor = massa_g, grupos = especie, mostrar_codigo = TRUE)))
  for (i in 1:2) {
    copia  <- rodar_receita_copiada(receita_mostrada(saidas[[i]]),
                                    list(siris_base = siris_base, pinguins = pinguins))
    resultado <- list(siris, bicos)[[i]]
    expect_equal(copia$teste, resultado$teste)
    expect_equal(copia$retas, resultado$retas)
    for (funcao in list(grafico_reta, grafico_residuos, grafico_qq, medir_efeito,
                        escrever_resultados, exibir_teste, exibir_resumo)) {
      saida <- capture.output(funcao(resultado, mostrar_codigo = TRUE))
      expect_no_error(rodar_receita_copiada(receita_mostrada(saida), list(resultado = resultado)))
    }
  }
})
