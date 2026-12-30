# =============================================================================
#  ClaRa: para qualquer análise
# =============================================================================
#
#  medir_efeito(), escrever_resultados(), grafico_residuos() e grafico_qq()
#  agem sobre o resultado de qualquer análise da ClaRa. Aqui ficam só as
#  funções e as listas de receitas, vazias; o arquivo de cada pergunta
#  (clara_medias.R...) acrescenta as suas: receitas_efeito$anova <- "...".
#  salvar_tabelas() e salvar_figuras() guardam cópias em CSV e PNG, e
#  registrar_ambiente() fecha qualquer roteiro, gravando as versões usadas.
# =============================================================================


# Para qualquer análise --------------------------------------------------------
#
# Estas funções agem sobre o resultado de qualquer análise da ClaRa. Cada
# uma olha qual análise o resultado guarda e usa a receita daquela análise.
# Uma análise nova não cria funções aqui: só acrescenta receitas às listas.

# medir_efeito() ---------------------------------------------------------------
#' O efeito encontrado é grande ou pequeno?
#'
#' O p-valor diz se há evidência de diferença; o tamanho de efeito diz quanto ela pesa. A medida depende da análise feita:
#'
#' - **ANOVA**: η² é a fração da variação da resposta que acompanha os grupos; ω² corrige o exagero do η² em amostras pequenas.
#' - **ANOVA com subamostras**: η² e ω² das médias por unidade e a correlação intraclasse, a parte da variação dentro dos grupos que está entre as unidades.
#' - **parcelas subdivididas**: η² parcial, cada efeito sobre o erro do seu teste, e η² generalizado, sobre os dois erros juntos, que permite comparar os efeitos entre si.
#' - **PERMANOVA**: R², a parte da variação das distâncias que está entre os grupos, e ω², descontado o acaso.
#' - **teste t**: d de Cohen é a diferença das médias medida em desvios padrão; g de Hedges corrige o exagero do d em amostras pequenas. O sinal segue a ordem da comparação.
#' - **medianas**: ε² dos postos (Kruskal-Wallis) ou a correlação bisserial dos postos (Mann-Whitney).
#' - **variâncias**: a razão dos desvios padrão, a das variâncias e a dos CV. Não há faixas de "pequeno" e "grande" para elas: a leitura diz a diferença em porcentagem.
#' - **regressão**: r de Pearson (o sinal é o da inclinação) e R², a fração da variação da resposta que a reta explica.
#' - **regressão múltipla**: R² do modelo e R² parcial de cada preditor, a parte do que os outros deixaram sem explicar que ele explica.
#' - **superfície de resposta**: R² da superfície e R² parcial dos termos de segunda ordem, da interação e de cada preditor inteiro, com os seus três termos.
#' - **doses** ([modelar_doses()]): η² e ω² parciais das doses e η² parcial de cada componente (linear, quadrático, cúbico).
#' - **tendência no tempo** ([modelar_tendencia()]): a mudança por ano, a do período todo e a do período em desvios padrão da variação entre os meses.
#' - **retas por grupo**: R² do modelo e η² parcial das inclinações, o quanto deixar cada grupo com a sua inclinação melhora o ajuste.
#' - **correlação**: r de Pearson e r², ou ρ de Spearman.
#' - **contagens** (`modelar_contagem()`): a razão de taxas, quantas vezes a contagem média muda de uma categoria para a outra, ou a cada unidade do preditor, e o D², a fração do desvio que o modelo explica.
#'
#' Nas curvas de [modelar_curva()], esta função não se aplica: os próprios parâmetros, com o intervalo de confiança, dizem o tamanho do que se mediu.
#'
#' A leitura segue a convenção de Cohen, uma referência estatística, não biológica.
#'
#' @param resultado o que comparar_medias(), comparar_medianas() ou relacionar_variaveis() devolveu
#' @param mostrar_codigo TRUE imprime o código R antes do resultado
#'
#' @return Devolve uma tabela: medida, valor, intervalo de confiança e leitura.
#'
#' @examples
#' # Peso seco de plantas sob três tratamentos (PlantGrowth, do R).
#' resultado <- PlantGrowth |>
#'   comparar_medias(resposta        = weight,
#'                   grupos          = group,
#'                   rotulo_resposta = "Peso seco (g)",
#'                   rotulo_grupos   = "Tratamento")
#'
#' resultado |>
#'   medir_efeito()
#'
#' @concept Para qualquer análise
#' @export
medir_efeito <- function(resultado,
                         mostrar_codigo = FALSE) {

  # Guardamos o nome do resultado, como o aluno o chamou.
  nome_resultado <- nome_do_objeto(substitute(resultado), padrao = "resultado")

  # Trocamos os marcadores da receita da análise feita pelos nomes dela.
  receita <- preencher_receita(escolher_receita(receitas_efeito, resultado, "medir_efeito"), list(
    RESULTADO         = nome_resultado,
    RESPOSTA          = resultado$nomes$resposta,
    GRUPOS            = resultado$nomes$grupos,
    PREDITOR          = resultado$nomes$preditor,
    CONFIANCA         = resultado$nomes$confianca,
    VARIANCIAS_IGUAIS = resultado$nomes$variancias_iguais,
    # O controle local do experimento (blocos, linhas e colunas), se houver.
    OS_CONTROLES      = textos_do_resultado(resultado)$os_controles
  ) |> c(marcadores_da_analise(resultado)))

  # Rodamos a receita, mostrando o código antes, se o aluno pediu.
  executar_receita(
    receita        = receita,
    objetos        = rlang::set_names(list(resultado), nome_resultado),
    pacotes        = c("dplyr", "effectsize"),
    mostrar_codigo = mostrar_codigo
  )
}

# As receitas de medir_efeito(), uma para cada análise. Cada arquivo de
# pergunta acrescenta as suas.
receitas_efeito <- list()


