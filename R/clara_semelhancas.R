# =============================================================================
#  ClaRa: explorar semelhanças (várias variáveis de uma vez)
# =============================================================================
#
#  explorar_semelhancas() olha muitas variáveis ao mesmo tempo: que
#  observações se parecem, e que variáveis as separam? O método é escrito na
#  chamada, em metodo = :
#
#  - "pca": a análise de componentes principais, que resume as variáveis em
#    poucos eixos e desenha as observações num mapa. Mora neste arquivo.
#  - "hierarquico": o agrupamento hierárquico, que une as observações
#    parecidas em grupos, e "kmeans", que as divide em torno de centros. As
#    receitas dos dois moram em clara_agrupamentos.R;
#  - "pcoa" e "nmds": os mapas a partir de uma distância, em
#    clara_escalonamentos.R.
#
#  A PCA descreve e não testa. Por isso não há coluna de grupos aqui: um
#  grupo só colore os pontos, em grafico_dispersao(colorir_por = ). As figuras
#  são grafico_dispersao() (o mapa, com as setas das variáveis) e
#  grafico_proporcoes() (a variação que cada componente explica).
# =============================================================================


# A análise --------------------------------------------------------------------

# explorar_semelhancas() -------------------------------------------------------
#' Que observações se parecem, e que variáveis as separam?
#'
#' Reúne várias medidas das mesmas observações (as medidas do corpo de cada peixe, a química de cada amostra de água) e mostra o que elas dizem juntas. Descreve a amostra e não testa diferença nenhuma.
#'
#' Com `metodo = "pca"`, faz a análise de componentes principais. Cada componente é uma soma ponderada das variáveis: a primeira (CP1) é a que mais espalha as observações; a segunda (CP2) é a que mais espalha o que sobrou, e assim por diante. Quando as variáveis andam juntas, poucas componentes guardam quase toda a variação.
#'
#' Com `metodo = "hierarquico"`, faz o agrupamento hierárquico: mede a distância entre cada par de observações, une as mais próximas e repete até sobrar um conjunto só. [grafico_dendrograma()] desenha a árvore, e `numero_grupos = ` diz onde cortá-la.
#'
#' Com `metodo = "kmeans"`, divide as observações no número de grupos que você escreve: cada uma fica no grupo do centro mais próximo, e o centro é a média do grupo. Os primeiros centros são sorteados, e um sorteio só pode parar numa solução pior; por isso são 50 começos, com a semente fixa, e fica o melhor. `$comecos` mostra onde cada um pararia sozinho. A figura é o mapa de [grafico_dispersao()], com os centros.
#'
#' **Qual dos dois?** O hierárquico mostra a árvore inteira, com grupos dentro de grupos, e serve para poucas observações, para dar nome a cada uma e para quando não se sabe quantos grupos esperar. O k-means serve para muitas observações e grupos sem hierarquia, e pode mudar uma observação de grupo no caminho, o que a árvore não faz. Ele procura grupos arredondados, de tamanho e espalhamento parecidos; grupos compridos ele pode partir ao meio. Quando os dois concordam, os grupos são mais confiáveis: no k-means, `$caminhos` traz a comparação com a ligação de Ward.
#'
#' Com `metodo = "pcoa"` ou `"nmds"`, desenha um mapa a partir de uma distância que você escolhe. A PCA só conhece a distância em linha reta; com a abundância de espécies, ela trata a ausência nas duas amostras como semelhança. A PCoA (escalonamento métrico) procura manter as próprias distâncias e diz quanto cada eixo mostra. O NMDS (não métrico) mantém só a ordem delas: serve melhor quando poucas dimensões não bastam para a PCoA, mas os eixos não têm porcentagem, e o fim depende do sorteio do começo. O **stress** diz quanto a ordem se perdeu: até 0,1, bom; até 0,2, serve para a visão geral; acima, o mapa engana. Perto de zero, desconfie: costuma ser falta de dados. Comece pela PCoA, e veja em `$caminhos` se o NMDS concorda.
#'
#' **Que distância?** `"euclidiana"` ou `"manhattan"` para medidas, com `padronizar = `; `"bray_curtis"` para abundâncias, com `transformar = "raiz"` (as muito abundantes pesam menos) ou `"nenhuma"`; `"jaccard"` quando só importa quem está presente. As duas últimas recusam valores negativos e linhas só com zeros, e servem também ao hierárquico, com ligação média ou completa.
#'
#' As escolhas dos agrupamentos vão sempre escritas. O k-means usa só `padronizar` e `numero_grupos`; a distância dele é sempre a euclidiana.
#'
#' - `padronizar = TRUE`, para as variáveis terem o mesmo peso na distância; `FALSE`, só com a mesma unidade em todas.
#' - `distancia = "euclidiana"`, em linha reta, ou `"manhattan"`, a soma das diferenças, em que uma variável muito diferente pesa menos.
#' - `ligacao = "ward"` forma grupos compactos e é o ponto de partida; `"media"` (UPGMA) respeita melhor as distâncias e separa observações estranhas; `"completa"` usa o par mais distante. A ligação simples não entra, porque encadeia as observações num grupo só. `$caminhos` mostra se os grupos mudam com a ligação.
#' - `numero_grupos = `, em quantos grupos cortar; com 1, a árvore fica inteira. `$avaliacao` traz a silhueta média de 2 a 8 grupos e, no k-means, a parte da variação que está entre os grupos, onde se procura o cotovelo.
#'
#' **O agrupamento sempre forma grupos, mesmo quando não há nenhum.** Por isso `$sugestao` compara a maior silhueta com a de nuvens sorteadas com as mesmas correlações e sem grupo nenhum. Se os dados não passam delas, ou se a silhueta fica até 0,25, a sugestão é 1: não cortar.
#'
#' Nunca compare os grupos por ANOVA nas variáveis que os formaram: eles foram feitos para diferir nelas, e o p sai baixo até em números sorteados. Um grupo que já se conhece (a espécie, a população) entra em `grupo_conhecido = `, fora da conta: o resultado traz a tabela dos dois e o índice de Rand ajustado, que vai de perto de 0 (o acaso) a 1 (divisões iguais). Isso descreve, e não testa.
#'
#' Na PCA, duas escolhas vão sempre escritas:
#'
#' - `padronizar = TRUE` dá o mesmo peso a todas as variáveis (a PCA da matriz de correlação). É o que serve a unidades ou escalas diferentes. Com `FALSE` (matriz de covariância), pesa mais a variável que varia mais; só faz sentido quando todas têm a mesma unidade e essa diferença interessa. `$caminhos` mostra as duas lado a lado.
#' - `componentes = ` diz quantas ler. Comece com 2 e veja `$retencao`: a análise paralela conta as componentes que passam do que o acaso daria, e a regra do autovalor maior que 1 costuma ficar com mais. Nenhuma das duas sabe qual componente interessa: nas medidas do corpo, a primeira costuma ser o tamanho, e a forma aparece nas seguintes, mesmo pequenas.
#'
#' Quando não usar a PCA: para saber se grupos diferem, use um teste, porque as cores no mapa não testam nada; para prever uma resposta, use [relacionar_variaveis()] ou [prever_ocorrencia()]; com duas variáveis, a correlação basta. Se quase nenhuma variável se correlaciona com outra, não há o que resumir.
#'
#' @param dados a tabela, uma linha por observação
#' @param variaveis as colunas numéricas, três ou mais (fora da PCA, duas ou mais), como c(comprimento_mm, altura_mm, largura_mm); para muitas com o mesmo começo de nome, starts_with("n_")
#' @param metodo o método: "pca" (componentes principais), "pcoa" (coordenadas principais), "nmds" (escalonamento não métrico), "hierarquico" (agrupamento hierárquico) ou "kmeans" (agrupamento por k-means)
#' @param padronizar TRUE (mesmo peso para todas; na PCA, a matriz de correlação) ou FALSE (pesa mais a que varia mais; a de covariância); sem padrão, porque muda o resultado. Com "bray_curtis" e "jaccard", não se usa
#' @param componentes só na PCA: quantas componentes ler, nas tabelas e nas frases, como 2; sem padrão
#' @param distancia no hierárquico, na PCoA e no NMDS: "euclidiana", "manhattan", "bray_curtis" (abundância) ou "jaccard" (presença); sem padrão
#' @param transformar só com "bray_curtis": "raiz" ou "nenhuma"; sem padrão
#' @param dimensoes só na PCoA e no NMDS: quantas dimensões ler, 2 ou 3; sem padrão
#' @param ligacao só no hierárquico: "ward" (só com a euclidiana), "media" ou "completa"; sem padrão
#' @param numero_grupos só nos agrupamentos: em quantos grupos dividir, como 3; 1 não divide; sem padrão
#' @param grupo_conhecido só nos agrupamentos, opcional: a coluna de um grupo que já se conhece, como especie, para comparar com os grupos formados; não entra na conta
#' @param rotulo_conhecido o nome do grupo conhecido nas figuras e frases, como "a espécie", com o artigo; sem ele, vai "a coluna" e o nome dela
#' @param rotulos os nomes das variáveis nas tabelas, figuras e frases, como c(massa_g = "Massa (g)"); as que faltarem vão com o nome da coluna
#' @param simulacoes quantas vezes repetir o sorteio: o da análise paralela (padrão 500) ou o das nuvens sem grupos (padrão 100)
#' @param mostrar_codigo TRUE imprime o código R antes do resultado
#'
#' @return Devolve uma lista. Cada parte se abre com $: `$variancia` (uma linha por componente: autovalor, proporção da variação, acumulada e o limite do acaso), `$retencao` (quantas componentes cada regra manteria), `$cargas` (variável por componente: o coeficiente, a correlação da variável com a componente e a contribuição em %), `$variaveis` (média, desvio padrão, faltantes e quanto da variável as componentes lidas representam), `$escores` (a posição de cada observação), `$verificacoes`, `$caminhos` (padronizada ou não), `$amostra`, `$dados` e `$modelo` (o de `prcomp()`).
#'
#'   Nos agrupamentos: `$grupos` (tamanho e silhueta de cada um), `$perfil` (média, desvio padrão e afastamento da média geral, por variável e grupo), `$variaveis` (com `separacao`, a % da variação que está entre os grupos), `$avaliacao` (a silhueta de 2 a 8 grupos), `$sugestao`, `$observacoes` (o grupo de cada linha), `$conhecido` e `$concordancia` (a comparação com o grupo conhecido), `$caminhos` (outras ligações e a outra escala), `$verificacoes`, `$amostra`, `$dados` (com a coluna `grupo_formado`) e `$modelo` (o de `hclust()` ou o de `kmeans()`). No k-means, vem também `$comecos` (a variação dentro dos grupos em que cada um dos 50 começos pararia), e os grupos são numerados da esquerda para a direita do mapa. `$variancia`, `$cargas` e `$escores` são a PCA das mesmas variáveis, só para o mapa de [grafico_dispersao()].
#'
#'   Na PCoA e no NMDS: `$variancia` (os eixos), `$cargas` (a correlação de cada variável com cada eixo), `$variaveis`, `$escores`, `$distancia` (cada par de observações, medida e no mapa), `$caminhos` (o outro método e outras dimensões), `$verificacoes`, `$amostra`, `$dados`, `$distancias` e `$modelo` (o de `cmdscale()` ou o de `metaMDS()`).
#'
#'   A observação sem alguma das variáveis fica de fora, e `$variaveis$faltantes` mostra qual coluna mais tira linhas. Nada é estimado no lugar do que falta.
#'
#'   O sinal de uma componente é arbitrário. A ClaRa o fixa: a variável de maior coeficiente fica positiva.
#'
#' @examples
#' # Dez medidas de 100 barbos.
#' resultado <- morfometria_barbo |>
#'   explorar_semelhancas(variaveis   = c(comprimento_cabeca, comprimento_pre_anal,
#'                                        distancia_pre_dorsal, altura_maxima_corpo,
#'                                        diametro_horizontal_olho),
#'                        metodo      = "pca",
#'                        padronizar  = TRUE,
#'                        componentes = 2)
#' resultado
#'
#' # O mapa: a população só colore os pontos.
#' resultado |>
#'   grafico_dispersao(colorir_por  = populacao,
#'                     rotulo_cores = "População")
#'
#' # As mesmas medidas formam grupos? A silhueta diz que não: a sugestão é 1.
#' agrupados <- morfometria_barbo |>
#'   explorar_semelhancas(variaveis       = c(comprimento_cabeca, comprimento_pre_anal,
#'                                            distancia_pre_dorsal, altura_maxima_corpo,
#'                                            diametro_horizontal_olho),
#'                        metodo          = "hierarquico",
#'                        padronizar      = TRUE,
#'                        distancia       = "euclidiana",
#'                        ligacao         = "ward",
#'                        numero_grupos   = 2,
#'                        grupo_conhecido = populacao)
#' agrupados$sugestao
#'
#' # O k-means com as mesmas medidas concorda com a árvore?
#' divididos <- morfometria_barbo |>
#'   explorar_semelhancas(variaveis     = c(comprimento_cabeca, comprimento_pre_anal,
#'                                          distancia_pre_dorsal, altura_maxima_corpo,
#'                                          diametro_horizontal_olho),
#'                        metodo        = "kmeans",
#'                        padronizar    = TRUE,
#'                        numero_grupos = 2)
#' divididos$caminhos
#'
#' @concept Explorar semelhanças
#' @export
explorar_semelhancas <- function(dados,
                                 variaveis,
                                 metodo,
                                 padronizar       = NULL,
                                 componentes      = NULL,
                                 distancia        = NULL,
                                 transformar      = NULL,
                                 dimensoes        = NULL,
                                 ligacao          = NULL,
                                 numero_grupos    = NULL,
                                 grupo_conhecido  = NULL,
                                 rotulo_conhecido = NULL,
                                 rotulos          = NULL,
                                 simulacoes       = NULL,
                                 mostrar_codigo   = FALSE) {

  # Guardamos os nomes como o aluno os escreveu.
  nome_dados <- nome_do_objeto(substitute(dados), padrao = "dados")
  if (missing(variaveis)) {
    stop("Diga as variáveis, três ou mais, como variaveis = c(comprimento_mm, altura_mm, largura_mm).",
         call. = FALSE)
  }
  variaveis <- nomes_das_colunas(substitute(variaveis), "variaveis", dados)

  # As escolhas que mudam o resultado não têm padrão: são escritas.
  if (missing(metodo)) {
    stop("Escreva o método: metodo = \"pca\" (resumir as variáveis num mapa), \"pcoa\" ou ",
         "\"nmds\" (um mapa a partir de distâncias, como a de Bray-Curtis), \"hierarquico\" ",
         "(formar grupos, com a árvore) ou \"kmeans\" (formar grupos em torno de centros).", call. = FALSE)
  }
  if (!is.element(list(metodo), list("pca", "pcoa", "nmds", "hierarquico", "kmeans"))) {
    stop("metodo aceita só: \"pca\", \"pcoa\", \"nmds\", \"hierarquico\" ou \"kmeans\".", call. = FALSE)
  }
  e_pca    <- metodo == "pca"
  e_mapa   <- is.element(metodo, c("pcoa", "nmds"))
  especies <- de_especies(distancia)
  # A coluna do grupo conhecido, escrita com ou sem aspas.
  conhecido <- if (missing(grupo_conhecido) || is.null(substitute(grupo_conhecido))) NULL else
    rlang::as_name(rlang::ensym(grupo_conhecido))
  if (is.null(padronizar) && !especies && !((e_mapa || metodo == "hierarquico") && is.null(distancia))) {
    stop("Escreva padronizar = TRUE (mesmo peso para todas as variáveis; é o que serve a unidades ",
         "diferentes) ou padronizar = FALSE (pesa mais a que varia mais).", call. = FALSE)
  }
  if (!is.null(padronizar)) conferir_sim_ou_nao(padronizar, "padronizar")
  # Cada método tem as suas escolhas; as do outro não fariam nada.
  if (is.element(metodo, c("pca", "kmeans")) && !is.null(transformar)) {
    stop("transformar acompanha a distância de Bray-Curtis, em \"pcoa\", \"nmds\" e \"hierarquico\". Aqui, ",
         "transforme as colunas no preparo, com mutate().", call. = FALSE)
  }
  if (!e_mapa && !is.null(dimensoes)) {
    stop("dimensoes é da PCoA e do NMDS: ", if (e_pca) "na PCA, escreva componentes." else
      "no agrupamento, escreva numero_grupos.", call. = FALSE)
  }
  if (e_mapa && !is.null(componentes)) {
    stop("componentes é da PCA: na PCoA e no NMDS, escreva dimensoes.", call. = FALSE)
  }
  if (e_mapa && (!is.null(ligacao) || !is.null(numero_grupos))) {
    stop("ligacao e numero_grupos são dos agrupamentos: com metodo = \"", metodo, "\", tire-os.", call. = FALSE)
  }
  if (e_mapa && !is.null(simulacoes)) {
    stop("simulacoes é da PCA e dos agrupamentos: com metodo = \"", metodo, "\", tire.", call. = FALSE)
  }
  if (e_pca && (!is.null(distancia) || !is.null(ligacao) || !is.null(numero_grupos))) {
    stop("distancia, ligacao e numero_grupos são dos agrupamentos: com metodo = \"pca\", tire-os. A PCA de ",
         "outra distância é a PCoA, metodo = \"pcoa\".", call. = FALSE)
  }
  if ((e_pca || e_mapa) && !is.null(conhecido)) {
    stop("No mapa, um grupo só colore os pontos: use grafico_dispersao(colorir_por = ", conhecido,
         ") no lugar de grupo_conhecido.", call. = FALSE)
  }
  if (!e_pca && !e_mapa && !is.null(componentes)) {
    stop("componentes é da PCA: no agrupamento, escreva numero_grupos.", call. = FALSE)
  }
  if (e_pca && is.null(componentes)) {
    stop("Escreva quantas componentes ler, como componentes = 2. Depois, veja em resultado$retencao ",
         "quantas a análise paralela manteria.", call. = FALSE)
  }
  conferir_sim_ou_nao(mostrar_codigo, "mostrar_codigo")
  conferir_rotulo(rotulo_conhecido, "rotulo_conhecido")
  simulacoes <- ou_entao(simulacoes, if (e_pca) 500 else 100)
  if (!numero_inteiro(simulacoes) || simulacoes < 100) {
    stop("simulacoes aceita um número inteiro a partir de 100, como 500.", call. = FALSE)
  }
  usadas  <- conferir_colunas_semelhancas(dados, variaveis, metodo, especies)
  rotulos <- completar_rotulos(rotulos, variaveis)
  if (e_mapa || metodo == "hierarquico") {
    conferir_distancia(dados, variaveis, distancia, padronizar, transformar)
    if (especies) padronizar <- FALSE
  }

  # Os escalonamentos (em clara_escalonamentos.R).
  if (e_mapa) {
    conferir_dimensoes(dimensoes, usadas)
    diferentes <- nrow(unique(stats::na.omit(dados[variaveis])))
    if (diferentes < dimensoes + 2 || (!especies && length(variaveis) < dimensoes)) {
      stop("Para um mapa de ", dimensoes, " dimensões, são precisas pelo menos ", dimensoes + 2,
           " observações diferentes entre si e ", dimensoes, " variáveis. Aqui há ", diferentes, " e ",
           length(variaveis), ".", call. = FALSE)
    }
    resultado <- escalonar_observacoes(dados, nome_dados, variaveis, metodo, distancia, padronizar, transformar,
                                       dimensoes, mostrar_codigo)
    resultado$nomes <- list(
      dados       = nome_dados,
      variaveis   = variaveis,
      rotulos     = rotulos,
      metodo      = metodo,
      padronizar  = padronizar,
      distancia   = distancia,
      transformar = transformar,
      dimensoes   = as.integer(dimensoes),
      analise     = metodo
    )
    return(structure(resultado, class = "clara_semelhancas"))
  }

  # Os agrupamentos (em clara_agrupamentos.R).
  if (!e_pca) {
    conferir_escolhas <- if (metodo == "kmeans") conferir_escolhas_kmeans else conferir_escolhas_hierarquico
    conferir_escolhas(distancia, ligacao, numero_grupos, usadas)
    diferentes <- nrow(unique(stats::na.omit(dados[variaveis])))
    if (metodo == "kmeans" && diferentes < max(3, numero_grupos)) {
      stop("Só há ", diferentes, " observações diferentes entre si, pouco para ", max(2, numero_grupos),
           " grupos: as outras repetem os mesmos valores.", call. = FALSE)
    }
    if (!is.null(conhecido)) conferir_grupo_conhecido(dados, conhecido, variaveis)
    resultado <- agrupar_observacoes(dados, nome_dados, variaveis, metodo, padronizar, distancia, transformar,
                                     ligacao, numero_grupos, conhecido, simulacoes, mostrar_codigo)
    resultado$nomes <- list(
      dados            = nome_dados,
      variaveis        = variaveis,
      rotulos          = rotulos,
      metodo           = metodo,
      padronizar       = padronizar,
      distancia        = distancia,
      transformar      = transformar,
      ligacao          = ligacao,
      numero_grupos    = as.integer(numero_grupos),
      grupo_conhecido  = conhecido,
      rotulo_conhecido = ou_entao(rotulo_conhecido, if (!is.null(conhecido)) paste("a coluna", conhecido)),
      simulacoes       = simulacoes,
      analise          = metodo
    )
    return(structure(resultado, class = "clara_semelhancas"))
  }
  conferir_componentes(componentes, min(length(variaveis), usadas - 1))

  # Rodamos a receita, mostrando o código antes, se o aluno pediu.
  resultado <- executar_receita(
    receita = preencher_receita(receita_pca, list(
      DADOS       = nome_dados,
      VARIAVEIS   = escrever_colunas(variaveis),
      PADRONIZAR  = padronizar,
      MATRIZ      = if (padronizar) "cor" else "cov",
      NOME_MATRIZ = if (padronizar) "correlação" else "covariância",
      COMPONENTES = componentes,
      SIMULACOES  = format(simulacoes, scientific = FALSE)
    )),
    objetos        = rlang::set_names(list(dados), nome_dados),
    pacotes        = c("dplyr", "tidyr"),
    mostrar_codigo = mostrar_codigo
  )

  # Anotamos o que foi analisado; as outras funções vão precisar.
  resultado$nomes <- list(
    dados       = nome_dados,
    variaveis   = variaveis,
    rotulos     = rotulos,
    metodo      = metodo,
    padronizar  = padronizar,
    componentes = as.integer(componentes),
    simulacoes  = simulacoes,
    analise     = metodo
  )
  structure(resultado, class = "clara_semelhancas")
}

