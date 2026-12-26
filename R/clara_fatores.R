# =============================================================================
#  ClaRa: comparar médias num experimento fatorial
# =============================================================================
#
#  comparar_fatores() responde à pergunta de um fatorial com dois fatores: o
#  efeito de um fator depende do nível do outro? A interação decide o
#  caminho das comparações:
#
#  - com interação significativa, cada fator é comparado dentro de cada
#    nível do outro (o desdobramento), com letras minúsculas e maiúsculas;
#  - sem ela, cada fator é comparado pela média sobre o outro (os efeitos
#    principais), com as letras de cada fator.
#
#  Com blocos =, é o fatorial em blocos casualizados. Com parcela =, são as
#  parcelas subdivididas (clara_fatores_parcelas.R). A figura principal é
#  grafico_interacao(); as funções para qualquer análise (escrever_resultados,
#  exibir_teste, exibir_resumo, medir_efeito, grafico_residuos, grafico_qq)
#  ganham aqui as receitas do fatorial.
# =============================================================================


# comparar_fatores() -----------------------------------------------------------
#' O efeito de um fator depende do nível do outro?
#'
#' Analisa um experimento fatorial com dois fatores (A e B), cada combinação
#' dos níveis formando um tratamento: ração × temperatura, densidade ×
#' salinidade. A ANOVA testa o efeito de cada fator e a interação entre eles,
#' e a interação decide as comparações:
#'
#' - **interação significativa**: o efeito de um fator muda conforme o nível
#'   do outro. Cada fator é comparado dentro de cada nível do outro (o
#'   desdobramento): a letra minúscula compara os níveis de A dentro de um
#'   nível de B (na coluna da tabela); a maiúscula, os níveis de B dentro de
#'   um nível de A (na linha);
#' - **interação não significativa**: cada fator é comparado pela média
#'   sobre os níveis do outro (os efeitos principais), com as letras de cada
#'   fator.
#'
#' As médias e as comparações de Tukey vêm do modelo (pacote emmeans), com o
#' erro do experimento inteiro. A tabela da ANOVA usa somas de quadrados do
#' Tipo II (car::Anova): com parcelas perdidas, a ordem dos fatores não muda
#' o resultado; com o fatorial completo, ela é igual à de summary().
#'
#' Com blocos, é o fatorial em blocos casualizados: o bloco entra no modelo
#' antes dos fatores e tira do resíduo a variação entre os blocos.
#'
#' Com `parcela`, são as **parcelas subdivididas**: o fator A foi aplicado à
#' parcela inteira (a temperatura do tanque), e o fator B, às partes dela (a
#' ração de cada gaiola do tanque). São dois erros: o fator A se testa com o
#' erro entre parcelas, porque a réplica dele é a parcela; o fator B e a
#' interação, com o erro entre subparcelas. O fatorial comum usaria um erro só e
#' contaria cada subparcela como réplica do fator A. As comparações de Tukey
#' usam o erro certo em cada caso, inclusive no desdobramento. A parcela sem
#' alguma das subparcelas sai inteira; o modelo misto, que a aproveita, confere
#' a conclusão (`resultado$caminhos`). A mesma conta serve quando as partes não
#' são sorteadas (períodos do mesmo local, zonas do mesmo recife), com mais um
#' cuidado, a esfericidade, em `resultado$pressupostos`. Funciona com e sem
#' `blocos`.
#'
#' @param dados a tabela, com uma linha por parcela
#' @param resposta a coluna numérica medida (ganho de peso, sobrevivência...)
#' @param fator_a a coluna do primeiro fator (ex.: ração); é o eixo x da figura
#' @param fator_b a coluna do segundo fator (ex.: temperatura); cada nível é uma linha da figura
#' @param rotulo_resposta como chamar a resposta nos gráficos e nos textos (ex.: "Ganho de peso (g)"); sem ele, vai o nome da coluna
#' @param rotulo_fator_a como chamar o fator A nos gráficos, nas tabelas e nos textos; sem ele, vai o nome da coluna
#' @param rotulo_fator_b como chamar o fator B; sem ele, vai o nome da coluna
#' @param confianca nível de confiança dos intervalos (padrão 0.95); a significância dos testes é 1 - confianca
#' @param blocos a coluna que diz o bloco de cada parcela, no fatorial em blocos casualizados; sem ela, o delineamento é o inteiramente casualizado
#' @param parcela nas parcelas subdivididas, a coluna que diz de que parcela (tanque, viveiro, recife) é cada linha; o fator A é o da parcela, e o B, o da subparcela. O código não se repete de um tratamento para outro
#' @param rotulo_parcela como chamar a parcela nos textos (ex.: "Tanque"); sem ele, vai o nome da coluna
#' @param mostrar_codigo TRUE imprime o código R antes do resultado
#'
#' @return Devolve uma lista. Cada parte se abre com $:
#'
#' - `resultado$resumo`: n, média, DP, EP e IC de cada combinação dos dois fatores; com interação significativa, também as letras do desdobramento (minúscula de A, maiúscula de B)
#' - `resultado$principais`: sem interação significativa, as médias de cada fator (média sobre o outro), com IC e letras; com ela, NULL
#' - `resultado$anova`: a tabela da ANOVA (Tipo II)
#' - `resultado$cv`: o coeficiente de variação do experimento (%)
#' - `resultado$interacao_significativa`: TRUE ou FALSE, o caminho que as comparações seguiram
#' - `resultado$pressupostos`: testes dos pressupostos, com uma leitura de cada um
#' - `resultado$pares`: as comparações de Tukey, com o fator comparado e, no desdobramento, o nível do outro
#' - `resultado$modelo`: o modelo aov()
#' - `resultado$amostra`: observações no total, usadas e excluídas
#' - `resultado$dados`: as observações usadas na análise
#'
#' Com `parcela`, no lugar de `resultado$cv` vem `resultado$erros`: os graus de
#' liberdade, o quadrado médio e o CV de cada erro. Vêm também
#' `resultado$caminhos` (a conclusão, a conferência pelo modelo misto e o engano
#' do erro único), `resultado$esfericidade` (o p corrigido por
#' Greenhouse-Geisser), `resultado$misto`, `resultado$incompletas` (as parcelas
#' que saíram), `resultado$parcelas` (a média de cada uma) e
#' `resultado$residuos` (os dos dois erros).
#'
#' @examples
#' # Ganho de peso de tilápias: três rações em duas temperaturas, com
#' # quatro tanques por combinação.
#' tilapias <- data.frame(
#'   racao       = rep(c("R1", "R2", "R3"), each = 8),
#'   temperatura = rep(rep(c("26C", "30C"), each = 4), times = 3),
#'   ganho       = c(50.2, 52.1, 48.7, 51.5, 55.8, 57.3, 54.1, 56.0,
#'                   53.4, 55.9, 52.8, 54.6, 64.7, 62.5, 66.1, 63.9,
#'                   51.3, 49.8, 52.6, 53.0, 56.9, 54.7, 57.5, 58.4)
#' )
#'
#' resultado <- tilapias |>
#'   comparar_fatores(resposta        = ganho,
#'                    fator_a         = racao,
#'                    fator_b         = temperatura,
#'                    rotulo_resposta = "Ganho de peso (g)",
#'                    rotulo_fator_a  = "Ração",
#'                    rotulo_fator_b  = "Temperatura")
#'
#' resultado
#' resultado$resumo
#'
#' resultado |>
#'   grafico_interacao()
#'
#' # O código R que rodou por baixo.
#' tilapias |>
#'   comparar_fatores(resposta       = ganho,
#'                    fator_a        = racao,
#'                    fator_b        = temperatura,
#'                    mostrar_codigo = TRUE)
#'
#' # Parcelas subdivididas: o recife (parcela) está num sítio só, e nele se
#' # contaram os peixes em três zonas (subparcelas).
#' recifes <- carregar_dados("recifes_ostras_heatmap") |>
#'   dplyr::filter(estacao == "verão", ano == 2021)
#'
#' recifes |>
#'   comparar_fatores(resposta       = riqueza_especies_zona,
#'                    fator_a        = sitio,
#'                    fator_b        = zona_recife,
#'                    parcela        = id_recife,
#'                    rotulo_parcela = "Recife")
#'
#' @concept Comparar fatores
#' @export
comparar_fatores <- function(dados,
                             resposta,
                             fator_a,
                             fator_b,
                             rotulo_resposta = NULL,
                             rotulo_fator_a  = NULL,
                             rotulo_fator_b  = NULL,
                             confianca       = 0.95,
                             blocos          = NULL,
                             parcela         = NULL,
                             rotulo_parcela  = NULL,
                             mostrar_codigo  = FALSE) {

  # Guardamos o nome da tabela que o aluno usou.
  nome_dados <- nome_do_objeto(substitute(dados), padrao = "dados")

  # Guardamos os nomes das três colunas, como o aluno as escreveu.
  coluna_resposta <- rlang::as_name(rlang::ensym(resposta))
  coluna_a        <- rlang::as_name(rlang::ensym(fator_a))
  coluna_b        <- rlang::as_name(rlang::ensym(fator_b))

  # Antes de calcular, conferimos se as colunas existem e servem.
  if (identical(coluna_a, coluna_b)) {
    stop("fator_a e fator_b precisam ser colunas diferentes.", call. = FALSE)
  }
  conferir_colunas(dados, coluna_resposta, coluna_a, aceita_hifen = TRUE)
  conferir_colunas(dados, coluna_resposta, coluna_b, aceita_hifen = TRUE)
  conferir_rotulo(rotulo_resposta, "rotulo_resposta")
  conferir_rotulo(rotulo_fator_a, "rotulo_fator_a")
  conferir_rotulo(rotulo_fator_b, "rotulo_fator_b")
  conferir_rotulo(rotulo_parcela, "rotulo_parcela")
  conferir_sim_ou_nao(mostrar_codigo, "mostrar_codigo")

  # O controle local: blocos (fatorial em DBC) ou nenhum (fatorial em DIC).
  controle <- delineamento_das_medias(
    dados,
    blocos  = coluna_opcional(rlang::enquo(blocos)),
    linhas  = NULL,
    colunas = NULL,
    colunas_da_analise = c(coluna_resposta, coluna_a, coluna_b)
  )
  coluna_parcela <- coluna_opcional(rlang::enquo(parcela))
  conferir_celulas(dados, coluna_resposta, coluna_a, coluna_b, controle)

  # Com parcela, são as parcelas subdivididas, com dois erros.
  if (!is.null(coluna_parcela)) {
    return(comparar_fatores_parcelas(
      dados, nome_dados, coluna_resposta, coluna_a, coluna_b, coluna_parcela, controle,
      rotulos = list(
        rotulo_resposta = ou_entao(rotulo_resposta, coluna_resposta),
        rotulo_grupos   = ou_entao(rotulo_fator_a, coluna_a),
        rotulo_fator_a  = ou_entao(rotulo_fator_a, coluna_a),
        rotulo_fator_b  = ou_entao(rotulo_fator_b, coluna_b),
        rotulo_parcela  = ou_entao(rotulo_parcela, coluna_parcela)
      ),
      confianca = confianca, mostrar_codigo = mostrar_codigo
    ))
  }

  # Trocamos os marcadores da receita pelos nomes desta análise.
  # O título do modelo vem antes dos trechos do controle local, que trazem
  # o da ANOVA de um fator; sem blocos, os trechos do controle ficam vazios.
  receita <- preencher_receita(receitas_medias$fatorial, c(
    list(TITULO_MODELO = titulos_fatorial[[controle$delineamento]]),
    controle$marcadores,
    list(
      FILTRO_CONTROLE  = "",
      FATORES_CONTROLE = "",
      TERMOS_CONTROLE  = "",
      DADOS     = nome_dados,
      RESPOSTA  = coluna_resposta,
      FATOR_A   = coluna_a,
      FATOR_B   = coluna_b,
      CONFIANCA = confianca,
      ALFA      = 1 - confianca,
      QUANTIL   = 1 - (1 - confianca) / 2
    )
  ))

  # Rodamos a receita, mostrando o código antes, se o aluno pediu.
  resultado <- executar_receita(
    receita        = receita,
    objetos        = rlang::set_names(list(dados), nome_dados),
    pacotes        = pacotes_medias$fatorial,
    mostrar_codigo = mostrar_codigo
  )

  # Anotamos no resultado o que foi analisado; as outras funções vão precisar.
  # O fator A também fica como "grupos": os gráficos de resíduos o usam nas
  # cores, como os grupos da ANOVA de um fator.
  resultado$nomes <- list(
    dados           = nome_dados,
    resposta        = coluna_resposta,
    grupos          = coluna_a,
    fator_a         = coluna_a,
    fator_b         = coluna_b,
    rotulo_resposta = ou_entao(rotulo_resposta, coluna_resposta),
    rotulo_grupos   = ou_entao(rotulo_fator_a, coluna_a),
    rotulo_fator_a  = ou_entao(rotulo_fator_a, coluna_a),
    rotulo_fator_b  = ou_entao(rotulo_fator_b, coluna_b),
    confianca       = confianca,
    analise         = "fatorial",
    delineamento    = controle$delineamento,
    blocos          = controle$blocos
  )

  # Damos ao resultado uma etiqueta, para o console saber como exibi-lo.
  structure(resultado, class = "clara_fatores")
}

