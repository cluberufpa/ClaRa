# =============================================================================
#  ClaRa: comparar médias de medidas repetidas
# =============================================================================
#
#  comparar_medidas_repetidas(): o mesmo peixe, tanque ou avaliador foi
#  medido em todas as condições (ou em todas as ocasiões), e a pergunta é se a
#  média muda de uma para outra. É a ANOVA de medidas repetidas.
#
#  A conta do F é a do DBC, com o indivíduo no lugar do bloco; a pergunta e os
#  cuidados são outros. No DBC, as parcelas de um bloco são unidades
#  diferentes, e o sorteio diz qual recebe cada tratamento: as correlações
#  entre elas são parecidas. Aqui, as medidas saem do mesmo indivíduo, e as
#  vizinhas no tempo costumam se parecer mais. Por isso entram três coisas
#  que o DBC não tem: a esfericidade (Mauchly), a correção de
#  Greenhouse-Geisser e um pós-teste em que cada par usa as suas próprias
#  diferenças.
#
#  Aqui ficam a conferência do indivíduo, que o Friedman também usa
#  (clara_medianas_friedman.R), a receita da análise, as receitas das funções
#  para qualquer análise e o relatório no console.
# =============================================================================


# O indivíduo ------------------------------------------------------------------

# Confere a coluna do indivíduo, para as medidas repetidas e para o Friedman.
# Cada indivíduo entra uma vez em cada condição; quem não tem todas as medidas
# sai inteiro, na receita, e aqui se confere se sobra gente bastante.
conferir_individuo <- function(dados, coluna_resposta, coluna_grupos, coluna_individuo,
                               funcao, outros) {
  if (length(outros) > 0) {
    stop("Com individuo =, não se usa ", paste(outros, collapse = ", "), ": ",
         if (length(outros) == 1) "esse argumento é" else "esses argumentos são",
         " de outra análise. ", funcao, "() compara aqui as medidas do mesmo indivíduo.",
         call. = FALSE)
  }
  if (!is.element(coluna_individuo, names(dados))) {
    stop("Coluna não encontrada nos dados: ", coluna_individuo, call. = FALSE)
  }

  validas <- dados[!is.na(dados[[coluna_resposta]]) & !is.na(dados[[coluna_grupos]]) &
                     !is.na(dados[[coluna_individuo]]), , drop = FALSE]
  vezes     <- table(as.character(validas[[coluna_individuo]]),
                     as.character(validas[[coluna_grupos]]))
  condicoes <- ncol(vezes)
  completos <- if (length(vezes)) sum(rowSums(vezes > 0) == condicoes) else 0L
  repetidos <- rownames(vezes)[rowSums(vezes > 1) > 0]

  problema <- dplyr::case_when(
    make.names(coluna_individuo) != coluna_individuo ~
      "Use nomes de coluna sem espaços nem símbolos, como id_peixe. Renomeie com rename().",
    is.element(coluna_individuo, c(coluna_resposta, coluna_grupos)) ~
      "O indivíduo precisa de uma coluna própria, diferente da resposta e dos grupos.",
    condicoes == 2 ~
      paste0("Com duas medidas de cada indivíduo, use ",
             if (funcao == "comparar_medidas_repetidas") "comparar_medias(), com antes = e depois =, e" else
               "antes = e depois =, com", " uma coluna para cada medida: é o ", if (funcao == "comparar_medidas_repetidas") "teste t pareado" else
               "Wilcoxon pareado", ". Esta análise é para três ou mais medidas."),
    length(repetidos) > 0 ~
      paste0("Há mais de uma medida do mesmo indivíduo na mesma condição (indivíduo ",
             toString(utils::head(repetidos, 3)), if (length(repetidos) > 3) "...",
             "). Resuma antes, com group_by() e summarise(), para ficar um valor por ",
             "indivíduo e condição. Se são indivíduos diferentes com o mesmo código, ",
             "corrija o código."),
    completos < 3 ~
      paste0("São precisos pelo menos 3 indivíduos com todas as ", condicoes,
             " medidas, e há ", completos, ". Quem não tem alguma delas sai da análise. ",
             "Confira se a coluna do indivíduo repete o mesmo código em todas as condições ",
             "e se alguma condição foi medida em poucos indivíduos."),
    .default = "nenhum"
  )
  if (problema != "nenhum") stop(problema, call. = FALSE)
}