# TRUE para um número inteiro só, como 2.
numero_inteiro <- function(x) {
  is.numeric(x) && length(x) == 1 && is.finite(x) && x == round(x)
}

# As colunas como código R, em linhas que cabem na tela.
escrever_colunas <- function(colunas) {
  linhas <- strwrap(toString(colunas), width = 70)
  paste0("c(", paste(linhas, collapse = "\n                 "), ")")
}

# Confere se as colunas existem e se servem ao método. Devolve quantas linhas
# têm todas as variáveis.
conferir_colunas_semelhancas <- function(dados, variaveis, metodo, especies = FALSE) {
  e_pca    <- metodo == "pca"
  o_metodo <- switch(metodo, pca = "A PCA", pcoa = "A PCoA", nmds = "O NMDS", permanova = "A PERMANOVA", "O agrupamento")
  if (!is.data.frame(dados)) stop("dados precisa ser uma tabela.", call. = FALSE)
  faltam <- setdiff(variaveis, names(dados))
  if (length(faltam)) {
    stop("Coluna não encontrada nos dados: ", toString(faltam), ".", call. = FALSE)
  }
  if (any(make.names(variaveis) != variaveis)) {
    stop("Use nomes de coluna sem espaços nem símbolos, como peso_g. Renomeie com rename().",
         call. = FALSE)
  }
  if (anyDuplicated(variaveis)) {
    stop("A mesma coluna aparece duas vezes: ",
         toString(unique(variaveis[duplicated(variaveis)])), ".", call. = FALSE)
  }
  if (!e_pca && length(variaveis) < 2) {
    stop(o_metodo, " compara as observações por duas variáveis ou mais.",
         if (metodo == "permanova") " Com uma só, escreva resposta = no lugar de variaveis =: é a ANOVA.", call. = FALSE)
  }
  reservados <- intersect(variaveis, c("grupo", "formado", "grupo_formado", "variavel", "valor", "linha_da_base",
                                       "componente", "correlacao", "rotulo"))
  if (!e_pca && length(reservados)) {
    stop(o_metodo, " usa o nome ", reservados[1], " por dentro. Renomeie a coluna com rename().",
         call. = FALSE)
  }
  if (e_pca && length(variaveis) < 3) {
    stop("A PCA resume três variáveis ou mais. Com duas, use relacionar_variaveis() com ",
         "correlacao = \"pearson\".", call. = FALSE)
  }
  numericas <- vapply(dados[variaveis], is.numeric, logical(1))
  if (!all(numericas)) {
    stop(o_metodo, " pede variáveis numéricas; ", toString(variaveis[!numericas]), " não é. Um grupo ",
         "não entra na conta: use-o ",
         if (metodo == "permanova") "em grupos = ." else
           if (is.element(metodo, c("pca", "pcoa", "nmds"))) "para colorir os pontos, em grafico_dispersao(colorir_por = )." else
           "para comparar, em grupo_conhecido = .", call. = FALSE)
  }
  if (any(vapply(dados[variaveis], function(x) any(is.infinite(x)), logical(1)))) {
    stop("Há valor infinito numa das variáveis; o logaritmo de zero, por exemplo, dá -Inf. ",
         "Confira a transformação no preparo.", call. = FALSE)
  }
  completas <- stats::complete.cases(dados[variaveis])
  if (sum(completas) < 5) {
    faltantes <- colSums(is.na(dados[variaveis]))
    pior <- names(which.max(faltantes))
    stop("Só ", sum(completas), " linhas têm todas as variáveis, e ", sub("^A ", "a ", sub("^O ", "o ", o_metodo)),
         " precisa de pelo menos 5.",
         if (max(faltantes) > 0) paste0(" A coluna com mais valores faltando é ", pior, " (",
                                        max(faltantes), "): tente sem ela."), call. = FALSE)
  }
  constantes <- vapply(dados[completas, variaveis], function(x) diff(range(x)) == 0, logical(1))
  # Uma espécie pode estar em todas as amostras, ou em nenhuma das usadas.
  if (any(constantes) && !especies) {
    stop("Sem variação nas linhas usadas: ", toString(variaveis[constantes]),
         ". Uma coluna que não varia não separa as observações; tire-a.", call. = FALSE)
  }
  if (is.element(metodo, c("hierarquico", "kmeans")) && sum(completas) > 3000) {
    stop("São ", sum(completas), " observações, e a silhueta compara cada par: acima de 3000, fica ",
         "lento. Agrupe as médias por local, espécie ou data.", call. = FALSE)
  }
  sum(completas)
}