# Confere as combinações dos dois fatores: todas precisam ter dados, e o
# resíduo precisa de graus de liberdade (repetições dentro das combinações
# ou blocos).
conferir_celulas <- function(dados, coluna_resposta, coluna_a, coluna_b, controle) {
  usadas <- dados[!is.na(dados[[coluna_resposta]]) & !is.na(dados[[coluna_a]]) &
                    !is.na(dados[[coluna_b]]), , drop = FALSE]
  if (!is.null(controle$blocos)) usadas <- usadas[!is.na(usadas[[controle$blocos]]), , drop = FALSE]
  contagem <- table(as.character(usadas[[coluna_a]]), as.character(usadas[[coluna_b]]))
  vazias   <- which(contagem == 0, arr.ind = TRUE)
  if (nrow(vazias) > 0) {
    stop("A combinação ", rownames(contagem)[vazias[1, 1]], " e ",
         colnames(contagem)[vazias[1, 2]], " não tem dados. O fatorial precisa ",
         "de todas as combinações dos dois fatores. Se for o caso, tire esse nível com ",
         "filter() e diga isso no texto.", call. = FALSE)
  }
  blocos <- if (is.null(controle$blocos)) 0 else dplyr::n_distinct(usadas[[controle$blocos]]) - 1
  if (nrow(usadas) - length(contagem) - blocos < 2) {
    stop("Faltam repetições: cada combinação dos dois fatores precisa aparecer ",
         "mais de uma vez (em parcelas ou em blocos) para sobrar resíduo.", call. = FALSE)
  }
}

