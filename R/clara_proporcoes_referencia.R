# =============================================================================
#  ClaRa: comparar proporções com uma referência (uma proporção e aderência)
# =============================================================================
#
#  Duas perguntas que comparar_proporcoes() responde sem a coluna dos grupos,
#  com referencia = :
#
#  - um número só, referencia = 0.5: a proporção do evento difere desse
#    valor (a metade, a norma, o que a literatura diz)? É o teste binomial
#    exato de uma proporção;
#  - um número por categoria, referencia = c("Fêmea" = 1, "Macho" = 1): as
#    categorias seguem as proporções esperadas (a razão sexual 1:1, a
#    segregação 9:3:3:1)? É o teste de aderência.
#
#  Aqui ficam a conferência das colunas, as receitas das duas análises, as
#  receitas que as funções para qualquer análise usam com elas, a figura
#  principal (desenhada por grafico_proporcoes()) e o relatório no console.
# =============================================================================


# A análise --------------------------------------------------------------------

# Os nomes das duas análises, como ficam em resultado$nomes$analise.
analises_com_referencia <- c("uma_proporcao", "aderencia")

# Confere as escolhas antes de calcular. Uma referência com um número só é a
# proporção do evento; com um número por categoria, as esperadas.
conferir_proporcoes_referencia <- function(dados, resposta, frequencia, referencia,
                                           teste, teste_escrito, evento, alternativa) {
  uma     <- length(referencia) == 1
  colunas <- c(resposta, frequencia)
  if (!is.numeric(referencia) || !length(referencia) || any(!is.finite(referencia))) {
    stop("referencia aceita a proporção do evento (referencia = 0.5) ou um número por categoria ",
         "(referencia = c(\"Fêmea\" = 1, \"Macho\" = 1)).", call. = FALSE)
  }
  faltam <- setdiff(colunas, names(dados))
  if (length(faltam)) {
    stop("Coluna não encontrada nos dados: ", toString(faltam), ".", call. = FALSE)
  }
  if (any(make.names(colunas) != colunas)) {
    stop("Use nomes de coluna sem espaços nem símbolos, como estadio_gonadal. Renomeie com rename().",
         call. = FALSE)
  }
  if (anyDuplicated(colunas) > 0) {
    stop("resposta e frequencia precisam ser colunas diferentes.", call. = FALSE)
  }

  # As linhas que entram: com resposta e, se houver, contagem.
  usadas <- !is.na(dados[[resposta]])
  if (!is.null(frequencia)) {
    conferir_contagens(dados[[frequencia]], frequencia)
    usadas <- usadas & !is.na(dados[[frequencia]])
  }
  presentes  <- unique(as.character(dados[[resposta]][usadas]))
  # Uma categoria pode não ter nenhuma observação e ainda ser um nível.
  conhecidas <- union(levels(as.factor(dados[[resposta]])), presentes)
  total      <- if (is.null(frequencia)) sum(usadas) else sum(dados[[frequencia]][usadas])
  entre_aspas <- function(x) paste0("\"", x, "\"", collapse = ", ")

  problema <- dplyr::case_when(
    total < 2 ~
      "A análise precisa de pelo menos duas observações com resposta.",
    uma && !is.null(names(referencia)) ~
      "Com nomes, referencia precisa de um número para cada categoria, e são pelo menos duas.",
    uma && (referencia <= 0 || referencia >= 1) ~
      "Com um número só, referencia é uma proporção entre 0 e 1, como 0.5 (50%).",
    uma && (length(evento) != 1 || !is.element(as.character(evento), conhecidas)) ~
      paste0("Diga de qual categoria é a proporção: evento = uma destas, ",
             entre_aspas(sort(conhecidas)), "."),
    uma && teste_escrito && teste != "exato" ~
      paste("Com um número só em referencia, o teste é o binomial exato: teste = \"exato\".",
            "Para o qui-quadrado de aderência, dê a referencia um número por categoria."),
    uma ~ "nenhum",
    is.null(names(referencia)) || any(!nzchar(names(referencia))) || anyDuplicated(names(referencia)) > 0 ~
      paste0("Dê nome a cada número de referencia, uma vez só, como as categorias de ", resposta,
             ": ", entre_aspas(sort(presentes)), "."),
    any(referencia <= 0) ~
      "Os números de referencia precisam ser maiores que zero: cada categoria tem uma parte esperada.",
    length(setdiff(presentes, names(referencia))) > 0 ~
      paste0("Falta em referencia o número esperado de: ",
             entre_aspas(setdiff(presentes, names(referencia))), "."),
    length(intersect(presentes, names(referencia))) == 0 ~
      paste0("Nenhuma categoria de referencia está em ", resposta, "."),
    !is.null(evento) ~
      paste("A aderência olha todas as categorias de uma vez: tire evento =. Para a proporção de",
            "uma categoria só, use um número em referencia, como 0.5."),
    alternativa != "bilateral" ~
      paste("A aderência não tem hipótese unilateral: tire alternativa =. Ela existe na proporção",
            "de uma categoria só, com um número em referencia."),
    teste == "exato" && length(referencia) > 2 ~
      paste("O teste exato de aderência da ClaRa vale para duas categorias. Com mais, use",
            "teste = \"monte_carlo\", que também não depende das frequências esperadas."),
    .default = "nenhum"
  )
  if (problema != "nenhum") stop(problema, call. = FALSE)
}

