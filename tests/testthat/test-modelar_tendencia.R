# modelar_tendencia(): a tendência no tempo, descontado o mês do ano. Os números se
# conferem com gls(), lm() e predict() do R comum. As séries SIMULADAS têm tendência
# conhecida, inclusive nenhuma, e só servem ao teste.

tubaroes <- as.data.frame(carregar_dados("cpue_tubarao"))
pescada  <- as.data.frame(carregar_dados("captura_pescada_amarela"))
anchova  <- as.data.frame(carregar_dados("anchova_norte_california"))
cpue     <- modelar_tendencia(tubaroes, cpue, data, pontos = embarcacao, mudanca = "porcentagem",
                              rotulo_resposta = "CPUE", rotulo_pontos = "Embarcação")
captura  <- modelar_tendencia(pescada, peso_balanca, mes_ano, pontos = embarcacao, mudanca = "unidade",
                              rotulo_resposta = "Captura (kg)")
anchovas <- modelar_tendencia(anchova, desembarque_lb, data, mudanca = "porcentagem")

# SIMULADO: n meses, mudança por ano b, autocorrelação phi e uma época do ano forte.
simular <- function(n = 120, b = 0, phi = 0.6, semente = 1, dp = 1) {
  withr::with_seed(semente, {
    i <- seq_len(n)
    e <- as.numeric(arima.sim(list(ar = phi), n, sd = dp * sqrt(1 - phi^2), n.start = 200))
    data.frame(data = seq(as.Date("2010-01-01"), by = "month", length.out = n),
               y    = 20 + b * i / 12 + 3 * sin(i * pi / 6) + e)
  })
}

test_that("a mudança por ano é a de gls() com mês e AR(1)", {
  d <- anchova
  d$i   <- seq_len(nrow(d))
  d$t   <- d$i / 12
  d$mes <- factor(format(d$data, "%m"))
  m  <- nlme::gls(log(desembarque_lb) ~ t + mes, d, correlation = nlme::corAR1(form = ~ i))
  tt <- summary(m)$tTable["t", ]
  expect_equal(anchovas$tendencia$coeficiente, tt[["Value"]], tolerance = 1e-5)
  expect_equal(anchovas$tendencia$ep, tt[["Std.Error"]], tolerance = 1e-5)
  phi <- coef(m$modelStruct$corStruct, unconstrained = FALSE)[[1]]
  expect_equal(anchovas$autocorrelacao$phi, phi, tolerance = 1e-4)
  gl <- (252 - 13) * (1 - phi) / (1 + phi)
  expect_equal(anchovas$tendencia$gl, gl, tolerance = 1e-4)
  expect_equal(anchovas$tendencia$p, 2 * pt(-abs(tt[["t-value"]]), gl), tolerance = 1e-3)
  limites <- tt[["Value"]] + c(-1, 1) * qt(0.975, gl) * tt[["Std.Error"]]
  expect_equal(c(anchovas$tendencia$ic_inf, anchovas$tendencia$ic_sup), 100 * (exp(limites) - 1), tolerance = 1e-4)
  # O F do mês não depende do contraste.
  f <- anova(m, type = "marginal")["mes", ]
  expect_equal(anchovas$mes$f, f$`F-value`, tolerance = 1e-4)
  expect_equal(anchovas$mes$gl, 11)
  # Ignorar a autocorrelação é o lm() comum.
  comum <- summary(lm(log(desembarque_lb) ~ t + mes, d))$coefficients["t", ]
  expect_equal(anchovas$caminhos$coeficiente[2], comum[[1]])
  expect_equal(anchovas$caminhos$p[2], comum[[4]])
  expect_equal(anchovas$caminhos$gl[2], 239)
})

