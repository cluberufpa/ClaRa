# =============================================================================
#  ClaRa: comparar grupos por várias variáveis, a PERMANOVA
# =============================================================================
#
#  Os grupos diferem quando se olham todas as variáveis juntas? É a ANOVA de um
#  fator em que a resposta são muitas colunas: as medidas do corpo, os ácidos
#  graxos, a abundância de cada espécie. No lugar dos desvios de uma média, a
#  conta usa as distâncias entre as observações, e o p sai de permutações: os
#  grupos são sorteados de novo entre as observações, muitas vezes.
#
#  Três cuidados que o resultado põe sempre à vista:
#
#  - o teste reage à posição dos grupos e também ao espalhamento deles; por isso
#    a dispersão é testada junto;
#  - só se pode sortear o que é independente: subamostras do mesmo tanque ou
#    local viram uma linha por unidade, com unidade = ;
#  - com poucas observações, há poucos sorteios possíveis, e o p não desce.
#
#  As distâncias e o mapa vêm de clara_escalonamentos.R; a figura, de
#  grafico_semelhancas(), e a da dispersão, de grafico_boxplot().
# =============================================================================


# As conferências --------------------------------------------------------------

conferir_permanova <- function(dados, variaveis, coluna_grupos, coluna_unidade, distancia, padronizar,
                               transformar, permutacoes, semente) {
  if (is.null(coluna_grupos)) {
    stop("Diga a coluna dos grupos, como grupos = forma.", call. = FALSE)
  }
  if (is.null(permutacoes)) {
    stop("Escreva quantas permutações fazer, como permutacoes = 999: elas dão o p.", call. = FALSE)
  }
  if (!numero_inteiro(permutacoes) || permutacoes < 99 || permutacoes > 99999) {
    stop("permutacoes aceita um número inteiro de 99 a 99999, como 999.", call. = FALSE)
  }
  if (is.null(semente)) {
    stop("Escreva a semente do sorteio, como semente = 1: com ela, a conta se repete igual.", call. = FALSE)
  }
  if (!numero_inteiro(semente)) stop("semente aceita um número inteiro, como 1.", call. = FALSE)

  if (!is.data.frame(dados)) stop("dados precisa ser uma tabela.", call. = FALSE)
  colunas <- c(coluna_grupos, coluna_unidade)
  faltam  <- setdiff(colunas, names(dados))
  if (length(faltam)) stop("Coluna não encontrada nos dados: ", toString(faltam), ".", call. = FALSE)
  if (any(make.names(colunas) != colunas)) {
    stop("Use nomes de coluna sem espaços nem símbolos, como id_tanque. Renomeie com rename().", call. = FALSE)
  }
  if (any(is.element(colunas, variaveis)) || anyDuplicated(colunas)) {
    stop("Os grupos e a unidade precisam de colunas próprias, fora de variaveis.", call. = FALSE)
  }
  reservados <- intersect(c(colunas, variaveis), c("subamostras", "distancia_ao_centro", "linha_da_base"))
  if (length(reservados)) {
    stop("A ClaRa usa o nome ", reservados[1], " na análise. Renomeie essa coluna com rename().", call. = FALSE)
  }

  validas <- dados[stats::complete.cases(dados[colunas]), , drop = FALSE]
  conferir_colunas_semelhancas(validas, variaveis, "permanova", de_especies(distancia))
  validas <- validas[stats::complete.cases(validas[variaveis]), , drop = FALSE]
  grupo   <- as.character(validas[[coluna_grupos]])

  # Com a unidade, a conferência é nas médias por unidade.
  if (!is.null(coluna_unidade)) {
    unidade   <- as.character(validas[[coluna_unidade]])
    vezes     <- table(unidade, grupo)
    em_varios <- rownames(vezes)[rowSums(vezes > 0) > 1]
    if (length(em_varios)) {
      stop("Há unidade em mais de um grupo (", toString(utils::head(em_varios, 3)), if (length(em_varios) > 3) "...",
           "). Se são unidades diferentes com o mesmo código, crie um código único, com mutate() e paste(). Se a ",
           "mesma unidade passou por vários grupos, são medidas repetidas ou blocos: o sorteio teria de ser ",
           "dentro de cada unidade, e a ClaRa ainda não o faz.", call. = FALSE)
    }
    if (all(vezes <= 1)) {
      stop("Cada unidade tem uma linha só: não há subamostras. Tire unidade =.", call. = FALSE)
    }
    primeira <- !duplicated(unidade)
    medias   <- as.data.frame(rowsum(as.matrix(validas[variaveis]), unidade, reorder = FALSE) /
                                as.vector(table(unidade)[unique(unidade)]))
    grupo    <- grupo[primeira]
    validas  <- medias
  }
  conferir_distancia(validas, variaveis, distancia, padronizar, transformar)
  if (nrow(validas) > 2000) {
    stop("São ", nrow(validas), " linhas, e a PERMANOVA compara cada par: acima de 2000, fica muito lenta. ",
         "Linhas do mesmo local, tanque ou lance são subamostras: diga qual é a unidade, com unidade =.",
         call. = FALSE)
  }
  por_grupo <- table(grupo)
  if (length(por_grupo) < 2) stop("A comparação precisa de pelo menos dois grupos com dados.", call. = FALSE)
  if (length(por_grupo) > 20) {
    stop("A coluna ", coluna_grupos, " tem ", length(por_grupo), " grupos, mais que os 20 que cabem numa ",
         "comparação. Se é uma medida, e não um grupo, use-a em outra análise.", call. = FALSE)
  }
  sozinhos <- names(por_grupo)[por_grupo < 2]
  if (length(sozinhos)) {
    stop("Só há uma ", if (is.null(coluna_unidade)) "observação" else "unidade", " em: ", toString(sozinhos),
         ". Cada grupo precisa de pelo menos 2, para mostrar quanto elas variam. ",
         if (is.null(coluna_unidade)) "Tire esse grupo, com filter(), ou junte-o a outro." else
           "Muitas subamostras da mesma unidade não substituem outra unidade.", call. = FALSE)
  }
  if (all(stats::dist(as.matrix(validas[variaveis])) == 0)) {
    stop("Todas as observações são iguais.", call. = FALSE)
  }
  # As amostras têm espécies diferentes? Sem isso, não há o que comparar pela
  # presença.
  presenca <- as.matrix(validas[variaveis]) > 0
  any(presenca != presenca[rep(1, nrow(presenca)), ])
}


