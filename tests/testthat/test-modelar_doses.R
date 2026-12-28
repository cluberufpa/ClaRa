# modelar_doses(): polinômios ortogonais. Os números se conferem com aov(),
# contrastes e poly() do R comum. Onde a ClaRa ainda não tem um conjunto com o
# caso (blocos, doses com espaços desiguais), os dados são SIMULADOS e só servem
# ao teste.

tilapias <- as.data.frame(carregar_dados("tilapia_microalgas"))
nanno    <- tilapias[tilapias$tipo_microalga != "tetraselmis", ]
tetra    <- tilapias[tilapias$tipo_microalga != "nannochloropsis", ]
sobrevivencia <- modelar_doses(nanno, sobrevivencia_pct, nivel_substituicao_pct, grau = 2,
                               rotulo_resposta = "Sobrevivência (%)", rotulo_doses = "Microalga (%)")

# SIMULADO: cinco doses com espaços desiguais, quatro repetições.
simular <- function(doses = c(0, 5, 10, 20, 50), repeticoes = 4, f = function(x) 10 + 0.8 * x - 0.014 * x^2,
                    dp = 1.5, semente = 20) {
  withr::with_seed(semente, {
    d <- expand.grid(repeticao = seq_len(repeticoes), dose = doses)
    d$peso <- f(d$dose) + 2 * (d$repeticao - 2) + rnorm(nrow(d), 0, dp)
    d$bloco <- paste0("B", d$repeticao)
    d
  })
}
desiguais <- simular()

test_that("os números de referência da tilápia batem", {
  expect_equal(round(sobrevivencia$anova$f[1], 2), 36.60)
  expect_equal(round(sobrevivencia$termos$f, 2), c(50.70, 22.50))
  expect_equal(round(sobrevivencia$ponto$nivel_substituicao_pct, 1), 35.8)
  expect_equal(sobrevivencia$conclusao, "maximo")
  peso <- modelar_doses(nanno, peso_final_medio_g, nivel_substituicao_pct, grau = 2)
  expect_equal(peso$termos$f[2], 6454.68, tolerance = 1e-5)
  expect_equal(round(peso$ponto$nivel_substituicao_pct, 1), 55.4)
  expect_equal(peso$conclusao, "fora_da_faixa")
  hemoglobina <- modelar_doses(nanno, hemoglobina_g_dl, nivel_substituicao_pct, grau = 2)
  expect_equal(round(hemoglobina$termos$f, 2), c(11.52, 50.65))
  expect_equal(round(hemoglobina$ponto$nivel_substituicao_pct, 1), 28.4)
  reta <- modelar_doses(tetra, triglicerideos_mg_dl, nivel_substituicao_pct, grau = 1)
  expect_equal(round(reta$termos$f, 2), c(564.91, 4.11))
  expect_equal(reta$sugestao, 1)
  # Com três doses e a reta, a falta de ajuste é o termo quadrático.
  expect_equal(reta$falta_de_ajuste$f, reta$termos$f[2])
})

test_that("os termos são os de poly() e dos contrastes, com o erro da ANOVA", {
  r   <- modelar_doses(desiguais, peso, dose, grau = 2)
  m   <- aov(peso ~ factor(dose), desiguais)
  qm  <- deviance(m) / df.residual(m)
  p   <- lm(peso ~ poly(dose, 3), desiguais)
  sq  <- coef(p)[2:4]^2
  expect_equal(r$termos$sq[1:3], unname(sq))
  expect_equal(r$termos$f[1:3], unname(sq / qm))
  expect_equal(r$termos$gl, rep(1L, 4))
  expect_equal(sum(r$termos$sq), r$anova$sq[1])
  expect_equal(sum(r$termos$parte), 1)
  # Os contrastes: a soma dos produtos ao quadrado, vezes n, sobre a dos quadrados.
  medias <- tapply(desiguais$peso, desiguais$dose, mean)
  for (i in 1:3) {
    k <- contr.poly(5, scores = c(0, 5, 10, 20, 50))[, i]
    expect_equal(r$termos$sq[i], 4 * sum(k * medias)^2 / sum(k^2))
  }
  # A falta de ajuste compara a parábola com uma média por dose.
  falta <- anova(lm(peso ~ dose + I(dose^2), desiguais), lm(peso ~ factor(dose), desiguais))
  expect_equal(r$falta_de_ajuste$f, falta$F[2])
  expect_equal(r$falta_de_ajuste$p, falta$`Pr(>F)`[2])
  expect_equal(r$coeficientes$estimativa, unname(coef(lm(peso ~ dose + I(dose^2), desiguais))))
  expect_equal(r$ajuste$r2_doses, sum(sq[1:2]) / r$anova$sq[1])
})