# escrever_resultados() --------------------------------------------------------
#' Como contar o resultado em frases, para o relatório?
#'
#' Escreve as frases de um relatório a partir do resultado: a amostra, o teste, o tamanho de efeito, as comparações entre pares (ANOVA), os pressupostos, um alerta sobre o que pede cuidado e, quando muda a leitura, o poder do teste. Os números e as conclusões vêm do resultado: se os dados mudam, as frases mudam junto.
#'
#' É uma função só para todas as análises. Ela olha qual análise o resultado guarda (ANOVA, teste t, medianas ou regressão) e escolhe a receita daquela análise. Por isso, com mostrar_codigo = TRUE, aparece só o código da análise que você fez, nunca o das outras. Quando a ClaRa ganhar uma análise nova, a função continua a mesma: só a lista de receitas cresce.
#'
#' @param resultado o que comparar_medias(), comparar_medianas() ou relacionar_variaveis() devolveu
#' @param rotulo_resposta como chamar a resposta no texto (ex.: "Peso (g)"); sem ele, vai o da análise
#' @param rotulo_grupos como chamar os grupos no texto (ex.: "Tipo de Ração"); sem ele, vai o da análise
#' @param rotulo_preditor como chamar o preditor no texto (regressão; ex.: "Comprimento (cm)"); sem ele, vai o da análise
#' @param casas casas decimais da média ± DP no destaque (ANOVA) ou dos coeficientes (regressão); use a precisão da medição. Uma inclinação pequena ganha as casas que mostram dois algarismos dela
#' @param destacar o grupo em destaque na ANOVA: "maior" (a maior média), "menor" (a menor: conversão alimentar, mortalidade) ou o nome do grupo de referência (ex.: "Controle"), comparado com os demais
#' @param haste a haste da figura de grafico_medias(), para a legenda: "ic" (padrão), "ep" ou "dp"
#' @param tabela_anova a referência da tabela da ANOVA no Quarto (ex.: "@tbl-anova"), citada logo depois do F; sem ela (NULL, o padrão), a frase sai sem citação
#' @param mostrar_codigo TRUE imprime o código R antes das frases
#'
#' @return Devolve uma lista de frases. Cada parte se abre com $:
#'   `textos$amostra`, `textos$teste`, `textos$efeito`,
#'   `textos$pressupostos`, `textos$alerta`, `textos$poder` (vazio quando não
#'   se aplica), `textos$sintese` e, na ANOVA, `textos$comparacoes`,
#'   `textos$destaque` (o grupo em destaque e de quais grupos ele diferiu),
#'   `textos$nota_tabela` (a nota da tabela de médias) e
#'   `textos$legenda_figura` (a legenda de [grafico_medias()]). Na
#'   regressão, no lugar das comparações e do destaque, vêm
#'   `textos$equacao` (a reta com os rótulos) e `textos$influencia` (as
#'   observações que merecem conferência); a nota é a da tabela dos
#'   coeficientes e a legenda, a de [grafico_reta()]. Com uma reta por grupo,
#'   vêm também `textos$comparacoes`, `textos$proximo_passo` e
#'   `textos$nota_teste`, a nota da tabela de [exibir_teste()]. Em
#'   [descrever_variaveis()], que não testa nada, vêm `textos$amostra`,
#'   `textos$descricao`, `textos$alerta`, `textos$sintese`, a nota da tabela
#'   e a legenda da figura. Em [modelar_curva()], vêm também `textos$equacao`,
#'   `textos$ajuste` e `textos$extremos`. Em [modelar_resposta()],
#'   `textos$coeficientes`, `textos$sem_evidencia`, `textos$colinearidade`,
#'   `textos$caminhos` (sem os outros e com eles), `textos$selecao`,
#'   `textos$limites` e `textos$nota_resumo`. Em [modelar_superficie()],
#'   `textos$curva`, `textos$interacao`, `textos$preditores`, `textos$ponto` (o
#'   máximo ou o mínimo, ou por que não se relata), `textos$extremos` e
#'   `textos$falta_de_ajuste`. Em [modelar_doses()], `textos$termos` (o
#'   linear, o quadrático e o cúbico), `textos$grau`, `textos$falta_de_ajuste`,
#'   `textos$equacao`, `textos$ponto` (a dose de máxima ou de mínima, ou por que
#'   não se relata) e `textos$tukey`. Em [modelar_tendencia()], `textos$periodo`,
#'   `textos$mes`, `textos$autocorrelacao`, `textos$pontos` e `textos$caminhos` (o
#'   que daria ignorar a autocorrelação; é para conferir, e não para o artigo).
#'   Nas contagens (`modelar_contagem()`), vêm
#'   `textos$razao` (a razão de taxas), `textos$familia` (por que essa
#'   família), `textos$caminhos` (a conclusão nas duas famílias),
#'   `textos$esforco`, `textos$influencia`, a nota da tabela do resumo
#'   (`textos$nota_resumo`) e a legenda da figura. Na PCA de
#'   [explorar_semelhancas()], vêm `textos$amostra`, `textos$variancia`,
#'   `textos$cargas`, `textos$retencao`, `textos$caminhos` (com e sem
#'   padronizar), `textos$alerta`, `textos$limites` e `textos$sintese`. Nos
#'   agrupamentos, `textos$quantos` (a silhueta e a nuvem sem grupos),
#'   `textos$grupos`, `textos$perfil`, `textos$conhecido`, `textos$arvore` e
#'   `textos$caminhos` (as outras ligações). No k-means, em lugar de
#'   `textos$arvore`, vêm `textos$comecos` (os centros sorteados) e
#'   `textos$forma` (o que o método supõe dos grupos). Na PCoA e no NMDS,
#'   `textos$ajuste` (a variação dos eixos ou o stress). Na PERMANOVA,
#'   `textos$dispersao`, `textos$conclusao` (as duas respostas juntas) e
#'   `textos$pseudorreplicacao`, que não é para o artigo.
#'
#'   No Quarto, a frase entra no meio do parágrafo com
#'   `` `r textos$teste` ``.
#'
#' @examples
#' # Peso seco de plantas sob três tratamentos (PlantGrowth, do R).
#' resultado <- PlantGrowth |>
#'   comparar_medias(resposta        = weight,
#'                   grupos          = group,
#'                   rotulo_resposta = "Peso seco (g)",
#'                   rotulo_grupos   = "Tratamento")
#'
#' textos <- resultado |>
#'   escrever_resultados()
#' textos
#' textos$teste
#'
#' @concept Para qualquer análise
#' @export
escrever_resultados <- function(resultado,
                                rotulo_resposta = NULL,
                                rotulo_grupos   = NULL,
                                rotulo_preditor = NULL,
                                casas           = 2,
                                destacar        = "maior",
                                haste           = "ic",
                                tabela_anova    = NULL,
                                mostrar_codigo  = FALSE) {

  # Guardamos o nome do resultado, como o aluno o chamou.
  nome_resultado <- nome_do_objeto(substitute(resultado), padrao = "resultado")

  # Sem rótulo informado aqui, valem os que a análise guardou.
  rotulo_resposta <- ou_entao(rotulo_resposta, resultado$nomes$rotulo_resposta)
  rotulo_grupos   <- ou_entao(rotulo_grupos,   resultado$nomes$rotulo_grupos)
  rotulo_preditor <- ou_entao(rotulo_preditor, resultado$nomes$rotulo_preditor)

  # destacar: "maior", "menor" ou um dos grupos. No fatorial, só "maior" ou
  # "menor": a combinação de maior ou de menor média.
  grupos_validos <- if (inherits(resultado, "clara_fatores") || is.null(resultado$nomes$grupos))
    character() else as.character(resultado$resumo[[resultado$nomes$grupos]])
  if (!is.element(destacar, c("maior", "menor", grupos_validos))) {
    stop(dplyr::case_when(
      inherits(resultado, "clara_fatores") ~
        "No fatorial, destacar deve ser \"maior\" ou \"menor\".",
      length(grupos_validos) == 0 ~
        "destacar deve ser \"maior\" ou \"menor\".",
      .default = paste0("destacar deve ser \"maior\", \"menor\" ou o nome de um grupo: ",
                        paste(grupos_validos, collapse = ", "), ".")
    ), call. = FALSE)
  }

  # haste: a mesma da figura.
  if (!is.element(haste, c("ic", "ep", "dp"))) {
    stop('haste deve ser "ic", "ep" ou "dp", a mesma de grafico_medias().', call. = FALSE)
  }

  # Trocamos os marcadores da receita da análise feita pelos nomes dela.
  receita <- preencher_receita(escolher_receita(receitas_textos, resultado, "escrever_resultados"), list(
    RESULTADO         = nome_resultado,
    RESPOSTA          = resultado$nomes$resposta,
    GRUPOS            = resultado$nomes$grupos,
    ROTULO_RESPOSTA   = rotulo_resposta,
    ROTULO_GRUPOS     = rotulo_grupos,
    PREDITOR          = resultado$nomes$preditor,
    ROTULO_PREDITOR   = rotulo_preditor,
    ALFA              = 1 - resultado$nomes$confianca,
    NIVEL             = resultado$nomes$confianca * 100,
    CASAS             = casas,
    CASAS_INCLINACAO  = casas_da_inclinacao(resultado, casas),
    CASAS_TAXA        = casas_da_taxa(resultado, casas),
    DESTACAR          = destacar,
    HASTE             = haste,
    TABELA_ANOVA      = if (is.null(tabela_anova)) "" else tabela_anova,
    VARIANCIAS_IGUAIS = resultado$nomes$variancias_iguais,
    NOME_T            = dplyr::case_when(isTRUE(resultado$nomes$variancias_iguais) ~ "de Student",
                                         .default = "de Welch"),
    # Resultados de versões antigas, sem a alternativa guardada, são bilaterais.
    ALTERNATIVA       = alternativa_do(resultado),
    ALTERNATIVE       = alternativas_r[[alternativa_do(resultado)]],
    # O ajuste do p nas comparações de Dunn (medianas, três ou mais grupos).
    NOME_AJUSTE       = if (inherits(resultado, "clara_medianas")) nome_do_ajuste(resultado),
    # O controle local do experimento (blocos, linhas e colunas), se houver.
    OS_CONTROLES      = textos_do_resultado(resultado)$os_controles,
    FALTANTE          = textos_do_resultado(resultado)$faltante
  ) |> c(marcadores_da_analise(resultado)))

  # Rodamos a receita, mostrando o código antes, se o aluno pediu.
  textos <- executar_receita(
    receita        = receita,
    objetos        = rlang::set_names(list(resultado), nome_resultado),
    pacotes        = c("dplyr", "stringr", "effectsize", "pwr"),
    mostrar_codigo = mostrar_codigo
  )

  # Damos às frases uma etiqueta, para o console saber como exibi-las.
  structure(textos, class = "clara_textos")
}

