# comparar_medias() sem grupos: o teste t de uma amostra (referencia) e o
# pareado (antes e depois). Os números são conferidos contra o t.test(), o
# effectsize e o shapiro.test().

# Peso de tilápias no início e no fim do cultivo; uma linha sem o peso
# final, para conferir a exclusão.
dados_pesos <- function() {
  d <- data.frame(
    tanque       = paste0("T", 1:12),
    peso_inicial = c(10.2, 11.5, 12.1, 9.8, 13.0, 11.1, 12.4, 10.9, 9.5, 13.3, 11.8, 10.4),
    peso_final   = c(41.3, 44.0, 45.9, 40.1, 47.2, 43.4, 49.8, 46.2, 43.7, 52.4, 48.9, NA)
  )
  d
}

# Uma amostra --------------------------------------------------------------------

test_that("uma amostra: t, gl, p e IC são os do t.test() com mu", {
  d <- dados_pesos()
  resultado <- comparar_medias(d, resposta = peso_final, referencia = 45)
  referencia <- stats::t.test(d$peso_final, mu = 45)

  expect_s3_class(resultado, "clara_medias")
  expect_equal(resultado$nomes$analise, "teste_t_uma_amostra")
  expect_equal(unname(resultado$teste$t), unname(referencia$statistic))
  expect_equal(unname(resultado$teste$gl), unname(referencia$parameter))
  expect_equal(unname(resultado$teste$p), referencia$p.value)
  expect_equal(unname(resultado$teste$media), unname(referencia$estimate))
  expect_equal(unname(resultado$teste$diferenca), unname(referencia$estimate) - 45)
  expect_equal(unname(c(resultado$teste$ic_inf, resultado$teste$ic_sup)),
               as.numeric(referencia$conf.int) - 45)
  expect_equal(resultado$resumo$n, 11L)
  expect_equal(unname(c(resultado$resumo$ic_inf, resultado$resumo$ic_sup)),
               as.numeric(referencia$conf.int))
  expect_equal(resultado$amostra$excluidas, 1L)
  expect_equal(resultado$pressupostos$p,
               stats::shapiro.test(stats::na.omit(d$peso_final))$p.value)
})

test_that("uma amostra: a unilateral segue o t.test(), com o IC aberto", {
  d <- dados_pesos()
  maior <- comparar_medias(d, resposta = peso_final, referencia = 45, alternativa = "maior")
  menor <- comparar_medias(d, resposta = peso_final, referencia = 45, alternativa = "menor")

  expect_equal(unname(maior$teste$p),
               stats::t.test(d$peso_final, mu = 45, alternative = "greater")$p.value)
  expect_equal(unname(menor$teste$p),
               stats::t.test(d$peso_final, mu = 45, alternative = "less")$p.value)
  expect_equal(maior$teste$ic_sup, Inf)
  expect_equal(menor$teste$ic_inf, -Inf)
  expect_match(escrever_resultados(maior)$teste, "unilateral")
})

test_that("uma amostra: d e g são os do effectsize", {
  d <- dados_pesos()
  efeito <- comparar_medias(d, resposta = peso_final, referencia = 45) |> medir_efeito()
  x <- stats::na.omit(d$peso_final)

  expect_equal(efeito$valor[1], effectsize::cohens_d(x, mu = 45)$Cohens_d)
  expect_equal(efeito$valor[2], effectsize::hedges_g(x, mu = 45)$Hedges_g)
})

# Pareado -----------------------------------------------------------------------

test_that("pareado: t, gl, p e IC são os do t.test() pareado (depois menos antes)", {
  d <- dados_pesos()
  resultado <- comparar_medias(d, antes = peso_inicial, depois = peso_final,
                               rotulo_antes = "Início", rotulo_depois = "Fim")
  completos <- d[!is.na(d$peso_final), ]
  referencia <- stats::t.test(completos$peso_final, completos$peso_inicial, paired = TRUE)

  expect_equal(resultado$nomes$analise, "teste_t_pareado")
  expect_equal(unname(resultado$teste$t), unname(referencia$statistic))
  expect_equal(unname(resultado$teste$p), referencia$p.value)
  expect_equal(unname(resultado$teste$diferenca), unname(referencia$estimate))
  expect_equal(unname(c(resultado$teste$ic_inf, resultado$teste$ic_sup)),
               as.numeric(referencia$conf.int))
  expect_equal(resultado$teste$comparacao, "peso_final - peso_inicial")
  expect_equal(as.character(resultado$resumo$medida),
               c("peso_inicial", "peso_final", "diferenca"))
  expect_equal(resultado$resumo$media[3], mean(completos$peso_final - completos$peso_inicial))
  expect_equal(resultado$amostra$usadas, 11L)
  expect_equal(resultado$pressupostos$pressuposto, "Normalidade das diferenças")
  expect_equal(resultado$pressupostos$p,
               stats::shapiro.test(completos$peso_final - completos$peso_inicial)$p.value)
})

test_that("pareado: dz é a média das diferenças sobre o DP delas", {
  d <- dados_pesos()
  efeito <- comparar_medias(d, antes = peso_inicial, depois = peso_final) |> medir_efeito()
  diferencas <- stats::na.omit(d$peso_final - d$peso_inicial)

  expect_equal(efeito$medida, c("dz de Cohen", "gz de Hedges"))
  expect_equal(efeito$valor[1], mean(diferencas) / stats::sd(diferencas))
})