test_that("os contrastes das doses são os das tabelas dos livros", {
  iguais <- modelar_doses(simular(c(0, 4, 8, 12)), peso, dose, grau = 1)$contrastes
  expect_equal(iguais$linear, c(-3, -1, 1, 3))
  expect_equal(iguais$quadratico, c(1, -1, -1, 1))
  expect_equal(iguais$cubico, c(-1, 3, -3, 1))
  tres <- modelar_doses(simular(c(0, 10, 50)), peso, dose, grau = 1)$contrastes
  expect_equal(tres$linear, c(-2, -1, 3))
  expect_equal(tres$quadratico, c(4, -5, 1))
})

test_that("com repetições desiguais, os termos são sequenciais, como em poly()", {
  torto <- desiguais[-c(1, 2, 9, 20), ]
  r <- modelar_doses(torto, peso, dose, grau = 2)
  p <- lm(peso ~ poly(dose, 3), torto)
  expect_equal(r$termos$sq[1:3], unname(coef(p)[2:4]^2))
  expect_false(r$amostra$equilibrado)
  expect_equal(r$resumo$media, as.numeric(tapply(torto$peso, torto$dose, mean)))
  expect_match(escrever_resultados(r)$amostra, "com 2 a 4 repetições")
})

test_that("os blocos saem do erro, e a curva é a do bloco médio", {
  r <- modelar_doses(desiguais, peso, dose, blocos = bloco, grau = 2)
  m <- anova(lm(peso ~ bloco + factor(dose), desiguais))
  expect_equal(r$anova$f, m$`F value`)
  expect_equal(r$anova$fonte, c("bloco", "dose", "Resíduos"))
  # Num experimento completo, a curva é a mesma sem os blocos; o erro, não.
  s <- modelar_doses(desiguais, peso, dose, grau = 2)
  expect_equal(r$coeficientes$estimativa, s$coeficientes$estimativa)
  expect_lt(r$coeficientes$ep[3], s$coeficientes$ep[3])
  expect_equal(r$termos$sq, s$termos$sq)
  expect_equal(r$pressupostos$teste[3], "não aditividade de Tukey")
  # Faltando uma parcela, as médias são as do modelo.
  falta <- modelar_doses(desiguais[-3, ], peso, dose, blocos = bloco, grau = 2)
  medias <- as.data.frame(emmeans::emmeans(lm(peso ~ bloco + factor(dose), desiguais[-3, ]), "dose"))
  expect_equal(falta$resumo$media, medias$emmean)
  expect_match(escrever_resultados(r)$teste, "descontada a variação entre os blocos")
  expect_equal(exibir_teste(r)$body$dataset$Fonte[1:3], c("Blocos", "dose", "   linear"))
})

test_that("o intervalo da dose é o de Fieller, com o erro da ANOVA", {
  r  <- modelar_doses(desiguais, peso, dose, grau = 2)
  b  <- r$coeficientes$estimativa
  v  <- summary(r$modelo)$cov.unscaled * r$ajuste$erro_padrao^2
  # Nos limites, a inclinação dividida pelo seu erro padrão é o t crítico.
  for (x in c(r$ponto$ic_inf, r$ponto$ic_sup)) {
    t <- (b[2] + 2 * b[3] * x) / sqrt(v[2, 2] + 4 * x * v[2, 3] + 4 * x^2 * v[3, 3])
    expect_equal(abs(t), qt(0.975, r$ajuste$gl_erro), tolerance = 1e-6)
  }
  expect_equal(r$ponto$dose, -b[2] / (2 * b[3]))
  # O t do termo quadrático, ao quadrado, é o F dele.
  expect_equal(r$coeficientes$t[3]^2, r$termos$f[2])
})

test_that("a dose só se relata com curva, dentro da faixa e com precisão", {
  reta  <- modelar_doses(simular(f = function(x) 10 + 0.3 * x), peso, dose, grau = 2)
  expect_equal(reta$conclusao, "sem_curva")
  expect_match(escrever_resultados(reta)$ponto, "não se relata dose de máxima")
  virada <- modelar_doses(simular(f = function(x) 40 - 0.8 * x + 0.014 * x^2), peso, dose, grau = 2)
  expect_equal(virada$conclusao, "minimo")
  beira <- modelar_doses(simular(f = function(x) 10 + 0.8 * x - 0.0092 * x^2, dp = 2.5, semente = 3), peso, dose, grau = 2)
  expect_true(beira$ponto$na_faixa)
  expect_equal(beira$conclusao, "impreciso")
  expect_match(escrever_resultados(beira)$ponto, "não dizem com segurança onde ela vira")
  cubica <- modelar_doses(desiguais, peso, dose, grau = 3)
  expect_equal(cubica$conclusao, "cubica")
  expect_null(cubica$ponto)
  losango <- function(g) any(vapply(g$layers, function(l) identical(l$aes_params$shape, 23), logical(1)))
  expect_true(losango(grafico_dispersao(sobrevivencia)))
  expect_false(losango(grafico_dispersao(beira)))
})

