# modelar_curva(): as seis curvas, com os conjuntos da ClaRa; os números se conferem com lm(), nls() e confint().

ruffe    <- as.data.frame(carregar_dados("ruffe_biometria"))
cangulo  <- as.data.frame(carregar_dados("cangulo_crescimento"))
haemulon <- as.data.frame(carregar_dados("haemulon_crescimento"))
snapper  <- as.data.frame(carregar_dados("snapper_hg"))
secagem  <- as.data.frame(carregar_dados("secagem_bagre"))
platy    <- as.data.frame(carregar_dados("platycephalus_crescimento"))
# 1178 medidas de 34 peixes: não independentes. Um peixe só é o caso correto.
molinesias <- as.data.frame(carregar_dados("molinesias_crescimento"))
um_peixe   <- molinesias[molinesias$id_peixe == "m1_19", ]

peso <- ruffe |>
  modelar_curva(resposta = peso_g, preditor = comprimento_total_mm, curva = "potencia",
                referencia = 3, rotulo_resposta = "Peso (g)", rotulo_preditor = "Comprimento (mm)")
idade <- haemulon |>
  modelar_curva(resposta = comprimento_total_mm, preditor = idade_anos, curva = "von_bertalanffy",
                rotulo_resposta = "Comprimento (mm)", rotulo_preditor = "Idade (anos)")

test_that("a potência dá os números da reta dos logaritmos", {
  reta    <- lm(log(peso_g) ~ log(comprimento_total_mm), data = ruffe)
  limites <- unname(confint(reta))
  expect_equal(peso$coeficientes$estimativa, unname(c(exp(coef(reta)[1]), coef(reta)[2])))
  expect_equal(peso$coeficientes$ic_inf, c(exp(limites[1, 1]), limites[2, 1]))
  expect_equal(peso$coeficientes$ic_sup, c(exp(limites[1, 2]), limites[2, 2]))
  expect_equal(peso$ajuste$r2, summary(reta)$r.squared)
  expect_equal(peso$ajuste$fator_correcao, exp(summary(reta)$sigma^2 / 2))
  expect_equal(peso$amostra$excluidas, 2)
  expect_equal(peso$coeficientes$estimativa[2], 2.9225, tolerance = 1e-4)
  # Breusch-Pagan e Shapiro-Wilk, contra o car e o R.
  expect_equal(peso$pressupostos$p, c(shapiro.test(residuals(reta))$p.value, car::ncvTest(reta)$p))
  expect_equal(peso$pressupostos$estatistica[2], car::ncvTest(reta)$ChiSquare)
  expect_equal(peso$extremos$linha_da_base,
               as.integer(names(which(abs(rstandard(reta)) > 3))))
})

test_that("o teste de b contra 3 é o do car e o da reta com offset", {
  reta  <- lm(log(peso_g) ~ log(comprimento_total_mm), data = ruffe)
  teste <- car::linearHypothesis(reta, "log(comprimento_total_mm) = 3")
  expect_equal(peso$teste$p, teste$`Pr(>F)`[2])
  expect_equal(peso$teste$t^2, teste$F[2])
  deslocada <- lm(log(peso_g) ~ log(comprimento_total_mm) + offset(3 * log(comprimento_total_mm)),
                  data = ruffe)
  expect_equal(peso$teste$t, coef(summary(deslocada))[2, "t value"])
})

test_that("a nota da tabela não traz asteriscos, que o Word mostraria", {
  expect_match(escrever_resultados(peso)$nota_tabela, "testam se b difere de 3", fixed = TRUE)
  expect_no_match(escrever_resultados(peso)$nota_tabela, "*", fixed = TRUE)
  expect_match(escrever_resultados(peso)$amostra, "com o preditor de", fixed = TRUE)
})

test_that("o cangulo confere, e sem referência não há teste", {
  resultado <- cangulo |>
    modelar_curva(resposta = peso_medio_g, preditor = comprimento_cm, curva = "potencia")
  expect_equal(resultado$coeficientes$estimativa[2], 2.8589, tolerance = 1e-4)
  expect_null(resultado$teste)
  expect_equal(exibir_teste(resultado)$col_keys, c("Parâmetro", "Estimativa", "EP", "IC 95%"))
  expect_no_match(escrever_resultados(resultado)$nota_tabela, "testam")
})