test_that("os números de referência dos conjuntos da ClaRa batem", {
  expect_equal(round(cpue$tendencia$mudanca, 1), -11.6)
  expect_equal(round(cpue$autocorrelacao$phi, 2), 0.35)
  expect_equal(c(cpue$amostra$meses, cpue$amostra$previstos, cpue$amostra$faltando, cpue$amostra$pontos),
               c(153, 156, 3, 3))
  expect_equal(round(captura$tendencia$mudanca), 441)
  # Na pescada, ignorar a autocorrelação muda a conclusão.
  expect_gt(captura$caminhos$p[1], 0.05)
  expect_lt(captura$caminhos$p[2], 0.01)
  expect_match(escrever_resultados(captura)$caminhos, "A conclusão mudaria")
  # Na anchova, a queda não foi a mesma no período todo.
  expect_lt(anchovas$pressupostos$p[1], 0.05)
  expect_match(escrever_resultados(anchovas)$alerta, "não foi a mesma no período todo")
})

test_that("a tendência conhecida é recuperada, e a nula não é inventada", {
  um <- function(semente, b) {
    r <- modelar_tendencia(simular(b = b, semente = semente), y, data, mudanca = "unidade")
    c(estimada = r$tendencia$mudanca, cobre = r$tendencia$ic_inf <= b && b <= r$tendencia$ic_sup,
      acusa = r$tendencia$p < 0.05, comum = r$caminhos$p[2] < 0.05)
  }
  com <- sapply(1:25, um, b = 0.5)
  sem <- sapply(1:25, um, b = 0)
  expect_equal(mean(com["estimada", ]), 0.5, tolerance = 0.1)
  expect_gte(sum(com["cobre", ]), 21)
  expect_lte(sum(sem["acusa", ]), 4)
  # A regressão comum acusa mais tendências que não existem.
  expect_gt(sum(sem["comum", ]), sum(sem["acusa", ]))
  # Numa série sem ruído, a conta devolve o que foi posto nela.
  quase <- modelar_tendencia(simular(b = -1.2, dp = 1e-4), y, data, mudanca = "unidade")
  expect_equal(quase$tendencia$mudanca, -1.2, tolerance = 1e-4)
  expect_equal(quase$periodo$mudanca, -1.2 * 119 / 12, tolerance = 1e-4)
  expect_equal(quase$resumo$estimada - mean(quase$resumo$estimada), 3 * sin(1:12 * pi / 6), tolerance = 1e-3)
})

test_that("mês faltando fica sem dado, e a distância entre as coletas é respeitada", {
  d <- simular(b = 0.5)
  furada <- d[-c(5, 6, 7, 40, 90), ]
  r <- modelar_tendencia(furada, y, data, mudanca = "unidade")
  expect_equal(c(r$amostra$meses, r$amostra$previstos, r$amostra$faltando), c(115, 120, 5))
  expect_equal(r$dados$coleta, setdiff(1:120, c(5, 6, 7, 40, 90)))
  i <- r$dados$coleta
  m <- nlme::gls(y ~ I(i / 12) + factor((i - 1) %% 12), data.frame(y = furada$y, i = i),
                 correlation = nlme::corAR1(form = ~ i))
  expect_equal(r$tendencia$coeficiente, coef(m)[[2]], tolerance = 1e-5)
  # Uma linha com a resposta vazia é o mesmo que não ter a linha; a ordem não importa.
  vazia <- d
  vazia$y[c(5, 6, 7, 40, 90)] <- NA
  expect_equal(modelar_tendencia(vazia[sample(120), ], y, data, mudanca = "unidade")$tendencia, r$tendencia)
  # Coleta trimestral: a vizinha é a do trimestre seguinte, e nada está faltando.
  trimestral <- modelar_tendencia(d[seq(1, 120, 3), ], y, data, mudanca = "unidade")
  expect_equal(c(trimestral$amostra$passo, trimestral$amostra$faltando, nrow(trimestral$resumo)), c(3, 0, 4))
  expect_equal(diff(trimestral$dados$coleta), rep(1L, 39))
  expect_equal(diff(trimestral$dados$anos), rep(0.25, 39))
})