# Confere quantas componentes ler, na PCA.
conferir_componentes <- function(componentes, maximo) {
  if (!numero_inteiro(componentes) || componentes < 1 || componentes > maximo) {
    stop("componentes aceita um número inteiro de 1 a ", maximo, ", como 2.", call. = FALSE)
  }
}


# A receita da PCA -------------------------------------------------------------

receita_pca <- '
# 1. As observações com todas as variáveis. A PCA não aceita valor faltando:
#    a linha incompleta fica de fora, e nada é estimado no lugar.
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

# 2. A PCA. center = TRUE desconta a média de cada variável. scale. = TRUE
#    também divide pelo desvio padrão (matriz de correlação); FALSE não divide
#    (matriz de covariância).
modelo <- prcomp(medidas, center = TRUE, scale. = <<PADRONIZAR>>)

# Com poucas observações, as últimas componentes não têm variação: ficam só as
# que têm.
quantas <- sum(modelo$sdev > 1e-8 * modelo$sdev[1])
nomes_cp <- paste0("CP", seq_len(quantas))

# O sinal de uma componente é arbitrário: o R pode dar o espelho do mapa. Aqui,
# a variável de maior coeficiente fica sempre positiva.
sinal <- apply(modelo$rotation, 2, function(v) sign(v[which.max(round(abs(v), 8))]))
modelo$rotation <- sweep(modelo$rotation, 2, sinal, "*")
modelo$x        <- sweep(modelo$x, 2, sinal, "*")
coeficientes <- modelo$rotation[, seq_len(quantas), drop = FALSE]
escores      <- modelo$x[, seq_len(quantas), drop = FALSE]
colnames(coeficientes) <- colnames(escores) <- nomes_cp

