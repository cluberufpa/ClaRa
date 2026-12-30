# modelar_superficie(): a superfície de resposta, com os conjuntos da ClaRa. Os
# números se conferem com lm(), anova() e car; o ponto e os autovalores também
# foram conferidos com o pacote rsm (canonical()), que não é dependência.

solha <- as.data.frame(carregar_dados("solha_baltico_2008_t4"))
sela  <- solha |>
  modelar_superficie(log_cpue_g, c(temperatura_fundo_c, salinidade),
                     rotulo_resposta = "ln(CPUE)", rotulos = c(temperatura_fundo_c = "Temperatura (°C)"))
fora  <- solha |>
  modelar_superficie(log_cpue_g, c(oxigenio_dissolvido_mg_l, profundidade_m))
camarao <- carregar_dados("camarao_vannamei_biometria") |>
  modelar_superficie(peso_g, c(comprimento_cm, cefalotorax_cm), avaliar_falta_de_ajuste = TRUE)
truta <- carregar_dados("truta_riacho_crescimento") |>
  modelar_superficie(crescimento_especifico_pct_dia, c(racao_g, massa_inicial_g))

# Nenhum conjunto da ClaRa tem um máximo que se possa relatar. Estes dados são
# SIMULADOS, com o máximo em 26,5 °C e salinidade 19: servem só ao teste.
simular <- function(centro = 26.5, sinal = 1, dp = 4) {
  withr::with_seed(19, {
    d <- expand.grid(temperatura = c(20, 23, 26, 29, 32), salinidade = c(10, 15, 20, 25, 30), tanque = 1:3)
    d$sobrevivencia <- 60 + sinal * (28 - 0.55 * (d$temperatura - centro)^2 - 0.13 * (d$salinidade - 19)^2) +
      rnorm(75, 0, dp)
    d
  })
}
tanques <- simular()
maximo  <- modelar_superficie(tanques, sobrevivencia, c(temperatura, salinidade),
                              rotulo_resposta = "Sobrevivência (%)", avaliar_falta_de_ajuste = TRUE)

# O modelo no R comum, na unidade original.
no_r <- function(r) {
  p <- r$nomes$explicadoras
  lm(as.formula(sprintf("%s ~ %s + %s + I(%s^2) + I(%s^2) + %s:%s", r$nomes$resposta, p[1], p[2], p[1], p[2], p[1], p[2])),
     r$dados, tol = 1e-14)
}

test_that("o ajuste e os testes, em ordem, são os do R comum", {
  for (r in list(sela, fora, camarao, truta)) {
    m <- no_r(r)
    p <- r$nomes$explicadoras
    s <- summary(m)
    expect_equal(r$coeficientes$estimativa, unname(coef(m)))
    expect_equal(r$ajuste$r2, s$r.squared)
    expect_equal(fitted(r$modelo_codificado), fitted(m), tolerance = 1e-6)
    plano <- lm(reformulate(p, r$nomes$resposta), r$dados)
    um_so <- lm(reformulate(c(p[2], sprintf("I(%s^2)", p[2])), r$nomes$resposta), r$dados)
    expect_equal(r$testes$f[2], anova(plano, m)$F[2], tolerance = 1e-6)
    expect_equal(r$testes$p[4], anova(um_so, m)$`Pr(>F)`[2], tolerance = 1e-6)
    # O t dos quadrados e da interação é o mesmo nas duas escalas.
    expect_equal(r$coeficientes$t[4:6], unname(s$coefficients[4:6, 3]), tolerance = 1e-6)
    expect_equal(r$testes$f[3], r$coeficientes$t[6]^2)
  }
  expect_equal(sela$testes$teste, c("modelo", "segunda_ordem", "interacao", "temperatura_fundo_c", "salinidade"))
  expect_equal(round(sela$testes$f[2], 2), 22.96)
  expect_equal(round(truta$testes$p[2], 2), 0.28)
  expect_equal(camarao$amostra$excluidas, 22L)
})

test_that("o ponto estacionário é onde as duas inclinações são zero", {
  for (r in list(sela, fora, camarao, maximo)) {
    b <- r$coeficientes$estimativa
    x <- r$ponto[[r$nomes$explicadoras[1]]]
    y <- r$ponto[[r$nomes$explicadoras[2]]]
    expect_equal(b[2] + 2 * b[4] * x + b[6] * y, 0, tolerance = 1e-5)
    expect_equal(b[3] + 2 * b[5] * y + b[6] * x, 0, tolerance = 1e-5)
  }
  expect_equal(round(c(sela$ponto$temperatura_fundo_c, sela$ponto$salinidade), 1), c(13, 10.2))
  expect_lt(sela$ponto$autovalor_1 * sela$ponto$autovalor_2, 0)
  expect_equal(maximo$ponto$resposta, unname(predict(maximo$modelo, maximo$ponto)))
})

