# comparar_medianas() sem grupos: o Wilcoxon pareado (antes e depois). Os
# números são conferidos contra o wilcox.test() pareado e o effectsize.

# Peso de juvenis antes e depois da troca de ração; um par com as duas
# pesagens iguais e uma linha sem a pesagem final, para conferir a contagem.
dados_pesagens <- function() {
  data.frame(
    peixe  = paste0("P", 1:12),
    antes  = c(21, 24, 19, 26, 22, 20, 25, 23, 18, 27, 24, 20),
    depois = c(23, 29, 20, 26, 28, 21, 31, 24, 22, 29, 23, NA)
  )
}

test_that("pareado: V, p, deslocamento e IC são os do wilcox.test() (depois menos antes)", {
  d <- dados_pesagens()
  resultado <- comparar_medianas(d, antes = antes, depois = depois,
                                 rotulo_antes = "Antes", rotulo_depois = "Depois")
  completos <- d[!is.na(d$depois), ]
  referencia <- suppressWarnings(stats::wilcox.test(
    completos$depois, completos$antes, paired = TRUE, exact = FALSE, conf.int = TRUE))

  expect_s3_class(resultado, "clara_medianas")
  expect_equal(resultado$nomes$analise, "wilcoxon_pareado")
  expect_equal(unname(resultado$teste$v), unname(referencia$statistic))
  expect_equal(unname(resultado$teste$p), referencia$p.value)
  expect_equal(unname(resultado$teste$deslocamento), unname(referencia$estimate))
  expect_equal(unname(c(resultado$teste$ic_inf, resultado$teste$ic_sup)),
               as.numeric(referencia$conf.int))
  expect_equal(resultado$teste$comparacao, "depois - antes")
  expect_equal(as.character(resultado$resumo$medida), c("antes", "depois", "diferenca"))
  expect_equal(resultado$resumo$mediana,
               c(median(completos$antes), median(completos$depois),
                 median(completos$depois - completos$antes)))
  expect_equal(resultado$amostra$usadas, 11L)
  expect_equal(resultado$amostra$excluidas, 1L)
  expect_equal(resultado$amostra$iguais, 1L)
})

test_that("pareado: sem empates nem zeros, o p é exato", {
  d <- data.frame(antes  = c(10, 12, 11, 14, 13, 15, 9, 16),
                  depois = c(11.5, 15, 10.2, 18, 13.4, 21, 9.3, 23))
  resultado <- comparar_medianas(d, antes = antes, depois = depois)
  referencia <- stats::wilcox.test(d$depois, d$antes, paired = TRUE, exact = TRUE,
                                   conf.int = TRUE)
  expect_equal(unname(resultado$teste$p), referencia$p.value)
  expect_equal(unname(resultado$teste$deslocamento), unname(referencia$estimate))
})

test_that("pareado: a unilateral segue o wilcox.test(), com o IC aberto", {
  d <- dados_pesagens()
  completos <- d[!is.na(d$depois), ]
  maior <- comparar_medianas(d, antes = antes, depois = depois, alternativa = "maior")
  menor <- comparar_medianas(d, antes = antes, depois = depois, alternativa = "menor")
  p_ref <- function(lado) suppressWarnings(stats::wilcox.test(
    completos$depois, completos$antes, paired = TRUE, exact = FALSE,
    alternative = lado))$p.value

  expect_equal(unname(maior$teste$p), p_ref("greater"))
  expect_equal(unname(menor$teste$p), p_ref("less"))
  expect_equal(maior$teste$ic_sup, Inf)
  expect_equal(menor$teste$ic_inf, -Inf)
  expect_match(escrever_resultados(maior)$teste, "Wilcoxon pareado unilateral")
  expect_match(escrever_resultados(maior)$teste, "tendem a ser maiores que em antes")
})

test_that("pareado: r é a bisserial dos postos pareada do effectsize", {
  d <- dados_pesagens()
  completos <- d[!is.na(d$depois), ]
  efeito <- comparar_medianas(d, antes = antes, depois = depois) |> medir_efeito()
  referencia <- effectsize::rank_biserial(completos$depois, completos$antes, paired = TRUE)

  expect_equal(efeito$medida, "r (bisserial dos postos)")
  expect_equal(efeito$valor, referencia$r_rank_biserial)
  expect_equal(efeito$ic_inf, referencia$CI_low)
})

