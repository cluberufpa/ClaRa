# =============================================================================
#  ClaRa: escalonamentos multidimensionais (explorar_semelhancas() com metodo =
#  "pcoa" ou "nmds") e as distâncias entre espécies
# =============================================================================
#
#  Que observações se parecem, quando a semelhança é uma distância escolhida
#  por você? Os dois métodos partem da distância entre cada par de observações
#  e desenham um mapa em que ela se veja.
#
#  - A PCoA (análise de coordenadas principais, o escalonamento métrico)
#    procura manter as próprias distâncias. Com a euclidiana, é a PCA.
#  - O NMDS (escalonamento não métrico) mantém só a ordem delas: quem está mais
#    longe continua mais longe. O stress diz quanto a ordem se perdeu.
#
#  As distâncias de Bray-Curtis e de Jaccard também moram aqui, porque servem
#  a três análises: os escalonamentos, o agrupamento hierárquico
#  (clara_agrupamentos.R) e a PERMANOVA (clara_medias_permanova.R). A figura é
#  o mapa de grafico_dispersao(), e grafico_residuos() confere o ajuste.
# =============================================================================


# As distâncias entre espécies -------------------------------------------------

# As duas distâncias que não contam a ausência nas duas amostras como
# semelhança.
de_especies <- function(distancia) is.element(ou_entao(distancia, ""), c("bray_curtis", "jaccard"))

# Confere a distância e o que cada uma pede: a escala, a transformação e
# valores que façam sentido.
conferir_distancia <- function(dados, variaveis, distancia, padronizar, transformar) {
  if (is.null(distancia)) {
    stop("Escreva a distância: distancia = \"euclidiana\" ou \"manhattan\" (medidas), \"bray_curtis\" ",
         "(abundância de espécies) ou \"jaccard\" (presença e ausência).", call. = FALSE)
  }
  escolher_opcao(distancia, names(distancias_clara), "distancia")
  if (!de_especies(distancia)) {
    if (!is.null(transformar)) {
      stop("transformar é da distância de Bray-Curtis. Com a ", distancia, ", transforme as colunas no ",
           "preparo, com mutate(), e tire transformar.", call. = FALSE)
    }
    if (is.null(padronizar)) {
      stop("Escreva padronizar = TRUE (mesmo peso para todas as variáveis; é o que serve a unidades ",
           "diferentes) ou padronizar = FALSE (pesa mais a que varia mais).", call. = FALSE)
    }
    conferir_sim_ou_nao(padronizar, "padronizar")
    return(invisible(NULL))
  }

  nome <- distancias_clara[[distancia]][["nome"]]
  if (!is.null(padronizar)) conferir_sim_ou_nao(padronizar, "padronizar")
  if (isTRUE(padronizar)) {
    stop("A ", nome, " não se usa com variáveis padronizadas: a padronização cria valores negativos e ",
         "apaga o zero, que aqui quer dizer ausência. ",
         if (distancia == "bray_curtis") "Tire padronizar e use transformar = \"raiz\", se quiser que as abundantes pesem menos."
         else "Tire padronizar: só conta se a espécie está ou não.", call. = FALSE)
  }
  if (distancia == "jaccard" && !is.null(transformar)) {
    stop("A distância de Jaccard só olha se a espécie está presente, e a raiz não muda isso: tire transformar.",
         call. = FALSE)
  }
  if (distancia == "bray_curtis") {
    if (is.null(transformar)) {
      stop("Escreva transformar = \"raiz\" (raiz quadrada: as espécies muito abundantes pesam menos) ou ",
           "transformar = \"nenhuma\" (a abundância como foi contada).", call. = FALSE)
    }
    escolher_opcao(transformar, c("raiz", "nenhuma"), "transformar")
  }

  completas <- stats::complete.cases(dados[variaveis])
  valores   <- as.matrix(dados[completas, variaveis, drop = FALSE])
  negativas <- variaveis[apply(valores < 0, 2, any)]
  if (length(negativas)) {
    stop("A ", nome, " compara quantidades, e há valor negativo em ", toString(utils::head(negativas, 3)),
         ". Se são medidas que podem ser negativas, use a distância euclidiana.", call. = FALSE)
  }
  vazias <- which(completas)[rowSums(valores) == 0]
  if (length(vazias)) {
    stop("Só há zeros em ", if (length(vazias) == 1) "uma linha" else paste(length(vazias), "linhas"),
         " da base (", toString(utils::head(vazias, 5)), if (length(vazias) > 5) "...", "). Entre duas amostras ",
         "vazias não há o que comparar: tire-as no preparo, com filter(), e diga no texto quantas foram.",
         call. = FALSE)
  }
  presenca <- valores > 0
  if (distancia == "jaccard" && all(presenca == presenca[rep(1, nrow(presenca)), ])) {
    stop("Todas as amostras têm as mesmas espécies: pela presença, elas são iguais. Se há quantidades, ",
         "use distancia = \"bray_curtis\".", call. = FALSE)
  }
}