# A receita --------------------------------------------------------------------

receitas_medias$permanova <- '
<<TRECHO_DADOS>>

<<TRECHO_DISTANCIA>>

# 3. A PERMANOVA. As distâncias se repartem como na ANOVA: entre os grupos e
#    dentro deles. O F compara as duas partes, e o R² é a parte dos grupos. O p
#    vem de sortear os grupos entre as observações, <<PERMUTACOES>> vezes: é a parte
#    dos sorteios com um F tão grande quanto o dos dados (contados entre eles).
#    set.seed() repete o sorteio.
testar <- function(d, grupo) {
  set.seed(<<SEMENTE>>)
  suppressMessages(adonis2(d ~ grupo, permutations = <<PERMUTACOES>>))
}
modelo <- testar(distancias, dados_analise$<<GRUPOS>>)
permanova <- tibble(
  fonte = c("<<GRUPOS>>", "Resíduos", "Total"),
  gl    = modelo$Df,
  sq    = modelo$SumOfSqs,
  r2    = modelo$R2,
  f     = modelo$F,
  p     = modelo[["Pr(>F)"]]
)

# 4. O espalhamento. A PERMANOVA também reage a grupos que se espalham de modo
#    diferente. Aqui, a distância de cada observação ao centro do seu grupo (a
#    mediana espacial) é comparada entre os grupos, também com permutações.
#    O aviso calado é o das distâncias que não cabem num espaço em linha reta.
espalhar <- function(d, grupo) suppressWarnings(betadisper(d, grupo))
testar_dispersao <- function(espalhado) {
  set.seed(<<SEMENTE>>)
  suppressMessages(permutest(espalhado, permutations = <<PERMUTACOES>>))$tab
}
espalhado   <- espalhar(distancias, dados_analise$<<GRUPOS>>)
teste_disp  <- testar_dispersao(espalhado)
dispersao   <- tibble(
  fonte = c("<<GRUPOS>>", "Resíduos"),
  gl    = teste_disp$Df,
  sq    = teste_disp[["Sum Sq"]],
  f     = teste_disp$F,
  p     = teste_disp[["Pr(>F)"]]
)
dados_analise$distancia_ao_centro <- unname(espalhado$distances)

# As duas respostas juntas.
difere    <- permanova$p[1] < <<ALFA>>
espalha   <- dispersao$p[1] < <<ALFA>>
conclusao <- case_when(difere & !espalha ~ "posicao",
                       difere & espalha  ~ "posicao_ou_espalhamento",
                       espalha           ~ "so_espalhamento",
                       .default          = "sem_evidencia")

# 5. Cada observação está mais perto do centro do seu grupo ou do de outro? Na
#    conta do próprio grupo, ela fica de fora, para não puxar o centro.
quadrados <- as.matrix(distancias)^2
ao_centro_de <- function(i, qual) {
  outros <- setdiff(which(dados_analise$<<GRUPOS>> == qual), i)
  mean(quadrados[i, outros]) - mean(quadrados[outros, outros]) / 2
}
nomes_grupos <- levels(dados_analise$<<GRUPOS>>)
mais_perto <- vapply(seq_len(nrow(dados_analise)), function(i) {
  nomes_grupos[which.min(vapply(nomes_grupos, ao_centro_de, numeric(1), i = i))]
}, character(1))

# 6. Os pares de grupos: uma PERMANOVA para cada um, com o p corrigido pelo
#    número de pares. p_minimo é o menor p corrigido que o par poderia ter: com
#    poucas observações, há poucos sorteios diferentes.
comparar_par <- function(par) {
  quem    <- dados_analise$<<GRUPOS>> %in% par
  n       <- table(factor(dados_analise$<<GRUPOS>>[quem], levels = par))
  teste   <- testar(as.dist(as.matrix(distancias)[quem, quem]), droplevels(dados_analise$<<GRUPOS>>[quem]))
  sorteios <- choose(sum(n), n[[1]]) / if (n[[1]] == n[[2]]) 2 else 1
  tibble(grupo_1 = par[1], grupo_2 = par[2], comparacao = paste(par, collapse = " × "),
         f = teste$F[1], r2 = teste$R2[1], p = teste[["Pr(>F)"]][1],
         p_minimo = max(1 / sorteios, 1 / (<<PERMUTACOES>> + 1)))
}
pares <- bind_rows(combn(nomes_grupos, 2, comparar_par, simplify = FALSE)) |>
  mutate(p_ajustado = p.adjust(p, method = "<<AJUSTE_R>>"),
         p_minimo   = p.adjust(p_minimo, method = "<<AJUSTE_R>>"))

# Letras: grupos com a mesma letra não diferiram.
matriz_p <- matrix(1, length(nomes_grupos), length(nomes_grupos), dimnames = list(nomes_grupos, nomes_grupos))
matriz_p[cbind(pares$grupo_1, pares$grupo_2)] <- pares$p_ajustado
matriz_p[cbind(pares$grupo_2, pares$grupo_1)] <- pares$p_ajustado
letras <- multcompLetters(matriz_p, threshold = <<ALFA>>)$Letters

resumo <- dados_analise |>
  mutate(no_seu = mais_perto == <<GRUPOS>>) |>
  summarise(
    n                   = n(),<<SUBAMOSTRAS_NO_RESUMO>>
    distancia_ao_centro = mean(distancia_ao_centro),
    perto_do_seu        = 100 * mean(no_seu),
    .by = <<GRUPOS>>
  ) |>
  arrange(<<GRUPOS>>) |>
  mutate(letra = unname(letras[as.character(<<GRUPOS>>)]))