# 3. Análise paralela: quanto cada componente explicaria só por acaso?
#    Embaralhar cada coluna em separado desfaz a relação entre as variáveis e
#    mantém os valores de cada uma. set.seed() faz a conta se repetir igual.
#    O autovalor é a variância da componente.
set.seed(1)
acaso <- replicate(<<SIMULACOES>>, {
  embaralhadas <- apply(as.matrix(medidas), 2, sample)
  eigen(<<MATRIZ>>(embaralhadas), symmetric = TRUE, only.values = TRUE)$values[seq_len(quantas)]
})
variancia <- tibble(
  componente   = factor(nomes_cp, levels = nomes_cp),
  autovalor    = modelo$sdev[seq_len(quantas)]^2,
  proporcao    = autovalor / sum(autovalor),
  acumulada    = cumsum(proporcao),
  limite_acaso = apply(acaso, 1, quantile, probs = 0.95, names = FALSE)
)

# Quantas componentes cada regra manteria. Na análise paralela, contam as
# primeiras, enquanto passam do limite do acaso. O autovalor médio é 1 na
# matriz de correlação.
autovalor_medio <- sum(variancia$autovalor) / ncol(medidas)
retencao <- tibble(
  regra       = c("análise paralela", if (<<PADRONIZAR>>) "autovalor maior que 1" else "autovalor maior que a média"),
  componentes = c(sum(cumprod(variancia$autovalor > variancia$limite_acaso)),
                  sum(variancia$autovalor > autovalor_medio))
)

# 4. As cargas. coeficiente: o peso da variável na soma que forma a componente.
#    correlacao: da variável com a componente, de -1 a 1, a mais fácil de ler.
#    contribuicao: a parte da componente que vem da variável, em %.
correlacoes <- cor(medidas, escores)
cargas <- as_tibble(coeficientes) |>
  mutate(variavel = factor(names(medidas), levels = names(medidas))) |>
  pivot_longer(-variavel, names_to = "componente", values_to = "coeficiente") |>
  mutate(
    componente   = factor(componente, levels = nomes_cp),
    correlacao   = as.vector(t(correlacoes)),
    contribuicao = 100 * coeficiente^2
  )

# 5. Cada variável. representacao: a parte da variação dela que as componentes
#    lidas guardam (a soma das correlações ao quadrado).
entre_si <- cor(medidas)
diag(entre_si) <- NA
variaveis <- tibble(
  variavel         = factor(names(medidas), levels = names(medidas)),
  faltantes        = vapply(<<DADOS>>[names(medidas)], function(x) sum(is.na(x)), integer(1), USE.NAMES = FALSE),
  media            = vapply(medidas, mean, numeric(1), USE.NAMES = FALSE),
  dp               = vapply(medidas, sd, numeric(1), USE.NAMES = FALSE),
  maior_correlacao = apply(abs(entre_si), 1, max, na.rm = TRUE),
  representacao    = rowSums(correlacoes[, seq_len(<<COMPONENTES>>), drop = FALSE]^2)
)

# 6. O que conferir antes de ler. O KMO vai de 0 a 1 e compara as correlações
#    com as que sobram quando se descontam as outras variáveis: alto, as
#    variáveis têm muito em comum. Sem observações bastantes, não se calcula.
kmo <- NA_real_
if (nrow(medidas) > ncol(medidas) && rcond(cor(medidas)) > 1e-12) {
  inversa  <- solve(cor(medidas))
  parciais <- -inversa / sqrt(outer(diag(inversa), diag(inversa)))
  diag(parciais) <- NA
  kmo <- sum(entre_si^2, na.rm = TRUE) /
    (sum(entre_si^2, na.rm = TRUE) + sum(parciais^2, na.rm = TRUE))
}
somas         <- rowSums(medidas)
soma_fixa     <- all(medidas >= 0) && min(abs(mean(somas) / c(1, 100) - 1)) < 0.1 && sd(somas) / mean(somas) < 0.05
razao_var     <- max(variaveis$dp)^2 / min(variaveis$dp)^2
mesmo_sinal   <- max(sum(correlacoes[, 1] > 0), sum(correlacoes[, 1] < 0))
por_variavel  <- nrow(medidas) / ncol(medidas)
pesos         <- 100 * sweep(escores[, 1:2]^2, 2, colSums(escores[, 1:2]^2), "/")
isoladas      <- sum(variaveis$maior_correlacao < 0.3)
maior_r       <- max(variaveis$maior_correlacao)
verificacoes <- tibble(
  verificacao = c("observações por variável", "KMO", "variáveis sem correlação de 0,3 com outra",
                  "maior correlação entre duas variáveis", "maior variância dividida pela menor",
                  "variáveis com o mesmo sinal na CP1", "soma das variáveis em cada linha",
                  "maior peso de uma observação na CP1 ou na CP2 (%)"),
  valor   = c(por_variavel, kmo, isoladas, maior_r, razao_var, mesmo_sinal, mean(somas), max(pesos)),
  leitura = c(
    case_when(por_variavel <= 1 ~ "mais variáveis que observações: o mapa descreve só esta amostra",
              por_variavel < 5  ~ "poucas observações: as cargas mudam de uma amostra para outra",
              .default          = "suficientes"),
    case_when(is.na(kmo) ~ "não se calcula com estes dados",
              kmo < 0.5  ~ "baixo: as variáveis têm pouco em comum",
              kmo < 0.7  ~ "razoável",
              .default   = "bom: as variáveis têm muito em comum"),
    if_else(isoladas == 0, "nenhuma está isolada", "estas não se resumem com as outras"),
    case_when(maior_r > 0.999 ~ "duas colunas dizem o mesmo e contam em dobro: deixe uma",
              maior_r > 0.95  ~ "muito alta: duas colunas dizem quase o mesmo",
              .default        = "sem colunas repetidas"),
    case_when(razao_var <= 10 ~ "variâncias parecidas",
              <<PADRONIZAR>>  ~ "muito diferentes; a padronização desconta isso",
              .default        = "muito diferentes: as de maior variância dominam as componentes"),
    if_else(mesmo_sinal == ncol(medidas), "todas crescem juntas: a CP1 é um eixo geral, como o tamanho",
            "a CP1 separa variáveis em sentidos opostos"),
    if_else(soma_fixa, "quase fixa, como em porcentagens: são dados de composição", "não é fixa"),
    if_else(max(pesos) > 30,
            paste("alto: confira a linha", dados_analise$linha_da_base[which.max(apply(pesos, 1, max))], "da base"),
            "nenhuma observação domina")
  )
)

