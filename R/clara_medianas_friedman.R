# =============================================================================
#  ClaRa: comparar medianas de medidas repetidas (Friedman)
# =============================================================================
#
#  comparar_medianas() com individuo =: o mesmo avaliador, peixe ou tanque foi
#  medido em três ou mais condições. O teste de Friedman ordena as condições
#  dentro de cada indivíduo e pergunta se alguma tende a ficar sempre na
#  frente. O indivíduo pode ser também um bloco: é a versão por postos do DBC.
#
#  A conferência do indivíduo e o começo da receita, que tira quem não tem
#  todas as medidas, são os das medidas repetidas (clara_medias_repetidas.R).
# =============================================================================


# A análise --------------------------------------------------------------------

# Faz o Friedman; comparar_medianas() chama esta função quando recebe
# individuo =.
comparar_medianas_friedman <- function(dados, nome_dados, coluna_resposta, coluna_grupos,
                                       coluna_individuo, rotulo_resposta, rotulo_grupos,
                                       confianca, alternativa, ajuste_p, mostrar_codigo) {

  conferir_individuo(dados, coluna_resposta, coluna_grupos, coluna_individuo,
                     "comparar_medianas", character())

  # Sem nenhuma diferença dentro dos indivíduos, não há o que ordenar.
  validas <- dados[!is.na(dados[[coluna_resposta]]) & !is.na(dados[[coluna_grupos]]), , drop = FALSE]
  valores <- tapply(validas[[coluna_resposta]], as.character(validas[[coluna_individuo]]),
                    dplyr::n_distinct)
  if (all(valores == 1)) {
    stop("Cada indivíduo teve o mesmo valor em todas as condições: não há o que ordenar. ",
         "Confira a coluna da resposta.", call. = FALSE)
  }

  # O Friedman é sempre bilateral.
  escolher_alternativa(alternativa, 3L, dois = "Wilcoxon pareado", varios = "o Friedman")
  ajuste_p <- escolher_opcao(ajuste_p, names(ajustes_p_r), "ajuste_p")

  # Trocamos os marcadores da receita pelos nomes desta análise.
  receita <- preencher_receita(receitas_medianas$friedman, list(
    DADOS       = nome_dados,
    RESPOSTA    = coluna_resposta,
    GRUPOS      = coluna_grupos,
    INDIVIDUO   = coluna_individuo,
    ALFA        = 1 - confianca,
    AJUSTE_R    = ajustes_p_r[[ajuste_p]],
    NOME_AJUSTE = nomes_ajuste_p[[ajuste_p]]
  ))

  # Rodamos a receita, mostrando o código antes, se o aluno pediu.
  resultado <- executar_receita(
    receita        = receita,
    objetos        = rlang::set_names(list(dados), nome_dados),
    pacotes        = pacotes_medianas$friedman,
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
    analise         = "friedman",
    alternativa     = "bilateral",
    ajuste_p        = ajuste_p
  )

  structure(resultado, class = "clara_medianas")
}


# A receita da análise ---------------------------------------------------------