test_that("a base derivada de uma espécie confere", {
  alfaro <- carregar_dados("peixes_neotropicais_biometria") |>
    dplyr::filter(especie == "Alfaro cultratus")
  resultado <- alfaro |>
    modelar_curva(resposta = peso_g, preditor = comprimento_padrao_mm, curva = "potencia", referencia = 3)
  reta <- lm(log(peso_g) ~ log(comprimento_padrao_mm), data = alfaro)
  expect_equal(resultado$ajuste$n, 101)
  expect_equal(resultado$coeficientes$estimativa[2], unname(coef(reta)[2]))
  expect_match(escrever_resultados(resultado)$teste, "alométrico positivo")
})

test_that("Von Bertalanffy dá os números do nls(), com o intervalo de perfil", {
  modelo  <- nls(comprimento_total_mm ~ linf * (1 - exp(-k * (idade_anos - t0))), data = haemulon,
                 start = list(linf = 320, k = 0.4, t0 = 0))
  limites <- suppressMessages(confint(modelo))
  expect_equal(idade$coeficientes$estimativa, unname(coef(modelo)), tolerance = 1e-4)
  expect_equal(idade$coeficientes$ic_inf, unname(limites[, 1]), tolerance = 1e-3)
  expect_equal(idade$coeficientes$ic_sup, unname(limites[, 2]), tolerance = 1e-3)
  expect_true(all(idade$coeficientes$ic_por == "perfil"))
  expect_equal(idade$ajuste$r2, 1 - deviance(modelo) /
                 sum((haemulon$comprimento_total_mm - mean(haemulon$comprimento_total_mm))^2))
  expect_match(escrever_resultados(idade)$alerta, "muito incerto")

  resultado <- snapper |>
    modelar_curva(resposta = comprimento_cm, preditor = idade_anos, curva = "von_bertalanffy")
  expect_equal(resultado$coeficientes$estimativa, c(61.670, 0.086907, -1.3631), tolerance = 1e-4)
})

test_that("a confiança pedida muda os intervalos e os textos", {
  noventa <- haemulon |>
    modelar_curva(resposta = comprimento_total_mm, preditor = idade_anos, curva = "von_bertalanffy",
                  confianca = 0.90)
  expect_gt(noventa$coeficientes$ic_inf[1], idade$coeficientes$ic_inf[1])
  expect_match(escrever_resultados(noventa)$teste, "IC 90%", fixed = TRUE)
  expect_true("IC 90%" %in% exibir_teste(noventa)$col_keys)
})

test_that("quando a curva não se ajusta, a mensagem diz o que falta nos dados", {
  ajustar <- function(x, y) modelar_curva(data.frame(x = x, y = y), resposta = y, preditor = x,
                                          curva = "von_bertalanffy")
  set.seed(1)
  x <- rep(1:10, each = 4)
  expect_error(ajustar(x, 5 + 3 * x + 0.05 * x^2 + rnorm(40, sd = 0.3)), "peixes mais velhos")
  expect_error(ajustar(x, 50 - 3 * x + rnorm(40, sd = 0.3)), "diminui quando o preditor aumenta")
  expect_error(ajustar(x, 60 * (1 - exp(-0.3 * (x + 0.5)))), "sem variação nenhuma")
  # O inglês do nls() nunca chega ao aluno.
  mensagem <- tryCatch(ajustar(x, 5 + 3 * x + rnorm(40, sd = 0.3)), error = conditionMessage)
  if (is.character(mensagem)) expect_no_match(mensagem, "gradient|step factor")
})

test_that("a figura usa grafico_dispersao(), com as partes pedidas", {
  for (resultado in list(peso, idade)) {
    figura <- grafico_dispersao(resultado)
    expect_no_warning(ggplot2::ggplot_build(figura))
    expect_length(figura$layers, 4)
    expect_length(grafico_dispersao(resultado, mostrar_faixa = FALSE)$layers, 3)
    expect_length(grafico_dispersao(resultado, mostrar_tendencia = FALSE,
                                    mostrar_coeficiente = FALSE)$layers, 1)
    expect_no_warning(ggplot2::ggplot_build(grafico_residuos(resultado)))
    expect_no_warning(ggplot2::ggplot_build(grafico_qq(resultado)))
  }
  figura <- grafico_dispersao(idade)
  expect_equal(figura$labels$x, "Idade (anos)")
  # A curva desenhada é a do modelo.
  curva <- figura$layers[[3]]$data
  expect_equal(curva$fit, as.numeric(predict(idade$modelo, newdata = curva["idade_anos"])))
})

