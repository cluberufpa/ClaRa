# Medidas repetidas em comparar_medias(), contra as contas do R comum.

percas <- subset(percas_hipoxia, grupo == "Aquecimento agudo a 23 °C" &
                   is.element(saturacao_ar_pct, c(30, 50, 70, 90)))

# As medidas no formato largo, só com quem tem todas.
no_largo <- function(dados, resposta, grupos, individuo) {
  medidas <- tapply(dados[[resposta]], list(as.character(dados[[individuo]]), dados[[grupos]]), mean)
  medidas[complete.cases(medidas), , drop = FALSE]
}

test_that("F, Mauchly, épsilon e p corrigido batem com o R comum", {
  r <- esgana_gata_ruido |>
    comparar_medias(resposta = velocidade_mm_s, grupos = ruido_visual, individuo = id_peixe)
  largo   <- no_largo(esgana_gata_ruido, "velocidade_mm_s", "ruido_visual", "id_peixe")
  modelo  <- lm(largo ~ 1)
  comum   <- anova(modelo, X = ~ 1, test = "Spherical")
  mauchly <- mauchly.test(modelo, X = ~ 1)

  expect_equal(r$nomes$analise, "medidas_repetidas")
  expect_equal(r$teste$f, comum$F[1])
  expect_equal(r$teste$p, comum$`G-G Pr`[1])
  expect_equal(r$teste$p_sem_correcao, comum$`Pr(>F)`[1])
  expect_equal(r$teste$epsilon, 0.898, tolerance = 0.001)
  expect_equal(r$teste$gl, 3 * r$teste$epsilon)
  expect_equal(r$teste$gl_residuos, 429 * r$teste$epsilon)
  expect_equal(unname(r$pressupostos$estatistica[2]), unname(mauchly$statistic))
  expect_equal(r$pressupostos$p[2], mauchly$p.value)
  expect_match(r$pressupostos$leitura[2], "já está no p")
})

test_that("o F é o do aov() com Error(), e os pares são testes t pareados com Bonferroni", {
  r <- percas |>
    comparar_medias(resposta = consumo_o2_mg_kg_h, grupos = saturacao_ar_pct,
                    individuo = id_peixe, esfericidade = TRUE)
  com_erro <- summary(aov(consumo_o2_mg_kg_h ~ saturacao_ar_pct + Error(id_peixe), data = r$dados))
  expect_equal(r$teste$f, com_erro[[2]][[1]]$`F value`[1])
  expect_equal(r$teste$p, com_erro[[2]][[1]]$`Pr(>F)`[1])
  expect_equal(c(r$teste$gl, r$teste$gl_residuos), c(3, 36))

  largo <- no_largo(percas, "consumo_o2_mg_kg_h", "saturacao_ar_pct", "id_peixe")
  par   <- t.test(largo[, "90"], largo[, "50"], paired = TRUE, conf.level = 1 - 0.05 / 6)
  linha <- r$pares[r$pares$comparacao == "90-50", ]
  expect_equal(linha$p_ajustado, min(1, 6 * par$p.value))
  expect_equal(c(linha$ic_inf, linha$ic_sup), as.numeric(par$conf.int))

  # O p ajustado e o intervalo dizem a mesma coisa.
  expect_equal(r$pares$p_ajustado < 0.05, r$pares$ic_inf > 0 | r$pares$ic_sup < 0)
})

test_that("quem não tem todas as medidas sai inteiro e é nomeado", {
  r <- percas |>
    comparar_medias(resposta = consumo_o2_mg_kg_h, grupos = saturacao_ar_pct, individuo = id_peixe)
  expect_equal(r$amostra$individuos, 13)
  expect_equal(r$amostra$individuos_excluidos, 3)
  expect_equal(nrow(r$incompletos), 3)
  expect_equal(r$resumo$n, rep(13L, 4))
  textos <- escrever_resultados(r)
  expect_match(textos$amostra, "De 16 indivíduos, 3 (Balt", fixed = TRUE)
  expect_match(textos$amostra, "ficaram 13")
  expect_output(print(r), "3 indivíduos saíram")
})