test_that("várias medidas do mês viram uma média", {
  d <- simular()
  dobro <- rbind(transform(d, y = y + 1), transform(d, y = y - 1, data = data + 14))
  r <- modelar_tendencia(dobro, y, data, mudanca = "unidade")
  expect_equal(r$tendencia, modelar_tendencia(d, y, data, mudanca = "unidade")$tendencia)
  expect_equal(r$amostra$juntados, 120)
  expect_match(escrever_resultados(r)$alerta, "pontos =")
  # Data e hora, como a planilha do Excel volta.
  com_hora <- transform(d, data = as.POSIXct(format(data), tz = "UTC"))
  expect_equal(modelar_tendencia(com_hora, y, data, mudanca = "unidade")$tendencia,
               modelar_tendencia(d, y, data, mudanca = "unidade")$tendencia)
})

test_that("com vários pontos, a série é a média deles, e um ponto ausente não parece queda", {
  d <- simular(b = 0)
  dois <- rbind(transform(d, porto = "A"), transform(d, porto = "B", y = y + 50))
  r <- modelar_tendencia(dois, y, data, pontos = porto, mudanca = "unidade")
  expect_equal(r$dados$valor, d$y + 25)
  # O porto B para de ser medido nos últimos dois anos.
  sem_b <- modelar_tendencia(dois[!(dois$porto == "B" & dois$data >= as.Date("2018-01-01")), ], y, data,
                             pontos = porto, mudanca = "unidade")
  expect_equal(sem_b$dados$valor, d$y + 25)
  expect_equal(sem_b$tendencia, r$tendencia)
  expect_equal(r$por_ponto$mudanca, rep(r$tendencia$mudanca, 2), tolerance = 1e-5)
  expect_equal(r$por_ponto$meses, c(120, 120))
  # Um ponto com poucos meses entra na média, mas não ganha conta própria.
  curto <- modelar_tendencia(dois[!(dois$porto == "B" & dois$data >= as.Date("2011-01-01")), ], y, data,
                             pontos = porto, mudanca = "unidade")
  expect_true(is.na(curto$por_ponto$mudanca[2]))
  expect_match(escrever_resultados(curto)$pontos, "poucos meses")
  separados <- dois[(dois$porto == "A") == (dois$data < as.Date("2014-01-01")), ]
  expect_error(modelar_tendencia(separados, y, data, pontos = porto, mudanca = "unidade"), "não se separam")
})

test_that("os nomes das colunas não se confundem com os da receita", {
  d <- simular(b = 0.5)
  r <- modelar_tendencia(d, y, data, mudanca = "unidade")
  outros <- data.frame(valor = d$data, mes = d$y, total = "A")
  expect_equal(modelar_tendencia(outros, mes, valor, mudanca = "unidade")$tendencia, r$tendencia)
  serie <- data.frame(ponto = d$data, serie = d$y)
  expect_equal(modelar_tendencia(serie, serie, ponto, mudanca = "unidade")$tendencia, r$tendencia)
  medidas <- rbind(data.frame(data = d$y, valor = d$data, medidas = "A"),
                   data.frame(data = d$y, valor = d$data, medidas = "B"))
  expect_equal(modelar_tendencia(medidas, data, valor, pontos = medidas, mudanca = "unidade")$tendencia, r$tendencia)
})

test_that("as funções para qualquer análise servem à tendência", {
  efeito <- medir_efeito(cpue)
  expect_equal(efeito$valor[1:2], c(cpue$tendencia$mudanca, cpue$periodo$mudanca))
  for (r in list(cpue, captura, anchovas, modelar_tendencia(simular(n = 40), y, data, mudanca = "unidade"))) {
    textos <- escrever_resultados(r)
    expect_no_match(unlist(textos), "NA|NULL|NaN|<<|character")
    expect_s3_class(exibir_teste(r, nota = textos$nota_tabela), "flextable")
    expect_equal(nrow(exibir_resumo(r, nota = textos$nota_resumo)$body$dataset), nrow(r$resumo))
    expect_no_error(ggplot2::ggplot_build(grafico_residuos(r)))
    expect_no_error(ggplot2::ggplot_build(grafico_qq(r)))
    expect_no_error(ggplot2::ggplot_build(grafico_dispersao(r)))
    expect_output(print(r), "Tendência no tempo")
  }
  expect_no_error(ggplot2::ggplot_build(grafico_dispersao(
    cpue, colorir_por = mes, cores = "cinza", mostrar_faixa = FALSE, mostrar_coeficiente = FALSE,
    titulo = "A", explicacao = FALSE)))
  expect_error(grafico_medias(cpue), "grafico_dispersao")
  # Nos textos do artigo, a conta que ignora a autocorrelação não aparece.
  textos <- escrever_resultados(cpue)
  expect_no_match(unlist(textos[c("teste", "periodo", "sintese", "nota_tabela", "legenda_figura")]), "ignor|comum")
})