# O trecho da receita que põe os valores na escala e mede a distância entre
# cada par de observações. Deixa prontos na_escala e distancias. Serve aos
# agrupamentos, aos escalonamentos e à PERMANOVA.
trecho_distancia <- function(distancia, padronizar, transformar) {
  if (distancia == "bray_curtis") {
    raiz <- transformar == "raiz"
    return(paste0('
# 2. A distância de Bray-Curtis entre cada par de observações: a soma das
#    diferenças de abundância dividida pela soma das abundâncias. Vai de 0
#    (iguais) a 1 (nada em comum). O zero nas duas não conta.',
      if (raiz) '
#    A raiz quadrada faz os valores muito altos pesarem menos.', '
medidas    <- medidas |>
  select(where(~ any(.x > 0)))  # as colunas com algum valor
na_escala  <- ', if (raiz) 'sqrt(as.matrix(medidas))' else 'as.matrix(medidas)', '
distancias <- vegdist(na_escala, method = "bray")
'))
  }
  if (distancia == "jaccard") {
    return('
# 2. A distância de Jaccard entre cada par de observações: das espécies que
#    aparecem numa ou na outra, a parte que não está nas duas. Vai de 0 (as
#    mesmas espécies) a 1 (nenhuma em comum). A ausência nas duas não conta.
medidas    <- medidas |>
  select(where(~ any(.x > 0)))  # as espécies que aparecem em alguma amostra
na_escala  <- 1 * (as.matrix(medidas) > 0)  # 1: presente; 0: ausente
distancias <- vegdist(na_escala, method = "jaccard", binary = TRUE)
')
  }
  paste0('
# 2. A escala das variáveis e a distância entre cada par de observações.
#    scale() desconta a média e divide pelo desvio padrão.
na_escala  <- ', if (padronizar) "scale" else "as.matrix", '(medidas)
distancias <- dist(na_escala, method = "', distancias_clara[[distancia]][["r"]], '")
')
}

# Com a presença, as colunas são espécies; com a Bray-Curtis, podem ser também
# ácidos graxos ou itens da dieta, e o nome fica neutro.
nome_das_variaveis <- function(distancia) if (identical(distancia, "jaccard")) "espécies" else "variáveis"

# Como os valores entraram na conta, para as frases.
como_entraram <- function(nomes) {
  if (identical(nomes$distancia, "jaccard")) return("só pela presença ou ausência de cada uma")
  if (identical(nomes$transformar, "raiz")) return("com os valores em raiz quadrada")
  if (isTRUE(nomes$padronizar)) "padronizadas para terem o mesmo peso" else "na escala original"
}


# Os trechos do mapa -----------------------------------------------------------

# A PCoA das distâncias. Deixa prontos posicoes e variancia.
trecho_pcoa <- '
# 3. O mapa das distâncias: a análise de coordenadas principais (PCoA). Cada
#    eixo é uma direção em que as observações se afastam, da que mais afasta
#    para a que menos. O autovalor diz quanto.
autovalores <- cmdscale(distancias, k = 1, eig = TRUE)$eig
positivos   <- autovalores[autovalores > 1e-8 * autovalores[1]]
quantas     <- min(length(positivos), 6)
nomes_eixos <- paste0("PCoA", seq_len(quantas))
posicoes    <- cmdscale(distancias, k = quantas)
variancia   <- tibble(
  componente = factor(nomes_eixos, levels = nomes_eixos),
  autovalor  = positivos[seq_len(quantas)],
  proporcao  = autovalor / sum(positivos),
  acumulada  = cumsum(proporcao)
)
'

# As variáveis no mapa. Parte de posicoes, na_escala e nomes_eixos, e deixa
# prontos correlacoes, escores e cargas.
trecho_variaveis_no_mapa <- '
# 4. As variáveis no mapa: a correlação de cada uma com cada eixo. O lado de um
#    eixo é arbitrário; aqui, a variável de maior correlação fica positiva.
correlacoes <- suppressWarnings(cor(na_escala, posicoes))
correlacoes[is.na(correlacoes)] <- 0  # a variável que não varia
sinal       <- apply(correlacoes, 2, function(r) sign(r[which.max(round(abs(r), 8))]))
correlacoes <- sweep(correlacoes, 2, sinal, "*")
escores     <- sweep(posicoes, 2, sinal, "*")
colnames(correlacoes) <- colnames(escores) <- nomes_eixos
cargas <- as_tibble(correlacoes) |>
  mutate(variavel = factor(names(medidas), levels = names(medidas))) |>
  pivot_longer(-variavel, names_to = "componente", values_to = "correlacao") |>
  mutate(componente = factor(componente, levels = nomes_eixos))
'


# A receita dos escalonamentos -------------------------------------------------

receita_escalonamentos <- '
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

<<TRECHO_DISTANCIA>>

<<TRECHO_METODO>>

<<TRECHO_VARIAVEIS>>

# 5. Cada variável. aparece_em: em quantas observações ela é maior que zero.
#    representacao: a parte da variação dela que os eixos lidos mostram.
lidos <- seq_len(<<DIMENSOES>>)
variaveis <- tibble(
  variavel      = factor(names(medidas), levels = names(medidas)),
  faltantes     = vapply(<<DADOS>>[names(medidas)], function(x) sum(is.na(x)), integer(1), USE.NAMES = FALSE),
  aparece_em    = vapply(medidas, function(x) sum(x > 0), integer(1), USE.NAMES = FALSE),
  media         = vapply(medidas, mean, numeric(1), USE.NAMES = FALSE),
  dp            = vapply(medidas, sd, numeric(1), USE.NAMES = FALSE),
  representacao = rowSums(correlacoes[, lidos, drop = FALSE]^2)
)

# 6. O mapa conta a mesma história que as distâncias? Cada par de observações,
#    com a distância medida e a que ficou no mapa.
no_mapa   <- dist(escores[, lidos, drop = FALSE])
distancia <- tibble(medida = as.vector(distancias), no_mapa = as.vector(no_mapa))

# 7. O outro método daria o mesmo mapa? A concordância é a correlação de
#    Procrustes: gira e estica um mapa até ele cair sobre o outro; 1, iguais.
comparar_mapa <- function(metodo, posicoes_dele, stress = NA) {
  tibble(
    metodo       = metodo,
    dimensoes    = ncol(posicoes_dele),
    stress       = stress,
    pearson      = cor(dist(posicoes_dele), distancias),
    spearman     = cor(dist(posicoes_dele), distancias, method = "spearman"),
    # Mapas com número de eixos diferente não se sobrepõem.
    concordancia = if (ncol(posicoes_dele) != max(lidos)) NA else
      sqrt(max(0, 1 - procrustes(escores[, lidos, drop = FALSE], posicoes_dele, symmetric = TRUE)$ss))
  )
}
<<TRECHO_CAMINHOS>>

# 8. O que conferir antes de ler o mapa.
entre_pares   <- as.matrix(distancias)
diag(entre_pares) <- NA
ate_as_outras <- unname(rowMeans(entre_pares, na.rm = TRUE))
mais_longe    <- which.max(ate_as_outras)
longe         <- ate_as_outras[mais_longe] / median(ate_as_outras)
iguais        <- sum(distancias < 1e-12)
fidelidade    <- caminhos$spearman[1]
verificacoes <- tibble(
  verificacao = c(<<VERIFICACOES>>
                  "ordem das distâncias mantida no mapa (Spearman)", "pares de observações iguais",
                  "distância média da observação mais afastada, sobre a mediana"<<VERIFICACOES_ESPECIES>>),
  valor   = c(<<VALORES>> fidelidade, iguais, longe<<VALORES_ESPECIES>>),
  leitura = c(
    <<LEITURAS>>
    case_when(fidelidade >= 0.9 ~ "o mapa respeita bem as distâncias",
              fidelidade >= 0.7 ~ "o mapa mostra o geral, e não cada par",
              .default          = "o mapa deforma as distâncias: leia só os grandes afastamentos"),
    if_else(iguais == 0, "nenhum", "ficam um sobre o outro no mapa"),
    if_else(longe < 1.5, "nenhuma observação muito afastada de todas",
            paste0("confira a linha ", dados_analise$linha_da_base[mais_longe], ": ela pode espremer as outras no mapa"))<<LEITURAS_ESPECIES>>
  )
)

# 9. Tudo junto, numa lista com partes nomeadas.
list(
  variancia    = variancia,
  cargas       = cargas,
  variaveis    = variaveis,
  escores      = bind_cols(select(dados_analise, linha_da_base), as_tibble(escores)),
  distancia    = distancia,
  caminhos     = caminhos,
  verificacoes = verificacoes,
  amostra      = amostra,
  dados        = dados_analise,
  distancias   = distancias,
  modelo       = modelo
)
'

# O que muda da PCoA para o NMDS.
trechos_escalonamentos <- list()

trechos_escalonamentos$pcoa <- list(TRECHO_METODO = paste0(trecho_pcoa, '
modelo <- cmdscale(distancias, k = quantas, eig = TRUE)

#    Uma distância que não é em linha reta pode não caber num espaço comum: a
#    conta devolve autovalores negativos. negativos é a parte deles, em %.
negativos <- 100 * sum(-autovalores[autovalores < 0]) / sum(abs(autovalores))
if (negativos < 0.01) negativos <- 0  # só arredondamento
'), TRECHO_CAMINHOS = '
set.seed(1)
nao_metrico <- suppressWarnings(metaMDS(distancias, k = <<DIMENSOES>>, try = 10, trymax = 20, trace = 0))
caminhos <- bind_rows(
  comparar_mapa("pcoa", escores[, lidos, drop = FALSE]),
  comparar_mapa("nmds", nao_metrico$points, nao_metrico$stress)
)
', VERIFICACOES = '"variação nos eixos lidos (%)", "autovalores negativos (%)",',
VALORES = "100 * variancia$acumulada[max(lidos)], negativos,", LEITURAS = '
    if_else(variancia$acumulada[max(lidos)] >= 0.5, "os eixos lidos mostram a maior parte",
            "menos da metade: o resto está em outros eixos"),
    case_when(negativos == 0 ~ "nenhum: as distâncias cabem no espaço dos eixos",
              max(-autovalores) > autovalores[2] ~ "altos: o maior passa do segundo eixo; compare com o NMDS",
              .default = "menores que os eixos lidos: o mapa serve"),')

trechos_escalonamentos$nmds <- list(TRECHO_METODO = '
# 3. O NMDS. Começa com um mapa qualquer e move os pontos até a ordem das
#    distâncias no mapa ficar o mais perto possível da ordem das distâncias
#    medidas. O fim depende do começo: são de 20 a 50 tentativas, e fica a de
#    menor stress. set.seed() repete a conta igual.
set.seed(1)
modelo <- suppressWarnings(metaMDS(distancias, k = <<DIMENSOES>>, trymax = 50, trace = 0))
nomes_eixos <- paste0("NMDS", seq_len(<<DIMENSOES>>))
posicoes    <- modelo$points

#    Os eixos não têm porcentagem: o NMDS não reparte variação. Só a posição de
#    um ponto em relação aos outros conta.
variancia <- tibble(
  componente = factor(nomes_eixos, levels = nomes_eixos),
  proporcao  = NA_real_
)
', TRECHO_CAMINHOS = '
outra <- if (<<DIMENSOES>> == 2) 3 else 2
set.seed(1)
com_outra <- suppressWarnings(metaMDS(distancias, k = outra, try = 10, trymax = 20, trace = 0))
metrico   <- suppressWarnings(cmdscale(distancias, k = <<DIMENSOES>>))
caminhos <- bind_rows(
  comparar_mapa("nmds", escores, modelo$stress),
  comparar_mapa("pcoa", metrico),
  comparar_mapa("nmds", com_outra$points, com_outra$stress)
)
', VERIFICACOES = '"stress", "tentativas que chegaram à melhor solução", "tentativas feitas", "observações para cada eixo",',
VALORES = "modelo$stress, modelo$converged, modelo$tries, amostra$usadas / <<DIMENSOES>>,", LEITURAS = '
    case_when(modelo$stress < 0.01 ~ "perto de zero: desconfie; costuma ser falta de dados",
              modelo$stress < 0.05 ~ "excelente",
              modelo$stress < 0.10 ~ "bom",
              modelo$stress < 0.20 ~ "serve para a visão geral, e não para cada detalhe",
              .default             = "alto: o mapa engana; tente 3 dimensões"),
    if_else(modelo$converged > 0, "a melhor solução se repetiu", "a melhor solução não se repetiu: o mapa pode mudar"),
    "de 20 a 50: para quando a melhor se repete",
    if_else(amostra$usadas >= 4 * <<DIMENSOES>> + 1, "suficientes", "poucas: quase qualquer mapa serve a elas"),')

# As conferências que só fazem sentido com espécies.
trechos_so_especies <- list(
  VERIFICACOES_ESPECIES = ',
                  "pares sem nada em comum (%)", "variáveis que aparecem numa observação só"',
  VALORES_ESPECIES = ',
              100 * mean(distancias > 1 - 1e-12), sum(variaveis$aparece_em == 1)',
  LEITURAS_ESPECIES = ',
    if_else(100 * mean(distancias > 1 - 1e-12) <= 20, "poucos",
            "muitos: entre eles a distância é sempre 1, e não diz quem está mais longe"),
    if_else(sum(variaveis$aparece_em == 1) == 0, "nenhuma", "raras: afastam a sua amostra e dizem pouco das outras")')

# Confere as dimensões e o tamanho da base, monta a receita e a roda. Chamada
# por explorar_semelhancas().
escalonar_observacoes <- function(dados, nome_dados, variaveis, metodo, distancia, padronizar, transformar,
                                  dimensoes, mostrar_codigo) {
  especies <- de_especies(distancia)
  receita <- preencher_receita(receita_escalonamentos, c(
    trechos_escalonamentos[[metodo]],
    if (especies) trechos_so_especies else
      list(VERIFICACOES_ESPECIES = "", VALORES_ESPECIES = "", LEITURAS_ESPECIES = ""),
    list(TRECHO_DISTANCIA = trecho_distancia(distancia, padronizar, transformar),
         TRECHO_VARIAVEIS = trecho_variaveis_no_mapa)))
  executar_receita(
    receita = preencher_receita(numerar_passos(receita), list(
      DADOS     = nome_dados,
      VARIAVEIS = escrever_colunas(variaveis),
      DIMENSOES = dimensoes
    )),
    objetos        = rlang::set_names(list(dados), nome_dados),
    pacotes        = c("dplyr", "tidyr", "vegan"),
    mostrar_codigo = mostrar_codigo
  )
}

conferir_dimensoes <- function(dimensoes, usadas) {
  if (is.null(dimensoes)) {
    stop("Escreva quantas dimensões ler no mapa: dimensoes = 2, ou 3 se duas não bastarem.", call. = FALSE)
  }
  if (!numero_inteiro(dimensoes) || !is.element(dimensoes, 2:3)) {
    stop("dimensoes aceita 2 ou 3.", call. = FALSE)
  }
  if (usadas > 1000) {
    stop("São ", usadas, " observações, e o mapa compara cada par: acima de 1000, fica lento e ilegível. ",
         "Resuma antes, com uma linha por local, espécie ou data.", call. = FALSE)
  }
}


# As receitas para qualquer análise --------------------------------------------

frases_escalonamentos <- '
# 1. Números com vírgula decimal, e o que se repete nas frases.
com_virgula <- function(x, casas = <<CASAS>>) {
  formatC(x, format = "f", digits = casas, decimal.mark = ",")
}
juntar <- function(x) str_flatten_comma(x, last = " e ")
contar <- function(n, um, varios) paste(n, if_else(n == 1, um, varios))

# 2. As peças do resultado que as frases usam.
rotulos      <- <<ROTULOS>>
amostra      <- <<RESULTADO>>$amostra
variancia    <- <<RESULTADO>>$variancia
caminhos     <- <<RESULTADO>>$caminhos
variaveis    <- <<RESULTADO>>$variaveis |>
  mutate(rotulo = rotulos[as.character(variavel)])
verificacoes <- <<RESULTADO>>$verificacoes
valor_de     <- function(qual) verificacoes$valor[verificacoes$verificacao == qual]
lidos        <- seq_len(<<DIMENSOES>>)

# 3. A amostra, a distância e o método.
faltas <- variaveis |> filter(faltantes > 0) |> arrange(desc(faltantes)) |> head(3)
texto_amostra <- paste0(
  "<<O_METODO>> comparou ", amostra$usadas, " observações por ", nrow(variaveis), " <<VARIAVEIS_OU_ESPECIES>>, ",
  "<<COMO_ENTRARAM>>, pela <<NOME_DISTANCIA>>.",
  if (amostra$excluidas > 0) {
    paste0(" De ", amostra$total, " linhas da base, ",
           contar(amostra$excluidas, "ficou", "ficaram"), " de fora por falta de algum valor; o que mais faltou: ",
           juntar(paste0(faltas$rotulo, " (", faltas$faltantes, ")")), ".")
  }
)

<<FRASES_DO_METODO>>

# 5. As variáveis que cada eixo separa: as de correlação de pelo menos 0,5 com
#    ele, até quatro de cada lado.
ler_eixo <- function(qual) {
  eixo   <- as.character(variancia$componente[qual])
  linhas <- <<RESULTADO>>$cargas |>
    filter(componente == eixo, abs(correlacao) >= 0.5) |>
    mutate(rotulo = rotulos[as.character(variavel)]) |>
    arrange(desc(abs(correlacao)))
  if (nrow(linhas) == 0) return(paste0("Nenhuma tem correlação de 0,5 ou mais com o eixo ", eixo, "."))
  listar <- function(lado) {
    mais    <- nrow(lado) - 4
    citadas <- paste0(head(lado$rotulo, 4), " (", com_virgula(head(lado$correlacao, 4)), ")")
    if (mais > 0) juntar(c(citadas, paste("mais", mais))) else juntar(citadas)
  }
  sobem  <- filter(linhas, correlacao > 0)
  descem <- filter(linhas, correlacao < 0)
  paste0("Ao longo do eixo ", eixo, ", ",
         if (nrow(sobem) > 0) paste0(if_else(nrow(sobem) == 1, "aumenta ", "aumentam "), listar(sobem)),
         if (nrow(sobem) > 0 && nrow(descem) > 0) " e ",
         if (nrow(descem) > 0) paste0(if_else(nrow(descem) == 1, "diminui ", "diminuem "), listar(descem)), ".")
}
texto_cargas <- paste0(paste(vapply(lidos, ler_eixo, character(1)), collapse = " "),
                       " Entre parênteses, a correlação com o eixo.")

# 6. Os alertas: o que pede cuidado neste mapa.
raras   <- sum(variaveis$aparece_em == 1)
alertas <- c(<<ALERTAS_DO_METODO>>
  if (valor_de("ordem das distâncias mantida no mapa (Spearman)") < 0.7) {
    "O mapa deforma as distâncias: leia só os grandes afastamentos, e não a posição de cada ponto."
  },
  if (valor_de("distância média da observação mais afastada, sobre a mediana") >= 1.5) {
    paste0("Uma observação está muito afastada de todas (", str_remove(verificacoes$leitura[str_detect(verificacoes$leitura, "confira a linha")],
           "confira a ") |> str_remove(":.*"), " da base) e pode espremer as outras no mapa: confira o valor e veja se o mapa muda sem ela.")
  }<<ALERTAS_ESPECIES>>
)
texto_alerta <- paste(alertas, collapse = " ")

# 7. O que o mapa não diz.
texto_limites <- paste("O mapa descreve esta amostra e não testa diferenças. Grupos separados nele são uma pista;",
                       "para comparar os grupos com a mesma distância, use a PERMANOVA. Várias linhas do mesmo",
                       "local ou indivíduo aparecem como pontos, mas não são observações independentes.")

# 8. A nota da tabela.
mostradas <- min(20, nrow(variaveis))
texto_nota_tabela <- paste0(
  "Correlação de cada <<VARIAVEL_OU_ESPECIE>> com os eixos do mapa. Representação: parte da variação dela que os eixos da ",
  "tabela mostram.", if (mostradas < nrow(variaveis)) paste0(" As ", mostradas, " mais bem representadas, de ", nrow(variaveis), "."),
  " n = ", amostra$usadas, "."
)
texto_legenda_figura <- paste0(
  "<<LEGENDA>> Cada ponto é uma observação (*n* = ", amostra$usadas, "), e pontos próximos se parecem pela ",
  "<<NOME_DISTANCIA>><<ESCALA_NA_LEGENDA>>. As setas, quando há, apontam para onde cada <<VARIAVEL_OU_ESPECIE>> aumenta."
)

# 9. Todas as frases, numa lista com partes nomeadas.
list(
  amostra        = texto_amostra,
  ajuste         = texto_ajuste,
  cargas         = texto_cargas,
  caminhos       = texto_caminhos,
  alerta         = texto_alerta,
  limites        = texto_limites,
  sintese        = texto_sintese,
  nota_tabela    = texto_nota_tabela,
  legenda_figura = texto_legenda_figura
) |>
  lapply(as.character)
'

frases_do_escalonamento <- list()

frases_do_escalonamento$pcoa <- list(
  O_METODO = "A análise de coordenadas principais (PCoA)",
  LEGENDA = "Mapa da análise de coordenadas principais (PCoA). Nos eixos, a porcentagem da variação das distâncias.",
  FRASES_DO_METODO = '
# 4. Quanto os eixos mostram, e se o NMDS concorda.
porcento  <- function(x) paste0(com_virgula(100 * x, 1), "%")
negativos <- valor_de("autovalores negativos (%)")
texto_ajuste <- paste0(
  "Os ", length(lidos), " primeiros eixos mostram ", porcento(variancia$acumulada[max(lidos)]), " da variação das distâncias: ",
  juntar(paste0(porcento(variancia$proporcao[lidos]), " (", variancia$componente[lidos], ")")), ".",
  if (negativos > 0) {
    paste0(" Parte das distâncias não cabe num espaço comum: os autovalores negativos somam ", com_virgula(negativos, 1),
           "% do total, e as porcentagens dos eixos são sobre os positivos.")
  }<<IGUAL_PCA>>
)
outro <- caminhos[2, ]
# Stress perto de zero é sinal de mapa degenerado, que não serve de comparação.
texto_caminhos <- if (outro$stress < 0.01) {
  "O NMDS, que mantém só a ordem das distâncias, saiu com stress perto de zero: o mapa dele pode ser degenerado e não serve de comparação."
} else paste0(
  "O NMDS, que mantém só a ordem das distâncias, deu um mapa com stress de ", com_virgula(outro$stress),
  " e concordância de ", com_virgula(outro$concordancia), " com este (1, mapas iguais): ",
  if (outro$concordancia >= 0.9) "os dois contam a mesma história." else
    "os dois diferem, e a leitura depende do método."
)
texto_sintese <- paste0("Em ", length(lidos), " eixos, o mapa mostra ", porcento(variancia$acumulada[max(lidos)]),
                        " da variação das distâncias entre as ", amostra$usadas, " observações.")
', ALERTAS_DO_METODO = '
  if (str_detect(verificacoes$leitura[2], "^altos")) {
    paste0("Os autovalores negativos são altos (", com_virgula(negativos, 1), "%): o mapa em linha reta representa mal ",
           "estas distâncias. Compare com o NMDS.")
  },
  if (variancia$acumulada[max(lidos)] < 0.5) {
    paste0("Os eixos lidos mostram menos da metade da variação (", porcento(variancia$acumulada[max(lidos)]),
           "): observações próximas no mapa podem estar longe em outros eixos.")
  },')

frases_do_escalonamento$nmds <- list(
  O_METODO = "O escalonamento multidimensional não métrico (NMDS)", IGUAL_PCA = "",
  LEGENDA = "Mapa do escalonamento multidimensional não métrico (NMDS), que mantém a ordem das distâncias; os eixos não têm unidade.",
  FRASES_DO_METODO = '
# 4. O stress, se a conta se repetiu e se a PCoA concorda.
stress  <- valor_de("stress")
ver_stress <- function(x) if (x < 0.001) "menos de 0,001" else com_virgula(x, 3)
repetiu <- valor_de("tentativas que chegaram à melhor solução") > 0
quase_zero <- stress < 0.01
poucas     <- amostra$usadas < 4 * length(lidos) + 1
texto_ajuste <- paste0(
  "Em ", length(lidos), " dimensões, o stress foi de ", ver_stress(stress), " (",
  case_when(quase_zero ~ "perto de zero, o que pede desconfiança", stress < 0.05 ~ "excelente", stress < 0.10 ~ "bom",
            stress < 0.20 ~ "serve para a visão geral", .default = "alto"),
  "); ele diz quanto a ordem das distâncias se perdeu no mapa. ",
  if (repetiu) "A melhor solução se repetiu em mais de uma tentativa." else
    paste0("A melhor solução não se repetiu em ", valor_de("tentativas feitas"), " tentativas.")
)
outro   <- caminhos[2, ]
outra_d <- caminhos[3, ]
texto_caminhos <- paste0(
  "Em ", outra_d$dimensoes, " dimensões, o stress seria de ", ver_stress(outra_d$stress), ". ",
  "A PCoA, que procura manter as próprias distâncias, deu um mapa com concordância de ", com_virgula(outro$concordancia),
  " com este (1, mapas iguais): ",
  if (outro$concordancia >= 0.9) "os dois contam a mesma história." else
    "os dois diferem, e a leitura depende do método."
)
texto_sintese <- if (quase_zero) {
  paste0("O stress perto de zero (", ver_stress(stress), ") não garante um bom mapa: ele pode ser degenerado, e a PCoA é a leitura mais segura.")
} else {
  paste0("Em ", length(lidos), " dimensões, o mapa ",
         if (stress < 0.20) "manteve a ordem das distâncias" else "perdeu boa parte da ordem das distâncias",
         " entre as ", amostra$usadas, " observações (stress de ", ver_stress(stress), ").")
}
', ALERTAS_DO_METODO = '
  if (quase_zero) {
    paste0("Stress perto de zero não é um mapa perfeito: acontece quando há poucas observações ou quando umas poucas são ",
           "tão diferentes que as outras se juntam num ponto só. Olhe o mapa e compare com a PCoA.")
  },
  if (stress >= 0.20) {
    if (length(lidos) == 2) "O stress é alto: em duas dimensões, o mapa engana. Tente dimensoes = 3 ou a PCoA." else
      "O stress é alto mesmo em três dimensões: o mapa engana."
  },
  if (!repetiu) {
    "O NMDS não convergiu: cada rodada pode parar num mapa diferente. Tente dimensoes = 3 ou use a PCoA."
  },
  if (poucas) {
    paste0("São só ", amostra$usadas, " observações para ", length(lidos), " dimensões: quase qualquer mapa serve a elas.")
  },')

alertas_de_especies <- ',
  if (valor_de("pares sem nada em comum (%)") > 20) {
    paste0("Em ", com_virgula(valor_de("pares sem nada em comum (%)"), 0), "% dos pares não há nada em comum: ",
           "a distância é 1 em todos, e o mapa não sabe quem está mais longe.")
  },
  if (raras > nrow(variaveis) / 3) {
    paste0(raras, " das ", nrow(variaveis), " <<VARIAVEIS_OU_ESPECIES>> aparecem numa observação só. Elas pesam pouco na abundância e muito na ",
           "presença: diga no texto se ficaram ou saíram.")
  }'

frases_escalonamento <- function(resultado) {
  nomes    <- resultado$nomes
  especies <- de_especies(nomes$distancia)
  escala   <- if (identical(nomes$distancia, "jaccard")) "" else
    if (identical(nomes$transformar, "raiz")) ", com os valores em raiz quadrada" else
      if (isTRUE(nomes$padronizar)) ", com as variáveis padronizadas" else ""
  numerar_passos(preencher_receita(frases_escalonamentos, c(frases_do_escalonamento[[nomes$metodo]], list(
    IGUAL_PCA             = if (identical(nomes$distancia, "euclidiana"))
      ',\n  " Com a distância euclidiana, a PCoA dá o mesmo mapa da PCA."' else "",
    ALERTAS_ESPECIES      = if (especies) alertas_de_especies else "",
    VARIAVEIS_OU_ESPECIES = nome_das_variaveis(nomes$distancia),
    VARIAVEL_OU_ESPECIE   = if (identical(nomes$distancia, "jaccard")) "espécie" else "variável",
    ESCALA_NA_LEGENDA     = escala))))
}
receitas_textos$pcoa <- frases_escalonamento
receitas_textos$nmds <- frases_escalonamento

# A tabela de exibir_resumo(): a correlação de cada variável com os eixos.
receitas_tabela_resumo$pcoa <- function(resultado) {
  nomes    <- resultado$nomes
  especies <- de_especies(nomes$distancia)
  eixos    <- as.character(resultado$variancia$componente)[seq_len(min(nomes$dimensoes, nrow(resultado$variancia)))]
  paste0('<<NUMEROS>>

# 2. As variáveis mais bem representadas no mapa, até vinte.
rotulos   <- <<ROTULOS>>
eixos     <- c(', paste0('"', eixos, '"', collapse = ", "), ')
variaveis <- <<RESULTADO>>$variaveis |>
  slice_max(representacao, n = 20, with_ties = FALSE)

# 3. Uma linha por variável, com a correlação dela com cada eixo.
tabela <- <<RESULTADO>>$cargas |>
  filter(componente %in% eixos, variavel %in% variaveis$variavel) |>
  transmute(variavel = factor(variavel, levels = variaveis$variavel), componente,
            texto = com_virgula(round(correlacao, <<CASAS>>) + 0, <<CASAS>>)) |>
  arrange(variavel) |>
  pivot_wider(names_from = componente, values_from = texto) |>
  mutate(variavel = rotulos[as.character(variavel)],',
    if (especies) '
         `Aparece em` = variaveis$aparece_em,', '
         `Representação (%)` = com_virgula(100 * variaveis$representacao, 1)) |>
  rename(', if (identical(nomes$distancia, "jaccard")) "Espécie" else "Variável", ' = variavel)

# 4. A tabela no tema escolhido.
tabela |>
  <<TEMA>> <<NOTA>>')
}
receitas_tabela_resumo$nmds <- receitas_tabela_resumo$pcoa

# grafico_residuos(): o diagrama de Shepard, a distância no mapa contra a
# medida, com um ponto por par de observações.
receitas_residuos$pcoa <- '
# Um ponto por par de observações: a distância medida e a que ficou no mapa.
pares <- <<RESULTADO>>$distancia
ggplot(pares, aes(x = medida, y = no_mapa)) +
  geom_point(size = 1, alpha = <<TRANSPARENCIA_PARES>>, colour = "#2E7D8F") +
  <<LINHA_DO_AJUSTE>>
  labs(
    title = "<<LEITURA_DO_AJUSTE>>",
    x     = "Distância medida (<<NOME_DISTANCIA>>)",
    y     = "Distância no mapa"
  ) +
  theme_classic(base_size = 12) +
  theme(plot.title = element_text(size = 10, colour = "grey30"),
        plot.title.position = "plot")'
receitas_residuos$nmds <- receitas_residuos$pcoa

# Na PCoA, a diagonal: em cima dela, o mapa mostra a distância inteira. No
# NMDS, a escada: o mapa só promete que ela nunca desce.
linha_do_ajuste <- function(resultado) {
  switch(ou_entao(resultado$nomes$metodo, ""),
         pcoa = '  geom_abline(slope = 1, intercept = 0, colour = "#E76F51", linetype = "dashed") +',
         nmds = '  geom_step(aes(y = isoreg(medida, no_mapa)$yf[rank(medida, ties.method = "first")]),
            colour = "#E76F51", linewidth = 0.8) +',
         NULL)
}
leitura_do_ajuste <- function(resultado) {
  switch(ou_entao(resultado$nomes$metodo, ""),
         pcoa = "Cada ponto é um par de observações; na linha, o mapa mostra a distância inteira.",
         nmds = "Cada ponto é um par de observações; perto da linha, o mapa mantém a ordem das distâncias.",
         NULL)
}


# Exibição no console ----------------------------------------------------------

# Chamada por print.clara_semelhancas() (em clara_semelhancas.R).
imprimir_escalonamento <- function(x) {
  nomes  <- x$nomes
  e_nmds <- nomes$metodo == "nmds"
  cat("\n", if (e_nmds) "Escalonamento multidimensional não métrico (NMDS)" else "Análise de coordenadas principais (PCoA)",
      " de ", nrow(x$variaveis), " ", nome_das_variaveis(nomes$distancia), "\n", sep = "")
  cat(x$amostra$usadas, "observações")
  if (x$amostra$excluidas > 0) {
    cat(" (", x$amostra$excluidas, " de ", x$amostra$total, " de fora, por falta de algum valor)", sep = "")
  }
  cat("; ", distancias_clara[[nomes$distancia]][["nome"]], ", ", como_entraram(nomes), "\n", sep = "")
  if (!e_nmds) {
    cat("\n# A variação das distâncias em cada eixo\n")
    print(x$variancia)
  }
  cat("\n# O que conferir\n")
  print(x$verificacoes)
  cat("\n# Este mapa e os outros caminhos\n")
  print(x$caminhos)
  cat("\nAs figuras: grafico_dispersao(), o mapa, e grafico_residuos(), que confere as distâncias.\n",
      "O mapa não testa diferenças. Para comparar grupos: comparar_medias(variaveis = ), a PERMANOVA.\n", sep = "")
  cat("Partes do resultado: $variancia $cargas $variaveis $escores $distancia $caminhos $verificacoes",
      "$amostra $dados $distancias $modelo\n")
}
