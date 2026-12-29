# =============================================================================
#  ClaRa: comparar proporções
# =============================================================================
#
#  Tudo da pergunta "a proporção difere entre os grupos?": a análise
#  (comparar_proporcoes(), o qui-quadrado de independência ou o teste exato
#  de Fisher sobre a tabela de contingência), a figura principal
#  (grafico_proporcoes()), as receitas que as funções para qualquer análise
#  usam com as proporções e o relatório no console.
# =============================================================================


# Comparar proporções ----------------------------------------------------------
#
# Pergunta: a proporção de cada categoria muda de um grupo para outro?
# comparar_proporcoes() monta a tabela de contingência (grupos nas linhas,
# categorias da resposta nas colunas) a partir dos dados brutos, uma linha
# por observação, ou de uma tabela já contada, e testa se a resposta é
# independente dos grupos; grafico_proporcoes() mostra a proporção de cada
# grupo com o seu intervalo de confiança.

# comparar_proporcoes() --------------------------------------------------------
#' A proporção difere entre os grupos, ou de um valor esperado?
#'
#' Monta a tabela de contingência (grupos nas linhas, categorias da resposta nas colunas) e testa se a resposta é independente dos grupos: se a proporção de cada categoria (fraude, infecção, fêmeas) é a mesma em todos os grupos (locais, rios, anos). Use quando a resposta e os grupos são categorias, e cada observação conta uma vez só.
#'
#' Faz a análise na ordem em que a estudamos: as observações, a tabela de contingência, as frequências esperadas e a regra de Cochran, o teste, a proporção de cada categoria em cada grupo com o seu intervalo de confiança e os resíduos que mostram onde a associação está.
#'
#' - **Dados brutos ou contados**: com uma linha por observação (um peixe, uma amostra), a ClaRa conta as combinações. Se a tabela já vem contada, uma linha por combinação de grupo e categoria, a coluna das contagens entra em `frequencia`.
#' - **Uma proporção**: sem `grupos`, com `referencia = 0.5` e o `evento`, a pergunta passa a ser se a proporção do evento difere desse valor (a metade, uma norma, o que a literatura diz). O teste é o binomial exato (`teste = "exato"`), que vale em qualquer tamanho de amostra; `alternativa` diz se a hipótese é bilateral, `"maior"` ou `"menor"`.
#' - **Aderência**: sem `grupos`, com um número por categoria, `referencia = c("Fêmea" = 1, "Macho" = 1)`, a pergunta é se as categorias seguem as proporções esperadas (a razão sexual 1:1, a segregação 9:3:3:1). Os números podem ser razões, proporções ou porcentagens: a ClaRa os divide pela soma. O teste é `"qui_quadrado"`, `"exato"` (só com duas categorias) ou `"monte_carlo"`. A referência vem de uma hipótese ou da literatura, nunca dos próprios dados.
#' - **Duas proporções**: com dois grupos, duas categorias e um `evento`, o resultado traz também `$diferenca`, a proporção do evento no primeiro grupo menos a do segundo (na ordem dos níveis), com o intervalo de Newcombe. É o teste de duas proporções: o mesmo qui-quadrado do `prop.test()` sem correção. Só aqui, entre grupos, a hipótese pode ser unilateral.
#' - **Pares (McNemar)**: sem `grupos`, com `antes` e `depois`, a pergunta é se a proporção do `evento` mudou entre duas medidas do mesmo indivíduo (antes e depois de um tratamento, ou dois exames no mesmo peixe). Só os pares que mudaram informam o teste. Ele é o `"qui_quadrado"` de McNemar, sem a correção de continuidade, ou o `"exato"`, indicado com menos de 25 pares discordantes. A diferença é depois menos antes.
#' - **O teste é escrito na chamada**: `"qui_quadrado"` (Pearson, sem a correção de Yates), `"exato"` (Fisher; Fisher-Freeman-Halton em tabelas maiores que 2 × 2) ou `"monte_carlo"` (o p por sorteio de 100 000 tabelas, para tabelas grandes demais para o exato). A ClaRa não escolhe por você: a regra de Cochran, em `resultado$pressupostos`, diz se as frequências esperadas bastam para o qui-quadrado (no máximo 20% das células abaixo de 5 e nenhuma abaixo de 1); quando não bastam, use `"exato"`.
#' - **Evento**: com duas ou mais categorias na resposta, `evento = "fraude"` põe uma delas em destaque. A tabela e o teste são os mesmos; os textos e o gráfico passam a falar da proporção dessa categoria em cada grupo.
#' - **Intervalos**: cada proporção vem com o intervalo de confiança exato de Clopper-Pearson, o mesmo do `binom.test()`, que vale com contagens pequenas e com zero.
#'
#' @param dados a tabela, com uma linha por observação ou uma linha por combinação de grupo e categoria (com `frequencia`)
#' @param resposta a coluna com as categorias cuja proporção se compara (fraude e correta, infectado e sadio)
#' @param grupos a coluna com os grupos (local, rio, ano); fica de fora quando há `referencia`
#' @param frequencia a coluna com as contagens, quando a tabela já vem contada; sem ela (NULL, o padrão), cada linha é uma observação
#' @param referencia para comparar com um valor esperado, sem grupos: um número entre 0 e 1 (`0.5`), a proporção esperada do `evento`; ou um número por categoria, com os nomes delas (`c("Fêmea" = 1, "Macho" = 1)`), para a aderência
#' @param antes,depois no McNemar, no lugar de resposta e grupos: as colunas com as duas medidas de cada indivíduo, com as mesmas duas categorias. A diferença é depois menos antes
#' @param teste "qui_quadrado" (padrão), "exato" ou "monte_carlo"; escreva o escolhido na chamada
#' @param evento a categoria da resposta em destaque, entre aspas (`"fraude"`); sem ela (NULL, o padrão), textos e gráfico falam de todas as categorias
#' @param alternativa a hipótese alternativa: "bilateral" (padrão), "maior" ou "menor". Ela existe quando se compara a proporção de um evento: com a referência (é maior que ela), entre dois grupos (a do primeiro, na ordem dos níveis, é maior que a do segundo) ou nos pares (a de depois é maior que a de antes). As outras comparações são sempre bilaterais. A unilateral se decide no planejamento, antes de olhar os dados
#' @param rotulo_resposta como chamar a resposta nos gráficos e nos textos (ex.: "Situação da amostra"); sem ele, vai o nome da coluna
#' @param rotulo_grupos como chamar os grupos nos gráficos e nos textos (ex.: "Local de venda"); sem ele, vai o nome da coluna. Os rótulos ficam guardados no resultado: as funções que vêm depois já os usam
#' @param rotulo_antes,rotulo_depois no McNemar, como chamar as duas medidas nos gráficos e nos textos (ex.: "Histologia", "PCR"); sem eles, vão os nomes das colunas
#' @param rotulo_evento como chamar o evento nos gráficos e nos textos, completando "a proporção de ..." (ex.: "peixes infectados"); sem ele, vai o próprio evento. Serve quando a categoria é um código, como 1
#' @param confianca nível de confiança dos intervalos (padrão 0.95); a significância do teste é 1 - confianca
#' @param mostrar_codigo TRUE imprime o código R antes do resultado
#'
#' @return Devolve uma lista. Cada parte se abre com $:
#'
#' - `resultado$teste`: o teste, o qui-quadrado de Pearson (estatística e GL, que medem o afastamento da independência em qualquer dos três testes), o p e de onde ele veio
#' - `resultado$tabela`: a tabela de contingência, grupos nas linhas e categorias nas colunas
#' - `resultado$proporcoes`: cada combinação de grupo e categoria, com a contagem, o total do grupo, a proporção e o intervalo de confiança exato
#' - `resultado$geral`: a proporção de cada categoria no conjunto, com o intervalo
#' - `resultado$diferenca`: com dois grupos, duas categorias e um evento, a diferença entre as duas proporções, com o intervalo de Newcombe, sempre dos dois lados
#' - `resultado$celulas`: cada célula com as frequências observada e esperada e o resíduo padronizado ajustado (acima de 1,96, sem o sinal, a célula se afasta do esperado)
#' - `resultado$pressupostos`: a regra de Cochran, com a menor frequência esperada e a fração de células abaixo de 5
#' - `resultado$amostra`: linhas da base, usadas e excluídas, observações contadas, grupos e categorias
#' - `resultado$dados`: as linhas usadas, com resposta e grupos como fator
#'
#' Com `referencia`, não há `$tabela` nem `$geral`. Em uma proporção, `$teste` traz a proporção do evento, a referência, a diferença, o intervalo e o p. Na aderência, `$proporcoes` traz também a proporção esperada, e `$celulas`, as contagens observadas e esperadas de cada categoria.
#'
#' Com `antes` e `depois`, `$tabela` cruza as duas medidas, `$pares` diz quantos pares concordaram e quantos mudaram, `$proporcoes` traz a proporção do evento em cada medida, `$diferenca` usa o intervalo de Bonett-Price, e `$pressupostos` conta os pares discordantes. Não há `$geral` nem `$celulas`.
#'
#' @examples
#' # Fraude na venda de espadarte por local, identificada por DNA
#' # (Dufflocq et al., 2022, Food Control 133: 108607, Tabela 1). A tabela
#' # já vem contada: a coluna amostras traz as contagens.
#' espadarte <- data.frame(
#'   local    = rep(c("Mercado de peixe", "Feira livre", "Supermercado"), each = 2),
#'   situacao = rep(c("fraude", "correta"), times = 3),
#'   amostras = c(3, 19, 1, 19, 0, 5)
#' )
#'
#' resultado <- espadarte |>
#'   comparar_proporcoes(resposta        = situacao,
#'                       grupos          = local,
#'                       frequencia      = amostras,
#'                       teste           = "exato",
#'                       evento          = "fraude",
#'                       rotulo_resposta = "Situação da amostra",
#'                       rotulo_grupos   = "Local de venda")
#'
#' resultado
#' resultado$proporcoes
#'
#' # A razão sexual é de 1:1? Uma contagem por sexo (números de exemplo).
#' sexos <- data.frame(sexo   = c("Fêmea", "Macho"),
#'                     peixes = c(68, 42))
#'
#' # Aderência: as duas categorias contra a razão esperada.
#' sexos |>
#'   comparar_proporcoes(resposta   = sexo,
#'                       frequencia = peixes,
#'                       referencia = c("Fêmea" = 1, "Macho" = 1),
#'                       teste      = "qui_quadrado")
#'
#' # Uma proporção: as fêmeas contra a metade, pelo teste binomial exato.
#' sexos |>
#'   comparar_proporcoes(resposta    = sexo,
#'                       frequencia  = peixes,
#'                       referencia  = 0.5,
#'                       evento      = "Fêmea",
#'                       teste       = "exato",
#'                       alternativa = "bilateral")
#'
#' # McNemar: dois exames nos mesmos peixes (a réplica 1 de um desafio com
#' # Streptococcus). A proporção de positivos muda de um exame para o outro?
#' garoupas <- carregar_dados("garoupa_pcr_histologia") |>
#'   subset(replica == "1")
#'
#' garoupas |>
#'   comparar_proporcoes(antes         = histologia,
#'                       depois        = pcr,
#'                       evento        = "positivo",
#'                       teste         = "qui_quadrado",
#'                       rotulo_antes  = "Histologia",
#'                       rotulo_depois = "PCR")
#'
#' @concept Comparar proporções
#' @export
comparar_proporcoes <- function(dados,
                                resposta        = NULL,
                                grupos          = NULL,
                                frequencia      = NULL,
                                referencia      = NULL,
                                antes           = NULL,
                                depois          = NULL,
                                teste           = c("qui_quadrado", "exato", "monte_carlo"),
                                evento          = NULL,
                                alternativa     = c("bilateral", "maior", "menor"),
                                rotulo_resposta = NULL,
                                rotulo_grupos   = NULL,
                                rotulo_antes    = NULL,
                                rotulo_depois   = NULL,
                                rotulo_evento   = NULL,
                                confianca       = 0.95,
                                mostrar_codigo  = FALSE) {

  # Guardamos o nome da tabela que o aluno usou (amostras, por exemplo).
  nome_dados <- nome_do_objeto(substitute(dados), padrao = "dados")

  # Guardamos os nomes das colunas, como o aluno as escreveu. A frequência
  # é opcional: sem ela, cada linha é uma observação.
  coluna_resposta   <- coluna_opcional(rlang::enquo(resposta))
  coluna_grupos     <- coluna_opcional(rlang::enquo(grupos))
  coluna_frequencia <- coluna_opcional(rlang::enquo(frequencia))
  coluna_antes      <- coluna_opcional(rlang::enquo(antes))
  coluna_depois     <- coluna_opcional(rlang::enquo(depois))

  # Conferimos as escolhas. Nas opções listadas no padrão (que o Tab do
  # RStudio mostra), sem escolha vale a primeira.
  teste_escrito <- !missing(teste)
  teste <- escolher_opcao(teste, c("qui_quadrado", "exato", "monte_carlo"), "teste")
  alternativa <- escolher_opcao(alternativa, c("bilateral", "maior", "menor"), "alternativa")
  conferir_rotulo(rotulo_resposta, "rotulo_resposta")
  conferir_rotulo(rotulo_grupos, "rotulo_grupos")
  conferir_rotulo(rotulo_antes, "rotulo_antes")
  conferir_rotulo(rotulo_depois, "rotulo_depois")
  conferir_rotulo(rotulo_evento, "rotulo_evento")
  if (is.factor(evento)) evento <- as.character(evento)

  # Com antes = e depois =, as duas medidas são do mesmo indivíduo: é o
  # McNemar, em clara_proporcoes_pares.R.
  if (!is.null(coluna_antes) || !is.null(coluna_depois)) {
    outros <- c(
      if (!is.null(coluna_resposta)) "resposta",
      if (!is.null(coluna_grupos)) "grupos",
      if (!is.null(referencia)) "referencia",
      if (!is.null(rotulo_resposta)) "rotulo_resposta",
      if (!is.null(rotulo_grupos)) "rotulo_grupos"
    )
    return(comparar_proporcoes_pares(
      dados, nome_dados, coluna_antes, coluna_depois, coluna_frequencia, teste, evento,
      alternativa, rotulo_antes, rotulo_depois, rotulo_evento, confianca, outros, mostrar_codigo
    ))
  }
  if (!is.null(rotulo_antes) || !is.null(rotulo_depois)) {
    stop("rotulo_antes e rotulo_depois são do McNemar, com antes = e depois =.", call. = FALSE)
  }
  if (is.null(coluna_resposta)) {
    stop("Diga qual coluna traz as categorias: resposta =. Para duas medidas do mesmo indivíduo, ",
         "use antes = e depois =.", call. = FALSE)
  }
  if (!is.null(rotulo_evento) && is.null(evento)) {
    stop("rotulo_evento dá nome ao evento: escreva também evento =.", call. = FALSE)
  }

  # Com referencia =, não há grupos: a comparação é com um valor esperado
  # (uma proporção ou a aderência), em clara_proporcoes_referencia.R.
  if (!is.null(referencia)) {
    if (!is.null(coluna_grupos) || !is.null(rotulo_grupos)) {
      stop("Escolha uma comparação: grupos = (entre grupos) ou referencia = (com um valor esperado), ",
           "não as duas.", call. = FALSE)
    }
    return(comparar_proporcoes_referencia(
      dados, nome_dados, coluna_resposta, coluna_frequencia, referencia, teste, teste_escrito,
      evento, alternativa, rotulo_resposta, rotulo_evento, confianca, mostrar_codigo
    ))
  }
  if (is.null(coluna_grupos)) {
    stop("Diga com o que comparar: grupos = uma coluna, ou referencia = a proporção esperada ",
         "(0.5, ou um número por categoria).", call. = FALSE)
  }

  # Antes de calcular, conferimos se as colunas servem para a tabela.
  conferir_colunas_proporcoes(dados, coluna_resposta, coluna_grupos, coluna_frequencia, evento)

  # Com dois grupos, duas categorias e um evento, são duas proporções: há uma
  # diferença a estimar e, se o aluno quiser, uma hipótese unilateral.
  duas <- !is.null(evento) &&
    e_tabela_2x2(dados, coluna_resposta, coluna_grupos, coluna_frequencia)
  if (alternativa != "bilateral" && !duas) {
    stop("A hipótese unilateral pede duas proporções: dois grupos, duas categorias na resposta e o ",
         "evento =. Nas outras tabelas, tire alternativa =.", call. = FALSE)
  }
  if (alternativa != "bilateral" && teste == "monte_carlo") {
    stop("O p por Monte Carlo é sempre bilateral. Na hipótese unilateral, use teste = \"exato\" ou ",
         "\"qui_quadrado\".", call. = FALSE)
  }

  # A receita tem duas escolhas: como contar (linhas ou a coluna das
  # contagens) e de onde vem o p (o teste escrito na chamada). Com duas
  # proporções, entram também a diferença e a hipótese unilateral.
  receita <- preencher_receita(receita_proporcoes, list(
    FILTRO_FREQUENCIA = variantes_contagem[[dplyr::case_when(is.null(coluna_frequencia) ~ "linhas",
                                                             .default = "contadas")]]$filtro,
    CONTAGEM          = variantes_contagem[[dplyr::case_when(is.null(coluna_frequencia) ~ "linhas",
                                                             .default = "contadas")]]$contagem,
    FILTRO_CODIGO     = variantes_contagem[[dplyr::case_when(is.null(coluna_frequencia) ~ "linhas",
                                                             .default = "contadas")]]$codigo,
    TESTE             = paste0(variantes_teste_proporcoes[[teste]],
                               if (alternativa != "bilateral") variantes_unilateral_proporcoes[[teste]]),
    DIFERENCA         = if (duas) trecho_diferenca_proporcoes else "",
    PARTE_DIFERENCA   = if (duas) ",\n  diferenca    = diferenca" else ""
  ))
  # Sem a diferença, sobraria uma linha em branco a mais.
  receita <- gsub("\n{3,}", "\n\n", receita)
  receita <- preencher_receita(receita, list(
    DADOS      = nome_dados,
    RESPOSTA   = coluna_resposta,
    GRUPOS     = coluna_grupos,
    FREQUENCIA = coluna_frequencia,
    EVENTO     = if (!is.null(evento)) deparse(evento),
    ALTERNATIVE = alternativas_r[[alternativa]],
    CONFIANCA  = confianca,
    ALFA       = 1 - confianca,
    Z_CRITICO  = formatC(stats::qnorm(1 - (1 - confianca) / 2), format = "f", digits = 2,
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
  # Os rótulos também ficam: gráficos e textos os usam sem o aluno repeti-los.
  resultado$nomes <- list(
    dados           = nome_dados,
    resposta        = coluna_resposta,
    grupos          = coluna_grupos,
    frequencia      = coluna_frequencia,
    teste           = teste,
    evento          = evento,
    rotulo_evento   = if (!is.null(evento)) ou_entao(rotulo_evento, as.character(evento)),
    alternativa     = alternativa,
    rotulo_resposta = ou_entao(rotulo_resposta, coluna_resposta),
    rotulo_grupos   = ou_entao(rotulo_grupos, coluna_grupos),
    confianca       = confianca,
    analise         = "proporcoes"
  )

  # Damos ao resultado uma etiqueta, para o console saber como exibi-lo.
  structure(resultado, class = "clara_proporcoes")
}

# Confere as colunas da tabela de contingência e o evento, com mensagens que
# dizem o que fazer.
conferir_colunas_proporcoes <- function(dados, resposta, grupos, frequencia, evento) {
  colunas <- c(resposta, grupos, frequencia)
  faltam  <- setdiff(colunas, names(dados))
  if (length(faltam)) {
    stop("Coluna não encontrada nos dados: ", toString(faltam), ".", call. = FALSE)
  }
  if (any(make.names(colunas) != colunas)) {
    stop("Use nomes de coluna sem espaços nem símbolos, como local_venda. Renomeie com rename().",
         call. = FALSE)
  }
  if (anyDuplicated(colunas) > 0) {
    stop("resposta, grupos e frequencia precisam ser colunas diferentes.", call. = FALSE)
  }

  # As linhas que entram: com resposta, grupos e, se houver, contagem.
  usadas <- !is.na(dados[[resposta]]) & !is.na(dados[[grupos]])
  if (!is.null(frequencia)) {
    conferir_contagens(dados[[frequencia]], frequencia)
    usadas <- usadas & !is.na(dados[[frequencia]])
  }
  categorias <- unique(as.character(dados[[resposta]][usadas]))
  n_grupos   <- length(unique(as.character(dados[[grupos]][usadas])))
  total      <- if (is.null(frequencia)) sum(usadas) else sum(dados[[frequencia]][usadas])

  problema <- dplyr::case_when(
    length(categorias) < 2 ~
      paste("A resposta", resposta, "precisa de pelo menos duas categorias com dados."),
    n_grupos < 2 ~
      paste("Os grupos", grupos, "precisam de pelo menos dois níveis com dados."),
    total < 2 ~
      "A tabela precisa de pelo menos duas observações.",
    !is.null(evento) && (length(evento) != 1 || !is.element(as.character(evento), categorias)) ~
      paste0("evento deve ser uma das categorias de ", resposta, ": ",
             paste0("\"", sort(categorias), "\"", collapse = ", "), "."),
    .default = "nenhum"
  )
  if (problema != "nenhum") stop(problema, call. = FALSE)
}

# A tabela tem dois grupos e duas categorias com observações?
e_tabela_2x2 <- function(dados, resposta, grupos, frequencia) {
  usadas <- !is.na(dados[[resposta]]) & !is.na(dados[[grupos]])
  if (!is.null(frequencia)) usadas <- usadas & !is.na(dados[[frequencia]])
  quantas <- function(coluna) length(unique(as.character(dados[[coluna]][usadas])))
  quantas(resposta) == 2 && quantas(grupos) == 2
}

# Confere se a coluna das contagens traz números inteiros, de zero para cima.
conferir_contagens <- function(contagens, nome) {
  presentes <- contagens[!is.na(contagens)]
  if (!is.numeric(contagens) || any(presentes < 0) || any(presentes != round(presentes))) {
    stop("A coluna ", nome, " deve trazer contagens: números inteiros, de zero para cima.",
         call. = FALSE)
  }
}


# A receita de comparar_proporcoes() -------------------------------------------
#
# Uma receita só; o que muda é como contar (cada linha é uma observação, ou
# uma coluna traz as contagens) e de onde vem o p do teste.

receita_proporcoes <- "
# 1. As observações da análise: só as linhas com <<FILTRO_FREQUENCIA>>
#    As duas colunas viram fator (a ordem dos níveis é a da base; texto
#    entra em ordem alfabética), e droplevels() tira os níveis sem dados.
dados_analise <- <<DADOS>> |>
  filter(!is.na(<<RESPOSTA>>), !is.na(<<GRUPOS>>)<<FILTRO_CODIGO>>) |>
  mutate(<<GRUPOS>> = droplevels(as.factor(<<GRUPOS>>)),
         <<RESPOSTA>> = droplevels(as.factor(<<RESPOSTA>>)))

# 2. A tabela de contingência: quantas observações há em cada combinação de
#    grupo e categoria (.drop = FALSE guarda as combinações com zero).
<<CONTAGEM>>
tabela <- xtabs(n ~ <<GRUPOS>> + <<RESPOSTA>>, data = contagens)

# Quantas linhas havia, quantas entraram e quantas observações a tabela soma.
amostra <- tibble(
  linhas     = nrow(<<DADOS>>),
  usadas     = nrow(dados_analise),
  excluidas  = linhas - usadas,
  n          = sum(tabela),
  grupos     = nrow(tabela),
  categorias = ncol(tabela)
)

# 3. O qui-quadrado de Pearson compara cada contagem com a esperada se a
#    resposta não dependesse dos grupos (total da linha × total da coluna /
#    total geral). correct = FALSE: sem a correção de Yates, que deixa o
#    teste conservador demais nas tabelas 2 × 2. O aviso do R sobre
#    esperadas pequenas fica calado, porque o passo 5 as confere.
pearson <- suppressWarnings(chisq.test(tabela, correct = FALSE))

<<TESTE>>

# 5. As células: observada, esperada e o resíduo padronizado ajustado, que
#    segue a normal padrão se não houver associação. Acima de
#    <<Z_CRITICO>>, sem o sinal, a célula se afasta do esperado: é ali
#    que a associação está. A regra de Cochran confere as esperadas: o
#    qui-quadrado pede no máximo 20% das células abaixo de 5 e nenhuma
#    abaixo de 1.
z_critico <- qnorm(1 - <<ALFA>> / 2)
celulas <- as.data.frame(tabela, responseName = \"observadas\") |>
  as_tibble() |>
  mutate(esperadas        = as.vector(pearson$expected),
         residuo_ajustado = as.vector(pearson$stdres),
         leitura          = case_when(residuo_ajustado >  z_critico ~ \"acima do esperado\",
                                      residuo_ajustado < -z_critico ~ \"abaixo do esperado\",
                                      .default                      = \"perto do esperado\")) |>
  arrange(<<GRUPOS>>, <<RESPOSTA>>)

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

# 6. A proporção de cada categoria em cada grupo, com o intervalo de
#    confiança exato de Clopper-Pearson, o mesmo do binom.test(): os limites
#    vêm da distribuição beta e valem com contagens pequenas e com zero.
proporcoes <- contagens |>
  group_by(<<GRUPOS>>) |>
  mutate(total = sum(n)) |>
  ungroup() |>
  mutate(proporcao = n / total,
         ic_inf    = if_else(n == 0,     0, qbeta(<<ALFA>> / 2, n, total - n + 1)),
         ic_sup    = if_else(n == total, 1, qbeta(1 - <<ALFA>> / 2, n + 1, total - n)))

# A proporção de cada categoria no conjunto, com o mesmo intervalo.
geral <- contagens |>
  group_by(<<RESPOSTA>>) |>
  summarise(n = sum(n)) |>
  mutate(total     = sum(n),
         proporcao = n / total,
         ic_inf    = if_else(n == 0,     0, qbeta(<<ALFA>> / 2, n, total - n + 1)),
         ic_sup    = if_else(n == total, 1, qbeta(1 - <<ALFA>> / 2, n + 1, total - n)))

<<DIFERENCA>>

# 7. Tudo junto, numa lista com partes nomeadas.
list(
  teste        = teste,
  tabela       = tabela,
  proporcoes   = proporcoes,
  geral        = geral<<PARTE_DIFERENCA>>,
  celulas      = celulas,
  pressupostos = pressupostos,
  amostra      = amostra,
  dados        = dados_analise
)"

# Duas proporções: a diferença entre elas, com o intervalo de Newcombe.
trecho_diferenca_proporcoes <- "
# A diferença entre as duas proporções de <<EVENTO>>: a do primeiro grupo
# menos a do segundo, na ordem dos níveis. O intervalo de Newcombe junta os
# de Wilson de cada grupo, que o prop.test() calcula, e vale também com
# contagens pequenas ou com zero. Ele é sempre dos dois lados.
do_evento <- proporcoes |>
  filter(<<RESPOSTA>> == <<EVENTO>>)
wilson <- function(n, total) {
  suppressWarnings(prop.test(n, total, correct = FALSE, conf.level = <<CONFIANCA>>))$conf.int
}
p1  <- do_evento$proporcao[1]
p2  <- do_evento$proporcao[2]
ic1 <- wilson(do_evento$n[1], do_evento$total[1])
ic2 <- wilson(do_evento$n[2], do_evento$total[2])

diferenca <- tibble(
  comparacao = paste(do_evento$<<GRUPOS>>[1], \"-\", do_evento$<<GRUPOS>>[2]),
  diferenca  = p1 - p2,
  ic_inf     = diferenca - sqrt((p1 - ic1[1])^2 + (ic2[2] - p2)^2),
  ic_sup     = diferenca + sqrt((ic1[2] - p1)^2 + (p2 - ic2[1])^2)
)
"

# Como contar: cada linha é uma observação, ou a coluna traz as contagens.
variantes_contagem <- list(
  linhas = list(
    filtro   = "resposta e grupos.",
    codigo   = "",
    contagem = "contagens <- dados_analise |>
  count(<<GRUPOS>>, <<RESPOSTA>>, name = \"n\", .drop = FALSE)"
  ),
  contadas = list(
    filtro   = "resposta, grupos e contagem.",
    codigo   = ", !is.na(<<FREQUENCIA>>)",
    contagem = "#    Cada linha já traz a sua contagem em <<FREQUENCIA>>: wt = soma as
#    contagens de cada combinação, em vez de contar as linhas.
contagens <- dados_analise |>
  count(<<GRUPOS>>, <<RESPOSTA>>, wt = <<FREQUENCIA>>, name = \"n\", .drop = FALSE)"
  )
)

# A hipótese unilateral de duas proporções, depois do teste: o p passa a olhar
# um lado só. A estatística continua a de Pearson.
trecho_contagens_evento <- "

#    A hipótese é unilateral: \"greater\" (a proporção de <<EVENTO>> no
#    primeiro grupo é maior que no segundo) ou \"less\" (é menor). O p
#    olha só esse lado; as contagens vão na ordem dos grupos.
n_evento <- tabela[, colnames(tabela) == <<EVENTO>>]
totais   <- rowSums(tabela)
"
variantes_unilateral_proporcoes <- list(
  qui_quadrado = paste0(trecho_contagens_evento, "teste$p  <- suppressWarnings(prop.test(n_evento, totais, correct = FALSE,
                                       alternative = \"<<ALTERNATIVE>>\"))$p.value"),
  exato        = paste0(trecho_contagens_evento, "teste$p  <- fisher.test(cbind(n_evento, totais - n_evento),
                        alternative = \"<<ALTERNATIVE>>\")$p.value")
)

# De onde vem o p: o teste escrito na chamada.
variantes_teste_proporcoes <- list(
  qui_quadrado = "
# 4. O teste: o p vem da distribuição qui-quadrado, com (grupos - 1) ×
#    (categorias - 1) graus de liberdade. Vale quando as frequências
#    esperadas bastam (regra de Cochran, no passo 5).
teste <- tibble(
  teste       = \"Qui-quadrado de Pearson\",
  estatistica = unname(pearson$statistic),
  gl          = unname(pearson$parameter),
  p           = pearson$p.value,
  p_por       = \"da distribuição qui-quadrado\"
)",
  exato = "
# 4. O teste: o p exato de Fisher (Fisher-Freeman-Halton, em tabelas
#    maiores que 2 × 2) soma as probabilidades de todas as tabelas com os
#    mesmos totais de linha e de coluna tão ou menos prováveis que a
#    observada. Não depende das frequências esperadas. O qui-quadrado fica
#    na tabela como a medida do afastamento da independência.
exato <- fisher.test(tabela, workspace = 2e7)
teste <- tibble(
  teste       = if_else(nrow(tabela) == 2 & ncol(tabela) == 2,
                        \"Exato de Fisher\", \"Exato de Fisher-Freeman-Halton\"),
  estatistica = unname(pearson$statistic),
  gl          = unname(pearson$parameter),
  p           = exato$p.value,
  p_por       = \"do teste exato\"
)",
  monte_carlo = "
# 4. O teste: o p por Monte Carlo sorteia 100 000 tabelas com os mesmos
#    totais de linha e de coluna e conta em quantas o qui-quadrado ficou
#    tão grande quanto o observado. Serve às tabelas grandes demais para o
#    teste exato. set.seed() fixa o sorteio, para o p se repetir.
set.seed(2026)
monte_carlo <- chisq.test(tabela, simulate.p.value = TRUE, B = 100000)
teste <- tibble(
  teste       = \"Qui-quadrado com p por Monte Carlo\",
  estatistica = unname(pearson$statistic),
  gl          = unname(pearson$parameter),
  p           = monte_carlo$p.value,
  p_por       = \"do sorteio de 100 000 tabelas (Monte Carlo)\"
)"
)


# grafico_proporcoes() ---------------------------------------------------------
#' Como mostrar a proporção de cada grupo numa só figura?
#'
#' A figura principal da comparação de proporções. Cada ponto é a proporção de uma categoria num grupo; a barra, o seu intervalo de confiança exato (Clopper-Pearson); ao lado, a porcentagem e a contagem ("3 de 22"). Com um evento em destaque, a figura mostra só a proporção dele, e a linha tracejada com a faixa cinza, a proporção no conjunto e o seu intervalo. Sem evento, cada categoria ganha uma cor.
#'
#' Quando a comparação é com uma referência, sem grupos, a figura mostra a proporção do evento e a linha tracejada da referência (uma proporção), ou um ponto por categoria e um losango vazio na proporção esperada (aderência). Nos pares do McNemar, mostra a proporção do evento em cada medida, ligadas por uma linha.
#'
#' Os intervalos dizem o quanto cada proporção ainda pode variar: com grupos pequenos, eles ficam largos, e um teste sem evidência de diferença não mostra que as proporções sejam iguais.
#'
#' Nas frequências de descrever_variaveis(), que não têm intervalo de confiança, a figura é de barras: a porcentagem de cada categoria ou, com classes, um histograma, com um painel por grupo.
#'
#' Na PCA de [explorar_semelhancas()], cada barra é a variação que uma componente explica, até a décima, e a linha tracejada é o que o acaso daria, pela análise paralela: interessam as barras que passam dela.
#'
#' @param resultado o que comparar_proporcoes() devolveu, descrever_variaveis() com medida = "frequencias" ou explorar_semelhancas()
#' @param evento a categoria em destaque, entre aspas; sem ela, vale a de comparar_proporcoes() e, se lá também não houver, a figura mostra todas as categorias
#' @param rotulo_grupos texto do eixo dos grupos (ou das categorias, com `referencia`); sem ele, vai o de comparar_proporcoes()
#' @param titulo título da figura (padrão: sem título)
#' @param explicacao TRUE (padrão) escreve no topo o que cada elemento mostra; FALSE tira, para a explicação ir para a legenda do artigo
#' @param mostrar_geral TRUE (padrão) desenha a proporção do evento no conjunto, com o seu intervalo (só com um evento em destaque); com `referencia`, desenha a proporção esperada; nos pares, a linha que liga as duas medidas; na PCA, a linha do acaso
#' @param mostrar_contagens TRUE (padrão) escreve ao lado de cada ponto a porcentagem e a contagem
#' @param casas casas decimais das porcentagens escritas (padrão 1)
#' @param tamanho_texto tamanho base do texto (padrão 12); as marcas e a explicação acompanham
#' @param fonte "sans" (padrão; Arial no Windows) ou "serif" (Times New Roman no Windows), para todos os textos
#' @param mostrar_codigo TRUE imprime o código R antes do gráfico
#'
#' @return Devolve um gráfico do ggplot2; ajustes extras entram com +.
#'
#' @examples
#' # Fraude na venda de espadarte por local (Dufflocq et al., 2022).
#' espadarte <- data.frame(
#'   local    = rep(c("Mercado de peixe", "Feira livre", "Supermercado"), each = 2),
#'   situacao = rep(c("fraude", "correta"), times = 3),
#'   amostras = c(3, 19, 1, 19, 0, 5)
#' )
#' resultado <- espadarte |>
#'   comparar_proporcoes(resposta   = situacao,
#'                       grupos     = local,
#'                       frequencia = amostras,
#'                       teste      = "exato",
#'                       evento     = "fraude")
#'
#' resultado |>
#'   grafico_proporcoes()
#'
#' @concept Comparar proporções
#' @export
grafico_proporcoes <- function(resultado,
                               evento            = NULL,
                               rotulo_grupos     = NULL,
                               titulo            = NULL,
                               explicacao        = TRUE,
                               mostrar_geral     = TRUE,
                               mostrar_contagens = TRUE,
                               casas             = 1,
                               tamanho_texto     = 12,
                               fonte             = c("sans", "serif"),
                               mostrar_codigo    = FALSE) {

  # Guardamos o nome do resultado, como o aluno o chamou.
  nome_resultado <- nome_do_objeto(substitute(resultado), padrao = "resultado")

  # Este gráfico desenha o resultado de comparar_proporcoes() e as frequências
  # de descrever_variaveis().
  if (!is.element(ou_entao(resultado$nomes$analise, ""), c("descricao_frequencias", "pca"))) {
    conferir_resultado(resultado, "clara_proporcoes",
                       "grafico_proporcoes() desenha o resultado de comparar_proporcoes().")
  }

  # Conferimos as escolhas antes de desenhar. Nas opções listadas no padrão
  # (que o Tab do RStudio mostra), sem escolha vale a primeira.
  fonte <- escolher_opcao(fonte, c("sans", "serif"), "fonte")
  conferir_sim_ou_nao(explicacao,        "explicacao")
  conferir_sim_ou_nao(mostrar_geral,     "mostrar_geral")
  conferir_sim_ou_nao(mostrar_contagens, "mostrar_contagens")
  conferir_rotulo(rotulo_grupos, "rotulo_grupos")
  if (!is.numeric(casas) || length(casas) != 1 || casas < 0) {
    stop("casas aceita um número inteiro, como 0 ou 1.", call. = FALSE)
  }

  # A variação explicada por componente (em clara_semelhancas.R).
  if (resultado$nomes$analise == "pca") {
    if (!is.null(evento) || !is.null(rotulo_grupos)) {
      stop("Na PCA, a figura mostra a variação de cada componente: tire evento e rotulo_grupos.",
           call. = FALSE)
    }
    return(grafico_proporcoes_pca(
      resultado, nome_resultado, titulo, explicacao, mostrar_geral, mostrar_contagens, casas,
      tamanho_texto, fonte, mostrar_codigo
    ))
  }

  # As frequências de descrever_variaveis() são desenhadas em barras.
  if (resultado$nomes$analise == "descricao_frequencias") {
    if (!is.null(evento) || !is.null(rotulo_grupos)) {
      stop("Nas frequências, a figura mostra todas as categorias, e os nomes vêm de rotulos =, em ",
           "descrever_variaveis(): tire evento e rotulo_grupos.", call. = FALSE)
    }
    return(grafico_proporcoes_descricao(
      resultado, nome_resultado, titulo, explicacao, mostrar_contagens, casas, tamanho_texto,
      fonte, mostrar_codigo
    ))
  }

  # Os pares e a comparação com a referência têm a sua figura.
  if (resultado$nomes$analise == "mcnemar") {
    if (!is.null(evento)) {
      stop("evento só escolhe a categoria na comparação entre grupos; nos pares, a figura mostra a ",
           "análise como ela foi feita.", call. = FALSE)
    }
    return(grafico_proporcoes_pares(
      resultado, nome_resultado, rotulo_grupos, titulo, explicacao, mostrar_geral,
      mostrar_contagens, casas, tamanho_texto, fonte, mostrar_codigo
    ))
  }
  if (is.element(resultado$nomes$analise, analises_com_referencia)) {
    if (!is.null(evento)) {
      stop("evento só escolhe a categoria na comparação entre grupos; com referencia =, a figura ",
           "mostra a análise como ela foi feita.", call. = FALSE)
    }
    return(grafico_proporcoes_referencia(
      resultado, nome_resultado, rotulo_grupos, titulo, explicacao, mostrar_geral,
      mostrar_contagens, casas, tamanho_texto, fonte, mostrar_codigo
    ))
  }

  # Sem evento aqui, vale o da análise; sem nenhum, todas as categorias.
  evento <- ou_entao(evento, resultado$nomes$evento)
  categorias <- levels(resultado$dados[[resultado$nomes$resposta]])
  if (!is.null(evento) && (length(evento) != 1 || !is.element(as.character(evento), categorias))) {
    stop("evento deve ser uma das categorias de ", resultado$nomes$resposta, ": ",
         paste0("\"", categorias, "\"", collapse = ", "), ".", call. = FALSE)
  }
  um_evento <- !is.null(evento)
  # O rótulo é o do evento da análise; outra categoria vai com o próprio nome.
  nome_evento <- if (identical(as.character(evento), as.character(resultado$nomes$evento)))
    resultado$nomes$rotulo_evento else evento
  geral     <- um_evento && mostrar_geral
  rotulo_grupos <- ou_entao(rotulo_grupos, resultado$nomes$rotulo_grupos)

  # A explicação do topo cita só as partes que aparecem na figura.
  nivel  <- format(resultado$nomes$confianca * 100)
  partes <- c(paste0("pontos: proporção de ", if (um_evento) nome_evento else "cada categoria",
                     " em cada grupo"),
              paste0("barras: intervalo de confiança exato de ", nivel, "%"),
              if (geral) "tracejado e faixa cinza: o conjunto, com o seu intervalo")
  texto_explicacao <- paste0(paste(partes, collapse = "; "), ".")
  texto_explicacao <- paste0(toupper(substr(texto_explicacao, 1, 1)),
                             substring(texto_explicacao, 2))
  texto_explicacao <- paste(strwrap(texto_explicacao, width = round(95 * 12 / tamanho_texto)),
                            collapse = "\\n")

  # O preparo e as camadas: com um evento, uma cor só; sem ele, uma cor por
  # categoria, com os pontos lado a lado em cada grupo.
  t <- trechos_grafico_proporcoes
  preparo <- c(
    if (um_evento) t$pontos_evento else c(trecho_de_cores(paletas_clara$ocean, "RESPOSTA"), t$pontos_todas),
    if (mostrar_contagens) t$texto,
    if (geral) t$geral
  )
  linhas_labs <- c(
    if (!is.null(titulo)) "    title    = \"<<TITULO>>\",",
    if (explicacao) "    subtitle = \"<<EXPLICACAO>>\",",
    if (!um_evento) "    colour   = \"<<ROTULO_RESPOSTA>>\",",
    "    x        = \"<<EIXO_X>>\",",
    "    y        = \"<<ROTULO_GRUPOS>>\""
  )
  camadas <- c(
    if (um_evento) t$base_evento else t$base_todas,
    if (geral) t$faixa_geral,
    if (um_evento) t$barras_evento else t$barras_todas,
    if (um_evento) t$circulos_evento else t$circulos_todas,
    if (mostrar_contagens && um_evento) t$rotulos_evento,
    if (mostrar_contagens && !um_evento) t$rotulos_todas,
    if (!um_evento) t$escala_cores,
    t$escala_x,
    t$escala_y,
    paste(c("  labs(", linhas_labs, "  )"), collapse = "\n"),
    t$tema
  )
  receita <- paste(c(trimws(preparo),
                     paste0("# A figura, camada por camada.\n",
                            paste(camadas, collapse = " +\n"))),
                   collapse = "\n\n")

  # Trocamos os marcadores pelos nomes e pelas escolhas desta figura.
  receita <- preencher_receita(receita, list(
    RESULTADO          = nome_resultado,
    GRUPOS             = resultado$nomes$grupos,
    RESPOSTA           = resultado$nomes$resposta,
    EVENTO             = if (um_evento) deparse(evento),
    ROTULO_GRUPOS      = rotulo_grupos,
    ROTULO_RESPOSTA    = resultado$nomes$rotulo_resposta,
    EIXO_X             = if (um_evento) paste0("Proporção de ", nome_evento) else "Proporção dentro do grupo",
    TITULO             = ou_entao(titulo, ""),
    EXPLICACAO         = texto_explicacao,
    CASAS              = casas,
    TAMANHO            = tamanho_texto,
    FAMILIA_TEXTO      = dplyr::case_when(fonte == "serif" ~ ", family = \"serif\"",
                                          .default         = ""),
    FAMILIA_TEMA       = dplyr::case_when(fonte == "serif" ~ ", base_family = \"serif\"",
                                          .default         = ""),
    TAMANHO_MARCAS     = round(3.6 * tamanho_texto / 12, 1),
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

# Os trechos da receita de grafico_proporcoes(). A função escolhe os que a
# figura pedida usa e os junta, na ordem, numa receita só.
trechos_grafico_proporcoes <- list()

# Preparo: as proporções do evento em destaque.
trechos_grafico_proporcoes$pontos_evento <- "
# A proporção de <<EVENTO>> em cada grupo, com o intervalo exato. Os grupos
# vão de cima para baixo na ordem da base: o eixo y começa por baixo, por
# isso os níveis entram em ordem invertida, com rev().
pontos <- <<RESULTADO>>$proporcoes |>
  filter(<<RESPOSTA>> == <<EVENTO>>) |>
  mutate(<<GRUPOS>> = factor(<<GRUPOS>>, levels = rev(levels(<<GRUPOS>>))))"

# Preparo: as proporções de todas as categorias.
trechos_grafico_proporcoes$pontos_todas <- "
# A proporção de cada categoria em cada grupo, com o intervalo exato. Os
# grupos vão de cima para baixo na ordem da base (níveis invertidos com rev(),
# porque o eixo y começa por baixo).
pontos <- <<RESULTADO>>$proporcoes |>
  mutate(<<GRUPOS>> = factor(<<GRUPOS>>, levels = rev(levels(<<GRUPOS>>))))"

# Preparo: o texto de cada ponto, com vírgula decimal.
trechos_grafico_proporcoes$texto <- "
# O texto ao lado de cada ponto: a porcentagem e a contagem (3 de 22).
com_virgula <- function(x, casas = 1) {
  formatC(x, format = \"f\", digits = casas, decimal.mark = \",\")
}
pontos <- pontos |>
  mutate(texto = paste0(com_virgula(100 * proporcao, <<CASAS>>), \"% (\", n, \" de \", total, \")\"))"

# Preparo: a proporção do evento no conjunto.
trechos_grafico_proporcoes$geral <- "
# A proporção de <<EVENTO>> no conjunto, com o seu intervalo.
conjunto <- <<RESULTADO>>$geral |>
  filter(<<RESPOSTA>> == <<EVENTO>>)"

# Camadas da figura.
trechos_grafico_proporcoes$base_evento <- "ggplot(pontos, aes(x = proporcao, y = <<GRUPOS>>))"

trechos_grafico_proporcoes$base_todas <- "ggplot(pontos, aes(x = proporcao, y = <<GRUPOS>>, colour = <<RESPOSTA>>))"

trechos_grafico_proporcoes$faixa_geral <- "  annotate(\"rect\", xmin = conjunto$ic_inf, xmax = conjunto$ic_sup,
           ymin = -Inf, ymax = Inf, fill = \"grey50\", alpha = 0.12) +
  geom_vline(xintercept = conjunto$proporcao, linetype = \"dashed\", colour = \"grey40\")"

trechos_grafico_proporcoes$barras_evento <- "  geom_errorbar(aes(xmin = ic_inf, xmax = ic_sup), width = 0.15,
                orientation = \"y\", colour = \"#0F3B5F\", linewidth = 0.6)"

trechos_grafico_proporcoes$barras_todas <- "  geom_errorbar(aes(xmin = ic_inf, xmax = ic_sup), width = 0.15, orientation = \"y\",
                linewidth = 0.6, position = position_dodge(width = 0.6, orientation = \"y\", reverse = TRUE))"

trechos_grafico_proporcoes$circulos_evento <- "  geom_point(size = 3.5, shape = 21, fill = \"#E76F51\", colour = \"white\", stroke = 1)"

trechos_grafico_proporcoes$circulos_todas <- "  geom_point(size = 3, position = position_dodge(width = 0.6, orientation = \"y\", reverse = TRUE))"

trechos_grafico_proporcoes$rotulos_evento <- "  geom_text(aes(x = ic_sup, label = texto), hjust = -0.15,
            size = <<TAMANHO_MARCAS>>, colour = \"#0F3B5F\"<<FAMILIA_TEXTO>>)"

trechos_grafico_proporcoes$rotulos_todas <- "  geom_text(aes(x = ic_sup, label = texto), hjust = -0.15, size = <<TAMANHO_MARCAS>>,
            position = position_dodge(width = 0.6, orientation = \"y\", reverse = TRUE),
            show.legend = FALSE<<FAMILIA_TEXTO>>)"

trechos_grafico_proporcoes$escala_cores <- "  scale_colour_manual(values = cores, breaks = levels(pontos$<<RESPOSTA>>))"

trechos_grafico_proporcoes$escala_x <- "  scale_x_continuous(limits = c(0, 1),
                     breaks = seq(0, 1, by = 0.25),
                     labels = function(x) paste0(100 * x, \"%\"),
                     expand = expansion(mult = c(0.02, 0.02)))"

# O texto ao lado de um ponto perto de 100% sai do painel: clip = \"off\"
# deixa ele aparecer na margem da direita, que o tema alarga.
trechos_grafico_proporcoes$escala_y <- "  coord_cartesian(clip = \"off\")"

trechos_grafico_proporcoes$tema <- "  theme_classic(base_size = <<TAMANHO>><<FAMILIA_TEMA>>) +
  theme(
    plot.title          = element_text(colour = \"#0F3B5F\"),
    plot.subtitle       = element_text(size = <<TAMANHO_EXPLICACAO>>, colour = \"grey30\"),
    plot.title.position = \"plot\",
    panel.grid.major.x  = element_line(colour = \"grey92\"),
    legend.position     = \"top\",
    plot.margin         = margin(5.5, 80, 5.5, 5.5)
  )"


# As receitas das proporções para qualquer análise ----------------------------
#
# medir_efeito(), escrever_resultados(), exibir_teste() e exibir_resumo()
# moram em clara_qualquer_analise.R e escolhem a receita pela análise feita.
# Estas são as receitas das proporções. Não há receita de
# grafico_residuos() nem de grafico_qq(): numa tabela de contingência não há
# resíduos de um modelo para conferir; os resíduos ajustados de cada célula
# estão em resultado$celulas.

# Os marcadores próprios das proporções, que as funções gerais acrescentam.
marcadores_proporcoes <- function(resultado) {
  if (!inherits(resultado, "clara_proporcoes")) return(list())
  evento <- resultado$nomes$evento
  c(list(
    RESPOSTA   = resultado$nomes$resposta,
    EVENTO     = if (is.null(evento)) "NULL" else deparse(evento),
    NOME_EVENTO = if (is.null(evento)) "NULL" else deparse(resultado$nomes$rotulo_evento),
    ALTERNATIVA = resultado$nomes$alternativa,
    NOME_TESTE = resultado$teste$teste
  ), marcadores_referencia(resultado), marcadores_pares(resultado))
}

# V de Cramér, com intervalo de confiança, e a leitura pela convenção de Cohen.
receitas_efeito$proporcoes <- "
# Tamanho de efeito da tabela de contingência, com intervalo de confiança.
# V de Cramér: raiz de X² / (n × (k - 1)), com k o menor número entre grupos
# e categorias; vai de 0 (nenhuma associação) a 1 (associação perfeita). Na
# tabela 2 × 2, é o phi. adjust = FALSE dá o V clássico, sem a correção de
# viés; o intervalo vem do qui-quadrado não central.
tabela <- <<RESULTADO>>$tabela
v      <- cramers_v(tabela, adjust = FALSE, ci = <<CONFIANCA>>, alternative = \"two.sided\")

# A convenção de Cohen (0,1, 0,3 e 0,5) vale para k - 1 = 1; com tabelas
# maiores, os limites se dividem pela raiz de k - 1.
limites <- c(0.1, 0.3, 0.5) / sqrt(min(dim(tabela)) - 1)

tibble(
  medida  = \"V de Cramér\",
  valor   = v$Cramers_v,
  ic_inf  = v$CI_low,
  ic_sup  = v$CI_high,
  leitura = case_when(valor < limites[1] ~ \"desprezível\",
                      valor < limites[2] ~ \"pequeno\",
                      valor < limites[3] ~ \"médio\",
                      .default           = \"grande\")
)"

# Amostra, teste, proporções, efeito, resíduos, pressupostos, alerta,
# síntese, notas das tabelas e legenda da figura.
receitas_textos$proporcoes <- "
# 1. Números com vírgula decimal, e o p como se escreve em texto científico.
com_virgula <- function(x, casas = 2) {
  formatC(x, format = \"f\", digits = casas, decimal.mark = \",\")
}
porcentagem <- function(x) paste0(com_virgula(100 * x, 1), \"%\")

# 2. As peças do resultado que as frases usam.
alfa         <- <<ALFA>>
evento       <- <<EVENTO>>
nome_evento  <- <<NOME_EVENTO>>
alternativa  <- \"<<ALTERNATIVA>>\"
amostra      <- <<RESULTADO>>$amostra
teste        <- <<RESULTADO>>$teste
proporcoes   <- <<RESULTADO>>$proporcoes
geral        <- <<RESULTADO>>$geral
diferenca    <- <<RESULTADO>>$diferenca
celulas      <- <<RESULTADO>>$celulas
cochran      <- <<RESULTADO>>$pressupostos

# O p escrito com a sua origem: exato e Monte Carlo levam o nome junto.
nome_p <- case_when(teste$p_por == \"do teste exato\" ~ \"*p* exato\",
                    str_detect(teste$p_por, \"Monte Carlo\") ~ \"*p* (Monte Carlo)\",
                    .default = \"*p*\")
texto_p <- case_when(teste$p < 0.001 ~ paste(nome_p, \"< 0,001\"),
                     .default = paste(nome_p, \"=\", com_virgula(teste$p, 3)))
estatistica <- paste0(\"χ²(\", teste$gl, \") = \", com_virgula(teste$estatistica), \"; \", texto_p)

# 3. A amostra: quantas observações a tabela soma, em quantos grupos.
tamanhos <- proporcoes |>
  distinct(<<GRUPOS>>, total)
texto_amostra <- paste0(
  case_when(amostra$excluidas == 0 ~ \"\",
            amostra$excluidas == 1 ~ \"Uma linha da base ficou de fora por falta de resposta ou de grupo. \",
            .default = paste0(amostra$excluidas, \" linhas da base ficaram de fora por falta de \",
                              \"resposta ou de grupo. \")),
  \"A tabela de contingência reuniu \", amostra$n, \" observações de <<ROTULO_RESPOSTA>> em \",
  amostra$grupos, \" grupos de <<ROTULO_GRUPOS>> (\",
  str_flatten_comma(paste(tamanhos$total, \"em\", tamanhos$<<GRUPOS>>), last = \" e \"),
  \") e \", amostra$categorias, \" categorias (\",
  str_flatten_comma(as.character(geral$<<RESPOSTA>>), last = \" e \"), \").\"
)

# 4. O teste, com o que ele compara: a proporção do evento, se houver um em
#    destaque, ou a distribuição das categorias.
o_que <- if_else(is.null(evento), \"a distribuição de <<ROTULO_RESPOSTA>>\",
                 paste(\"a proporção de\", nome_evento))
nome_teste <- paste0(str_to_lower(str_sub(teste$teste, 1, 1)), str_sub(teste$teste, 2))
pelo <- if_else(teste$p_por == \"do teste exato\", paste(\"Pelo teste\", nome_teste),
                paste(\"Pelo\", nome_teste))
texto_teste <- case_when(
  teste$p < alfa ~
    paste0(pelo, \", \", o_que, \" diferiu entre os grupos \",
           \"de <<ROTULO_GRUPOS>> (\", estatistica, \").\"),
  .default =
    paste0(pelo, \", não houve evidência de que \", o_que,
           \" difira entre os grupos de <<ROTULO_GRUPOS>> (\", estatistica, \").\")
)
#    Na hipótese unilateral, a frase diz o lado.
if (alternativa != \"bilateral\") {
  lado <- paste0(o_que, if_else(teste$p < alfa, \" é \", \" seja \"), alternativa, \" em \", tamanhos$<<GRUPOS>>[1], \" que em \",
                 tamanhos$<<GRUPOS>>[2])
  texto_teste <- paste0(pelo, \", com hipótese unilateral, \",
                        if_else(teste$p < alfa, \"houve\", \"não houve\"), \" evidência de que \",
                        lado, \" (\", estatistica, \").\")
}

# 5. As proporções de cada grupo, com o intervalo exato. Com um evento, uma
#    frase com a proporção dele em cada grupo e no conjunto; sem evento, a
#    distribuição das categorias em cada grupo.
intervalo <- function(n, total, proporcao, ic_inf, ic_sup) {
  paste0(porcentagem(proporcao), \" (\", n, \" de \", total, \"; IC <<NIVEL>>%: \",
         porcentagem(ic_inf), \" a \", porcentagem(ic_sup), \")\")
}
if (is.null(evento)) {
  por_grupo <- proporcoes |>
    group_by(<<GRUPOS>>) |>
    summarise(frase = paste0(<<GRUPOS>>[1], \" (n = \", total[1], \") com \",
                             str_flatten_comma(paste(porcentagem(proporcao), \"de\", <<RESPOSTA>>),
                                               last = \" e \")))
  texto_proporcoes <- paste0(\"Proporções dentro de cada grupo de <<ROTULO_GRUPOS>>: \",
                             paste(por_grupo$frase, collapse = \"; \"), \".\")
} else {
  do_evento <- proporcoes |>
    filter(<<RESPOSTA>> == evento)
  conjunto <- geral |>
    filter(<<RESPOSTA>> == evento)
  texto_proporcoes <- paste0(
    \"A proporção de \", nome_evento, \" foi de \",
    str_flatten_comma(paste(intervalo(do_evento$n, do_evento$total, do_evento$proporcao,
                                      do_evento$ic_inf, do_evento$ic_sup),
                            \"em\", do_evento$<<GRUPOS>>), last = \" e \"),
    \"; no conjunto, \", intervalo(conjunto$n, conjunto$total, conjunto$proporcao,
                                   conjunto$ic_inf, conjunto$ic_sup), \".\"
  )
}
#    Com duas proporções, também a diferença entre elas, em pontos
#    percentuais (12% menos 10% são 2 pontos percentuais).
if (!is.null(diferenca)) {
  texto_diferenca <- paste0(com_virgula(100 * diferenca$diferenca, 1), \" pontos percentuais (IC <<NIVEL>>%: \",
                            com_virgula(100 * diferenca$ic_inf, 1), \" a \",
                            com_virgula(100 * diferenca$ic_sup, 1), \")\")
  texto_proporcoes <- paste0(texto_proporcoes, \" A diferença, \", do_evento$<<GRUPOS>>[1], \" menos \",
                             do_evento$<<GRUPOS>>[2], \", foi de \", texto_diferenca, \".\")
}

# 6. Efeito: o V de Cramér, lido pela convenção de Cohen, com limites que
#    se ajustam ao tamanho da tabela.
tabela  <- <<RESULTADO>>$tabela
v       <- cramers_v(tabela, adjust = FALSE, ci = <<NIVEL>> / 100, alternative = \"two.sided\")
limites <- c(0.1, 0.3, 0.5) / sqrt(min(dim(tabela)) - 1)
classe  <- case_when(v$Cramers_v < limites[1] ~ \"desprezível\",
                     v$Cramers_v < limites[2] ~ \"pequeno\",
                     v$Cramers_v < limites[3] ~ \"médio\",
                     .default                 = \"grande\")
texto_efeito <- paste0(
  \"A força da associação, medida pelo V de Cramér, foi de \", com_virgula(v$Cramers_v, 3),
  \" (IC <<NIVEL>>%: \", com_virgula(v$CI_low, 3), \" a \", com_virgula(v$CI_high, 3),
  \"), um efeito \", classe, \" pela convenção de Cohen.\"
)

# 7. Resíduos: com evidência de associação, as células que se afastaram do
#    esperado (resíduo padronizado ajustado acima do valor crítico).
#    Com um evento em destaque, só as células dele: na tabela de duas
#    categorias, a outra célula de cada grupo é o espelho desta.
destaques <- celulas |>
  filter(leitura != \"perto do esperado\")
if (!is.null(evento)) {
  destaques <- destaques |>
    filter(<<RESPOSTA>> == evento)
}
texto_residuos <- case_when(
  teste$p >= alfa ~
    \"Sem evidência de associação, os resíduos das células não foram interpretados.\",
  nrow(destaques) == 0 ~
    paste0(\"Nenhuma célula se afastou do esperado além do valor crítico dos resíduos \",
           \"padronizados ajustados: a associação se espalha pela tabela.\"),
  .default =
    paste0(\"Os resíduos padronizados ajustados apontaram onde a associação está: \",
           str_flatten_comma(paste0(if (is.null(evento)) destaques$<<RESPOSTA>> else nome_evento, \" em \", destaques$<<GRUPOS>>, \", \",
                                    destaques$leitura, \" (r = \",
                                    com_virgula(destaques$residuo_ajustado), \")\"),
                             last = \" e \"), \".\")
)

# 8. Pressupostos: a independência vem do delineamento; as esperadas, da
#    regra de Cochran.
celulas_baixas <- paste0(sum(celulas$esperadas < 5), \" de \", nrow(celulas), \" células (\",
                         com_virgula(100 * cochran$abaixo_de_5, 0), \"%)\")
cochran_ok <- cochran$estatistica >= 1 & cochran$abaixo_de_5 <= 0.2
texto_cochran <- case_when(
  cochran_ok & teste$p_por == \"da distribuição qui-quadrado\" ~
    paste0(\"As frequências esperadas bastaram para o qui-quadrado (regra de Cochran: \",
           celulas_baixas, \" abaixo de 5; a menor, \", com_virgula(cochran$estatistica), \").\"),
  cochran_ok ~
    paste0(\"As frequências esperadas bastariam para o qui-quadrado (regra de Cochran: \",
           celulas_baixas, \" abaixo de 5; a menor, \", com_virgula(cochran$estatistica),
           \"), mas o p veio \", teste$p_por, \".\"),
  teste$p_por == \"da distribuição qui-quadrado\" ~
    paste0(\"As frequências esperadas ficaram pequenas para o qui-quadrado: \", celulas_baixas,
           \" abaixo de 5, e a menor foi \", com_virgula(cochran$estatistica), \" (a regra de \",
           \"Cochran pede no máximo 20% abaixo de 5 e nenhuma abaixo de 1).\"),
  .default =
    paste0(\"As frequências esperadas ficaram pequenas para o qui-quadrado: \", celulas_baixas,
           \" abaixo de 5, e a menor foi \", com_virgula(cochran$estatistica), \" (a regra de \",
           \"Cochran pede no máximo 20% abaixo de 5 e nenhuma abaixo de 1); por isso o p veio \",
           teste$p_por, \", que não depende delas.\")
)
texto_pressupostos <- paste(
  texto_cochran,
  \"A independência das observações vem do delineamento: cada observação entra uma vez só na\",
  \"tabela, sem pares ou grupos de observações ligadas (o mesmo lote, barco ou indivíduo).\"
)

# 9. Alerta: o que pede cuidado antes de concluir.
raras      <- geral |> slice_min(n, n = 1, with_ties = FALSE)
menor      <- proporcoes |> distinct(<<GRUPOS>>, total) |> slice_min(total, n = 1, with_ties = FALSE)
texto_alerta <- case_when(
  !cochran_ok & teste$p_por == \"da distribuição qui-quadrado\" ~
    paste0(\"Com frequências esperadas tão pequenas, o p do qui-quadrado não é confiável; \",
           \"o teste exato (teste = \\\"exato\\\") é o indicado para esta tabela.\"),
  teste$p >= alfa & raras$n < 10 ~
    paste0(\"Não ter evidência de diferença não mostra que as proporções sejam iguais: com só \",
           raras$n, \" observações na categoria mais rara (\", raras$<<RESPOSTA>>, \"), o teste \",
           \"só detectaria diferenças muito grandes entre os grupos. Os intervalos de confiança \",
           \"mostram o quanto cada proporção ainda pode variar.\"),
  menor$total < 10 ~
    paste0(\"O grupo \", menor$<<GRUPOS>>, \" tem só \", menor$total, \" observações: a proporção \",
           \"dele tem intervalo de confiança largo, e a comparação com ele pede cautela.\"),
  .default =
    paste0(\"O teste mostra associação na amostra, não a causa dela: outras diferenças entre os \",
           \"grupos (época, origem, método de coleta) podem explicá-la.\")
)

# 10. Síntese: o resultado principal numa frase só.
evidencia <- if_else(teste$p < alfa, \"houve evidência de associação\",
                     \"não houve evidência de associação\")
texto_sintese <- paste0(
  \"Na amostra de \", amostra$n, \" observações, \", evidencia, \" entre <<ROTULO_GRUPOS>> e \",
  \"<<ROTULO_RESPOSTA>> (\", estatistica, \"; V de Cramér = \", com_virgula(v$Cramers_v, 3),
  \"). A interpretação deve considerar os intervalos das proporções e o delineamento.\"
)
if (!is.null(diferenca)) {
  texto_sintese <- paste0(
    \"Em \", amostra$n, \" observações, a proporção de \", nome_evento, \" foi de \",
    porcentagem(do_evento$proporcao[1]), \" em \", do_evento$<<GRUPOS>>[1], \" e de \",
    porcentagem(do_evento$proporcao[2]), \" em \", do_evento$<<GRUPOS>>[2], \", uma diferença de \",
    texto_diferenca, \", \", if_else(teste$p < alfa, \"com evidência\", \"sem evidência\"), \" de que \",
    if (alternativa == \"bilateral\") if_else(teste$p < alfa, \"a proporção difere entre os grupos\",
                                                \"a proporção difira entre os grupos\") else lado,
    \" (\", estatistica, \").\"
  )
}

# 11. As notas das tabelas (o teste e a tabela de contingência) e a legenda
#     da figura principal.
texto_nota_teste <- paste0(
  \"χ²: qui-quadrado de Pearson, sem a correção de Yates; GL: graus de liberdade. O p \",
  \"vem \", teste$p_por, \" (α = \", com_virgula(alfa), \").\",
  if_else(alternativa == \"bilateral\", \"\",
          paste0(\" Hipótese unilateral: proporção \", alternativa, \" em \", tamanhos$<<GRUPOS>>[1], \".\")),
  if_else(is.null(diferenca), \"\",
          paste0(\" Diferença: \", diferenca$comparacao, \", em pontos percentuais (p.p.), com o intervalo \",
                 \"de confiança de Newcombe, dos dois lados.\"))
)
texto_nota_tabela <- paste0(
  \"Número de observações e, entre parênteses, a porcentagem dentro de cada grupo de \",
  \"<<ROTULO_GRUPOS>>.\",
  if_else(is.null(evento), \"\",
          paste0(\" IC <<NIVEL>>%: intervalo de confiança exato (Clopper-Pearson) da proporção \",
                 \"de \", nome_evento, \".\"))
)
texto_legenda_figura <- paste0(
  if_else(is.null(evento), \"Proporção de cada categoria de <<ROTULO_RESPOSTA>>\",
          paste(\"Proporção de\", nome_evento)),
  \" em cada grupo de <<ROTULO_GRUPOS>> (pontos), com o intervalo de confiança exato de \",
  \"<<NIVEL>>% (barras) e, ao lado, a porcentagem e a contagem.\",
  if_else(is.null(evento), \"\",
          \" A linha tracejada e a faixa cinza mostram a proporção no conjunto e o seu intervalo.\")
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

# As receitas de exibir_teste() e exibir_resumo(). O trecho dos números
# (<<NUMEROS>>) e o do tema (<<TEMA>>) vêm de clara_formatar.R.
receitas_tabela_teste$proporcoes <- "<<NUMEROS>>

# 2. A tabela do teste: o qui-quadrado de Pearson, os graus de liberdade e
#    o p (que vem do teste escrito na análise).
tabela <- <<RESULTADO>>$teste |>
  transmute(Teste = teste,
            `χ²`  = com_virgula(estatistica),
            GL    = as.character(gl),
            p     = texto_p(p))

# Com duas proporções, a diferença entre elas, em pontos percentuais.
diferenca <- <<RESULTADO>>$diferenca
if (!is.null(diferenca)) {
  tabela <- tabela |>
    mutate(`Diferença (p.p.)` = com_virgula(100 * diferenca$diferenca, 1),
           `<<ROTULO_IC>>`    = paste(com_virgula(100 * diferenca$ic_inf, 1), \"a\",
                                      com_virgula(100 * diferenca$ic_sup, 1)),
           .before = p)
}

# 3. A tabela no tema escolhido.
tabela |>
  <<TEMA>> <<NOTA>>"

receitas_tabela_resumo$proporcoes <- "<<NUMEROS>>

# 2. A tabela de contingência como nas revistas: em cada célula, o número de
#    observações e, entre parênteses, a porcentagem dentro do grupo; na
#    última coluna, o total do grupo; na última linha, o conjunto.
evento <- <<EVENTO>>
celula <- function(n, proporcao) paste0(n, \" (\", com_virgula(100 * proporcao, 1), \"%)\")

linhas <- <<RESULTADO>>$proporcoes |>
  mutate(<<GRUPOS>> = as.character(<<GRUPOS>>),
         valor      = celula(n, proporcao))
conjunto <- <<RESULTADO>>$geral |>
  mutate(<<GRUPOS>> = \"Total\",
         valor      = celula(n, proporcao))

tabela <- bind_rows(linhas, conjunto) |>
  select(<<GRUPOS>>, <<RESPOSTA>>, valor) |>
  pivot_wider(names_from = <<RESPOSTA>>, values_from = valor) |>
  left_join(bind_rows(distinct(linhas, <<GRUPOS>>, total),
                      distinct(conjunto, <<GRUPOS>>, total)),
            by = \"<<GRUPOS>>\") |>
  rename(`<<ROTULO_GRUPOS>>` = <<GRUPOS>>, Total = total) |>
  mutate(Total = as.character(Total))

# 3. Com um evento em destaque, o intervalo de confiança exato da proporção
#    dele em cada grupo e no conjunto.
if (!is.null(evento)) {
  intervalos <- bind_rows(linhas, conjunto) |>
    filter(<<RESPOSTA>> == evento) |>
    transmute(ic = paste0(com_virgula(100 * ic_inf, 1), \" a \",
                          com_virgula(100 * ic_sup, 1), \"%\"))
  names(intervalos) <- paste0(\"<<ROTULO_IC>> (\", <<NOME_EVENTO>>, \")\")
  tabela <- bind_cols(tabela, intervalos)
}

# 4. A tabela no tema escolhido.
tabela |>
  <<TEMA>> <<NOTA>>"


# Exibição no console ----------------------------------------------------------
#
# Ao digitar o nome do resultado no console, o R chama esta função.
# Ela mostra a análise como um pequeno relatório, na ordem do estudo.

#' @export
print.clara_proporcoes <- function(x, ...) {

  # Os pares, uma proporção e a aderência têm o seu relatório.
  if (x$nomes$analise == "mcnemar") return(mostrar_proporcoes_pares(x))
  if (is.element(x$nomes$analise, analises_com_referencia)) {
    return(mostrar_proporcoes_referencia(x))
  }

  # Título e tamanho da amostra.
  cat("\nComparação de proporções:", x$nomes$rotulo_resposta, "por", x$nomes$rotulo_grupos, "\n")
  cat(x$amostra$n, " observações em ", x$amostra$grupos, " grupos e ",
      x$amostra$categorias, " categorias", sep = "")
  if (x$amostra$excluidas > 0) {
    cat("; ", x$amostra$excluidas, " de ", x$amostra$linhas,
        " linhas excluídas por falta de resposta ou de grupo", sep = "")
  }
  cat("\n")

  # A tabela de contingência, com os totais.
  cat("\n# Tabela de contingência\n")
  print(stats::addmargins(x$tabela))

  # O teste e a conclusão.
  cat("\n# Teste\n")
  cat(x$teste$teste, ": qui-quadrado = ", formatar_numero(x$teste$estatistica), "; GL = ",
      x$teste$gl, "; ", formatar_p(x$teste$p, no_texto = TRUE), " (", x$teste$p_por, "): ",
      dplyr::case_when(x$teste$p < 1 - x$nomes$confianca ~ "há evidência",
                       .default = "não há evidência"),
      switch(x$nomes$alternativa,
             bilateral = " de associação.",
             paste0(" de que a proporção de ", x$nomes$rotulo_evento, dplyr::if_else(x$teste$p < 1 - x$nomes$confianca, " é ", " seja "), x$nomes$alternativa,
                    " em ", rownames(x$tabela)[1], " que em ", rownames(x$tabela)[2], ".")),
      "\n", sep = "")

  # As proporções do evento em destaque, ou de todas as categorias.
  cat("\n# Proporções (", rotulo_ic(x$nomes$confianca), " exato)\n", sep = "")
  proporcoes <- x$proporcoes
  if (!is.null(x$nomes$evento)) {
    proporcoes <- proporcoes[as.character(proporcoes[[x$nomes$resposta]]) == x$nomes$evento, ]
  }
  print(proporcoes)

  # Com duas proporções, a diferença entre elas.
  if (!is.null(x$diferenca)) {
    cat("\n# Diferença entre as duas proporções (", rotulo_ic(x$nomes$confianca), " de Newcombe)\n", sep = "")
    print(x$diferenca)
  }

  # A regra de Cochran.
  cat("\n# Pressupostos\n")
  print(x$pressupostos)
  if (x$pressupostos$abaixo_de_5 > 0.2 || x$pressupostos$estatistica < 1) {
    cat(dplyr::case_when(
      x$nomes$teste == "qui_quadrado" ~
        "Esperadas pequenas: o p do qui-quadrado não é confiável; use teste = \"exato\".\n",
      .default = "Esperadas pequenas: por isso o p veio do teste escolhido, que não depende delas.\n"
    ))
  }
  cat("A independência das observações vem do delineamento.\n")

  # Um lembrete das partes que podem ser abertas com $.
  cat("\nPartes do resultado: $teste $tabela $proporcoes $geral",
      if (!is.null(x$diferenca)) "$diferenca", "$celulas $pressupostos $amostra $dados\n")

  invisible(x)
}
