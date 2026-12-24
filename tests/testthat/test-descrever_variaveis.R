# descrever_variaveis(): medidas (média, mediana) e frequências, sem teste.

test_that("as medidas por grupo batem com o R comum", {
  r <- pinguins |>
    descrever_variaveis(c(comprimento_nadadeira_mm, massa_g), grupos = c(especie, sexo), medida = "media")
  com_sexo <- pinguins[!is.na(pinguins$sexo), ]
  alvo <- r$resumo[r$resumo$variavel == "massa_g" & r$resumo$especie == "Gentoo" & r$resumo$sexo == "macho", ]
  x <- com_sexo$massa_g[com_sexo$especie == "Gentoo" & com_sexo$sexo == "macho"]
  expect_equal(alvo$n, sum(!is.na(x)))
  expect_equal(alvo$media, mean(x))
  expect_equal(alvo$dp, sd(x))
  expect_equal(alvo$cv, 100 * sd(x) / mean(x))
  expect_equal(c(alvo$q1, alvo$mediana, alvo$q3), unname(quantile(x, c(.25, .5, .75))))
  expect_equal(c(alvo$minimo, alvo$maximo), range(x))
  # Os 11 pinguins sem sexo ficam de fora, e a conta aparece.
  expect_equal(r$amostra$excluidas, 11)
  expect_equal(nrow(r$resumo), 12)
  expect_match(escrever_resultados(r)$amostra, "11 linhas da base ficaram de fora")
})

test_that("os valores que faltam são contados em cada variável", {
  r <- pinguins |> descrever_variaveis(massa_g, medida = "mediana")
  expect_equal(r$resumo$faltantes, 2)
  expect_equal(r$resumo$n, 342)
  expect_equal(r$resumo$mediana, median(pinguins$massa_g, na.rm = TRUE))
  expect_match(escrever_resultados(r)$amostra, "Faltam valores em massa_g \\(2\\)")
})

test_that("a contagem de parasitos, muito assimétrica, pede a mediana", {
  x <- lebistes_parasitos$contagem_parasitos
  media   <- lebistes_parasitos |> descrever_variaveis(contagem_parasitos, medida = "media")
  mediana <- lebistes_parasitos |> descrever_variaveis(contagem_parasitos, medida = "mediana")
  d <- x - mean(x)
  expect_equal(media$resumo$assimetria, mean(d^3) / mean(d^2)^1.5)
  expect_match(escrever_resultados(media)$alerta, "muito assimétrica")
  expect_no_match(escrever_resultados(mediana)$alerta, "muito assimétrica")
  # A ClaRa avisa, mas não troca a medida escrita.
  expect_equal(media$nomes$medida, "media")
  expect_output(print(media), "medida = \"mediana\"")
  tabela <- exibir_resumo(mediana, casas = 0)$body$dataset
  expect_equal(tabela$Mediana, "0")
  expect_equal(tabela$`Q1 a Q3`, "0 a 1")
})

test_that("as frequências de várias variáveis batem com table()", {
  r <- lebistes_parasitos |>
    descrever_variaveis(c(sexo, trecho_rio), medida = "frequencias", acumulada = TRUE,
                        rotulos = c(sexo = "Sexo", trecho_rio = "Trecho do rio"))
  sexo <- r$frequencias[r$frequencias$variavel == "sexo", ]
  esperado <- table(lebistes_parasitos$sexo)
  expect_equal(sexo$n, as.vector(esperado[sexo$categoria]))
  expect_equal(sexo$proporcao, as.vector(prop.table(esperado)[sexo$categoria]))
  expect_equal(sexo$proporcao_acumulada, cumsum(sexo$proporcao))
  tabela <- exibir_resumo(r)$body$dataset
  expect_equal(tabela$Variável[c(1, 2, 5)], c("Sexo", "", "Trecho do rio"))
  expect_equal(sum(tabela$Categoria == "Total"), 2)
  expect_equal(tail(tabela$n, 1), 4715)
})

test_that("as frequências por grupo são porcentagens dentro do grupo, na ordem dos níveis", {
  r <- lagostas_kelp_sexo |>
    descrever_variaveis(mes_nome, grupos = sexo, medida = "frequencias")
  esperado <- table(lagostas_kelp_sexo$mes_nome, lagostas_kelp_sexo$sexo)
  tabela <- exibir_resumo(r)$body$dataset
  expect_equal(tabela$mes_nome, c(levels(lagostas_kelp_sexo$mes_nome), "Total"))
  machos <- r$frequencias[r$frequencias$sexo == "macho", ]
  expect_equal(machos$n, as.vector(esperado[, "macho"]))
  expect_equal(machos$proporcao, as.vector(prop.table(esperado, 2)[, "macho"]))
})

