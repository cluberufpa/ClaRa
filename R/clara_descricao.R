# =============================================================================
#  ClaRa: descrever variáveis (medidas e frequências)
# =============================================================================
#
#  descrever_variaveis() resume uma ou mais variáveis, no conjunto ou em cada
#  grupo, sem teste nenhum. O resumo é escrito na chamada, em medida = :
#
#  - "media": média, desvio padrão e coeficiente de variação;
#  - "mediana": mediana e quartis, para as medidas assimétricas;
#  - "frequencias": contagem e porcentagem de cada categoria ou, com
#    amplitude_classe = , de cada classe de uma medida.
#
#  A ClaRa avisa quando a média não resume bem a medida, mas não troca o que
#  foi escrito. As figuras são grafico_boxplot() (medidas) e
#  grafico_proporcoes() (frequências), que recebem aqui o desenho da descrição.
# =============================================================================


# A análise --------------------------------------------------------------------

# descrever_variaveis() --------------------------------------------------------
#' Como são os meus dados, antes de qualquer teste?
#'
#' Resume uma ou mais variáveis: quantas observações há, quantas faltam, qual é o valor típico e quanto os valores se espalham. Com `grupos`, faz o resumo em cada grupo; com dois grupos, em cada combinação. Descreve a amostra e não testa diferença nenhuma.
#'
#' O resumo é escrito em `medida`:
#'
#' - `"media"`: média, desvio padrão e coeficiente de variação, para medidas simétricas;
#' - `"mediana"`: mediana e quartis (Q1 a Q3), para medidas assimétricas, como contagens de parasitos;
#' - `"frequencias"`: contagem e porcentagem de cada categoria (sexo, local, mês). Uma medida numérica também tem frequências, em classes: escreva a amplitude delas em `amplitude_classe`.
#'
#' Com `"media"`, a ClaRa avisa quando a distribuição é muito assimétrica (coeficiente de assimetria acima de 1, sem o sinal), mas não troca a média pela mediana: a escolha fica na chamada.
#'
#' @param dados a tabela, uma linha por observação
#' @param variaveis a coluna a descrever ou várias, como c(comprimento_mm, massa_g)
#' @param grupos a coluna dos grupos ou duas, como c(especie, sexo); sem ela (NULL, o padrão), o resumo é do conjunto
#' @param medida o resumo: "media", "mediana" ou "frequencias"; Tab mostra as opções
#' @param amplitude_classe a largura das classes de uma medida numérica (só com "frequencias"), como 5 para 20 a 25, 25 a 30...; cada classe inclui o limite inferior
#' @param acumulada TRUE acrescenta a frequência acumulada (só com "frequencias" e sem grupos); use com classes ou categorias que tenham ordem
#' @param rotulos os nomes das colunas nas tabelas, figuras e frases, como c(massa_g = "Massa (g)", sexo = "Sexo"); as que faltarem vão com o nome da coluna
#' @param mostrar_codigo TRUE imprime o código R antes do resultado
#'
#' @return Devolve uma lista. Cada parte se abre com $: `$resumo` (n, faltantes e, nas medidas, média, dp, cv, mínimo, quartis, mediana, máximo e assimetria, seja qual for a medida escolhida), `$frequencias` (só com "frequencias": n, total, proporção e acumuladas), `$amostra` (linhas da base, usadas e sem grupo), `$valores` (uma linha por valor) e `$dados`.
#'
#'   As linhas sem o grupo ficam de fora; os valores que faltam em cada variável são contados em `$resumo$faltantes`. Os quartis são os do R (tipo 7). O coeficiente de variação só aparece em medidas sem valores negativos.
#'
#' @examples
#' # Pinguins do arquipélago Palmer: duas medidas por espécie.
#' resultado <- pinguins |>
#'   descrever_variaveis(variaveis = c(comprimento_nadadeira_mm, massa_g),
#'                       grupos    = especie,
#'                       medida    = "media",
#'                       rotulos   = c(comprimento_nadadeira_mm = "Nadadeira (mm)",
#'                                     massa_g                  = "Massa (g)",
#'                                     especie                  = "Espécie"))
#' resultado
#'
#' resultado |>
#'   grafico_boxplot()
#'
#' # Frequência de cada sexo entre os lebistes.
#' lebistes_parasitos |>
#'   descrever_variaveis(variaveis = sexo,
#'                       medida    = "frequencias",
#'                       rotulos   = c(sexo = "Sexo"))
#'
#' @concept Descrever os dados
#' @export
descrever_variaveis <- function(dados,
                                variaveis,
                                grupos           = NULL,
                                medida           = c("media", "mediana", "frequencias"),
                                amplitude_classe = NULL,
                                acumulada        = FALSE,
                                rotulos          = NULL,
                                mostrar_codigo   = FALSE) {

  # Guardamos os nomes como o aluno os escreveu.
  nome_dados <- nome_do_objeto(substitute(dados), padrao = "dados")
  if (missing(variaveis)) {
    stop("Diga o que descrever, como variaveis = massa_g ou variaveis = c(massa_g, sexo).",
         call. = FALSE)
  }
  variaveis <- nomes_das_colunas(substitute(variaveis), "variaveis")
  grupos    <- nomes_das_colunas(substitute(grupos), "grupos")

  # Conferimos as escolhas e as colunas antes de calcular.
  medida <- escolher_opcao(medida, c("media", "mediana", "frequencias"), "medida")
  conferir_sim_ou_nao(acumulada, "acumulada")
  conferir_sim_ou_nao(mostrar_codigo, "mostrar_codigo")
  conferir_colunas_descricao(dados, variaveis, grupos, medida)
  conferir_classes(dados, variaveis, medida, amplitude_classe)
  if (acumulada && (medida != "frequencias" || length(grupos))) {
    stop("acumulada = TRUE só existe com medida = \"frequencias\" e sem grupos.", call. = FALSE)
  }
  rotulos <- completar_rotulos(rotulos, c(variaveis, grupos))

  # A receita das medidas ou das frequências, com os nomes desta análise.
  frequencias <- medida == "frequencias"
  receita <- preencher_receita(
    if (frequencias) receita_descricao_frequencias else receita_descricao_medidas,
    c(marcadores_dos_grupos(grupos),
      if (frequencias) marcadores_das_categorias(variaveis, grupos, amplitude_classe)
      else list(VALORES = linhas_dos_valores(variaveis, grupos, "valor = ", "")))
  )
  receita <- preencher_receita(receita, list(DADOS = nome_dados))

  # Rodamos a receita, mostrando o código antes, se o aluno pediu.
  resultado <- executar_receita(
    receita        = receita,
    objetos        = rlang::set_names(list(dados), nome_dados),
    pacotes        = c("dplyr", if (frequencias) "tidyr"),
    mostrar_codigo = mostrar_codigo
  )

  # Anotamos no resultado o que foi descrito; as outras funções vão precisar.
  resultado$nomes <- list(
    dados             = nome_dados,
    variaveis         = variaveis,
    colunas_de_grupo  = grupos,
    rotulos           = rotulos,
    medida            = medida,
    amplitude_classe  = amplitude_classe,
    acumulada         = acumulada,
    analise           = if (frequencias) "descricao_frequencias" else "descricao_medidas"
  )

  structure(resultado, class = "clara_descricao")
}