# Duas condições que diferem pelo mesmo valor em todos os indivíduos não têm
# erro para o teste t pareado: avisamos, no lugar do erro em inglês do R.
conferir_diferencas_repetidas <- function(dados, coluna_resposta, coluna_grupos, coluna_individuo) {
  validas <- dados[!is.na(dados[[coluna_resposta]]) & !is.na(dados[[coluna_grupos]]) &
                     !is.na(dados[[coluna_individuo]]), , drop = FALSE]
  medidas <- tapply(validas[[coluna_resposta]],
                    list(as.character(validas[[coluna_individuo]]),
                         as.character(validas[[coluna_grupos]])), mean)
  medidas <- medidas[stats::complete.cases(medidas), , drop = FALSE]
  for (par in utils::combn(colnames(medidas), 2, simplify = FALSE)) {
    diferenca <- medidas[, par[1]] - medidas[, par[2]]
    if (stats::sd(diferenca) <= 1e-10 * max(1, abs(medidas))) {
      stop("As medidas em ", par[1], " e em ", par[2], " diferem pelo mesmo valor em todos ",
           "os indivíduos: sem variação nas diferenças, não há como testá-las. Confira se ",
           "uma coluna não foi copiada da outra.", call. = FALSE)
    }
  }
}

# O começo das duas receitas: quem tem todas as medidas entra; quem não tem,
# sai inteiro.
trecho_individuos <- "
# 1. As medidas da análise: só as linhas com resposta, condição e indivíduo.
#    O droplevels() tira da lista as condições que ficaram sem dados.
dados_validos <- <<DADOS>> |>
  filter(!is.na(<<RESPOSTA>>), !is.na(<<GRUPOS>>), !is.na(<<INDIVIDUO>>)) |>
  mutate(<<GRUPOS>> = factor(<<GRUPOS>>)) |>
  droplevels()

# Cada indivíduo é comparado com ele mesmo; por isso, quem não tem todas as
# medidas sai inteiro. A tabela diz quem saiu e quantas medidas tinha.
incompletos <- <<DADOS>> |>
  filter(!is.na(<<INDIVIDUO>>)) |>
  group_by(<<INDIVIDUO>>) |>
  summarise(medidas = sum(!is.na(<<RESPOSTA>>) & !is.na(<<GRUPOS>>))) |>
  filter(medidas < nlevels(dados_validos$<<GRUPOS>>))