# O passo 3 da receita, conforme o delineamento.
titulos_fatorial <- list(
  dic = paste(
    "ANOVA fatorial: os dois fatores e a interação entre eles. A * B é o",
    "mesmo que A + B + A:B; a interação pergunta se o efeito de um fator",
    "muda conforme o nível do outro.",
    sep = "\n#    "
  ),
  dbc = paste(
    "ANOVA fatorial em blocos casualizados: o bloco entra no modelo antes",
    "dos fatores e tira do resíduo a variação entre os blocos. Depois vêm",
    "os dois fatores e a interação (A * B é o mesmo que A + B + A:B).",
    sep = "\n#    "
  )
)


# A receita da análise ---------------------------------------------------------

receitas_medias$fatorial <- "
# 1. As observações da análise: só as linhas completas (resposta, os dois
#    fatores e, se houver, o bloco). O droplevels() tira os níveis sem dados.
dados_analise <- <<DADOS>> |>
  filter(!is.na(<<RESPOSTA>>), !is.na(<<FATOR_A>>), !is.na(<<FATOR_B>>)<<FILTRO_CONTROLE>>) |>
  mutate(<<FATOR_A>> = factor(<<FATOR_A>>),
         <<FATOR_B>> = factor(<<FATOR_B>>)<<FATORES_CONTROLE>>) |>
  droplevels()

# Quantas observações havia, quantas entraram e quantas ficaram de fora.
amostra <- tibble(
  total     = nrow(<<DADOS>>),
  usadas    = nrow(dados_analise),
  excluidas = total - usadas
)

# 2. Resumo de cada combinação dos dois fatores (os tratamentos do fatorial).
resumo <- dados_analise |>
  group_by(<<FATOR_A>>, <<FATOR_B>>) |>
  summarise(
    n      = n(),
    media  = mean(<<RESPOSTA>>),
    dp     = sd(<<RESPOSTA>>),
    ep     = dp / sqrt(n),
    ic_inf = media - qt(<<QUANTIL>>, df = n - 1) * ep,
    ic_sup = media + qt(<<QUANTIL>>, df = n - 1) * ep,
    .groups = \"drop\"
  )

# 3. <<TITULO_MODELO>>
modelo <- aov(<<RESPOSTA>> ~ <<TERMOS_CONTROLE>> <<FATOR_A>> * <<FATOR_B>>, data = dados_analise)