# Os nomes das duas análises, como ficam em resultado$nomes$analise.
analises_de_descricao <- c("descricao_medidas", "descricao_frequencias")

# Lê uma coluna ou várias, com ou sem aspas: massa_g, "massa_g",
# c(massa_g, sexo). Devolve os nomes; sem nada (NULL), nenhum.
# Com dados, aceita também o começo dos nomes, como starts_with("n_"): numa
# tabela de espécies, escrever uma a uma não ajuda ninguém.
nomes_das_colunas <- function(expressao, nome_argumento, dados = NULL) {
  if (is.null(expressao)) return(character())
  if (is.data.frame(dados) && is.call(expressao) && length(expressao) == 2 &&
        is.element(deparse(expressao[[1]]), c("starts_with", "dplyr::starts_with")) && is.character(expressao[[2]])) {
    comeco  <- expressao[[2]]
    colunas <- names(dados)[startsWith(names(dados), comeco)]
    if (!length(colunas)) {
      stop("Nenhuma coluna começa com \"", comeco, "\".", call. = FALSE)
    }
    return(colunas)
  }
  varias <- is.call(expressao) && identical(expressao[[1]], as.name("c"))
  partes <- if (varias) as.list(expressao)[-1] else list(expressao)
  simples <- vapply(partes, function(x) is.symbol(x) || (is.character(x) && length(x) == 1),
                    logical(1))
  if (!all(simples)) {
    stop(nome_argumento, " aceita o nome de uma coluna ou de várias, como massa_g ou ",
         "c(massa_g, comprimento_mm).", call. = FALSE)
  }
  vapply(partes, as.character, character(1), USE.NAMES = FALSE)
}

# Confere se as colunas existem e se servem ao resumo pedido.
conferir_colunas_descricao <- function(dados, variaveis, grupos, medida) {
  if (!is.data.frame(dados)) stop("dados precisa ser uma tabela.", call. = FALSE)
  colunas <- c(variaveis, grupos)
  if (!length(variaveis)) {
    stop("Diga o que descrever, como variaveis = massa_g.", call. = FALSE)
  }
  faltam <- setdiff(colunas, names(dados))
  if (length(faltam)) {
    stop("Coluna não encontrada nos dados: ", toString(faltam), ".", call. = FALSE)
  }
  if (any(make.names(colunas) != colunas)) {
    stop("Use nomes de coluna sem espaços nem símbolos, como peso_g. Renomeie com rename().",
         call. = FALSE)
  }
  if (anyDuplicated(colunas)) {
    stop("A mesma coluna aparece duas vezes: ", toString(unique(colunas[duplicated(colunas)])),
         ".", call. = FALSE)
  }
  if (length(grupos) > 2) {
    stop("grupos aceita até duas colunas; com mais, a tabela fica difícil de ler. ",
         "Junte duas delas no preparo ou descreva uma parte de cada vez.", call. = FALSE)
  }
  # Os nomes das colunas do próprio resultado não podem ser nomes de grupo.
  reservados <- c("variavel", "valor", "categoria", "posicao", "n", "faltantes", "total",
                  "media", "dp", "cv", "minimo", "q1", "mediana", "q3", "maximo", "assimetria",
                  "proporcao", "n_acumulado", "proporcao_acumulada")
  repetidos <- intersect(grupos, reservados)
  if (length(repetidos)) {
    stop("O resultado já usa uma coluna chamada ", toString(repetidos), ". Renomeie a coluna ",
         "dos grupos com rename().", call. = FALSE)
  }
  com_grupo <- stats::complete.cases(dados[grupos]) | !length(grupos)
  vazias <- variaveis[vapply(dados[variaveis], function(x) all(is.na(x[com_grupo])), logical(1))]
  if (length(vazias)) {
    stop("Não há valores para descrever em ", toString(vazias), ".", call. = FALSE)
  }
  numericas <- vapply(dados[variaveis], is.numeric, logical(1))
  if (medida != "frequencias") {
    if (!all(numericas)) {
      stop("A ", if (medida == "media") "média" else "mediana", " pede variáveis numéricas; ",
           toString(variaveis[!numericas]), " não é. Para contar as categorias, use ",
           "medida = \"frequencias\".", call. = FALSE)
    }
    if (any(vapply(dados[variaveis], function(x) any(is.infinite(x)), logical(1)))) {
      stop("Há valor infinito numa das variáveis; o logaritmo de zero, por exemplo, dá -Inf. ",
           "Confira a transformação no preparo.", call. = FALSE)
    }
  }
  # Um grupo com muitos valores costuma ser uma medida ou um código por engano.
  for (grupo in grupos) {
    quantos <- dplyr::n_distinct(dados[[grupo]], na.rm = TRUE)
    if (quantos > 50) {
      stop(grupo, " tem ", quantos, " valores diferentes, demais para grupos. ",
           "Confira se é a coluna certa.", call. = FALSE)
    }
  }
}

# Confere as classes: só numa medida numérica, e em número que caiba na tabela.
conferir_classes <- function(dados, variaveis, medida, amplitude) {
  if (!is.null(amplitude)) {
    if (medida != "frequencias") {
      stop("amplitude_classe só existe com medida = \"frequencias\".", call. = FALSE)
    }
    if (length(variaveis) > 1 || !is.numeric(dados[[variaveis[1]]])) {
      stop("amplitude_classe serve a uma variável numérica por vez.", call. = FALSE)
    }
    if (!is.numeric(amplitude) || length(amplitude) != 1 || !is.finite(amplitude) || amplitude <= 0) {
      stop("amplitude_classe aceita um número maior que zero, como 5.", call. = FALSE)
    }
    valores <- dados[[variaveis]]
    if (any(is.infinite(valores))) stop("Há valor infinito em ", variaveis, ".", call. = FALSE)
    classes <- diff(range(floor(round(valores / amplitude, 8)), na.rm = TRUE)) + 1
    if (classes > 60) {
      stop("Com amplitude_classe = ", format(amplitude), ", a tabela teria ", classes,
           " classes. Escreva uma amplitude maior.", call. = FALSE)
    }
    return(invisible(NULL))
  }
  if (medida != "frequencias") return(invisible(NULL))
  for (variavel in variaveis) {
    quantos <- dplyr::n_distinct(dados[[variavel]], na.rm = TRUE)
    if (is.numeric(dados[[variavel]]) && quantos > 20) {
      stop(variavel, " é numérica e tem ", quantos, " valores diferentes. Para contá-los em ",
           "classes, descreva só esta variável e escreva amplitude_classe =, como 5.", call. = FALSE)
    }
    if (quantos > 50) {
      stop(variavel, " tem ", quantos, " categorias, demais para uma tabela. ",
           "Junte as categorias no preparo.", call. = FALSE)
    }
  }
}

