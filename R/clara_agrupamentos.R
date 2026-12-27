# =============================================================================
#  ClaRa: agrupamentos (explorar_semelhancas(metodo = "hierarquico"))
# =============================================================================
#
#  Que observações se parecem a ponto de formar grupos? O agrupamento
#  hierárquico une as mais parecidas, passo a passo, até sobrar um conjunto
#  só; a árvore dessas uniões é o dendrograma, em grafico_dendrograma().
#
#  O método sempre forma grupos, mesmo quando não há nenhum. Por isso o
#  resultado traz a silhueta de 2 a 8 grupos e a que uma nuvem só, sem grupo
#  nenhum, daria. Nada aqui é teste.
#
#  Para juntar outro método que forme grupos (o k-means), troque só o trecho
#  que os forma, trecho_arvore: a silhueta, a nuvem sem grupos, o perfil, a
#  comparação com o grupo conhecido e o mapa partem de `formado` e servem a
#  qualquer um.
# =============================================================================


# As escolhas ------------------------------------------------------------------

# As distâncias e as ligações, com o nome no R e o das frases.
distancias_clara <- list(
  euclidiana = c(r = "euclidean", nome = "distância euclidiana"),
  manhattan  = c(r = "manhattan", nome = "distância de Manhattan")
)
ligacoes_clara <- list(
  ward     = c(r = "ward.D2",  nome = "ligação de Ward"),
  media    = c(r = "average",  nome = "ligação média"),
  completa = c(r = "complete", nome = "ligação completa")
)

# Confere a distância, a ligação e o número de grupos, que não têm padrão:
# mudam o resultado e por isso vão escritos.
conferir_escolhas_hierarquico <- function(distancia, ligacao, numero_grupos, usadas) {
  if (is.null(distancia)) {
    stop("Escreva a distância: distancia = \"euclidiana\" (a de todo dia, em linha reta) ou ",
         "\"manhattan\" (a soma das diferenças).", call. = FALSE)
  }
  if (is.null(ligacao)) {
    stop("Escreva a ligação, a regra que mede a distância entre dois grupos: ligacao = \"ward\" ",
         "(grupos compactos), \"media\" ou \"completa\".", call. = FALSE)
  }
  if (is.null(numero_grupos)) {
    stop("Escreva em quantos grupos cortar a árvore, como numero_grupos = 3; com 1, ela fica ",
         "inteira. Depois, veja resultado$sugestao e resultado$avaliacao.", call. = FALSE)
  }
  if (identical(ligacao, "simples") || identical(ligacao, "single")) {
    stop("A ligação simples não entra: ela encadeia as observações, e os grupos saem com quase ",
         "todas num só e as outras sozinhas. Use \"ward\", \"media\" ou \"completa\".", call. = FALSE)
  }
  escolher_opcao(distancia, names(distancias_clara), "distancia")
  escolher_opcao(ligacao, names(ligacoes_clara), "ligacao")
  if (ligacao == "ward" && distancia != "euclidiana") {
    stop("A ligação de Ward mede variância e pede a distância euclidiana. Com \"manhattan\", use ",
         "ligacao = \"media\" ou \"completa\".", call. = FALSE)
  }
  if (!numero_inteiro(numero_grupos) || numero_grupos < 1 || numero_grupos > usadas - 1) {
    stop("numero_grupos aceita um número inteiro de 1 (a árvore inteira, sem corte) a ", usadas - 1,
         ", como 3.", call. = FALSE)
  }
}


# A receita dos agrupamentos ---------------------------------------------------

# O trecho que forma os grupos: o que muda de um método para outro.
trecho_arvore <- '
# 3. A árvore. Cada observação começa sozinha; a cada passo, unem-se os dois
#    grupos mais próximos. A ligação diz como medir a distância entre grupos.
modelo <- hclust(distancias, method = "<<LIGACAO_R>>")

# Cortar a árvore dá os grupos, numerados da esquerda para a direita dela.
separar <- function(arvore, quantos) {
  grupos <- cutree(arvore, k = quantos)
  match(grupos, unique(grupos[arvore$order]))
}
formado <- separar(modelo, <<NUMERO_GRUPOS>>)
'