test_that("o ponto só se relata com curva, sem ser sela, dentro dos dados e com precisão", {
  expect_equal(sela$conclusao, "sela")
  expect_equal(fora$conclusao, "fora_da_regiao")
  expect_equal(truta$conclusao, "sem_curva")
  expect_equal(maximo$conclusao, "maximo")
  virado <- modelar_superficie(simular(sinal = -1), sobrevivencia, c(temperatura, salinidade))
  expect_equal(virado$conclusao, "minimo")
  # O máximo verdadeiro quase na borda: fica dentro, sem precisão para relatar.
  beira <- modelar_superficie(simular(centro = 31.5, dp = 6), sobrevivencia, c(temperatura, salinidade))
  expect_true(beira$ponto$dentro)
  expect_equal(beira$conclusao, "impreciso")
  expect_true(is.na(beira$ponto$inf_1))
  textos <- escrever_resultados(sela)
  expect_match(textos$ponto, "é uma sela")
  expect_match(textos$sintese, "não há ótimo a relatar")
  expect_match(escrever_resultados(fora)$ponto, "fora da região medida")
  expect_match(escrever_resultados(truta)$curva, "Não houve evidência")
  expect_match(escrever_resultados(truta)$ponto, "o acaso da amostra")
  expect_match(escrever_resultados(beira)$ponto, "sai deles")
  expect_match(escrever_resultados(maximo)$ponto, "O ponto de máximo da superfície fica em temperatura = 26,")
  expect_match(escrever_resultados(maximo)$legenda_figura, "O losango é o ponto de máximo")
})

test_that("a região de confiança do ponto é a de Box e Hunter", {
  b <- coef(maximo$modelo_codificado)
  v <- vcov(maximo$modelo_codificado)
  e <- maximo$escala
  borda <- maximo$regiao_do_ponto
  x <- (borda$temperatura - e$centro[1]) / e$meia_faixa[1]
  y <- (borda$salinidade - e$centro[2]) / e$meia_faixa[2]
  f <- mapply(function(x, y) {
    d <- rbind(c(0, 1, 0, 2 * x, 0, y), c(0, 0, 1, 0, 2 * y, x))
    drop(t(d %*% b) %*% solve(d %*% v %*% t(d)) %*% (d %*% b)) / 2
  }, x, y)
  limite <- qf(0.95, 2, 69)
  # Os cantos da região ficam logo abaixo do limite, no passo da grade fina.
  expect_true(all(f <= limite) && min(f) > 0.9 * limite)
  expect_equal(range(borda$temperatura), c(maximo$ponto$inf_1, maximo$ponto$sup_1))
  expect_true(all(abs(x) < 1 & abs(y) < 1))
})

test_that("a falta de ajuste só se testa quando se pede, contra as repetições", {
  expect_null(sela$falta_de_ajuste)
  expect_equal(sela$repeticoes$repetidas, 7L)
  expect_match(escrever_resultados(sela)$falta_de_ajuste, "há 7 linhas que repetem")
  d <- camarao$dados
  # Os números do camarão juntam valores que, colados com ponto, se confundiriam.
  a <- anova(no_r(camarao), lm(peso_g ~ factor(paste(comprimento_cm, "/", cefalotorax_cm)), d))
  expect_equal(camarao$falta_de_ajuste$f, a$F[2], tolerance = 1e-6)
  expect_equal(c(camarao$falta_de_ajuste$gl, camarao$falta_de_ajuste$gl_repeticoes), c(121L, 21L))
  expect_equal(camarao$repeticoes$repetidas, 21L)
  # Na solha, os arrastos quase iguais acusariam qualquer modelo: o texto avisa.
  campo  <- modelar_superficie(solha, log_cpue_g, c(oxigenio_dissolvido_mg_l, profundidade_m), avaliar_falta_de_ajuste = TRUE)
  textos <- escrever_resultados(campo)
  expect_match(textos$falta_de_ajuste, "esse teste detecta pouco")
  expect_match(textos$alerta, "Confira se as linhas com valores iguais são mesmo unidades separadas")
  expect_no_match(escrever_resultados(maximo)$alerta, "unidades separadas")
})