test_that("a categoria ausente num grupo aparece com zero, e dois grupos têm as suas colunas", {
  base <- data.frame(local = c("A", "A", "B", "B"), sexo = c("f", "m", "f", "f"),
                     fase = c("jovem", "adulto", "jovem", "jovem"))
  um <- base |> descrever_variaveis(fase, grupos = local, medida = "frequencias")
  expect_equal(um$frequencias$n, c(1, 1, 0, 2))
  dois <- base |> descrever_variaveis(fase, grupos = c(local, sexo), medida = "frequencias")
  tabela <- exibir_resumo(dois)$body$dataset
  expect_named(tabela, c("local", "fase", "f", "m"))
  # B não tem machos: a célula fica vazia, e não com 0%.
  expect_equal(tabela$m[as.character(tabela$local) == "B"], c("", "", ""))
})

test_that("as classes batem com cut(), incluem o limite inferior e guardam as vazias", {
  x <- lagostas_kelp_sexo$comprimento_cefalotorax_mm
  r <- lagostas_kelp_sexo |>
    descrever_variaveis(comprimento_cefalotorax_mm, medida = "frequencias", amplitude_classe = 5)
  esperado <- table(cut(x, seq(20, 105, 5), right = FALSE))
  expect_equal(r$frequencias$n, as.vector(esperado))
  expect_equal(r$frequencias$categoria[1], "20 a 25")
  expect_true(any(r$frequencias$n == 0))
  # 0,3 fica na classe que começa em 0,3, apesar da conta com decimais.
  base <- data.frame(x = c(0.1, 0.3, 0.6, 0.7))
  decimais <- base |> descrever_variaveis(x, medida = "frequencias", amplitude_classe = 0.1)
  expect_equal(decimais$frequencias$categoria[decimais$frequencias$n == 1],
               c("0,1 a 0,2", "0,3 a 0,4", "0,6 a 0,7", "0,7 a 0,8"))
})

test_that("uma observação só, valores iguais e negativos não quebram o resumo", {
  base <- data.frame(g = c("a", "b", "b", "b", "c", "c"), x = c(1, 5, 5, 5, -2, 3))
  r <- base |> descrever_variaveis(x, grupos = g, medida = "media")
  expect_true(is.na(r$resumo$dp[1]))
  expect_equal(r$resumo$dp[2], 0)
  expect_true(all(is.na(r$resumo$assimetria)))
  expect_true(is.na(r$resumo$cv[3]))
  expect_match(escrever_resultados(r)$alerta, "menos de 5 valores")
  expect_equal(exibir_resumo(r, casas = 1)$body$dataset$`Média ± DP`[1], "1,0")
})

test_that("um grupo sem nenhum valor aparece com n = 0, sem aviso do R", {
  base <- data.frame(g = rep(c("a", "b"), each = 5), x = c(1:5, rep(NA, 5)))
  expect_no_warning(r <- base |> descrever_variaveis(x, grupos = g, medida = "media"))
  expect_equal(r$resumo$n, c(5, 0))
  expect_equal(exibir_resumo(r)$body$dataset$`Mínimo a máximo`[2], "")
  expect_no_warning(escrever_resultados(r))
})

test_that("as figuras são grafico_boxplot() e grafico_proporcoes()", {
  casos <- list(
    pinguins |> descrever_variaveis(massa_g, medida = "media"),
    pinguins |> descrever_variaveis(c(massa_g, comprimento_bico_mm), grupos = especie, medida = "media"),
    pinguins |> descrever_variaveis(massa_g, grupos = c(especie, sexo), medida = "mediana")
  )
  for (caso in casos) {
    expect_no_error(ggplot2::ggplotGrob(grafico_boxplot(caso, titulo = "Pinguins", fonte = "serif")))
    expect_error(grafico_proporcoes(caso), "grafico_boxplot")
  }
  frequencias <- list(
    lebistes_parasitos |> descrever_variaveis(c(sexo, trecho_rio), medida = "frequencias"),
    lagostas_kelp_sexo |> descrever_variaveis(mes_nome, grupos = c(sitio, sexo), medida = "frequencias"),
    lagostas_kelp_sexo |> descrever_variaveis(comprimento_cefalotorax_mm, grupos = sexo,
                                              medida = "frequencias", amplitude_classe = 10)
  )
  for (caso in frequencias) {
    expect_no_error(ggplot2::ggplotGrob(grafico_proporcoes(caso)))
    expect_no_error(ggplot2::ggplotGrob(grafico_proporcoes(caso, mostrar_contagens = FALSE, explicacao = FALSE)))
    expect_error(grafico_boxplot(caso), "grafico_proporcoes")
  }
})