test_that("a sugestão do grau segue a regra escrita na ajuda", {
  expect_equal(sobrevivencia$sugestao, 2)
  nada <- modelar_doses(simular(f = function(x) 10, semente = 3), peso, dose, grau = 0)
  expect_equal(nada$sugestao, 0)
  expect_equal(nada$coeficientes$estimativa, mean(nada$dados$peso))
  expect_equal(nada$ajuste$r2_doses, 0)
  expect_equal(nada$falta_de_ajuste$f, nada$anova$f[1])
  expect_match(escrever_resultados(nada)$sintese, "Não houve evidência")
  pouco <- modelar_doses(desiguais, peso, dose, grau = 1)
  expect_equal(pouco$sugestao, 2)
  textos <- escrever_resultados(pouco)
  expect_match(textos$grau, "Os testes indicam uma parábola")
  expect_match(textos$alerta, "experimente grau = 2")
})

test_that("com subamostras, entra a média de cada unidade", {
  peixes <- as.data.frame(carregar_dados("whitefish_salinidade"))
  peixes$tanque <- paste(peixes$id_tanque, peixes$grupo_temperatura)
  r <- modelar_doses(peixes, lactato_mmol_l, salinidade_ppt, unidade = tanque, grau = 0)
  expect_equal(r$anova$gl, c(2, 16))
  expect_equal(round(c(r$anova$f[1], r$anova$p[1]), 3), c(0.155, 0.858), tolerance = 0.02)
  expect_equal(r$resumo$n, c(7L, 6L, 6L))
  expect_equal(r$sugestao, 0)
  # SIMULADO: três peixes por tanque.
  d <- desiguais[rep(seq_len(nrow(desiguais)), each = 3), ]
  d$tanque <- paste(d$dose, d$repeticao)
  d$peso   <- withr::with_seed(1, d$peso + rnorm(nrow(d)))
  r <- modelar_doses(d, peso, dose, unidade = tanque, grau = 2)
  medias <- aggregate(peso ~ tanque + dose, d, mean)
  expect_equal(r$anova$f[1], summary(aov(peso ~ factor(dose), medias))[[1]]$`F value`[1])
  expect_equal(c(r$amostra$usadas, r$amostra$unidades), c(60L, 20L))
  expect_match(escrever_resultados(r)$amostra, "As 60 subamostras viraram 20 médias")
  b <- modelar_doses(d, peso, dose, blocos = bloco, unidade = tanque, grau = 2)
  expect_equal(b$anova$gl, c(3, 4, 12))
  expect_error(modelar_doses(d, peso, dose, unidade = repeticao, grau = 2), "código único")
  expect_error(modelar_doses(desiguais, peso, dose, unidade = tanque, grau = 2), "não encontrada")
  # Sem unidade =, os blocos com linhas repetidas pedem atenção.
  expect_match(escrever_resultados(modelar_doses(d, peso, dose, blocos = bloco, grau = 2))$alerta, "mesmo bloco")
})

test_that("a conta bate com a do experimento publicado só com médias e DP", {
  # Crescimento de Gammarus em Fucus: 4 temperaturas, 4 repetições. As repetições
  # são recriadas com a média e o DP publicados; a ANOVA depende só deles.
  g <- as.data.frame(carregar_dados("gammarus_dieta_temperatura_resumo"))
  g <- g[g$dieta == "Fucus", ]
  recriado <- do.call(rbind, lapply(1:4, function(i) data.frame(
    temperatura = g$temperatura_c[i],
    taxa = g$taxa_crescimento_especifica_media_pct_dia[i] +
      g$taxa_crescimento_especifica_dp_pct_dia[i] * as.numeric(scale(c(1, 2, 4, 7))))))
  r <- modelar_doses(recriado, taxa, temperatura, grau = 1)
  expect_equal(round(r$anova$f[1], 2), 32.05)
  expect_equal(round(r$termos$f, 2), c(84.75, 2.00, 9.42))
  # O cúbico conta: a falta de ajuste da reta aparece, e o texto não esconde.
  expect_equal(r$sugestao, 3)
})