# As receitas de escrever_resultados(), uma para cada análise. Cada arquivo
# de pergunta acrescenta as suas.
receitas_textos <- list()


# grafico_residuos() -----------------------------------------------------------
#' As variâncias dos grupos são parecidas?
#'
#' Resíduos contra os valores ajustados (as médias dos grupos): cada grupo forma uma faixa vertical. Faixas de alturas parecidas indicam variâncias parecidas; uma faixa muito mais alta que as outras pede cautela. O gráfico completa o teste de Levene: o teste dá um p, o gráfico mostra qual grupo se afasta e quanto.
#'
#' Na regressão, os ajustados são os valores da reta e os resíduos formam uma nuvem só, com uma curva que a acompanha: pontos espalhados em torno do zero indicam que a reta serve; uma curva em U pede outro modelo, e um funil (a nuvem abrindo) indica variância que muda ao longo da reta, o que o Breusch-Pagan testa. Nas curvas de [modelar_curva()], a leitura é a mesma; na potência, os resíduos são os da reta dos logaritmos.
#'
#' Na PCoA e no NMDS de [explorar_semelhancas()], confere o mapa: um ponto por par de observações, com a distância medida e a que ficou no mapa (o diagrama de Shepard).
#'
#' Nas contagens, os resíduos são os quantílicos: se a família descreve bem os dados, eles se espalham como uma normal padrão, quase todos entre -3 e 3.
#'
#' @param resultado o que comparar_medias(), relacionar_variaveis() ou modelar_curva() devolveu
#' @param rotulo_grupos nome dos grupos na legenda; sem ele, vai o da análise
#' @param mostrar_codigo TRUE imprime o código R antes do gráfico
#'
#' @return Devolve um gráfico do ggplot2; ajustes extras entram com +.
#'
#' @examples
#' # Peso seco de plantas sob três tratamentos (PlantGrowth, do R).
#' resultado <- PlantGrowth |>
#'   comparar_medias(resposta        = weight,
#'                   grupos          = group,
#'                   rotulo_resposta = "Peso seco (g)",
#'                   rotulo_grupos   = "Tratamento")
#'
#' resultado |>
#'   grafico_residuos()
#'
#' @concept Para qualquer análise
#' @export
grafico_residuos <- function(resultado,
                             rotulo_grupos  = NULL,
                             mostrar_codigo = FALSE) {

  # Guardamos o nome do resultado, como o aluno o chamou.
  nome_resultado <- nome_do_objeto(substitute(resultado), padrao = "resultado")

  # Sem rótulo informado aqui, vale o que a análise guardou.
  rotulo_grupos <- ou_entao(rotulo_grupos, resultado$nomes$rotulo_grupos)

  # Trocamos os marcadores da receita da análise feita.
  receita <- preencher_receita(escolher_receita(receitas_residuos, resultado, "grafico_residuos"), list(
    RESULTADO     = nome_resultado,
    RESPOSTA      = resultado$nomes$resposta,
    GRUPOS        = resultado$nomes$grupos,
    ROTULO_GRUPOS = rotulo_grupos
  ) |> c(marcadores_da_analise(resultado)))

  # Rodamos a receita, mostrando o código antes, se o aluno pediu.
  executar_receita(
    receita        = receita,
    objetos        = rlang::set_names(list(resultado), nome_resultado),
    pacotes        = c("dplyr", "ggplot2"),
    mostrar_codigo = mostrar_codigo
  )
}