# Os rótulos de todas as colunas, com o nome da coluna onde faltar.
completar_rotulos <- function(rotulos, colunas) {
  if (!is.null(rotulos)) {
    if (!is.character(rotulos) || !all(nzchar(rlang::names2(rotulos)))) {
      stop("rotulos aceita um texto para cada coluna, com o nome dela antes do =, como ",
           "c(massa_g = \"Massa (g)\").", call. = FALSE)
    }
    sobram <- setdiff(names(rotulos), colunas)
    if (length(sobram)) {
      stop("rotulos traz uma coluna que não está em variaveis nem em grupos: ",
           toString(sobram), ".", call. = FALSE)
    }
  }
  completos <- rlang::set_names(colunas)
  completos[names(rotulos)] <- rotulos
  if (anyDuplicated(completos)) {
    stop("Duas colunas têm o mesmo rótulo: ",
         toString(unique(completos[duplicated(completos)])), ".", call. = FALSE)
  }
  completos
}


# As peças que entram nas receitas ---------------------------------------------

# O filtro dos grupos e o que muda quando não há grupos.
marcadores_dos_grupos <- function(grupos) {
  if (!length(grupos)) {
    return(list(SO_AS_LINHAS = "todas as linhas da base.", FILTRO = "",
                POR = "variavel", ORDEM = "variavel", JUNTAR_POR = "\"variavel\""))
  }
  list(
    SO_AS_LINHAS = "as linhas com o grupo informado. factor()\n#    guarda a ordem em que os grupos aparecem nas tabelas e figuras.",
    FILTRO       = paste0("|>\n  filter(", paste0("!is.na(", grupos, ")", collapse = ", "), ") |>\n",
                          "  mutate(", paste0(grupos, " = factor(", grupos, ")", collapse = ",\n         "), ")"),
    POR          = paste0("c(variavel, ", toString(grupos), ")"),
    ORDEM        = paste0("variavel, ", toString(grupos)),
    JUNTAR_POR   = paste0("c(\"variavel\", ", paste0("\"", grupos, "\"", collapse = ", "), ")")
  )
}

# Uma linha de bind_rows() por variável: o nome dela, os grupos e o valor.
linhas_dos_valores <- function(variaveis, grupos, antes, depois) {
  paste0("  dados_analise |> transmute(variavel = \"", variaveis, "\", ",
         if (length(grupos)) paste0(toString(grupos), ", "),
         antes, variaveis, depois, ")", collapse = ",\n")
}

# As frequências: categorias como estão na base ou classes de uma medida.
marcadores_das_categorias <- function(variaveis, grupos, amplitude) {
  juntos <- if (length(grupos)) paste0("nesting(", toString(grupos), ")")
  if (is.null(amplitude)) {
    return(list(
      VALORES  = paste0(
        "# 2. As variáveis numa coluna só, uma embaixo da outra. posicao guarda a ordem\n",
        "#    das categorias: a dos níveis do fator ou, sem eles, a alfabética.\n",
        "valores <- bind_rows(\n",
        paste0("  dados_analise |>\n    transmute(variavel = \"", variaveis, "\", ",
               if (length(grupos)) paste0(toString(grupos), ", "),
               "categoria = as.character(", variaveis, "),\n              posicao = as.integer(factor(",
               variaveis, ")))", collapse = ",\n"),
        "\n) |>\n  as_tibble() |>\n  mutate(variavel = factor(variavel, levels = unique(variavel)))"),
      COMPLETAR = if (length(grupos))
        paste0("|>\n  complete(nesting(variavel, posicao, categoria), ", juntos, ", fill = list(n = 0L))")
      else ""
    ))
  }
  amplitude <- format(amplitude, digits = 15, scientific = FALSE)
  list(
    VALORES = paste0(
      "# 2. A classe de cada valor. Com amplitude de ", amplitude, ", a posição é quantas\n",
      "#    amplitudes cabem no valor (floor() despreza a sobra). Um valor igual a um\n",
      "#    limite entra na classe que começa nele. round() evita que uma conta como\n",
      "#    0.3 / 0.1, que o computador guarda como 2.9999..., caia na classe errada.\n",
      "amplitude <- ", amplitude, "\n",
      "valores <- dados_analise |>\n",
      "  as_tibble() |>\n",
      "  transmute(variavel = factor(\"", variaveis, "\"), ",
      if (length(grupos)) paste0(toString(grupos), ", "), "valor = ", variaveis, ",\n",
      "            posicao = floor(round(valor / amplitude, 8)))\n\n",
      "# Todas as classes, da primeira à última, mesmo as vazias, com o nome por\n",
      "# extenso: do limite inferior ao superior.\n",
      "numero  <- function(x) format(round(x, 8), decimal.mark = \",\", scientific = FALSE, trim = TRUE)\n",
      "classes <- tibble(posicao = full_seq(valores$posicao[!is.na(valores$posicao)], 1)) |>\n",
      "  mutate(limites   = numero(c(posicao, max(posicao) + 1) * amplitude)[seq_along(posicao)],\n",
      "         categoria = paste(limites, \"a\", numero(c(posicao, max(posicao) + 1) * amplitude)[-1])) |>\n",
      "  select(posicao, categoria)\n",
      "valores <- valores |>\n",
      "  left_join(classes, by = \"posicao\")"),
    COMPLETAR = paste0("|>\n  complete(variavel, nesting(posicao = classes$posicao, categoria = classes$categoria),\n",
                       "           ", if (length(grupos)) paste0(juntos, ", "), "fill = list(n = 0L))")
  )
}


# As receitas da análise --------------------------------------------------------

inicio_da_descricao <- "
# 1. As observações da análise: <<SO_AS_LINHAS>>
#    linha_da_base guarda a posição de cada observação na tabela original.
dados_analise <- <<DADOS>> |>
  mutate(linha_da_base = row_number()) <<FILTRO>>

# Quantas linhas havia, quantas entraram e quantas ficaram de fora.
amostra <- tibble(
  total     = nrow(<<DADOS>>),
  usadas    = nrow(dados_analise),
  excluidas = total - usadas
)
"