test_that("a faixa da curva é a do intervalo de confiança do modelo", {
  curva   <- grafico_dispersao(peso)$layers[[2]]$data
  limites <- exp(predict(peso$modelo, newdata = curva["comprimento_total_mm"], interval = "confidence"))
  expect_equal(curva$lwr, unname(limites[, "lwr"]))
  # Método delta de Von Bertalanffy, contra as derivadas numéricas.
  curva <- grafico_dispersao(idade)$layers[[2]]$data
  p     <- coef(idade$modelo)
  f     <- function(p) p[1] * (1 - exp(-p[2] * (curva$idade_anos - p[3])))
  J     <- sapply(1:3, function(i) { d <- replace(numeric(3), i, 1e-5); (f(p + d) - f(p - d)) / 2e-5 })
  ep    <- sqrt(diag(J %*% vcov(idade$modelo) %*% t(J)))
  expect_equal(curva$upr - curva$fit, qt(0.975, 462) * ep, tolerance = 1e-5)
})

test_that("as frases e as tabelas servem às duas curvas", {
  textos <- escrever_resultados(peso)
  expect_match(textos$teste, "2,922 (IC 95%: 2,900 a 2,945), menor que 3", fixed = TRUE)
  expect_match(textos$teste, "alométrico negativo")
  expect_match(escrever_resultados(idade)$teste, "312,74 (IC 95%: 309,30 a 316,80)", fixed = TRUE)
  expect_false(any(grepl("<<", c(unlist(textos), unlist(escrever_resultados(idade))), fixed = TRUE)))
  expect_equal(exibir_teste(peso)$col_keys, c("Parâmetro", "Estimativa", "EP", "IC 95%", "t (b = 3)", "p"))
  expect_equal(nrow(exibir_teste(idade)$body$dataset), 3)
  expect_true("Pseudo-R²" %in% exibir_resumo(idade)$col_keys)

  # Fora do 3, as frases não falam em isometria.
  outra <- modelar_curva(cangulo, resposta = peso_medio_g, preditor = comprimento_cm,
                         curva = "potencia", referencia = 2.5)
  expect_match(escrever_resultados(outra)$teste, "maior que 2,5", fixed = TRUE)
  expect_no_match(escrever_resultados(outra)$teste, "métrico")
  expect_true("t (b = 2,5)" %in% exibir_teste(outra)$col_keys)
})

test_that("o código mostrado roda sozinho e dá o mesmo resultado", {
  casos <- list(
    potencia        = list(ruffe, "peso_g", "comprimento_total_mm"),
    von_bertalanffy = list(haemulon, "comprimento_total_mm", "idade_anos"),
    exponencial     = list(secagem, "energia_mj", "tempo_min"),
    logaritmica     = list(platy, "comprimento_cm", "idade_decimal"),
    polinomial      = list(cangulo, "peso_medio_g", "comprimento_cm"),
    logistica       = list(um_peixe, "comprimento_padrao_cm", "idade_dias"))
  for (curva in names(casos)) {
    dados <- casos[[curva]][[1]]
    saida <- capture.output(resultado <- modelar_curva(
      dados, resposta = !!casos[[curva]][[2]], preditor = !!casos[[curva]][[3]], curva = curva,
      grau = if (curva == "polinomial") 2,
      referencia = if (curva == "potencia") 3, mostrar_codigo = TRUE))
    copia <- rodar_receita_copiada(receita_mostrada(saida), list(dados = dados))
    for (parte in c("coeficientes", "teste", "vertice", "ajuste", "pressupostos"))
      expect_equal(copia[[parte]], resultado[[parte]])
    for (funcao in list(grafico_dispersao, grafico_residuos, grafico_qq, escrever_resultados,
                        exibir_teste, exibir_resumo)) {
      saida <- capture.output(funcao(resultado, mostrar_codigo = TRUE))
      expect_no_error(rodar_receita_copiada(receita_mostrada(saida), list(resultado = resultado)))
    }
  }
})