test_that("os textos dizem se há correção e alertam quando ela falta", {
  com <- esgana_gata_ruido |>
    comparar_medias(resposta = velocidade_mm_s, grupos = ruido_visual, individuo = id_peixe) |>
    escrever_resultados()
  sem <- esgana_gata_ruido |>
    comparar_medias(resposta = velocidade_mm_s, grupos = ruido_visual, individuo = id_peixe,
                    esfericidade = TRUE) |>
    escrever_resultados()
  expect_match(com$teste, "*F*(2,69; 385,05) = 373,70", fixed = TRUE)
  expect_match(com$teste, "Greenhouse-Geisser")
  expect_match(com$nota_anova, "p (G-G)", fixed = TRUE)
  expect_match(sem$teste, "*F*(3, 429) = 373,70", fixed = TRUE)
  expect_match(sem$alerta, "esfericidade = FALSE", fixed = TRUE)
  expect_no_match(paste(unlist(com), collapse = " "), "Tukey")
})

test_that("o efeito traz o η² parcial e o generalizado", {
  r <- esgana_gata_ruido |>
    comparar_medias(resposta = velocidade_mm_s, grupos = ruido_visual, individuo = id_peixe)
  efeito <- medir_efeito(r)
  sq <- r$anova$sq
  expect_equal(efeito$medida, c("η² parcial", "η² generalizado"))
  expect_equal(efeito$valor, c(sq[2] / (sq[2] + sq[3]), sq[2] / sum(sq)))
})

test_that("tabelas e figuras funcionam, com e sem a correção", {
  r <- percas |>
    comparar_medias(resposta = consumo_o2_mg_kg_h, grupos = saturacao_ar_pct, individuo = id_peixe)
  s <- percas |>
    comparar_medias(resposta = consumo_o2_mg_kg_h, grupos = saturacao_ar_pct, individuo = id_peixe,
                    esfericidade = TRUE)
  expect_true(is.element("p (G-G)", exibir_teste(r)$col_keys))
  expect_false(is.element("p (G-G)", exibir_teste(s)$col_keys))
  expect_s3_class(exibir_resumo(r), "flextable")
  for (figura in list(grafico_medias(r), grafico_medias(r, mostrar_pontos = FALSE), grafico_pares(r),
                      grafico_residuos(r), grafico_qq(r), grafico_boxplot(r))) {
    expect_no_error(ggplot2::ggplot_build(figura))
  }
  expect_match(grafico_medias(r)$labels$subtitle, "linhas: o mesmo indivíduo")
})

test_that("com menos indivíduos que condições, a esfericidade fica sem teste", {
  poucos <- subset(esgana_gata_ruido, is.element(id_peixe, unique(id_peixe)[1:3]))
  r <- poucos |>
    comparar_medias(resposta = velocidade_mm_s, grupos = ruido_visual, individuo = id_peixe)
  expect_true(is.na(r$pressupostos$p[2]))
  expect_match(r$pressupostos$leitura[2], "sem como testar")
  expect_match(escrever_resultados(r)$pressupostos, "pelo Mauchly: sem como testar")
})

test_that("os erros dizem o que fazer", {
  repetidas <- rbind(percas, percas[1, ])
  expect_error(comparar_medias(repetidas, resposta = consumo_o2_mg_kg_h, grupos = saturacao_ar_pct,
                               individuo = id_peixe), "Resuma antes")
  duas <- subset(percas, saturacao_ar_pct > 60)
  expect_error(comparar_medias(duas, resposta = consumo_o2_mg_kg_h, grupos = saturacao_ar_pct,
                               individuo = id_peixe), "antes = e depois =")
  expect_error(comparar_medias(percas, resposta = consumo_o2_mg_kg_h, grupos = saturacao_ar_pct,
                               individuo = id_peixe, variancias_iguais = TRUE), "variancias_iguais")
  expect_error(comparar_medias(percas, resposta = consumo_o2_mg_kg_h, grupos = saturacao_ar_pct,
                               individuo = nao_existe), "Coluna não encontrada")
  expect_error(comparar_medias(percas, resposta = consumo_o2_mg_kg_h, grupos = saturacao_ar_pct,
                               individuo = id_peixe, alternativa = "maior"))
  expect_error(comparar_medias(percas, resposta = consumo_o2_mg_kg_h, grupos = saturacao_ar_pct,
                               esfericidade = TRUE), "individuo =")
  copia <- data.frame(peixe = rep(1:5, 3), dia = rep(c("a", "b", "c"), each = 5),
                      peso = c(1, 4, 2, 6, 3, 2, 5, 3, 7, 4, 9, 1, 4, 4, 8))
  expect_error(comparar_medias(copia, resposta = peso, grupos = dia, individuo = peixe),
               "mesmo valor em todos")
  copia$peixe <- 1:15
  expect_error(comparar_medias(copia, resposta = peso, grupos = dia, individuo = peixe),
               "pelo menos 3 indivíduos")
})