receitas_medianas$friedman <- paste0(trecho_individuos, "
# 2. Os postos: em cada indivíduo, a menor medida leva 1, a seguinte 2, e
#    assim por diante; valores iguais dividem as posições. Só a ordem dentro
#    do indivíduo conta: um avaliador que dá notas altas a tudo não pesa mais.
postos <- dados_analise |>
  group_by(<<INDIVIDUO>>) |>
  mutate(posto = rank(<<RESPOSTA>>)) |>
  ungroup()

# Resumo de cada condição: tamanho, mediana, quartis (metade dos valores fica
# entre q1 e q3) e o posto médio, que é o que o teste compara.
resumo <- postos |>
  group_by(<<GRUPOS>>) |>
  summarise(
    n           = n(),
    mediana     = median(<<RESPOSTA>>),
    q1          = quantile(<<RESPOSTA>>, 0.25, names = FALSE),
    q3          = quantile(<<RESPOSTA>>, 0.75, names = FALSE),
    aiq         = q3 - q1,
    posto_medio = mean(posto)
  )

# 3. Friedman: os postos médios diferem entre as condições?
friedman <- friedman.test(<<RESPOSTA>> ~ <<GRUPOS>> | <<INDIVIDUO>>, data = dados_analise)

teste <- friedman |>
  tidy() |>
  transmute(
    x2 = statistic,
    gl = parameter,
    p  = p.value
  )

# 4. O que conferir: o p vem do qui-quadrado, uma aproximação que melhora com
#    o número de indivíduos (mais de 15) ou de condições (mais de 4). E quantos
#    indivíduos deram valores iguais a condições diferentes (empates).
individuos  <- nlevels(dados_analise$<<INDIVIDUO>>)
k           <- nlevels(dados_analise$<<GRUPOS>>)
com_empates <- postos |>
  group_by(<<INDIVIDUO>>) |>
  summarise(empate = n_distinct(posto) < k)

pressupostos <- tibble(
  pressuposto = c(\"Indivíduos para a aproximação do qui-quadrado\",
                  \"Empates dentro do indivíduo\"),
  medida      = c(\"Número de indivíduos\", \"Indivíduos com empate (%)\"),
  valor       = c(individuos, 100 * mean(com_empates$empate))
) |>
  mutate(leitura = c(
    if_else(individuos > 15 | k > 4,
            \"suficientes: o p do qui-quadrado é confiável\",
            \"poucos: o p é aproximado; perto do nível adotado, interpretar com cautela\"),
    if_else(valor[2] <= 50,
            \"o teste já desconta os empates\",
            \"muitos empates: o teste os desconta, mas a escala separa pouco as condições\")
  ))

# 5. Os pares: a diferença entre os postos médios de duas condições, como o
#    Dunn faz depois do Kruskal-Wallis, com o p ajustado por <<NOME_AJUSTE>>. O erro
#    padrão vem dos postos dentro dos indivíduos, já com os empates.
erro <- sqrt(2 * sum((postos$posto - (k + 1) / 2)^2) / (individuos^2 * (k - 1)))

# Todos os pares, na ordem do Tukey: em \"B - A\", o posto médio de B menos o de A.
postos_medios <- resumo |> select(<<GRUPOS>>, posto_medio)
pares <- cross_join(postos_medios, postos_medios, suffix = c(\"_1\", \"_2\")) |>
  filter(as.integer(<<GRUPOS>>_1) > as.integer(<<GRUPOS>>_2)) |>
  arrange(<<GRUPOS>>_2, <<GRUPOS>>_1) |>
  transmute(
    comparacao       = paste(<<GRUPOS>>_1, \"-\", <<GRUPOS>>_2),
    diferenca_postos = posto_medio_1 - posto_medio_2,
    z                = diferenca_postos / erro,
    p                = 2 * pnorm(-abs(z)),
    p_ajustado       = p.adjust(p, method = \"<<AJUSTE_R>>\")
  )

# 6. Letras: condições com a mesma letra não diferiram. O maior posto médio
#    leva \"a\" (as medianas podem empatar mesmo quando os postos diferem).
niveis   <- levels(dados_analise$<<GRUPOS>>)
matriz_p <- matrix(1, length(niveis), length(niveis), dimnames = list(niveis, niveis))
matriz_p[lower.tri(matriz_p)] <- pares$p_ajustado
matriz_p[upper.tri(matriz_p)] <- t(matriz_p)[upper.tri(matriz_p)]
ordem    <- resumo |> arrange(desc(posto_medio)) |> pull(<<GRUPOS>>) |> as.character()
letras   <- multcompLetters(matriz_p[ordem, ordem], threshold = <<ALFA>>)$Letters

resumo <- resumo |>
  mutate(letra = letras[as.character(<<GRUPOS>>)])

# 7. Tudo junto, numa lista com partes nomeadas.
list(
  resumo       = resumo,
  teste        = teste,
  pressupostos = pressupostos,
  pares        = pares,
  amostra      = amostra,
  incompletos  = incompletos,
  dados        = dados_analise
)")

pacotes_medianas$friedman <- c("dplyr", "broom", "multcompView")


# As receitas para qualquer análise --------------------------------------------

# Tamanho de efeito: o W de Kendall, com intervalo por reamostragem.
receitas_efeito$friedman <- "
# Tamanho de efeito do Friedman: o W de Kendall, a concordância entre os
# indivíduos, de 0 a 1. W = 1 quando todos põem as condições na mesma ordem;
# W = 0 quando não há ordem comum. O intervalo vem de reamostragem
# (bootstrap); a semente faz o resultado se repetir a cada execução.
set.seed(1)
w <- kendalls_w(<<RESPOSTA>> ~ <<GRUPOS>> | <<INDIVIDUO>>,
                data        = <<RESULTADO>>$dados,
                ci          = <<CONFIANCA>>,
                alternative = \"two.sided\",
                verbose     = FALSE)

tibble(
  medida = \"W de Kendall\",
  valor  = w$Kendalls_W,
  ic_inf = w$CI_low,
  ic_sup = w$CI_high
) |>
  mutate(leitura = case_when(
    valor < 0.1 ~ \"muito pequeno\",
    valor < 0.3 ~ \"pequeno\",
    valor < 0.5 ~ \"médio\",
    .default    = \"grande\"
  ))"

# Friedman: amostra, X², W, pares, o que conferir, alerta e síntese.
receitas_textos$friedman <- paste0("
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
teste        <- <<RESULTADO>>$teste
pressupostos <- <<RESULTADO>>$pressupostos
", trecho_texto_individuos, "

# 4. O Friedman numa frase.
evidencia <- case_when(
  teste$p <  alfa ~ \"houve evidência de diferença entre as condições\",
  teste$p >= alfa ~ \"não houve evidência de diferença entre as condições\"
)
texto_teste <- str_glue(
  \"Em <<ROTULO_RESPOSTA>>, {evidencia} de <<ROTULO_GRUPOS>> pelo teste de Friedman \",
  \"(χ²({teste$gl}) = {com_virgula(teste$x2)}; {texto_p(teste$p)}).\"
)

# 5. Tamanho de efeito: o W de Kendall, calculado direto do χ².
w <- teste$x2 / (amostra$individuos * teste$gl)
classe <- case_when(
  w < 0.1  ~ \"muito pequeno\",
  w < 0.3  ~ \"pequeno\",
  w < 0.5  ~ \"médio\",
  .default = \"grande\"
)
texto_efeito <- str_glue(
  \"O tamanho de efeito foi {classe} pelos limites usuais (*W* de Kendall = \",
  \"{com_virgula(w)}, numa escala de 0 a 1 que mede o quanto os indivíduos concordam na \",
  \"ordem das condições).\"
)

# 6. Os pares: quais condições diferiram.
diferentes <- <<RESULTADO>>$pares |>
  filter(p_ajustado < alfa) |>
  mutate(frase = paste0(str_replace(comparacao, \" - \", \" e \"),
                        \" (\", texto_p(p_ajustado), \")\"))
pos_teste <- \"Pela comparação dos postos médios (teste de Dunn para medidas repetidas, *p* ajustado por <<NOME_AJUSTE>>)\"
texto_comparacoes <- case_when(
  teste$p >= alfa ~
    \"Como o Friedman não indicou diferença global, as comparações entre pares servem só para descrição.\",
  nrow(diferentes) == 0 ~
    paste0(pos_teste, \", nenhum par de condições diferiu ao nível adotado, apesar da diferença global indicada pelo Friedman.\"),
  nrow(diferentes) == 1 ~
    paste0(pos_teste, \", só diferiram \", diferentes$frase[1], \".\"),
  .default =
    paste0(pos_teste, \", diferiram os pares \", paste(diferentes$frase, collapse = \"; \"), \".\")
)

# 7. O que se conferiu: o número de indivíduos e os empates.
bastam <- startsWith(pressupostos$leitura[1], \"suficientes\")
empate <- pressupostos$valor[2]
texto_pressupostos <- paste0(
  \"O *p* do Friedman vem da aproximação do qui-quadrado, que \",
  if_else(bastam, \"é confiável com \", \"é menos precisa com \"),
  amostra$individuos, \" indivíduos e \", condicoes, \" condições. \",
  if_else(empate == 0, \"Nenhum indivíduo teve valores iguais em condições diferentes.\",
          paste0(\"Em \", com_virgula(empate, 0), \"% dos indivíduos houve valores iguais em \",
                 \"condições diferentes; o teste já desconta esses empates.\"))
)

# 8. Alerta: o que pede cuidado antes de concluir.
texto_alerta <- paste0(
  case_when(
    !bastam ~ paste0(\"Com poucos indivíduos, um *p* perto de \", com_virgula(alfa),
                     \" pede cautela. \"),
    teste$p < alfa & w < 0.1 ~
      paste0(\"O *p* é baixo, mas a concordância entre os indivíduos é muito pequena: com \",
             \"muitos indivíduos, até uma diferença sem importância prática aparece. \"),
    .default = \"\"
  ),
  \"O teste não supõe distribuição normal, mas supõe indivíduos independentes entre si. Se \",
  \"todos passaram pelas condições na mesma ordem, o efeito da condição se confunde com o \",
  \"da ordem.\"
)

# 9. Poder do teste: a ClaRa ainda não o calcula para as medianas.
texto_poder <- \"\"

# 10. Síntese: o resultado principal numa frase só.
texto_sintese <- str_glue(
  \"Nos {amostra$individuos} indivíduos medidos em {condicoes} condições, {evidencia} \",
  \"(χ²({teste$gl}) = {com_virgula(teste$x2)}; {texto_p(teste$p)}; *W* = {com_virgula(w)}). \",
  \"A interpretação deve considerar o tamanho de efeito e o delineamento.\"
)

# 11. A nota da tabela e a legenda da figura principal. Vão sem asteriscos:
#     a tabela não lê o itálico do Markdown.
texto_nota_tabela <- str_glue(
  \"Posto médio: a posição média da condição dentro de cada indivíduo (1 é a menor \",
  \"medida). Postos médios seguidos pela mesma letra não diferem entre si pelo teste de \",
  \"Dunn para medidas repetidas, com p ajustado por <<NOME_AJUSTE>> (α = \",
  \"{com_virgula(alfa)}). Q1 e Q3: 1º e 3º quartis.\"
)
texto_legenda_figura <- str_glue(
  \"Comparação entre as condições de <<ROTULO_GRUPOS>> quanto a <<ROTULO_RESPOSTA>>. \",
  \"Os pontos representam as observações, e as linhas ligam as do mesmo indivíduo; os \",
  \"losangos marcam as medianas, e as hastes vão do 1º ao 3º quartil. Condições que \",
  \"compartilham uma letra não diferem pelo teste de Dunn para medidas repetidas, com p \",
  \"ajustado por <<NOME_AJUSTE>> (α = {com_virgula(alfa)}).\"
)

# 12. Todas as frases, numa lista com partes nomeadas.
list(
  amostra        = texto_amostra,
  teste          = texto_teste,
  efeito         = texto_efeito,
  comparacoes    = texto_comparacoes,
  pressupostos   = texto_pressupostos,
  alerta         = texto_alerta,
  poder          = texto_poder,
  sintese        = texto_sintese,
  nota_tabela    = texto_nota_tabela,
  legenda_figura = texto_legenda_figura
) |>
  lapply(as.character)")

receitas_tabela_teste$friedman <- "<<NUMEROS>>

# 2. A tabela do Friedman: o qui-quadrado, os graus de liberdade e o p.
tabela <- <<RESULTADO>>$teste |>
  transmute(`χ²` = com_virgula(x2),
            GL   = com_virgula(gl, 0),
            p    = texto_p(p))

# 3. A tabela no tema escolhido.
tabela |>
  <<TEMA>> <<NOTA>>"

# A receita de exibir_resumo(): a letra vai no posto médio, que é o que o
# teste compara; as medianas podem ser iguais e as letras, não.
receitas_tabela_resumo$friedman <- "<<NUMEROS>>

# 2. Uma linha por condição: n, mediana, a metade central dos dados (do 1º ao
#    3º quartil) e o posto médio.
tabela <- <<RESULTADO>>$resumo |>
  transmute(`<<ROTULO_GRUPOS>>` = <<GRUPOS>>,
            n,
            Mediana       = com_virgula(mediana, <<CASAS>>),
            `Q1 a Q3`     = paste(com_virgula(q1, <<CASAS>>), \"a\", com_virgula(q3, <<CASAS>>)),
            `Posto médio` = com_virgula(posto_medio))

# 3. A tabela no tema escolhido, com a letra das comparações sobrescrita ao
#    posto médio: condições com a mesma letra não diferem.
tabela |>
  <<TEMA>> |>
  compose(j     = \"Posto médio\",
          value = as_paragraph(`Posto médio`, as_sup(<<RESULTADO>>$resumo$letra))) <<NOTA>>"


# Exibição no console ----------------------------------------------------------

# O relatório no console do Friedman.
imprimir_friedman <- function(x) {
  teste <- x$teste

  cat("\nComparação de medianas em medidas repetidas:", x$nomes$rotulo_resposta, "por",
      x$nomes$rotulo_grupos, "\n")
  imprimir_individuos(x)

  cat("\n# Resumo das condições\n")
  print(x$resumo)

  cat("\n# Friedman\n")
  cat("X²(", teste$gl, ") = ", formatar_numero(teste$x2), "; ",
      formatar_p(teste$p, no_texto = TRUE), ": ",
      sub("os grupos", "as condições", concluir_medianas(teste$p, x$nomes$confianca)), "\n", sep = "")

  cat("\n# O que conferir\n")
  print(x$pressupostos)

  cat("\n# Comparações dos postos médios (p ajustado por ", nome_do_ajuste(x), ")\n", sep = "")
  print(x$pares)

  cat("\nPartes do resultado: $resumo $teste $pressupostos $pares $amostra $incompletos $dados\n")
}
