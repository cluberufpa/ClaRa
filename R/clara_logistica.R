# =============================================================================
#  ClaRa: prever a ocorrência
# =============================================================================
#
#  Tudo da pergunta "a chance de um evento muda com o preditor?": a análise
#  (prever_ocorrencia(), uma regressão logística binária), a figura principal
#  (grafico_probabilidade()), as receitas que as funções para qualquer
#  análise usam com a logística e o relatório no console.
# =============================================================================


# Prever ocorrência ------------------------------------------------------------
#
# Pergunta: a chance de um evento muda com o preditor?
# prever_ocorrencia() ajusta a curva em S; grafico_probabilidade() a mostra
# com as observações. A regressão logística estima a probabilidade de um
# evento (estar madura, ter parasito, sobreviver) para cada valor de um
# preditor numérico, e o valor do preditor em que essa probabilidade chega a
# 50% (o L50 da maturação).

# prever_ocorrencia() ----------------------------------------------------------
#' A chance de um evento muda com o preditor?
#'
#' Ajusta a curva em S da regressão logística binária: a probabilidade de um evento (estar madura, ter parasito, sobreviver) para cada valor de um preditor numérico (comprimento, peso, dose). Use quando a resposta tem só duas categorias, como madura e imatura, sim e não, ou 1 e 0.
#'
#' Faz a análise na ordem em que a estudamos: as observações, a curva e os seus coeficientes, a razão de chances, o ajuste do modelo inteiro, os valores do preditor em que a probabilidade chega a cada porcentagem pedida (com 0.5, o L50), os pressupostos e as observações que merecem conferência.
#'
#' - **Evento**: a categoria da resposta que vale 1 na análise. Ele é sempre escrito na chamada (`evento = "madura"`), porque a ClaRa não escolhe por você qual categoria conta como ocorrência.
#' - **Pontos da curva**: com `probabilidades = 0.5`, o valor do preditor em que metade das observações tem o evento (o L50 da maturação, a DL50 da toxicologia); `probabilidades = c(0.5, 0.95)` acrescenta o L95. O nome sai de `nome_pontos` (`"L"` dá L50 e L95). O intervalo vem do método delta.
#' - **Pressupostos**: a independência vem do delineamento. A ClaRa confere a calibração (Hosmer-Lemeshow, em 10 classes de probabilidade prevista), a forma da curva (Box-Tidwell, só com o preditor positivo) e se há eventos suficientes (10 na categoria mais rara).
#' - **Influência**: observações com resíduo padronizado acima de 3, alavancagem acima de 2p/n ou distância de Cook acima de 4/n. São sinais para investigar, nunca ordens para apagar linhas.
#'
#' @param dados a tabela, com uma linha por observação
#' @param resposta a coluna com as duas categorias (madura e imatura, sim e não, 1 e 0); outras categorias devem sair no preparo, com filter()
#' @param preditor a coluna numérica que pode mudar a chance do evento (comprimento, peso, dose...)
#' @param evento a categoria da resposta que conta como ocorrência, entre aspas se for texto (`"madura"`) ou como número (`1`)
#' @param rotulo_evento como chamar o evento nos gráficos e nos textos, completando "probabilidade de ..." (ex.: "estar madura"); sem ele, vai o próprio evento
#' @param rotulo_preditor como chamar o preditor nos gráficos e nos textos (ex.: "Comprimento total (cm)"); sem ele, vai o nome da coluna. Os rótulos ficam guardados no resultado: as funções que vêm depois já os usam
#' @param probabilidades as probabilidades cujo valor do preditor se quer estimar (padrão 0.5, o L50); um vetor, como c(0.5, 0.95), estima vários
#' @param nome_pontos a letra que dá nome aos pontos da curva: "X" (padrão) dá X50; "L" dá L50, como na maturação
#' @param confianca nível de confiança dos intervalos (padrão 0.95); a significância dos testes é 1 - confianca
#' @param mostrar_codigo TRUE imprime o código R antes do resultado
#'
#' @return Devolve uma lista. Cada parte se abre com $:
#'
#' - `resultado$coeficientes`: intercepto e inclinação na escala do logito, com erro padrão, intervalo de confiança, z, p e a razão de chances com o seu intervalo
#' - `resultado$ajuste`: n, eventos, o teste da razão de verossimilhança (qui-quadrado, GL e p), os pseudo-R² de McFadden e de Nagelkerke, a área sob a curva ROC (AUC) e o AIC
#' - `resultado$pontos`: os valores do preditor para cada probabilidade pedida (como o L50), com erro padrão, intervalo e se estão dentro da faixa observada
#' - `resultado$pressupostos`: as conferências do modelo, com a leitura de cada uma
#' - `resultado$calibracao`: eventos observados e esperados em cada uma das 10 classes de probabilidade prevista (a tabela do Hosmer-Lemeshow)
#' - `resultado$influencia`: as observações que merecem conferência e por quê (vazia quando não há nenhuma)
#' - `resultado$amostra`: observações no total, usadas, excluídas, com o evento e sem ele
#' - `resultado$dados`: as observações usadas, com `ocorreu` (1 com o evento, 0 sem ele), `prevista` (a probabilidade da curva) e `linha_da_base` (a posição na tabela original)
#' - `resultado$modelo`: o modelo do R (glm), para quem quiser ir além
#'
#' @examples
#' # Câmbio manual (am = 1) ou automático (am = 0) pelo peso dos carros (mtcars, do R).
#' resultado <- mtcars |>
#'   prever_ocorrencia(resposta        = am,
#'                     preditor        = wt,
#'                     evento          = 1,
#'                     rotulo_evento   = "câmbio manual",
#'                     rotulo_preditor = "Peso (1000 lb)")
#'
#' resultado
#' resultado$pontos
#'
#' @concept Prever ocorrência
#' @export
prever_ocorrencia <- function(dados,
                              resposta,
                              preditor,
                              evento,
                              rotulo_evento   = NULL,
                              rotulo_preditor = NULL,
                              probabilidades  = 0.5,
                              nome_pontos     = "X",
                              confianca       = 0.95,
                              mostrar_codigo  = FALSE) {

  # Guardamos o nome da tabela que o aluno usou (peixes, por exemplo).
  nome_dados <- nome_do_objeto(substitute(dados), padrao = "dados")

  # Guardamos os nomes das duas colunas, como o aluno as escreveu.
  coluna_resposta <- rlang::as_name(rlang::ensym(resposta))
  coluna_preditor <- rlang::as_name(rlang::ensym(preditor))

  # O evento não tem padrão: sem ele, a conferência lista as categorias.
  if (missing(evento)) evento <- NULL
  if (is.factor(evento)) evento <- as.character(evento)

  # Antes de calcular, conferimos se as colunas e o evento servem para a curva.
  conferir_colunas_ocorrencia(dados, coluna_resposta, coluna_preditor, evento)
  conferir_rotulo(rotulo_evento, "rotulo_evento")
  conferir_rotulo(rotulo_preditor, "rotulo_preditor")
  conferir_probabilidades(probabilidades)
  if (!is.character(nome_pontos) || length(nome_pontos) != 1 || !nzchar(nome_pontos)) {
    stop("nome_pontos aceita um texto curto entre aspas, como \"L\" (L50) ou \"X\" (X50).",
         call. = FALSE)
  }

  # O teste da forma da curva usa o logaritmo do preditor: só entra quando
  # todos os valores usados são positivos.
  completas  <- !is.na(dados[[coluna_resposta]]) & !is.na(dados[[coluna_preditor]])
  positivo   <- all(dados[[coluna_preditor]][completas] > 0)
  trecho_forma <- variantes_logistica[[dplyr::case_when(
    positivo ~ "com_box_tidwell",
    .default = "sem_box_tidwell"
  )]]

  # Trocamos os marcadores da receita pelos nomes desta análise. O trecho da
  # forma da curva entra primeiro, porque também tem marcadores.
  receita <- preencher_receita(receita_logistica, list(
    FORMA = trecho_forma
  ))
  receita <- preencher_receita(receita, list(
    DADOS          = nome_dados,
    RESPOSTA       = coluna_resposta,
    PREDITOR       = coluna_preditor,
    EVENTO         = deparse(evento),
    PROBABILIDADES = deparse(probabilidades),
    NOME_PONTOS    = nome_pontos,
    CONFIANCA      = confianca,
    ALFA           = 1 - confianca
  ))

  # Rodamos a receita, mostrando o código antes, se o aluno pediu.
  resultado <- executar_receita(
    receita        = receita,
    objetos        = rlang::set_names(list(dados), nome_dados),
    pacotes        = c("dplyr", "broom"),
    mostrar_codigo = mostrar_codigo
  )

  # Anotamos no resultado o que foi analisado; as outras funções vão precisar.
  # Os rótulos também ficam: gráficos e textos os usam sem o aluno repeti-los.
  resultado$nomes <- list(
    dados           = nome_dados,
    resposta        = coluna_resposta,
    preditor        = coluna_preditor,
    evento          = evento,
    rotulo_resposta = coluna_resposta,
    rotulo_evento   = ou_entao(rotulo_evento, as.character(evento)),
    rotulo_preditor = ou_entao(rotulo_preditor, coluna_preditor),
    probabilidades  = probabilidades,
    nome_pontos     = nome_pontos,
    confianca       = confianca,
    analise         = "logistica"
  )

  # Damos ao resultado uma etiqueta, para o console saber como exibi-lo.
  structure(resultado, class = "clara_logistica")
}