test_that("as mensagens explicam o que falta", {
  expect_error(modelar_curva(ruffe, resposta = peso_g, preditor = comprimento_total_mm),
               "Escreva qual curva ajustar")
  expect_error(modelar_curva(ruffe, resposta = peso_g, curva = "potencia"), "precisa da resposta e do preditor")
  expect_error(modelar_curva(ruffe, resposta = peso_g, preditor = comprimento_total_mm,
                             curva = "gompertz"), "aceita só")
  expect_error(modelar_curva(haemulon, resposta = comprimento_total_mm, preditor = idade_anos,
                             curva = "von_bertalanffy", referencia = 3), "Só a curva de potência")
  expect_error(modelar_curva(ruffe, resposta = nao_ha, preditor = comprimento_total_mm,
                             curva = "potencia"), "Coluna não encontrada")
  com_zero <- ruffe
  com_zero$peso_g[5] <- 0
  expect_error(modelar_curva(com_zero, resposta = peso_g, preditor = comprimento_total_mm,
                             curva = "potencia"), "não existe para zero")
  expect_error(medir_efeito(peso), "os próprios parâmetros")
  expect_error(grafico_reta(peso), "a figura é grafico_dispersao()", fixed = TRUE)
})

test_that("o console mostra os parâmetros e as partes", {
  saida <- capture.output(print(peso))
  expect_true(any(grepl("Curva de potência: Peso (g) em função de Comprimento (mm)", saida, fixed = TRUE)))
  expect_true(any(grepl("b difere de 3?", saida, fixed = TRUE)))
  expect_true(any(grepl("$teste", saida, fixed = TRUE)))
  expect_false(any(grepl("$teste", capture.output(print(idade)), fixed = TRUE)))
})

# As quatro curvas da sessão 7 --------------------------------------------------

energia <- secagem |>
  modelar_curva(resposta = energia_mj, preditor = tempo_min, curva = "exponencial",
                rotulo_resposta = "Energia (MJ)", rotulo_preditor = "Tempo (min)")
idade_ln <- platy |>
  modelar_curva(resposta = comprimento_cm, preditor = idade_decimal, curva = "logaritmica")
parabola <- cangulo |>
  modelar_curva(resposta = peso_medio_g, preditor = comprimento_cm, curva = "polinomial", grau = 2)
esse <- molinesias |>
  modelar_curva(resposta = comprimento_padrao_cm, preditor = idade_dias, curva = "logistica")

test_that("a exponencial é a reta do logaritmo da resposta", {
  reta    <- lm(log(energia_mj) ~ tempo_min, data = secagem)
  limites <- unname(confint(reta))
  expect_equal(energia$coeficientes$estimativa, unname(c(exp(coef(reta)[1]), coef(reta)[2])))
  expect_equal(energia$coeficientes$ic_inf, c(exp(limites[1, 1]), limites[2, 1]))
  expect_equal(energia$coeficientes$estimativa[2], 0.003935, tolerance = 1e-4)
  expect_equal(energia$ajuste$r2, summary(reta)$r.squared)
  expect_equal(energia$ajuste$fator_correcao, exp(summary(reta)$sigma^2 / 2))
  expect_match(escrever_resultados(energia)$teste, "aumenta 0,3943%. Nesse ritmo, dobra a cada 176,1", fixed = TRUE)
  # Uma resposta que cai: meia-vida, e o texto da figura no canto livre.
  massa <- modelar_curva(secagem, resposta = massa_peixe_kg, preditor = tempo_min, curva = "exponencial")
  expect_match(escrever_resultados(massa)$teste, "diminui .* cai à metade a cada")
  expect_equal(grafico_dispersao(massa)$layers[[4]]$aes_params$hjust, 1)
  expect_equal(grafico_dispersao(energia)$layers[[4]]$aes_params$hjust, 0)
})

test_that("a logarítmica é a reta em ln(x), na unidade da resposta", {
  reta <- lm(comprimento_cm ~ log(idade_decimal), data = platy)
  expect_equal(idade_ln$coeficientes$estimativa, unname(coef(reta)))
  expect_equal(idade_ln$coeficientes$estimativa, c(25.04, 8.65), tolerance = 1e-3)
  expect_equal(idade_ln$ajuste$r2, 0.737, tolerance = 1e-3)
  expect_equal(idade_ln$pressupostos$p, c(shapiro.test(residuals(reta))$p.value, car::ncvTest(reta)$p))
  # A mudança ao dobrar x é a diferença entre duas previsões.
  previsto <- predict(reta, newdata = data.frame(idade_decimal = c(3, 6)))
  expect_match(escrever_resultados(idade_ln)$teste,
               paste0("aumenta ", formatar_numero(unname(diff(previsto)))), fixed = TRUE)
})