test_that("os caminhos trazem o p robusto e o modelo sem a linha de maior Cook", {
  m <- no_r(fora)
  linha <- which.max(cooks.distance(m))
  sem   <- lm(formula(m), fora$dados[-linha, ], tol = 1e-14)
  expect_equal(fora$dados$linha_da_base[linha], 158L)
  expect_equal(fora$caminhos$p_interacao[3], coef(summary(sem))[6, 4], tolerance = 1e-6)
  robusto <- car::linearHypothesis(fora$modelo_codificado, names(coef(fora$modelo_codificado))[4:6],
                                   vcov. = car::hccm(fora$modelo_codificado, type = "hc3"))
  expect_equal(fora$caminhos$p_segunda_ordem[2], robusto$`Pr(>F)`[2])
  textos <- escrever_resultados(fora)
  expect_match(textos$caminhos, "Sem a linha 158 da base")
  expect_match(textos$alerta, "Uma linha só, a 158, muda o que se conclui")
})

test_that("a região medida cerca os pontos, e a figura fica em branco fora dela", {
  expect_lt(camarao$cobertura, 0.5)
  expect_match(escrever_resultados(camarao)$alerta, "não foram cruzados por inteiro")
  expect_equal(maximo$cobertura, 1)
  expect_equal(maximo$extremos$resposta[2], maximo$ponto$resposta, tolerance = 1e-4)
  for (r in list(sela, camarao, maximo)) expect_no_error(ggplot2::ggplot_build(grafico_contornos(r)))
  losango <- function(g) any(vapply(g$layers, function(l) identical(l$aes_params$shape, 23), logical(1)))
  expect_true(losango(grafico_contornos(maximo)))
  expect_false(losango(grafico_contornos(maximo, mostrar_ponto = FALSE)))
  expect_false(losango(grafico_contornos(sela)))
  expect_no_error(ggplot2::ggplot_build(grafico_contornos(sela, cores = "cinza", faixas = 5, explicacao = FALSE, titulo = "A")))
  expect_error(grafico_contornos(sela, cores = "azul"), "duas ou mais cores")
  expect_error(grafico_contornos(sela, faixas = 1), "3 a 20")
  expect_error(grafico_contornos(modelar_resposta(solha, log_cpue_g, c(salinidade, profundidade_m))), "modelar_superficie")
  expect_error(grafico_dispersao(sela), "grafico_contornos")
})

test_that("as funções para qualquer análise servem à superfície", {
  efeito <- medir_efeito(sela)
  expect_equal(efeito$valor, sela$testes$r2_parcial)
  textos <- escrever_resultados(maximo)
  tabela <- exibir_teste(maximo, nota = textos$nota_tabela)
  expect_equal(tabela$body$dataset$Teste, c("Superfície inteira", "Segunda ordem", "Interação", "temperatura, inteiro",
                                            "salinidade, inteiro", "Falta de ajuste"))
  expect_equal(nrow(exibir_teste(sela)$body$dataset), 5L)
  expect_equal(exibir_resumo(sela)$body$dataset$Termo[4:6], c("Temperatura (°C)²", "salinidade²", "Interação"))
  expect_s3_class(grafico_residuos(sela), "ggplot")
  expect_s3_class(grafico_qq(sela), "ggplot")
  expect_output(print(sela), "Superfície de resposta: ln(CPUE)", fixed = TRUE)
  expect_no_match(unlist(escrever_resultados(sela)), "NA|NULL|<<")
})

test_that("o código mostrado roda sozinho", {
  for (falta in c(TRUE, FALSE)) {
    codigo <- capture.output(modelar_superficie(tanques, sobrevivencia, c(temperatura, salinidade),
                                                avaliar_falta_de_ajuste = falta, mostrar_codigo = TRUE))
    codigo <- codigo[seq_len(which(grepl("^# -{20,}", codigo))[1])]
    ambiente <- new.env(parent = globalenv())
    ambiente$tanques <- tanques
    suppressMessages(suppressWarnings(
      refeito <- eval(parse(text = codigo, encoding = "UTF-8"), ambiente)))
    expect_equal(refeito$conclusao, "maximo")
    expect_equal(is.null(refeito$falta_de_ajuste), !falta)
  }
})

test_that("o que não serve é recusado, com o que fazer", {
  p <- as.data.frame(carregar_dados("pinguins"))
  d <- transform(tanques, dois = rep(1:2, length.out = 75), soma = temperatura + salinidade,
                 exata = temperatura^2 + salinidade)
  expect_error(modelar_superficie(d, sobrevivencia, temperatura), "modelar_curva")
  expect_error(modelar_superficie(d, sobrevivencia, c(temperatura, salinidade, soma)), "usa dois preditores")
  expect_error(modelar_superficie(p, massa_g, c(comprimento_bico_mm, especie)), "comparar_fatores")
  expect_error(modelar_superficie(d, sobrevivencia, c(temperatura, dois)), "com dois não se vê curva")
  expect_error(modelar_superficie(d[1:8, ], sobrevivencia, c(temperatura, salinidade)), "valores diferentes|pelo menos 9")
  # Em cruz, um de cada vez: a interação não se separa.
  cruz <- d[d$temperatura == 26 | d$salinidade == 20, ]
  expect_error(modelar_superficie(cruz, sobrevivencia, c(temperatura, salinidade)), "preciso cruzar os valores")
  expect_error(modelar_superficie(d, exata, c(temperatura, salinidade)), "cai exatamente")
  expect_error(modelar_superficie(d[d$tanque == 1, ], sobrevivencia, c(temperatura, salinidade),
                                  avaliar_falta_de_ajuste = TRUE), "Não há combinações repetidas")
  expect_error(modelar_superficie(d, sobrevivencia), "Diga os dois preditores")
})