test_that("a descrição não tem teste, efeito nem resíduos", {
  r <- pinguins |> descrever_variaveis(massa_g, medida = "media")
  for (f in list(exibir_teste, medir_efeito, grafico_residuos, grafico_qq)) {
    expect_error(f(r), "não faz teste")
  }
  expect_error(grafico_medias(r))
})

test_that("as escolhas erradas viram mensagens que ajudam", {
  expect_error(descrever_variaveis(pinguins), "Diga o que descrever")
  expect_error(pinguins |> descrever_variaveis(peso), "não encontrada")
  expect_error(pinguins |> descrever_variaveis(sexo, medida = "media"), "frequencias")
  expect_error(pinguins |> descrever_variaveis(massa_g, medida = "frequencias"), "amplitude_classe")
  expect_error(pinguins |> descrever_variaveis(massa_g, medida = "media", amplitude_classe = 5), "só existe")
  expect_error(pinguins |> descrever_variaveis(massa_g, medida = "frequencias", amplitude_classe = 1), "classes")
  expect_error(pinguins |> descrever_variaveis(massa_g, grupos = c(especie, sexo, ilha)), "até duas")
  expect_error(pinguins |> descrever_variaveis(massa_g, medida = "moda"), "medida aceita só")
  expect_error(pinguins |> descrever_variaveis(massa_g, acumulada = TRUE), "acumulada")
  expect_error(pinguins |> descrever_variaveis(massa_g, rotulos = c(peso = "x")), "rotulos")
  expect_error(pinguins |> descrever_variaveis(massa_g, grupos = massa_g), "duas vezes")
  expect_error(pinguins |> descrever_variaveis(log(massa_g)), "aceita o nome")
})

test_that("com ou sem aspas dá no mesmo", {
  expect_equal(pinguins |> descrever_variaveis(c("massa_g", "comprimento_bico_mm"), grupos = "especie"),
               pinguins |> descrever_variaveis(c(massa_g, comprimento_bico_mm), grupos = especie))
})

test_that("as receitas mostradas rodam sozinhas, sem a ClaRa", {
  pinguins <- as.data.frame(clara::pinguins)
  r <- NULL
  saida <- capture.output(
    r <- pinguins |> descrever_variaveis(c(massa_g, comprimento_bico_mm), grupos = c(especie, sexo),
                                         medida = "media", mostrar_codigo = TRUE))
  copiado <- rodar_receita_copiada(receita_mostrada(saida), list(pinguins = pinguins))
  expect_equal(copiado$resumo, r$resumo)

  lagostas <- lagostas_kelp_sexo
  f <- NULL
  saida <- capture.output(
    f <- lagostas |> descrever_variaveis(comprimento_cefalotorax_mm, grupos = sexo, medida = "frequencias",
                                         amplitude_classe = 10, mostrar_codigo = TRUE))
  copiado <- rodar_receita_copiada(receita_mostrada(saida), list(lagostas = lagostas))
  expect_equal(copiado$frequencias, f$frequencias)

  saida <- capture.output(tabela <- exibir_resumo(f, mostrar_codigo = TRUE))
  copiado <- rodar_receita_copiada(receita_mostrada(saida), list(f = f))
  expect_equal(copiado$body$dataset, tabela$body$dataset)
  saida <- capture.output(textos <- escrever_resultados(r, mostrar_codigo = TRUE))
  copiado <- rodar_receita_copiada(receita_mostrada(saida), list(r = r))
  expect_equal(copiado, unclass(textos))
  saida <- capture.output(grafico_boxplot(r, mostrar_codigo = TRUE))
  expect_true(ggplot2::is_ggplot(rodar_receita_copiada(receita_mostrada(saida), list(r = r))))
  saida <- capture.output(grafico_proporcoes(f, mostrar_codigo = TRUE))
  expect_true(ggplot2::is_ggplot(rodar_receita_copiada(receita_mostrada(saida), list(f = f))))
})

test_that("as tabelas não levam a vírgula de milhar do inglês", {
  celulas <- function(tabela) {
    textos <- tabela$body$content$data
    unlist(lapply(textos, function(celula) celula$txt))
  }
  for (tema in c("ocean", "cinza")) {
    resumo <- lagostas_kelp_sexo |>
      descrever_variaveis(variaveis = comprimento_cefalotorax_mm) |>
      exibir_resumo(tema = tema)
    expect_true("1457" %in% celulas(resumo))
    expect_false("1,457" %in% celulas(resumo))
    crua <- exibir_tabela(data.frame(n = 1457L, media = 3368.84), tema = tema)
    expect_true(all(c("1457", "3368,8") %in% celulas(crua)))
  }
})