test_that("a polinomial testa o termo de maior grau e acha o vértice", {
  modelo <- lm(peso_medio_g ~ comprimento_cm + I(comprimento_cm^2), data = cangulo)
  reta   <- lm(peso_medio_g ~ comprimento_cm, data = cangulo)
  expect_equal(parabola$coeficientes$estimativa, unname(coef(modelo)))
  expect_equal(parabola$ajuste$r2, 0.9987, tolerance = 1e-4)
  expect_equal(parabola$teste$p, anova(reta, modelo)$`Pr(>F)`[2])
  expect_equal(parabola$vertice$ep,
               car::deltaMethod(modelo, "-b1 / (2 * b2)", parameterNames = c("b0", "b1", "b2"))$SE)
  # O mínimo do cangulo fica na borda da faixa: não vai ao texto.
  expect_false(parabola$vertice$na_faixa)
  expect_no_match(escrever_resultados(parabola)$teste, "mínimo")

  # Dado inventado: uma dose com ponto ótimo, que nenhum conjunto cobre.
  set.seed(4)
  dose <- data.frame(proteina = rep(seq(20, 50, 5), each = 4))
  dose$ganho_g <- 60 - 0.08 * (dose$proteina - 36)^2 + rnorm(28, sd = 1)
  otimo <- modelar_curva(dose, resposta = ganho_g, preditor = proteina, curva = "polinomial", grau = 2)
  expect_equal(otimo$vertice$tipo, "máximo")
  expect_equal(otimo$vertice$preditor, 36, tolerance = 0.02)
  expect_equal(otimo$vertice$resposta,
               unname(predict(otimo$modelo, data.frame(proteina = otimo$vertice$preditor))))
  expect_match(escrever_resultados(otimo)$teste, "tem um máximo em proteina")

  cubica <- modelar_curva(dose, resposta = ganho_g, preditor = proteina, curva = "polinomial", grau = 3)
  expect_equal(cubica$coeficientes$parametro, c("a", "b", "c", "d"))
  expect_null(cubica$vertice)
  expect_equal(cubica$teste$p, unname(coef(summary(cubica$modelo))[4, 4]))
  expect_match(escrever_resultados(cubica)$alerta, "uma parábola")
})

test_that("a logística dá os números do nls() com SSlogis()", {
  modelo  <- nls(comprimento_padrao_cm ~ SSlogis(idade_dias, A, xm, escala), data = molinesias)
  p       <- unname(coef(modelo))
  limites <- unname(suppressMessages(confint(modelo)))
  expect_equal(esse$coeficientes$estimativa, c(p[1], 1 / p[3], p[2]), tolerance = 1e-5)
  expect_equal(esse$coeficientes$estimativa, c(4.32, 0.0224, 41.9), tolerance = 1e-3)
  expect_equal(esse$coeficientes$ic_inf[c(1, 3)], limites[1:2, 1], tolerance = 1e-3)
  expect_equal(esse$coeficientes$ic_sup[c(1, 3)], limites[1:2, 2], tolerance = 1e-3)
  expect_match(escrever_resultados(esse)$alerta, "não são independentes")

  # Um peixe só: os intervalos ficam bem mais largos.
  um <- modelar_curva(um_peixe, resposta = comprimento_padrao_cm, preditor = idade_dias, curva = "logistica")
  expect_equal(um$ajuste$n, 38)
  largura <- function(r) r$coeficientes$ic_sup - r$coeficientes$ic_inf
  expect_true(all(largura(um) > 2 * largura(esse)))

  # A faixa da figura, contra as derivadas numéricas.
  curva <- grafico_dispersao(um)$layers[[2]]$data
  q     <- coef(um$modelo)
  f     <- function(q) q[1] / (1 + exp(-q[2] * (curva$idade_dias - q[3])))
  J     <- sapply(1:3, function(i) { d <- replace(numeric(3), i, 1e-5); (f(q + d) - f(q - d)) / 2e-5 })
  ep    <- sqrt(diag(J %*% vcov(um$modelo) %*% t(J)))
  expect_equal(curva$fit, unname(f(q)))
  expect_equal(curva$upr - curva$fit, qt(0.975, 35) * ep, tolerance = 1e-4)
})