test_that("pareado: o pressuposto é a assimetria das diferenças", {
  d <- dados_pesagens()
  resultado <- comparar_medianas(d, antes = antes, depois = depois)
  dif <- stats::na.omit(d$depois - d$antes)
  desvios <- dif - mean(dif)
  expect_equal(resultado$pressupostos$valor, mean(desvios^3) / mean(desvios^2)^1.5)
  expect_match(resultado$pressupostos$leitura, "sem assimetria forte")

  # Uma diferença muito maior que as outras deixa as diferenças assimétricas,
  # e o alerta diz o que o teste passa a comparar.
  torta <- data.frame(antes = c(10, 11, 12, 13, 14, 15, 16, 17),
                      depois = c(10.5, 11.4, 12.6, 13.3, 14.8, 15.2, 16.7, 40))
  assimetrico <- comparar_medianas(torta, antes = antes, depois = depois)
  expect_match(assimetrico$pressupostos$leitura, "assimetria forte")
  expect_match(escrever_resultados(assimetrico)$alerta, "fortemente assimétricas")
})

test_that("a receita copiada dá o mesmo resultado", {
  d <- dados_pesagens()
  saida <- capture.output(
    pares <- comparar_medianas(d, antes = antes, depois = depois, mostrar_codigo = TRUE)
  )
  copia <- suppressWarnings(rodar_receita_copiada(receita_mostrada(saida), list(d = d)))
  expect_equal(copia$teste, pares$teste)
  expect_equal(copia$resumo, pares$resumo)
  expect_equal(copia$pressupostos, pares$pressupostos)
})

test_that("textos, tabelas e gráfico servem ao Wilcoxon pareado", {
  d <- dados_pesagens()
  pares <- comparar_medianas(d, antes = antes, depois = depois,
                             rotulo_resposta = "Peso (g)",
                             rotulo_antes = "Antes", rotulo_depois = "Depois")
  textos <- escrever_resultados(pares)
  expect_false(any(grepl("<<", unlist(textos), fixed = TRUE)))
  expect_match(textos$teste, "^Em Peso \\(g\\), houve")
  expect_match(textos$teste, "de Antes para Depois")
  expect_match(textos$amostra, "Em 1 par as duas medidas foram iguais")
  expect_match(textos$legenda_figura, "uma observação de Peso (g), em Antes", fixed = TRUE)

  # Sem rótulo da medida, a frase vai direto ao ponto.
  sem_rotulo <- comparar_medianas(d, antes = antes, depois = depois) |> escrever_resultados()
  expect_match(sem_rotulo$teste, "^Houve evidência")
  expect_no_match(sem_rotulo$legenda_figura, "Valor medido")

  expect_equal(exibir_teste(pares)$body$dataset$Comparação, "Depois − Antes")
  expect_equal(exibir_resumo(pares)$body$dataset$Medida,
               c("Antes", "Depois", "Diferença (Depois − Antes)"))

  expect_s3_class(grafico_medianas(pares), "ggplot")
  expect_s3_class(grafico_medianas(pares, mostrar_pontos = FALSE, fonte = "serif"), "ggplot")
  expect_error(grafico_boxplot(pares), "compara grupos")
  expect_error(grafico_qq(pares), "simetria das diferenças")
  expect_output(print(pares), "Wilcoxon pareado")
  expect_output(print(pares), "fora dos postos")
})

test_that("as mensagens explicam o que falta ou sobra", {
  d <- dados_pesagens()
  expect_error(comparar_medianas(d, resposta = depois), "resposta = e grupos =")
  expect_error(comparar_medianas(d, antes = antes), "as duas colunas")
  expect_error(comparar_medianas(d, resposta = depois, antes = antes, depois = depois),
               "tire resposta")
  expect_error(comparar_medianas(d, grupos = peixe, antes = antes, depois = depois),
               "tire grupos")
  expect_error(comparar_medianas(d, antes = antes, depois = peixe), "numéricas")
  expect_error(comparar_medianas(d, antes = antes, depois = antes), "colunas diferentes")
  expect_error(comparar_medianas(d, antes = antes, depois = depois, ajuste_p = "bh"),
               "esse argumento é")
  expect_error(comparar_medianas(d[1:5, ], antes = antes, depois = depois),
               "pelo menos 6 pares")
  expect_error(comparar_medianas(d, resposta = depois, grupos = peixe,
                                 rotulo_antes = "Antes"), "Wilcoxon pareado")

  # As figuras de outras análises recusam o resultado e apontam a dele; o
  # Wilcoxon pareado não tem comparações de Dunn.
  resultado <- comparar_medianas(d, antes = antes, depois = depois)
  expect_error(grafico_medias(resultado), "a figura é grafico_medianas")
  expect_error(grafico_interacao(resultado), "a figura é grafico_medianas")
  erro <- tryCatch(grafico_pares(resultado), error = conditionMessage)
  expect_match(erro, "a figura é grafico_medianas")
  expect_no_match(erro, "Dunn")
})
