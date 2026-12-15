# =============================================================================
#  ClaRa: comparar medianas pareadas (Wilcoxon pareado)
# =============================================================================
#
#  Uma pergunta que comparar_medianas() responde sem a coluna dos grupos:
#  com antes = e depois =, os valores mudaram entre duas medidas do mesmo
#  indivíduo (antes e depois, ou dois métodos na mesma unidade)? É o teste
#  de Wilcoxon pareado (dos postos sinalizados), sobre a diferença de cada
#  par (depois menos antes), sem supor distribuição normal.
#
#  Aqui ficam a conferência das colunas, a receita da análise, as receitas
#  que as funções para qualquer análise usam com ela, a figura principal
#  (desenhada por grafico_medianas()) e o relatório no console.
# =============================================================================


# A análise --------------------------------------------------------------------

# Confere as escolhas do Wilcoxon pareado, antes de calcular. Os argumentos
# da comparação entre grupos não têm papel aqui: a mensagem diz o porquê.
conferir_medianas_pareadas <- function(dados, coluna_resposta, coluna_grupos,
                                       coluna_antes, coluna_depois, outros) {
  colunas <- c(coluna_antes, coluna_depois)
  existem <- length(colunas) == 2 && all(is.element(colunas, names(dados)))
  numericas <- existem &&
    all(vapply(colunas, function(coluna) is.numeric(dados[[coluna]]), logical(1)))
  completas <- if (!numericas) 0L else stats::complete.cases(dados[, colunas, drop = FALSE])
  diferencas <- if (!numericas) numeric() else
    dados[[coluna_depois]][completas] - dados[[coluna_antes]][completas]

  problema <- dplyr::case_when(
    xor(is.null(coluna_antes), is.null(coluna_depois)) ~
      "O Wilcoxon pareado precisa das duas colunas: antes = e depois =.",
    !is.null(coluna_resposta) ~
      paste("No Wilcoxon pareado, as duas medidas estão em antes = e depois =: tire resposta =.",
            "Para dar nome à medida nos gráficos, use rotulo_resposta =."),
    !is.null(coluna_grupos) ~
      paste("No Wilcoxon pareado não há grupos: tire grupos =. Para comparar as medianas",
            "de grupos, use resposta = e grupos = sem antes = e depois =."),
    length(outros) > 0 ~
      paste0("No Wilcoxon pareado não se usa ", paste(outros, collapse = ", "), ": ",
             if (length(outros) == 1) "esse argumento é" else "esses argumentos são",
             " da comparação entre grupos."),
    !existem ~
      paste("Coluna não encontrada nos dados:", toString(setdiff(colunas, names(dados)))),
    any(make.names(colunas) != colunas) ~
      "Use nomes de coluna sem espaços nem símbolos, como peso_g. Renomeie com rename().",
    identical(coluna_antes, coluna_depois) ~
      "antes e depois precisam ser colunas diferentes: as duas medidas de cada indivíduo.",
    !numericas ~
      "As duas medidas precisam ser numéricas. Confira o tipo das colunas no preparo.",
    sum(diferencas != 0) < 6 ~
      paste("O Wilcoxon pareado precisa de pelo menos 6 pares com as duas medidas",
            "diferentes: com menos, o intervalo de confiança não se fecha e o p não",
            "chega a 0,05. Os pares com medidas iguais não entram na conta."),
    .default = "nenhum"
  )
  if (problema != "nenhum") stop(problema, call. = FALSE)
}