test_that("com erro muito pequeno, o intervalo do ótimo não fica estreito demais", {
  # Fatorial 3 × 3 com três repetições. A grade de 0,025 sozinha dava um intervalo
  # de largura zero, que quase nunca continha o ótimo verdadeiro.
  ensaio <- function(semente) {
    withr::with_seed(semente, {
      d <- expand.grid(ph = c(6, 7, 8), sal = c(10, 20, 30), tanque = 1:3)
      d$y <- 60 - 4 * (d$ph - 7.21)^2 - 0.03 * (d$sal - 18.7)^2 + rnorm(27, 0, 0.05)
      d
    })
  }
  pontos <- lapply(1:20, function(i) modelar_superficie(ensaio(i), y, c(ph, sal))$ponto)
  contem <- vapply(pontos, function(p) {
    p$inf_1 <= 7.21 && 7.21 <= p$sup_1 && p$inf_2 <= 18.7 && 18.7 <= p$sup_2
  }, logical(1))
  expect_gte(sum(contem), 18)
  expect_true(all(vapply(pontos, function(p) p$sup_1 > p$ph && p$inf_1 < p$ph, logical(1))))
})

test_that("grafico_superficie() desenha, grava e diz o que aceita", {
  eclosao <- carregar_dados("artemia_eclosao") |>
    modelar_superficie(eclosao_pct, c(fotoperiodo_h, temperatura_c), rotulo_resposta = "Eclosão (%)")
  desenhar <- function(figura, largura = 800) {
    arquivo <- withr::local_tempfile(fileext = ".png")
    grDevices::png(arquivo, largura, 600)
    print(figura)
    grDevices::dev.off()
    file.size(arquivo)
  }
  antes <- getOption("OutDec")
  for (r in list(sela, camarao, maximo, eclosao)) expect_gt(desenhar(grafico_superficie(r)), 5000)
  expect_identical(getOption("OutDec"), antes)
  # Numa figura estreita, o texto de cima quebra em mais linhas em vez de sair cortado.
  expect_gt(desenhar(grafico_superficie(eclosao), 380), 3000)

  # O máximo só aparece quando se relata; o ângulo escrito é o que vai para o persp().
  losango <- function(figura) grepl("pch = 23", figura$receita, fixed = TRUE)
  expect_true(losango(grafico_superficie(maximo)))
  expect_false(losango(grafico_superficie(maximo, mostrar_ponto = FALSE)))
  expect_false(losango(grafico_superficie(sela)))
  expect_match(grafico_superficie(sela, giro = 35, altura = 50)$receita, "theta = 35, phi = 50", fixed = TRUE)

  # O código mostrado roda sozinho, só com o R básico.
  codigo <- utils::capture.output(grafico_superficie(maximo, titulo = "A \"b\"", cores = "cinza", mostrar_codigo = TRUE))
  codigo <- codigo[!grepl("^# ---", codigo)]
  grDevices::pdf(NULL)
  expect_no_error(eval(parse(text = codigo), list2env(list(maximo = maximo), parent = globalenv())))
  grDevices::dev.off()

  # Grava com salvar_figuras(), ao lado das outras.
  pasta <- withr::local_tempdir()
  figura <- grafico_superficie(eclosao)
  suppressMessages(salvar_figuras(tres_d = figura, contornos = grafico_contornos(eclosao), pasta = pasta, resolucao = 80))
  expect_setequal(list.files(pasta), c("tres_d.png", "contornos.png"))
  expect_gt(file.size(file.path(pasta, "tres_d.png")), 5000)

  expect_error(grafico_superficie(sela, giro = 400), "-180 a 180")
  expect_error(grafico_superficie(sela, altura = 100), "0 \\(de lado\\) a 90")
  expect_error(grafico_superficie(sela, faixas = 1), "3 a 20")
  expect_error(grafico_superficie(sela, cores = "azul"), "duas ou mais cores")
  expect_error(grafico_superficie(lm(1:3 ~ 1)), "modelar_superficie")
})