# 7. A mesma PCA com e sem a padronização: muda muito?
resumir_pca <- function(padronizada) {
  pca <- prcomp(medidas, center = TRUE, scale. = padronizada)
  proporcao <- pca$sdev^2 / sum(pca$sdev^2)
  tibble(
    padronizar    = padronizada,
    matriz        = if_else(padronizada, "correlação", "covariância"),
    cp1           = proporcao[1],
    cp2           = proporcao[2],
    principal_cp1 = names(medidas)[which.max(round(pca$rotation[, 1]^2, 8))],
    contribuicao  = 100 * max(pca$rotation[, 1]^2)
  )
}
caminhos <- bind_rows(resumir_pca(TRUE), resumir_pca(FALSE))

# 8. Tudo junto, numa lista com partes nomeadas.
list(
  variancia    = variancia,
  retencao     = retencao,
  cargas       = cargas,
  variaveis    = variaveis,
  escores      = bind_cols(select(dados_analise, linha_da_base), as_tibble(escores)),
  verificacoes = verificacoes,
  caminhos     = caminhos,
  amostra      = amostra,
  dados        = dados_analise,
  modelo       = modelo
)
'


# As receitas da PCA para qualquer análise ------------------------------------

# Os marcadores próprios (ver marcadores_da_analise()).
marcadores_semelhancas <- function(resultado) {
  if (!inherits(resultado, "clara_semelhancas")) return(list())
  nomes <- resultado$nomes
  if (nomes$analise != "pca") {
    return(list(
      METODO           = nomes$metodo,
      DIMENSOES        = nomes$dimensoes,
      TRANSFORMAR      = ou_entao(nomes$transformar, "nenhuma"),
      COMO_ENTRARAM    = como_entraram(nomes),
      TRANSPARENCIA_PARES = if (resultado$amostra$usadas > 60) 0.15 else 0.4,
      LINHA_DO_AJUSTE  = linha_do_ajuste(resultado),
      LEITURA_DO_AJUSTE = leitura_do_ajuste(resultado),
      ROTULOS          = escrever_rotulos(nomes$rotulos),
      PADRONIZAR       = nomes$padronizar,
      LIGACAO          = nomes$ligacao,
      NOME_DISTANCIA   = if (!is.null(nomes$distancia)) distancias_clara[[nomes$distancia]][["nome"]],
      NOME_LIGACAO     = if (!is.null(nomes$ligacao)) ligacoes_clara[[nomes$ligacao]][["nome"]],
      ROTULO_CONHECIDO = ou_entao(nomes$rotulo_conhecido, ""),
      SIMULACOES       = if (!is.null(nomes$simulacoes)) format(nomes$simulacoes, scientific = FALSE)
    ))
  }
  list(
    ROTULOS     = escrever_rotulos(nomes$rotulos),
    PADRONIZAR  = nomes$padronizar,
    COMPONENTES = nomes$componentes,
    SIMULACOES  = format(nomes$simulacoes, scientific = FALSE)
  )
}

# As frases da PCA.
receitas_textos$pca <- '
# 1. Números com vírgula decimal, e o que se repete nas frases.
com_virgula <- function(x, casas = <<CASAS>>) {
  formatC(x, format = "f", digits = casas, decimal.mark = ",")
}
porcento <- function(x) paste0(com_virgula(100 * x, 1), "%")
juntar   <- function(x) str_flatten_comma(x, last = " e ")
contar   <- function(n, um, varios) paste(n, if_else(n == 1, um, varios))

# 2. As peças do resultado que as frases usam.
rotulos      <- <<ROTULOS>>
amostra      <- <<RESULTADO>>$amostra
variancia    <- <<RESULTADO>>$variancia
retencao     <- <<RESULTADO>>$retencao
variaveis    <- <<RESULTADO>>$variaveis |>
  mutate(rotulo = rotulos[as.character(variavel)])
caminhos     <- <<RESULTADO>>$caminhos |>
  mutate(principal = rotulos[principal_cp1])
verificacoes <- <<RESULTADO>>$verificacoes
valor_de     <- function(qual) verificacoes$valor[verificacoes$verificacao == qual]
lidas        <- seq_len(<<COMPONENTES>>)
paralela     <- retencao$componentes[1]
autovalor    <- retencao$componentes[2]

# 3. A amostra e a escala das variáveis.
faltas <- variaveis |> filter(faltantes > 0) |> arrange(desc(faltantes)) |> head(3)
texto_amostra <- paste0(
  "A análise de componentes principais (PCA) reuniu ", nrow(variaveis), " variáveis de ",
  amostra$usadas, " observações, ",
  if (<<PADRONIZAR>>) "padronizadas para terem o mesmo peso (matriz de correlação)." else
    "na escala original (matriz de covariância).",
  if (amostra$excluidas > 0) {
    paste0(" De ", amostra$total, " linhas da base, ",
           contar(amostra$excluidas, "ficou", "ficaram"), " de fora por falta de alguma variável; as que mais faltaram: ",
           juntar(paste0(faltas$rotulo, " (", faltas$faltantes, ")")), ".")
  }
)

# 4. Quanto cada componente lida explica.
texto_variancia <- paste0(
  if (length(lidas) == 1) "A primeira componente (CP1) explicou " else "As componentes explicaram ",
  if (length(lidas) == 1) porcento(variancia$proporcao[1]) else
    juntar(paste0(porcento(variancia$proporcao[lidas]), " (", variancia$componente[lidas], ")")),
  " da variação",
  if (length(lidas) > 1) paste0(", num total de ", porcento(variancia$acumulada[max(lidas)])), "."
)

# 5. Por que esse número de componentes.
texto_retencao <- paste0(
  "A análise paralela (<<SIMULACOES>> repetições, percentil 95) manteve ",
  contar(paralela, "componente", "componentes"), ", e a regra do ", retencao$regra[2], ", ", autovalor, ".",
  case_when(
    length(lidas) == paralela ~ "",
    length(lidas) > paralela ~
      paste0(" Aqui ", if_else(length(lidas) == 1, "foi lida ", "foram lidas "), length(lidas),
             ": o que passa da análise paralela pode ser acaso, e a leitura se apoia no que as variáveis significam."),
    .default = paste0(" Aqui ", if_else(length(lidas) == 1, "foi lida 1.", paste0("foram lidas ", length(lidas), ".")))
  )
)

# 6. O que cada componente separa: as variáveis com correlação de pelo menos
#    0,5 com ela, das mais fortes para as mais fracas, até quatro de cada lado.
#    As frases vão até a terceira componente; a tabela traz as outras.
ler_componente <- function(qual) {
  linhas <- <<RESULTADO>>$cargas |>
    filter(componente == paste0("CP", qual), abs(correlacao) >= 0.5) |>
    mutate(rotulo = rotulos[as.character(variavel)]) |>
    arrange(desc(abs(correlacao)))
  if (nrow(linhas) == 0) {
    fracas <- <<RESULTADO>>$cargas |>
      filter(componente == paste0("CP", qual)) |>
      mutate(rotulo = rotulos[as.character(variavel)])
    acima  <- slice_max(fracas, correlacao, n = 1, with_ties = FALSE)
    abaixo <- slice_min(fracas, correlacao, n = 1, with_ties = FALSE)
    return(paste0("Na CP", qual, ", todas as correlações ficam abaixo de 0,5, sem o sinal; ela opõe sobretudo ", acima$rotulo,
                  " (", com_virgula(acima$correlacao), ") a ", abaixo$rotulo, " (", com_virgula(abaixo$correlacao), ")."))
  }
  listar <- function(lado) {
    mais <- nrow(lado) - 4
    citadas <- paste0(head(lado$rotulo, 4), " (", com_virgula(head(lado$correlacao, 4)), ")")
    if (mais > 0) juntar(c(citadas, paste("mais", mais))) else juntar(citadas)
  }
  sobem  <- filter(linhas, correlacao > 0)
  descem <- filter(linhas, correlacao < 0)
  paste0("A CP", qual, " ",
         if (nrow(sobem) > 0) paste0("cresce com ", listar(sobem)),
         if (nrow(sobem) > 0 && nrow(descem) > 0) " e ",
         if (nrow(descem) > 0) paste0("diminui com ", listar(descem)), ".")
}
texto_cargas <- paste(vapply(head(lidas, 3), ler_componente, character(1)), collapse = " ")
texto_cargas <- paste0(texto_cargas,
                       if (length(lidas) > 3) " As cargas das outras componentes estão na tabela.",
                       " Entre parênteses, a correlação da variável com a componente.")

# 7. Padronizar mudou o resultado?
descrever <- function(caminho) {
  paste0("a CP1 explica ", porcento(caminho$cp1), ", e a variável que mais pesa nela é ",
         caminho$principal, " (", com_virgula(caminho$contribuicao, 0), "% da CP1)")
}
texto_caminhos <- paste0("Com a matriz de correlação, ", descrever(caminhos[1, ]),
                         "; com a de covariância, ", descrever(caminhos[2, ]), ".")