test_that("o nome do resultado não se confunde com os da receita", {
  for (nome in c("doses", "reta", "curva", "parabola", "tilapia")) {
    ambiente <- new.env()
    assign(nome, sobrevivencia, ambiente)
    expect_equal(eval(parse(text = sprintf("unclass(escrever_resultados(%s))", nome)), ambiente),
                 unclass(escrever_resultados(sobrevivencia)))
    expect_equal(eval(parse(text = sprintf("medir_efeito(%s)", nome)), ambiente), medir_efeito(sobrevivencia))
  }
})

test_that("as funções para qualquer análise servem às doses", {
  efeito <- medir_efeito(sobrevivencia)
  expect_equal(efeito$valor[1], sobrevivencia$anova$sq[1] / sum(sobrevivencia$anova$sq))
  for (r in list(sobrevivencia, modelar_doses(desiguais, peso, dose, blocos = bloco, grau = 3),
                 modelar_doses(desiguais, peso, dose, grau = 0), modelar_doses(desiguais, peso, dose, grau = 1))) {
    textos <- escrever_resultados(r)
    expect_no_match(unlist(textos), "NA|NULL|<<|character")
    expect_s3_class(exibir_teste(r, nota = textos$nota_tabela), "flextable")
    expect_equal(nrow(exibir_resumo(r)$body$dataset), nrow(r$resumo))
    expect_no_error(ggplot2::ggplot_build(grafico_residuos(r)))
    expect_no_error(ggplot2::ggplot_build(grafico_qq(r)))
    expect_no_error(ggplot2::ggplot_build(grafico_dispersao(r)))
    expect_output(print(r), "polinômios ortogonais")
  }
  expect_no_error(ggplot2::ggplot_build(grafico_dispersao(
    modelar_doses(desiguais, peso, dose, blocos = bloco, grau = 2), colorir_por = bloco, cores = "cinza",
    mostrar_faixa = FALSE, titulo = "A", explicacao = FALSE)))
  expect_error(grafico_medias(sobrevivencia), "grafico_dispersao")
})

test_that("o código mostrado roda sozinho", {
  d <- desiguais[rep(seq_len(nrow(desiguais)), each = 2), ]
  d$tanque <- paste(d$dose, d$repeticao)
  d$peso   <- d$peso + rep(c(-0.3, 0.3), nrow(desiguais))
  refazer <- function(codigo, nome, valor) {
    ambiente <- new.env(parent = globalenv())
    assign(nome, valor, ambiente)
    suppressMessages(suppressWarnings(eval(parse(text = codigo, encoding = "UTF-8"), ambiente)))
  }
  codigo <- capture.output(r <- modelar_doses(d, peso, dose, blocos = bloco, unidade = tanque, grau = 2,
                                              mostrar_codigo = TRUE))
  refeito <- refazer(codigo, "d", d)
  expect_equal(refeito$termos, r$termos)
  expect_equal(refeito$ponto, r$ponto)
  codigo <- capture.output(r <- modelar_doses(desiguais, peso, dose, grau = 3, mostrar_codigo = TRUE))
  expect_equal(refazer(codigo, "desiguais", desiguais)$coeficientes, r$coeficientes)
  codigo <- capture.output(grafico_dispersao(sobrevivencia, mostrar_codigo = TRUE))
  expect_s3_class(refazer(codigo, "sobrevivencia", sobrevivencia), "ggplot")
})

test_that("o que não serve é recusado, com o que fazer", {
  d <- transform(desiguais, texto = as.character(dose), racao = rep(letters[1:5], each = 4), fixa = dose * 2,
                 medida = seq_len(20))
  expect_error(modelar_doses(d, peso, dose), "Escreva o grau")
  expect_error(modelar_doses(d, peso, dose, grau = 4), "grau aceita")
  expect_error(modelar_doses(nanno, sobrevivencia_pct, nivel_substituicao_pct, grau = 3), "o maior grau é 2")
  expect_error(modelar_doses(d, peso, racao, grau = 1), "comparar_medias")
  expect_error(modelar_doses(d, peso, texto, grau = 1), "as.numeric")
  expect_error(modelar_doses(d[d$dose < 10, ], peso, dose, grau = 1), "três doses")
  expect_error(modelar_doses(d[d$repeticao == 1, ], peso, dose, grau = 1), "sem repetição")
  expect_error(modelar_doses(d, peso, medida, grau = 1), "parece uma medida")
  expect_error(modelar_doses(d, fixa, dose, grau = 1), "não varia nada")
  expect_error(modelar_doses(d, peso, grau = 1), "coluna das doses")
  expect_error(modelar_doses(d, texto, dose, grau = 1), "numérica")
  expect_error(modelar_doses(d, peso, dose, grau = 1, rotulo_unidade = "tanque"), "unidade =")
})