# grafico_qq() -----------------------------------------------------------------
#' Os resíduos são compatíveis com a distribuição normal?
#'
#' Gráfico Q-Q: os resíduos contra os quantis da distribuição normal. Pontos perto da reta indicam resíduos compatíveis com a normal; caudas que se afastam indicam assimetria ou valores extremos. Na ANOVA e na regressão, usa os resíduos padronizados do modelo; no teste t, há um painel por grupo, como o Shapiro-Wilk em cada grupo; na correlação de Pearson, um painel por variável. O gráfico completa o Shapiro-Wilk: o teste dá um p, o gráfico mostra onde está o desvio e de que tamanho ele é.
#'
#' Nas contagens, os resíduos são os quantílicos, que seguem a normal quando a família (Poisson ou binomial negativa) descreve bem os dados.
#'
#' @param resultado o que comparar_medias() ou relacionar_variaveis() devolveu
#' @param mostrar_codigo TRUE imprime o código R antes do gráfico
#'
#' @return Devolve um gráfico do ggplot2; ajustes extras entram com +.
#'
#' @examples
#' # Peso seco de plantas sob três tratamentos (PlantGrowth, do R).
#' resultado <- PlantGrowth |>
#'   comparar_medias(resposta        = weight,
#'                   grupos          = group,
#'                   rotulo_resposta = "Peso seco (g)",
#'                   rotulo_grupos   = "Tratamento")
#'
#' resultado |>
#'   grafico_qq()
#'
#' @concept Para qualquer análise
#' @export
grafico_qq <- function(resultado,
                       mostrar_codigo = FALSE) {

  # Guardamos o nome do resultado, como o aluno o chamou.
  nome_resultado <- nome_do_objeto(substitute(resultado), padrao = "resultado")

  # Trocamos os marcadores da receita da análise feita.
  receita <- preencher_receita(escolher_receita(receitas_qq, resultado, "grafico_qq"), list(
    RESULTADO = nome_resultado,
    RESPOSTA  = resultado$nomes$resposta,
    GRUPOS    = resultado$nomes$grupos
  ) |> c(marcadores_da_analise(resultado)))

  # Rodamos a receita, mostrando o código antes, se o aluno pediu.
  executar_receita(
    receita        = receita,
    objetos        = rlang::set_names(list(resultado), nome_resultado),
    pacotes        = c("dplyr", "ggplot2"),
    mostrar_codigo = mostrar_codigo
  )
}

# Os trechos das receitas de grafico_residuos() e grafico_qq(): o preparo
# dos resíduos depende da análise e mora no arquivo de cada pergunta; o
# desenho dos resíduos contra os ajustados serve a todas e mora aqui.
trechos_diagnostico <- list()