test_that("o código mostrado roda sozinho", {
  refazer <- function(codigo, nome, valor) {
    ambiente <- new.env(parent = globalenv())
    assign(nome, valor, ambiente)
    suppressMessages(suppressWarnings(eval(parse(text = codigo, encoding = "UTF-8"), ambiente)))
  }
  codigo  <- capture.output(r <- modelar_tendencia(tubaroes, cpue, data, pontos = embarcacao, mudanca = "porcentagem",
                                                   mostrar_codigo = TRUE))
  refeito <- refazer(codigo, "tubaroes", tubaroes)
  expect_equal(refeito$tendencia, r$tendencia)
  expect_equal(refeito$por_ponto, r$por_ponto)
  codigo <- capture.output(grafico_dispersao(cpue, mostrar_codigo = TRUE))
  expect_s3_class(refazer(codigo, "cpue", cpue), "ggplot")
})

test_that("o que não serve é recusado, com o que fazer", {
  d <- transform(simular(n = 60), texto = format(data, "%d/%m/%Y"), ano = as.integer(format(data, "%Y")), zero = 0,
                 porto = "A")
  expect_error(modelar_tendencia(d, y, data), "Escreva como contar a mudança")
  expect_error(modelar_tendencia(d, y, data, mudanca = "razao"), "mudanca")
  expect_error(modelar_tendencia(d, y, mudanca = "unidade"), "coluna da data")
  expect_error(modelar_tendencia(d, y, texto, mudanca = "unidade"), "as.Date")
  expect_error(modelar_tendencia(d, y, ano, mudanca = "unidade"), "primeiro dia do mês")
  expect_error(modelar_tendencia(d, texto, data, mudanca = "unidade"), "numérica")
  expect_error(modelar_tendencia(d, zero, data, mudanca = "unidade"), "não varia")
  expect_error(modelar_tendencia(transform(d, y = replace(y, 3, 0)), y, data, mudanca = "porcentagem"), "logaritmo")
  expect_error(modelar_tendencia(d[1:35, ], y, data, mudanca = "unidade"), "menos de três anos")
  expect_no_error(modelar_tendencia(d[1:36, ], y, data, mudanca = "unidade"))
  expect_error(modelar_tendencia(d[c(1:15, 40), ], y, data, mudanca = "unidade"), "pelo menos 8")
  expect_error(modelar_tendencia(d[seq(1, 60, 12), ], y, data, mudanca = "unidade"), "mesmo mês do ano")
  expect_error(modelar_tendencia(d, y, data, pontos = porto, mudanca = "unidade"), "Só há um ponto")
  expect_error(modelar_tendencia(d, y, data, mudanca = "unidade", rotulo_pontos = "Porto"), "pontos =")
  expect_error(modelar_tendencia(d, y, data, mudanca = "unidade", confianca = 95), "entre 0 e 1")
  expect_match(escrever_resultados(modelar_tendencia(d[1:48, ], y, data, mudanca = "unidade"))$alerta, "menos de cinco anos")
  # Cinco anos completos, de janeiro a dezembro, já não são "menos de cinco".
  expect_match(escrever_resultados(modelar_tendencia(d[1:59, ], y, data, mudanca = "unidade"))$alerta, "menos de cinco anos")
  expect_no_match(escrever_resultados(modelar_tendencia(d[1:60, ], y, data, mudanca = "unidade"))$alerta, "menos de cinco anos")
})