receita_hierarquico <- paste0('
# 1. As observações com todas as variáveis. A distância pede todas elas: a
#    linha incompleta fica de fora, e nada é estimado no lugar.
dados_analise <- <<DADOS>> |>
  as_tibble() |>
  mutate(linha_da_base = row_number()) |>
  filter(!if_any(<<VARIAVEIS>>, is.na))
medidas <- dados_analise |>
  select(<<VARIAVEIS>>)
amostra <- tibble(
  total     = nrow(<<DADOS>>),
  usadas    = nrow(dados_analise),
  excluidas = total - usadas
)

# 2. A escala das variáveis e a distância entre cada par de observações.
#    scale() desconta a média e divide pelo desvio padrão.
na_escala  <- <<ESCALA>>(medidas)
distancias <- dist(na_escala, method = "<<DISTANCIA_R>>")
', trecho_arvore, '
# 4. Quantos grupos? A silhueta de uma observação vai de -1 a 1: perto de 1,
#    ela está bem no seu grupo; perto de 0, entre dois; negativa, mais perto
#    do vizinho. A média de todas compara os cortes de 2 a 8 grupos.
opcoes  <- 2:min(8, nrow(medidas) - 1)
avaliar <- function(arvore, d) {
  vapply(opcoes, function(k) mean(silhouette(separar(arvore, k), d)[, "sil_width"]), numeric(1))
}
avaliacao <- tibble(
  numero_grupos = opcoes,
  silhueta      = avaliar(modelo, distancias),
  menor_grupo   = vapply(opcoes, function(k) min(table(separar(modelo, k))), integer(1)),
  escolhido     = numero_grupos == <<NUMERO_GRUPOS>>
)

# 5. O método forma grupos até onde não há nenhum. Que silhueta sairia de uma
#    nuvem só? Sorteamos nuvens normais com as mesmas correlações dos dados e
#    guardamos a maior silhueta de cada uma. set.seed() repete a conta igual.
#    Com mais de 500 observações, as nuvens têm 500: basta, e é mais rápido.
partes <- svd(scale(na_escala, scale = FALSE) / sqrt(nrow(na_escala) - 1))
pontos <- min(nrow(na_escala), 500)
set.seed(1)
sem_grupos <- replicate(<<SIMULACOES>>, {
  sorteio <- matrix(rnorm(pontos * length(partes$d)), nrow = pontos)
  nuvem   <- <<ESCALA>>(sorteio %*% (partes$d * t(partes$v)))
  d       <- dist(nuvem, method = "<<DISTANCIA_R>>")
  max(avaliar(hclust(d, method = "<<LIGACAO_R>>"), d))
})
sugestao <- avaliacao |>
  slice_max(silhueta, n = 1, with_ties = FALSE) |>
  transmute(
    melhor_corte  = numero_grupos,
    silhueta,
    limite_acaso  = quantile(sem_grupos, probs = 0.95, names = FALSE),
    # Só há o que cortar se a silhueta passa da nuvem e de 0,25.
    numero_grupos = if_else(silhueta > limite_acaso & silhueta > 0.25, melhor_corte, 1L)
  )

# 6. Cada observação: o grupo, a silhueta e o grupo vizinho mais próximo.
observacoes <- tibble(
  linha_da_base = dados_analise$linha_da_base,
  grupo         = formado,
  silhueta      = NA_real_,
  vizinho       = NA_integer_
)
if (<<NUMERO_GRUPOS>> > 1) {
  silhuetas <- silhouette(formado, distancias)
  observacoes <- observacoes |>
    mutate(silhueta = silhuetas[, "sil_width"], vizinho = as.integer(silhuetas[, "neighbor"]))
}
grupos <- observacoes |>
  summarise(n = n(), silhueta = mean(silhueta), .by = grupo) |>
  arrange(grupo)

# 7. O perfil: a média de cada variável em cada grupo. afastamento: quanto
#    ela fica acima ou abaixo da média geral, em desvios padrão.
perfil <- medidas |>
  mutate(grupo = formado) |>
  pivot_longer(-grupo, names_to = "variavel", values_to = "valor") |>
  mutate(variavel = factor(variavel, levels = names(medidas))) |>
  mutate(geral = mean(valor), dp_geral = sd(valor), .by = variavel) |>
  summarise(
    n           = n(),
    media       = mean(valor),
    dp          = sd(valor),
    afastamento = (media - first(geral)) / first(dp_geral),
    .by = c(variavel, grupo)
  ) |>
  arrange(variavel, grupo)

# Cada variável. separacao: a parte da variação dela que está entre os grupos,
# em %. Serve para ler o perfil, e não é um teste.
entre_si <- cor(medidas)
diag(entre_si) <- NA
variaveis <- tibble(
  variavel         = factor(names(medidas), levels = names(medidas)),
  faltantes        = vapply(<<DADOS>>[names(medidas)], function(x) sum(is.na(x)), integer(1), USE.NAMES = FALSE),
  media            = vapply(medidas, mean, numeric(1), USE.NAMES = FALSE),
  dp               = vapply(medidas, sd, numeric(1), USE.NAMES = FALSE),
  maior_correlacao = apply(abs(entre_si), 1, max, na.rm = TRUE),
  separacao        = vapply(medidas, function(x) 100 * var(ave(x, formado)) / var(x), numeric(1), USE.NAMES = FALSE)
)

# 8. A concordância entre duas divisões (índice de Rand ajustado): 1, os
#    mesmos grupos; perto de 0, o que o acaso daria.
concordar <- function(a, b) {
  pares    <- function(x) sum(choose(x, 2))
  juntos   <- pares(table(a, b))
  esperado <- pares(table(a)) * pares(table(b)) / choose(length(a), 2)
  maximo   <- (pares(table(a)) + pares(table(b))) / 2
  if (maximo == esperado) NA_real_ else (juntos - esperado) / (maximo - esperado)
}
<<TRECHO_CONHECIDO>>

# 9. Outra ligação, ou a outra escala, daria os mesmos grupos?
refazer <- function(ligacao, padronizada) {
  d      <- dist(if (padronizada) scale(medidas) else medidas, method = "<<DISTANCIA_R>>")
  arvore <- hclust(d, method = ligacao)
  tibble(
    ligacao      = c(ward.D2 = "ward", average = "media", complete = "completa")[[ligacao]],
    padronizar   = padronizada,
    cofenetica   = cor(d, cophenetic(arvore)),
    tamanhos     = toString(table(separar(arvore, <<NUMERO_GRUPOS>>))),
    concordancia = concordar(formado, separar(arvore, <<NUMERO_GRUPOS>>))
  )
}
caminhos <- bind_rows(
  lapply(<<LIGACOES_POSSIVEIS>>, refazer, padronizada = <<PADRONIZAR>>),
  refazer("<<LIGACAO_R>>", !<<PADRONIZAR>>)
)

# 10. Um mapa das mesmas variáveis: as componentes principais (PCA), com o
#     sinal fixado pela variável de maior coeficiente.
pca      <- prcomp(medidas, center = TRUE, scale. = <<PADRONIZAR>>)
quantas  <- sum(pca$sdev > 1e-8 * pca$sdev[1])
nomes_cp <- paste0("CP", seq_len(quantas))
sinal    <- apply(pca$rotation, 2, function(v) sign(v[which.max(round(abs(v), 8))]))
escores  <- sweep(pca$x, 2, sinal, "*")[, seq_len(quantas), drop = FALSE]
colnames(escores) <- nomes_cp
variancia <- tibble(
  componente = factor(nomes_cp, levels = nomes_cp),
  proporcao  = pca$sdev[seq_len(quantas)]^2 / sum(pca$sdev^2)
)
correlacoes <- cor(medidas, escores)
cargas <- as_tibble(correlacoes) |>
  mutate(variavel = factor(names(medidas), levels = names(medidas))) |>
  pivot_longer(-variavel, names_to = "componente", values_to = "correlacao") |>
  mutate(componente = factor(componente, levels = nomes_cp))

# 11. O que conferir antes de dar nome aos grupos.
cofenetica  <- cor(distancias, cophenetic(modelo))
sozinhas    <- sum(grupos$n == 1)
fora        <- 100 * mean(observacoes$silhueta < 0)
maior_r     <- max(variaveis$maior_correlacao)
razao_var   <- max(variaveis$dp)^2 / min(variaveis$dp)^2
mesmo_sinal <- max(sum(correlacoes[, 1] > 0), sum(correlacoes[, 1] < 0))
verificacoes <- tibble(
  verificacao = c("silhueta média dos grupos", "maior silhueta, de 2 a 8 grupos",
                  "maior silhueta de uma nuvem sem grupos", "grupos de uma observação só",
                  "observações mais perto de outro grupo (%)", "correlação cofenética",
                  "maior correlação entre duas variáveis", "maior variância dividida pela menor",
                  "variáveis com o mesmo sinal na CP1"),
  valor   = c(if (<<NUMERO_GRUPOS>> > 1) mean(observacoes$silhueta) else NA, sugestao$silhueta, sugestao$limite_acaso,
              sozinhas, fora, cofenetica, maior_r, razao_var, mesmo_sinal),
  leitura = c(
    case_when(is.na(valor[1])  ~ "sem corte, não há grupos para medir",
              valor[1] > 0.70  ~ "grupos bem separados",
              valor[1] > 0.50  ~ "separação razoável",
              valor[1] > 0.25  ~ "separação fraca: os grupos se encostam",
              .default         = "quase sem separação"),
    paste("com", sugestao$melhor_corte, "grupos"),
    if_else(sugestao$silhueta > sugestao$limite_acaso, "os dados passam dela",
            "os dados não passam dela: os grupos podem ser só o corte de uma nuvem"),
    if_else(sozinhas == 0, "nenhum", "confira se é erro de medida ou um caso raro"),
    case_when(is.na(fora) ~ "sem corte, não há grupos para medir", fora == 0 ~ "nenhuma",
              fora <= 10 ~ "poucas, na fronteira", .default = "muitas: a fronteira entre os grupos é incerta"),
    if_else(cofenetica >= 0.75, "a árvore respeita bem as distâncias",
            "a árvore deforma as distâncias; isso não diz se há grupos"),
    case_when(maior_r > 0.999 ~ "duas colunas dizem o mesmo e contam em dobro: deixe uma",
              maior_r > 0.95  ~ "muito alta: duas colunas dizem quase o mesmo e pesam em dobro",
              .default        = "sem colunas repetidas"),
    case_when(razao_var <= 10 ~ "variâncias parecidas",
              <<PADRONIZAR>>  ~ "muito diferentes; a padronização desconta isso",
              .default        = "muito diferentes: as de maior variância decidem os grupos"),
    if_else(mesmo_sinal == ncol(medidas), "todas crescem juntas: há um eixo geral, como o tamanho",
            "as variáveis não crescem todas juntas")
  )
)

# 12. Tudo junto, numa lista com partes nomeadas.
list(
  grupos       = grupos,
  perfil       = perfil,
  variaveis    = variaveis,
  avaliacao    = avaliacao,
  sugestao     = sugestao,
  observacoes  = observacoes,
  conhecido    = conhecido,
  concordancia = concordancia,
  caminhos     = caminhos,
  verificacoes = verificacoes,
  variancia    = variancia,
  cargas       = cargas,
  escores      = bind_cols(select(dados_analise, linha_da_base), as_tibble(escores)),
  amostra      = amostra,
  dados        = mutate(dados_analise, grupo_formado = factor(formado)),
  modelo       = modelo
)
')

# A comparação com um grupo conhecido, que não entra na conta.
trecho_conhecido <- '
# O grupo conhecido não entrou na conta: aqui só se compara com ele.
conhecido <- dados_analise |>
  mutate(formado = formado) |>
  filter(!is.na(<<CONHECIDO>>)) |>
  count(conhecido = factor(<<CONHECIDO>>), grupo = formado)
com_grupo    <- !is.na(dados_analise$<<CONHECIDO>>)
concordancia <- concordar(dados_analise$<<CONHECIDO>>[com_grupo], formado[com_grupo])
'
trecho_sem_conhecido <- '
conhecido    <- NULL
concordancia <- NA_real_
'

# Preenche e roda a receita. Chamada por explorar_semelhancas().
agrupar_hierarquico <- function(dados, nome_dados, variaveis, padronizar, distancia, ligacao,
                                numero_grupos, grupo_conhecido, simulacoes, mostrar_codigo) {
  possiveis <- ligacoes_clara
  if (distancia != "euclidiana") possiveis$ward <- NULL
  receita <- preencher_receita(receita_hierarquico, list(
    TRECHO_CONHECIDO = if (is.null(grupo_conhecido)) trecho_sem_conhecido else trecho_conhecido))
  executar_receita(
    receita = preencher_receita(receita, list(
      DADOS              = nome_dados,
      VARIAVEIS          = escrever_colunas(variaveis),
      PADRONIZAR         = padronizar,
      ESCALA             = if (padronizar) "scale" else "as.matrix",
      DISTANCIA_R        = distancias_clara[[distancia]][["r"]],
      LIGACAO_R          = ligacoes_clara[[ligacao]][["r"]],
      LIGACOES_POSSIVEIS = escrever_vetor(vapply(possiveis, `[[`, "", "r")),
      NUMERO_GRUPOS      = numero_grupos,
      CONHECIDO          = grupo_conhecido,
      SIMULACOES         = format(simulacoes, scientific = FALSE)
    )),
    objetos        = rlang::set_names(list(dados), nome_dados),
    pacotes        = c("dplyr", "tidyr", "cluster"),
    mostrar_codigo = mostrar_codigo
  )
}

# Confere o grupo conhecido: uma coluna de categorias, fora das variáveis.
conferir_grupo_conhecido <- function(dados, coluna, variaveis) {
  if (!is.element(coluna, names(dados))) {
    stop("Coluna não encontrada nos dados: ", coluna, ".", call. = FALSE)
  }
  if (make.names(coluna) != coluna) {
    stop("Use nomes de coluna sem espaços nem símbolos, como especie. Renomeie com rename().", call. = FALSE)
  }
  if (is.element(coluna, variaveis)) {
    stop("grupo_conhecido não pode estar entre as variáveis: ele serve para comparar, e não entra ",
         "na conta.", call. = FALSE)
  }
  categorias <- dplyr::n_distinct(dados[[coluna]][stats::complete.cases(dados[variaveis])], na.rm = TRUE)
  if (categorias < 2 || categorias > 20) {
    stop("grupo_conhecido pede uma coluna de 2 a 20 categorias, como a espécie; ", coluna, " tem ",
         categorias, ".", call. = FALSE)
  }
}


# As receitas dos agrupamentos para qualquer análise ---------------------------

# As frases dos agrupamentos.
receitas_textos$hierarquico <- '
# 1. Números com vírgula decimal, e o que se repete nas frases.
com_virgula <- function(x, casas = <<CASAS>>) {
  formatC(x, format = "f", digits = casas, decimal.mark = ",")
}
juntar <- function(x) str_flatten_comma(x, last = " e ")
contar <- function(n, um, varios) paste(n, if_else(n == 1, um, varios))

# 2. As peças do resultado que as frases usam.
rotulos      <- <<ROTULOS>>
amostra      <- <<RESULTADO>>$amostra
grupos       <- <<RESULTADO>>$grupos
avaliacao    <- <<RESULTADO>>$avaliacao
sugestao     <- <<RESULTADO>>$sugestao
caminhos     <- <<RESULTADO>>$caminhos
variaveis    <- <<RESULTADO>>$variaveis |>
  mutate(rotulo = rotulos[as.character(variavel)])
verificacoes <- <<RESULTADO>>$verificacoes
valor_de     <- function(qual) verificacoes$valor[verificacoes$verificacao == qual]
quantos      <- nrow(grupos)
silhueta     <- valor_de("silhueta média dos grupos")
passou       <- sugestao$silhueta > sugestao$limite_acaso

# 3. A amostra e como a árvore foi feita.
faltas <- variaveis |> filter(faltantes > 0) |> arrange(desc(faltantes)) |> head(3)
texto_amostra <- paste0(
  "O agrupamento hierárquico comparou ", amostra$usadas, " observações por ", nrow(variaveis), " variáveis, ",
  if (<<PADRONIZAR>>) "padronizadas para terem o mesmo peso" else "na escala original",
  ", com a <<NOME_DISTANCIA>> e a <<NOME_LIGACAO>>.",
  if (amostra$excluidas > 0) {
    paste0(" De ", amostra$total, " linhas da base, ",
           contar(amostra$excluidas, "ficou", "ficaram"), " de fora por falta de alguma variável; as que mais faltaram: ",
           juntar(paste0(faltas$rotulo, " (", faltas$faltantes, ")")), ".")
  }
)

# 4. Quantos grupos os dados sugerem, e quantos foram formados.
texto_quantos <- paste0(
  "De 2 a ", max(avaliacao$numero_grupos), " grupos, a maior silhueta média foi ", com_virgula(sugestao$silhueta), ", com ",
  sugestao$melhor_corte, "; uma nuvem só, sem grupos, chegaria a ", com_virgula(sugestao$limite_acaso),
  " (percentil 95 de <<SIMULACOES>> simulações). ",
  if (quantos == 1) "A árvore não foi cortada." else {
    paste0("A árvore foi cortada em ", quantos, " grupos, com silhueta média de ", com_virgula(silhueta), " (",
           case_when(!passou ~ "sem passar da nuvem", silhueta > 0.70 ~ "grupos bem separados", silhueta > 0.50 ~ "separação razoável",
                     silhueta > 0.25 ~ "separação fraca", .default = "quase sem separação"), ").")
  }
)

# 5. O tamanho dos grupos e o que os separa.
mais_separam <- variaveis |> arrange(desc(separacao)) |> head(3)
texto_grupos <- if (quantos == 1) "" else {
  paste0(if (quantos <= 8) {
           paste0("Os grupos têm, na ordem, ", juntar(grupos$n), " observações.")
         } else {
           paste0("Os grupos têm de ", min(grupos$n), " a ", max(grupos$n), " observações.")
         },
         " As variáveis que mais os separam são ",
         juntar(paste0(mais_separam$rotulo, " (", com_virgula(mais_separam$separacao, 0), "%)")),
         "; entre parênteses, a parte da variação de cada uma que está entre os grupos.")
}

# 6. O perfil de cada grupo: as variáveis que mais se afastam da média geral,
#    até três para cima e três para baixo. As frases vão até o quarto grupo.
ler_grupo <- function(qual) {
  linhas <- <<RESULTADO>>$perfil |>
    filter(grupo == qual, abs(afastamento) >= 0.5) |>
    mutate(rotulo = rotulos[as.character(variavel)]) |>
    arrange(desc(abs(afastamento)))
  if (nrow(linhas) == 0) return(paste0("O grupo ", qual, " fica perto da média em todas as variáveis."))
  listar <- function(lado) {
    paste0(juntar(head(lado$rotulo, 3)), if (nrow(lado) > 3) paste0(" (e mais ", nrow(lado) - 3, ")"))
  }
  acima  <- filter(linhas, afastamento > 0)
  abaixo <- filter(linhas, afastamento < 0)
  paste0("O grupo ", qual, " tem médias ",
         if (nrow(acima) > 0) paste0("altas em ", listar(acima)),
         if (nrow(acima) > 0 && nrow(abaixo) > 0) " e ",
         if (nrow(abaixo) > 0) paste0("baixas em ", listar(abaixo)), ".")
}
texto_perfil <- if (quantos == 1) "" else {
  paste0(paste(vapply(head(grupos$grupo, 4), ler_grupo, character(1)), collapse = " "),
         if (quantos > 4) " O perfil dos outros grupos está na tabela.")
}

# 7. O grupo conhecido, se houver: comparar não é testar.
conhecido <- <<RESULTADO>>$conhecido
texto_conhecido <- if (is.null(conhecido) || quantos == 1) "" else {
  de_quem <- function(qual) {
    linhas <- filter(conhecido, grupo == qual) |> arrange(desc(n))
    if (nrow(linhas) == 0) return(NULL)
    mais <- nrow(linhas) - 3
    lista <- paste0(head(linhas$n, 3), " de ", head(linhas$conhecido, 3))
    paste0("o grupo ", qual, " reúne ",
           juntar(if (mais > 0) c(lista, paste(sum(linhas$n[-(1:3)]), "de outras categorias")) else lista))
  }
  lidos <- unlist(lapply(head(grupos$grupo, 6), de_quem))
  paste0("Na comparação com <<ROTULO_CONHECIDO>>, fora da conta, ", paste(lidos, collapse = "; "), ".",
         if (quantos > 6) " Aqui vão os seis primeiros grupos.",
         " O índice de Rand ajustado foi ", com_virgula(<<RESULTADO>>$concordancia),
         " (1, divisões iguais; perto de 0, o que o acaso daria).") |>
    # "Gobio sp." no fim da frase daria dois pontos-finais.
    str_replace_all(fixed(".. "), ". ")
}

# 8. A árvore e as outras ligações.
texto_arvore <- paste0(
  "A correlação cofenética foi ", com_virgula(valor_de("correlação cofenética")),
  ": ela diz quanto a árvore respeita as distâncias entre as observações, e não se há grupos nem quantos."
)
nomes_ligacoes <- c(ward = "a ligação de Ward", media = "a ligação média", completa = "a ligação completa")
outras <- caminhos |>
  filter(ligacao != "<<LIGACAO>>" | padronizar != <<PADRONIZAR>>) |>
  mutate(nome = if_else(padronizar == <<PADRONIZAR>>, nomes_ligacoes[ligacao],
                        if_else(padronizar, "as variáveis padronizadas", "as variáveis na escala original")))
texto_caminhos <- if (quantos == 1) "" else {
  paste0("Com o mesmo número de grupos, a concordância (Rand ajustado) foi de ",
         juntar(paste0(com_virgula(outras$concordancia), " com ", outras$nome)), ". ",
         if (min(outras$concordancia[outras$padronizar == <<PADRONIZAR>>]) >= 0.8) {
           "Os grupos quase não dependem da ligação."
         } else {
           "Os grupos mudam com a ligação: diga qual foi usada e não os trate como definitivos."
         })
}

# 9. Os alertas: o que pede cuidado neste agrupamento.
sozinhas <- <<RESULTADO>>$observacoes |>
  filter(n() == 1, .by = grupo)
eixo_geral <- valor_de("variáveis com o mesmo sinal na CP1") == nrow(variaveis) &&
  <<RESULTADO>>$variancia$proporcao[1] > 0.5
alertas <- c(
  if (!passou || sugestao$silhueta <= 0.25) {
    paste0("Os dados não mostram grupos claros: ",
           if (passou) "a maior silhueta não passa de 0,25" else
             "a maior silhueta não passa da que uma nuvem só, sem grupos, daria",
           if (quantos > 1) ". Os grupos formados podem ser só pedaços de uma variação contínua." else ".")
  },
  if (quantos > 1 && passou && silhueta <= 0.25) {
    paste0("Neste corte, os grupos quase não se separam; o de ", sugestao$melhor_corte, " grupos separa melhor.")
  },
  if (passou && sugestao$melhor_corte == max(avaliacao$numero_grupos) && nrow(avaliacao) > 1) {
    paste0("A silhueta ainda é maior em ", sugestao$melhor_corte, " grupos, o último corte avaliado: pode haver mais.")
  },
  if (nrow(sozinhas) > 0) {
    paste0(if (nrow(sozinhas) == 1) "Uma observação ficou sozinha num grupo" else
             paste("Ficaram sozinhas", nrow(sozinhas), "observações, cada uma num grupo"),
           " (", if_else(nrow(sozinhas) == 1, "linha ", "linhas "), juntar(head(sozinhas$linha_da_base, 5)),
           if (nrow(sozinhas) > 5) " e outras", " da base): confira se é erro de medida ou um caso raro.")
  },
  if (quantos > 1 && valor_de("observações mais perto de outro grupo (%)") > 10) {
    paste0(com_virgula(valor_de("observações mais perto de outro grupo (%)"), 0),
           "% das observações estão mais perto de outro grupo que do seu: a fronteira é incerta.")
  },
  if (eixo_geral) {
    paste("Todas as variáveis crescem juntas: há um eixo geral. Em medidas do corpo, é o tamanho, e os grupos",
          "tendem a separar grandes de pequenos. Para agrupar pela forma, tire o tamanho no preparo: o logaritmo",
          "de cada medida menos a média dos logaritmos da linha.")
  },
  if (!<<PADRONIZAR>> && valor_de("maior variância dividida pela menor") > 10) {
    mais_varia <- variaveis$rotulo[which.max(variaveis$dp)]
    paste0("As variâncias são muito diferentes, e ", mais_varia,
           " pesa mais nas distâncias por variar mais. Com unidades diferentes, padronize.")
  },
  if (valor_de("maior correlação entre duas variáveis") > 0.999) {
    "Há duas colunas que dizem o mesmo (correlação acima de 0,999), e por isso contam em dobro: deixe uma."
  }
)
texto_alerta <- paste(alertas, collapse = " ")

# 10. O que o método não diz.
texto_limites <- paste(
  "O agrupamento sempre forma grupos, mesmo quando não há nenhum: eles descrevem esta amostra e são um ponto de",
  "partida. Comparar os grupos por ANOVA nas variáveis que os formaram não prova nada, porque eles foram feitos",
  "para diferir nelas; um teste pede uma variável que não entrou na conta."
)

# 11. Síntese.
texto_sintese <- paste0(
  if (quantos == 1) {
    if (!passou || sugestao$silhueta <= 0.25) "As observações não formam grupos claros" else
      paste0("A árvore ficou sem corte, embora a silhueta sugira ", sugestao$melhor_corte, " grupos")
  } else {
    paste0("As ", amostra$usadas, " observações foram reunidas em ", quantos, " grupos",
           if (!passou) ", mas os dados não mostram grupos claros" else
             paste0(", separados sobretudo por ", juntar(head(mais_separam$rotulo, 2))))
  }, "."
)

# 12. A nota da tabela e a legenda da figura.
mostradas <- min(20, nrow(variaveis))
com_dp    <- quantos <= 5
texto_nota_tabela <- paste0(
  "Média", if (com_dp) " (desvio padrão)", " de cada variável",
  if (quantos > 1) paste0(" em cada grupo. Separação: parte da variação da variável que está entre os grupos; ",
                          "não é um teste, porque foram essas variáveis que formaram os grupos"), ".",
  if (quantos > 3) " No alto, o número de cada grupo e, entre parênteses, quantas observações ele tem.",
  if (mostradas < nrow(variaveis)) paste0(" Na tabela, ", if (quantos > 1) paste0("as ", mostradas, " que mais separam") else
    paste0("as ", mostradas, " primeiras"), ", de ", nrow(variaveis), ".")
)
texto_legenda_figura <- paste0(
  "Dendrograma do agrupamento hierárquico de ", amostra$usadas, " observações (<<NOME_DISTANCIA>>, <<NOME_LIGACAO>>",
  if (<<PADRONIZAR>>) ", variáveis padronizadas", "). Quanto mais alta a união, mais diferentes são os grupos que ela junta.",
  if (quantos > 1) paste0(" As cores são os ", quantos, " grupos formados, e a linha tracejada, o corte."),
  if (!is.null(conhecido)) " Os traços embaixo mostram, para cada observação, <<ROTULO_CONHECIDO>>, fora da conta."
)

# 13. Todas as frases, numa lista com partes nomeadas.
list(
  amostra        = texto_amostra,
  quantos        = texto_quantos,
  grupos         = texto_grupos,
  perfil         = texto_perfil,
  conhecido      = texto_conhecido,
  arvore         = texto_arvore,
  caminhos       = texto_caminhos,
  alerta         = texto_alerta,
  limites        = texto_limites,
  sintese        = texto_sintese,
  nota_tabela    = texto_nota_tabela,
  legenda_figura = texto_legenda_figura
) |>
  lapply(as.character)
'

# A tabela de exibir_resumo(): o perfil, uma coluna por grupo.
receitas_tabela_resumo$hierarquico <- function(resultado) {
  um_so  <- nrow(resultado$grupos) == 1
  com_dp <- nrow(resultado$grupos) <= 5
  curto  <- nrow(resultado$grupos) > 3
  paste0('<<NUMEROS>>

# 2. As variáveis da tabela: ', if (um_so) "na ordem da análise" else "as que mais separam os grupos primeiro", ', até vinte.
rotulos   <- <<ROTULOS>>
variaveis <- <<RESULTADO>>$variaveis |>',
    if (um_so) "" else '
  arrange(desc(separacao)) |>', '
  head(20)

# 3. Uma linha por variável, com a média', if (com_dp) " (desvio padrão)", ' em cada grupo.
tabela <- <<RESULTADO>>$perfil |>
  filter(variavel %in% variaveis$variavel) |>
  mutate(
    variavel = factor(variavel, levels = variaveis$variavel),
    coluna   = paste0(', if (um_so) '"Todas (n = ", n, ")"' else if (!curto) '"Grupo ", grupo, " (n = ", n, ")"' else
                 'grupo, " (", n, ")"', '),
    texto    = ', if (com_dp)
      'paste0(com_virgula(media, <<CASAS>>), " (", if_else(is.na(dp), "–", com_virgula(dp, <<CASAS>>)), ")")' else
      'com_virgula(media, <<CASAS>>)', '
  ) |>
  arrange(variavel, grupo) |>
  select(variavel, coluna, texto) |>
  pivot_wider(names_from = coluna, values_from = texto) |>
  mutate(', if (um_so) "" else '`Separação (%)` = com_virgula(variaveis$separacao, 0),
         ', 'variavel = rotulos[as.character(variavel)]) |>
  rename(Variável = variavel)

# 4. A tabela no tema escolhido.
tabela |>
  <<TEMA>>', if (nrow(resultado$grupos) > 2) paste0(' |>
  # Colunas mais estreitas, para a tabela caber na página.
  padding(padding.left = 2, padding.right = 2, part = "all") |>
  fontsize(size = ', if (nrow(resultado$grupos) > 9) 8 else 9, ', part = "all") |>
  autofit(add_w = 0.03)'), ' <<NOTA>>')
}


# grafico_dendrograma() --------------------------------------------------------

# As cores dos grupos formados, a mesma no dendrograma e no mapa: a paleta
# Ocean noutra ordem, para os primeiros grupos se distinguirem bem.
cores_dos_grupos <- function(vetor) {
  if (identical(vetor, paletas_clara$ocean)) vetor[c(1, 4, 3, 5, 6, 7, 2, 8)] else vetor
}

#' Como mostrar que observações se unem primeiro?
#'
#' O dendrograma é a árvore do agrupamento hierárquico de [explorar_semelhancas()]. Cada ponta é uma observação, e cada união fica na altura da distância entre os dois grupos que ela junta: uniões baixas ligam observações parecidas; altas, grupos diferentes. Um salto grande entre uma união e a seguinte é sinal de grupos separados.
#'
#' As cores são os grupos do corte, a linha tracejada. A ordem das pontas da esquerda para a direita não mede nada: os dois lados de uma união podem trocar de lugar. Leia a altura em que duas observações se encontram, e não a distância entre elas no eixo.
#'
#' Com `grupo_conhecido = ` em explorar_semelhancas(), uma faixa embaixo da árvore traz uma linha de traços por categoria: se uma espécie cai toda sob um ramo, os traços dela ficam juntos.
#'
#' Com muitas observações, os nomes não cabem, e o que se lê é o desenho dos ramos. Para um dendrograma com nomes, agrupe as médias de cada espécie ou local, uma linha por categoria.
#'
#' @param resultado o que explorar_semelhancas() devolveu, com `metodo = "hierarquico"`
#' @param nomes_por a coluna com o nome de cada ponta, como especie, sem aspas ou com aspas (até 80 observações); sem ela (NULL, o padrão), vai o número da linha da base, se forem até 40
#' @param mostrar_conhecido TRUE (padrão) desenha embaixo a faixa do grupo conhecido, se a análise o tem
#' @param rotulo_y texto do eixo da altura; sem ele, vai "Distância na união"
#' @param titulo título da figura (padrão: sem título)
#' @param explicacao TRUE (padrão) escreve no topo o que cada elemento mostra; FALSE tira, para a explicação ir para a legenda do artigo
#' @param cores "ocean" (padrão), "cinza" (para impressão em preto e branco) ou um vetor de cores, uma por grupo
#' @param tamanho_texto tamanho base do texto (padrão 12); os nomes e a explicação acompanham
#' @param fonte "sans" (padrão; Arial no Windows) ou "serif" (Times New Roman no Windows), para todos os textos
#' @param mostrar_codigo TRUE imprime o código R antes do gráfico
#'
#' @return Devolve um gráfico do ggplot2; ajustes extras entram com +.
#'
#' @examples
#' # Cinco medidas de 100 barbos, de cinco populações.
#' resultado <- morfometria_barbo |>
#'   explorar_semelhancas(variaveis       = c(comprimento_cabeca, comprimento_pre_anal,
#'                                            distancia_pre_dorsal, altura_maxima_corpo,
#'                                            diametro_horizontal_olho),
#'                        metodo          = "hierarquico",
#'                        padronizar      = TRUE,
#'                        distancia       = "euclidiana",
#'                        ligacao         = "ward",
#'                        numero_grupos   = 2,
#'                        grupo_conhecido = populacao)
#'
#' resultado |>
#'   grafico_dendrograma()
#'
#' @concept Explorar semelhanças
#' @export
grafico_dendrograma <- function(resultado,
                                nomes_por         = NULL,
                                mostrar_conhecido = TRUE,
                                rotulo_y          = NULL,
                                titulo            = NULL,
                                explicacao        = TRUE,
                                cores             = c("ocean", "cinza"),
                                tamanho_texto     = 12,
                                fonte             = c("sans", "serif"),
                                mostrar_codigo    = FALSE) {

  # Guardamos o nome do resultado, como o aluno o chamou.
  nome_resultado <- nome_do_objeto(substitute(resultado), padrao = "resultado")

  # Só o agrupamento hierárquico tem árvore.
  if (!inherits(resultado, "clara_semelhancas") || resultado$nomes$analise != "hierarquico") {
    figura <- figura_principal(resultado)
    stop("grafico_dendrograma() desenha a árvore de explorar_semelhancas() com metodo = \"hierarquico\".",
         if (!is.na(figura)) paste0(" Para este resultado, a figura é ", figura, "."), call. = FALSE)
  }
  nomes  <- resultado$nomes
  folhas <- nrow(resultado$dados)

  # A coluna dos nomes das pontas, escrita com ou sem aspas.
  coluna_nomes <- if (missing(nomes_por) || is.null(substitute(nomes_por))) {
    if (folhas <= 40) "linha_da_base"
  } else {
    rlang::as_name(rlang::ensym(nomes_por))
  }
  if (!is.null(coluna_nomes) && !is.element(coluna_nomes, names(resultado$dados))) {
    stop("Coluna não encontrada nos dados: ", coluna_nomes, ".", call. = FALSE)
  }
  if (!is.null(coluna_nomes) && folhas > 80) {
    stop("Com ", folhas, " observações, os nomes se cobrem: nomes_por serve até 80. Tire-o, ou agrupe ",
         "as médias de cada categoria, uma linha por categoria.", call. = FALSE)
  }

  # Conferimos as escolhas antes de desenhar.
  fonte <- escolher_opcao(fonte, c("sans", "serif"), "fonte")
  if (identical(cores, c("ocean", "cinza"))) cores <- "ocean"
  conferir_sim_ou_nao(mostrar_conhecido, "mostrar_conhecido")
  conferir_sim_ou_nao(explicacao,        "explicacao")
  conferir_sim_ou_nao(mostrar_codigo,    "mostrar_codigo")
  conferir_rotulo(rotulo_y, "rotulo_y")
  conferir_rotulo(titulo,   "titulo")
  vetor_cores <- cores_dos_grupos(escolher_cores(cores))
  cortada <- nomes$numero_grupos > 1
  # Se os nomes das pontas já são o grupo conhecido, a faixa os repetiria.
  faixa   <- mostrar_conhecido && !is.null(nomes$grupo_conhecido) &&
    !identical(coluna_nomes, nomes$grupo_conhecido)

  texto_explicacao <- paste0(
    "Quanto mais alta a união, mais diferentes os grupos que ela junta",
    if (cortada) paste0("; linha tracejada: o corte em ", nomes$numero_grupos, " grupos"),
    if (faixa) paste0("; traços embaixo: ", nomes$rotulo_conhecido, ", fora da conta"), ".")

  preparo <- c(
    if (cortada) trecho_de_cores(vetor_cores),
    '
# A árvore em segmentos: em cada união, dois ramos sobem dos grupos unidos e
# um traço os liga, na altura da distância entre eles. Os ramos abaixo do
# corte levam o número do grupo; os de cima, NA.
arvore <- <<RESULTADO>>$modelo
unioes <- nrow(arvore$merge)
x_folha     <- order(arvore$order)
grupo_folha <- as.integer(<<RESULTADO>>$dados$grupo_formado)
x_uniao     <- numeric(unioes)
grupo_uniao <- integer(unioes)
ramos       <- vector("list", unioes)
for (i in seq_len(unioes)) {
  # No hclust(), um número negativo é uma observação; um positivo, a união
  # de um passo anterior.
  unidos <- arvore$merge[i, ]
  ponta  <- unidos < 0
  quem   <- abs(unidos)
  x      <- ifelse(ponta, x_folha[quem], x_uniao[quem])
  base   <- ifelse(ponta, 0, arvore$height[quem])
  grupo  <- ifelse(ponta, grupo_folha[quem], grupo_uniao[quem])
  x_uniao[i]     <- mean(x)
  grupo_uniao[i] <- if (isTRUE(grupo[1] == grupo[2])) grupo[1] else NA
  ramos[[i]] <- data.frame(x = c(x, x[1]), xend = c(x, x[2]), y = c(base, arvore$height[i]),
                           yend = arvore$height[i], grupo = c(grupo, grupo_uniao[i]))
}
ramos <- bind_rows(ramos)',
    if (cortada) '
# O corte fica entre a última união feita e a primeira desfeita.
corte <- mean(arvore$height[unioes - <<NUMERO_GRUPOS>> + 1:2])
abaixo <- ramos |>
  filter(!is.na(grupo)) |>
  mutate(grupo = factor(grupo))
acima <- ramos |>
  filter(is.na(grupo))
nomes_dos_grupos <- paste0(<<RESULTADO>>$grupos$grupo, " (n = ", <<RESULTADO>>$grupos$n, ")")',
    if (faixa) '
# A faixa do grupo conhecido: uma linha de traços por categoria, embaixo da
# árvore, com cada traço sob a sua observação.
passo <- 0.05 * max(arvore$height)
faixa <- <<RESULTADO>>$dados |>
  mutate(x = x_folha, categoria = factor(<<CONHECIDO>>)) |>
  filter(!is.na(categoria)) |>
  mutate(y = -passo * (as.integer(categoria) + 0.5))
categorias <- levels(faixa$categoria)',
    trecho_numeros_do_eixo,
    'alturas <- pretty(c(0, arvore$height), n = 5)
alturas <- alturas[alturas <= max(arvore$height)]'
  )
  largura_traco <- round(max(0.3, min(1.6, 160 / folhas)), 2)
  tamanho_nomes <- round(max(5.5, min(0.8 * 12, 330 / folhas)) * tamanho_texto / 12, 1)
  camadas <- c(
    if (cortada) c(
      "ggplot(abaixo)",
      '  geom_segment(data = acima, aes(x = x, xend = xend, y = y, yend = yend), colour = "grey45")',
      "  geom_segment(aes(x = x, xend = xend, y = y, yend = yend, colour = grupo))",
      '  geom_hline(yintercept = corte, linetype = "dashed", colour = "grey30")',
      if (faixa) paste0("  geom_segment(data = faixa, aes(x = x, xend = x, y = y - 0.4 * passo, yend = y + 0.4 * passo,\n",
                        "                                 colour = grupo_formado), linewidth = ", largura_traco, ", show.legend = FALSE)"),
      "  scale_colour_manual(values = cores, labels = nomes_dos_grupos)"
    ) else c(
      "ggplot(ramos)",
      '  geom_segment(aes(x = x, xend = xend, y = y, yend = yend), colour = "#0F3B5F")',
      if (faixa) paste0("  geom_segment(data = faixa, aes(x = x, xend = x, y = y - 0.4 * passo, yend = y + 0.4 * passo),\n",
                        "               colour = \"#0F3B5F\", linewidth = ", largura_traco, ")")),
    if (is.null(coluna_nomes)) "  scale_x_continuous(breaks = NULL, expand = expansion(mult = 0.02))" else
      "  scale_x_continuous(breaks = seq_along(arvore$order), labels = <<RESULTADO>>$dados$<<NOMES_POR>>[arvore$order],
                     expand = expansion(mult = 0.02))",
    if (faixa) "  scale_y_continuous(breaks = c(alturas, -passo * (seq_along(categorias) + 0.5)),
                     labels = c(numeros_do_eixo(alturas), categorias))" else
      "  scale_y_continuous(breaks = alturas, labels = numeros_do_eixo, expand = expansion(mult = c(0.01, 0.05)))",
    paste(c("  labs(",
            if (!is.null(titulo)) '    title    = "<<TITULO>>",',
            if (explicacao) '    subtitle = "<<EXPLICACAO>>",',
            if (cortada) '    colour   = "Grupo",',
            '    x        = "<<ROTULO_X>>",', '    y        = "<<ROTULO_Y>>"', "  )"), collapse = "\n"),
    paste0('  theme_classic(base_size = <<TAMANHO>><<FAMILIA_TEMA>>) +
  theme(
    plot.title          = element_text(colour = "#0F3B5F"),
    plot.subtitle       = element_text(size = <<TAMANHO_EXPLICACAO>>, colour = "grey30"),
    plot.title.position = "plot",
    axis.line.x         = element_blank()',
           if (!is.null(coluna_nomes)) paste0(',
    axis.ticks.x        = element_blank(),
    axis.text.x         = element_text(angle = 90, hjust = 1, vjust = 0.5, size = ', tamanho_nomes, ")"),
           '
  )')
  )
  receita <- paste(c(trimws(preparo),
                     paste0("# A figura, camada por camada.\n", paste(camadas, collapse = " +\n"))),
                   collapse = "\n\n")
  receita <- preencher_receita(receita, c(
    list(RESULTADO     = nome_resultado,
         GRUPOS        = "grupo_formado",
         NUMERO_GRUPOS = nomes$numero_grupos,
         CONHECIDO     = nomes$grupo_conhecido,
         NOMES_POR     = coluna_nomes,
         ROTULO_X      = paste0(folhas, " observações",
                                if (identical(coluna_nomes, "linha_da_base")) " (número da linha na base)"),
         ROTULO_Y      = ou_entao(rotulo_y, "Distância na união")),
    marcadores_da_figura(titulo, texto_explicacao, tamanho_texto, fonte)
  ))
  executar_receita(
    receita        = receita,
    objetos        = rlang::set_names(list(resultado), nome_resultado),
    pacotes        = c("dplyr", "ggplot2"),
    mostrar_codigo = mostrar_codigo
  )
}


# Exibição no console ----------------------------------------------------------

# Chamada por print.clara_semelhancas() (em clara_semelhancas.R).
imprimir_agrupamentos <- function(x) {
  quantos <- nrow(x$grupos)
  cat("\nAgrupamento hierárquico por ", length(x$nomes$variaveis), " variáveis\n", sep = "")
  cat(x$amostra$usadas, "observações")
  if (x$amostra$excluidas > 0) {
    cat(" (", x$amostra$excluidas, " de ", x$amostra$total, " de fora, por falta de alguma variável)", sep = "")
  }
  cat("; ", if (x$nomes$padronizar) "variáveis padronizadas" else "variáveis na escala original", "; ",
      distancias_clara[[x$nomes$distancia]][["nome"]], "; ", ligacoes_clara[[x$nomes$ligacao]][["nome"]],
      "\n", sep = "")

  cat("\n# Silhueta média de cada corte\n")
  print(x$avaliacao)
  cat("\n# O que os dados sugerem (1 = não há grupos claros)\n")
  print(x$sugestao)
  if (quantos > 1) {
    cat("\n# Os ", quantos, " grupos formados\n", sep = "")
    print(x$grupos)
  }
  if (!is.null(x$conhecido)) {
    cat("\n# Os grupos e ", x$nomes$rotulo_conhecido, " (Rand ajustado: ",
        formatar_numero(x$concordancia, 2), ")\n", sep = "")
    print(tidyr::pivot_wider(x$conhecido, names_from = "grupo", names_prefix = "grupo ",
                             values_from = "n", values_fill = 0L, names_sort = TRUE), n = 20)
  }
  cat("\n# O que conferir\n")
  print(x$verificacoes)

  cat("\nAs figuras: grafico_dendrograma(), a árvore, e grafico_dispersao(), o mapa com os grupos.\n",
      "O método sempre forma grupos, mesmo sem haver nenhum; e não testa diferenças.\n", sep = "")
  cat("Partes do resultado: $grupos $perfil $variaveis $avaliacao $sugestao $observacoes $conhecido",
      "$concordancia $caminhos $verificacoes $variancia $cargas $escores $amostra $dados $modelo\n")
}