#    A tabela usa somas de quadrados do Tipo II (Anova(), do car): com
#    parcelas perdidas, a ordem dos fatores na fórmula não muda o resultado.
#    Com todas as parcelas, ela é igual à de summary(modelo).
anova <- Anova(modelo, type = 2) |>
  tidy() |>
  transmute(
    fonte = if_else(term == \"Residuals\", \"Resíduos\", term),
    gl    = df,
    sq    = sumsq,
    qm    = sumsq / df,
    f     = statistic,
    p     = p.value
  )

# Coeficiente de variação do experimento (%): a raiz do QM do resíduo sobre
# a média geral. Quanto menor, mais preciso o experimento.
qm_residuo <- anova |> filter(fonte == \"Resíduos\") |> pull(qm)
cv         <- 100 * sqrt(qm_residuo) / mean(dados_analise$<<RESPOSTA>>)

# 4. Pressupostos: normalidade dos resíduos e igualdade das variâncias entre
#    as combinações dos dois fatores. O Levene usa os resíduos do modelo.
diagnostico <- dados_analise |>
  mutate(residuo = residuals(modelo))

normalidade <- shapiro.test(diagnostico$residuo) |> tidy()
variancias  <- leveneTest(residuo ~ <<FATOR_A>> * <<FATOR_B>>, data = diagnostico) |> tidy()

pressupostos <- tibble(
  pressuposto = c(\"Normalidade dos resíduos\", \"Homogeneidade das variâncias\"),
  teste       = c(\"Shapiro-Wilk\", \"Levene\"),
  estatistica = c(normalidade$statistic, variancias$statistic),
  p           = c(normalidade$p.value, variancias$p.value)
) |>
  mutate(leitura = case_when(
    p >= <<ALFA>> ~ \"sem evidência contra o pressuposto\",
    p <  <<ALFA>> ~ \"pressuposto rejeitado: interpretar com cautela\"
  ))

# 5. Uma função para não repetir o mesmo passo: as médias de um fator pelo
#    modelo (emmeans), dentro de cada nível do outro quando há `dentro`, as
#    comparações de Tukey e as letras de cada conjunto. A maior média leva
#    \"a\". O emmeans lista os pares na ordem de combn(): 1-2, 1-3, 2-3...
#    Sem interação significativa, o emmeans lembra que ela está no modelo;
#    como ela já foi testada, o suppressMessages() cala esse lembrete.
comparar <- function(fator, dentro = NULL) {
  medias_modelo <- emmeans(modelo, specs = fator, by = dentro, level = <<CONFIANCA>>) |>
    suppressMessages()

  medias <- summary(medias_modelo) |>
    as_tibble() |>
    rename(media = emmean, ic_inf = lower.CL, ic_sup = upper.CL) |>
    select(-SE, -df)
  pares <- pairs(medias_modelo, adjust = \"tukey\") |>
    summary(infer = TRUE, level = <<CONFIANCA>>) |>
    as_tibble()

  # Um conjunto de comparações por nível de `dentro` (ou um só, sem ele).
  conjunto_medias <- if (is.null(dentro)) rep(\"todos\", nrow(medias)) else medias[[dentro]]
  conjunto_pares  <- if (is.null(dentro)) rep(\"todos\", nrow(pares))  else pares[[dentro]]
  medias$letra      <- NA_character_
  pares$comparacao  <- NA_character_
  for (conjunto in unique(as.character(conjunto_medias))) {
    linhas_m <- conjunto_medias == conjunto
    linhas_p <- conjunto_pares  == conjunto
    niveis   <- as.character(medias[[fator]][linhas_m])
    dupla    <- combn(niveis, 2)
    pares$comparacao[linhas_p] <- paste(dupla[1, ], \"-\", dupla[2, ])

    # A matriz dos p de Tukey, simétrica, com os níveis da maior para a menor média.
    matriz_p <- matrix(1, length(niveis), length(niveis), dimnames = list(niveis, niveis))
    matriz_p[lower.tri(matriz_p)] <- pares$p.value[linhas_p]
    matriz_p[upper.tri(matriz_p)] <- t(matriz_p)[upper.tri(matriz_p)]
    ordem  <- niveis[order(medias$media[linhas_m], decreasing = TRUE)]
    letras <- multcompLetters(matriz_p[ordem, ordem], threshold = <<ALFA>>)$Letters
    medias$letra[linhas_m] <- letras[niveis]
  }

  pares <- pares |>
    transmute(
      fator      = fator,
      dentro_de  = if (is.null(dentro)) NA_character_ else paste(dentro, \"=\", .data[[dentro]]),
      comparacao,
      diferenca  = estimate,
      ic_inf     = lower.CL,
      ic_sup     = upper.CL,
      p_ajustado = p.value
    )
  list(medias = medias, pares = pares)
}

# 6. A interação decide o caminho das comparações.
p_interacao <- anova |> filter(fonte == \"<<FATOR_A>>:<<FATOR_B>>\") |> pull(p)
interacao_significativa <- p_interacao < <<ALFA>>

if (interacao_significativa) {
  # Com interação: o desdobramento. Cada fator dentro de cada nível do
  # outro. A minúscula compara <<FATOR_A>> dentro de um nível de
  # <<FATOR_B>>; a maiúscula, <<FATOR_B>> dentro de um nível de <<FATOR_A>>.
  a_dentro_de_b <- comparar(\"<<FATOR_A>>\", dentro = \"<<FATOR_B>>\")
  b_dentro_de_a <- comparar(\"<<FATOR_B>>\", dentro = \"<<FATOR_A>>\")

  resumo <- resumo |>
    left_join(a_dentro_de_b$medias |> select(<<FATOR_A>>, <<FATOR_B>>, minuscula = letra),
              by = c(\"<<FATOR_A>>\", \"<<FATOR_B>>\")) |>
    left_join(b_dentro_de_a$medias |> select(<<FATOR_A>>, <<FATOR_B>>, maiuscula = letra),
              by = c(\"<<FATOR_A>>\", \"<<FATOR_B>>\")) |>
    mutate(letra = paste0(minuscula, toupper(maiuscula)), .keep = \"unused\")
  principais <- NULL
  pares      <- bind_rows(a_dentro_de_b$pares, b_dentro_de_a$pares)
} else {
  # Sem interação: os efeitos principais. Cada fator pela média sobre os
  # níveis do outro, com as suas letras.
  so_a <- comparar(\"<<FATOR_A>>\")
  so_b <- comparar(\"<<FATOR_B>>\")

  principais <- bind_rows(
    so_a$medias |> transmute(fator = \"<<FATOR_A>>\", nivel = as.character(<<FATOR_A>>),
                             media, ic_inf, ic_sup, letra),
    so_b$medias |> transmute(fator = \"<<FATOR_B>>\", nivel = as.character(<<FATOR_B>>),
                             media, ic_inf, ic_sup, letra)
  )
  pares <- bind_rows(so_a$pares, so_b$pares)
}

# 7. Tudo junto, numa lista com partes nomeadas.
list(
  resumo       = resumo,
  principais   = principais,
  anova        = anova,
  cv           = cv,
  interacao_significativa = interacao_significativa,
  pressupostos = pressupostos,
  pares        = pares,
  modelo       = modelo,
  amostra      = amostra,
  dados        = dados_analise
)"

pacotes_medias$fatorial <- c("dplyr", "broom", "car", "emmeans", "multcompView")


# Exibição no console ----------------------------------------------------------

#' @export
print.clara_fatores <- function(x, ...) {
  if (identical(x$nomes$analise, "parcelas_subdivididas")) {
    imprimir_parcelas(x)
    return(invisible(x))
  }
  nomes <- x$nomes
  linha <- function(fonte) x$anova[x$anova$fonte == fonte, ]
  gl_residuos <- x$anova$gl[x$anova$fonte == "Resíduos"]
  frase_f <- function(fonte, rotulo) {
    l <- linha(fonte)
    cat(rotulo, ": F(", l$gl, ", ", gl_residuos, ") = ", formatar_numero(l$f), "; ",
        formatar_p(l$p, no_texto = TRUE), "\n", sep = "")
  }

  # Título e tamanho da amostra.
  cat("\nExperimento fatorial:", nomes$rotulo_resposta, "por", nomes$rotulo_fator_a,
      "e", nomes$rotulo_fator_b,
      if (identical(nomes$delineamento, "dbc")) "(em blocos casualizados)", "\n")
  cat(nrow(x$dados), "observações em", nrow(x$resumo), "combinações")
  if (x$amostra$excluidas > 0) {
    cat(" (", x$amostra$excluidas, " de ", x$amostra$total,
        " excluídas por falta de dados)", sep = "")
  }
  cat("\n")

  cat("\n# ANOVA (soma de quadrados Tipo II)\n")
  print(x$anova)
  frase_f(nomes$fator_a, nomes$rotulo_fator_a)
  frase_f(nomes$fator_b, nomes$rotulo_fator_b)
  frase_f(paste0(nomes$fator_a, ":", nomes$fator_b),
          paste("Interação", nomes$rotulo_fator_a, "×", nomes$rotulo_fator_b))
  cat("Coeficiente de variação do experimento: ", formatar_numero(x$cv, 1), "%\n", sep = "")

  # O caminho das comparações.
  if (x$interacao_significativa) {
    cat("\nA interação foi significativa: cada fator foi comparado dentro de cada",
        "nível do outro (desdobramento).\n")
    cat("\n# Médias de cada combinação, com as letras (minúscula: ",
        nomes$rotulo_fator_a, " dentro de ", nomes$rotulo_fator_b, "; maiúscula: ",
        nomes$rotulo_fator_b, " dentro de ", nomes$rotulo_fator_a, ")\n", sep = "")
    print(x$resumo)
  } else {
    cat("\nA interação não foi significativa: cada fator foi comparado pela média",
        "sobre o outro (efeitos principais).\n")
    cat("\n# Médias de cada combinação\n")
    print(x$resumo)
    cat("\n# Médias de cada fator, com as letras\n")
    print(x$principais)
  }

  cat("\n# Pressupostos\n")
  print(x$pressupostos)

  cat("\n# Comparações de Tukey\n")
  print(x$pares)

  cat("\nPartes do resultado: $resumo",
      if (!x$interacao_significativa) "$principais",
      "$anova $cv $interacao_significativa $pressupostos $pares $modelo $amostra $dados\n")
  invisible(x)
}


# grafico_interacao() ----------------------------------------------------------
#' O efeito de um fator muda conforme o nível do outro?
#'
#' A figura do fatorial: a média de cada combinação dos dois fatores, com o
#' fator A no eixo x e uma linha para cada nível do fator B. Linhas
#' paralelas indicam que o efeito de A é o mesmo em todos os níveis de B
#' (sem interação); linhas que se afastam, se aproximam ou se cruzam indicam
#' interação. Com interação significativa, cada média leva as letras do
#' desdobramento: a minúscula compara os níveis de A dentro de um nível de
#' B; a maiúscula, os níveis de B dentro de um nível de A.
#'
#' @param resultado o que comparar_fatores() devolveu
#' @param rotulo_resposta texto do eixo y; sem ele, vai o da análise
#' @param rotulo_fator_a texto do eixo x; sem ele, vai o da análise
#' @param rotulo_fator_b título da legenda das linhas; sem ele, vai o da análise
#' @param titulo título da figura; sem ele (NULL, o padrão), a figura sai sem título
#' @param explicacao TRUE (padrão) escreve, no topo, o que cada elemento representa
#' @param haste o que a haste mostra: "ic" (padrão, intervalo de confiança da média), "ep" (erro padrão) ou "dp" (desvio padrão)
#' @param mostrar_pontos TRUE (padrão) mostra as observações
#' @param mostrar_letras TRUE (padrão) escreve as letras do desdobramento, quando a interação é significativa
#' @param cores "ocean" (padrão), "cinza" ou um vetor de cores, uma por nível do fator B
#' @param tamanho_texto tamanho base do texto (padrão 12)
#' @param fonte "sans" (padrão) ou "serif"
#' @param mostrar_codigo TRUE imprime o código R antes do gráfico
#'
#' @return Devolve um gráfico do ggplot2; ajustes extras entram com +.
#'
#' @examples
#' tilapias <- data.frame(
#'   racao       = rep(c("R1", "R2", "R3"), each = 8),
#'   temperatura = rep(rep(c("26C", "30C"), each = 4), times = 3),
#'   ganho       = c(50.2, 52.1, 48.7, 51.5, 55.8, 57.3, 54.1, 56.0,
#'                   53.4, 55.9, 52.8, 54.6, 64.7, 62.5, 66.1, 63.9,
#'                   51.3, 49.8, 52.6, 53.0, 56.9, 54.7, 57.5, 58.4)
#' )
#'
#' resultado <- tilapias |>
#'   comparar_fatores(resposta = ganho, fator_a = racao, fator_b = temperatura)
#'
#' resultado |>
#'   grafico_interacao(rotulo_resposta = "Ganho de peso (g)")
#'
#' @concept Comparar fatores
#' @export
grafico_interacao <- function(resultado,
                              rotulo_resposta = NULL,
                              rotulo_fator_a  = NULL,
                              rotulo_fator_b  = NULL,
                              titulo          = NULL,
                              explicacao      = TRUE,
                              haste           = c("ic", "ep", "dp"),
                              mostrar_pontos  = TRUE,
                              mostrar_letras  = TRUE,
                              cores           = c("ocean", "cinza"),
                              tamanho_texto   = 12,
                              fonte           = c("sans", "serif"),
                              mostrar_codigo  = FALSE) {

  # Guardamos o nome do resultado, como o aluno o chamou.
  nome_resultado <- nome_do_objeto(substitute(resultado), padrao = "resultado")

  # Este gráfico desenha o resultado de comparar_fatores().
  conferir_resultado(resultado, "clara_fatores",
                     "grafico_interacao() desenha o resultado de comparar_fatores().")

  # Conferimos as escolhas antes de desenhar.
  haste <- escolher_opcao(haste, c("ic", "ep", "dp"), "haste")
  fonte <- escolher_opcao(fonte, c("sans", "serif"), "fonte")
  if (identical(cores, c("ocean", "cinza"))) cores <- "ocean"
  conferir_rotulo(rotulo_resposta, "rotulo_resposta")
  conferir_rotulo(rotulo_fator_a, "rotulo_fator_a")
  conferir_rotulo(rotulo_fator_b, "rotulo_fator_b")
  conferir_sim_ou_nao(explicacao,     "explicacao")
  conferir_sim_ou_nao(mostrar_pontos, "mostrar_pontos")
  conferir_sim_ou_nao(mostrar_letras, "mostrar_letras")
  conferir_sim_ou_nao(mostrar_codigo, "mostrar_codigo")
  vetor_cores <- escolher_cores(cores)

  # As letras só existem no desdobramento (interação significativa).
  com_letras <- mostrar_letras && isTRUE(resultado$interacao_significativa)
  niveis_b   <- nlevels(resultado$resumo[[resultado$nomes$fator_b]])

  # Os limites da haste e o nome dela na explicação.
  limites <- list(
    ic = c("ic_inf",     "ic_sup",     paste0("IC ", resultado$nomes$confianca * 100, "% da média")),
    ep = c("media - ep", "media + ep", "média ± EP"),
    dp = c("media - dp", "media + dp", "média ± DP")
  )[[haste]]

  # A explicação do topo cita só as partes que aparecem na figura.
  partes <- c(if (mostrar_pontos) "pontos: observações",
              "losango: média",
              paste("hastes:", limites[3]))
  texto_explicacao <- paste0(
    toupper(substr(partes[1], 1, 1)), substring(paste(partes, collapse = "; "), 2), ".",
    "\\nLinhas paralelas: sem interação.",
    if (com_letras) paste0("\\nLetra minúscula: <<ROTULO_FATOR_A>> em cada nível de <<ROTULO_FATOR_B>>; ",
                           "maiúscula: <<ROTULO_FATOR_B>> em cada nível de <<ROTULO_FATOR_A>>.")
  )

  # Os textos da figura: título, explicação, eixos e legenda.
  linhas_labs <- c(
    if (!is.null(titulo)) "    title    = \"<<TITULO>>\",",
    if (explicacao) "    subtitle = \"<<EXPLICACAO>>\",",
    "    x        = \"<<ROTULO_FATOR_A>>\",",
    "    y        = \"<<ROTULO_RESPOSTA>>\",",
    "    colour   = \"<<ROTULO_FATOR_B>>\""
  )

  t <- trechos_grafico_interacao
  preparo <- c(trecho_de_cores(vetor_cores), t$medias,
               if (com_letras && mostrar_pontos) t$altura_com_pontos,
               if (com_letras && !mostrar_pontos) t$altura_sem_pontos)
  camadas <- c(
    t$base,
    if (mostrar_pontos) t$pontos,
    t$linhas,
    t$haste,
    t$media,
    if (com_letras) t$letras,
    t$escala_cor,
    if (com_letras) t$escala_y,
    paste(c("  labs(", linhas_labs, "  )"), collapse = "\n"),
    t$tema
  )
  receita <- paste(c(trimws(preparo),
                     paste0("# A figura, camada por camada.\n",
                            paste(camadas, collapse = " +\n"))),
                   collapse = "\n\n")

  # Trocamos os marcadores pelos nomes e pelas escolhas desta figura. As
  # cores seguem o fator B, que dá uma linha para cada nível.
  receita <- preencher_receita(receita, list(
    EXPLICACAO         = texto_explicacao,
    RESULTADO          = nome_resultado,
    RESPOSTA           = resultado$nomes$resposta,
    GRUPOS             = resultado$nomes$fator_b,
    FATOR_A            = resultado$nomes$fator_a,
    FATOR_B            = resultado$nomes$fator_b,
    ROTULO_RESPOSTA    = ou_entao(rotulo_resposta, resultado$nomes$rotulo_resposta),
    ROTULO_FATOR_A     = ou_entao(rotulo_fator_a, resultado$nomes$rotulo_fator_a),
    ROTULO_FATOR_B     = ou_entao(rotulo_fator_b, resultado$nomes$rotulo_fator_b),
    TITULO             = ou_entao(titulo, ""),
    # Com três ou mais linhas, as letras precisam de mais espaço entre si.
    LARGURA            = if (com_letras) max(0.3, min(0.7, 0.2 * niveis_b)) else 0.3,
    NOME_HASTE         = limites[3],
    HASTE_INF          = limites[1],
    HASTE_SUP          = limites[2],
    TAMANHO            = tamanho_texto,
    FAMILIA_TEXTO      = dplyr::case_when(fonte == "serif" ~ ", family = \"serif\"",
                                          .default         = ""),
    FAMILIA_TEMA       = dplyr::case_when(fonte == "serif" ~ ", base_family = \"serif\"",
                                          .default         = ""),
    TAMANHO_LETRAS     = round(4.2 * tamanho_texto / 12, 1),
    TAMANHO_EXPLICACAO = round(10 * tamanho_texto / 12, 1)
  ))

  # Rodamos a receita, mostrando o código antes, se o aluno pediu.
  executar_receita(
    receita        = receita,
    objetos        = rlang::set_names(list(resultado), nome_resultado),
    pacotes        = c("dplyr", "ggplot2"),
    mostrar_codigo = mostrar_codigo
  )
}

# Os trechos da receita de grafico_interacao(). As médias, as hastes, os
# pontos e as letras de um mesmo nível de B ficam lado a lado, um pouco
# deslocados (position_dodge()), para não se sobreporem.
trechos_grafico_interacao <- list()

trechos_grafico_interacao$medias <- "
# As médias de cada combinação, com os limites da haste (<<NOME_HASTE>>).
medias <- <<RESULTADO>>$resumo |>
  mutate(
    haste_inf = <<HASTE_INF>>,
    haste_sup = <<HASTE_SUP>>
  )

# O deslocamento lateral de cada nível de <<FATOR_B>>.
lado_a_lado <- position_dodge(width = <<LARGURA>>)"

# As letras ficam todas na mesma altura, acima de tudo o que a figura
# desenha: com muitas observações, entre os pontos elas se escondiam.
trechos_grafico_interacao$altura_com_pontos <- "
# Todas as letras na mesma altura, acima do ponto ou da haste mais alta.
altura_letras <- max(<<RESULTADO>>$dados$<<RESPOSTA>>, medias$haste_sup, na.rm = TRUE)"

trechos_grafico_interacao$altura_sem_pontos <- "
# Todas as letras na mesma altura, acima da haste mais alta.
altura_letras <- max(medias$haste_sup, na.rm = TRUE)"

trechos_grafico_interacao$base <- "ggplot(medias, aes(x = <<FATOR_A>>, y = media, colour = <<FATOR_B>>, group = <<FATOR_B>>))"

trechos_grafico_interacao$pontos <- "  geom_point(
    data     = <<RESULTADO>>$dados,
    aes(y = <<RESPOSTA>>),
    position = position_jitterdodge(jitter.width = 0.08, jitter.height = 0,
                                    dodge.width = <<LARGURA>>, seed = 1),
    size     = 1.8,
    alpha    = 0.4
  )"

trechos_grafico_interacao$linhas <- "  geom_line(position = lado_a_lado, linewidth = 0.9)"

trechos_grafico_interacao$haste <- "  geom_errorbar(
    aes(ymin = haste_inf, ymax = haste_sup),
    position = lado_a_lado, width = 0.12, linewidth = 0.8
  )"

trechos_grafico_interacao$media <- "  geom_point(position = lado_a_lado, shape = 18, size = 4.4)"

trechos_grafico_interacao$letras <- "  geom_text(
    aes(y = altura_letras, label = letra),
    position = lado_a_lado, vjust = -0.6, show.legend = FALSE,
    size = <<TAMANHO_LETRAS>>, fontface = \"bold\"<<FAMILIA_TEXTO>>
  )"

trechos_grafico_interacao$escala_cor <- "  scale_colour_manual(values = cores)"

trechos_grafico_interacao$escala_y <- "  scale_y_continuous(expand = expansion(mult = c(0.05, 0.12)))"

trechos_grafico_interacao$tema <- "  theme_classic(base_size = <<TAMANHO>><<FAMILIA_TEMA>>) +
  theme(
    plot.title          = element_text(colour = \"#0F3B5F\"),
    plot.subtitle       = element_text(size = <<TAMANHO_EXPLICACAO>>, colour = \"grey30\"),
    plot.title.position = \"plot\",
    legend.position     = \"top\"
  )"


# As receitas para qualquer análise --------------------------------------------

# Os marcadores que as funções para qualquer análise passam às receitas do
# fatorial; vazio para as outras análises.
marcadores_fatorial <- function(resultado) {
  if (!inherits(resultado, "clara_fatores")) return(list())
  nomes <- resultado$nomes
  com_blocos <- identical(nomes$delineamento, "dbc")
  list(
    FATOR_A           = nomes$fator_a,
    FATOR_B           = nomes$fator_b,
    ROTULO_FATOR_A    = nomes$rotulo_fator_a,
    ROTULO_FATOR_B    = nomes$rotulo_fator_b,
    FALTANTE_FATORIAL = dplyr::case_when(com_blocos ~ "resposta, fator ou bloco",
                                         .default   = "resposta ou fator"),
    DESCONTO_CONTROLE = dplyr::case_when(com_blocos ~ ", descontada a variação entre os blocos,",
                                         .default   = ""),
    # Sem blocos, a tabela da ANOVA não tem linha do controle local.
    FONTES_CONTROLE   = ""
  )
}

# Tamanho de efeito: η² e ω² parciais de cada fator e da interação, a partir
# do F da tabela da ANOVA.
receitas_efeito$fatorial <- "
# Tamanho de efeito de cada fator e da interação, com intervalo de
# confiança. Sai do F da tabela da ANOVA (a mesma soma de quadrados Tipo
# II). Parcial: cada efeito é medido sobre o que sobra quando os outros
# saem da conta. alternative = \"two.sided\" dá um intervalo com os dois limites.
anova       <- <<RESULTADO>>$anova
gl_residuos <- anova |> filter(fonte == \"Resíduos\") |> pull(gl)
efeitos     <- anova |>
  filter(fonte %in% c(\"<<FATOR_A>>\", \"<<FATOR_B>>\", \"<<FATOR_A>>:<<FATOR_B>>\"))

eta   <- F_to_eta2(efeitos$f, efeitos$gl, gl_residuos,
                   ci = <<CONFIANCA>>, alternative = \"two.sided\")
omega <- F_to_omega2(efeitos$f, efeitos$gl, gl_residuos,
                     ci = <<CONFIANCA>>, alternative = \"two.sided\")

tibble(
  efeito = rep(c(\"<<ROTULO_FATOR_A>>\", \"<<ROTULO_FATOR_B>>\",
                 \"<<ROTULO_FATOR_A>> × <<ROTULO_FATOR_B>>\"), times = 2),
  medida = rep(c(\"η² parcial\", \"ω² parcial\"), each = 3),
  valor  = c(eta$Eta2_partial, omega$Omega2_partial),
  ic_inf = c(eta$CI_low, omega$CI_low),
  ic_sup = c(eta$CI_high, omega$CI_high)
) |>
  mutate(leitura = case_when(
    valor < 0.01 ~ \"muito pequeno\",
    valor < 0.06 ~ \"pequeno\",
    valor < 0.14 ~ \"médio\",
    .default     = \"grande\"
  ))"

# As frases do fatorial.
receitas_textos$fatorial <- "
# 1. Números com vírgula decimal, e o p como se escreve em texto científico.
com_virgula <- function(x, casas = 2) {
  formatC(x, format = \"f\", digits = casas, decimal.mark = \",\")
}
texto_p <- function(p) {
  case_when(p < 0.001 ~ \"*p* < 0,001\",
            .default  = paste(\"*p* =\", com_virgula(p, 3)))
}

# 2. As peças do resultado que as frases usam.
alfa         <- <<ALFA>>
amostra      <- <<RESULTADO>>$amostra
resumo       <- <<RESULTADO>>$resumo
anova        <- <<RESULTADO>>$anova
pares        <- <<RESULTADO>>$pares
pressupostos <- <<RESULTADO>>$pressupostos
interacao    <- <<RESULTADO>>$interacao_significativa
gl_residuos  <- anova |> filter(fonte == \"Resíduos\") |> pull(gl)

# O F de uma linha da tabela da ANOVA, como se escreve no texto.
linha_de <- function(termo) anova[anova$fonte == termo, ]
texto_f  <- function(termo) {
  linha <- linha_de(termo)
  paste0(\"*F*(\", linha$gl, \", \", gl_residuos, \") = \", com_virgula(linha$f), \"; \",
         texto_p(linha$p))
}
termo_a  <- \"<<FATOR_A>>\"
termo_b  <- \"<<FATOR_B>>\"
termo_ab <- \"<<FATOR_A>>:<<FATOR_B>>\"

# 3. A amostra: quantas parcelas entraram e quantas ficaram de fora.
excluidas <- case_when(
  amostra$excluidas == 0 ~ \"nenhuma foi excluída\",
  amostra$excluidas == 1 ~ \"1 foi excluída por não ter <<FALTANTE_FATORIAL>>\",
  .default = paste(amostra$excluidas,
                   \"foram excluídas por não terem <<FALTANTE_FATORIAL>>\")
)
combinacoes <- paste0(nrow(resumo), \" combinações de <<ROTULO_FATOR_A>> e <<ROTULO_FATOR_B>> (\",
                      n_distinct(resumo$<<FATOR_A>>), \" × \", n_distinct(resumo$<<FATOR_B>>), \")\")
texto_amostra <- case_when(
  amostra$excluidas == 0 ~
    paste0(\"O conjunto final de dados reuniu \", amostra$usadas, \" parcelas, \",
           \"distribuídas entre as \", combinacoes, \".\"),
  .default =
    paste0(\"De \", amostra$total, \" parcelas, \", excluidas, \"; o conjunto final \",
           \"reuniu \", amostra$usadas, \", distribuídas entre as \", combinacoes, \".\")
)

# 4. A ANOVA: primeiro a interação, que decide a leitura dos efeitos.
tabela_anova <- \"<<TABELA_ANOVA>>\"
citacao <- if_else(nzchar(tabela_anova), paste0(\" (\", tabela_anova, \")\"), \"\")
teve <- function(termo) if_else(linha_de(termo)$p < alfa, \"teve\", \"não teve\")
texto_teste <- case_when(
  interacao ~ paste0(
    \"A análise de variância\", citacao, \"<<DESCONTO_CONTROLE>> indicou interação \",
    \"significativa entre <<ROTULO_FATOR_A>> e <<ROTULO_FATOR_B>> (\", texto_f(termo_ab), \"): \",
    \"o efeito de <<ROTULO_FATOR_A>> sobre <<ROTULO_RESPOSTA>> dependeu do nível de \",
    \"<<ROTULO_FATOR_B>>. Por isso, cada fator foi comparado dentro de cada nível do \",
    \"outro (desdobramento).\"),
  .default = paste0(
    \"A análise de variância\", citacao, \"<<DESCONTO_CONTROLE>> não indicou interação \",
    \"entre <<ROTULO_FATOR_A>> e <<ROTULO_FATOR_B>> (\", texto_f(termo_ab), \"); por isso, \",
    \"cada fator foi avaliado pela média sobre os níveis do outro. <<ROTULO_FATOR_A>> \",
    teve(termo_a), \" efeito significativo sobre <<ROTULO_RESPOSTA>> (\", texto_f(termo_a),
    \"), e <<ROTULO_FATOR_B>> \", teve(termo_b), \" (\", texto_f(termo_b), \").\")
)

# 5. Tamanho de efeito (η² parcial), com a leitura de Cohen.
efeitos <- anova |> filter(fonte %in% c(termo_a, termo_b, termo_ab))
eta2    <- F_to_eta2(efeitos$f, efeitos$gl, gl_residuos)$Eta2_partial
classe  <- case_when(
  eta2 < 0.01 ~ \"muito pequeno\",
  eta2 < 0.06 ~ \"pequeno\",
  eta2 < 0.14 ~ \"médio\",
  .default    = \"grande\"
)
texto_efeito <- paste0(
  \"Pelos critérios de referência de Cohen, o tamanho de efeito (η² parcial) foi \",
  classe[1], \" para <<ROTULO_FATOR_A>> (\", com_virgula(eta2[1], 3), \"), \",
  classe[2], \" para <<ROTULO_FATOR_B>> (\", com_virgula(eta2[2], 3), \") e \",
  classe[3], \" para a interação (\", com_virgula(eta2[3], 3), \").\"
)

# 6. Tukey: quais pares diferiram, em cada conjunto de comparações.
diferiram_em <- function(tabela) {
  diferentes <- tabela |> filter(p_ajustado < alfa)
  case_when(
    nrow(diferentes) == 0 ~ \"nenhum par diferiu\",
    .default = paste0(\"diferiram \",
                      paste0(str_replace(diferentes$comparacao, \" - \", \" e \"),
                             \" (\", texto_p(diferentes$p_ajustado), \")\", collapse = \"; \"))
  )
}
# No desdobramento, um trecho para cada nível do outro fator.
dentro_de <- function(termo, rotulo, rotulo_outro) {
  conjuntos <- pares |> filter(fator == termo)
  trechos <- vapply(unique(conjuntos$dentro_de), function(nivel) {
    paste0(\"em \", str_remove(nivel, \"^.* = \"), \", \",
           diferiram_em(conjuntos |> filter(dentro_de == nivel)))
  }, character(1))
  paste0(\"Comparando \", rotulo, \" dentro de cada nível de \", rotulo_outro, \": \",
         paste(trechos, collapse = \"; \"), \".\")
}
# Sem interação, um trecho para cada fator.
do_fator <- function(termo, rotulo) {
  case_when(
    linha_de(termo)$p >= alfa ~
      paste0(\"Sem efeito de \", rotulo, \", as comparações entre os seus níveis servem só para descrição.\"),
    .default = paste0(\"Entre os níveis de \", rotulo, \", \",
                      diferiram_em(pares |> filter(fator == termo)), \".\")
  )
}
texto_comparacoes <- case_when(
  interacao ~ paste(
    \"As comparações foram feitas pelo teste de Tukey, com o erro do experimento.\",
    dentro_de(termo_a, \"<<ROTULO_FATOR_A>>\", \"<<ROTULO_FATOR_B>>\"),
    dentro_de(termo_b, \"<<ROTULO_FATOR_B>>\", \"<<ROTULO_FATOR_A>>\")),
  .default = paste(
    \"As comparações foram feitas pelo teste de Tukey, com as médias de cada fator.\",
    do_fator(termo_a, \"<<ROTULO_FATOR_A>>\"),
    do_fator(termo_b, \"<<ROTULO_FATOR_B>>\"))
)

# 6b. O destaque: a combinação com a maior (ou a menor) média.
destacar <- \"<<DESTACAR>>\"
linha_destaque <- if (destacar == \"menor\") resumo[which.min(resumo$media), ] else
  resumo[which.max(resumo$media), ]
texto_destaque <- paste0(
  \"A \", destacar, \" média de <<ROTULO_RESPOSTA>> foi a da combinação \",
  linha_destaque$<<FATOR_A>>, \" e \", linha_destaque$<<FATOR_B>>, \": \",
  com_virgula(linha_destaque$media, <<CASAS>>), \" ± \",
  com_virgula(linha_destaque$dp, <<CASAS>>), \" (média ± DP).\"
)

# 6c. A nota da tabela de médias e a legenda da figura principal. A haste
#     é a mesma de grafico_interacao(): \"ic\", \"ep\" ou \"dp\".
haste <- \"<<HASTE>>\"
texto_haste <- case_when(
  haste == \"ic\" ~ \"os intervalos de confiança de <<NIVEL>>% das médias\",
  haste == \"ep\" ~ \"os erros padrão das médias\",
  .default      = \"os desvios padrão de cada combinação\"
)
texto_nota_tabela <- case_when(
  interacao ~ paste0(
    \"Médias ± desvio padrão (DP). Médias seguidas pela mesma letra minúscula, \",
    \"na coluna (<<ROTULO_FATOR_A>> dentro de cada nível de <<ROTULO_FATOR_B>>), ou \",
    \"maiúscula, na linha (<<ROTULO_FATOR_B>> dentro de cada nível de \",
    \"<<ROTULO_FATOR_A>>), não diferem entre si pelo teste de Tukey ao nível de \",
    com_virgula(100 * alfa, 0), \"% de significância (α = \", com_virgula(alfa), \").\"),
  .default = paste0(
    \"Médias de cada fator, estimadas pelo modelo sobre os níveis do outro \",
    \"fator. Dentro de cada fator, médias seguidas pela mesma letra não diferem \",
    \"entre si pelo teste de Tukey ao nível de \", com_virgula(100 * alfa, 0),
    \"% de significância (α = \", com_virgula(alfa), \"). IC: intervalo de \",
    \"confiança de <<NIVEL>>% da média.\")
)
texto_legenda_figura <- paste0(
  \"Médias de <<ROTULO_RESPOSTA>> em cada combinação de <<ROTULO_FATOR_A>> e \",
  \"<<ROTULO_FATOR_B>>. Os losangos representam as médias e os pontos, as \",
  \"observações; as barras de erro indicam \", texto_haste, \". Linhas \",
  \"paralelas indicariam ausência de interação. \",
  case_when(
    interacao ~ paste0(\"Letras minúsculas comparam <<ROTULO_FATOR_A>> dentro de cada \",
                       \"nível de <<ROTULO_FATOR_B>>; maiúsculas, <<ROTULO_FATOR_B>> dentro \",
                       \"de cada nível de <<ROTULO_FATOR_A>> (Tukey, α = \", com_virgula(alfa), \").\"),
    .default = \"As comparações de cada fator estão na tabela de médias.\"
  )
)

# 6d. A nota da tabela da ANOVA: o coeficiente de variação do experimento.
texto_nota_anova <- str_glue(
  \"CV: coeficiente de variação do experimento \",
  \"({com_virgula(<<RESULTADO>>$cv, 1)}%).\"
)

# 7. Pressupostos: o que cada teste mostrou, sem transformar p alto em prova.
frases <- pressupostos |>
  mutate(
    avaliacao = case_when(p >= alfa ~ \"sem evidência contra o pressuposto\",
                          .default  = \"o teste rejeitou o pressuposto\"),
    frase = str_glue(\"{pressuposto}, pelo {teste} (estatística = \",
                     \"{com_virgula(estatistica, 3)}; {texto_p(p)}): {avaliacao}.\")
  )
texto_pressupostos <- paste(
  paste(frases$frase, collapse = \" \"),
  \"Esses testes não comprovam os pressupostos; os gráficos dos resíduos e o delineamento completam a avaliação.\"
)

# 8. Alerta: o que pede cuidado antes de concluir.
p_levene  <- pressupostos$p[pressupostos$teste == \"Levene\"]
p_shapiro <- pressupostos$p[pressupostos$teste == \"Shapiro-Wilk\"]
texto_alerta <- case_when(
  any(p_levene < alfa) ~
    paste0(\"As variâncias diferiram entre as combinações dos dois fatores. Antes de \",
           \"concluir, confira o gráfico dos resíduos e avalie uma transformação da \",
           \"resposta (logaritmo ou raiz quadrada).\"),
  any(p_shapiro < alfa) ~
    paste0(\"Os resíduos se afastaram da normalidade. Avalie o tamanho do desvio \",
           \"no gráfico Q-Q e, se for preciso, uma transformação da resposta.\"),
  .default =
    \"Os testes formais não detectaram os desvios examinados, mas os gráficos e o delineamento continuam necessários.\"
)

# 9. Síntese: o resultado principal numa frase só.
texto_sintese <- case_when(
  interacao ~ paste0(
    \"Na amostra de \", amostra$usadas, \" parcelas em \", nrow(resumo), \" combinações, \",
    \"o efeito de <<ROTULO_FATOR_A>> sobre <<ROTULO_RESPOSTA>> dependeu do nível de \",
    \"<<ROTULO_FATOR_B>> (interação: \", texto_f(termo_ab), \"). A interpretação deve \",
    \"considerar os pressupostos e o delineamento.\"),
  .default = paste0(
    \"Na amostra de \", amostra$usadas, \" parcelas em \", nrow(resumo), \" combinações, \",
    \"sem interação entre os fatores (\", texto_f(termo_ab), \"), <<ROTULO_FATOR_A>> \",
    teve(termo_a), \" efeito sobre <<ROTULO_RESPOSTA>> e <<ROTULO_FATOR_B>> \", teve(termo_b),
    \". A interpretação deve considerar os pressupostos e o delineamento.\")
)

# 10. Todas as frases, numa lista com partes nomeadas.
list(
  amostra        = texto_amostra,
  teste          = texto_teste,
  efeito         = texto_efeito,
  comparacoes    = texto_comparacoes,
  destaque       = texto_destaque,
  pressupostos   = texto_pressupostos,
  alerta         = texto_alerta,
  poder          = \"\",
  sintese        = texto_sintese,
  nota_tabela    = texto_nota_tabela,
  nota_anova     = texto_nota_anova,
  legenda_figura = texto_legenda_figura
) |>
  lapply(as.character)"

# Os resíduos vêm do modelo, como no DBC: as cores seguem o fator A.
receitas_residuos$fatorial <- receitas_residuos$anova_blocos
receitas_qq$fatorial       <- receitas_qq$anova

# A tabela da ANOVA: o bloco (se houver), os dois fatores e a interação.
receitas_tabela_teste$fatorial <- "<<NUMEROS>>

# 2. A tabela da ANOVA, com os nomes em português.
tabela <- <<RESULTADO>>$anova |>
  transmute(Fonte = c(<<FONTES_CONTROLE>> \"<<ROTULO_FATOR_A>>\", \"<<ROTULO_FATOR_B>>\",
                      \"<<ROTULO_FATOR_A>> × <<ROTULO_FATOR_B>>\", \"Resíduo\"),
            GL    = com_virgula(gl, 0),
            SQ    = com_virgula(sq),
            QM    = com_virgula(qm),
            F     = com_virgula(f),
            p     = texto_p(p))

# 3. A tabela no tema escolhido.
tabela |>
  <<TEMA>> <<NOTA>>"

# A tabela das médias: com interação, de dupla entrada (os níveis de A nas
# linhas e os de B nas colunas); sem ela, as médias de cada fator.
receitas_tabela_resumo$fatorial <- "<<NUMEROS>>

# 2. A tabela das médias. A interação decide o formato.
if (<<RESULTADO>>$interacao_significativa) {
  # Com interação: dupla entrada, <<ROTULO_FATOR_A>> nas linhas e
  # <<ROTULO_FATOR_B>> nas colunas. Em cada célula, média ± DP e as letras
  # do desdobramento (minúscula na coluna, maiúscula na linha).
  tabela <- <<RESULTADO>>$resumo |>
    transmute(<<FATOR_A>>, <<FATOR_B>>,
              celula = paste(com_virgula(media, <<CASAS>>), \"±\",
                             com_virgula(dp, <<CASAS>>), letra)) |>
    pivot_wider(names_from   = <<FATOR_B>>,
                values_from  = celula,
                names_prefix = \"<<ROTULO_FATOR_B>> \") |>
    rename(`<<ROTULO_FATOR_A>>` = <<FATOR_A>>)
} else {
  # Sem interação: uma linha por nível de cada fator, com a média do
  # modelo (sobre os níveis do outro fator), o IC e a letra.
  tabela <- <<RESULTADO>>$principais |>
    transmute(Fator = case_when(fator == \"<<FATOR_A>>\" ~ \"<<ROTULO_FATOR_A>>\",
                                .default = \"<<ROTULO_FATOR_B>>\"),
              Nível = nivel,
              Média = paste(com_virgula(media, <<CASAS>>), letra),
              `<<ROTULO_IC>>` = paste(com_virgula(ic_inf, <<CASAS>>), \"a\",
                                      com_virgula(ic_sup, <<CASAS>>)))
}

# 3. A tabela no tema escolhido.
tabela |>
  <<TEMA>> <<NOTA>>"