test_that("pareado: a unilateral \"menor\" é depois menor que antes", {
  d <- dados_pesos()
  resultado <- comparar_medias(d, antes = peso_inicial, depois = peso_final,
                               alternativa = "menor")
  completos <- d[!is.na(d$peso_final), ]

  expect_equal(unname(resultado$teste$p),
               stats::t.test(completos$peso_final, completos$peso_inicial, paired = TRUE,
                             alternative = "less")$p.value)
  expect_match(escrever_resultados(resultado)$poder, "sentido contrário")
})

# A receita mostrada ------------------------------------------------------------

test_that("a receita copiada dá o mesmo resultado, nas duas análises", {
  d <- dados_pesos()
  saida <- capture.output(
    uma <- comparar_medias(d, resposta = peso_final, referencia = 45, mostrar_codigo = TRUE)
  )
  copia <- rodar_receita_copiada(receita_mostrada(saida), list(d = d))
  expect_equal(copia$teste, uma$teste)
  expect_equal(copia$resumo, uma$resumo)

  saida <- capture.output(
    pares <- comparar_medias(d, antes = peso_inicial, depois = peso_final, mostrar_codigo = TRUE)
  )
  copia <- rodar_receita_copiada(receita_mostrada(saida), list(d = d))
  expect_equal(copia$teste, pares$teste)
  expect_equal(copia$resumo, pares$resumo)
})

# As funções para qualquer análise ---------------------------------------------

test_that("textos, tabelas e gráficos servem às duas análises", {
  d <- dados_pesos()
  uma <- comparar_medias(d, resposta = peso_final, referencia = 45,
                         rotulo_resposta = "Peso final (g)")
  pares <- comparar_medias(d, antes = peso_inicial, depois = peso_final,
                           rotulo_resposta = "Peso (g)",
                           rotulo_antes = "Início", rotulo_depois = "Fim")

  textos_uma <- escrever_resultados(uma)
  textos_pares <- escrever_resultados(pares)
  todos <- c(unlist(textos_uma), unlist(textos_pares))
  expect_false(any(grepl("<<", todos, fixed = TRUE)))
  expect_match(textos_uma$teste, "valor de referência, igual a 45")
  expect_match(textos_pares$teste, "Fim menos Início")
  expect_match(textos_pares$teste, "^Em Peso \\(g\\), houve")
  expect_match(textos_uma$teste, "teste t de uma amostra \\(")

  # Sem rótulo da medida, a frase do pareado vai direto ao ponto.
  sem_rotulo <- comparar_medias(d, antes = peso_inicial, depois = peso_final,
                                alternativa = "maior") |> escrever_resultados()
  expect_match(sem_rotulo$teste, "^Houve evidência")
  expect_match(sem_rotulo$teste, "teste t pareado unilateral")
  expect_no_match(sem_rotulo$legenda_figura, "Valor medido")
  expect_match(textos_pares$legenda_figura, "uma observação de Peso (g), em Início", fixed = TRUE)

  expect_equal(exibir_teste(uma)$body$dataset$Referência, "45,00")
  expect_equal(exibir_teste(pares)$body$dataset$Comparação, "Fim − Início")
  expect_equal(exibir_resumo(uma)$body$dataset$Variável, "Peso final (g)")
  expect_equal(exibir_resumo(pares)$body$dataset$Medida,
               c("Início", "Fim", "Diferença (Fim − Início)"))

  expect_s3_class(grafico_medias(uma), "ggplot")
  expect_s3_class(grafico_medias(pares, haste = "dp", mostrar_barras = FALSE), "ggplot")
  expect_s3_class(grafico_qq(uma), "ggplot")
  expect_s3_class(grafico_qq(pares), "ggplot")
  expect_error(grafico_residuos(pares), "grafico_qq")
  expect_error(grafico_boxplot(uma), "compara grupos")
  expect_error(grafico_pares(pares), "resultado\\$teste")
  expect_output(print(uma), "Teste t de uma amostra")
  expect_output(print(pares), "Teste t pareado")
})

# As mensagens ------------------------------------------------------------------

test_that("as mensagens explicam o que falta ou sobra", {
  d <- dados_pesos()
  expect_error(comparar_medias(d, resposta = peso_final), "referencia =")
  expect_error(comparar_medias(d, resposta = peso_final, grupos = tanque, referencia = 45),
               "não há grupos")
  expect_error(comparar_medias(d, antes = peso_inicial), "as duas colunas")
  expect_error(comparar_medias(d, resposta = peso_final, antes = peso_inicial,
                               depois = peso_final), "tire resposta")
  expect_error(comparar_medias(d, resposta = peso_final, referencia = "45"), "um número só")
  expect_error(comparar_medias(d, antes = peso_inicial, depois = tanque), "numéricas")
  expect_error(comparar_medias(d, antes = peso_inicial, depois = peso_inicial),
               "colunas diferentes")
  expect_error(comparar_medias(d, resposta = peso_final, referencia = 45,
                               variancias_iguais = TRUE), "esse argumento é")
  expect_error(comparar_medias(d, resposta = peso_final, referencia = 45,
                               rotulo_antes = "Início"), "pareado")
  expect_error(comparar_medias(d, resposta = peso_final, grupos = tanque,
                               rotulo_depois = "Fim"), "pareado")
})