# Faz o Wilcoxon pareado; comparar_medianas() chama esta função quando
# recebe antes = e depois =.
comparar_medianas_pareadas <- function(dados, nome_dados, coluna_resposta, coluna_grupos,
                                       coluna_antes, coluna_depois, rotulo_resposta,
                                       rotulo_antes, rotulo_depois, confianca,
                                       alternativa, outros, mostrar_codigo) {

  conferir_medianas_pareadas(dados, coluna_resposta, coluna_grupos,
                             coluna_antes, coluna_depois, outros)
  conferir_rotulo(rotulo_antes, "rotulo_antes")
  conferir_rotulo(rotulo_depois, "rotulo_depois")

  # Nos pares, a hipótese unilateral existe.
  alternativa <- escolher_alternativa(alternativa, 2L, dois = "Wilcoxon", varios = "")

  # Trocamos os marcadores da receita pelos nomes desta análise.
  receita <- preencher_receita(receitas_medianas$wilcoxon_pareado, list(
    DADOS       = nome_dados,
    ANTES       = coluna_antes,
    DEPOIS      = coluna_depois,
    CONFIANCA   = confianca,
    ALTERNATIVE = alternativas_r[[alternativa]]
  ))

  # Rodamos a receita, mostrando o código antes, se o aluno pediu.
  resultado <- executar_receita(
    receita        = receita,
    objetos        = rlang::set_names(list(dados), nome_dados),
    pacotes        = pacotes_medianas$wilcoxon_pareado,
    mostrar_codigo = mostrar_codigo
  )

  # Anotamos no resultado o que foi analisado; as outras funções vão precisar.
  resultado$nomes <- list(
    dados           = nome_dados,
    rotulo_resposta = ou_entao(rotulo_resposta, "Valor medido"),
    rotulo_resposta_informado = !is.null(rotulo_resposta),
    confianca       = confianca,
    analise         = "wilcoxon_pareado",
    alternativa     = alternativa,
    antes           = coluna_antes,
    depois          = coluna_depois,
    rotulo_antes    = ou_entao(rotulo_antes, coluna_antes),
    rotulo_depois   = ou_entao(rotulo_depois, coluna_depois)
  )

  structure(resultado, class = "clara_medianas")
}


# A receita da análise ---------------------------------------------------------

# Pares: a diferença de cada par, resumo das duas medidas e da diferença,
# Wilcoxon pareado e simetria das diferenças.
receitas_medianas$wilcoxon_pareado <- "
# 1. Os pares da análise: só as linhas com as duas medidas. A diferença de
#    cada par é <<DEPOIS>> menos <<ANTES>>.
dados_analise <- <<DADOS>> |>
  filter(!is.na(<<ANTES>>), !is.na(<<DEPOIS>>)) |>
  mutate(diferenca = <<DEPOIS>> - <<ANTES>>)

# Quantas linhas havia, quantos pares entraram e quantas ficaram de fora.
# Os pares com as duas medidas iguais (diferença zero) entram no resumo,
# mas não nos postos do teste.
amostra <- tibble(
  total     = nrow(<<DADOS>>),
  usadas    = nrow(dados_analise),
  excluidas = total - usadas,
  iguais    = sum(dados_analise$diferenca == 0)
)