# 8. Os alertas: o que pede cuidado nesta PCA.
eixo_geral <- valor_de("variáveis com o mesmo sinal na CP1") == nrow(variaveis)
isoladas   <- variaveis |> filter(maior_correlacao < 0.3)
mal_vistas <- variaveis |> filter(representacao < 0.3)
kmo        <- valor_de("KMO")
alertas <- c(
  if (paralela == 0) {
    paste("Nenhuma componente passou do que o acaso daria: estas variáveis quase não têm variação em comum,",
          "e a PCA não as resume.")
  },
  if (!<<PADRONIZAR>> && valor_de("maior variância dividida pela menor") > 10) {
    paste0("As variâncias são muito diferentes, e ", caminhos$principal[2],
           " domina a CP1 por variar mais, não por ser mais importante. Com unidades diferentes, padronize.")
  },
  if (str_detect(verificacoes$leitura[7], "composição")) {
    paste("As variáveis somam quase um total fixo, como as porcentagens: quando uma sobe, outras descem",
          "por força da conta. Leia as cargas como trocas entre partes, e não como aumento de cada uma;",
          "a alternativa é a PCA dos logaritmos centrados (clr).")
  },
  if (valor_de("observações por variável") <= 1) {
    paste("Há mais variáveis que observações. O mapa descreve esta amostra, mas as cargas podem mudar",
          "muito em outra.")
  } else if (valor_de("observações por variável") < 5) {
    "Há menos de 5 observações por variável: as cargas podem mudar de uma amostra para outra."
  },
  if (valor_de("maior peso de uma observação na CP1 ou na CP2 (%)") > 30) {
    paste0("Uma observação só responde por ", com_virgula(valor_de("maior peso de uma observação na CP1 ou na CP2 (%)"), 0),
           "% de uma das duas primeiras componentes (", str_remove(verificacoes$leitura[8], "alto: confira a "),
           "): confira o valor e refaça a PCA sem ela para ver se o mapa muda.")
  },
  if (valor_de("maior correlação entre duas variáveis") > 0.999) {
    "Há duas colunas que dizem o mesmo (correlação acima de 0,999), e por isso contam em dobro: deixe uma."
  },
  if (nrow(isoladas) > 0) {
    paste0("Sem correlação de 0,3 com nenhuma outra: ", juntar(isoladas$rotulo),
           ". A PCA não resume variável isolada; olhe-a em separado.")
  },
  if (!is.na(kmo) && kmo < 0.5) {
    paste0("O KMO é baixo (", com_virgula(kmo, 2), "): as variáveis têm pouco em comum.")
  },
  if (eixo_geral && variancia$proporcao[1] > 0.5) {
    paste0("Todas as variáveis crescem com a CP1: ela é um eixo geral. Em medidas do corpo, é o tamanho, e ",
           "as diferenças de forma estão nas componentes seguintes, mesmo quando explicam pouco",
           if (length(lidas) == 1) "; para lê-las, escreva componentes = 2 ou 3", ".")
  }
)
texto_alerta <- paste(alertas, collapse = " ")

# 9. O que a PCA não diz.
texto_limites <- paste("A PCA descreve esta amostra e não testa diferenças. Grupos separados no mapa são",
                       "uma pista, e a comparação entre eles pede um teste.")

# 10. Síntese.
texto_sintese <- paste0(
  if (length(lidas) == 1) "Uma componente resumiu " else paste("As", length(lidas), "componentes lidas resumiram "),
  porcento(variancia$acumulada[max(lidas)]), " da variação das ", nrow(variaveis), " variáveis",
  if (nrow(mal_vistas) > 0) {
    paste0("; ", if (nrow(mal_vistas) > 4) contar(nrow(mal_vistas), "variável", "variáveis") else juntar(mal_vistas$rotulo),
           if_else(nrow(mal_vistas) == 1, " ficou", " ficaram"), " pouco ",
           if_else(nrow(mal_vistas) == 1, "representada", "representadas"), " (menos de 30%)")
  }, "."
)

# 11. A nota da tabela e a legenda da figura.
texto_nota_tabela <- paste0(
  "Correlação de cada variável com as componentes principais (CP). Representação: parte da variação da ",
  "variável guardada pelas componentes da tabela. ",
  if (<<PADRONIZAR>>) "Variáveis padronizadas." else "Variáveis na escala original.", " n = ", amostra$usadas, "."
)
texto_legenda_figura <- paste0(
  "Mapa da análise de componentes principais. Cada ponto é uma observação (*n* = ", amostra$usadas,
  "), e pontos próximos têm valores parecidos. As setas, quando há, são as variáveis mais bem representadas no plano: ",
  "apontam para onde a variável cresce, e setas próximas indicam variáveis que andam juntas. Nos eixos, a ",
  "porcentagem da variação explicada; os escores estão em desvios padrão."
)

# 12. Todas as frases, numa lista com partes nomeadas.
list(
  amostra        = texto_amostra,
  variancia      = texto_variancia,
  cargas         = texto_cargas,
  retencao       = texto_retencao,
  caminhos       = texto_caminhos,
  alerta         = texto_alerta,
  limites        = texto_limites,
  sintese        = texto_sintese,
  nota_tabela    = texto_nota_tabela,
  legenda_figura = texto_legenda_figura
) |>
  lapply(as.character)
'