# 7. Outras escolhas mudariam a conclusão?
seguir <- function(caminho, d, grupo) {
  teste <- testar(d, grupo)
  tibble(caminho, n = length(grupo), f = teste$F[1], r2 = teste$R2[1], p = teste[["Pr(>F)"]][1],
         p_dispersao = testar_dispersao(espalhar(d, grupo))[["Pr(>F)"]][1])
}
<<SO_COM_VALOR>>
caminhos <- bind_rows(
  tibble(caminho = "<<ESTA>>", n = nrow(dados_analise),
         f = permanova$f[1], r2 = permanova$r2[1], p = permanova$p[1], p_dispersao = dispersao$p[1]),
  <<OUTROS_CAMINHOS>>
)

<<TRECHO_PCOA>>

<<TRECHO_VARIAVEIS>>

# 10. Cada variável. separacao: a parte da variação dela que está entre os
#     grupos, em %. Ajuda a ler o mapa, e não é um teste.
variaveis <- tibble(
  variavel  = factor(names(medidas), levels = names(medidas)),
  faltantes = vapply(<<DADOS>>[names(medidas)], function(x) sum(is.na(x)), integer(1), USE.NAMES = FALSE),
  separacao = apply(na_escala, 2, function(x) {
    if (var(x) == 0) 0 else 100 * var(ave(x, dados_analise$<<GRUPOS>>)) / var(x)
  })
)

# 11. O que conferir antes de concluir.
razao_n   <- max(resumo$n) / min(resumo$n)
razao_esp <- max(resumo$distancia_ao_centro) / min(resumo$distancia_ao_centro)
no_lugar  <- 100 * mean(mais_perto == dados_analise$<<GRUPOS>>)
presos    <- sum(pares$p_minimo >= <<ALFA>>)
verificacoes <- tibble(
  verificacao = c("maior grupo dividido pelo menor", "maior espalhamento dividido pelo menor",
                  "observações mais perto do centro do seu grupo (%)", "pares em que o p não pode ficar abaixo de <<ALFA_TEXTO>>"),
  valor   = c(razao_n, razao_esp, no_lugar, presos),
  leitura = c(
    if_else(razao_n <= 1.5, "tamanhos parecidos: o teste aguenta espalhamentos diferentes",
            "tamanhos diferentes: o teste sofre mais com espalhamentos diferentes"),
    if (espalha) "os grupos se espalham de modo diferente" else "sem evidência de espalhamentos diferentes",
    paste0("ao acaso, seriam cerca de ", round(100 / length(nomes_grupos)), "%"),
    if_else(presos == 0, "nenhum", "há poucas observações para tantos sorteios")
  )
)

# 12. Tudo junto, numa lista com partes nomeadas.
list(
  resumo       = resumo,
  permanova    = permanova,
  dispersao    = dispersao,
  conclusao    = conclusao,
  pares        = pares,
  caminhos     = caminhos,
  variaveis    = variaveis,
  verificacoes = verificacoes,
  variancia    = variancia,
  cargas       = cargas,
  escores      = as_tibble(escores),
  amostra      = amostra,
  dados        = dados_analise,
  distancias   = distancias,
  modelo       = modelo
)
'