# 2. Resumo das duas medidas e da diferença: tamanho, mediana e quartis.
#    pivot_longer() põe as três colunas uma embaixo da outra, para resumir
#    cada uma do mesmo jeito. Metade dos valores fica entre o 1º quartil
#    (q1) e o 3º (q3); a amplitude interquartil (aiq) é a altura dessa faixa.
resumo <- dados_analise |>
  pivot_longer(c(<<ANTES>>, <<DEPOIS>>, diferenca),
               names_to = \"medida\", values_to = \"valor\") |>
  mutate(medida = factor(medida, levels = c(\"<<ANTES>>\", \"<<DEPOIS>>\", \"diferenca\"))) |>
  group_by(medida) |>
  summarise(
    n       = n(),
    mediana = median(valor),
    q1      = quantile(valor, 0.25, names = FALSE),
    q3      = quantile(valor, 0.75, names = FALSE),
    aiq     = q3 - q1
  )

# 3. Wilcoxon pareado (dos postos sinalizados): as diferenças, ordenadas
#    pelo tamanho sem o sinal, tendem a um lado do zero? A ordem
#    (<<DEPOIS>> primeiro) faz a diferença ser <<DEPOIS>> menos <<ANTES>>.
#    Sem empates nem diferenças zero, e com menos de 50 pares, o p é exato;
#    senão, vem da aproximação normal. O deslocamento é a estimativa de
#    Hodges-Lehmann: a mediana das médias de cada par de diferenças.
#    alternative: \"two.sided\" (as medidas diferem), \"greater\" (<<DEPOIS>>
#    tende a valores maiores) ou \"less\" (a valores menores).
exato <- nrow(dados_analise) < 50 &
  all(dados_analise$diferenca != 0) &
  n_distinct(abs(dados_analise$diferenca)) == nrow(dados_analise)

wilcoxon <- wilcox.test(dados_analise$<<DEPOIS>>,
                        dados_analise$<<ANTES>>,
                        paired      = TRUE,
                        exact       = exato,
                        conf.int    = TRUE,
                        conf.level  = <<CONFIANCA>>,
                        alternative = \"<<ALTERNATIVE>>\")

teste <- wilcoxon |>
  tidy() |>
  transmute(
    comparacao   = \"<<DEPOIS>> - <<ANTES>>\",
    deslocamento = estimate,
    ic_inf       = conf.low,
    ic_sup       = conf.high,
    v            = statistic,
    p            = p.value
  )

# 4. Pressuposto: diferenças simétricas. Não há um teste comum para isso; o
#    coeficiente de assimetria mede o desvio: perto de 0, simétricas; acima
#    de 1 (sem o sinal), fortemente assimétricas. Com diferenças simétricas,
#    o teste compara a mediana das diferenças com zero; com assimetria forte,
#    compara a distribuição das diferenças inteira.
desvios   <- dados_analise$diferenca - mean(dados_analise$diferenca)
assimetria <- mean(desvios^3) / mean(desvios^2)^(3 / 2)

pressupostos <- tibble(
  pressuposto = \"Simetria das diferenças\",
  medida      = \"Coeficiente de assimetria\",
  valor       = assimetria
) |>
  mutate(leitura = case_when(
    is.nan(valor)   ~ \"diferenças todas iguais: não há assimetria a medir\",
    abs(valor) <= 1 ~ \"sem assimetria forte: o teste compara a mediana das diferenças com zero\",
    .default        = \"assimetria forte: o teste compara a distribuição das diferenças, não só a mediana\"
  ))

# 5. Tudo junto, numa lista com partes nomeadas.
list(
  resumo       = resumo,
  teste        = teste,
  pressupostos = pressupostos,
  amostra      = amostra,
  dados        = dados_analise
)"

pacotes_medianas$wilcoxon_pareado <- c("dplyr", "tidyr", "broom")


# As receitas para qualquer análise --------------------------------------------

# Tamanho de efeito dos pares: a correlação bisserial dos postos pareada.
receitas_efeito$wilcoxon_pareado <- "
# Tamanho de efeito do Wilcoxon pareado: a correlação bisserial dos postos
# (r), de -1 a 1, calculada sobre as diferenças (<<DEPOIS>> menos <<ANTES>>).
# r = 1 quando todas as diferenças são positivas; r = 0 quando os postos
# das positivas e das negativas se equilibram.
r <- rank_biserial(<<RESULTADO>>$dados$<<DEPOIS>>, <<RESULTADO>>$dados$<<ANTES>>,
                   paired = TRUE,
                   ci     = <<CONFIANCA>>)

tibble(
  medida = \"r (bisserial dos postos)\",
  valor  = r$r_rank_biserial,
  ic_inf = r$CI_low,
  ic_sup = r$CI_high
) |>
  mutate(leitura = case_when(
    abs(valor) < 0.1 ~ \"muito pequeno\",
    abs(valor) < 0.3 ~ \"pequeno\",
    abs(valor) < 0.5 ~ \"médio\",
    .default         = \"grande\"
  ))"

# Pares: amostra, V com o deslocamento e o IC, r, pressuposto, alerta e
# síntese.
receitas_textos$wilcoxon_pareado <- "
# 1. Números com vírgula decimal, e o p como se escreve em texto científico.
com_virgula <- function(x, casas = 2) {
  formatC(x, format = \"f\", digits = casas, decimal.mark = \",\")
}
texto_p <- function(p) {
  case_when(p < 0.001 ~ \"p < 0,001\",
            .default  = paste(\"p =\", com_virgula(p, 3)))
}

# 2. As peças do resultado que as frases usam.
alfa         <- <<ALFA>>
amostra      <- <<RESULTADO>>$amostra
teste        <- <<RESULTADO>>$teste
pressupostos <- <<RESULTADO>>$pressupostos
alternativa  <- \"<<ALTERNATIVA>>\"

# 3. A amostra: quantos pares entraram, quantas linhas ficaram de fora e
#    quantos pares tiveram as duas medidas iguais.
texto_amostra <- case_when(
  amostra$excluidas == 0 ~
    paste0(\"O conjunto final de dados reuniu \", amostra$usadas, \" pares de medidas \",
           \"(<<ROTULO_ANTES>> e <<ROTULO_DEPOIS>>).\"),
  amostra$excluidas == 1 ~
    paste0(\"De \", amostra$total, \" linhas, 1 foi excluída por não ter as duas medidas; \",
           \"o conjunto final reuniu \", amostra$usadas, \" pares.\"),
  .default =
    paste0(\"De \", amostra$total, \" linhas, \", amostra$excluidas, \" foram excluídas por \",
           \"não terem as duas medidas; o conjunto final reuniu \", amostra$usadas, \" pares.\")
)
texto_amostra <- case_when(
  amostra$iguais == 1 ~
    paste(texto_amostra, \"Em 1 par as duas medidas foram iguais, e ele não entrou nos postos do teste.\"),
  amostra$iguais > 1 ~
    paste0(texto_amostra, \" Em \", amostra$iguais, \" pares as duas medidas foram iguais, \",
           \"e eles não entraram nos postos do teste.\"),
  .default = texto_amostra
)

# 4. O teste numa frase: o deslocamento e o seu IC.
#    alternativa: \"bilateral\", \"maior\" (<<ROTULO_DEPOIS>> tende a valores
#    maiores que <<ROTULO_ANTES>>) ou \"menor\".
evidencia <- case_when(
  alternativa == \"bilateral\" & teste$p <  alfa ~
    \"houve evidência de diferença entre <<ROTULO_ANTES>> e <<ROTULO_DEPOIS>>\",
  alternativa == \"bilateral\" & teste$p >= alfa ~
    \"não houve evidência de diferença entre <<ROTULO_ANTES>> e <<ROTULO_DEPOIS>>\",
  teste$p <  alfa ~
    paste0(\"houve evidência de que os valores em <<ROTULO_DEPOIS>> tendem a ser \",
           alternativa, \"es que em <<ROTULO_ANTES>>\"),
  .default =
    paste0(\"não houve evidência de que os valores em <<ROTULO_DEPOIS>> tendam a ser \",
           alternativa, \"es que em <<ROTULO_ANTES>>\")
)
nome_teste <- if_else(alternativa == \"bilateral\", \"teste de Wilcoxon pareado\",
                      \"teste de Wilcoxon pareado unilateral\")
texto_ic <- case_when(
  alternativa == \"maior\" ~ paste0(\"IC <<NIVEL>>% unilateral de \", com_virgula(teste$ic_inf), \" a +∞\"),
  alternativa == \"menor\" ~ paste0(\"IC <<NIVEL>>% unilateral de -∞ a \", com_virgula(teste$ic_sup)),
  .default               = paste0(\"IC <<NIVEL>>% de \", com_virgula(teste$ic_inf), \" a \",
                                  com_virgula(teste$ic_sup))
)

# A abertura cita a medida só quando ela ganhou um rótulo; a primeira
# letra da frase vai em maiúscula.
abertura <- trimws(paste(\"<<ABERTURA>>\", evidencia))
abertura <- paste0(toupper(substr(abertura, 1, 1)), substring(abertura, 2))
texto_teste <- str_glue(
  \"{abertura}, pelo {nome_teste} (V = {com_virgula(teste$v, 1)}; {texto_p(teste$p)}). \",
  \"O deslocamento típico de <<ROTULO_ANTES>> para <<ROTULO_DEPOIS>> (estimativa de \",
  \"Hodges-Lehmann das diferenças, em cada par) foi {com_virgula(teste$deslocamento)}, \",
  \"com {texto_ic}.\"
)

# 5. Tamanho de efeito: a correlação bisserial dos postos, sobre as diferenças.
r <- rank_biserial(<<RESULTADO>>$dados$<<DEPOIS>>, <<RESULTADO>>$dados$<<ANTES>>,
                   paired = TRUE)$r_rank_biserial
classe <- case_when(
  abs(r) < 0.1 ~ \"muito pequeno\",
  abs(r) < 0.3 ~ \"pequeno\",
  abs(r) < 0.5 ~ \"médio\",
  .default     = \"grande\"
)
texto_efeito <- str_glue(
  \"O tamanho de efeito foi {classe} pelos limites usuais \",
  \"(r bisserial dos postos = {com_virgula(r)}), uma referência estatística, não biológica.\"
)

# 6. Pressuposto: a simetria das diferenças, pelo coeficiente de assimetria.
simetricas <- is.nan(pressupostos$valor) | abs(pressupostos$valor) <= 1
texto_pressupostos <- case_when(
  is.nan(pressupostos$valor) ~
    \"As diferenças foram todas iguais; não há assimetria a medir.\",
  .default = paste0(
    \"Simetria das diferenças, pelo coeficiente de assimetria (\",
    com_virgula(pressupostos$valor), \"): \",
    if_else(simetricas, \"sem assimetria forte\", \"assimetria forte\"),
    \". Essa medida não comprova o pressuposto; o gráfico dos pares e o delineamento \",
    \"completam a avaliação.\")
)

# 7. Alerta: o que pede cuidado antes de concluir.
texto_alerta <- case_when(
  !simetricas ~
    paste0(\"As diferenças foram fortemente assimétricas. Nesse caso, o teste compara a \",
           \"distribuição das diferenças com uma simétrica em torno de zero, não só a \",
           \"mediana: confira as diferenças de cada par (resultado$dados$diferenca).\"),
  .default =
    paste0(\"O teste não supõe distribuição normal, mas supõe pares independentes entre si; \",
           \"o gráfico dos pares e o delineamento continuam necessários.\")
)

# 8. Poder do teste: a ClaRa ainda não o calcula para as medianas.
texto_poder <- \"\"

# 9. Síntese: o resultado principal numa frase só.
texto_sintese <- str_glue(
  \"Nos {amostra$usadas} pares de medidas, {evidencia} \",
  \"(V = {com_virgula(teste$v, 1)}; {texto_p(teste$p)}; r = {com_virgula(r)}). \",
  \"A interpretação deve considerar o pressuposto e o delineamento.\"
)

# 10. A nota da tabela e a legenda da figura principal.
texto_nota_tabela <- str_glue(
  \"Q1 e Q3: 1º e 3º quartis; metade dos valores fica entre eles. A diferença é \",
  \"<<ROTULO_DEPOIS>> menos <<ROTULO_ANTES>>, calculada em cada par; o {nome_teste} \",
  \"compara as diferenças com zero (α = {com_virgula(alfa)}).\"
)
observacao <- trimws(paste(\"observação\", \"<<DE_RESPOSTA>>\"))
texto_legenda_figura <- str_glue(
  \"Cada ponto é uma {observacao}, em <<ROTULO_ANTES>> e em \",
  \"<<ROTULO_DEPOIS>>; as linhas ligam as duas medidas de cada indivíduo, os losangos \",
  \"marcam as medianas, e as hastes vão do 1º ao 3º quartil.\"
)

# 11. Todas as frases, numa lista com partes nomeadas.
list(
  amostra        = texto_amostra,
  teste          = texto_teste,
  efeito         = texto_efeito,
  pressupostos   = texto_pressupostos,
  alerta         = texto_alerta,
  poder          = texto_poder,
  sintese        = texto_sintese,
  nota_tabela    = texto_nota_tabela,
  legenda_figura = texto_legenda_figura
) |>
  lapply(as.character)"

# A receita de exibir_teste(): o deslocamento e o seu intervalo, como no
# Mann-Whitney.
receitas_tabela_teste$wilcoxon_pareado <- "<<NUMEROS>>

# 2. A tabela do Wilcoxon pareado: o deslocamento (estimativa de
#    Hodges-Lehmann das diferenças) e o seu intervalo, V e p.
tabela <- <<RESULTADO>>$teste |>
  transmute(Comparação      = \"<<ROTULO_DEPOIS>> − <<ROTULO_ANTES>>\",
            Deslocamento    = com_virgula(deslocamento),
            `<<ROTULO_IC>>` = paste(com_virgula(ic_inf), \"a\", com_virgula(ic_sup)),
            V               = com_virgula(v, 1),
            p               = texto_p(p))

# 3. A tabela no tema escolhido.
tabela |>
  <<TEMA>> <<NOTA>>"

# A receita de exibir_resumo(): sem grupos, sem letras.
receitas_tabela_resumo$wilcoxon_pareado <- "<<NUMEROS>>

# 2. Uma linha para cada medida e uma para a diferença de cada par: n,
#    mediana e a metade central dos valores (do 1º ao 3º quartil).
tabela <- <<RESULTADO>>$resumo |>
  transmute(Medida    = c(\"<<ROTULO_ANTES>>\", \"<<ROTULO_DEPOIS>>\",
                          \"Diferença (<<ROTULO_DEPOIS>> − <<ROTULO_ANTES>>)\"),
            n,
            Mediana   = com_virgula(mediana, <<CASAS>>),
            `Q1 a Q3` = paste(com_virgula(q1, <<CASAS>>), \"a\", com_virgula(q3, <<CASAS>>)))

# 3. A tabela no tema escolhido.
tabela |>
  <<TEMA>> <<NOTA>>"


# A figura principal -----------------------------------------------------------
#
# grafico_medianas() desenha também os pares: as duas medidas lado a lado,
# com uma linha ligando as de cada indivíduo, a mediana e os quartis. Não
# há letras: não há grupos para comparar.

grafico_medianas_pareadas <- function(resultado, nome_resultado, rotulo_resposta, titulo,
                                      explicacao, mostrar_pontos, vetor_cores,
                                      tamanho_texto, fonte, mostrar_codigo) {

  # A explicação do topo cita só as partes que aparecem na figura.
  texto_explicacao <- paste(c(
    if (mostrar_pontos) "Pontos: observações, ligadas por indivíduo.",
    "Losango: mediana; hastes: do 1º ao 3º quartil (metade central dos dados)."),
    collapse = "\\n")

  t <- trechos_grafico_medianas_pareadas
  preparo <- c(
    paste0("# As cores da figura.\ncores <- ", escrever_vetor(vetor_cores)),
    if (mostrar_pontos) t$pontos,
    t$medianas
  )

  linhas_labs <- c(
    if (!is.null(titulo)) "    title    = \"<<TITULO>>\",",
    if (explicacao) "    subtitle = \"<<EXPLICACAO>>\",",
    "    x        = NULL,",
    "    y        = \"<<ROTULO_RESPOSTA>>\""
  )

  camadas <- c(
    t$base,
    if (mostrar_pontos) c(t$linhas, t$pontos_camada),
    trechos_grafico_medianas$haste,
    trechos_grafico_medianas$mediana,
    if (mostrar_pontos) trechos_grafico_medianas$escala_cor,
    trechos_grafico_medianas$escala_x,
    trechos_grafico_medianas$escala_y,
    paste(c("  labs(", linhas_labs, "  )"), collapse = "\n"),
    trechos_grafico_medianas$tema
  )
  receita <- paste(c(trimws(preparo),
                     paste0("# A figura, camada por camada.\n",
                            paste(camadas, collapse = " +\n"))),
                   collapse = "\n\n")

  receita <- preencher_receita(receita, c(list(
    RESULTADO          = nome_resultado,
    ROTULO_RESPOSTA    = rotulo_resposta,
    TITULO             = ou_entao(titulo, ""),
    EXPLICACAO         = texto_explicacao,
    TAMANHO            = tamanho_texto,
    FAMILIA_TEMA       = dplyr::case_when(fonte == "serif" ~ ", base_family = \"serif\"",
                                          .default         = ""),
    TAMANHO_EXPLICACAO = round(10 * tamanho_texto / 12, 1)
  ), marcadores_medias_sem_grupos(resultado)))

  executar_receita(
    receita        = receita,
    objetos        = rlang::set_names(list(resultado), nome_resultado),
    pacotes        = c("dplyr", "tidyr", "ggplot2"),
    mostrar_codigo = mostrar_codigo
  )
}

# Os trechos da figura dos pares; o que é igual ao das medianas de grupos
# (haste, losango, escalas e tema) vem de trechos_grafico_medianas.
trechos_grafico_medianas_pareadas <- list()

trechos_grafico_medianas_pareadas$pontos <- "
# As duas medidas de cada indivíduo, uma embaixo da outra (formato
# longo), com o número do indivíduo para ligar os pares.
pontos <- <<RESULTADO>>$dados |>
  mutate(individuo = row_number()) |>
  pivot_longer(c(<<ANTES>>, <<DEPOIS>>), names_to = \"momento\", values_to = \"valor\") |>
  mutate(momento = factor(momento,
                          levels = c(\"<<ANTES>>\", \"<<DEPOIS>>\"),
                          labels = c(\"<<ROTULO_ANTES>>\", \"<<ROTULO_DEPOIS>>\")))"

trechos_grafico_medianas_pareadas$medianas <- "
# As medianas das duas medidas, com os quartis (a haste vai de q1 a q3). A
# linha da diferença fica de fora: ela não é uma medida do indivíduo.
medianas <- <<RESULTADO>>$resumo |>
  filter(medida != \"diferenca\") |>
  mutate(momento = factor(medida,
                          levels = c(\"<<ANTES>>\", \"<<DEPOIS>>\"),
                          labels = c(\"<<ROTULO_ANTES>>\", \"<<ROTULO_DEPOIS>>\")))"

trechos_grafico_medianas_pareadas$base <- "ggplot(medianas, aes(x = momento))"

trechos_grafico_medianas_pareadas$linhas <- "  geom_line(
    data = pontos,
    aes(y = valor, group = individuo),
    colour = \"grey70\", linewidth = 0.4
  )"

trechos_grafico_medianas_pareadas$pontos_camada <- "  geom_point(
    data = pontos,
    aes(y = valor, colour = momento),
    size = 2.2, alpha = 0.7
  )"


# Exibição no console ----------------------------------------------------------

# O relatório no console do Wilcoxon pareado.
imprimir_medianas_pareadas <- function(x) {
  teste       <- x$teste
  alternativa <- alternativa_do(x)
  alfa        <- 1 - x$nomes$confianca
  antes       <- x$nomes$rotulo_antes
  depois      <- x$nomes$rotulo_depois

  cat("\nComparação de medianas pareadas:", depois, "e", antes, "\n")
  cat(x$amostra$usadas, "pares")
  if (x$amostra$excluidas > 0) {
    cat(" (", x$amostra$excluidas, " de ", x$amostra$total,
        " linhas excluídas por falta de uma das medidas)", sep = "")
  }
  cat("\n")
  if (x$amostra$iguais > 0) {
    cat(x$amostra$iguais, "par(es) com as duas medidas iguais, fora dos postos do teste\n")
  }

  cat("\n# Resumo das medidas e da diferença (depois menos antes)\n")
  print(x$resumo)

  # O teste numa frase, no sentido da hipótese.
  sentido <- function(verbo) {
    paste0(depois, " ", verbo, " a valores ", alternativa, "es que ", antes, ".")
  }
  conclusao <- dplyr::case_when(
    alternativa != "bilateral" & teste$p <  alfa ~ paste("há evidência de que", sentido("tende")),
    alternativa != "bilateral" & teste$p >= alfa ~ paste("não há evidência de que", sentido("tenda")),
    teste$p < alfa ~ "há evidência de diferença entre as duas medidas.",
    .default       = "não há evidência de diferença entre as duas medidas."
  )
  cat("\n# Wilcoxon pareado", if (alternativa != "bilateral") ", unilateral", "\n", sep = "")
  cat("V = ", formatar_numero(teste$v, 1), "; ", formatar_p(teste$p, no_texto = TRUE), ": ",
      conclusao, "\n", sep = "")
  cat("Deslocamento (", depois, " - ", antes, "): ", formatar_numero(teste$deslocamento),
      " (", rotulo_ic(x$nomes$confianca, alternativa), ": ", formatar_numero(teste$ic_inf),
      " a ", formatar_numero(teste$ic_sup), ")\n", sep = "")

  cat("\n# Pressuposto\n")
  print(x$pressupostos)

  cat("\nPartes do resultado: $resumo $teste $pressupostos $amostra $dados\n")
}