# Confere se as probabilidades pedidas são frações entre 0 e 1, sem repetir.
conferir_probabilidades <- function(probabilidades) {
  if (!is.numeric(probabilidades) || length(probabilidades) == 0 ||
      anyNA(probabilidades) || any(probabilidades <= 0) || any(probabilidades >= 1) ||
      anyDuplicated(probabilidades) > 0) {
    stop("probabilidades aceita números entre 0 e 1, sem repetir, como 0.5 ou c(0.5, 0.95).",
         call. = FALSE)
  }
}


# A receita de prever_ocorrencia() ---------------------------------------------
#
# Uma receita só; o que muda é o teste da forma da curva, que entra quando o
# preditor só tem valores positivos.

receita_logistica <- "
# 1. As observações da análise: só as linhas com resposta e preditor.
#    ocorreu vale 1 quando a resposta é <<EVENTO>> (o evento) e 0 na outra
#    categoria. linha_da_base guarda a posição de cada observação na tabela
#    original, para achá-la de novo se ela merecer conferência.
dados_analise <- <<DADOS>> |>
  mutate(linha_da_base = row_number()) |>
  filter(!is.na(<<RESPOSTA>>), !is.na(<<PREDITOR>>)) |>
  mutate(ocorreu = if_else(<<RESPOSTA>> == <<EVENTO>>, 1, 0))

# Quantas observações havia, quantas entraram, quantas ficaram de fora e
# quantas tiveram o evento.
amostra <- tibble(
  total       = nrow(<<DADOS>>),
  usadas      = nrow(dados_analise),
  excluidas   = total - usadas,
  eventos     = sum(dados_analise$ocorreu),
  nao_eventos = usadas - eventos
)

# 2. A curva: glm() com family = binomial ajusta a regressão logística. Ela
#    não modela a probabilidade direto, e sim o logito, log(p / (1 - p)),
#    que muda em linha reta com o preditor:
#    logito = intercepto + inclinação × preditor.
modelo <- glm(ocorreu ~ <<PREDITOR>>, family = binomial, data = dados_analise)

# A probabilidade que a curva prevê para cada observação.
dados_analise <- dados_analise |>
  mutate(prevista = fitted(modelo))