# Compara proporções com uma referência; comparar_proporcoes() chama esta
# função quando recebe referencia =.
comparar_proporcoes_referencia <- function(dados, nome_dados, coluna_resposta, coluna_frequencia,
                                           referencia, teste, teste_escrito, evento, alternativa,
                                           rotulo_resposta, rotulo_evento, confianca, mostrar_codigo) {

  conferir_proporcoes_referencia(dados, coluna_resposta, coluna_frequencia, referencia,
                                 teste, teste_escrito, evento, alternativa)
  uma     <- length(referencia) == 1
  analise <- if (uma) "uma_proporcao" else "aderencia"
  if (uma) teste <- "exato"

  # A receita tem duas escolhas: como contar e, na aderência, de onde vem o p.
  contar  <- variantes_contagem_referencia[[if (is.null(coluna_frequencia)) "linhas" else "contadas"]]
  receita <- preencher_receita(receitas_proporcoes_referencia[[analise]], list(
    FILTRO_FREQUENCIA = contar$filtro,
    FILTRO_CODIGO     = contar$codigo,
    CONTAGEM          = contar$contagem,
    TESTE             = variantes_teste_aderencia[[teste]]
  ))
  receita <- preencher_receita(receita, list(
    DADOS       = nome_dados,
    RESPOSTA    = coluna_resposta,
    FREQUENCIA  = coluna_frequencia,
    EVENTO      = if (uma) deparse(as.character(evento)),
    REFERENCIA  = texto_da_referencia(referencia),
    ALTERNATIVE = alternativas_r[[alternativa]],
    CONFIANCA   = confianca,
    ALFA        = 1 - confianca,
    Z_CRITICO   = formatC(stats::qnorm(1 - (1 - confianca) / 2), format = "f", digits = 2,
                          decimal.mark = ",")
  ))

  # Rodamos a receita, mostrando o código antes, se o aluno pediu.
  resultado <- executar_receita(
    receita        = receita,
    objetos        = rlang::set_names(list(dados), nome_dados),
    pacotes        = c("dplyr"),
    mostrar_codigo = mostrar_codigo
  )

  # Anotamos no resultado o que foi analisado; as outras funções vão precisar.
  resultado$nomes <- list(
    dados           = nome_dados,
    resposta        = coluna_resposta,
    frequencia      = coluna_frequencia,
    referencia      = referencia,
    teste           = teste,
    evento          = if (uma) as.character(evento),
    rotulo_evento   = if (uma) ou_entao(rotulo_evento, as.character(evento)),
    alternativa     = alternativa,
    rotulo_resposta = ou_entao(rotulo_resposta, coluna_resposta),
    confianca       = confianca,
    analise         = analise
  )

  structure(resultado, class = "clara_proporcoes")
}

# A referência como se escreve em R: 0.5, ou c("Fêmea" = 1, "Macho" = 1).
texto_da_referencia <- function(referencia) {
  numeros <- vapply(referencia, format, character(1), digits = 15, scientific = FALSE)
  if (is.null(names(referencia))) return(unname(numeros))
  nomes <- vapply(names(referencia), deparse, character(1))
  paste0("c(", paste(nomes, "=", numeros, collapse = ", "), ")")
}


# As receitas da análise -------------------------------------------------------

receitas_proporcoes_referencia <- list()

# Uma proporção: a contagem do evento e o teste binomial exato.
receitas_proporcoes_referencia$uma_proporcao <- "
# 1. As observações da análise: só as linhas com <<FILTRO_FREQUENCIA>>
dados_analise <- <<DADOS>> |>
  filter(!is.na(<<RESPOSTA>>)<<FILTRO_CODIGO>>) |>
  mutate(<<RESPOSTA>> = as.factor(<<RESPOSTA>>))

# 2. Quantas observações há em cada categoria. filter() tira os níveis sem
#    dados, menos o do evento: zero ocorrências também é um resultado.
<<CONTAGEM>>
contagens <- contagens |>
  filter(n > 0 | <<RESPOSTA>> == <<EVENTO>>)

# Quantas linhas havia, quantas entraram e quantas observações elas somam.
amostra <- tibble(
  linhas     = nrow(<<DADOS>>),
  usadas     = nrow(dados_analise),
  excluidas  = linhas - usadas,
  n          = sum(contagens$n),
  categorias = nrow(contagens)
)

# 3. O teste binomial exato: se a proporção de <<EVENTO>> fosse
#    <<REFERENCIA>>, qual seria a chance de uma amostra tão distante dela
#    quanto esta? A conta vem da distribuição binomial e vale em qualquer
#    tamanho de amostra. alternative: \"two.sided\" (a proporção difere da
#    referência), \"greater\" (é maior) ou \"less\" (é menor). No unilateral,
#    o intervalo vai até 0 ou até 1 de um dos lados.
n_evento <- sum(contagens$n[contagens$<<RESPOSTA>> == <<EVENTO>>])
binomial <- binom.test(x           = n_evento,
                       n           = amostra$n,
                       p           = <<REFERENCIA>>,
                       alternative = \"<<ALTERNATIVE>>\",
                       conf.level  = <<CONFIANCA>>)

teste <- tibble(
  teste      = \"Binomial exato\",
  evento     = <<EVENTO>>,
  n          = n_evento,
  total      = amostra$n,
  proporcao  = n / total,
  referencia = <<REFERENCIA>>,
  diferenca  = proporcao - referencia,
  ic_inf     = binomial$conf.int[1],
  ic_sup     = binomial$conf.int[2],
  p          = binomial$p.value,
  p_por      = \"da distribuição binomial\"
)

# 4. A proporção de cada categoria, com o intervalo de confiança exato de
#    Clopper-Pearson, sempre dos dois lados: os limites vêm da distribuição
#    beta e valem com contagens pequenas e com zero.
proporcoes <- contagens |>
  mutate(total     = sum(n),
         proporcao = n / total,
         ic_inf    = if_else(n == 0,     0, qbeta(<<ALFA>> / 2, n, total - n + 1)),
         ic_sup    = if_else(n == total, 1, qbeta(1 - <<ALFA>> / 2, n + 1, total - n)))

# 5. Tudo junto, numa lista com partes nomeadas.
list(
  teste      = teste,
  proporcoes = proporcoes,
  amostra    = amostra,
  dados      = dados_analise
)"

# Aderência: as contagens contra as esperadas pela referência.
receitas_proporcoes_referencia$aderencia <- "
# 1. A referência: a parte esperada de cada categoria. Dividir pela soma
#    transforma qualquer razão (1:1, 9:3:3:1) em proporções que somam 1.
referencia <- <<REFERENCIA>>
esperada   <- referencia / sum(referencia)

# 2. As observações da análise: só as linhas com <<FILTRO_FREQUENCIA>>
#    As categorias ficam na ordem da referência.
dados_analise <- <<DADOS>> |>
  filter(!is.na(<<RESPOSTA>>)<<FILTRO_CODIGO>>) |>
  mutate(<<RESPOSTA>> = factor(<<RESPOSTA>>, levels = names(referencia)))

# 3. Quantas observações há em cada categoria (.drop = FALSE guarda as
#    categorias com zero).
<<CONTAGEM>>