# A tabela de exibir_resumo(): as cargas e, embaixo, a variação explicada.
receitas_tabela_resumo$pca <- function(resultado) {
  lidas <- paste0("CP", seq_len(resultado$nomes$componentes))
  # Com muitas componentes, a tabela não cabe na página; ficam as seis primeiras.
  if (length(lidas) > 6) lidas <- lidas[1:6]
  paste0('<<NUMEROS>>

# 2. Uma linha por variável, com a correlação dela com cada componente.
rotulos <- <<ROTULOS>>
lidas   <- c(', paste0('"', lidas, '"', collapse = ", "), ')
linhas  <- <<RESULTADO>>$cargas |>
  filter(componente %in% lidas) |>
  transmute(Variável = rotulos[as.character(variavel)], componente, texto = com_virgula(round(correlacao, <<CASAS>>) + 0, <<CASAS>>)) |>
  pivot_wider(names_from = componente, values_from = texto) |>
  mutate(`Representação (%)` = com_virgula(100 * <<RESULTADO>>$variaveis$representacao, 1))

# 3. Embaixo, uma linha por medida das componentes.
medidas <- <<RESULTADO>>$variancia |>
  filter(componente %in% lidas) |>
  transmute(
    componente,
    Autovalor                = com_virgula(autovalor, 2),
    `Variação explicada (%)` = com_virgula(100 * proporcao, 1),
    `Variação acumulada (%)` = com_virgula(100 * acumulada, 1)
  ) |>
  pivot_longer(-componente, names_to = "Variável", values_to = "texto") |>
  pivot_wider(names_from = componente, values_from = texto) |>
  mutate(`Representação (%)` = "")
tabela <- bind_rows(linhas, medidas)

# 4. A tabela no tema escolhido, com uma linha antes das medidas.
tabela |>
  <<TEMA>> |>
  hline(i = nrow(linhas)) <<NOTA>>')
}


# As figuras da PCA ------------------------------------------------------------

# O mapa das observações com as setas das variáveis (biplot), chamado por
# grafico_dispersao(). Na PCA, pontos e setas ficam na mesma escala de
# correlação: os escores são divididos pelo desvio padrão da componente. Nos
# mapas de distâncias (PCoA, NMDS e PERMANOVA), os pontos ficam como estão,
# porque é a distância entre eles que se lê.
grafico_dispersao_pca <- function(resultado, nome_resultado, eixos, setas, rotulo_x, rotulo_y,
                                  titulo, explicacao, coluna_cores, rotulo_cores, vetor_cores,
                                  contorno, mostrar_stress, tamanho_texto, fonte, mostrar_codigo) {
  analise   <- resultado$nomes$analise
  permanova <- analise == "permanova"
  agrupada  <- is.element(analise, c("hierarquico", "kmeans"))
  distancia <- is.element(analise, c("pcoa", "nmds", "permanova")) || de_especies(resultado$nomes$distancia)
  # Nos agrupamentos, as cores são as dos grupos formados, como no dendrograma;
  # na PERMANOVA, as dos grupos comparados.
  if (agrupada && is.null(coluna_cores) && nrow(resultado$grupos) > 1) {
    coluna_cores <- "grupo_formado"
    rotulo_cores <- ou_entao(rotulo_cores, "Grupo")
    vetor_cores  <- cores_dos_grupos(vetor_cores)
  }
  if (permanova && is.null(coluna_cores)) {
    coluna_cores <- resultado$nomes$grupos
    rotulo_cores <- ou_entao(rotulo_cores, resultado$nomes$rotulo_grupos)
    vetor_cores  <- cores_dos_grupos(vetor_cores)
  }
  if (is.element(analise, c("pcoa", "nmds")) && !is.null(coluna_cores)) vetor_cores <- cores_dos_grupos(vetor_cores)
  formados   <- identical(coluna_cores, "grupo_formado")
  comparados <- permanova && identical(coluna_cores, resultado$nomes$grupos)
  contorno   <- ou_entao(contorno, comparados)
  conferir_sim_ou_nao(contorno, "contorno")
  if (contorno && is.null(coluna_cores)) {
    stop("contorno cerca os pontos de cada grupo: diga qual, como colorir_por = especie.", call. = FALSE)
  }
  # Só o k-means e a PERMANOVA têm centros: a árvore não os usa.
  # Com muitos grupos, os nomes se cobririam: ficam só na legenda.
  centros <- (formados && analise == "kmeans") || (comparados && nrow(resultado$resumo) <= 6)
  quantas <- nrow(resultado$variancia)
  if (!is.numeric(eixos) || length(eixos) != 2 || anyNA(eixos) || eixos[1] == eixos[2] ||
        !all(is.element(eixos, seq_len(quantas)))) {
    stop("eixos aceita ", if (distancia) "dois eixos diferentes" else "duas componentes diferentes", ", de 1 a ",
         quantas, ", como c(1, 2).", call. = FALSE)
  }
  if (!numero_inteiro(setas) || setas < 0) {
    stop("setas aceita um número inteiro: quantas variáveis ganham seta (0 tira todas).", call. = FALSE)
  }
  p     <- dplyr::n_distinct(resultado$cargas$variavel)
  setas <- min(setas, p)
  cp    <- as.character(resultado$variancia$componente)[eixos]
  as_variaveis <- nome_das_variaveis(resultado$nomes$distancia)
  nome_do_eixo <- function(qual) {
    proporcao <- resultado$variancia$proporcao[eixos[qual]]
    if (is.na(proporcao)) return(cp[qual])
    paste0(cp[qual], " (", formatC(100 * proporcao, format = "f", digits = 1, decimal.mark = ","), "% da variação)")
  }
  stress  <- if (analise == "nmds" && mostrar_stress) resultado$verificacoes$valor[1]
  sem_cor <- !is.null(coluna_cores) && anyNA(resultado$dados[[coluna_cores]])
  texto_explicacao <- paste0(
    "Pontos: ", if (permanova && !is.null(resultado$nomes$unidade)) "unidades" else "observações",
    if (distancia) "; próximos, parecidos na distância usada" else "; próximos, têm valores parecidos",
    if (setas > 0) paste0("; setas: ", if (setas < p)
      paste0("as ", setas, " ", as_variaveis, " mais bem representadas, de ", p) else paste("as", as_variaveis),
      ", no sentido em que crescem"),
    if (formados) paste0("; cores: os grupos formados", if (centros) "; números: os centros deles") else
      if (comparados) if (centros) "; nomes: o centro de cada grupo" else "; cores: os grupos" else
      if (!is.null(coluna_cores)) "; as cores não entram na conta",
    if (contorno) "; contorno: a volta dos pontos de cada grupo", ".")

  preparo <- c(
    if (!is.null(coluna_cores)) trecho_de_cores(vetor_cores),
    paste0(if (distancia) '
# Os dois eixos do mapa, ao lado dos dados.
pontos <- <<RESULTADO>>$dados |>
  mutate(
    x = <<RESULTADO>>$escores$<<CPX>>,
    y = <<RESULTADO>>$escores$<<CPY>>' else '
# Os escores nas duas componentes, em desvios padrão, ao lado dos dados.
pontos <- <<RESULTADO>>$dados |>
  mutate(
    x = <<RESULTADO>>$escores$<<CPX>> / sd(<<RESULTADO>>$escores$<<CPX>>),
    y = <<RESULTADO>>$escores$<<CPY>> / sd(<<RESULTADO>>$escores$<<CPY>>)',
    if (!is.null(coluna_cores)) paste0(',
    <<GRUPOS>> = ', if (sem_cor) 'coalesce(as.character(<<GRUPOS>>), "sem informação") |>
      factor(levels = c(levels(factor(<<GRUPOS>>)), "sem informação"))' else 'factor(<<GRUPOS>>)'), '
  )
# O mapa é um quadrado com o zero no meio, na mesma escala nos dois eixos.
limite <- 1.05 * max(abs(c(pontos$x, pontos$y)))'),
    if (formados) '
nomes_dos_grupos <- paste0(<<RESULTADO>>$grupos$grupo, " (n = ", <<RESULTADO>>$grupos$n, ")")',
    if (contorno) '
# O contorno de cada grupo: os pontos de fora, ligados (chull).
contornos <- pontos |>
  slice(chull(x, y), .by = <<GRUPOS>>)',
    if (centros) '
# O centro de cada grupo: a média dos seus pontos, também no mapa.
centros <- pontos |>
  summarise(x = mean(x), y = mean(y), .by = <<GRUPOS>>)',
    if (setas > 0) '
# As setas: a correlação de cada variável com os dois eixos, das mais bem
# representadas no plano para as menos. Todas crescem no mesmo fator, para
# caberem entre os pontos.
rotulos  <- <<ROTULOS>>
variaveis_do_mapa <- <<RESULTADO>>$cargas |>
  filter(componente %in% c("<<CPX>>", "<<CPY>>")) |>
  select(variavel, componente, correlacao) |>
  pivot_wider(names_from = componente, values_from = correlacao) |>
  transmute(rotulo = rotulos[as.character(variavel)], x = <<CPX>>, y = <<CPY>>) |>
  slice_max(x^2 + y^2, n = <<SETAS>>, with_ties = FALSE)
fator <- 0.75 * limite / max(abs(c(variaveis_do_mapa$x, variaveis_do_mapa$y)))
# O nome fica na ponta da seta. Os pontos sem nome, ao longo dela, fazem os
# nomes se afastarem das setas.
nomes_das_setas <- variaveis_do_mapa |>
  expand_grid(parte = seq(0.4, 1, by = 0.1)) |>
  mutate(rotulo = if_else(parte == 1, rotulo, ""),
         x = fator * parte * x, y = fator * parte * y)',
    if (centros && setas > 0) '
# Pontos sem nome em volta de cada centro fazem os nomes desviarem dele.
em_volta <- centros |>
  expand_grid(dx = <<VOLTA_X>>, dy = c(-0.05, 0, 0.05)) |>
  transmute(x = x + dx * limite, y = y + dy * limite, rotulo = "")
nomes_das_setas <- bind_rows(nomes_das_setas, em_volta)'
  )
  camadas <- c(
    "ggplot(pontos, aes(x, y))",
    '  geom_hline(yintercept = 0, colour = "grey80")',
    '  geom_vline(xintercept = 0, colour = "grey80")',
    if (contorno) '  geom_polygon(data = contornos, aes(fill = <<GRUPOS>>, colour = <<GRUPOS>>),
               alpha = 0.12, linewidth = 0.4, show.legend = FALSE)',
    if (is.null(coluna_cores)) '  geom_point(size = 2, alpha = <<TRANSPARENCIA>>, colour = "#2E7D8F")' else
      '  geom_point(aes(colour = <<GRUPOS>>), size = 2, alpha = <<TRANSPARENCIA>>)',
    if (setas > 0) c(
      '  geom_segment(data = variaveis_do_mapa, aes(x = 0, y = 0, xend = fator * x, yend = fator * y),
               arrow = arrow(length = unit(0.2, "cm")), colour = "grey25")',
      '  geom_text_repel(data = nomes_das_setas, aes(label = rotulo),
                  size = <<TAMANHO_MARCAS>>, colour = "grey15", bg.color = "white", bg.r = 0.15,
                  segment.colour = "grey60", min.segment.length = 0.5, max.overlaps = Inf,
                  force = <<FORCA>>, max.time = 2, max.iter = 1e5, seed = 1<<FAMILIA_TEXTO>>)'),
    # Na PERMANOVA, dois centros podem quase coincidir: os nomes se afastam.
    if (centros) if (comparados)
      '  geom_label_repel(data = centros, aes(label = <<GRUPOS>>, colour = <<GRUPOS>>),
                   size = <<TAMANHO_CENTROS>>, fontface = "bold", show.legend = FALSE, point.size = NA,
                   min.segment.length = 0.4, max.overlaps = Inf, seed = 1<<FAMILIA_TEXTO>>)' else
      '  geom_label(data = centros, aes(label = <<GRUPOS>>, colour = <<GRUPOS>>),
             size = <<TAMANHO_CENTROS>>, fontface = "bold", show.legend = FALSE<<FAMILIA_TEXTO>>)',
    if (!is.null(stress)) '  annotate("text", x = -limite, y = limite, label = "stress: <<STRESS>>",
           hjust = 0, vjust = 1, size = <<TAMANHO_MARCAS>>, colour = "grey30"<<FAMILIA_TEXTO>>)',
    if (!is.null(coluna_cores)) paste0("  scale_colour_manual(values = cores", if (formados) ", labels = nomes_dos_grupos", ")"),
    if (contorno) "  scale_fill_manual(values = cores)",
    "  scale_x_continuous(labels = numeros_do_eixo)",
    "  scale_y_continuous(labels = numeros_do_eixo)",
    "  coord_equal(xlim = c(-limite, limite), ylim = c(-limite, limite))",
    paste(c("  labs(",
            if (!is.null(titulo)) '    title    = "<<TITULO>>",',
            if (explicacao) '    subtitle = "<<EXPLICACAO>>",',
            if (!is.null(coluna_cores)) '    colour   = "<<ROTULO_CORES>>",',
            '    x        = "<<ROTULO_X>>",', '    y        = "<<ROTULO_Y>>"', "  )"), collapse = "\n"),
    '  theme_classic(base_size = <<TAMANHO>><<FAMILIA_TEMA>>) +
  theme(
    plot.title          = element_text(colour = "#0F3B5F"),
    plot.subtitle       = element_text(size = <<TAMANHO_EXPLICACAO>>, colour = "grey30"),
    plot.title.position = "plot"
  )'
  )
  receita <- paste(c(trimws(c(preparo, trecho_numeros_do_eixo)),
                     paste0("# A figura, camada por camada.\n", paste(camadas, collapse = " +\n"))),
                   collapse = "\n\n")
  # O painel é quadrado e mais estreito que o das outras figuras: linhas curtas.
  receita <- preencher_receita(receita, list(
    EXPLICACAO = paste(strwrap(texto_explicacao, width = round(68 * 12 / tamanho_texto)), collapse = "\\n")
  ))
  receita <- preencher_receita(receita, c(
    list(RESULTADO     = nome_resultado,
         ROTULOS       = escrever_rotulos(resultado$nomes$rotulos),
         CPX           = cp[1],
         CPY           = cp[2],
         SETAS         = setas,
         GRUPOS        = coluna_cores,
         ROTULO_CORES  = ou_entao(rotulo_cores, ou_entao(coluna_cores, "")),
         ROTULO_X      = ou_entao(rotulo_x, nome_do_eixo(1)),
         ROTULO_Y      = ou_entao(rotulo_y, nome_do_eixo(2)),
         STRESS        = if (!is.null(stress)) if (stress < 0.001) "menos de 0,001" else
           formatC(stress, format = "f", digits = 3, decimal.mark = ","),
         FORCA = if (comparados) "4, box.padding = 0.35" else if (centros) "10, box.padding = 0.5" else "2",
         VOLTA_X = if (comparados) "seq(-0.25, 0.25, by = 0.05)" else "c(-0.05, 0, 0.05)",
         TAMANHO_CENTROS = round((if (comparados) 3.6 else 5) * tamanho_texto / 12, 1),
         TRANSPARENCIA = if (nrow(resultado$dados) > 1000) 0.25 else 0.7),
    marcadores_da_figura(titulo, texto_explicacao, tamanho_texto, fonte)
  ))
  executar_receita(
    receita        = receita,
    objetos        = rlang::set_names(list(resultado), nome_resultado),
    pacotes        = c("dplyr", "tidyr", "ggplot2", if (setas > 0 || (centros && comparados)) "ggrepel"),
    mostrar_codigo = mostrar_codigo
  )
}