receita_descricao_medidas <- paste0(inicio_da_descricao, "
# 2. As variáveis numa coluna só, uma embaixo da outra.
valores <- bind_rows(
  <<VALORES>>
) |>
  as_tibble() |>
  mutate(variavel = factor(variavel, levels = unique(variavel)))

# 3. Quantos valores há e quantos faltam em cada variável.
contagem <- valores |>
  summarise(
    n         = sum(!is.na(valor)),
    faltantes = sum(is.na(valor)),
    .by       = <<POR>>
  )

# 4. As medidas, só com os valores que existem.
#    cv: o desvio padrão em porcentagem da média; só faz sentido em medidas sem
#    valores negativos, com o zero como ausência (comprimento, massa).
#    q1 e q3: um quarto dos valores fica abaixo do q1 e um quarto acima do q3.
#    assimetria: perto de 0, simétrica; acima de 1 ou abaixo de -1, muito
#    assimétrica, e a mediana resume melhor que a média.
medidas <- valores |>
  filter(!is.na(valor)) |>
  summarise(
    media      = mean(valor),
    dp         = sd(valor),
    cv         = if_else(min(valor) >= 0 & media > 0, 100 * dp / media, NA),
    minimo     = min(valor),
    q1         = quantile(valor, 0.25, names = FALSE),
    mediana    = median(valor),
    q3         = quantile(valor, 0.75, names = FALSE),
    maximo     = max(valor),
    assimetria = if_else(n() > 2 & maximo > minimo,
                         mean((valor - media)^3) / mean((valor - media)^2)^(3 / 2), NA),
    .by        = <<POR>>
  )
resumo <- contagem |>
  left_join(medidas, by = <<JUNTAR_POR>>) |>
  arrange(<<ORDEM>>)

# 5. Tudo junto, numa lista com partes nomeadas.
list(
  resumo  = resumo,
  amostra = amostra,
  valores = valores,
  dados   = dados_analise
)
")

receita_descricao_frequencias <- paste0(inicio_da_descricao, "
<<VALORES>>

# 3. Quantos valores há e quantos faltam em cada variável.
resumo <- valores |>
  summarise(
    n         = sum(!is.na(categoria)),
    faltantes = sum(is.na(categoria)),
    .by       = <<POR>>
  ) |>
  arrange(<<ORDEM>>)

# 4. As frequências: n é a contagem; proporcao, a parte do total de valores
#    informados (os que faltam não entram na conta).
frequencias <- valores |>
  filter(!is.na(categoria)) |>
  count(<<ORDEM>>, posicao, categoria) <<COMPLETAR>> |>
  mutate(total = sum(n), .by = <<POR>>) |>
  mutate(proporcao = n / total) |>
  arrange(<<ORDEM>>, posicao)

# As acumuladas: cada linha soma as anteriores, na ordem da tabela.
frequencias <- frequencias |>
  mutate(n_acumulado         = cumsum(n),
         proporcao_acumulada = n_acumulado / total,
         .by                 = <<POR>>) |>
  select(<<ORDEM>>, categoria, n, total, proporcao, n_acumulado, proporcao_acumulada)

# 5. Tudo junto, numa lista com partes nomeadas.
list(
  frequencias = frequencias,
  resumo      = resumo,
  amostra     = amostra,
  valores     = valores,
  dados       = dados_analise
)
")


# As receitas da descrição para qualquer análise ------------------------------

# Escreve um vetor com nomes como código R: c(massa_g = "Massa (g)").
escrever_rotulos <- function(rotulos) {
  paste0("c(", paste0(names(rotulos), " = ", encodeString(rotulos, quote = "\""),
                      collapse = ",\n             "), ")")
}

# Os marcadores próprios da descrição (ver marcadores_da_analise()).
marcadores_descricao <- function(resultado) {
  if (!inherits(resultado, "clara_descricao")) return(list())
  nomes   <- resultado$nomes
  grupos  <- nomes$colunas_de_grupo
  classes <- !is.null(nomes$amplitude_classe)
  list(
    ROTULOS      = escrever_rotulos(nomes$rotulos[nomes$variaveis]),
    MEDIDA       = nomes$medida,
    # Quem é cada linha do resumo: "Adelie" ou "Adelie, fêmea".
    GRUPO        = switch(length(grupos) + 1, "\"\"", paste0("as.character(", grupos[1], ")"),
                          paste0("paste(", grupos[1], ", ", grupos[2], ", sep = \", \")")),
    TEM_GRUPOS   = length(grupos) > 0,
    NOMES_GRUPOS = paste(nomes$rotulos[grupos], collapse = " e "),
    UM_OU_OUTRO_GRUPO = paste(nomes$rotulos[grupos], collapse = " ou "),
    CLASSES      = classes,
    CLASSE_OU_CATEGORIA = if (classes) "classe" else "categoria"
  )
}

# O que as frases das duas descrições têm em comum.
inicio_dos_textos_descricao <- "
# 1. Números com vírgula decimal.
com_virgula <- function(x, casas = <<CASAS>>) {
  formatC(x, format = \"f\", digits = casas, decimal.mark = \",\")
}

# 2. As peças do resultado que as frases usam, com o nome de cada variável por
#    extenso e o grupo de cada linha.
rotulos <- <<ROTULOS>>
amostra <- <<RESULTADO>>$amostra
resumo  <- <<RESULTADO>>$resumo |>
  mutate(rotulo = rotulos[as.character(variavel)],
         grupo  = <<GRUPO>>)

# 3. A amostra: quantas observações entraram, quantas ficaram sem grupo e
#    quantos valores faltam em cada variável.
faltas <- resumo |>
  summarise(faltantes = sum(faltantes), .by = rotulo) |>
  filter(faltantes > 0)
texto_amostra <- paste0(
  \"Foram descritas \", amostra$usadas, \" observações\",
  case_when(amostra$excluidas == 0 ~ \".\",
            amostra$excluidas == 1 ~ \"; uma linha da base ficou de fora por falta de <<UM_OU_OUTRO_GRUPO>>.\",
            .default = paste0(\"; \", amostra$excluidas, \" linhas da base ficaram de fora por falta de <<UM_OU_OUTRO_GRUPO>>.\")),
  if (nrow(faltas) > 0) {
    paste0(\" Faltam valores em \",
           str_flatten_comma(paste0(faltas$rotulo, \" (\", faltas$faltantes, \")\"), last = \" e \"), \".\")
  }
)
"

receitas_textos$descricao_medidas <- paste0(inicio_dos_textos_descricao, "
# 4. O valor de cada linha escrito por extenso, conforme a medida escolhida.
pela_media <- \"<<MEDIDA>>\" == \"media\"
resumo <- resumo |>
  filter(n > 0) |>
  mutate(
    centro = if (pela_media) media else mediana,
    valor  = if (pela_media) {
      if_else(is.na(dp), com_virgula(media), paste(com_virgula(media), \"±\", com_virgula(dp)))
    } else {
      paste0(com_virgula(mediana), \" (\", com_virgula(q1), \" a \", com_virgula(q3), \")\")
    }
  )
nome_da_medida <- if_else(pela_media, \"média ± desvio padrão\", \"mediana (Q1 a Q3)\")

# 5. A descrição, uma frase por variável. Até 8 grupos, a frase traz todos; com
#    mais, só o menor e o maior, e a tabela mostra o resto.
descrever <- function(linhas) {
  inicio <- paste0(linhas$rotulo[1], \", em \", nome_da_medida, \": \")
  em_cada <- paste0(linhas$valor, if (<<TEM_GRUPOS>>) paste(\" em\", linhas$grupo), \" (*n* = \", linhas$n, \")\")
  if (nrow(linhas) <= 8) return(paste0(inicio, paste(em_cada, collapse = \"; \"), \".\"))
  paste0(inicio, \"de \", em_cada[which.min(linhas$centro)], \" a \", em_cada[which.max(linhas$centro)],
         \", entre \", nrow(linhas), \" grupos.\")
}
por_variavel    <- split(resumo, resumo$variavel, drop = TRUE)
texto_descricao <- paste(vapply(por_variavel, descrever, character(1)), collapse = \" \")

# 6. Alerta: grupos muito pequenos e, com a média, distribuições assimétricas.
onde <- function(linhas) {
  nomes <- if (!<<TEM_GRUPOS>>) linhas$rotulo
           else if (length(rotulos) == 1) linhas$grupo
           else paste(linhas$rotulo, \"em\", linhas$grupo)
  if (length(nomes) > 6) nomes <- c(nomes[1:5], paste(\"mais\", length(nomes) - 5))
  str_flatten(nomes, collapse = \"; \")
}
pequenos     <- resumo |> filter(n < 5)
assimetricos <- resumo |> filter(abs(assimetria) > 1, n >= 5)
alertas <- c(
  if (pela_media && nrow(assimetricos) > 0) {
    paste0(\"A distribuição é muito assimétrica (coeficiente de assimetria acima de 1, sem o sinal) em: \",
           onde(assimetricos), \". Aí poucos valores altos ou baixos puxam a média; a mediana e os quartis \",
           \"resumem melhor a medida.\")
  },
  if (nrow(pequenos) > 0) {
    paste0(\"Há menos de 5 valores em: \", onde(pequenos), \". Com tão poucos, mostre cada observação e \",
           \"não se apoie só no resumo.\")
  }
)
texto_alerta <- if (length(alertas) > 0) {
  paste(alertas, collapse = \" \")
} else {
  \"O resumo descreve esta amostra e não testa diferenças. Confira na figura se há valores muito afastados.\"
}

# 7. Síntese: sem grupos, a faixa dos valores; com grupos, onde a medida foi
#    maior e onde foi menor.
nome_do_centro <- if_else(pela_media, \"média\", \"mediana\")
resumir <- function(linhas) {
  if (!<<TEM_GRUPOS>>) {
    return(paste0(linhas$rotulo, \" variou de \", com_virgula(linhas$minimo), \" a \", com_virgula(linhas$maximo),
                  \", com \", nome_do_centro, \" de \", com_virgula(linhas$centro), \".\"))
  }
  maior <- max(linhas$centro)
  menor <- min(linhas$centro)
  if (maior == menor) {
    return(paste0(\"A \", nome_do_centro, \" de \", linhas$rotulo[1], \" foi a mesma em todos os grupos (\",
                  com_virgula(maior), \").\"))
  }
  quais <- function(centro) str_flatten_comma(linhas$grupo[linhas$centro == centro], last = \" e \")
  paste0(\"A maior \", nome_do_centro, \" de \", linhas$rotulo[1], \" foi a de \", quais(maior), \" (\",
         com_virgula(maior), \"), e a menor, a de \", quais(menor), \" (\", com_virgula(menor), \").\")
}
texto_sintese <- paste(vapply(por_variavel, resumir, character(1)), collapse = \" \")

# 8. A nota da tabela e a legenda da figura.
texto_nota_tabela <- if (pela_media) {
  paste(\"n: número de valores; DP: desvio padrão; CV: coeficiente de variação, o desvio padrão em\",
        \"porcentagem da média.\")
} else {
  paste(\"n: número de valores; Q1 a Q3: do primeiro ao terceiro quartil, a metade central dos\",
        \"valores.\")
}
texto_legenda_figura <- paste0(
  \"Distribuição de \", str_flatten_comma(rotulos, last = \" e \"),
  if (<<TEM_GRUPOS>>) \" por <<NOMES_GRUPOS>>\",
  \". A caixa vai do primeiro ao terceiro quartil, a linha dentro dela é a mediana, \",
  if (pela_media) \"o losango é a média, \", \"e os pontos são as observações.\"
)

# 9. Todas as frases, numa lista com partes nomeadas.
list(
  amostra        = texto_amostra,
  descricao      = texto_descricao,
  alerta         = texto_alerta,
  sintese        = texto_sintese,
  nota_tabela    = texto_nota_tabela,
  legenda_figura = texto_legenda_figura
) |>
  lapply(as.character)
")

receitas_textos$descricao_frequencias <- paste0(inicio_dos_textos_descricao, "
# 4. A descrição: a contagem e a porcentagem de cada categoria, em cada
#    variável e grupo. Até 6 categorias, a frase traz todas; com mais, só as
#    três mais frequentes, e a tabela mostra o resto.
frequencias <- <<RESULTADO>>$frequencias |>
  mutate(rotulo = rotulos[as.character(variavel)],
         grupo  = <<GRUPO>>,
         texto  = paste0(categoria, \", \", n, \" (\", com_virgula(100 * proporcao, 1), \"%)\"))
listar <- function(texto, n) {
  if (length(texto) <= 6) return(paste(texto, collapse = \"; \"))
  paste0(\"as mais frequentes foram \", paste(texto[order(-n)][1:3], collapse = \"; \"))
}
por_grupo <- frequencias |>
  summarise(lista = listar(texto, n), total = total[1], .by = c(rotulo, grupo)) |>
  mutate(frase = paste0(rotulo, if (<<TEM_GRUPOS>>) paste0(\", em \", grupo), \" (*n* = \", total, \"): \", lista, \".\"))
texto_descricao <- if (nrow(por_grupo) <= 8) {
  paste(por_grupo$frase, collapse = \" \")
} else {
  \"A tabela traz a contagem e a porcentagem de cada categoria em cada grupo.\"
}

# 5. Alerta: porcentagens sobre poucas observações enganam.
poucos <- por_grupo |> filter(total < 10)
texto_alerta <- if (nrow(poucos) > 0) {
  paste0(\"Há menos de 10 observações em: \",
         str_flatten(paste0(poucos$rotulo, if (<<TEM_GRUPOS>>) paste0(\", \", poucos$grupo)), collapse = \"; \"),
         \". Com tão poucas, cite a contagem junto da porcentagem.\")
} else {
  paste(\"A tabela descreve esta amostra e não testa diferenças. As porcentagens são dos valores\",
        \"informados: os que faltam não entram na conta.\")
}

# 6. Síntese: a categoria mais frequente de cada variável, no conjunto.
conjunto <- frequencias |>
  summarise(n = sum(n), .by = c(variavel, rotulo, categoria)) |>
  mutate(proporcao = n / sum(n), .by = variavel) |>
  filter(n == max(n), .by = variavel) |>
  summarise(categorias = str_flatten_comma(categoria, last = \" e \"), empate = n() > 1,
            n = n[1], proporcao = proporcao[1], .by = rotulo)
texto_sintese <- paste0(
  if_else(conjunto$empate, \"As categorias mais frequentes de \", \"A <<CLASSE_OU_CATEGORIA>> mais frequente de \"),
  conjunto$rotulo, if_else(conjunto$empate, \" foram \", \" foi \"), conjunto$categorias, \" (\", conjunto$n,
  if_else(conjunto$empate, \" observações cada; \", \" observações; \"),
  com_virgula(100 * conjunto$proporcao, 1), \"%).\",
  collapse = \" \"
)

# 7. A nota da tabela e a legenda da figura.
texto_nota_tabela <- paste0(
  \"n: número de observações; %: porcentagem dos valores informados\",
  if (<<TEM_GRUPOS>>) \", dentro de cada grupo\", \".\",
  if (<<CLASSES>>) \" Cada classe inclui o limite inferior e não inclui o superior.\"
)
texto_legenda_figura <- paste0(
  \"Distribuição de frequências de \", str_flatten_comma(rotulos, last = \" e \"),
  if (<<TEM_GRUPOS>>) \" por <<NOMES_GRUPOS>>\",
  \". As barras mostram a porcentagem de cada <<CLASSE_OU_CATEGORIA>>\",
  if (<<TEM_GRUPOS>>) \" dentro do grupo\",
  if (<<CLASSES>>) \"; cada classe inclui o limite inferior e não inclui o superior\", \".\"
)

# 8. Todas as frases, numa lista com partes nomeadas.
list(
  amostra        = texto_amostra,
  descricao      = texto_descricao,
  alerta         = texto_alerta,
  sintese        = texto_sintese,
  nota_tabela    = texto_nota_tabela,
  legenda_figura = texto_legenda_figura
) |>
  lapply(as.character)
")

# As tabelas de exibir_resumo(). As colunas dependem de haver uma variável ou
# várias, e nenhum, um ou dois grupos; por isso a receita é montada por uma
# função, com as colunas que a tabela pedida usa.

# O nome de uma coluna da tabela como código R: `Massa (g)`.
nome_de_coluna <- function(texto) paste0("`", texto, "`")

receitas_tabela_resumo$descricao_medidas <- function(resultado) {
  nomes  <- resultado$nomes
  grupos <- nomes$colunas_de_grupo
  colunas <- c(
    if (length(nomes$variaveis) > 1)
      "Variável = if_else(duplicated(variavel), \"\", rotulos[as.character(variavel)])",
    if (length(grupos)) paste(nome_de_coluna(nomes$rotulos[grupos]), "=", grupos),
    "n",
    if (nomes$medida == "media") c(
      paste0("`Média ± DP` = case_when(n == 0    ~ \"\",\n",
             "                                    is.na(dp) ~ com_virgula(media, <<CASAS>>),\n",
             "                                    .default  = paste(com_virgula(media, <<CASAS>>), \"±\",\n",
             "                                                      com_virgula(dp, <<CASAS>>)))"),
      "`CV (%)` = com_virgula(cv, 1)"
    ) else c(
      "Mediana = com_virgula(mediana, <<CASAS>>)",
      "`Q1 a Q3` = if_else(n == 0, \"\", paste(com_virgula(q1, <<CASAS>>), \"a\", com_virgula(q3, <<CASAS>>)))"
    ),
    paste0("`Mínimo a máximo` = if_else(n == 0, \"\", paste(com_virgula(minimo, <<CASAS>>), \"a\",\n",
           "                                                     com_virgula(maximo, <<CASAS>>)))")
  )
  paste0("<<NUMEROS>>\n\n",
         "# 2. Uma linha por variável", if (length(grupos)) " e grupo", ".\n",
         if (length(nomes$variaveis) > 1) "rotulos <- <<ROTULOS>>\n",
         "tabela <- <<RESULTADO>>$resumo |>\n  transmute(",
         paste(colunas, collapse = ",\n            "), ")\n\n",
         "# 3. A tabela no tema escolhido.\ntabela |>\n  <<TEMA>> <<NOTA>>")
}

receitas_tabela_resumo$descricao_frequencias <- function(resultado) {
  nomes  <- resultado$nomes
  grupos <- nomes$colunas_de_grupo
  varias <- length(nomes$variaveis) > 1
  # As primeiras colunas: a variável, se houver várias, e a categoria, que com
  # uma variável só leva o nome dela.
  primeiras <- c(
    if (varias) "Variável = if_else(duplicated(variavel), \"\", rotulos[as.character(variavel)])",
    paste(if (varias) "Categoria" else nome_de_coluna(nomes$rotulos[[nomes$variaveis]]), "= categoria")
  )
  fim <- "\n\n# 3. A tabela no tema escolhido.\ntabela |>\n  <<TEMA>> <<NOTA>>"
  inicio <- paste0("<<NUMEROS>>\n\n", if (varias) "rotulos <- <<ROTULOS>>\n")

  if (!length(grupos)) {
    return(paste0(
      inicio,
      "# 2. Uma linha por categoria e, no fim de cada variável, a linha do total.\n",
      "totais <- <<RESULTADO>>$frequencias |>\n",
      "  summarise(categoria = \"Total\", n = sum(n), proporcao = 1, .by = variavel)\n",
      "tabela <- bind_rows(<<RESULTADO>>$frequencias, totais) |>\n",
      "  arrange(variavel) |>\n",
      "  transmute(", paste(c(
        primeiras, "n", "`%` = com_virgula(100 * proporcao, 1)",
        if (isTRUE(nomes$acumulada)) c("`n acumulado` = if_else(is.na(n_acumulado), \"\", as.character(n_acumulado))",
                                       "`% acumulada` = com_virgula(100 * proporcao_acumulada, 1)")
      ), collapse = ",\n            "), ")", fim))
  }

  ultimo   <- grupos[length(grupos)]
  primeiro <- if (length(grupos) == 2) grupos[1]
  paste0(
    inicio,
    "# 2. Uma linha por categoria e uma coluna por grupo, com a contagem e, entre\n",
    "#    parênteses, a porcentagem dentro do grupo; no fim, a linha do total.\n",
    "linhas <- <<RESULTADO>>$frequencias |>\n",
    "  mutate(celula = paste0(n, \" (\", com_virgula(100 * proporcao, 1), \"%)\"))\n",
    "totais <- linhas |>\n",
    "  distinct(", toString(c("variavel", grupos, "total")), ") |>\n",
    "  mutate(categoria = \"Total\", celula = as.character(total))\n",
    "tabela <- bind_rows(linhas, totais) |>\n",
    "  select(", toString(c("variavel", grupos, "categoria", "celula")), ") |>\n",
    "  pivot_wider(names_from = ", ultimo, ", names_sort = TRUE, values_from = celula, values_fill = \"\") |>\n",
    "  arrange(", toString(c("variavel", primeiro)), ") |>\n",
    if (varias) "  mutate(variavel = if_else(duplicated(variavel), \"\", rotulos[as.character(variavel)])) |>\n"
    else "  select(-variavel) |>\n",
    "  rename(", paste(c(
      if (varias) "Variável = variavel",
      if (length(primeiro)) paste(nome_de_coluna(nomes$rotulos[[primeiro]]), "=", primeiro),
      paste(if (varias) "Categoria" else nome_de_coluna(nomes$rotulos[[nomes$variaveis]]), "= categoria")
    ), collapse = ",\n         "), ")",
    fim)
}


# As figuras da descrição ------------------------------------------------------
#
# grafico_boxplot() e grafico_proporcoes() chamam estas funções quando o
# resultado veio de descrever_variaveis().

# Os marcadores de texto e de fonte que as duas figuras usam.
marcadores_da_figura <- function(titulo, texto_explicacao, tamanho_texto, fonte) {
  list(
    TITULO             = ou_entao(titulo, ""),
    EXPLICACAO         = paste(strwrap(texto_explicacao, width = round(95 * 12 / tamanho_texto)),
                               collapse = "\\n"),
    TAMANHO            = tamanho_texto,
    TAMANHO_EXPLICACAO = round(10 * tamanho_texto / 12, 1),
    TAMANHO_MARCAS     = round(3.6 * tamanho_texto / 12, 1),
    FAMILIA_TEXTO      = if (fonte == "serif") ", family = \"serif\"" else "",
    FAMILIA_TEMA       = if (fonte == "serif") ", base_family = \"serif\"" else ""
  )
}

# Os números dos eixos, no mesmo jeito das outras figuras.
trecho_numeros_do_eixo <- "
# Os números do eixo com vírgula decimal; a partir de 10 mil, com o ponto dos
# milhares.
numeros_do_eixo <- function(x) {
  milhar <- if (any(abs(x) >= 10000, na.rm = TRUE)) \".\" else \"\"
  format(x, big.mark = milhar, decimal.mark = \",\", scientific = FALSE, trim = TRUE)
}
"

# As caixas das medidas: uma por grupo, com uma cor por nível do segundo grupo
# e um painel por variável.
boxplot_da_descricao <- function(resultado, nome_resultado, rotulo_resposta, rotulo_grupos,
                                 titulo, explicacao, tamanho_texto, fonte, mostrar_codigo) {
  nomes  <- resultado$nomes
  grupos <- nomes$colunas_de_grupo
  varias <- length(nomes$variaveis) > 1
  dois   <- length(grupos) == 2
  media  <- nomes$medida == "media"
  if (varias && !is.null(rotulo_resposta)) {
    stop("rotulo_resposta serve a uma variável só; com várias, os nomes vêm de rotulos =, em ",
         "descrever_variaveis().", call. = FALSE)
  }
  # Com muitas observações, pontos mais claros: a mancha mostra onde há mais.
  maior <- max(resultado$resumo$n)

  explicacao_da_figura <- paste0(
    "Caixa: mediana e metade central dos dados; pontos: as observações",
    if (media) "; losango: a média", "."
  )
  posicao <- if (dois) "position_dodge(width = 0.75)" else "\"identity\""
  camadas <- c(
    paste0("ggplot(valores, aes(x = ", if (length(grupos)) grupos[1] else "\"\"", ", y = valor",
           if (dois) paste0(", colour = ", grupos[2]), "))"),
    paste0("  geom_boxplot(width = 0.5, outlier.shape = NA",
           if (dois) ", position = position_dodge(width = 0.75)" else ", colour = \"grey50\"", ")"),
    paste0("  geom_point(\n    position = ",
           if (dois) "position_jitterdodge(jitter.width = 0.15, dodge.width = 0.75, seed = 1)"
           else "position_jitter(width = 0.1, height = 0, seed = 1)",
           ",\n    size     = <<TAMANHO_PONTOS>>,\n    alpha    = <<TRANSPARENCIA>>",
           if (!dois) ",\n    colour   = \"#2E7D8F\"", "\n  )"),
    if (media) paste0("  stat_summary(", if (dois) paste0("aes(group = ", grupos[2], "), "),
                      "fun = mean, geom = \"point\", shape = 23, size = 3,\n",
                      "               fill = \"#E76F51\", colour = \"white\", position = ", posicao, ")"),
    if (varias) "  facet_wrap(vars(variavel), scales = \"free_y\")",
    if (dois) "  scale_colour_manual(values = cores)",
    "  scale_y_continuous(labels = numeros_do_eixo)",
    paste(c("  labs(",
            if (!is.null(titulo)) "    title    = \"<<TITULO>>\",",
            if (explicacao) "    subtitle = \"<<EXPLICACAO>>\",",
            if (dois) "    colour   = \"<<ROTULO_COR>>\",",
            if (length(grupos)) "    x        = \"<<EIXO_X>>\"," else "    x        = NULL,",
            if (varias) "    y        = NULL" else "    y        = \"<<EIXO_Y>>\"",
            "  )"), collapse = "\n"),
    paste0("  theme_classic(base_size = <<TAMANHO>><<FAMILIA_TEMA>>) +\n  theme(\n",
           "    plot.title          = element_text(colour = \"#0F3B5F\"),\n",
           "    plot.subtitle       = element_text(size = <<TAMANHO_EXPLICACAO>>, colour = \"grey30\"),\n",
           if (varias) "    strip.background    = element_blank(),\n",
           if (dois) "    legend.position     = \"top\",\n",
           if (!length(grupos)) "    axis.ticks.x        = element_blank(),\n",
           "    plot.title.position = \"plot\"\n  )")
  )
  receita <- paste(c(
    paste0("# Só os valores medidos, com o nome de cada variável por extenso.\n",
           "rotulos <- <<ROTULOS>>\n",
           "valores <- <<RESULTADO>>$valores |>\n  filter(!is.na(valor)) |>\n",
           "  mutate(variavel = factor(rotulos[as.character(variavel)], levels = rotulos))"),
    trimws(trecho_numeros_do_eixo),
    if (dois) trimws(trecho_de_cores(paletas_clara$ocean)),
    paste0("# A figura, camada por camada.\n", paste(camadas, collapse = " +\n"))
  ), collapse = "\n\n")

  receita <- preencher_receita(receita, c(
    list(RESULTADO      = nome_resultado,
         ROTULOS        = escrever_rotulos(nomes$rotulos[nomes$variaveis]),
         GRUPOS         = if (dois) grupos[2],
         ROTULO_COR     = if (dois) nomes$rotulos[[grupos[2]]],
         EIXO_X         = if (length(grupos)) ou_entao(rotulo_grupos, nomes$rotulos[[grupos[1]]]),
         EIXO_Y         = ou_entao(rotulo_resposta, nomes$rotulos[[nomes$variaveis[1]]]),
         TAMANHO_PONTOS = if (maior > 300) 1 else 1.5,
         TRANSPARENCIA  = if (maior > 1000) 0.15 else if (maior > 200) 0.3 else 0.5),
    marcadores_da_figura(titulo, explicacao_da_figura, tamanho_texto, fonte)
  ))
  executar_receita(
    receita        = receita,
    objetos        = rlang::set_names(list(resultado), nome_resultado),
    pacotes        = c("dplyr", "ggplot2"),
    mostrar_codigo = mostrar_codigo
  )
}

# As barras das frequências: deitadas nas categorias, para os nomes caberem;
# em pé e encostadas nas classes, como num histograma.
grafico_proporcoes_descricao <- function(resultado, nome_resultado, titulo, explicacao,
                                         mostrar_contagens, casas, tamanho_texto, fonte,
                                         mostrar_codigo) {
  nomes   <- resultado$nomes
  grupos  <- nomes$colunas_de_grupo
  varias  <- length(nomes$variaveis) > 1
  classes <- !is.null(nomes$amplitude_classe)
  por     <- if (length(grupos)) " dentro do grupo" else ""
  explicacao_da_figura <- paste0(
    "Barras: porcentagem de cada ", if (classes) "classe" else "categoria", por,
    if (mostrar_contagens) if (classes) "; em cima, a contagem" else "; ao lado, a porcentagem e a contagem",
    if (classes) ". Cada classe inclui o limite inferior.", if (!classes) "."
  )

  # Um painel por grupo e por variável.
  paineis <- if (varias && length(grupos)) {
    paste0("  facet_grid(rows = vars(variavel), cols = vars(", toString(grupos),
           "), scales = \"free_y\", space = \"free_y\")")
  } else if (varias) {
    "  facet_grid(rows = vars(variavel), scales = \"free_y\", space = \"free_y\")"
  } else if (length(grupos) == 2) {
    paste0("  facet_grid(rows = vars(", grupos[1], "), cols = vars(", grupos[2], "))")
  } else if (length(grupos) == 1) {
    paste0("  facet_wrap(vars(", grupos, "))")
  }
  # Muitas classes: um rótulo sim, outro não, para eles não se encostarem.
  quantas <- dplyr::n_distinct(resultado$frequencias$categoria)
  camadas <- c(
    if (classes) "ggplot(barras, aes(x = categoria, y = 100 * proporcao))"
    else "ggplot(barras, aes(x = 100 * proporcao, y = categoria))",
    if (classes) "  geom_col(width = 1, fill = \"#62B6B7\", colour = \"white\")"
    else "  geom_col(width = 0.7, fill = \"#2E7D8F\")",
    if (mostrar_contagens && classes)
      "  geom_text(aes(label = texto), vjust = -0.4, size = <<TAMANHO_MARCAS>>, colour = \"#0F3B5F\"<<FAMILIA_TEXTO>>)",
    if (mostrar_contagens && !classes)
      "  geom_text(aes(label = texto), hjust = -0.08, size = <<TAMANHO_MARCAS>>, colour = \"#0F3B5F\"<<FAMILIA_TEXTO>>)",
    paineis,
    if (classes) "  scale_y_continuous(labels = \\(x) paste0(x, \"%\"), expand = expansion(mult = c(0, 0.12)))"
    else paste0("  scale_x_continuous(labels = \\(x) paste0(x, \"%\"), expand = expansion(mult = c(0, ",
                if (!mostrar_contagens) "0.05" else if (length(grupos)) "0.6" else "0.25", ")))"),
    if (classes) paste0("  scale_x_discrete(guide = guide_axis(angle = 45",
                        if (quantas > 25) ", check.overlap = TRUE", "))"),
    paste(c("  labs(",
            if (!is.null(titulo)) "    title    = \"<<TITULO>>\",",
            if (explicacao) "    subtitle = \"<<EXPLICACAO>>\",",
            if (classes) "    x        = \"<<ROTULO_VARIAVEL>>\",\n    y        = \"Porcentagem das observações\""
            else paste0("    x        = \"Porcentagem das observações\",\n    y        = ",
                        if (varias) "NULL" else "\"<<ROTULO_VARIAVEL>>\""),
            "  )"), collapse = "\n"),
    paste0("  theme_classic(base_size = <<TAMANHO>><<FAMILIA_TEMA>>) +\n  theme(\n",
           "    plot.title          = element_text(colour = \"#0F3B5F\"),\n",
           "    plot.subtitle       = element_text(size = <<TAMANHO_EXPLICACAO>>, colour = \"grey30\"),\n",
           if (length(paineis)) "    strip.background    = element_blank(),\n",
           if (varias || length(grupos) == 2) "    strip.text.y        = element_text(angle = 0),\n",
           if (length(grupos)) "    panel.spacing.x     = unit(1.5, \"lines\"),\n",
           "    plot.title.position = \"plot\"\n  )")
  )
  receita <- paste(c(
    paste0("# As frequências, com o nome de cada variável por extenso e as categorias na\n",
           "# ordem da tabela", if (!classes) " (rev(), porque o eixo y começa por baixo)", ".\n",
           "rotulos <- <<ROTULOS>>\n",
           "barras  <- <<RESULTADO>>$frequencias |>\n",
           "  mutate(\n",
           "    variavel  = factor(rotulos[as.character(variavel)], levels = rotulos),\n",
           "    categoria = factor(categoria, levels = ",
           if (classes) "unique(categoria)" else "rev(unique(categoria))", ")",
           if (mostrar_contagens && classes) ",\n    texto     = if_else(n == 0, \"\", as.character(n))",
           if (mostrar_contagens && !classes)
             paste0(",\n    texto     = paste0(formatC(100 * proporcao, format = \"f\", digits = <<CASAS>>, ",
                    "decimal.mark = \",\"),\n                       \"% (\", n, \")\")"),
           "\n  )"),
    paste0("# A figura, camada por camada.\n", paste(camadas, collapse = " +\n"))
  ), collapse = "\n\n")

  receita <- preencher_receita(receita, c(
    list(RESULTADO       = nome_resultado,
         ROTULOS         = escrever_rotulos(nomes$rotulos[nomes$variaveis]),
         ROTULO_VARIAVEL = nomes$rotulos[[nomes$variaveis[1]]],
         CASAS           = casas),
    marcadores_da_figura(titulo, explicacao_da_figura, tamanho_texto, fonte)
  ))
  executar_receita(
    receita        = receita,
    objetos        = rlang::set_names(list(resultado), nome_resultado),
    pacotes        = c("dplyr", "ggplot2"),
    mostrar_codigo = mostrar_codigo
  )
}


# Exibição no console ----------------------------------------------------------

#' @export
print.clara_descricao <- function(x, ...) {
  nomes       <- x$nomes
  frequencias <- nomes$medida == "frequencias"

  # Título e tamanho da amostra.
  cat("\n", if (frequencias) "Frequências de " else "Descrição de ",
      paste(nomes$rotulos[nomes$variaveis], collapse = ", "),
      if (length(nomes$colunas_de_grupo))
        paste0(" por ", paste(nomes$rotulos[nomes$colunas_de_grupo], collapse = " e ")),
      "\n", sep = "")
  cat(x$amostra$usadas, "observações")
  if (x$amostra$excluidas > 0) {
    cat(" (", x$amostra$excluidas, " de ", x$amostra$total, " de fora, sem o grupo)", sep = "")
  }
  cat("\n")

  # A tabela da medida escolhida.
  if (frequencias) {
    cat("\n# Frequências\n")
    print(x$frequencias, n = 40)
    if (any(x$resumo$faltantes > 0)) {
      cat("\n# Valores informados e faltantes\n")
      print(x$resumo)
    }
  } else {
    escolhidas <- c("n", "faltantes",
                    if (nomes$medida == "media") c("media", "dp", "cv") else c("mediana", "q1", "q3"),
                    "minimo", "maximo", "assimetria")
    cat("\n# Resumo\n")
    print(x$resumo[c("variavel", nomes$colunas_de_grupo, escolhidas)], n = 40)
    if (nomes$medida == "media" && any(abs(x$resumo$assimetria) > 1, na.rm = TRUE)) {
      cat("Atenção: há distribuição muito assimétrica (assimetria acima de 1, sem o sinal).\n",
          "A mediana resume melhor: medida = \"mediana\".\n", sep = "")
    }
  }

  # O próximo passo e as partes que podem ser abertas com $.
  cat("\nA figura: ", figura_principal(x), ". A descrição não testa diferenças entre grupos.\n", sep = "")
  cat("Partes do resultado:", if (frequencias) "$frequencias", "$resumo $amostra $valores $dados\n")

  invisible(x)
}