# As linhas da análise: uma por observação, ou uma por unidade.
trechos_dados_permanova <- list(sem_unidade = '
# 1. As observações com grupo e com todas as variáveis.
dados_analise <- <<DADOS>> |>
  as_tibble() |>
  mutate(linha_da_base = row_number()) |>
  filter(!is.na(<<GRUPOS>>), !if_any(<<VARIAVEIS>>, is.na)) |>
  mutate(<<GRUPOS>> = factor(<<GRUPOS>>)) |>
  droplevels()
medidas <- dados_analise |>
  select(<<VARIAVEIS>>)
amostra <- tibble(
  total     = nrow(<<DADOS>>),
  usadas    = nrow(dados_analise),
  excluidas = total - usadas
)
', com_unidade = '
# 1. As linhas com grupo, unidade e todas as variáveis. Cada linha é uma
#    subamostra; quem foi sorteado, ou escolhido, foi a unidade (<<UNIDADE>>).
subamostras <- <<DADOS>> |>
  as_tibble() |>
  filter(!is.na(<<GRUPOS>>), !is.na(<<UNIDADE>>), !if_any(<<VARIAVEIS>>, is.na)) |>
  mutate(<<GRUPOS>> = factor(<<GRUPOS>>)) |>
  droplevels()

# Uma linha por unidade, com a média de cada variável. São elas que se podem
# sortear entre os grupos.
dados_analise <- subamostras |>
  summarise(
    subamostras = n(),
    across(<<VARIAVEIS>>, mean),
    .by = c(<<UNIDADE>>, <<GRUPOS>>)
  )
medidas <- dados_analise |>
  select(<<VARIAVEIS>>)
amostra <- tibble(
  total     = nrow(<<DADOS>>),
  usadas    = nrow(subamostras),
  excluidas = total - usadas,
  unidades  = nrow(dados_analise)
)
')

# Os outros caminhos: outra escala, transformação ou distância; e, com
# subamostras, o erro de tratar cada linha como independente.
outros_caminhos_permanova <- function(distancia, padronizar, transformar, com_unidade, presenca_varia) {
  escala <- function(x) switch(distancia,
    euclidiana  = ,
    manhattan   = paste0("dist(", if (padronizar) "scale(" else "as.matrix(", x, "), method = \"<<DISTANCIA_R>>\")"),
    bray_curtis = paste0("vegdist(", if (transformar == "raiz") paste0("sqrt(", x, ")") else x, ", method = \"bray\")"),
    jaccard     = paste0("vegdist(", x, ", method = \"jaccard\", binary = TRUE)"))
  seguir <- function(nome, d, grupo = "dados_analise$<<GRUPOS>>") paste0("seguir(\"", nome, "\", ", d, ", ", grupo, ")")
  linhas <- switch(distancia,
    euclidiana = ,
    manhattan  = seguir(if (padronizar) "na escala original" else "padronizadas",
                        paste0("dist(", if (padronizar) "as.matrix" else "scale", "(medidas), method = \"<<DISTANCIA_R>>\")")),
    bray_curtis = c(
      if (transformar == "raiz") seguir("sem a raiz quadrada", "vegdist(medidas, method = \"bray\")") else
        seguir("com a raiz quadrada", "vegdist(sqrt(medidas), method = \"bray\")"),
      if (presenca_varia) seguir("só a presença (Jaccard)", "vegdist(medidas, method = \"jaccard\", binary = TRUE)")),
    jaccard = seguir("a abundância em raiz quadrada (Bray-Curtis)", "vegdist(sqrt(medidas), method = \"bray\")"))
  if (com_unidade) {
    linhas <- c(linhas, paste0(
      "# O erro da pseudorreplicação: cada subamostra contada como se fosse uma unidade.\n  ",
      seguir("cada linha como independente (errado)", escala(if (de_especies(distancia)) "valores_soltos" else "select(subamostras, <<VARIAVEIS>>)"),
             if (de_especies(distancia)) "com_valor$<<GRUPOS>>" else "subamostras$<<GRUPOS>>")))
  }
  paste(linhas, collapse = ",\n  ")
}

# comparar_perfis() ------------------------------------------------------------
#' Os grupos diferem quando se olham várias variáveis juntas?
#'
#' O perfil de uma observação é o conjunto das suas medidas: as do corpo, os ácidos graxos, a abundância de cada espécie. comparar_perfis() pergunta se o perfil muda de um grupo para outro, pela PERMANOVA. A conta usa as distâncias entre as observações, e o p sai de permutações, que sorteiam de novo os grupos.
#'
#' **Posição ou espalhamento?** O teste reage à posição dos grupos e também ao espalhamento deles. Por isso a dispersão é testada junto, e `$conclusao` lê as duas respostas.
#'
#' **Quem é independente?** Só se pode sortear o que é independente. Com subamostras (várias amostras do mesmo rio, vários peixes do mesmo tanque), escreva `unidade = `: cada unidade entra com a sua média, e o sorteio é das unidades. Medidas repetidas, blocos e dois fatores pedem outro sorteio, que a ClaRa ainda não faz.
#'
#' **Que distância?** `"euclidiana"` ou `"manhattan"` para medidas, com `padronizar = `; `"bray_curtis"` para abundâncias, com `transformar = `; `"jaccard"` quando só importa quem está presente.
#'
#' Com poucas observações há poucos sorteios, e o p não desce: `$pares$p_minimo` diz até onde. A figura principal é o mapa, [grafico_semelhancas()]; a do espalhamento, [grafico_boxplot()]. Para uma variável só, use [comparar_medias()].
#'
#' @param dados a tabela, com uma linha por observação
#' @param variaveis as colunas numéricas comparadas juntas, duas ou mais, como c(comprimento_mm, altura_mm); para muitas espécies com o mesmo começo de nome, starts_with("n_")
#' @param grupos a coluna que diz o grupo de cada observação
#' @param unidade a coluna da unidade independente (tanque, rio, praia), quando cada uma tem várias subamostras, uma por linha; sem ela (NULL, o padrão), cada linha é independente
#' @param distancia a distância entre as observações: "euclidiana" ou "manhattan" (medidas), "bray_curtis" (abundância de espécies) ou "jaccard" (presença e ausência); sem padrão
#' @param padronizar só com "euclidiana" ou "manhattan": TRUE dá o mesmo peso a todas as variáveis; FALSE deixa pesar mais a que varia mais; sem padrão
#' @param transformar só com "bray_curtis": "raiz" (as espécies muito abundantes pesam menos) ou "nenhuma"; sem padrão
#' @param permutacoes quantos sorteios dão o p, como 999; sem padrão
#' @param semente o número que repete o sorteio igual, como 1; sem padrão
#' @param ajuste_p a correção do p dos pares: "holm" (padrão), "bonferroni" ou "bh"
#' @param rotulo_grupos como chamar os grupos nas figuras e nos textos (ex.: "Condição"); sem ele, vai o nome da coluna
#' @param rotulo_unidade como chamar a unidade nas figuras e nos textos (ex.: "Local"); sem ele, vai o nome da coluna
#' @param rotulos os nomes das variáveis nas figuras e frases, como c(altura_mm = "Altura (mm)")
#' @param confianca nível de confiança (padrão 0.95); a significância dos testes é 1 - confianca
#' @param mostrar_codigo TRUE imprime o código R antes do resultado
#'
#' @return Devolve uma lista. Cada parte se abre com $:
#'
#' - `resultado$resumo`: o n de cada grupo, a distância média ao centro, a % de observações mais perto do centro do seu grupo e a letra
#' - `resultado$permanova` e `resultado$dispersao`: o teste da posição e o do espalhamento
#' - `resultado$conclusao`: "posicao", "posicao_ou_espalhamento", "so_espalhamento" ou "sem_evidencia"
#' - `resultado$pares`: uma PERMANOVA por par, com o p corrigido e o menor p possível
#' - `resultado$caminhos`: a conclusão com outra escala, transformação ou distância
#' - `resultado$variaveis`: a parte da variação de cada variável que está entre os grupos
#' - `resultado$amostra` e `resultado$dados`: as observações usadas
#'
#' @examples
#' # As cinco populações de barbos têm o mesmo corpo?
#' resultado <- morfometria_barbo |>
#'   comparar_perfis(variaveis     = c(comprimento_cabeca, altura_maxima_corpo,
#'                                     diametro_horizontal_olho),
#'                   grupos        = populacao,
#'                   distancia     = "euclidiana",
#'                   padronizar    = TRUE,
#'                   permutacoes   = 199,
#'                   semente       = 1,
#'                   rotulo_grupos = "População")
#' resultado
#'
#' resultado |>
#'   grafico_semelhancas()
#'
#' @concept Comparar perfis
#' @export
comparar_perfis <- function(dados,
                            variaveis,
                            grupos         = NULL,
                            unidade        = NULL,
                            distancia      = NULL,
                            padronizar     = NULL,
                            transformar    = NULL,
                            permutacoes    = NULL,
                            semente        = NULL,
                            ajuste_p       = c("holm", "bonferroni", "bh"),
                            rotulo_grupos  = NULL,
                            rotulo_unidade = NULL,
                            rotulos        = NULL,
                            confianca      = 0.95,
                            mostrar_codigo = FALSE) {

  # Guardamos os nomes como o aluno os escreveu.
  nome_dados <- nome_do_objeto(substitute(dados), padrao = "dados")
  if (missing(variaveis)) {
    stop("Diga as variáveis, duas ou mais, como variaveis = c(comprimento_mm, altura_mm). Para uma só, use ",
         "comparar_medias().", call. = FALSE)
  }
  variaveis      <- nomes_das_colunas(substitute(variaveis), "variaveis", dados)
  coluna_grupos  <- coluna_opcional(rlang::enquo(grupos))
  coluna_unidade <- coluna_opcional(rlang::enquo(unidade))
  if (!is.null(rotulo_unidade) && is.null(coluna_unidade)) {
    stop("rotulo_unidade só vale com unidade =, a coluna da unidade independente.", call. = FALSE)
  }
  conferir_rotulo(rotulo_grupos, "rotulo_grupos")
  conferir_rotulo(rotulo_unidade, "rotulo_unidade")
  conferir_sim_ou_nao(mostrar_codigo, "mostrar_codigo")
  presenca_varia <- conferir_permanova(dados, variaveis, coluna_grupos, coluna_unidade, distancia, padronizar,
                                       transformar, permutacoes, semente)
  ajuste_p    <- if (identical(ajuste_p, names(ajustes_p_r))) "holm" else
    escolher_opcao(ajuste_p, names(ajustes_p_r), "ajuste_p")
  rotulos     <- completar_rotulos(rotulos, variaveis)
  padronizar  <- !de_especies(distancia) && padronizar
  com_unidade <- !is.null(coluna_unidade)
  inteiro     <- function(x) format(x, scientific = FALSE, trim = TRUE)

  receita <- preencher_receita(receitas_medias$permanova, list(
    TRECHO_DADOS     = trechos_dados_permanova[[if (com_unidade) "com_unidade" else "sem_unidade"]],
    TRECHO_DISTANCIA = trecho_distancia(distancia, padronizar, transformar),
    TRECHO_PCOA      = trecho_pcoa,
    TRECHO_VARIAVEIS = trecho_variaveis_no_mapa,
    OUTROS_CAMINHOS  = outros_caminhos_permanova(distancia, padronizar, transformar, com_unidade, presenca_varia),
    # Entre duas subamostras vazias, a distância não existe.
    SO_COM_VALOR     = if (com_unidade && de_especies(distancia)) "
# As subamostras sem espécie nenhuma ficam fora da conta por linha.
com_valor      <- filter(subamostras, if_any(<<VARIAVEIS>>, ~ .x > 0))
valores_soltos <- select(com_valor, <<VARIAVEIS>>)" else "",
    ESTA             = if (com_unidade) "esta análise (uma linha por unidade)" else "esta análise",
    SUBAMOSTRAS_NO_RESUMO = if (com_unidade) "\n    subamostras         = sum(subamostras)," else ""
  ))
  # trimws() de preencher_receita() tira a quebra antes de subamostras.
  receita <- gsub("n(),subamostras", "n(),\n    subamostras", receita, fixed = TRUE)
  resultado <- executar_receita(
    receita = preencher_receita(numerar_passos(receita), list(
      DADOS       = nome_dados,
      VARIAVEIS   = escrever_colunas(variaveis),
      GRUPOS      = coluna_grupos,
      UNIDADE     = coluna_unidade,
      DISTANCIA_R = distancias_clara[[distancia]][["r"]],
      PERMUTACOES = inteiro(permutacoes),
      SEMENTE     = inteiro(semente),
      AJUSTE_R    = ajustes_p_r[[ajuste_p]],
      ALFA        = format(1 - confianca),
      ALFA_TEXTO  = format(1 - confianca, decimal.mark = ",")
    )),
    objetos        = rlang::set_names(list(dados), nome_dados),
    pacotes        = c("dplyr", "tidyr", "vegan", "multcompView"),
    mostrar_codigo = mostrar_codigo
  )
  resultado$nomes <- list(
    dados          = nome_dados,
    variaveis      = variaveis,
    rotulos        = rotulos,
    grupos         = coluna_grupos,
    rotulo_grupos  = ou_entao(rotulo_grupos, coluna_grupos),
    unidade        = coluna_unidade,
    rotulo_unidade = if (com_unidade) ou_entao(rotulo_unidade, coluna_unidade),
    distancia      = distancia,
    padronizar     = padronizar,
    transformar    = transformar,
    permutacoes    = permutacoes,
    semente        = semente,
    ajuste_p       = ajuste_p,
    confianca      = confianca,
    analise        = "permanova"
  )
  structure(resultado, class = "clara_permanova")
}


# As receitas da PERMANOVA para qualquer análise -------------------------------

marcadores_permanova <- function(resultado) {
  if (!inherits(resultado, "clara_permanova")) return(list())
  nomes    <- resultado$nomes
  list(
    ROTULOS               = escrever_rotulos(nomes$rotulos),
    NOME_DISTANCIA        = distancias_clara[[nomes$distancia]][["nome"]],
    COMO_ENTRARAM         = como_entraram(nomes),
    PERMUTACOES           = format(nomes$permutacoes, scientific = FALSE, trim = TRUE),
    SEMENTE               = format(nomes$semente, scientific = FALSE, trim = TRUE),
    NOME_AJUSTE           = nomes_ajuste_p[[nomes$ajuste_p]],
    ALFA                  = format(1 - nomes$confianca),
    ALFA_TEXTO            = format(1 - nomes$confianca, decimal.mark = ","),
    VARIAVEIS_OU_ESPECIES = nome_das_variaveis(nomes$distancia),
    OBSERVACOES           = if (is.null(nomes$unidade)) "observações" else "unidades"
  )
}

receitas_efeito$permanova <- '
# R²: a parte da variação das distâncias que está entre os grupos. ω²: o mesmo,
# descontado o que o acaso já daria; pode sair negativo, e então conta como 0.
partes <- <<RESULTADO>>$permanova
qm_residuo <- partes$sq[2] / partes$gl[2]
tibble(
  medida = c("R²", "ω²"),
  valor  = c(partes$r2[1],
             max(0, (partes$sq[1] - partes$gl[1] * qm_residuo) / (partes$sq[3] + qm_residuo))),
  leitura = paste0("os grupos respondem por ", formatC(100 * valor, format = "f", digits = 0),
                   "% da variação das distâncias", c("", ", descontado o acaso"))
)'

receitas_textos$permanova <- '
# 1. Números com vírgula decimal, e o que se repete nas frases.
com_virgula <- function(x, casas = <<CASAS>>) {
  formatC(x, format = "f", digits = casas, decimal.mark = ",")
}
texto_p <- function(p) if_else(p < 0.001, "*p* < 0,001", paste0("*p* = ", com_virgula(p, 3)))
juntar  <- function(x) str_flatten_comma(x, last = " e ")

# 2. As peças do resultado que as frases usam.
rotulos   <- <<ROTULOS>>
amostra   <- <<RESULTADO>>$amostra
resumo    <- <<RESULTADO>>$resumo |>
  mutate(grupo = as.character(<<GRUPOS>>))
teste     <- <<RESULTADO>>$permanova
dispersao <- <<RESULTADO>>$dispersao
conclusao <- <<RESULTADO>>$conclusao
pares     <- <<RESULTADO>>$pares
caminhos  <- <<RESULTADO>>$caminhos
variaveis <- <<RESULTADO>>$variaveis |>
  mutate(rotulo = rotulos[as.character(variavel)])
verificacoes <- <<RESULTADO>>$verificacoes
razao_n   <- verificacoes$valor[1]
no_lugar  <- verificacoes$valor[3]
com_unidade <- "unidades" %in% names(amostra)
difere    <- teste$p[1] < <<ALFA>>

# 3. A amostra e a conta.
texto_amostra <- paste0(
  "Foram comparados ", nrow(resumo), " grupos (<<ROTULO_GRUPOS>>) por ", nrow(variaveis), " <<VARIAVEIS_OU_ESPECIES>>, ",
  "<<COMO_ENTRARAM>>, pela <<NOME_DISTANCIA>>, com ", sum(resumo$n), " <<OBSERVACOES>>: ",
  juntar(paste0(resumo$grupo, " (", resumo$n, ")")), ".",
  if (com_unidade) {
    paste0(" Cada unidade (<<ROTULO_UNIDADE>>) entrou com a média das suas subamostras, ", amostra$usadas, " ao todo.")
  },
  if (amostra$excluidas > 0) {
    paste0(" Das ", amostra$total, " linhas da base, ", amostra$excluidas,
           if_else(amostra$excluidas == 1, " ficou", " ficaram"), " de fora por falta de algum valor.")
  }
)

# 4. O teste e o tamanho do efeito.
texto_teste <- paste0(
  if (difere) "Os grupos diferiram" else "Não houve evidência de diferença entre os grupos",
  " (PERMANOVA; *F*(", teste$gl[1], ", ", teste$gl[2], ") = ", com_virgula(teste$f[1]), "; R² = ",
  com_virgula(teste$r2[1]), "; ", texto_p(teste$p[1]), "; <<PERMUTACOES>> permutações)."
)
texto_efeito <- paste0("Os grupos respondem por ", com_virgula(100 * teste$r2[1], 0),
                       "% da variação das distâncias entre as <<OBSERVACOES>>.")

# 5. O espalhamento, que o teste mistura com a posição.
mais_espalhado <- resumo$grupo[which.max(resumo$distancia_ao_centro)]
texto_dispersao <- paste0(
  if (dispersao$p[1] < <<ALFA>>) {
    paste0("O espalhamento em torno do centro diferiu entre os grupos, maior em ", mais_espalhado)
  } else {
    "Não houve evidência de espalhamentos diferentes entre os grupos"
  },
  " (dispersão multivariada; *F*(", dispersao$gl[1], ", ", dispersao$gl[2], ") = ", com_virgula(dispersao$f[1]), "; ",
  texto_p(dispersao$p[1]), ")."
)
sentido <- if (n_distinct(resumo$n) == 1) NA else cor(resumo$n, resumo$distancia_ao_centro)
texto_conclusao <- switch(conclusao,
  posicao = "Como os grupos se espalham de modo parecido, a diferença é de posição: a composição média muda de um grupo para outro.",
  posicao_ou_espalhamento = paste0(
    "Os dois testes foram significativos: a diferença pode ser de posição, de espalhamento ou das duas. ",
    if (razao_n <= 1.5) {
      "Com grupos de tamanhos parecidos, a PERMANOVA aguenta bem espalhamentos diferentes, o que aponta para a posição. "
    } else if (!is.na(sentido) && sentido < 0) {
      "Aqui, os grupos menores tendem a ser os mais espalhados, o que faz o *p* da PERMANOVA sair menor do que devia: leia com cautela. "
    } else {
      "Aqui, os grupos maiores tendem a ser os mais espalhados, o que torna a PERMANOVA mais exigente, e não menos. "
    },
    com_virgula(no_lugar, 0), "% das <<OBSERVACOES>> estão mais perto do centro do seu grupo que do de outro (ao acaso, cerca de ",
    com_virgula(100 / nrow(resumo), 0), "%). Veja no mapa se os centros se separam."),
  so_espalhamento = "Os grupos não diferiram na posição, mas no espalhamento: um grupo varia mais que outro em torno de um centro parecido.",
  sem_evidencia = "Nem a posição nem o espalhamento mostraram diferença; com poucas <<OBSERVACOES>>, isso não prova que os grupos são iguais."
)

# 6. Os pares.
diferentes <- pares |> filter(p_ajustado < <<ALFA>>)
iguais     <- pares |> filter(p_ajustado >= <<ALFA>>)
presos     <- pares |> filter(p_minimo >= <<ALFA>>)
listar <- function(x) {
  itens <- paste0(x$comparacao, " (", vapply(x$p_ajustado, texto_p, character(1)), ")")
  if (length(itens) > 6) paste0(juntar(c(head(itens, 5), paste("mais", length(itens) - 5, "pares")))) else juntar(itens)
}
texto_comparacoes <- if (nrow(resumo) == 2) "" else if (!difere) {
  "Sem diferença no teste geral, os pares não se interpretam."
} else {
  paste0("Nos pares, com o *p* corrigido por <<NOME_AJUSTE>>, ",
         if (nrow(iguais) == 0) paste0("todos diferiram: ", listar(diferentes)) else
           if (nrow(diferentes) == 0) paste0("não houve evidência de diferença em nenhum: ", listar(iguais)) else
             paste0("diferiram ", listar(diferentes), "; não diferiram ", listar(iguais)), ".")
}

# 7. As variáveis que mais acompanham os grupos.
mais_separam <- variaveis |> arrange(desc(separacao)) |> head(3)
texto_variaveis <- paste0(
  "As <<VARIAVEIS_OU_ESPECIES>> que mais acompanham os grupos são ",
  juntar(paste0(mais_separam$rotulo, " (", com_virgula(mais_separam$separacao, 0), "%)")),
  "; entre parênteses, a parte da variação de cada uma que está entre os grupos, sem teste."
)

# 8. As outras escolhas. A linha da pseudorreplicação é lida à parte.
errada   <- caminhos |> filter(str_detect(caminho, "errado"))
validos  <- caminhos |> slice(-1) |> filter(!str_detect(caminho, "errado"))
contar_caminho <- function(x) paste0(x$caminho, ", R² = ", com_virgula(x$r2), " e ", texto_p(x$p))
mudam    <- any((validos$p < <<ALFA>>) != difere)
texto_caminhos <- paste0(
  "Com outra escolha: ", paste(contar_caminho(validos), collapse = "; "), ". ",
  if (mudam) "A conclusão depende da escolha: justifique a que foi usada." else "A conclusão é a mesma."
)
texto_pseudorreplicacao <- if (nrow(errada) == 0) "" else {
  paste0("Se cada linha fosse tratada como independente, seriam ", errada$n, " observações no lugar de ", sum(resumo$n),
         ", com ", texto_p(errada$p), ": um resultado que não vale, porque subamostras da mesma unidade se parecem.")
}

# 9. Os alertas.
alertas <- c(
  if (nrow(presos) > 0 && nrow(resumo) > 2) {
    paste0(if (nrow(presos) > 4) paste("Em", nrow(presos), "dos", nrow(pares), "pares") else paste("Em", juntar(presos$comparacao)), ", há tão poucas <<OBSERVACOES>> que o *p* corrigido não poderia ficar abaixo de <<ALFA_TEXTO>>: ",
           "não achar diferença nesses pares não quer dizer que os grupos sejam iguais. Vale o teste geral.")
  },
  if (nrow(presos) > 0 && nrow(resumo) == 2) {
    "Há tão poucas <<OBSERVACOES>> que nenhum sorteio daria *p* abaixo de <<ALFA_TEXTO>>: este teste não poderia achar diferença."
  },
  if (min(resumo$n) < 5) {
    paste0("O menor grupo tem ", min(resumo$n), " <<OBSERVACOES>>: o teste enxerga só diferenças grandes, e o espalhamento é mal medido.")
  },
  if (conclusao == "posicao_ou_espalhamento" && razao_n > 1.5 && !is.na(sentido) && sentido < 0) {
    "Os grupos menores são os mais espalhados: o *p* da PERMANOVA pode estar menor do que devia."
  }
)
texto_alerta <- paste(alertas, collapse = " ")

# 10. O que o teste supõe, a síntese e as notas.
texto_limites <- paste("A PERMANOVA não supõe distribuição normal, mas supõe <<OBSERVACOES>> independentes: linhas do mesmo",
                       "tanque, local ou indivíduo são subamostras, e não réplicas. Ela diz que os grupos diferem no",
                       "conjunto, e não em qual variável.")
texto_sintese <- paste0(
  switch(conclusao,
         posicao = "Os grupos diferiram no conjunto das <<VARIAVEIS_OU_ESPECIES>>",
         posicao_ou_espalhamento = "Os grupos diferiram, na posição, no espalhamento ou nos dois",
         so_espalhamento = "Os grupos diferiram só no espalhamento",
         sem_evidencia = "Não houve evidência de diferença entre os grupos"),
  " (R² = ", com_virgula(teste$r2[1]), "; ", texto_p(teste$p[1]), ")."
)
texto_nota_teste <- paste0(
  "PERMANOVA (<<NOME_DISTANCIA>>, <<PERMUTACOES>> permutações, semente <<SEMENTE>>). Dispersão: compara a distância de cada ",
  if (com_unidade) "unidade" else "observação", " ao centro do seu grupo."
)
texto_nota_tabela <- paste0(
  "Distância ao centro: a média, até o centro do próprio grupo; quanto maior, mais espalhado. Mais perto do seu: parte das ",
  "<<OBSERVACOES>> cujo centro mais próximo é o do seu grupo. Grupos com a mesma letra não diferem (pares por PERMANOVA, p corrigido por <<NOME_AJUSTE>>)."
)
texto_legenda_figura <- paste0(
  "Mapa (PCoA) das <<OBSERVACOES>> pela <<NOME_DISTANCIA>> (*n* = ", sum(resumo$n), "). As cores são os grupos, o contorno é a volta dos ",
  "pontos de cada um, e o nome, quando há, está no centro. Nos eixos, a porcentagem da variação das distâncias. As setas, quando há, ",
  "apontam para onde cada uma das <<VARIAVEIS_OU_ESPECIES>> aumenta."
)

# 11. Todas as frases, numa lista com partes nomeadas.
list(
  amostra           = texto_amostra,
  teste             = texto_teste,
  efeito            = texto_efeito,
  dispersao         = texto_dispersao,
  conclusao         = texto_conclusao,
  comparacoes       = texto_comparacoes,
  variaveis         = texto_variaveis,
  caminhos          = texto_caminhos,
  pseudorreplicacao = texto_pseudorreplicacao,
  alerta            = texto_alerta,
  limites           = texto_limites,
  sintese           = texto_sintese,
  nota_teste        = texto_nota_teste,
  nota_tabela       = texto_nota_tabela,
  legenda_figura    = texto_legenda_figura
) |>
  lapply(as.character)
'

receitas_tabela_teste$permanova <- '<<NUMEROS>>

# 2. A PERMANOVA e, embaixo, o teste do espalhamento.
posicao <- <<RESULTADO>>$permanova |>
  transmute(
    Fonte = c("<<ROTULO_GRUPOS>>", "Resíduo", "Total"),
    GL    = as.character(gl),
    SQ    = com_virgula(sq, 3),
    `R²`  = com_virgula(r2, 2),
    F     = com_virgula(f, <<CASAS>>),
    p     = texto_p(p)
  )
espalhamento <- <<RESULTADO>>$dispersao |>
  transmute(
    Fonte = c("Dispersão: <<ROTULO_GRUPOS>>", "Dispersão: resíduo"),
    GL    = as.character(gl),
    SQ    = com_virgula(sq, 3),
    `R²`  = "",
    F     = com_virgula(f, <<CASAS>>),
    p     = texto_p(p)
  )

# 3. A tabela no tema escolhido, com uma linha antes da dispersão.
bind_rows(posicao, espalhamento) |>
  <<TEMA>> |>
  italic(j = c("F", "p"), part = "header") |>
  hline(i = 3) <<NOTA>>'

receitas_tabela_resumo$permanova <- function(resultado) {
  com_unidade <- !is.null(resultado$nomes$unidade)
  paste0('<<NUMEROS>>

# 2. Uma linha por grupo: o tamanho, o espalhamento e a letra dos pares.
tabela <- <<RESULTADO>>$resumo |>
  transmute(
    `<<ROTULO_GRUPOS>>` = as.character(<<GRUPOS>>),
    n,', if (com_unidade) '
    Subamostras = subamostras,', '
    `Distância ao centro`           = com_virgula(distancia_ao_centro, <<CASAS>>),
    `Mais perto do seu (%)`         = com_virgula(perto_do_seu, 0),
    `Pares`                         = letra
  )

# 3. A tabela no tema escolhido.
tabela |>
  <<TEMA>> <<NOTA>>')
}


# Exibição no console ----------------------------------------------------------

#' @export
print.clara_permanova <- function(x, ...) {
  nomes <- x$nomes
  cat("\nComparação de grupos por várias variáveis (PERMANOVA): ", nrow(x$variaveis),
      " ", nome_das_variaveis(nomes$distancia), " por ", nomes$rotulo_grupos, "\n", sep = "")
  if (is.null(nomes$unidade)) cat(nrow(x$dados), "observações") else
    cat(x$amostra$unidades, " unidades independentes (", nomes$rotulo_unidade, "), com ", x$amostra$usadas,
        " subamostras", sep = "")
  if (x$amostra$excluidas > 0) {
    cat(" (", x$amostra$excluidas, " de ", x$amostra$total, " linhas de fora, por falta de algum valor)", sep = "")
  }
  cat("; ", distancias_clara[[nomes$distancia]][["nome"]], ", ", como_entraram(nomes), "\n", sep = "")

  cat("\n# PERMANOVA (", nomes$permutacoes, " permutações): a posição\n", sep = "")
  print(x$permanova)
  cat("\n# Dispersão: o espalhamento em torno do centro de cada grupo\n")
  print(x$dispersao)
  cat("Conclusão: ", switch(x$conclusao,
    posicao                 = "os grupos diferem na posição, com espalhamentos parecidos.",
    posicao_ou_espalhamento = "os grupos diferem, na posição, no espalhamento ou nos dois; veja o mapa.",
    so_espalhamento         = "os grupos diferem no espalhamento, e não na posição.",
    sem_evidencia           = "sem evidência de diferença."), "\n", sep = "")
  cat("\n# Os grupos\n")
  print(x$resumo)
  if (nrow(x$pares) > 1) {
    cat("\n# Os pares (p corrigido por ", nomes_ajuste_p[[nomes$ajuste_p]], ")\n", sep = "")
    print(x$pares[c("comparacao", "f", "r2", "p", "p_minimo", "p_ajustado")])
  }
  cat("\n# Esta análise e os outros caminhos\n")
  print(x$caminhos)
  cat("\n# O que conferir\n")
  print(x$verificacoes)
  cat("\nAs figuras: grafico_semelhancas(), o mapa, e grafico_boxplot(), o espalhamento de cada grupo.\n")
  cat("Partes do resultado: $resumo $permanova $dispersao $conclusao $pares $caminhos $variaveis $verificacoes",
      "$variancia $cargas $escores $amostra $dados $distancias $modelo\n")
  invisible(x)
}