# A variação explicada por componente, chamada por grafico_proporcoes(): uma
# barra por componente e a linha do que o acaso daria.
grafico_proporcoes_pca <- function(resultado, nome_resultado, titulo, explicacao, mostrar_geral,
                                   mostrar_contagens, casas, tamanho_texto, fonte, mostrar_codigo) {
  total <- nrow(resultado$variancia)
  mostradas <- min(total, 10)
  texto_explicacao <- paste0(
    "Barras: variação explicada por componente; em azul-escuro, as lidas",
    if (mostrar_geral) "; linha: o que o acaso daria (análise paralela)",
    if (mostradas < total) paste0(". As ", mostradas, " primeiras de ", total), ".")
  camadas <- c(
    "ggplot(barras, aes(x = componente, y = 100 * proporcao))",
    '  geom_col(aes(fill = lida), width = 0.7, show.legend = FALSE)',
    if (mostrar_geral) c(
      '  geom_line(aes(y = 100 * acaso, group = 1), colour = "#E76F51", linetype = "dashed", linewidth = 0.8)',
      '  geom_point(aes(y = 100 * acaso), colour = "#E76F51", size = 2)'),
    if (mostrar_contagens)
      '  geom_text(aes(y = 100 * pmax(proporcao<<COM_ACASO>>), label = texto), vjust = -0.7, size = <<TAMANHO_MARCAS>>, colour = "#0F3B5F"<<FAMILIA_TEXTO>>)',
    '  scale_fill_manual(values = c("TRUE" = "#0F3B5F", "FALSE" = "#B9D3DA"))',
    '  scale_y_continuous(labels = function(x) paste0(x, "%"), expand = expansion(mult = c(0, 0.12)))',
    paste(c("  labs(",
            if (!is.null(titulo)) '    title    = "<<TITULO>>",',
            if (explicacao) '    subtitle = "<<EXPLICACAO>>",',
            '    x        = "Componente principal",', '    y        = "Variação explicada"', "  )"),
          collapse = "\n"),
    '  theme_classic(base_size = <<TAMANHO>><<FAMILIA_TEMA>>) +
  theme(
    plot.title          = element_text(colour = "#0F3B5F"),
    plot.subtitle       = element_text(size = <<TAMANHO_EXPLICACAO>>, colour = "grey30"),
    plot.title.position = "plot"
  )'
  )
  receita <- paste0('
# A proporção da variação em cada componente e a que o acaso daria, na mesma
# escala: o limite da análise paralela dividido pela variação total.
barras <- <<RESULTADO>>$variancia |>
  mutate(
    acaso = limite_acaso / sum(autovalor),
    lida  = row_number() <= <<COMPONENTES>>,
    texto = paste0(formatC(100 * proporcao, format = "f", digits = <<CASAS>>, decimal.mark = ","), "%")
  ) |>
  slice_head(n = <<MOSTRADAS>>)

# A figura, camada por camada.
', paste(camadas, collapse = " +\n"))
  receita <- preencher_receita(receita, c(
    list(RESULTADO   = nome_resultado,
         COMPONENTES = resultado$nomes$componentes,
         MOSTRADAS   = mostradas,
         COM_ACASO   = if (mostrar_geral) ", acaso" else "",
         CASAS       = casas),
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

#' @export
print.clara_semelhancas <- function(x, ...) {
  if (is.element(x$nomes$analise, c("pcoa", "nmds"))) {
    imprimir_escalonamento(x)
    return(invisible(x))
  }
  if (x$nomes$analise != "pca") {
    imprimir_agrupamentos(x)
    return(invisible(x))
  }
  lidas <- x$nomes$componentes

  # Título, amostra e a escala das variáveis.
  cat("\nAnálise de componentes principais (PCA) de ", length(x$nomes$variaveis), " variáveis\n", sep = "")
  cat(x$amostra$usadas, "observações")
  if (x$amostra$excluidas > 0) {
    cat(" (", x$amostra$excluidas, " de ", x$amostra$total, " de fora, por falta de alguma variável)", sep = "")
  }
  cat("; ", if (x$nomes$padronizar) "variáveis padronizadas (matriz de correlação)" else
    "variáveis na escala original (matriz de covariância)", "\n", sep = "")

  # A variação explicada e quantas componentes as regras manteriam.
  cat("\n# Variação explicada\n")
  print(utils::head(x$variancia, 10))
  cat("\n# Quantas componentes cada regra manteria (aqui, ", lidas, ")\n", sep = "")
  print(x$retencao)

  # As cargas lidas, uma coluna por componente.
  cat("\n# Correlação de cada variável com as componentes lidas\n")
  mostradas <- paste0("CP", seq_len(min(lidas, 6)))
  cargas <- tidyr::pivot_wider(
    x$cargas[is.element(x$cargas$componente, mostradas), c("variavel", "componente", "correlacao")],
    names_from = "componente", values_from = "correlacao")
  print(cargas, n = 40)

  cat("\n# O que conferir\n")
  print(x$verificacoes)

  # O próximo passo e as partes que podem ser abertas com $.
  cat("\nAs figuras: grafico_dispersao(), o mapa com as setas, e grafico_proporcoes(), a variação explicada.\n",
      "A PCA não testa diferenças: um grupo só colore os pontos (colorir_por = ).\n", sep = "")
  cat("Partes do resultado: $variancia $retencao $cargas $variaveis $escores $verificacoes $caminhos",
      "$amostra $dados $modelo\n")

  invisible(x)
}
