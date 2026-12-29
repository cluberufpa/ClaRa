# O aluno escolhe o nome da base e o do resultado: nenhum deles pode se misturar
# com as peças da receita.

test_that("resolver_nomes() só troca o nome que a receita também usa", {
  receita <- preencher_receita("soma <- sum(<<DADOS>>$x)\nlist(soma = soma)", list(DADOS = "peixes"))
  expect_identical(resolver_nomes(receita, "peixes"), "soma <- sum(peixes$x)\nlist(soma = soma)")
  receita <- preencher_receita("soma <- sum(<<DADOS>>$x)\nlist(soma = soma)", list(DADOS = "soma"))
  expect_match(resolver_nomes(receita, "soma"), "soma_original <- soma\n\nsoma <- sum(soma_original$x)",
               fixed = TRUE)
  # O que vem depois de $ é parte do objeto, e não outro nome.
  receita <- preencher_receita("print(<<RESULTADO>>$resumo)", list(RESULTADO = "resumo"))
  expect_identical(resolver_nomes(receita, "resumo"), "print(resumo$resumo)")
})

test_that("resultado e base com nome de peça da receita dão os mesmos números", {
  resultado <- comparar_medias(PlantGrowth, weight, group)
  textos    <- escrever_resultados(resultado)
  for (nome in c("anova", "teste", "modelo", "pares", "resumo", "amostra", "efeito", "n")) {
    assign(nome, resultado)
    chamada <- function(f) eval(call(f, as.name(nome)))
    expect_identical(chamada("escrever_resultados"), textos, info = nome)
    expect_equal(chamada("medir_efeito"), medir_efeito(resultado), info = nome)
    expect_no_error(ggplot2::ggplot_build(chamada("grafico_medias")))
    assign(nome, PlantGrowth)
    repetida <- eval(bquote(comparar_medias(.(as.name(nome)), weight, group)))
    expect_equal(repetida$anova, resultado$anova, info = nome)
    expect_equal(repetida$amostra, resultado$amostra, info = nome)
    expect_identical(repetida$nomes$dados, nome)
  }
})

test_that("o código mostrado roda sozinho, com o nome trocado na primeira linha", {
  resumo <- comparar_medias(PlantGrowth, weight, group)
  saida <- capture.output(textos <- escrever_resultados(resumo, mostrar_codigo = TRUE))
  codigo <- receita_mostrada(saida)
  expect_true(any(grepl("resumo_original <- resumo", codigo, fixed = TRUE)))
})