dados_analise <- dados_validos |>
  anti_join(incompletos, by = \"<<INDIVIDUO>>\") |>
  mutate(<<INDIVIDUO>> = factor(<<INDIVIDUO>>)) |>
  droplevels()

# Quantas linhas e quantos indivíduos havia, e quantos entraram.
amostra <- tibble(
  total                = nrow(<<DADOS>>),
  usadas               = nrow(dados_analise),
  excluidas            = total - usadas,
  individuos           = nlevels(dados_analise$<<INDIVIDUO>>),
  individuos_excluidos = nrow(incompletos)
)
"


# A análise --------------------------------------------------------------------

# comparar_medidas_repetidas() -------------------------------------------------
#' A média muda de uma condição para outra, no mesmo indivíduo?
#'
#' É a ANOVA de medidas repetidas: o mesmo peixe, tanque ou avaliador foi medido em três ou mais condições ou ocasiões. Com duas, use o teste t pareado: [comparar_medias()], com `antes` e `depois`.
#'
#' A conta do F é a do delineamento em blocos, com o indivíduo no lugar do bloco. Mas as medidas saem da mesma unidade, e isso pede três cuidados a mais:
#'
#' - a **esfericidade** é testada (Mauchly);
#' - quando ela falha, os graus de liberdade são corrigidos por Greenhouse-Geisser (`esfericidade = FALSE`, o padrão);
#' - os pares são comparados pelo teste t pareado, com ajuste de Bonferroni, em que cada par usa as suas próprias diferenças.
#'
#' Quem não tem todas as medidas sai da análise, e `resultado$incompletos` diz quem foi. Se a normalidade não convém, o teste de Friedman faz a mesma pergunta: `comparar_medianas(individuo = )`.
#'
#' @param dados a tabela, com uma linha por medida
#' @param resposta a coluna numérica medida (velocidade, peso...)
#' @param grupos a coluna que diz a condição ou a ocasião de cada medida
#' @param individuo a coluna que diz quem é o indivíduo (peixe, tanque, avaliador)
#' @param rotulo_resposta como chamar a resposta nos gráficos e nos textos (ex.: "Velocidade (mm/s)"); sem ele, vai o nome da coluna
#' @param rotulo_grupos como chamar as condições nos gráficos e nos textos (ex.: "Ruído visual"); sem ele, vai o nome da coluna
#' @param confianca nível de confiança dos intervalos (padrão 0.95); a significância dos testes é 1 - confianca
#' @param esfericidade FALSE (o padrão) corrige os graus de liberdade por Greenhouse-Geisser, e o p vale com ou sem esfericidade; TRUE supõe esfericidade e não corrige
#' @param mostrar_codigo TRUE imprime o código R antes do resultado
#'
#' @return Devolve uma lista. Cada parte se abre com $:
#'
#' - `resultado$resumo`: n, média, DP, EP, IC e letra de cada condição
#' - `resultado$anova`: a tabela da ANOVA, com a linha dos indivíduos
#' - `resultado$teste`: o F que vale para a conclusão, com os graus de liberdade, o épsilon de Greenhouse-Geisser e o p com e sem a correção
#' - `resultado$pares`: o teste t pareado de cada par, com p e IC ajustados por Bonferroni
#' - `resultado$incompletos`: quem saiu por não ter todas as medidas
#' - `resultado$pressupostos`, `resultado$amostra` e `resultado$dados`: os testes dos pressupostos, a contagem das medidas e as usadas na análise
#'
#' @examples
#' # Medidas repetidas: a velocidade do mesmo peixe em quatro ruídos visuais.
#' esgana_gata_ruido |>
#'   comparar_medidas_repetidas(resposta        = velocidade_mm_s,
#'                              grupos          = ruido_visual,
#'                              individuo       = id_peixe,
#'                              rotulo_resposta = "Velocidade (mm/s)",
#'                              rotulo_grupos   = "Ruído visual")
#'
#' @concept Comparar médias
#' @export
comparar_medidas_repetidas <- function(dados,
                                       resposta        = NULL,
                                       grupos          = NULL,
                                       individuo       = NULL,
                                       rotulo_resposta = NULL,
                                       rotulo_grupos   = NULL,
                                       confianca       = 0.95,
                                       esfericidade    = FALSE,
                                       mostrar_codigo  = FALSE) {

  # Guardamos o nome da tabela e os das colunas, como o aluno os escreveu.
  nome_dados       <- nome_do_objeto(substitute(dados), padrao = "dados")
  coluna_resposta  <- coluna_opcional(rlang::enquo(resposta))
  coluna_grupos    <- coluna_opcional(rlang::enquo(grupos))
  coluna_individuo <- coluna_opcional(rlang::enquo(individuo))
  if (is.null(coluna_resposta) || is.null(coluna_grupos) || is.null(coluna_individuo)) {
    stop("comparar_medidas_repetidas() precisa de três colunas: resposta =, grupos = (as ",
         "condições) e individuo =. Com indivíduos diferentes em cada grupo, use ",
         "comparar_medias().", call. = FALSE)
  }

  # Antes de calcular, conferimos se as colunas existem e servem para comparar.
  conferir_colunas(dados, coluna_resposta, coluna_grupos)
  conferir_rotulo(rotulo_resposta, "rotulo_resposta")
  conferir_rotulo(rotulo_grupos, "rotulo_grupos")
  conferir_individuo(dados, coluna_resposta, coluna_grupos, coluna_individuo,
                     "comparar_medidas_repetidas", character())
  conferir_diferencas_repetidas(dados, coluna_resposta, coluna_grupos, coluna_individuo)
  conferir_sim_ou_nao(esfericidade, "esfericidade")

  # Trocamos os marcadores da receita pelos nomes desta análise. Os trechos
  # da correção vêm primeiro, porque também podem ter marcadores.
  receita <- preencher_receita(receitas_medias$medidas_repetidas, c(
    variantes_esfericidade[[if (esfericidade) "suposta" else "corrigida"]],
    list(
      DADOS     = nome_dados,
      RESPOSTA  = coluna_resposta,
      GRUPOS    = coluna_grupos,
      INDIVIDUO = coluna_individuo,
      CONFIANCA = confianca,
      ALFA      = 1 - confianca,
      QUANTIL   = 1 - (1 - confianca) / 2
    )
  ))

  # Rodamos a receita, mostrando o código antes, se o aluno pediu.
  resultado <- executar_receita(
    receita        = receita,
    objetos        = rlang::set_names(list(dados), nome_dados),
    pacotes        = pacotes_medias$medidas_repetidas,
    mostrar_codigo = mostrar_codigo
  )

  # Anotamos no resultado o que foi analisado; as outras funções vão precisar.
  resultado$nomes <- list(
    dados           = nome_dados,
    resposta        = coluna_resposta,
    grupos          = coluna_grupos,
    individuo       = coluna_individuo,
    rotulo_resposta = ou_entao(rotulo_resposta, coluna_resposta),
    rotulo_grupos   = ou_entao(rotulo_grupos, coluna_grupos),
    confianca       = confianca,
    analise         = "medidas_repetidas",
    alternativa     = "bilateral",
    esfericidade    = esfericidade
  )

  structure(resultado, class = "clara_medias")
}

# O que muda na receita conforme esfericidade =: os graus de liberdade do F e
# a leitura do Mauchly.
variantes_esfericidade <- list(
  corrigida = list(
    TITULO_CORRECAO = paste(
      "esfericidade = FALSE: os graus de liberdade são multiplicados pelo",
      "épsilon. O F não muda; o p sobe um pouco, e vale com ou sem esfericidade.",
      sep = "\n#    "),
    FATOR_CORRECAO  = "epsilon",
    LEITURA_MAUCHLY = "pressuposto rejeitado: a correção de Greenhouse-Geisser já está no p"
  ),
  suposta = list(
    TITULO_CORRECAO = paste(
      "esfericidade = TRUE: os graus de liberdade ficam como estão. Só vale",
      "se a esfericidade for aceitável; senão, o p sai menor do que devia.",
      sep = "\n#    "),
    FATOR_CORRECAO  = "1",
    LEITURA_MAUCHLY = "pressuposto rejeitado: use esfericidade = FALSE"
  )
)


# A receita da análise ---------------------------------------------------------

receitas_medias$medidas_repetidas <- paste0(trecho_individuos, "
# 2. Resumo de cada condição: tamanho, centro e dispersão da resposta.
resumo <- dados_analise |>
  group_by(<<GRUPOS>>) |>
  summarise(
    n      = n(),
    media  = mean(<<RESPOSTA>>),
    dp     = sd(<<RESPOSTA>>),
    ep     = dp / sqrt(n),
    ic_inf = media - qt(<<QUANTIL>>, df = n - 1) * ep,
    ic_sup = media + qt(<<QUANTIL>>, df = n - 1) * ep
  )

# 3. ANOVA de medidas repetidas: o indivíduo entra no modelo e tira do resíduo
#    a diferença de um indivíduo para outro. A linha dele fica sem F: que os
#    indivíduos diferem já se espera, e essa não é a pergunta.
modelo <- aov(<<RESPOSTA>> ~ <<INDIVIDUO>> + <<GRUPOS>>, data = dados_analise)

anova <- modelo |>
  tidy() |>
  transmute(
    fonte = if_else(term == \"Residuals\", \"Resíduos\", term),
    gl    = df,
    sq    = sumsq,
    qm    = meansq,
    f     = if_else(term == \"<<GRUPOS>>\", statistic, NA),
    p     = if_else(term == \"<<GRUPOS>>\", p.value, NA)
  )

# 4. Esfericidade: as diferenças entre duas condições variam o mesmo tanto,
#    seja qual for o par? As medidas vão para o formato largo, uma linha por
#    indivíduo e uma coluna por condição.
medidas <- dados_analise |>
  select(<<INDIVIDUO>>, <<GRUPOS>>, <<RESPOSTA>>) |>
  pivot_wider(names_from = <<GRUPOS>>, values_from = <<RESPOSTA>>) |>
  select(-<<INDIVIDUO>>) |>
  as.matrix()
k <- ncol(medidas)

#    Mauchly testa a esfericidade; precisa de pelo menos tantos indivíduos
#    quantas são as condições.
mauchly <- if (nrow(medidas) >= k) {
  mauchly.test(lm(medidas ~ 1), X = ~ 1) |> tidy()
} else {
  tibble(statistic = NA_real_, p.value = NA_real_)
}

#    O épsilon de Greenhouse-Geisser mede o tamanho do desvio: 1 é a
#    esfericidade perfeita, e o menor valor possível é 1 / (k - 1). Vem das
#    covariâncias entre as condições, centradas nas linhas e nas colunas.
covariancias <- cov(medidas)
centradas    <- covariancias + mean(covariancias) -
  outer(rowMeans(covariancias), rowMeans(covariancias), \"+\")
epsilon      <- sum(diag(centradas))^2 / ((k - 1) * sum(centradas^2))

# 5. O teste F que vale para a conclusão.
#    <<TITULO_CORRECAO>>
correcao <- <<FATOR_CORRECAO>>

teste <- anova |>
  filter(fonte == \"<<GRUPOS>>\") |>
  transmute(
    f,
    gl_residuos    = correcao * gl * (nrow(medidas) - 1),
    gl             = correcao * gl,
    epsilon        = epsilon,
    p_sem_correcao = p,
    p              = pf(f, gl, gl_residuos, lower.tail = FALSE)
  ) |>
  relocate(gl, .after = f)

# 6. Pressupostos: normalidade dos resíduos e esfericidade.
normalidade <- shapiro.test(residuals(modelo)) |> tidy()

pressupostos <- tibble(
  pressuposto = c(\"Normalidade dos resíduos\", \"Esfericidade\"),
  teste       = c(\"Shapiro-Wilk\", \"Mauchly\"),
  estatistica = c(normalidade$statistic, mauchly$statistic),
  p           = c(normalidade$p.value, mauchly$p.value)
) |>
  mutate(leitura = case_when(
    is.na(p)            ~ \"sem como testar: há menos indivíduos que condições\",
    p >= <<ALFA>>           ~ \"sem evidência contra o pressuposto\",
    teste == \"Mauchly\"  ~ \"<<LEITURA_MAUCHLY>>\",
    .default            = \"pressuposto rejeitado: interpretar com cautela\"
  ))

# 7. Os pares: um teste t pareado para cada um, com o p e o intervalo
#    ajustados por Bonferroni. Cada par usa só as suas próprias diferenças, e
#    por isso o teste não depende da esfericidade, como o Tukey dependeria.
#    Em \"B-A\", a diferença é B menos A.
combinacoes <- combn(levels(dados_analise$<<GRUPOS>>), 2, simplify = FALSE)

pares <- combinacoes |>
  lapply(function(par) {
    t.test(medidas[, par[2]], medidas[, par[1]],
           paired     = TRUE,
           conf.level = 1 - <<ALFA>> / length(combinacoes)) |>
      tidy() |>
      mutate(comparacao = paste(par[2], \"-\", par[1]))
  }) |>
  bind_rows() |>
  transmute(
    comparacao,
    diferenca  = estimate,
    ic_inf     = conf.low,
    ic_sup     = conf.high,
    t          = statistic,
    gl         = parameter,
    p_ajustado = p.adjust(p.value, method = \"bonferroni\")
  )

# 8. Letras: condições com a mesma letra não diferiram. A maior média leva \"a\".
niveis   <- levels(dados_analise$<<GRUPOS>>)
matriz_p <- matrix(1, length(niveis), length(niveis), dimnames = list(niveis, niveis))
matriz_p[lower.tri(matriz_p)] <- pares$p_ajustado
matriz_p[upper.tri(matriz_p)] <- t(matriz_p)[upper.tri(matriz_p)]
ordem    <- resumo |> arrange(desc(media)) |> pull(<<GRUPOS>>) |> as.character()
letras   <- multcompLetters(matriz_p[ordem, ordem], threshold = <<ALFA>>)$Letters

resumo <- resumo |>
  mutate(letra = letras[as.character(<<GRUPOS>>)])

# 9. Tudo junto, numa lista com partes nomeadas.
list(
  resumo       = resumo,
  anova        = anova,
  teste        = teste,
  pressupostos = pressupostos,
  pares        = pares,
  modelo       = modelo,
  amostra      = amostra,
  incompletos  = incompletos,
  dados        = dados_analise
)")

pacotes_medias$medidas_repetidas <- c("dplyr", "tidyr", "broom", "multcompView")


# As receitas para qualquer análise --------------------------------------------

# Os marcadores próprios das medidas repetidas e do Friedman (ver
# marcadores_da_analise()).
marcadores_individuo <- function(resultado) {
  if (is.null(resultado$nomes$individuo)) return(list())
  list(
    INDIVIDUO = resultado$nomes$individuo,
    CORRIGIDO = isFALSE(resultado$nomes$esfericidade)
  )
}

# A coluna do p corrigido na tabela da ANOVA, só quando há correção.
coluna_p_corrigido <- function(resultado) {
  if (!isFALSE(resultado$nomes$esfericidade)) return(")")
  ",\n            `p (G-G)` = texto_p(if_else(is.na(f), NA, <<RESULTADO>>$teste$p)))"
}

# As linhas de cada indivíduo nas figuras das médias e das medianas, e os
# pontos sem espalhar, para as linhas passarem por eles.
trecho_linhas_individuos <- "  geom_line(
    data   = pontos,
    aes(y = <<RESPOSTA>>, group = <<INDIVIDUO>>),
    colour = \"grey60\", linewidth = 0.4, alpha = 0.35
  )"

sem_espalhar <- function(camada) {
  trocar_trechos(camada, c(
    "    position = position_jitter(width = 0.08, height = 0, seed = 1),\n" = ""))
}

# Tamanho de efeito: η² parcial e η² generalizado.
receitas_efeito$medidas_repetidas <- paste0(trecho_limites_do_f, "
# Tamanho de efeito das medidas repetidas, com intervalo de confiança.
# Parcial: a diferença de um indivíduo para outro sai da conta; é o que as
# revistas costumam pedir, e sai alto quando os indivíduos diferem muito.
# Generalizado: essa diferença fica, e o valor se compara com o de estudos
# que mediram indivíduos diferentes em cada condição.
parcial <- eta_squared(<<RESULTADO>>$modelo,
                       partial     = TRUE, ci = NULL) |>
  filter(Parameter == \"<<GRUPOS>>\")
geral   <- eta_squared(<<RESULTADO>>$modelo,
                       partial     = FALSE, ci = NULL) |>
  filter(Parameter == \"<<GRUPOS>>\")

tibble(
  medida = c(\"η² parcial\", \"η² generalizado\"),
  valor  = c(parcial$Eta2_partial, geral$Eta2),
  # Os graus de liberdade sem correção: condições e resíduo dentro do indivíduo.
  limites_do_f(valor,
               gl      = nlevels(<<RESULTADO>>$dados$<<GRUPOS>>) - 1,
               gl_erro = df.residual(<<RESULTADO>>$modelo))
) |>
  mutate(leitura = case_when(
    valor < 0.01 ~ \"muito pequeno\",
    valor < 0.06 ~ \"pequeno\",
    valor < 0.14 ~ \"médio\",
    .default     = \"grande\"
  ))")

# Troca uma seção inteira de uma receita, do título dela até o da seguinte.
trocar_secao <- function(receita, de, ate, nova) {
  inicio <- regexpr(de, receita, fixed = TRUE)
  fim    <- regexpr(ate, receita, fixed = TRUE)
  if (inicio < 0 || fim < inicio) {
    stop("trocar_secao(): seção não encontrada na receita de origem: ", de, call. = FALSE)
  }
  paste0(substr(receita, 1, inicio - 1), trimws(nova), "\n\n",
         substring(receita, fim))
}

# Quem entrou e quem saiu, para as frases das medidas repetidas e do Friedman.
trecho_texto_individuos <- "
# 3. A amostra: quantos indivíduos entraram, e quem saiu por não ter todas as
#    medidas.
condicoes <- nrow(resumo)
quem_saiu <- <<RESULTADO>>$incompletos$<<INDIVIDUO>> |> as.character()
nomes_fora <- case_when(
  length(quem_saiu) > 5 ~ \"\",
  .default = paste0(\" (\", paste(quem_saiu, collapse = \", \"), \")\")
)
texto_amostra <- case_when(
  amostra$individuos_excluidos == 0 ~
    paste0(\"O conjunto final de dados reuniu \", amostra$individuos, \" indivíduos, cada um \",
           \"medido nas \", condicoes, \" condições de <<ROTULO_GRUPOS>>.\"),
  .default =
    paste0(\"De \", amostra$individuos + amostra$individuos_excluidos, \" indivíduos, \",
           amostra$individuos_excluidos, nomes_fora,
           if_else(amostra$individuos_excluidos == 1, \" saiu da análise por não ter\",
                   \" saíram da análise por não terem\"),
           \" todas as medidas; ficaram \", amostra$individuos, \", cada um medido nas \",
           condicoes, \" condições de <<ROTULO_GRUPOS>>.\")
)"

# As frases: as da ANOVA de um fator, com o indivíduo no lugar da observação
# solta, a correção da esfericidade, os dois η² e o pós-teste próprio.
receitas_textos$medidas_repetidas <- local({
  receita <- receitas_textos$anova

  receita <- trocar_trechos(receita, c(
    "linha_f      <- <<RESULTADO>>$anova[1, ]"     = "linha_f      <- <<RESULTADO>>$teste",
    "gl_residuos  <- <<RESULTADO>>$anova$gl[2]"    = "corrigido    <- <<CORRIGIDO>>",
    "A análise de variância {efeito_global}" =
      "A análise de variância de medidas repetidas {efeito_global}",
    "  \"{citacao}.\"\n)" = "  \"{citacao}.{texto_correcao}\"\n)"
  ))

  receita <- trocar_secao(receita, "# 3. A amostra", "# 4. A ANOVA", paste0(trecho_texto_individuos, "

# 3b. Os graus de liberdade: com a correção de Greenhouse-Geisser, têm casas
#     decimais e se separam por ponto e vírgula.
graus <- if_else(corrigido,
                 paste(com_virgula(linha_f$gl), com_virgula(linha_f$gl_residuos), sep = \"; \"),
                 paste(linha_f$gl, linha_f$gl_residuos, sep = \", \"))
texto_correcao <- if_else(
  corrigido,
  paste0(\" Os graus de liberdade levam a correção de Greenhouse-Geisser (ε = \",
         com_virgula(linha_f$epsilon, 3), \").\"),
  \"\"
)"))

  receita <- trocar_secao(receita, "# 5. Tamanho de efeito", "# 6. Tukey", "
# 5. Tamanho de efeito. A leitura usa o η² generalizado, que se compara com o
#    de estudos com indivíduos diferentes em cada condição.
parcial <- eta_squared(<<RESULTADO>>$modelo, partial = TRUE) |>
  filter(Parameter == \"<<GRUPOS>>\") |>
  pull(Eta2_partial)
geral   <- eta_squared(<<RESULTADO>>$modelo, partial = FALSE) |>
  filter(Parameter == \"<<GRUPOS>>\") |>
  pull(Eta2)
classe <- case_when(
  geral < 0.01 ~ \"muito pequeno\",
  geral < 0.06 ~ \"pequeno\",
  geral < 0.14 ~ \"médio\",
  .default     = \"grande\"
)
texto_efeito <- str_glue(
  \"O tamanho de efeito foi classificado como {classe} pelos critérios de \",
  \"referência de Cohen (η² generalizado = {com_virgula(geral, 3)}; \",
  \"η² parcial = {com_virgula(parcial, 3)}).\"
)")

  receita <- trocar_secao(receita, "# 8. Alerta", "# 11. Todas as frases", "
# 8. Alerta: o que pede cuidado antes de concluir.
p_mauchly   <- pressupostos$p[pressupostos$teste == \"Mauchly\"]
p_shapiro   <- pressupostos$p[pressupostos$teste == \"Shapiro-Wilk\"]
parte_fora  <- amostra$individuos_excluidos / (amostra$individuos + amostra$individuos_excluidos)
texto_alerta <- case_when(
  !corrigido & is.na(p_mauchly) ~
    paste0(\"Há menos indivíduos que condições, e a esfericidade não pôde ser testada. \",
           \"Use a correção de Greenhouse-Geisser (esfericidade = FALSE).\"),
  !corrigido & p_mauchly < alfa ~
    paste0(\"O teste de Mauchly rejeitou a esfericidade, e sem correção o p sai menor do \",
           \"que devia. Use a correção de Greenhouse-Geisser (esfericidade = FALSE).\"),
  p_shapiro < alfa & amostra$individuos >= 30 ~
    paste0(\"Os resíduos se afastaram da normalidade, mas com 30 ou mais indivíduos a ANOVA \",
           \"é pouco sensível a esse desvio. Confira no gráfico Q-Q se não há assimetria \",
           \"forte ou valores extremos.\"),
  p_shapiro < alfa ~
    paste0(\"Os resíduos se afastaram da normalidade. Avalie o tamanho do desvio no gráfico \",
           \"Q-Q e, se for preciso, compare com o teste de Friedman (comparar_medianas(), com \",
           \"o mesmo individuo =).\"),
  corrigido & !is.na(p_mauchly) & p_mauchly < alfa ~
    paste0(\"A esfericidade falhou, e a correção de Greenhouse-Geisser já cuida disso. Os \",
           \"gráficos e o delineamento continuam necessários.\"),
  .default =
    \"Os testes formais não detectaram problema nos pressupostos, mas os gráficos e o delineamento continuam necessários.\"
)
# Muita gente de fora muda a amostra; e a ordem das medidas é do delineamento.
texto_alerta <- paste0(
  texto_alerta,
  if_else(parte_fora > 0.2,
          paste0(\" Saíram \", com_virgula(100 * parte_fora, 0), \"% dos indivíduos por falta de \",
                 \"medidas: confira se eles não são diferentes dos que ficaram.\"), \"\"),
  \" Se todos passaram pelas condições na mesma ordem, o efeito da condição se confunde \",
  \"com o do tempo.\"
)

# 9. Poder do teste: a ClaRa não o calcula para as medidas repetidas.
texto_poder <- \"\"

# 10. Síntese: o resultado principal numa frase só, e a nota da tabela da ANOVA.
texto_sintese <- str_glue(
  \"Nos {amostra$individuos} indivíduos medidos em {condicoes} condições, {evidencia} \",
  \"(*F*({graus}) = {com_virgula(linha_f$f)}; {texto_p(linha_f$p)}; \",
  \"η² generalizado = {com_virgula(geral, 3)}). A interpretação deve considerar os \",
  \"pressupostos e o delineamento.\"
)
texto_nota_anova <- if_else(
  corrigido,
  as.character(str_glue(
    \"p (G-G): p com a correção de Greenhouse-Geisser (ε = {com_virgula(linha_f$epsilon, 3)}; \",
    \"graus de liberdade corrigidos: {graus}).\")),
  \"Sem correção dos graus de liberdade: a análise supõe esfericidade.\"
)")

  # O vocabulário: condições no lugar de grupos, e o pós-teste próprio.
  trocas <- c(
    "{linha_f$gl}, {gl_residuos}"       = "{graus}",
    "as comparações de Tukey servem"    = "as comparações entre pares servem",
    "Pelo teste de Tukey"               = "Pelos testes t pareados com ajuste de Bonferroni",
    "# 6. Tukey: quais pares de grupos" = "# 6. Os pares: quais condições",
    "nenhum par de grupos"              = "nenhum par de condições",
    "não diferem entre si pelo teste de \",\n  \"Tukey ao nível" =
      "não diferem entre si pelo teste t \",\n  \"pareado com ajuste de Bonferroni, ao nível",
    "significativamente entre si pelo teste de Tukey (α" =
      "significativamente entre si pelo teste t pareado com ajuste de Bonferroni (α",
    "Sem diferença global entre os grupos, a média de <<ROTULO_RESPOSTA>> no grupo de \",\n           \"referência" =
      "Sem diferença global entre as condições, a média de <<ROTULO_RESPOSTA>> na condição de \",\n           \"referência",
    "Nenhum grupo diferiu do grupo de"  = "Nenhuma condição diferiu da condição de",
    "Em comparação com o grupo de"      = "Em comparação com a condição de",
    "Sem diferença em relação a ele"    = "Sem diferença em relação a ela",
    "sem diferença entre os grupos"     = "sem diferença entre as condições",
    "\"O grupo \""                      = "\"A condição \"",
    "não diferiu dos demais grupos"     = "não diferiu das demais condições",
    "Comparação entre os grupos de <<ROTULO_GRUPOS>>" =
      "Comparação entre as condições de <<ROTULO_GRUPOS>>",
    "representam as médias dos grupos; os \",\n  \"pontos representam as observações individuais." =
      "representam as médias; os \",\n  \"pontos, as observações, e as linhas ligam as medidas do mesmo indivíduo.",
    "Os valores inscritos nas barras" = "Os valores ao lado das barras",
    "\"os desvios padrão dos grupos\""  = "\"os desvios padrão das condições\"",
    "Grupos que compartilham pelo menos uma letra" = "Condições que compartilham pelo menos uma letra",
    "  nota_tabela  = texto_nota_tabela," =
      "  nota_tabela  = texto_nota_tabela,\n  nota_anova   = texto_nota_anova,"
  )
  for (trecho in names(trocas)) {
    if (!grepl(trecho, receita, fixed = TRUE)) {
      stop("Medidas repetidas: trecho não encontrado nas frases da ANOVA: ", trecho, call. = FALSE)
    }
    receita <- gsub(trecho, trocas[[trecho]], receita, fixed = TRUE)
  }

  # O Mauchly pode não ter p; a frase dele diz isso.
  trocar_trechos(receita, c(
    "    avaliacao = case_when(p >= alfa ~" =
      "    avaliacao = case_when(is.na(p) ~ \"sem como testar, com menos indivíduos que condições\",\n                          p >= alfa ~",
    "    frase = str_glue(\"{pressuposto}, pelo {teste} (estatística = \",\n                     \"{com_virgula(estatistica, 3)}; {texto_p(p)}): {avaliacao}.\")" =
      "    numeros = if_else(is.na(p), \"\", paste0(\" (estatística = \", com_virgula(estatistica, 3),\n                                            \"; \", texto_p(p), \")\")),\n    frase = str_glue(\"{pressuposto}, pelo {teste}{numeros}: {avaliacao}.\")"
  ))
})

# Os resíduos vêm do modelo, como no DBC.
receitas_residuos$medidas_repetidas <- trocar_trechos(receitas_residuos$anova, c(
  "\"Valores ajustados (médias dos grupos)\"" = "\"Valores ajustados pelo modelo\"",
  "# Resíduos contra os ajustados: uma faixa vertical por grupo." =
    "# Resíduos contra os ajustados, com uma cor por condição.",
  "\"Faixas de alturas parecidas indicam variâncias parecidas entre os grupos.\"" =
    "\"Nuvem sem funil e sem curva em torno do zero: o modelo descreve bem as medidas.\""
))
receitas_qq$medidas_repetidas <- receitas_qq$anova

# A tabela da ANOVA: o indivíduo primeiro, sem F; com correção, o p sem ela e
# o p de Greenhouse-Geisser, lado a lado.
receitas_tabela_teste$medidas_repetidas <- trocar_trechos(receitas_tabela_teste$anova, c(
  "# 2. A tabela da ANOVA, com os nomes em português." =
    "# 2. A tabela da ANOVA, com os nomes em português e os indivíduos primeiro.",
  "transmute(Fonte = c(\"<<ROTULO_GRUPOS>>\", \"Resíduo\")," =
    "transmute(Fonte = c(\"Indivíduos\", \"<<ROTULO_GRUPOS>>\", \"Resíduo\"),",
  "p     = texto_p(p))" = "p     = texto_p(p)<<COLUNA_P_GG>>"
))
receitas_tabela_resumo$medidas_repetidas <- receitas_tabela_resumo$anova


# Exibição no console ----------------------------------------------------------

# O tamanho da amostra, para as medidas repetidas e o Friedman.
imprimir_individuos <- function(x) {
  cat(x$amostra$individuos, "indivíduos, cada um medido em", nrow(x$resumo), "condições\n")
  fora <- x$amostra$individuos_excluidos
  if (fora > 0) {
    cat(fora, if (fora == 1) "indivíduo saiu" else "indivíduos saíram",
        "por falta de alguma medida: veja $incompletos\n")
  }
}

# O relatório no console das medidas repetidas.
imprimir_medidas_repetidas <- function(x) {
  teste <- x$teste
  corrigido <- !x$nomes$esfericidade

  cat("\nComparação de médias em medidas repetidas:", x$nomes$rotulo_resposta, "por",
      x$nomes$rotulo_grupos, "\n")
  imprimir_individuos(x)

  cat("\n# Resumo das condições\n")
  print(x$resumo)

  cat("\n# ANOVA de medidas repetidas\n")
  print(x$anova)
  casas <- if (corrigido) 2 else 0
  cat("F(", formatar_numero(teste$gl, casas), if (corrigido) "; " else ", ",
      formatar_numero(teste$gl_residuos, casas), ") = ", formatar_numero(teste$f), "; ",
      formatar_p(teste$p, no_texto = TRUE), ": ",
      sub("dos grupos", "das condições", concluir_medias(teste$p, x$nomes$confianca)), "\n", sep = "")
  cat(if (corrigido) "Com a correção de Greenhouse-Geisser" else "Sem correção; o épsilon de Greenhouse-Geisser",
      if (corrigido) " (épsilon = " else " é ", formatar_numero(teste$epsilon, 3),
      if (corrigido) ").\n" else ".\n", sep = "")

  cat("\n# Pressupostos\n")
  print(x$pressupostos)

  cat("\n# Comparações entre pares (t pareado, ajuste de Bonferroni)\n")
  print(x$pares)

  cat("\nPartes do resultado: $resumo $anova $teste $pressupostos $pares $modelo $amostra",
      "$incompletos $dados\n")
}