# Resíduos contra ajustados: o mesmo gráfico para as duas análises.
trechos_diagnostico$residuos <- "
# Resíduos contra os ajustados: uma faixa vertical por grupo.
ggplot(diagnostico, aes(x = ajustado, y = residuo, colour = <<GRUPOS>>)) +
  geom_hline(yintercept = 0, linetype = \"dashed\", colour = \"grey40\") +
  geom_point(size = 2.2, alpha = 0.7) +
  scale_colour_manual(values = cores) +
  labs(
    title  = \"Faixas de alturas parecidas indicam variâncias parecidas entre os grupos.\",
    x      = \"Valores ajustados (médias dos grupos)\",
    y      = \"Resíduos\",
    colour = \"<<ROTULO_GRUPOS>>\"
  ) +
  theme_classic(base_size = 12) +
  theme(plot.title = element_text(size = 10, colour = \"grey30\"),
        plot.title.position = \"plot\")"

# As receitas de grafico_residuos() e grafico_qq(), uma por análise. Cada
# arquivo de pergunta acrescenta as suas, montadas com os trechos.
receitas_residuos <- list()
receitas_qq       <- list()


# exibir_teste() ---------------------------------------------------------------
#' Como mostrar a tabela do teste no relatório?
#'
#' Monta a tabela do teste feito, com nomes em português e números com
#' vírgula, pronta para o relatório Word (tema Ocean) ou para o Viewer
#' (tema cinza). A tabela depende da análise:
#'
#' - **ANOVA**: fonte de variação, GL, SQ, QM, F e p;
#' - **ANOVA de Welch**: fonte, GL (o dos resíduos com a correção de
#'   Welch, com decimais), F e p;
#' - **ANOVA com subamostras**: a ANOVA das médias por unidade;
#' - **parcelas subdivididas**: a ANOVA com os dois erros, cada um embaixo do
#'   que ele testa;
#' - **teste t**: a diferença entre as médias, o intervalo de confiança, t,
#'   GL e p;
#' - **Kruskal-Wallis**: H, GL e p;
#' - **Mann-Whitney**: o deslocamento (Hodges-Lehmann), o intervalo de
#'   confiança, W e p;
#' - **variâncias**: a razão dos desvios padrão, com o intervalo, F, GL e p; ou
#'   o desvio padrão, a referência, o qui-quadrado (ou z, no Bonett) e p;
#' - **regressão**: os coeficientes (intercepto e inclinação), com o erro
#'   padrão, o intervalo de confiança, t e p;
#' - **regressão múltipla**: os coeficientes, um por preditor ou categoria, com o
#'   intervalo de confiança, o coeficiente padronizado (β), t e p;
#' - **retas por grupo**: o F, os GL e o p das inclinações e, se elas não
#'   diferem, das alturas;
#' - **correlação**: n, o coeficiente (r ou ρ), o intervalo de confiança e p
#'   (com t e GL no Pearson);
#' - **contagens**: os coeficientes na escala do logaritmo, com o erro padrão,
#'   z, p e a razão de taxas com o intervalo;
#' - **curvas**: os parâmetros, com o erro padrão e o intervalo de confiança
#'   e, na potência com `referencia`, o t e o p de b.
#'
#' Como [escrever_resultados()], é uma função só para todas as análises:
#' ela olha qual análise o resultado guarda e usa a receita dela.
#'
#' @param resultado o que comparar_medias(), comparar_medianas() ou
#'   relacionar_variaveis() devolveu
#' @param rotulo_grupos como chamar os grupos na linha do fator (ANOVA);
#'   sem ele, vai o da análise
#' @param rotulo_preditor como chamar o preditor na linha da inclinação
#'   (regressão); sem ele, vai o da análise
#' @param casas casas decimais dos coeficientes (regressão; padrão 2); use a
#'   precisão da medição. Uma inclinação pequena ganha as casas que mostram
#'   dois algarismos dela
#' @param nota o texto da nota de rodapé, como `textos$nota_tabela` na
#'   regressão; sem ela (NULL, o padrão), a tabela sai sem nota
#' @param tema "ocean" (padrão, relatório Word) ou "cinza" (Viewer)
#' @param mostrar_codigo TRUE imprime o código R antes da tabela
#'
#' @return Uma tabela do flextable; ajustes extras entram com o pipe.
#'
#' @examples
#' # Peso seco de plantas sob três tratamentos (PlantGrowth, do R).
#' resultado <- PlantGrowth |>
#'   comparar_medias(resposta        = weight,
#'                   grupos          = group,
#'                   rotulo_resposta = "Peso seco (g)",
#'                   rotulo_grupos   = "Tratamento")
#'
#' resultado |>
#'   exibir_teste()
#'
#' resultado |>
#'   exibir_teste(tema = "cinza")
#'
#' # Na regressão, a nota da tabela dos coeficientes vem de escrever_resultados().
#' reta   <- mtcars |>
#'   relacionar_variaveis(resposta = mpg, preditor = wt)
#' textos <- reta |>
#'   escrever_resultados()
#' reta |>
#'   exibir_teste(nota = textos$nota_tabela)
#'
#' @concept Para qualquer análise
#' @export
exibir_teste <- function(resultado,
                         rotulo_grupos   = NULL,
                         rotulo_preditor = NULL,
                         casas           = 2,
                         nota            = NULL,
                         tema            = c("ocean", "cinza"),
                         mostrar_codigo  = FALSE) {

  # Guardamos o nome do resultado, como o aluno o chamou.
  nome_resultado <- nome_do_objeto(substitute(resultado), padrao = "resultado")

  # A nota entra na receita como o aluno a escreveu (textos$nota_tabela).
  # A expressão é guardada antes de o R calcular o valor da nota.
  expressao_nota <- rlang::enquo(nota)
  codigo_nota    <- if (is.null(nota)) NULL else rlang::quo_text(expressao_nota)

  # Conferimos as escolhas antes de montar a tabela.
  tema <- escolher_opcao(tema, c("ocean", "cinza"), "tema")
  conferir_rotulo(rotulo_grupos, "rotulo_grupos")
  conferir_rotulo(rotulo_preditor, "rotulo_preditor")
  conferir_sim_ou_nao(mostrar_codigo, "mostrar_codigo")
  if (!is.numeric(casas) || length(casas) != 1 || casas < 0) {
    stop("casas aceita um número inteiro, como 1 ou 2.", call. = FALSE)
  }
  if (!is.null(nota) && (!is.character(nota) || length(nota) != 1)) {
    stop("nota aceita um texto só, como textos$nota_tabela.", call. = FALSE)
  }

  # Trocamos os marcadores da receita da análise feita pelos nomes dela.
  receita <- preencher_receita(escolher_receita(receitas_tabela_teste, resultado, "exibir_teste"), list(
    COLUNA_P_GG    = coluna_p_corrigido(resultado),
    NUMEROS        = trecho_numeros_tabela,
    TEMA           = temas_tabela[[tema]],
    NOTA           = trecho_nota(codigo_nota, tema),
    RESULTADO      = nome_resultado,
    ROTULO_GRUPOS  = ou_entao(rotulo_grupos, resultado$nomes$rotulo_grupos),
    ROTULO_PREDITOR = ou_entao(rotulo_preditor, resultado$nomes$rotulo_preditor),
    CASAS          = casas,
    CASAS_INCLINACAO = casas_da_inclinacao(resultado, casas),
    # A diferença entre proporções e a correlação têm sempre o intervalo dos
    # dois lados.
    ROTULO_IC      = rotulo_ic(resultado$nomes$confianca,
                               if (is.null(resultado$diferenca) && !inherits(resultado, "clara_correlacao"))
                                 alternativa_do(resultado) else "bilateral"),
    CASAS_GL       = dplyr::case_when(isTRUE(resultado$nomes$variancias_iguais) ~ 0,
                                      .default = 2),
    # As linhas do controle local (blocos, linhas e colunas), se houver.
    FONTES_CONTROLE = textos_do_resultado(resultado)$fontes
  ) |> c(marcadores_da_analise(resultado)))

  # Rodamos a receita a partir de onde o aluno chamou a função: a nota
  # (textos$nota_tabela) mora lá.
  executar_receita(
    receita           = receita,
    objetos           = rlang::set_names(list(resultado), nome_resultado),
    pacotes           = c("dplyr", "flextable"),
    mostrar_codigo    = mostrar_codigo,
    ambiente_do_aluno = parent.frame()
  )
}


# exibir_resumo() --------------------------------------------------------------
#' Como mostrar o resumo de cada grupo numa tabela?
#'
#' Monta a tabela do resumo por grupo, uma linha por grupo, com a letra das
#' comparações sobrescrita, como nas revistas (`86,2 ± 3,1ᶜ`). Grupos com
#' a mesma letra não diferem entre si. A tabela depende da pergunta:
#'
#' - **médias** (ANOVA, ANOVA de Welch, teste t): n, média ± desvio padrão
#'   e o intervalo de confiança da média;
#' - **medianas** (Kruskal-Wallis, Mann-Whitney): n, mediana e a metade
#'   central dos dados (do 1º ao 3º quartil); no Friedman, também o posto
#'   médio, que leva a letra;
#' - **variâncias**: n, média, desvio padrão com o intervalo dele e coeficiente
#'   de variação (CV);
#' - **regressão**: o ajuste do modelo numa linha (n, R², R² ajustado, erro
#'   padrão dos resíduos e o teste F);
#' - **regressão múltipla**: uma linha por preditor, com o teste F, o R² parcial
#'   e o VIF;
#' - **retas por grupo**: uma linha por grupo, com n, o intercepto, a
#'   inclinação com o intervalo e a letra, e o R²;
#' - **correlação**: uma linha por variável, com média ± desvio padrão
#'   (Pearson) ou mediana e quartis (Spearman);
#' - **contagens**: uma linha por categoria, com n, o total contado, o esforço,
#'   os zeros e a contagem média ou taxa estimada, com o intervalo e a letra;
#'   com preditor numérico, a estimativa no mínimo, na mediana e no máximo;
#' - **PCA**: uma linha por variável, com a correlação dela com cada componente
#'   lida (até seis); embaixo, o autovalor e a variação explicada;
#' - **PCoA e NMDS**: uma linha por variável, com a correlação dela com cada eixo,
#'   das mais bem representadas no mapa (até vinte);
#' - **PERMANOVA**: uma linha por grupo, com o n, o espalhamento e a letra dos pares;
#' - **agrupamentos**: uma linha por variável, das que mais separam os grupos para
#'   as que menos (até vinte), com a média em cada grupo formado;
#' - **descrição**: uma linha por variável e grupo, com a medida escolhida em
#'   [descrever_variaveis()]; nas frequências, uma linha por categoria, com a
#'   contagem e a porcentagem.
#'
#' A nota de rodapé que [escrever_resultados()] escreve (`textos$nota_tabela`)
#' entra com `nota`.
#'
#' @param resultado o que comparar_medias(), comparar_medianas() ou
#'   relacionar_variaveis() devolveu
#' @param casas casas decimais das médias, desvios e quartis, ou do erro
#'   padrão dos resíduos na regressão (padrão 2); use a precisão da medição. As
#'   porcentagens das frequências têm sempre uma casa
#' @param nota o texto da nota de rodapé, como `textos$nota_tabela`; sem ela
#'   (NULL, o padrão), a tabela sai sem nota
#' @param rotulo_grupos o nome da coluna dos grupos; sem ele, vai o da análise
#' @param tema "ocean" (padrão, relatório Word) ou "cinza" (Viewer)
#' @param mostrar_codigo TRUE imprime o código R antes da tabela
#'
#' @return Uma tabela do flextable; ajustes extras entram com o pipe.
#'
#' @examples
#' # Peso seco de plantas sob três tratamentos (PlantGrowth, do R).
#' resultado <- PlantGrowth |>
#'   comparar_medias(resposta        = weight,
#'                   grupos          = group,
#'                   rotulo_resposta = "Peso seco (g)",
#'                   rotulo_grupos   = "Tratamento")
#'
#' textos <- resultado |>
#'   escrever_resultados()
#'
#' resultado |>
#'   exibir_resumo(casas = 2,
#'                 nota  = textos$nota_tabela)
#'
#' @concept Para qualquer análise
#' @export
exibir_resumo <- function(resultado,
                          casas          = 2,
                          nota           = NULL,
                          rotulo_grupos  = NULL,
                          tema           = c("ocean", "cinza"),
                          mostrar_codigo = FALSE) {

  # Guardamos o nome do resultado, como o aluno o chamou.
  nome_resultado <- nome_do_objeto(substitute(resultado), padrao = "resultado")

  # A nota entra na receita como o aluno a escreveu (textos$nota_tabela).
  # A expressão é guardada antes de o R calcular o valor da nota.
  expressao_nota <- rlang::enquo(nota)
  codigo_nota    <- if (is.null(nota)) NULL else rlang::quo_text(expressao_nota)

  # Conferimos as escolhas antes de montar a tabela.
  tema <- escolher_opcao(tema, c("ocean", "cinza"), "tema")
  conferir_rotulo(rotulo_grupos, "rotulo_grupos")
  conferir_sim_ou_nao(mostrar_codigo, "mostrar_codigo")
  if (!is.numeric(casas) || length(casas) != 1 || casas < 0) {
    stop("casas aceita um número inteiro, como 1 ou 2.", call. = FALSE)
  }
  if (!is.null(nota) && (!is.character(nota) || length(nota) != 1)) {
    stop("nota aceita um texto só, como textos$nota_tabela.", call. = FALSE)
  }

  # Trocamos os marcadores da receita da análise feita pelos nomes dela.
  receita <- preencher_receita(escolher_receita(receitas_tabela_resumo, resultado, "exibir_resumo"), list(
    NUMEROS       = trecho_numeros_tabela,
    TEMA          = temas_tabela[[tema]],
    NOTA          = trecho_nota(codigo_nota, tema),
    RESULTADO     = nome_resultado,
    GRUPOS        = resultado$nomes$grupos,
    ROTULO_GRUPOS = ou_entao(rotulo_grupos, resultado$nomes$rotulo_grupos),
    ROTULO_IC     = rotulo_ic(resultado$nomes$confianca),
    CASAS         = casas,
    CASAS_INCLINACAO = casas_da_inclinacao(resultado, casas),
    CASAS_TAXA    = casas_da_taxa(resultado, casas)
  ) |> c(marcadores_da_analise(resultado)))

  # Rodamos a receita a partir de onde o aluno chamou a função: a nota
  # (textos$nota_tabela) mora lá.
  executar_receita(
    receita           = receita,
    objetos           = rlang::set_names(list(resultado), nome_resultado),
    pacotes           = c("dplyr",
                          if (inherits(resultado, c("clara_fatores", "clara_proporcoes")) ||
                                is.element(resultado$nomes$analise, c("descricao_frequencias", "pca", "hierarquico", "kmeans",
                                                                      "pcoa", "nmds"))) "tidyr",
                          "flextable"),
    mostrar_codigo    = mostrar_codigo,
    ambiente_do_aluno = parent.frame()
  )
}

# As receitas de exibir_teste() e exibir_resumo(), uma por análise. Cada
# arquivo de pergunta acrescenta as suas.
receitas_tabela_teste  <- list()
receitas_tabela_resumo <- list()

# O nome da coluna do intervalo de confiança: "IC 95%".
rotulo_ic <- function(confianca, alternativa = "bilateral") {
  paste0("IC ", format(confianca * 100), "%",
         if (!identical(alternativa, "bilateral")) " unilateral")
}

# A hipótese alternativa guardada no resultado; "bilateral" quando não há
# (as medianas e os resultados de versões antigas da ClaRa).
alternativa_do <- function(resultado) {
  ou_entao(resultado$nomes$alternativa, "bilateral")
}


# salvar_tabelas() -------------------------------------------------------------
#' Como levar as tabelas da análise para o Excel?
#'
#' Grava cada tabela num arquivo CSV, na pasta indicada. O nome escrito antes do = vira o nome do arquivo: anova = resultado$anova grava anova.csv. O CSV sai com ponto e vírgula entre as colunas e vírgula decimal, o formato que o Excel em português abre direto. A pasta é criada se ainda não existir, e um arquivo com o mesmo nome é substituído.
#'
#' @param ... as tabelas, cada uma com o nome do seu arquivo
#' @param pasta onde gravar; criada se ainda não existir
#' @param mostrar_codigo TRUE imprime o código R antes de gravar
#'
#' @return Devolve os caminhos dos arquivos, sem imprimi-los.
#'
#' @examples
#' # Peso seco de plantas sob três tratamentos (PlantGrowth, do R).
#' resultado <- PlantGrowth |>
#'   comparar_medias(resposta        = weight,
#'                   grupos          = group,
#'                   rotulo_resposta = "Peso seco (g)",
#'                   rotulo_grupos   = "Tratamento")
#'
#' # Num exemplo, gravamos numa pasta temporária; no roteiro, use here().
#' pasta <- file.path(tempdir(), "tabelas")
#' salvar_tabelas(resumo_grupos = resultado$resumo,
#'                anova         = resultado$anova,
#'                pasta         = pasta)
#'
#' @concept Para qualquer análise
#' @export
salvar_tabelas <- function(...,
                           pasta          = "saida/tabelas",
                           mostrar_codigo = FALSE) {

  # Conferimos as escolhas antes de gravar qualquer arquivo.
  conferir_pasta(pasta)
  conferir_sim_ou_nao(mostrar_codigo, "mostrar_codigo")
  itens <- itens_para_salvar(rlang::enquos(...), "uma tabela",
                             "anova = resultado$anova", is.data.frame)

  # A receita: a pasta, e uma linha write.csv2() por tabela, com o código que
  # o aluno escreveu (resultado$anova) e o nome que ele deu ao arquivo.
  receita <- paste(c(
    "# 1. A pasta das tabelas, criada se ainda não existir.",
    paste("pasta <-", encodeString(pasta, quote = "\"")),
    "dir.create(pasta, recursive = TRUE, showWarnings = FALSE)",
    "",
    "# 2. Uma tabela por arquivo CSV, com ponto e vírgula e vírgula decimal.",
    sprintf("write.csv2(%s, file.path(pasta, \"%s.csv\"),\n           row.names = FALSE, fileEncoding = \"UTF-8\")",
            itens$codigos, itens$nomes)
  ), collapse = "\n")

  # Rodamos a receita a partir de onde o aluno chamou a função: é lá que
  # moram os objetos dele.
  executar_receita(
    receita           = receita,
    objetos           = list(),
    pacotes           = character(),
    mostrar_codigo    = mostrar_codigo,
    ambiente_do_aluno = parent.frame()
  )

  # Avisamos o que foi gravado e onde.
  arquivos <- paste0(itens$nomes, ".csv")
  message("Tabelas salvas em ", pasta, ": ", toString(arquivos), ".")
  invisible(file.path(pasta, arquivos))
}


# salvar_figuras() -------------------------------------------------------------
#' Como guardar os gráficos em arquivos de imagem?
#'
#' Grava cada gráfico num arquivo PNG, na pasta indicada, com fundo branco e resolução de impressão. O nome escrito antes do = vira o nome do arquivo: barras = grafico_barras grava barras.png. A pasta é criada se ainda não existir, e um arquivo com o mesmo nome é substituído.
#'
#' @param ... os gráficos, cada um com o nome do seu arquivo
#' @param pasta onde gravar; criada se ainda não existir
#' @param largura largura da imagem, em centímetros
#' @param altura altura da imagem, em centímetros
#' @param resolucao pontos por polegada (300 serve para impressão)
#' @param mostrar_codigo TRUE imprime o código R antes de gravar
#'
#' @return Devolve os caminhos dos arquivos, sem imprimi-los.
#'
#' @examples
#' # Peso seco de plantas sob três tratamentos (PlantGrowth, do R).
#' resultado <- PlantGrowth |>
#'   comparar_medias(resposta        = weight,
#'                   grupos          = group,
#'                   rotulo_resposta = "Peso seco (g)",
#'                   rotulo_grupos   = "Tratamento")
#'
#' figura_medias <- resultado |>
#'   grafico_medias()
#'
#' pasta <- file.path(tempdir(), "figuras")
#' salvar_figuras(medias  = figura_medias,
#'                pasta   = pasta,
#'                largura = 18,
#'                altura  = 12)
#'
#' @concept Para qualquer análise
#' @export
salvar_figuras <- function(...,
                           pasta          = "saida/figuras",
                           largura        = 18,
                           altura         = 12,
                           resolucao      = 300,
                           mostrar_codigo = FALSE) {

  # Conferimos as escolhas antes de gravar qualquer arquivo.
  conferir_pasta(pasta)
  conferir_sim_ou_nao(mostrar_codigo, "mostrar_codigo")
  for (medida in c("largura", "altura", "resolucao")) {
    valor <- get(medida)
    if (!is.numeric(valor) || length(valor) != 1 || is.na(valor) || valor <= 0) {
      stop(medida, " aceita um número maior que zero.", call. = FALSE)
    }
  }
  itens <- itens_para_salvar(rlang::enquos(...), "um gráfico",
                             "barras = grafico_barras",
                             function(x) ggplot2::is_ggplot(x) || inherits(x, "clara_figura_3d"))

  # A receita: a pasta, e uma linha ggsave() por gráfico, com o objeto que o
  # aluno escreveu e o nome que ele deu ao arquivo.
  receita <- paste(c(
    "# 1. A pasta das figuras, criada se ainda não existir.",
    paste("pasta <-", encodeString(pasta, quote = "\"")),
    "dir.create(pasta, recursive = TRUE, showWarnings = FALSE)",
    "",
    "# 2. Um gráfico por arquivo PNG, com fundo branco; medidas em centímetros.",
    sprintf("ggsave(file.path(pasta, \"%s.png\"), plot = %s,\n       width = %s, height = %s, units = \"cm\", dpi = %s, bg = \"white\")",
            itens$nomes, itens$codigos, format(largura), format(altura), format(resolucao))
  ), collapse = "\n")

  # Rodamos a receita a partir de onde o aluno chamou a função.
  executar_receita(
    receita           = receita,
    objetos           = list(),
    pacotes           = "ggplot2",
    mostrar_codigo    = mostrar_codigo,
    ambiente_do_aluno = parent.frame()
  )

  # Avisamos o que foi gravado e onde.
  arquivos <- paste0(itens$nomes, ".png")
  message("Figuras salvas em ", pasta, ": ", toString(arquivos), ".")
  invisible(file.path(pasta, arquivos))
}


# registrar_ambiente() ---------------------------------------------------------
#' Com que versões do R e dos pacotes esta análise rodou?
#'
#' Grava num arquivo de texto a versão da ClaRa, a do R, o sistema e a versão de cada pacote carregado. Se, daqui a um ano ou em outro computador, um número não bater, este arquivo mostra o que mudou. Chame no fim do roteiro, depois de tudo rodar: assim todos os pacotes usados aparecem.
#'
#' @param arquivo onde gravar; a pasta é criada se ainda não existir
#' @param mostrar_codigo TRUE imprime o código R antes de gravar
#'
#' @return Devolve o caminho do arquivo, sem imprimi-lo.
#'
#' @examples
#' arquivo <- file.path(tempdir(), "sessionInfo.txt")
#' registrar_ambiente(arquivo = arquivo)
#'
#' @concept Para qualquer análise
#' @export
registrar_ambiente <- function(arquivo        = "saida/sessionInfo.txt",
                               mostrar_codigo = FALSE) {

  # O caminho entra na receita entre aspas, como o aluno o escreveria.
  receita <- preencher_receita(receita_ambiente, list(
    ARQUIVO = encodeString(arquivo, quote = "\"")
  ))

  # Rodamos a receita, mostrando o código antes, se o aluno pediu. A versão
  # da ClaRa vai junto, porque a receita a escreve na primeira linha.
  executar_receita(
    receita        = receita,
    objetos        = list(versao_clara = versao_da_clara()),
    pacotes        = character(),
    mostrar_codigo = mostrar_codigo
  )

  # Avisamos onde ficou o registro.
  message("Ambiente registrado em ", arquivo, ".")
  invisible(arquivo)
}

# A receita de registrar_ambiente(): a mesma para qualquer análise.
receita_ambiente <- "
# 1. A pasta do arquivo, criada se ainda não existir.
dir.create(dirname(<<ARQUIVO>>), recursive = TRUE, showWarnings = FALSE)

# 2. A versão da ClaRa e o retrato da sessão: R, sistema e pacotes carregados.
ambiente <- c(paste(\"ClaRa\", versao_clara), capture.output(sessionInfo()))

# 3. As linhas, gravadas no arquivo de texto.
writeLines(ambiente, <<ARQUIVO>>)"


# Exibição no console ----------------------------------------------------------
# As frases de escrever_resultados(), uma parte por bloco, na largura da tela.
#' @export
print.clara_textos <- function(x, ...) {

  # Título.
  cat("\nTextos para o relatório\n=======================\n")

  # Cada frase com o nome da parte; partes vazias (como $poder) não aparecem.
  for (parte in names(x)) {
    if (nzchar(x[[parte]])) {
      cat("\n$", parte, "\n", sep = "")
      # No console, sem os asteriscos do itálico (*F*, *p*), que são do Word.
      cat(strwrap(gsub("*", "", x[[parte]], fixed = TRUE), width = 76), sep = "\n")
    }
  }

  # Como levar uma frase para o Quarto.
  cat("\nNo Quarto, use dentro do texto: `r textos$", if (is.null(x$teste)) names(x)[2] else "teste", "` (troque textos pelo nome do seu objeto).\n", sep = "")

  invisible(x)
}
