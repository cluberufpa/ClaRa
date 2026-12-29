# Nomes de grupo com hífen: as contas, as letras e os textos não mudam.

dados <- ToothGrowth
dados$grupo  <- paste0(dados$supp, dados$dose)
dados$hifen  <- sub("([A-Z]+)", "\\1-", dados$grupo)
dados$bloco  <- rep(1:10, 6)
dados$tanque <- paste0(dados$grupo, "u", rep(1:3, 20))
dados$x      <- dados$dose + rep(1:5, 12)

test_that("o hífen no nome do grupo não atrapalha as comparações nem as letras", {
  analises <- list(
    anova       = function(...) comparar_medias(dados, len, ...),
    welch       = function(...) comparar_medias(dados, len, ..., variancias_iguais = FALSE),
    blocos      = function(...) comparar_medias(dados, len, ..., blocos = bloco),
    subamostras = function(...) comparar_medias(dados, len, ..., unidade = tanque),
    ancova      = function(...) comparar_medias_ajustadas(dados, len, ..., covariavel = x),
    repetidas   = function(...) comparar_medidas_repetidas(dados, len, ..., individuo = bloco),
    kruskal     = function(...) comparar_medianas(dados, len, ...),
    friedman    = function(...) comparar_medianas(dados, len, ..., individuo = bloco),
    retas       = function(...) relacionar_variaveis(dados, len, x, ...)
  )
  for (nome in names(analises)) {
    sem <- analises[[nome]](grupos = grupo, rotulo_grupos = "Dose")
    com <- analises[[nome]](grupos = hifen, rotulo_grupos = "Dose")
    tabela <- if (nome == "retas") "retas" else "resumo"
    expect_identical(unname(com[[tabela]]$letra), unname(sem[[tabela]]$letra), info = nome)
    expect_equal(com$pares$p_ajustado, sem$pares$p_ajustado, info = nome)
    expect_identical(gsub("-(?=[0-9])", "", com$pares$comparacao, perl = TRUE), sem$pares$comparacao,
                     info = nome)
    textos <- escrever_resultados(com)
    textos <- lapply(textos, function(t) gsub("(OJ|VC)-", "\\1", t))
    esperado <- lapply(escrever_resultados(sem), function(t) gsub("(OJ|VC)-", "\\1", t))
    expect_identical(textos, esperado, info = nome)
  }
})

test_that("o traço entre espaços, que separa a comparação, é recusado", {
  dados$grupo <- sub("OJ", "OJ - ", dados$grupo)
  expect_error(comparar_medias(dados, len, grupo), "traço entre espaços")
  expect_error(comparar_medianas(dados, len, grupo), "traço entre espaços")
})