# 3. Os coeficientes, na escala do logito, com o intervalo de confiança (por
#    perfil de verossimilhança); z e p (teste de Wald) testam se cada um
#    difere de zero. A razão de chances, exp(inclinação), diz por quanto a
#    chance do evento se multiplica a cada unidade do preditor (1 = nada muda).
coeficientes <- modelo |>
  tidy(conf.int = TRUE, conf.level = <<CONFIANCA>>) |>
  transmute(
    termo         = case_when(term == \"(Intercept)\" ~ \"intercepto\",
                              .default              = term),
    estimativa    = estimate,
    ep            = std.error,
    ic_inf        = conf.low,
    ic_sup        = conf.high,
    z             = statistic,
    p             = p.value,
    razao_chances = if_else(termo == \"intercepto\", NA, exp(estimativa)),
    rc_ic_inf     = if_else(termo == \"intercepto\", NA, exp(ic_inf)),
    rc_ic_sup     = if_else(termo == \"intercepto\", NA, exp(ic_sup))
  )

# 4. O ajuste do modelo inteiro. O teste da razão de verossimilhança compara
#    o desvio do modelo sem o preditor (o nulo) com o do modelo com ele: a
#    queda segue uma qui-quadrado. Os pseudo-R² (McFadden e Nagelkerke) e a
#    área sob a curva ROC (AUC) dizem o quanto o preditor separa eventos de
#    não eventos. A AUC é a chance de um evento sorteado ter probabilidade
#    prevista maior que a de um não evento sorteado (0,5 é o acaso; 1, a
#    separação perfeita); ela sai dos postos das probabilidades previstas.
ajuste <- dados_analise |>
  mutate(posto = rank(prevista)) |>
  summarise(
    n               = n(),
    eventos         = sum(ocorreu),
    desvio_nulo     = modelo$null.deviance,
    desvio_residual = deviance(modelo),
    qui2            = desvio_nulo - desvio_residual,
    gl              = modelo$df.null - modelo$df.residual,
    p               = pchisq(qui2, df = gl, lower.tail = FALSE),
    r2_mcfadden     = 1 - desvio_residual / desvio_nulo,
    r2_nagelkerke   = (1 - exp(-qui2 / n)) / (1 - exp(-desvio_nulo / n)),
    auc             = (sum(posto * ocorreu) - eventos * (eventos + 1) / 2) /
                      (eventos * (n - eventos)),
    aic             = AIC(modelo)
  )

# 5. O valor do preditor em que a probabilidade do evento chega a cada
#    probabilidade pedida (com 0,5, o <<NOME_PONTOS>>50). Vem da reta do
#    logito: valor = (logito da probabilidade - intercepto) / inclinação.
#    O erro padrão vem do método delta, com as variâncias e a covariância
#    dos dois coeficientes (vcov).
intercepto <- coef(modelo)[[1]]
inclinacao <- coef(modelo)[[2]]
variancias <- vcov(modelo)
z_critico  <- qnorm(1 - <<ALFA>> / 2)

pontos <- tibble(probabilidade = <<PROBABILIDADES>>) |>
  mutate(
    nome            = paste0(\"<<NOME_PONTOS>>\", 100 * probabilidade),
    valor           = (qlogis(probabilidade) - intercepto) / inclinacao,
    ep              = sqrt(variancias[1, 1] + 2 * valor * variancias[1, 2] +
                           valor^2 * variancias[2, 2]) / abs(inclinacao),
    ic_inf          = valor - z_critico * ep,
    ic_sup          = valor + z_critico * ep,
    dentro_da_faixa = valor >= min(dados_analise$<<PREDITOR>>) &
                      valor <= max(dados_analise$<<PREDITOR>>)
  ) |>
  relocate(nome)

# 6. Pressupostos. A regressão logística não supõe resíduos normais nem
#    variância constante; a independência vem do delineamento. Conferimos:
#    - a calibração: em 10 classes de probabilidade prevista, os eventos
#      observados batem com os esperados (Hosmer-Lemeshow);
calibracao <- dados_analise |>
  mutate(classe = ntile(prevista, 10)) |>
  group_by(classe) |>
  summarise(n          = n(),
            observados = sum(ocorreu),
            esperados  = sum(prevista))

hosmer_lemeshow <- calibracao |>
  summarise(qui2 = sum((observados - esperados)^2 / (esperados * (1 - esperados / n))),
            gl   = n() - 2) |>
  mutate(p = pchisq(qui2, df = gl, lower.tail = FALSE))

pressupostos <- tibble(
  pressuposto = \"Probabilidades previstas que batem com as observadas\",
  teste       = \"Hosmer-Lemeshow\",
  estatistica = hosmer_lemeshow$qui2,
  p           = hosmer_lemeshow$p
)
<<FORMA>>

#    - eventos suficientes: pelo menos 10 na categoria mais rara (regra
#      prática de 10 eventos por preditor); com menos, as estimativas ficam
#      instáveis.
pressupostos <- pressupostos |>
  bind_rows(tibble(
    pressuposto = \"Eventos suficientes para o modelo\",
    teste       = \"Regra de 10 eventos por preditor\",
    estatistica = min(amostra$eventos, amostra$nao_eventos),
    p           = NA
  )) |>
  mutate(leitura = case_when(
    teste == \"Regra de 10 eventos por preditor\" & estatistica >= 10 ~ \"eventos suficientes\",
    teste == \"Regra de 10 eventos por preditor\"                     ~ \"poucos eventos: estimativas instáveis\",
    p >= <<ALFA>> ~ \"sem evidência contra o pressuposto\",
    p <  <<ALFA>> ~ \"pressuposto rejeitado\"
  ))

# 7. Influência: observações que puxam a curva ou ficam longe dela. São
#    sinais para conferir na planilha, nunca ordens para apagar linhas.
#    Limites usuais: resíduo padronizado acima de 3, alavancagem acima de
#    2p/n (p = 2 coeficientes) e distância de Cook acima de 4/n.
n_usadas <- nrow(dados_analise)

influencia <- dados_analise |>
  mutate(
    residuo_padronizado = rstandard(modelo),
    alavancagem         = hatvalues(modelo),
    cook                = cooks.distance(modelo),
    residuo_extremo     = abs(residuo_padronizado) > 3,
    alavancagem_alta    = alavancagem > 2 * 2 / n_usadas,
    cook_alto           = cook > 4 / n_usadas
  ) |>
  filter(residuo_extremo | alavancagem_alta | cook_alto) |>
  select(linha_da_base, <<PREDITOR>>, <<RESPOSTA>>, prevista, residuo_padronizado,
         alavancagem, cook, residuo_extremo, alavancagem_alta, cook_alto)

# 8. Tudo junto, numa lista com partes nomeadas.
list(
  coeficientes = coeficientes,
  ajuste       = ajuste,
  pontos       = pontos,
  pressupostos = pressupostos,
  calibracao   = calibracao,
  influencia   = influencia,
  amostra      = amostra,
  dados        = dados_analise,
  modelo       = modelo
)"

# O teste da forma da curva, que entra só com o preditor positivo.
variantes_logistica <- list(
  com_box_tidwell = "
#    - a forma da curva: o logito muda em linha reta com o preditor. O teste
#      de Box-Tidwell acrescenta o termo preditor × log(preditor); se ele
#      melhora o modelo, a curva verdadeira tem outra forma. A terceira
#      linha da tabela é a do termo acrescentado.
modelo_forma <- glm(ocorreu ~ <<PREDITOR>> + I(<<PREDITOR>> * log(<<PREDITOR>>)),
                    family = binomial, data = dados_analise)
forma <- tidy(modelo_forma) |>
  slice(3)

pressupostos <- pressupostos |>
  bind_rows(tibble(
    pressuposto = \"Logito em linha reta com o preditor\",
    teste       = \"Box-Tidwell\",
    estatistica = forma$statistic,
    p           = forma$p.value
  ))",
  sem_box_tidwell = "
#    - a forma da curva (logito em linha reta com o preditor) fica para o
#      gráfico das proporções: o teste de Box-Tidwell usa o logaritmo do
#      preditor, que aqui tem valores zero ou negativos."
)


# grafico_probabilidade() ------------------------------------------------------
#' Como mostrar a curva da probabilidade numa só figura?
#'
#' A figura principal da regressão logística. Por padrão: a linha é a probabilidade do evento que a curva prevê; a faixa sombreada, o seu intervalo de confiança; os círculos, a proporção observada do evento em classes de mesma largura do preditor (a área acompanha o número de observações da classe); os pontos pequenos em 0 e 1, as observações; o tracejado marca os pontos da curva que a análise estimou (como o L50). A explicação no topo cita só as partes que aparecem.
#'
#' Os círculos são a melhor conferência da curva: se eles se afastam dela numa faixa do preditor, a curva em S não descreve bem os dados ali.
#'
#' @param resultado o que prever_ocorrencia() devolveu
#' @param rotulo_evento completa o eixo y, "Probabilidade de ..."; sem ele, vai o de prever_ocorrencia()
#' @param rotulo_preditor texto do eixo x; sem ele, vai o de prever_ocorrencia()
#' @param titulo título da figura (padrão: sem título)
#' @param explicacao TRUE (padrão) escreve no topo o que cada elemento mostra; FALSE tira, para a explicação ir para a legenda do artigo
#' @param mostrar_faixa TRUE (padrão) desenha o intervalo de confiança da curva
#' @param mostrar_observacoes TRUE (padrão) desenha cada observação em 0 ou 1, com um pequeno espalhamento vertical
#' @param mostrar_proporcoes TRUE (padrão) desenha a proporção observada do evento em classes do preditor
#' @param classes quantas classes de mesma largura do preditor para as proporções (padrão 10)
#' @param mostrar_pontos TRUE (padrão) marca, com tracejado, os pontos da curva que a análise estimou (como o L50), quando estão dentro da faixa observada
#' @param casas casas decimais do valor escrito ao lado de cada ponto marcado (padrão 1)
#' @param tamanho_texto tamanho base do texto (padrão 12); as marcas e a explicação acompanham
#' @param fonte "sans" (padrão; Arial no Windows) ou "serif" (Times New Roman no Windows), para todos os textos
#' @param mostrar_codigo TRUE imprime o código R antes do gráfico
#'
#' @return Devolve um gráfico do ggplot2; ajustes extras entram com +.
#'
#' @examples
#' # Câmbio manual (am = 1) ou automático (am = 0) pelo peso dos carros (mtcars, do R).
#' resultado <- mtcars |>
#'   prever_ocorrencia(resposta        = am,
#'                     preditor        = wt,
#'                     evento          = 1,
#'                     rotulo_evento   = "câmbio manual",
#'                     rotulo_preditor = "Peso (1000 lb)")
#'
#' resultado |>
#'   grafico_probabilidade(classes = 5)
#'
#' @concept Prever ocorrência
#' @export
grafico_probabilidade <- function(resultado,
                                  rotulo_evento       = NULL,
                                  rotulo_preditor     = NULL,
                                  titulo              = NULL,
                                  explicacao          = TRUE,
                                  mostrar_faixa       = TRUE,
                                  mostrar_observacoes = TRUE,
                                  mostrar_proporcoes  = TRUE,
                                  classes             = 10,
                                  mostrar_pontos      = TRUE,
                                  casas               = 1,
                                  tamanho_texto       = 12,
                                  fonte               = c("sans", "serif"),
                                  mostrar_codigo      = FALSE) {

  # Guardamos o nome do resultado, como o aluno o chamou.
  nome_resultado <- nome_do_objeto(substitute(resultado), padrao = "resultado")

  # Este gráfico desenha o resultado de prever_ocorrencia().
  conferir_resultado(resultado, "clara_logistica",
                     "grafico_probabilidade() desenha o resultado de prever_ocorrencia().")

  # Conferimos as escolhas antes de desenhar. Nas opções listadas no padrão
  # (que o Tab do RStudio mostra), sem escolha vale a primeira.
  fonte <- escolher_opcao(fonte, c("sans", "serif"), "fonte")
  conferir_sim_ou_nao(explicacao,          "explicacao")
  conferir_sim_ou_nao(mostrar_faixa,       "mostrar_faixa")
  conferir_sim_ou_nao(mostrar_observacoes, "mostrar_observacoes")
  conferir_sim_ou_nao(mostrar_proporcoes,  "mostrar_proporcoes")
  conferir_sim_ou_nao(mostrar_pontos,      "mostrar_pontos")
  conferir_rotulo(rotulo_evento,   "rotulo_evento")
  conferir_rotulo(rotulo_preditor, "rotulo_preditor")
  if (!is.numeric(classes) || length(classes) != 1 || classes < 2) {
    stop("classes aceita um número inteiro de 2 para cima, como 8 ou 10.", call. = FALSE)
  }
  if (!is.numeric(casas) || length(casas) != 1 || casas < 0) {
    stop("casas aceita um número inteiro, como 1 ou 2.", call. = FALSE)
  }

  # Sem rótulo informado aqui, valem os que a análise guardou.
  rotulo_evento   <- ou_entao(rotulo_evento,   resultado$nomes$rotulo_evento)
  rotulo_preditor <- ou_entao(rotulo_preditor, resultado$nomes$rotulo_preditor)

  # Os pontos marcados são só os que caem dentro da faixa observada.
  marcar <- mostrar_pontos && any(resultado$pontos$dentro_da_faixa)

  # A explicação do topo cita só as partes que aparecem na figura.
  nivel  <- format(resultado$nomes$confianca * 100)
  partes <- c("linha: probabilidade prevista",
              if (mostrar_faixa) paste0("faixa: intervalo de confiança de ", nivel, "%"),
              if (mostrar_proporcoes) "círculos: proporção observada por classe",
              if (mostrar_observacoes) "pontos em 0 e 1: observações",
              if (marcar) paste0("tracejado: ",
                                 paste(resultado$pontos$nome[resultado$pontos$dentro_da_faixa],
                                       collapse = " e ")))
  texto_explicacao <- paste0(paste(partes, collapse = "; "), ".")
  texto_explicacao <- paste0(toupper(substr(texto_explicacao, 1, 1)),
                             substring(texto_explicacao, 2))

  # A explicação é longa: quebramos em linhas, para não sair cortada.
  texto_explicacao <- paste(strwrap(texto_explicacao, width = round(95 * 12 / tamanho_texto)),
                            collapse = "\\n")

  # O valor de cada ponto vai escrito ao lado do tracejado vertical, do lado
  # em que a curva não passa: à direita quando ela sobe, à esquerda quando desce.
  lado <- dplyr::case_when(resultado$coeficientes$estimativa[2] > 0 ~ -0.1,
                           .default = 1.1)

  # O preparo: só os objetos que as camadas pedidas vão usar.
  t <- trechos_grafico_probabilidade
  preparo <- c(
    t$pontos,
    if (mostrar_faixa) t$curva_com_faixa else t$curva_sem_faixa,
    if (mostrar_proporcoes) t$proporcoes,
    if (marcar) t$marcas
  )

  # Os textos da figura: título, explicação, eixos e a legenda dos círculos.
  linhas_labs <- c(
    if (!is.null(titulo)) "    title    = \"<<TITULO>>\",",
    if (explicacao) "    subtitle = \"<<EXPLICACAO>>\",",
    if (mostrar_proporcoes) "    size     = \"Observações\\nna classe\",",
    "    x        = \"<<ROTULO_PREDITOR>>\",",
    "    y        = \"Probabilidade de <<ROTULO_EVENTO>>\""
  )

  # As camadas pedidas, na ordem em que se empilham, ligadas por +.
  camadas <- c(
    t$base,
    if (mostrar_faixa) t$faixa,
    if (mostrar_observacoes) t$observacoes,
    if (marcar) t$tracejado,
    t$linha,
    if (mostrar_proporcoes) t$circulos,
    if (marcar) t$texto_pontos,
    if (mostrar_proporcoes) t$escala_tamanho,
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
    PREDITOR           = resultado$nomes$preditor,
    ROTULO_EVENTO      = rotulo_evento,
    ROTULO_PREDITOR    = rotulo_preditor,
    TITULO             = ou_entao(titulo, ""),
    EXPLICACAO         = texto_explicacao,
    CONFIANCA          = resultado$nomes$confianca,
    CLASSES            = classes,
    CASAS              = casas,
    TAMANHO            = tamanho_texto,
    FAMILIA_TEXTO      = dplyr::case_when(fonte == "serif" ~ ", family = \"serif\"",
                                          .default         = ""),
    FAMILIA_TEMA       = dplyr::case_when(fonte == "serif" ~ ", base_family = \"serif\"",
                                          .default         = ""),
    TAMANHO_MARCAS     = round(3.6 * tamanho_texto / 12, 1),
    LADO               = lado,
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

# Os trechos da receita de grafico_probabilidade(). A função escolhe os que
# a figura pedida usa e os junta, na ordem, numa receita só.
trechos_grafico_probabilidade <- list()

# Preparo: as observações.
trechos_grafico_probabilidade$pontos <- "
# As observações usadas na curva (ocorreu: 1 com o evento, 0 sem ele).
pontos <- <<RESULTADO>>$dados"

# Preparo: a curva numa grade de 200 valores do preditor, com a faixa.
trechos_grafico_probabilidade$curva_com_faixa <- "
# A curva e a sua faixa de confiança, numa grade de 200 valores do preditor,
# do menor ao maior observado. predict() dá o logito e o seu erro padrão;
# plogis() volta para a escala da probabilidade. A faixa é calculada no
# logito, por isso nunca sai de 0 a 1.
grade     <- tibble(<<PREDITOR>> = seq(min(pontos$<<PREDITOR>>), max(pontos$<<PREDITOR>>),
                                       length.out = 200))
previsao  <- predict(<<RESULTADO>>$modelo, newdata = grade, type = \"link\", se.fit = TRUE)
z_critico <- qnorm(1 - (1 - <<CONFIANCA>>) / 2)
curva     <- grade |>
  mutate(probabilidade = plogis(previsao$fit),
         inferior      = plogis(previsao$fit - z_critico * previsao$se.fit),
         superior      = plogis(previsao$fit + z_critico * previsao$se.fit))"

trechos_grafico_probabilidade$curva_sem_faixa <- "
# A curva, numa grade de 200 valores do preditor, do menor ao maior
# observado; type = \"response\" já devolve a probabilidade.
grade <- tibble(<<PREDITOR>> = seq(min(pontos$<<PREDITOR>>), max(pontos$<<PREDITOR>>),
                                   length.out = 200))
curva <- grade |>
  mutate(probabilidade = predict(<<RESULTADO>>$modelo, newdata = grade, type = \"response\"))"

# Preparo: a proporção observada em classes do preditor.
trechos_grafico_probabilidade$proporcoes <- "
# A proporção observada do evento em <<CLASSES>> classes de mesma largura do
# preditor, desenhada na média do preditor dentro de cada classe.
proporcoes <- pontos |>
  mutate(classe = cut_interval(<<PREDITOR>>, n = <<CLASSES>>)) |>
  group_by(classe) |>
  summarise(<<PREDITOR>> = mean(<<PREDITOR>>),
            proporcao    = mean(ocorreu),
            n            = n())"

# Preparo: os pontos da curva (como o L50), com o valor escrito.
trechos_grafico_probabilidade$marcas <- "
# Os pontos da curva que a análise estimou (como o L50), só os que caem
# dentro da faixa observada, com o valor escrito com vírgula decimal. O
# texto fica ao lado do tracejado vertical, na metade da altura dele.
com_virgula <- function(x, casas = 1) {
  formatC(x, format = \"f\", digits = casas, decimal.mark = \",\")
}
marcas <- <<RESULTADO>>$pontos |>
  filter(dentro_da_faixa) |>
  mutate(texto = paste0(nome, \" = \", com_virgula(valor, <<CASAS>>)))"

# Camadas da figura, uma por trecho.
trechos_grafico_probabilidade$base <- "ggplot(curva, aes(x = <<PREDITOR>>))"

trechos_grafico_probabilidade$faixa <- "  geom_ribbon(aes(ymin = inferior, ymax = superior), fill = \"#62B6B7\", alpha = 0.3)"

trechos_grafico_probabilidade$observacoes <- "  geom_point(
    data     = pontos,
    aes(y = ocorreu),
    position = position_jitter(width = 0, height = 0.02, seed = 1),
    size     = 1.5,
    alpha    = 0.35,
    colour   = \"#2E7D8F\"
  )"

trechos_grafico_probabilidade$tracejado <- "  geom_segment(
    data     = marcas,
    aes(x = valor, xend = valor, y = 0, yend = probabilidade),
    linetype = \"dashed\",
    colour   = \"#E76F51\"
  ) +
  geom_segment(
    data     = marcas,
    aes(x = min(pontos$<<PREDITOR>>), xend = valor, y = probabilidade, yend = probabilidade),
    linetype = \"dashed\",
    colour   = \"#E76F51\"
  )"

trechos_grafico_probabilidade$linha <- "  geom_line(aes(y = probabilidade), colour = \"#0F3B5F\", linewidth = 1)"

trechos_grafico_probabilidade$circulos <- "  geom_point(
    data   = proporcoes,
    aes(y = proporcao, size = n),
    shape  = 21,
    fill   = \"#E89B3C\",
    colour = \"#0F3B5F\",
    alpha  = 0.9
  )"

trechos_grafico_probabilidade$texto_pontos <- "  geom_text(
    data   = marcas,
    aes(x = valor, y = probabilidade / 2, label = texto),
    hjust  = <<LADO>>,
    size   = <<TAMANHO_MARCAS>>,
    colour = \"#E76F51\"<<FAMILIA_TEXTO>>
  )"

trechos_grafico_probabilidade$escala_tamanho <- "  scale_size_area(max_size = 6)"

trechos_grafico_probabilidade$escala_y <- "  scale_y_continuous(breaks = seq(0, 1, by = 0.25),
                     labels = function(y) paste0(100 * y, \"%\"))"

trechos_grafico_probabilidade$tema <- "  theme_classic(base_size = <<TAMANHO>><<FAMILIA_TEMA>>) +
  theme(
    plot.title          = element_text(colour = \"#0F3B5F\"),
    plot.subtitle       = element_text(size = <<TAMANHO_EXPLICACAO>>, colour = \"grey30\"),
    plot.title.position = \"plot\"
  )"


# As receitas da logística para qualquer análise ------------------------------
#
# medir_efeito(), escrever_resultados(), grafico_residuos(), exibir_teste()
# e exibir_resumo() moram em clara_qualquer_analise.R e escolhem a receita
# pela análise feita. Estas são as receitas da regressão logística. Não há
# receita de grafico_qq(): a resposta é 0 ou 1 e os resíduos não seguem a
# distribuição normal.

# Os marcadores próprios da logística, que as funções gerais acrescentam.
marcadores_logistica <- function(resultado) {
  if (!inherits(resultado, "clara_logistica")) return(list())
  list(
    ROTULO_EVENTO   = resultado$nomes$rotulo_evento,
    ROTULO_PREDITOR = resultado$nomes$rotulo_preditor
  )
}

# Razão de chances e AUC, com intervalo de confiança, e a leitura de cada uma.
receitas_efeito$logistica <- "
# Tamanho de efeito da regressão logística, com intervalo de confiança.
# Razão de chances: por quanto a chance do evento se multiplica a cada
# unidade do preditor (1 = nada muda). AUC: a chance de um evento sorteado
# ter probabilidade prevista maior que a de um não evento sorteado (0,5 é o
# acaso); o intervalo usa o erro padrão de Hanley e McNeil (1982).
inclinacao <- <<RESULTADO>>$coeficientes[2, ]
ajuste     <- <<RESULTADO>>$ajuste
auc        <- ajuste$auc
n1         <- ajuste$eventos
n0         <- ajuste$n - ajuste$eventos
q1         <- auc / (2 - auc)
q2         <- 2 * auc^2 / (1 + auc)
ep_auc     <- sqrt((auc * (1 - auc) + (n1 - 1) * (q1 - auc^2) + (n0 - 1) * (q2 - auc^2)) /
                   (n1 * n0))
z_critico  <- qnorm(1 - (1 - <<CONFIANCA>>) / 2)

# A AUC se lê pelos critérios de Hosmer e Lemeshow: abaixo de 0,7, fraca;
# de 0,7 a 0,8, aceitável; de 0,8 a 0,9, excelente; acima de 0,9, excepcional.
tibble(
  medida  = c(\"Razão de chances (por unidade do preditor)\", \"Área sob a curva ROC (AUC)\"),
  valor   = c(inclinacao$razao_chances, auc),
  ic_inf  = c(inclinacao$rc_ic_inf, max(0, auc - z_critico * ep_auc)),
  ic_sup  = c(inclinacao$rc_ic_sup, min(1, auc + z_critico * ep_auc)),
  leitura = c(
    case_when(inclinacao$rc_ic_inf > 1 ~ \"a chance aumenta\",
              inclinacao$rc_ic_sup < 1 ~ \"a chance diminui\",
              .default                 = \"sem evidência de mudança na chance\"),
    case_when(auc < 0.7 ~ \"discriminação fraca\",
              auc < 0.8 ~ \"discriminação aceitável\",
              auc < 0.9 ~ \"discriminação excelente\",
              .default  = \"discriminação excepcional\")
  )
)"

# Amostra, teste, razão de chances, pontos da curva, efeito, pressupostos,
# influência, alerta, síntese, notas das tabelas e legenda da figura.
receitas_textos$logistica <- "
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
ajuste       <- <<RESULTADO>>$ajuste
inclinacao   <- <<RESULTADO>>$coeficientes[2, ]
pontos       <- <<RESULTADO>>$pontos
pressupostos <- <<RESULTADO>>$pressupostos
influencia   <- <<RESULTADO>>$influencia

# 3. A amostra: quantas observações entraram, quantas ficaram de fora e
#    quantas tiveram o evento.
excluidas <- case_when(
  amostra$excluidas == 0 ~ \"nenhuma foi excluída\",
  amostra$excluidas == 1 ~ \"1 foi excluída por não ter resposta ou preditor\",
  .default = paste(amostra$excluidas,
                   \"foram excluídas por não terem resposta ou preditor\")
)
composicao <- paste0(amostra$eventos, \" com o evento (<<ROTULO_EVENTO>>) e \",
                     amostra$nao_eventos, \" sem ele\")
texto_amostra <- case_when(
  amostra$excluidas == 0 ~
    paste0(\"O conjunto final de dados reuniu \", amostra$usadas,
           \" observações com <<ROTULO_PREDITOR>>, \", composicao, \".\"),
  .default =
    paste0(\"De \", amostra$total, \" observações, \", excluidas, \"; o conjunto final \",
           \"reuniu \", amostra$usadas, \", \", composicao, \".\")
)

# 4. O teste do modelo (razão de verossimilhança), com o sentido da curva.
sentido <- if_else(inclinacao$estimativa > 0, \"aumentou\", \"diminuiu\")
evidencia <- case_when(
  ajuste$p <  alfa ~ \"houve evidência de relação\",
  ajuste$p >= alfa ~ \"não houve evidência de relação\"
)
estatistica_rv <- paste0(\"teste da razão de verossimilhança: χ²(\", ajuste$gl, \") = \",
                         com_virgula(ajuste$qui2), \"; \", texto_p(ajuste$p))
texto_teste <- case_when(
  ajuste$p < alfa ~
    paste0(\"Pela regressão logística, a probabilidade de <<ROTULO_EVENTO>> \", sentido,
           \" com <<ROTULO_PREDITOR>> (\", estatistica_rv, \").\"),
  .default =
    paste0(\"Pela regressão logística, não houve evidência de que a probabilidade de \",
           \"<<ROTULO_EVENTO>> mude com <<ROTULO_PREDITOR>> (\", estatistica_rv, \").\")
)

# 5. A razão de chances: por quanto a chance se multiplica a cada unidade.
rc        <- inclinacao$razao_chances
intervalo <- paste0(\"razão de chances = \", com_virgula(rc, 3), \"; IC <<NIVEL>>%: \",
                    com_virgula(inclinacao$rc_ic_inf, 3), \" a \",
                    com_virgula(inclinacao$rc_ic_sup, 3))
mudanca <- case_when(
  rc >= 2 ~ paste0(\"foi multiplicada por \", com_virgula(rc)),
  rc >  1 ~ paste0(\"aumentou \", com_virgula(100 * (rc - 1), 1), \"%\"),
  .default = paste0(\"diminuiu \", com_virgula(100 * (1 - rc), 1), \"%\")
)
texto_chances <- paste0(\"A cada unidade de <<ROTULO_PREDITOR>>, a chance de <<ROTULO_EVENTO>> \",
                        mudanca, \" (\", intervalo, \").\")

# 6. Os pontos da curva (como o L50), com o intervalo e o aviso de
#    extrapolação quando o ponto cai fora da faixa observada.
frases_pontos <- pontos |>
  mutate(frase = paste0(
    \"A probabilidade de <<ROTULO_EVENTO>> chegou a \", com_virgula(100 * probabilidade, 0),
    \"% com <<ROTULO_PREDITOR>> de \", com_virgula(valor, <<CASAS>>), \" (\", nome,
    \"; IC <<NIVEL>>%: \", com_virgula(ic_inf, <<CASAS>>), \" a \", com_virgula(ic_sup, <<CASAS>>), \")\",
    if_else(dentro_da_faixa, \".\",
            \", fora da faixa observada de <<ROTULO_PREDITOR>>: é uma extrapolação.\")
  ))
texto_pontos <- paste(frases_pontos$frase, collapse = \" \")
texto_pontos <- case_when(
  ajuste$p >= alfa ~ paste(texto_pontos, \"Sem evidência de relação, esses valores não devem ser interpretados.\"),
  .default = texto_pontos
)

# 7. Efeito: a discriminação (AUC), lida pelos critérios de Hosmer e
#    Lemeshow, e os pseudo-R².
classe <- case_when(
  ajuste$auc < 0.7 ~ \"fraca\",
  ajuste$auc < 0.8 ~ \"aceitável\",
  ajuste$auc < 0.9 ~ \"excelente\",
  .default         = \"excepcional\"
)
texto_efeito <- str_glue(
  \"A curva separou as observações com e sem o evento com área sob a curva ROC de \",
  \"{com_virgula(ajuste$auc, 3)}, uma discriminação {classe} pelos critérios de \",
  \"Hosmer e Lemeshow (R² de Nagelkerke = {com_virgula(ajuste$r2_nagelkerke, 3)}; \",
  \"R² de McFadden = {com_virgula(ajuste$r2_mcfadden, 3)}).\"
)

# 8. Pressupostos: o que cada conferência mostrou, sem transformar p alto
#    em prova.
frases <- pressupostos |>
  mutate(frase = case_when(
    is.na(p) ~ paste0(pressuposto, \", pela \", teste, \": \", estatistica,
                      \" observações na categoria mais rara, \", leitura, \".\"),
    p >= alfa ~ paste0(pressuposto, \", pelo \", teste, \" (estatística = \",
                       com_virgula(estatistica, 3), \"; \", texto_p(p),
                       \"): sem evidência contra o pressuposto.\"),
    .default = paste0(pressuposto, \", pelo \", teste, \" (estatística = \",
                      com_virgula(estatistica, 3), \"; \", texto_p(p),
                      \"): o teste rejeitou o pressuposto.\")
  ))
texto_pressupostos <- paste(
  paste(frases$frase, collapse = \" \"),
  \"Esses testes não comprovam os pressupostos; as proporções observadas no gráfico da curva, os resíduos agrupados e o delineamento completam a avaliação.\"
)

# 9. Influência: quantas observações merecem conferência, e em que linhas.
#    Com mais de 10, as linhas ficam na tabela resultado$influencia.
linhas <- paste(influencia$linha_da_base, collapse = \", \")
texto_influencia <- case_when(
  nrow(influencia) == 0 ~
    \"Nenhuma observação ultrapassou os limites usuais de resíduo, alavancagem ou distância de Cook.\",
  nrow(influencia) > 10 ~
    paste0(nrow(influencia), \" observações ultrapassaram algum dos limites usuais de resíduo, \",
           \"alavancagem ou distância de Cook (a lista está em resultado$influencia); elas \",
           \"merecem conferência na planilha antes de qualquer decisão, sem exclusão automática.\"),
  nrow(influencia) == 1 ~
    paste0(\"Uma observação (linha \", linhas, \" da base) ultrapassou um dos limites usuais de \",
           \"resíduo, alavancagem ou distância de Cook; ela merece conferência na planilha \",
           \"antes de qualquer decisão, sem exclusão automática.\"),
  .default =
    paste0(nrow(influencia), \" observações (linhas \", linhas, \" da base) ultrapassaram algum \",
           \"dos limites usuais de resíduo, alavancagem ou distância de Cook; elas merecem \",
           \"conferência na planilha antes de qualquer decisão, sem exclusão automática.\")
)

# 10. Alerta: o que pede cuidado antes de concluir. O Hosmer-Lemeshow, com
#     muitas observações, acusa desvios pequenos.
raros        <- min(amostra$eventos, amostra$nao_eventos)
p_calibracao <- pressupostos$p[pressupostos$teste == \"Hosmer-Lemeshow\"]
p_forma      <- pressupostos$p[pressupostos$teste == \"Box-Tidwell\"]
texto_alerta <- case_when(
  raros < 10 ~
    paste0(\"Só \", raros, \" observações ficaram na categoria mais rara da resposta. Com \",
           \"menos de 10, as estimativas e os intervalos ficam instáveis; uma amostra maior \",
           \"daria mais segurança à conclusão.\"),
  any(p_forma < alfa) ~
    paste0(\"O logito não seguiu linha reta com <<ROTULO_PREDITOR>> (Box-Tidwell): a curva em S \",
           \"pode não descrever bem os dados. Confira as proporções no gráfico da curva e \",
           \"considere o logaritmo do preditor.\"),
  any(p_calibracao < alfa) & amostra$usadas >= 500 ~
    paste0(\"O Hosmer-Lemeshow rejeitou a calibração, mas com muitas observações ele acusa \",
           \"desvios pequenos. Confira no gráfico da curva se as proporções observadas se \",
           \"afastam dela de modo importante.\"),
  any(p_calibracao < alfa) ~
    paste0(\"As probabilidades previstas se afastaram das observadas em alguma faixa \",
           \"(Hosmer-Lemeshow). Confira no gráfico da curva onde as proporções saem dela \",
           \"antes de concluir.\"),
  .default =
    paste0(\"As conferências formais não detectaram os desvios examinados, mas o gráfico \",
           \"da curva continua necessário, porque é nas proporções observadas que aparece \",
           \"uma curva que não acompanha os dados, assim como o delineamento.\")
)

# 11. Síntese: o resultado principal numa frase só.
texto_sintese <- str_glue(
  \"Na amostra de {amostra$usadas} observações ({amostra$eventos} com o evento), \",
  \"{evidencia} entre <<ROTULO_PREDITOR>> e a probabilidade de <<ROTULO_EVENTO>> \",
  \"(razão de chances = {com_virgula(rc, 3)}; {texto_p(ajuste$p)}; \",
  \"AUC = {com_virgula(ajuste$auc, 3)}). A interpretação deve considerar os \",
  \"pressupostos, a faixa observada de <<ROTULO_PREDITOR>> e o delineamento.\"
)

# 12. As notas das tabelas (coeficientes e pontos da curva) e a legenda da
#     figura principal.
texto_nota_tabela <- str_glue(
  \"B: coeficiente na escala do logito; EP: erro padrão. O *z* e o *p* de cada linha \",
  \"(teste de Wald) testam se o coeficiente difere de zero (α = {com_virgula(alfa)}). \",
  \"RC: razão de chances, exp(B), com o intervalo de confiança de <<NIVEL>>% por perfil \",
  \"de verossimilhança.\"
)
texto_nota_pontos <- paste0(
  paste(pontos$nome, collapse = \", \"), \": valor de <<ROTULO_PREDITOR>> em que a \",
  \"probabilidade de <<ROTULO_EVENTO>> chega à porcentagem indicada. EP pelo método delta; \",
  \"IC: intervalo de confiança de <<NIVEL>>%.\"
)
texto_legenda_figura <- str_glue(
  \"Probabilidade de <<ROTULO_EVENTO>> em função de <<ROTULO_PREDITOR>>. A linha é a curva \",
  \"logística ajustada, e a faixa sombreada, o seu intervalo de confiança de <<NIVEL>>%; os \",
  \"círculos mostram a proporção observada em classes de <<ROTULO_PREDITOR>> (área \",
  \"proporcional ao número de observações), e os pontos em 0 e 1, as observações.\"
)

# 13. Todas as frases, numa lista com partes nomeadas.
list(
  amostra        = texto_amostra,
  teste          = texto_teste,
  chances        = texto_chances,
  pontos         = texto_pontos,
  efeito         = texto_efeito,
  pressupostos   = texto_pressupostos,
  influencia     = texto_influencia,
  alerta         = texto_alerta,
  poder          = \"\",
  sintese        = texto_sintese,
  nota_tabela    = texto_nota_tabela,
  nota_pontos    = texto_nota_pontos,
  legenda_figura = texto_legenda_figura
) |>
  lapply(as.character)"

# Resíduos agrupados: o gráfico de resíduos que serve à logística.
trechos_diagnostico$preparo_logistica <- "
# Resíduos agrupados. Na regressão logística, cada resíduo é 0 ou 1 menos a
# probabilidade prevista, e a nuvem deles forma duas faixas que pouco dizem.
# Por isso juntamos as observações nas mesmas 10 classes de probabilidade
# prevista do Hosmer-Lemeshow e olhamos o resíduo médio de cada classe; as
# linhas cinza marcam ±2 erros padrão.
diagnostico <- <<RESULTADO>>$dados |>
  mutate(residuo = ocorreu - prevista,
         classe  = ntile(prevista, 10)) |>
  group_by(classe) |>
  summarise(ajustado = mean(prevista),
            residuo  = mean(residuo),
            n        = n()) |>
  mutate(limite = 2 * sqrt(ajustado * (1 - ajustado) / n))"

trechos_diagnostico$residuos_logistica <- "
# O resíduo médio de cada classe contra a probabilidade prevista.
ggplot(diagnostico, aes(x = ajustado, y = residuo)) +
  geom_hline(yintercept = 0, linetype = \"dashed\", colour = \"grey40\") +
  geom_line(aes(y = limite),  colour = \"grey60\") +
  geom_line(aes(y = -limite), colour = \"grey60\") +
  geom_point(size = 2.5, colour = \"#2E7D8F\") +
  labs(
    title = paste(\"Resíduos médios perto do zero e entre as linhas cinza:\",
                  \"as probabilidades previstas acompanham as observadas.\",
                  sep = \"\\n\"),
    x     = \"Probabilidade prevista (média da classe)\",
    y     = \"Resíduo médio (observado - previsto)\"
  ) +
  theme_classic(base_size = 12) +
  theme(plot.title = element_text(size = 10, colour = \"grey30\"),
        plot.title.position = \"plot\")"

# A receita de grafico_residuos() da logística.
receitas_residuos$logistica <- paste(trimws(c(trechos_diagnostico$preparo_logistica,
                                              trechos_diagnostico$residuos_logistica)), collapse = "\n\n")

# As receitas de exibir_teste() e exibir_resumo(). O trecho dos números
# (<<NUMEROS>>) e o do tema (<<TEMA>>) vêm de clara_formatar.R.
receitas_tabela_teste$logistica <- "<<NUMEROS>>

# 2. A tabela dos coeficientes: B (na escala do logito), o erro padrão, o
#    teste de Wald (z e p) e a razão de chances, exp(B), com o intervalo de
#    confiança. O intercepto não tem razão de chances. B e EP vão com 4
#    casas: por unidade do preditor (um milímetro, por exemplo), eles
#    costumam ser pequenos.
tabela <- <<RESULTADO>>$coeficientes |>
  transmute(Termo               = c(\"Intercepto\", \"<<ROTULO_PREDITOR>>\"),
            B                   = com_virgula(estimativa, 4),
            EP                  = com_virgula(ep, 4),
            z                   = com_virgula(z),
            p                   = texto_p(p),
            RC                  = com_virgula(razao_chances, 3),
            `RC, <<ROTULO_IC>>` = if_else(is.na(razao_chances), \"\",
                                          paste(com_virgula(rc_ic_inf, 3), \"a\",
                                                com_virgula(rc_ic_sup, 3))))

# 3. A tabela no tema escolhido.
tabela |>
  <<TEMA>> <<NOTA>>"

receitas_tabela_resumo$logistica <- "<<NUMEROS>>

# 2. Os pontos da curva: o valor de <<ROTULO_PREDITOR>> em que a probabilidade
#    do evento chega a cada porcentagem pedida (como o L50), com o erro
#    padrão (método delta) e o intervalo de confiança.
tabela <- <<RESULTADO>>$pontos |>
  transmute(Ponto                 = nome,
            Probabilidade         = paste0(com_virgula(100 * probabilidade, 0), \"%\"),
            `<<ROTULO_PREDITOR>>` = com_virgula(valor, <<CASAS>>),
            EP                    = com_virgula(ep, <<CASAS>>),
            `<<ROTULO_IC>>`       = paste(com_virgula(ic_inf, <<CASAS>>), \"a\",
                                          com_virgula(ic_sup, <<CASAS>>)))

# 3. A tabela no tema escolhido.
tabela |>
  <<TEMA>> <<NOTA>>"


# Exibição no console ----------------------------------------------------------
#
# Ao digitar o nome do resultado no console, o R chama esta função.
# Ela mostra a análise como um pequeno relatório, na ordem do estudo.

#' @export
print.clara_logistica <- function(x, ...) {

  # Título e tamanho da amostra.
  cat("\nRegressão logística: probabilidade de", x$nomes$rotulo_evento, "em função de",
      x$nomes$rotulo_preditor, "\n")
  cat(x$amostra$usadas, " observações (", x$amostra$eventos, " com o evento, ",
      x$amostra$nao_eventos, " sem ele)", sep = "")

  # Avisamos quando linhas ficaram de fora por falta de resposta ou preditor.
  if (x$amostra$excluidas > 0) {
    cat("; ", x$amostra$excluidas, " de ", x$amostra$total,
        " excluídas por falta de resposta ou preditor", sep = "")
  }
  cat("\n")

  # Os coeficientes, e a razão de chances numa frase.
  cat("\n# Coeficientes (escala do logito)\n")
  print(x$coeficientes)
  inclinacao <- x$coeficientes[2, ]
  cat("Razão de chances = ", formatar_numero(inclinacao$razao_chances, 3), " (",
      rotulo_ic(x$nomes$confianca), ": ", formatar_numero(inclinacao$rc_ic_inf, 3), " a ",
      formatar_numero(inclinacao$rc_ic_sup, 3), ") a cada unidade do preditor\n", sep = "")

  # O ajuste do modelo inteiro.
  cat("\n# Ajuste\n")
  cat("Razão de verossimilhança: qui-quadrado = ", formatar_numero(x$ajuste$qui2), "; GL = ",
      x$ajuste$gl, "; ", formatar_p(x$ajuste$p, no_texto = TRUE), ": ",
      concluir_logistica(x$ajuste$p, x$nomes$confianca), "\n", sep = "")
  cat("AUC = ", formatar_numero(x$ajuste$auc, 3), "; R² de Nagelkerke = ",
      formatar_numero(x$ajuste$r2_nagelkerke, 3), "; R² de McFadden = ",
      formatar_numero(x$ajuste$r2_mcfadden, 3), "\n", sep = "")

  # Os pontos da curva, como o L50.
  cat("\n# Pontos da curva\n")
  print(x$pontos)
  if (!all(x$pontos$dentro_da_faixa)) {
    cat("Pontos fora da faixa observada do preditor são extrapolação.\n")
  }

  # Os pressupostos, com a leitura de cada conferência.
  cat("\n# Pressupostos\n")
  print(x$pressupostos)
  cat("A independência vem do delineamento.\n")

  # As observações que merecem conferência.
  cat("\n# Influência\n")
  if (nrow(x$influencia) == 0) {
    cat("Nenhuma observação passou dos limites de resíduo, alavancagem ou Cook.\n")
  } else {
    cat(nrow(x$influencia), " observações passaram de algum limite (resultado$influencia). ",
        "Sinais para conferir na planilha, não para apagar linhas.\n", sep = "")
  }

  # Um lembrete das partes que podem ser abertas com $.
  cat("\nPartes do resultado: $coeficientes $ajuste $pontos $pressupostos $calibracao",
      "$influencia $amostra $dados $modelo\n")

  invisible(x)
}

# A conclusão da logística, escrita conforme o p da razão de verossimilhança.
concluir_logistica <- function(p, confianca) {
  dplyr::case_when(
    p <  1 - confianca ~ "há evidência de relação.",
    p >= 1 - confianca ~ "não há evidência de relação."
  )
}