# Quantas linhas havia, quantas entraram e quantas observações elas somam.
amostra <- tibble(
  linhas     = nrow(<<DADOS>>),
  usadas     = nrow(dados_analise),
  excluidas  = linhas - usadas,
  n          = sum(contagens$n),
  categorias = nrow(contagens)
)

# 4. O qui-quadrado de aderência compara cada contagem com a esperada
#    (total de observações × proporção esperada). O aviso do R sobre
#    esperadas pequenas fica calado, porque o passo 6 as confere.
pearson <- suppressWarnings(chisq.test(contagens$n, p = esperada))

<<TESTE>>

# 6. As categorias: observada, esperada e o resíduo padronizado, que segue
#    a normal padrão se a referência valer. Acima de <<Z_CRITICO>>, sem o
#    sinal, a categoria se afasta do esperado. A regra de Cochran confere as
#    esperadas: o qui-quadrado pede no máximo 20% delas abaixo de 5 e
#    nenhuma abaixo de 1.
z_critico <- qnorm(1 - <<ALFA>> / 2)
celulas <- tibble(
  <<RESPOSTA>> = contagens$<<RESPOSTA>>,
  observadas       = contagens$n,
  esperadas        = as.vector(pearson$expected),
  residuo_ajustado = as.vector(pearson$stdres)
) |>
  mutate(leitura = case_when(residuo_ajustado >  z_critico ~ \"acima do esperado\",
                             residuo_ajustado < -z_critico ~ \"abaixo do esperado\",
                             .default                      = \"perto do esperado\"))

pressupostos <- celulas |>
  summarise(pressuposto = \"Frequências esperadas suficientes para o qui-quadrado\",
            teste       = \"Regra de Cochran\",
            estatistica = min(esperadas),
            p           = NA_real_,
            abaixo_de_5 = mean(esperadas < 5)) |>
  mutate(leitura = case_when(
    estatistica >= 1 & abaixo_de_5 <= 0.2 ~ \"esperadas suficientes para o qui-quadrado\",
    .default = \"esperadas pequenas: o p do qui-quadrado não é confiável\"
  ))

# 7. A proporção observada de cada categoria, ao lado da esperada, com o
#    intervalo de confiança exato de Clopper-Pearson (os limites vêm da
#    distribuição beta e valem com contagens pequenas e com zero).
proporcoes <- contagens |>
  mutate(total     = sum(n),
         proporcao = n / total,
         esperada  = as.vector(esperada),
         ic_inf    = if_else(n == 0,     0, qbeta(<<ALFA>> / 2, n, total - n + 1)),
         ic_sup    = if_else(n == total, 1, qbeta(1 - <<ALFA>> / 2, n + 1, total - n)))

# 8. Tudo junto, numa lista com partes nomeadas.
list(
  teste        = teste,
  proporcoes   = proporcoes,
  celulas      = celulas,
  pressupostos = pressupostos,
  amostra      = amostra,
  dados        = dados_analise
)"

# Como contar: cada linha é uma observação, ou a coluna traz as contagens.
variantes_contagem_referencia <- list(
  linhas = list(
    filtro   = "resposta.",
    codigo   = "",
    contagem = "contagens <- dados_analise |>
  count(<<RESPOSTA>>, name = \"n\", .drop = FALSE)"
  ),
  contadas = list(
    filtro   = "resposta e contagem.",
    codigo   = ", !is.na(<<FREQUENCIA>>)",
    contagem = "#    Cada linha já traz a sua contagem em <<FREQUENCIA>>: wt = soma as
#    contagens de cada categoria, em vez de contar as linhas.
contagens <- dados_analise |>
  count(<<RESPOSTA>>, wt = <<FREQUENCIA>>, name = \"n\", .drop = FALSE)"
  )
)

# De onde vem o p da aderência: o teste escrito na chamada.
variantes_teste_aderencia <- list(
  qui_quadrado = "
# 5. O teste: o p vem da distribuição qui-quadrado, com (categorias - 1)
#    graus de liberdade. Vale quando as frequências esperadas bastam (regra
#    de Cochran, no passo 6).
teste <- tibble(
  teste       = \"Qui-quadrado de aderência\",
  estatistica = unname(pearson$statistic),
  gl          = unname(pearson$parameter),
  p           = pearson$p.value,
  p_por       = \"da distribuição qui-quadrado\"
)",
  exato = "
# 5. O teste: com duas categorias, o p exato vem da distribuição binomial e
#    não depende das frequências esperadas. O qui-quadrado fica na tabela
#    como a medida do afastamento da referência.
exato <- binom.test(contagens$n[1], sum(contagens$n), p = esperada[[1]])
teste <- tibble(
  teste       = \"Binomial exato (aderência)\",
  estatistica = unname(pearson$statistic),
  gl          = unname(pearson$parameter),
  p           = exato$p.value,
  p_por       = \"do teste exato\"
)",
  monte_carlo = "
# 5. O teste: o p por Monte Carlo sorteia 100 000 amostras do mesmo tamanho,
#    com as proporções da referência, e conta em quantas o qui-quadrado
#    ficou tão grande quanto o observado (a própria amostra entra na conta,
#    por isso o + 1). Não depende das frequências esperadas. set.seed() fixa
#    o sorteio, para o p se repetir.
set.seed(2026)
sorteios <- rmultinom(100000, size = sum(contagens$n), prob = esperada)
qui_sorteados <- colSums((sorteios - pearson$expected)^2 / pearson$expected)
teste <- tibble(
  teste       = \"Aderência com p por Monte Carlo\",
  estatistica = unname(pearson$statistic),
  gl          = unname(pearson$parameter),
  p           = (sum(qui_sorteados >= estatistica - 1e-9) + 1) / (100000 + 1),
  p_por       = \"do sorteio de 100 000 amostras (Monte Carlo)\"
)"
)


# A figura principal -----------------------------------------------------------

# Desenha a figura das proporções com referência; grafico_proporcoes() chama
# esta função. Uma proporção: o ponto do evento e a linha da referência.
# Aderência: um ponto por categoria e um losango vazio na esperada.
grafico_proporcoes_referencia <- function(resultado, nome_resultado, rotulo_grupos, titulo,
                                          explicacao, mostrar_referencia, mostrar_contagens,
                                          casas, tamanho_texto, fonte, mostrar_codigo) {
  uma    <- resultado$nomes$analise == "uma_proporcao"
  evento <- resultado$nomes$evento
  nome_evento <- resultado$nomes$rotulo_evento
  nivel  <- format(resultado$nomes$confianca * 100)
  partes <- c(if (uma) paste("ponto: proporção de", nome_evento) else "pontos: proporção de cada categoria",
              paste0(if (uma) "barra" else "barras", ": intervalo de confiança exato de ", nivel, "%"),
              if (mostrar_referencia && uma)
                paste0("tracejado: a referência, ", porcento_curto(resultado$nomes$referencia)),
              if (mostrar_referencia && !uma) "losangos vazios: a proporção esperada")
  texto <- paste0(paste(partes, collapse = "; "), ".")
  texto <- paste0(toupper(substr(texto, 1, 1)), substring(texto, 2))
  texto <- paste(strwrap(texto, width = round(95 * 12 / tamanho_texto)), collapse = "\\n")

  t  <- trechos_grafico_proporcoes
  tr <- trechos_grafico_referencia
  linhas_labs <- c(
    if (!is.null(titulo)) "    title    = \"<<TITULO>>\",",
    if (explicacao) "    subtitle = \"<<EXPLICACAO>>\",",
    "    x        = \"<<EIXO_X>>\",",
    "    y        = \"<<ROTULO_RESPOSTA>>\""
  )
  camadas <- c(
    tr$base,
    if (mostrar_referencia && uma) tr$linha_referencia,
    t$barras_evento,
    t$circulos_evento,
    if (mostrar_referencia && !uma) tr$losangos,
    if (mostrar_contagens) tr$rotulos,
    t$escala_x,
    t$escala_y,
    paste(c("  labs(", linhas_labs, "  )"), collapse = "\n"),
    # Os textos ficam na margem da direita, que precisa de mais espaço.
    sub("5.5, 80, 5.5", "5.5, 125, 5.5", t$tema, fixed = TRUE)
  )
  receita <- paste(c(trimws(c(if (uma) tr$pontos_uma else tr$pontos_aderencia,
                              if (mostrar_contagens) t$texto)),
                     paste0("# A figura, camada por camada.\n",
                            paste(camadas, collapse = " +\n"))),
                   collapse = "\n\n")

  receita <- preencher_receita(receita, list(
    RESULTADO          = nome_resultado,
    RESPOSTA           = resultado$nomes$resposta,
    # As camadas comuns usam <<GRUPOS>> no eixo y: aqui, são as categorias.
    GRUPOS             = resultado$nomes$resposta,
    EVENTO             = if (uma) deparse(evento),
    ROTULO_RESPOSTA    = ou_entao(rotulo_grupos, resultado$nomes$rotulo_resposta),
    EIXO_X             = if (uma) paste("Proporção de", nome_evento) else "Proporção das observações",
    TITULO             = ou_entao(titulo, ""),
    EXPLICACAO         = texto,
    CASAS              = casas,
    TAMANHO            = tamanho_texto,
    FAMILIA_TEXTO      = if (fonte == "serif") ", family = \"serif\"" else "",
    FAMILIA_TEMA       = if (fonte == "serif") ", base_family = \"serif\"" else "",
    TAMANHO_MARCAS     = round(3.6 * tamanho_texto / 12, 1),
    TAMANHO_EXPLICACAO = round(10 * tamanho_texto / 12, 1)
  ))

  executar_receita(
    receita        = receita,
    objetos        = rlang::set_names(list(resultado), nome_resultado),
    pacotes        = c("dplyr", "ggplot2"),
    mostrar_codigo = mostrar_codigo
  )
}

# Uma proporção como porcentagem, só com as casas que ela tem: 50%, 33,33%.
porcento_curto <- function(x) {
  paste0(format(round(100 * x, 2), decimal.mark = ",", trim = TRUE), "%")
}

trechos_grafico_referencia <- list(
  pontos_uma = "
# A proporção de <<EVENTO>>, com o intervalo exato.
pontos <- <<RESULTADO>>$proporcoes |>
  filter(<<RESPOSTA>> == <<EVENTO>>)",
  pontos_aderencia = "
# A proporção de cada categoria, com o intervalo exato, e a esperada. As
# categorias vão de cima para baixo na ordem da referência (níveis invertidos
# com rev(), porque o eixo y começa por baixo).
pontos <- <<RESULTADO>>$proporcoes |>
  mutate(<<RESPOSTA>> = factor(<<RESPOSTA>>, levels = rev(levels(<<RESPOSTA>>))))",
  base = "ggplot(pontos, aes(x = proporcao, y = <<RESPOSTA>>))",
  linha_referencia = "  geom_vline(xintercept = <<RESULTADO>>$teste$referencia, linetype = \"dashed\",
             colour = \"grey40\")",
  losangos = "  geom_point(aes(x = esperada), shape = 5, size = 4, colour = \"#0F3B5F\", stroke = 1)",
  # Numa coluna à direita: ao lado da barra, a linha ou o losango da
  # referência passaria por cima do texto.
  rotulos = "  geom_text(aes(x = 1, label = texto), hjust = -0.1,
            size = <<TAMANHO_MARCAS>>, colour = \"#0F3B5F\"<<FAMILIA_TEXTO>>)"
)


# As receitas para qualquer análise --------------------------------------------

# Os marcadores que as receitas da proporção e da aderência usam a mais.
marcadores_referencia <- function(resultado) {
  nomes <- resultado$nomes
  if (!is.element(ou_entao(nomes$analise, ""), analises_com_referencia)) return(list())
  list(
    REFERENCIA       = if (length(nomes$referencia) == 1) texto_da_referencia(nomes$referencia),
    TEXTO_REFERENCIA = if (length(nomes$referencia) == 1) porcento_curto(nomes$referencia),
    ROTULO_RESPOSTA  = nomes$rotulo_resposta
  )
}

# h de Cohen: a distância entre duas proporções na escala do arco-seno.
receitas_efeito$uma_proporcao <- "
# Tamanho de efeito de uma proporção: o h de Cohen, a distância entre a
# proporção e a referência depois da transformação do arco-seno, em que uma
# mesma distância pesa o mesmo perto de 0, de 50% ou de 100%. O sinal é o da
# diferença. O intervalo vem dos limites exatos da proporção.
arco <- function(proporcao) 2 * asin(sqrt(proporcao))

<<RESULTADO>>$proporcoes |>
  filter(<<RESPOSTA>> == <<EVENTO>>) |>
  transmute(
    medida  = \"h de Cohen\",
    valor   = arco(proporcao) - arco(<<REFERENCIA>>),
    ic_inf  = arco(ic_inf) - arco(<<REFERENCIA>>),
    ic_sup  = arco(ic_sup) - arco(<<REFERENCIA>>),
    leitura = case_when(abs(valor) < 0.2 ~ \"desprezível\",
                        abs(valor) < 0.5 ~ \"pequeno\",
                        abs(valor) < 0.8 ~ \"médio\",
                        .default         = \"grande\")
  )"

# w de Cohen: o afastamento da referência, sem o peso do tamanho da amostra.
receitas_efeito$aderencia <- "
# Tamanho de efeito da aderência, com intervalo de confiança. w de Cohen:
# raiz de X² / n, o afastamento entre as proporções observadas e as
# esperadas sem o peso do tamanho da amostra. Zero é a aderência perfeita. O
# intervalo vem do qui-quadrado não central.
w <- cohens_w(<<RESULTADO>>$proporcoes$n, p = <<RESULTADO>>$proporcoes$esperada,
              ci = <<CONFIANCA>>, alternative = \"two.sided\")

tibble(
  medida  = \"w de Cohen\",
  valor   = w$Cohens_w,
  ic_inf  = w$CI_low,
  ic_sup  = w$CI_high,
  leitura = case_when(valor < 0.1 ~ \"desprezível\",
                      valor < 0.3 ~ \"pequeno\",
                      valor < 0.5 ~ \"médio\",
                      .default    = \"grande\")
)"

receitas_textos$uma_proporcao <- "
# 1. Números com vírgula decimal, e o p como se escreve em texto científico.
com_virgula <- function(x, casas = 2) {
  formatC(x, format = \"f\", digits = casas, decimal.mark = \",\")
}
porcentagem <- function(x) paste0(com_virgula(100 * x, 1), \"%\")

# 2. As peças do resultado que as frases usam.
alfa       <- <<ALFA>>
evento     <- <<NOME_EVENTO>>
amostra    <- <<RESULTADO>>$amostra
teste      <- <<RESULTADO>>$teste
do_evento  <- <<RESULTADO>>$proporcoes |>
  filter(<<RESPOSTA>> == <<EVENTO>>)
texto_p <- case_when(teste$p < 0.001 ~ \"*p* exato < 0,001\",
                     .default = paste(\"*p* exato =\", com_virgula(teste$p, 3)))

# 3. A amostra: quantas observações, e quantas são do evento.
texto_amostra <- paste0(
  case_when(amostra$excluidas == 0 ~ \"\",
            amostra$excluidas == 1 ~ \"Uma linha da base ficou de fora por falta de resposta ou de contagem. \",
            .default = paste0(amostra$excluidas, \" linhas da base ficaram de fora por falta de \",
                              \"resposta ou de contagem. \")),
  \"A amostra reuniu \", amostra$n, \" observações de <<ROTULO_RESPOSTA>>, das quais \", teste$n,
  \" de \", evento, \".\"
)

# 4. O teste: a proporção difere (ou é maior, ou menor) da referência?
comparacao <- case_when(\"<<ALTERNATIVA>>\" == \"maior\" ~ \"foi maior que\",
                        \"<<ALTERNATIVA>>\" == \"menor\" ~ \"foi menor que\",
                        .default = \"diferiu de\")
hipotese   <- case_when(\"<<ALTERNATIVA>>\" == \"maior\" ~ \"seja maior que\",
                        \"<<ALTERNATIVA>>\" == \"menor\" ~ \"seja menor que\",
                        .default = \"difira de\")
texto_teste <- case_when(
  teste$p < alfa ~
    paste0(\"Pelo teste binomial exato, a proporção de \", evento, \" \", comparacao,
           \" <<TEXTO_REFERENCIA>> (\", texto_p, \").\"),
  .default =
    paste0(\"Pelo teste binomial exato, não houve evidência de que a proporção de \", evento,
           \" \", hipotese, \" <<TEXTO_REFERENCIA>> (\", texto_p, \").\")
)

# 5. A proporção, com o intervalo exato dos dois lados.
intervalo <- paste0(porcentagem(do_evento$ic_inf), \" a \", porcentagem(do_evento$ic_sup))
texto_proporcoes <- paste0(
  \"A proporção de \", evento, \" foi de \", porcentagem(teste$proporcao), \" (\", teste$n, \" de \",
  teste$total, \"; IC <<NIVEL>>%: \", intervalo, \"), \",
  case_when(abs(teste$diferenca) < 0.0005 ~ \"igual à referência\",
            .default = paste0(com_virgula(100 * abs(teste$diferenca), 1), \" pontos percentuais \",
                              if_else(teste$diferenca > 0, \"acima\", \"abaixo\"), \" da referência\")),
  \" de <<TEXTO_REFERENCIA>>.\"
)

# 6. Efeito: o h de Cohen, na escala do arco-seno.
arco   <- function(proporcao) 2 * asin(sqrt(proporcao))
h      <- arco(teste$proporcao) - arco(teste$referencia)
classe <- case_when(abs(h) < 0.2 ~ \"desprezível\",
                    abs(h) < 0.5 ~ \"pequeno\",
                    abs(h) < 0.8 ~ \"médio\",
                    .default     = \"grande\")
texto_efeito <- paste0(
  \"A distância até a referência, medida pelo h de Cohen, foi de \", com_virgula(h),
  \" (IC <<NIVEL>>%: \", com_virgula(arco(do_evento$ic_inf) - arco(teste$referencia)), \" a \",
  com_virgula(arco(do_evento$ic_sup) - arco(teste$referencia)), \"), um efeito \", classe,
  \" pela convenção de Cohen.\"
)

# 7. Pressupostos: o teste exato não pede tamanho mínimo; o que ele supõe
#    vem do delineamento.
texto_pressupostos <- paste(
  \"O teste binomial exato vale em qualquer tamanho de amostra. O que ele supõe vem do\",
  \"delineamento: observações independentes, cada uma contada uma vez só, e todas com a mesma\",
  \"chance de ser\", paste0(evento, \".\"), \"Peixes do mesmo cardume ou do mesmo lance podem\",
  \"não ser independentes.\"
)

# 8. Alerta: o que pede cuidado antes de concluir.
texto_alerta <- case_when(
  teste$p >= alfa ~
    paste0(\"Não ter evidência de diferença não mostra que a proporção seja igual a \",
           \"<<TEXTO_REFERENCIA>>: com \", teste$total, \" observações, ela ainda pode estar entre \",
           intervalo, \".\"),
  .default =
    paste0(\"A conclusão vale para a população de onde a amostra veio: se o método de coleta \",
           \"captura mais uma categoria que outra, a proporção da amostra não é a da população.\")
)

# 9. Síntese: o resultado principal numa frase só.
texto_sintese <- paste0(
  \"Em \", teste$total, \" observações, a proporção de \", evento, \" foi de \",
  porcentagem(teste$proporcao), \" (IC <<NIVEL>>%: \", intervalo, \"), \",
  if_else(teste$p < alfa, \"com evidência\", \"sem evidência\"), \" de que ela \", hipotese,
  \" <<TEXTO_REFERENCIA>> (\", texto_p, \").\"
)

# 10. As notas das tabelas e a legenda da figura principal.
texto_nota_teste <- paste0(
  \"Teste binomial exato, \",
  case_when(\"<<ALTERNATIVA>>\" == \"maior\" ~ \"unilateral: a proporção é maior que a referência\",
            \"<<ALTERNATIVA>>\" == \"menor\" ~ \"unilateral: a proporção é menor que a referência\",
            .default = \"bilateral\"),
  \" (α = \", com_virgula(alfa), \"). IC: intervalo de confiança exato (Clopper-Pearson).\"
)
texto_nota_tabela <- paste0(
  \"n: número de observações. IC <<NIVEL>>%: intervalo de confiança exato (Clopper-Pearson) da \",
  \"proporção de cada categoria.\"
)
texto_legenda_figura <- paste0(
  \"Proporção de \", evento, \" (ponto), com o intervalo de confiança exato de <<NIVEL>>% (barra) \",
  \"e, à direita, a porcentagem e a contagem. A linha tracejada mostra a referência, \",
  \"<<TEXTO_REFERENCIA>>.\"
)

# 11. Todas as frases, numa lista com partes nomeadas.
list(
  amostra        = texto_amostra,
  teste          = texto_teste,
  proporcoes     = texto_proporcoes,
  efeito         = texto_efeito,
  pressupostos   = texto_pressupostos,
  alerta         = texto_alerta,
  poder          = \"\",
  sintese        = texto_sintese,
  nota_teste     = texto_nota_teste,
  nota_tabela    = texto_nota_tabela,
  legenda_figura = texto_legenda_figura
) |>
  lapply(as.character)"

receitas_textos$aderencia <- "
# 1. Números com vírgula decimal, e o p como se escreve em texto científico.
com_virgula <- function(x, casas = 2) {
  formatC(x, format = \"f\", digits = casas, decimal.mark = \",\")
}
porcentagem <- function(x) paste0(com_virgula(100 * x, 1), \"%\")
# A esperada sai com as casas que ela tem: 50%, 56,25%.
curta <- function(x) paste0(format(round(100 * x, 2), decimal.mark = \",\", drop0trailing = TRUE, trim = TRUE), \"%\")

# 2. As peças do resultado que as frases usam.
alfa       <- <<ALFA>>
amostra    <- <<RESULTADO>>$amostra
teste      <- <<RESULTADO>>$teste
proporcoes <- <<RESULTADO>>$proporcoes
celulas    <- <<RESULTADO>>$celulas
cochran    <- <<RESULTADO>>$pressupostos
categorias <- as.character(proporcoes$<<RESPOSTA>>)

# O p escrito com a sua origem: exato e Monte Carlo levam o nome junto.
nome_p <- case_when(teste$p_por == \"do teste exato\" ~ \"*p* exato\",
                    str_detect(teste$p_por, \"Monte Carlo\") ~ \"*p* (Monte Carlo)\",
                    .default = \"*p*\")
texto_p <- case_when(teste$p < 0.001 ~ paste(nome_p, \"< 0,001\"),
                     .default = paste(nome_p, \"=\", com_virgula(teste$p, 3)))
estatistica <- paste0(\"χ²(\", teste$gl, \") = \", com_virgula(teste$estatistica), \"; \", texto_p)

# 3. A amostra e o que se esperava dela.
esperado <- str_flatten_comma(paste(curta(proporcoes$esperada), \"de\", categorias),
                              last = \" e \")
texto_amostra <- paste0(
  case_when(amostra$excluidas == 0 ~ \"\",
            amostra$excluidas == 1 ~ \"Uma linha da base ficou de fora por falta de resposta ou de contagem. \",
            .default = paste0(amostra$excluidas, \" linhas da base ficaram de fora por falta de \",
                              \"resposta ou de contagem. \")),
  \"A amostra reuniu \", amostra$n, \" observações de <<ROTULO_RESPOSTA>>, em \",
  amostra$categorias, \" categorias. A referência esperava \", esperado, \".\"
)

# 4. O teste: as proporções observadas seguem as esperadas?
pelo <- case_when(teste$p_por == \"do teste exato\" ~ \"Pelo teste binomial exato\",
                  .default = \"Pelo qui-quadrado de aderência\")
texto_teste <- case_when(
  teste$p < alfa ~
    paste0(pelo, \", as proporções de <<ROTULO_RESPOSTA>> diferiram das esperadas (\",
           estatistica, \").\"),
  .default =
    paste0(pelo, \", não houve evidência de que as proporções de <<ROTULO_RESPOSTA>> \",
           \"difiram das esperadas (\", estatistica, \").\")
)

# 5. As proporções observadas, com o intervalo exato. Com duas categorias,
#    também a razão entre elas, como se escreve a razão sexual.
texto_proporcoes <- paste0(
  \"Proporções observadas: \",
  str_flatten_comma(paste0(porcentagem(proporcoes$proporcao), \" de \", categorias, \" (\",
                           proporcoes$n, \" de \", proporcoes$total, \"; IC <<NIVEL>>%: \",
                           porcentagem(proporcoes$ic_inf), \" a \", porcentagem(proporcoes$ic_sup),
                           \")\"), last = \" e \"), \".\"
)
if (nrow(proporcoes) == 2 && all(proporcoes$n > 0)) {
  razao <- function(x) paste0(com_virgula(x[1] / x[2]), \":1\")
  texto_proporcoes <- paste0(
    texto_proporcoes, \" A razão \", paste(categorias, collapse = \":\"), \" foi de \",
    razao(proporcoes$n), \" (esperada, \", razao(proporcoes$esperada), \").\"
  )
}

# 6. Efeito: o w de Cohen, o afastamento sem o peso do tamanho da amostra.
w      <- cohens_w(proporcoes$n, p = proporcoes$esperada, ci = <<NIVEL>> / 100,
                   alternative = \"two.sided\")
classe <- case_when(w$Cohens_w < 0.1 ~ \"desprezível\",
                    w$Cohens_w < 0.3 ~ \"pequeno\",
                    w$Cohens_w < 0.5 ~ \"médio\",
                    .default         = \"grande\")
texto_efeito <- paste0(
  \"O afastamento das proporções esperadas, medido pelo w de Cohen, foi de \",
  com_virgula(w$Cohens_w, 3), \" (IC <<NIVEL>>%: \", com_virgula(w$CI_low, 3), \" a \",
  com_virgula(w$CI_high, 3), \"), um efeito \", classe, \" pela convenção de Cohen.\"
)

# 7. Resíduos: com evidência, as categorias que se afastaram do esperado.
#    Com duas categorias, uma é o espelho da outra, e basta a primeira.
destaques <- celulas |>
  filter(leitura != \"perto do esperado\")
if (nrow(celulas) == 2) destaques <- slice_head(destaques, n = 1)
texto_residuos <- case_when(
  teste$p >= alfa ~
    \"Sem evidência de afastamento, os resíduos das categorias não foram interpretados.\",
  nrow(destaques) == 0 ~
    paste0(\"Nenhuma categoria se afastou do esperado além do valor crítico dos resíduos \",
           \"padronizados: o afastamento se espalha entre elas.\"),
  .default =
    paste0(\"Os resíduos padronizados apontaram onde está o afastamento: \",
           str_flatten_comma(paste0(destaques$<<RESPOSTA>>, \", \", destaques$leitura, \" (\",
                                    destaques$observadas, \" observadas, \",
                                    com_virgula(destaques$esperadas, 1), \" esperadas; r = \",
                                    com_virgula(destaques$residuo_ajustado), \")\"),
                             last = \" e \"), \".\")
)

# 8. Pressupostos: as esperadas, pela regra de Cochran; a independência, pelo
#    delineamento.
baixas <- paste0(sum(celulas$esperadas < 5), \" de \", nrow(celulas), \" categorias abaixo de 5; \",
                 \"a menor esperada, \", com_virgula(cochran$estatistica))
cochran_ok  <- cochran$estatistica >= 1 & cochran$abaixo_de_5 <= 0.2
pelo_qui    <- teste$p_por == \"da distribuição qui-quadrado\"
texto_cochran <- case_when(
  cochran_ok & pelo_qui ~
    paste0(\"As frequências esperadas bastaram para o qui-quadrado (regra de Cochran: \", baixas, \").\"),
  cochran_ok ~
    paste0(\"As frequências esperadas bastariam para o qui-quadrado (regra de Cochran: \", baixas,
           \"), mas o p veio \", teste$p_por, \".\"),
  pelo_qui ~
    paste0(\"As frequências esperadas ficaram pequenas para o qui-quadrado (regra de Cochran: \",
           baixas, \").\"),
  .default =
    paste0(\"As frequências esperadas ficaram pequenas para o qui-quadrado (regra de Cochran: \",
           baixas, \"); por isso o p veio \", teste$p_por, \", que não depende delas.\")
)
texto_pressupostos <- paste(
  texto_cochran,
  \"A independência das observações vem do delineamento: cada uma entra uma vez só na contagem.\",
  \"A referência precisa vir de uma hipótese ou da literatura, nunca dos próprios dados.\"
)

# 9. Alerta: o que pede cuidado antes de concluir.
texto_alerta <- case_when(
  !cochran_ok & pelo_qui ~
    paste0(\"Com frequências esperadas tão pequenas, o p do qui-quadrado não é confiável; use \",
           if_else(nrow(celulas) == 2, \"teste = \\\"exato\\\".\", \"teste = \\\"monte_carlo\\\".\")),
  teste$p >= alfa ~
    paste0(\"Não ter evidência de afastamento não mostra que a referência seja verdadeira: com \",
           amostra$n, \" observações, os intervalos de confiança mostram o quanto cada proporção \",
           \"ainda pode variar.\"),
  .default =
    paste0(\"O teste mostra o afastamento na amostra, não a causa dele: o método de coleta, a \",
           \"época ou o local podem capturar mais uma categoria que outra.\")
)

# 10. Síntese: o resultado principal numa frase só.
texto_sintese <- paste0(
  \"Em \", amostra$n, \" observações, \",
  if_else(teste$p < alfa, \"houve evidência\", \"não houve evidência\"),
  \" de que as proporções de <<ROTULO_RESPOSTA>> se afastem das esperadas (\", estatistica,
  \"; w de Cohen = \", com_virgula(w$Cohens_w, 3), \").\"
)

# 11. As notas das tabelas e a legenda da figura principal.
texto_nota_teste <- paste0(
  \"χ²: qui-quadrado de aderência; GL: graus de liberdade. O p vem \", teste$p_por, \" (α = \",
  com_virgula(alfa), \").\"
)
texto_nota_tabela <- paste0(
  \"Esperadas: contagens e proporções da referência. IC <<NIVEL>>%: intervalo de confiança exato \",
  \"(Clopper-Pearson) da proporção observada. Resíduo padronizado acima de \",
  com_virgula(qnorm(1 - alfa / 2)), \", sem o sinal: a categoria se afasta do esperado.\"
)
texto_legenda_figura <- paste0(
  \"Proporção observada de cada categoria de <<ROTULO_RESPOSTA>> (pontos), com o intervalo de \",
  \"confiança exato de <<NIVEL>>% (barras) e, à direita, a porcentagem e a contagem. Os losangos \",
  \"vazios mostram as proporções esperadas.\"
)

# 12. Todas as frases, numa lista com partes nomeadas.
list(
  amostra        = texto_amostra,
  teste          = texto_teste,
  proporcoes     = texto_proporcoes,
  efeito         = texto_efeito,
  residuos       = texto_residuos,
  pressupostos   = texto_pressupostos,
  alerta         = texto_alerta,
  poder          = \"\",
  sintese        = texto_sintese,
  nota_teste     = texto_nota_teste,
  nota_tabela    = texto_nota_tabela,
  legenda_figura = texto_legenda_figura
) |>
  lapply(as.character)"

receitas_tabela_teste$uma_proporcao <- "<<NUMEROS>>

# 2. A tabela do teste: a proporção do evento, a referência e o p exato.
tabela <- <<RESULTADO>>$teste |>
  transmute(Categoria     = <<NOME_EVENTO>>,
            n             = paste(n, \"de\", total),
            `Proporção`   = paste0(com_virgula(100 * proporcao, 1), \"%\"),
            `<<ROTULO_IC>>` = paste0(com_virgula(100 * ic_inf, 1), \" a \",
                                   com_virgula(100 * ic_sup, 1), \"%\"),
            `Referência`  = \"<<TEXTO_REFERENCIA>>\",
            p             = texto_p(p))

# 3. A tabela no tema escolhido.
tabela |>
  <<TEMA>> <<NOTA>>"

receitas_tabela_teste$aderencia <- receitas_tabela_teste$proporcoes

receitas_tabela_resumo$uma_proporcao <- "<<NUMEROS>>

# 2. Uma linha por categoria: as contagens, a porcentagem e o intervalo de
#    confiança exato.
tabela <- <<RESULTADO>>$proporcoes |>
  transmute(`<<ROTULO_RESPOSTA>>` = as.character(<<RESPOSTA>>),
            n             = as.character(n),
            `Proporção`   = paste0(com_virgula(100 * proporcao, 1), \"%\"),
            `<<ROTULO_IC>>` = paste0(com_virgula(100 * ic_inf, 1), \" a \",
                                   com_virgula(100 * ic_sup, 1), \"%\"))

# 3. A tabela no tema escolhido.
tabela |>
  <<TEMA>> <<NOTA>>"

receitas_tabela_resumo$aderencia <- "<<NUMEROS>>

# 2. Uma linha por categoria: o observado e o esperado, em contagem e em
#    porcentagem, o intervalo exato da proporção e o resíduo padronizado.
porcentagem <- function(x) paste0(com_virgula(100 * x, 1), \"%\")
curta <- function(x) paste0(format(round(100 * x, 2), decimal.mark = \",\", drop0trailing = TRUE, trim = TRUE), \"%\")
tabela <- <<RESULTADO>>$proporcoes |>
  mutate(esperadas = <<RESULTADO>>$celulas$esperadas,
         residuo   = <<RESULTADO>>$celulas$residuo_ajustado) |>
  transmute(`<<ROTULO_RESPOSTA>>` = as.character(<<RESPOSTA>>),
            Observadas    = paste0(n, \" (\", porcentagem(proporcao), \")\"),
            Esperadas     = paste0(com_virgula(esperadas, 1), \" (\", curta(esperada), \")\"),
            `<<ROTULO_IC>>` = paste0(com_virgula(100 * ic_inf, 1), \" a \",
                                   com_virgula(100 * ic_sup, 1), \"%\"),
            `Resíduo`     = com_virgula(residuo, 2))

# 3. A tabela no tema escolhido.
tabela |>
  <<TEMA>> <<NOTA>>"


# Exibição no console ----------------------------------------------------------

# print.clara_proporcoes() chama esta função nas análises com referência.
mostrar_proporcoes_referencia <- function(x) {
  uma <- x$nomes$analise == "uma_proporcao"
  cat("\n", if (uma) "Uma proporção: " else "Aderência: ", x$nomes$rotulo_resposta,
      if (uma) paste0(", proporção de ", x$nomes$rotulo_evento), "\n", sep = "")
  cat(x$amostra$n, " observações em ", x$amostra$categorias,
      if (x$amostra$categorias == 1) " categoria" else " categorias", sep = "")
  if (x$amostra$excluidas > 0) {
    cat("; ", x$amostra$excluidas, " de ", x$amostra$linhas,
        " linhas excluídas por falta de resposta ou de contagem", sep = "")
  }
  cat("\n\n# Teste\n")
  evidencia <- x$teste$p < 1 - x$nomes$confianca
  if (uma) {
    relacao <- switch(x$nomes$alternativa, maior = "seja maior que a", menor = "seja menor que a",
                      "difira da")
    cat("Binomial exato: ", x$teste$n, " de ", x$teste$total, " (",
        formatar_numero(100 * x$teste$proporcao, 1), "%); referência = ",
        porcento_curto(x$teste$referencia), "; ", formatar_p(x$teste$p, no_texto = TRUE), ": ",
        if (evidencia) "há" else "não há", " evidência de que a proporção ", relacao,
        " referência.\n", sep = "")
  } else {
    cat(x$teste$teste, ": qui-quadrado = ", formatar_numero(x$teste$estatistica), "; GL = ",
        x$teste$gl, "; ", formatar_p(x$teste$p, no_texto = TRUE), " (", x$teste$p_por, "): ",
        if (evidencia) "há" else "não há", " evidência de afastamento da referência.\n", sep = "")
  }
  cat("\n# Proporções (", rotulo_ic(x$nomes$confianca), " exato)\n", sep = "")
  print(x$proporcoes)
  if (!uma) {
    cat("\n# Pressupostos\n")
    print(x$pressupostos)
    if ((x$pressupostos$abaixo_de_5 > 0.2 || x$pressupostos$estatistica < 1) &&
        x$nomes$teste == "qui_quadrado") {
      cat("Esperadas pequenas: o p do qui-quadrado não é confiável; use teste = \"",
          if (x$amostra$categorias == 2) "exato" else "monte_carlo", "\".\n", sep = "")
    }
  }
  cat("A independência das observações vem do delineamento.\n")
  cat("\nPartes do resultado:", if (uma) "$teste $proporcoes $amostra $dados\n" else
    "$teste $proporcoes $celulas $pressupostos $amostra $dados\n")
  invisible(x)
}