test_that("a logística que não se ajusta diz o que falta no S", {
  ajustar <- function(x, y) modelar_curva(data.frame(x = x, y = y), resposta = y, preditor = x,
                                          curva = "logistica")
  set.seed(1)
  x <- rep(1:10, each = 4)
  expect_error(ajustar(x, 50 - 3 * x + rnorm(40, sd = 0.3)), "diminui quando o preditor aumenta")
  expect_error(ajustar(x, 40 / (1 + exp(-0.9 * (x - 5)))), "sem variação nenhuma")
  # Uma exponencial pura não tem assíntota: ou a mensagem diz, ou o alerta.
  mensagem <- tryCatch(escrever_resultados(ajustar(x, 2 * exp(0.3 * x) + rnorm(40, sd = 0.2)))$alerta,
                       error = conditionMessage)
  expect_match(mensagem, "cada vez mais depressa|extrapolação|não definem|aproximados")
  expect_no_match(mensagem, "gradient|step factor")
})

test_that("as quatro curvas têm figura, frases e tabelas completas", {
  for (resultado in list(energia, idade_ln, parabola, esse)) {
    figura <- grafico_dispersao(resultado)
    expect_no_warning(ggplot2::ggplot_build(figura))
    expect_length(figura$layers, 4)
    expect_no_warning(ggplot2::ggplot_build(grafico_residuos(resultado)))
    expect_no_warning(ggplot2::ggplot_build(grafico_qq(resultado)))
    textos <- unlist(escrever_resultados(resultado))
    expect_false(any(grepl("<<|NA|NULL", textos)))
    expect_true(all(nzchar(textos)))
    expect_no_match(textos[["nota_tabela"]], "*", fixed = TRUE)
    expect_equal(nrow(exibir_teste(resultado)$body$dataset), nrow(resultado$coeficientes))
    expect_equal(nrow(exibir_resumo(resultado)$body$dataset), 1)
    expect_true(any(grepl("Curva", capture.output(print(resultado)))))
    expect_error(medir_efeito(resultado), "os próprios parâmetros")
  }
  expect_true("R²" %in% exibir_resumo(parabola)$col_keys)
  expect_true("Pseudo-R²" %in% exibir_resumo(esse)$col_keys)
  expect_true("Fator de correção" %in% exibir_resumo(energia)$col_keys)
  expect_equal(exibir_teste(esse)$body$dataset$Parâmetro, c("Assíntota", "r", "Ponto médio"))
})

test_that("o grau é escrito, e só na polinomial", {
  ajustar <- function(...) modelar_curva(cangulo, resposta = peso_medio_g, preditor = comprimento_cm, ...)
  expect_error(ajustar(curva = "polinomial"), "Escreva o grau")
  expect_error(ajustar(curva = "polinomial", grau = 1), "grau aceita só 2 ou 3")
  expect_error(ajustar(curva = "polinomial", grau = 5), "grau aceita só 2 ou 3")
  expect_error(ajustar(curva = "potencia", grau = 2), "Só a curva polinomial usa grau")
  expect_error(ajustar(curva = "exponencial", referencia = 3), "Só a curva de potência")
  expect_error(modelar_curva(cangulo[1:5, ], resposta = peso_medio_g, preditor = comprimento_cm,
                             curva = "polinomial", grau = 3), "pelo menos 6 observações")
})

test_that("cada curva só recusa o zero onde usa o logaritmo", {
  d <- data.frame(x = 0:9, y = c(0, 2, 3, 5, 6, 8, 9, 11, 12, 14) + rep(c(0, 0.3), 5))
  expect_error(modelar_curva(d, resposta = y, preditor = x, curva = "exponencial"), "1 observação(ões) têm um valor assim em y.", fixed = TRUE)
  expect_error(modelar_curva(d, resposta = y, preditor = x, curva = "logaritmica"), "assim em x.", fixed = TRUE)
  expect_no_error(modelar_curva(d, resposta = y, preditor = x, curva = "polinomial", grau = 2))
  # O tempo zero da secagem não atrapalha a exponencial.
  expect_equal(energia$faixa$minimo[1], 0)
})
