#' D65 - Artêmia: eclosão por luz, temperatura e salinidade
#'
#' Que combinação de luz e temperatura faz eclodir mais cistos de artêmia? São
#' 18 ensaios de laboratório, com três níveis de cada fator. Unidade amostral:
#' garrafa de 600 mL com cistos em incubação, dentro de um aquário com a
#' temperatura controlada.
#'
#' @format Um `data.frame` com 18 linhas e 5 colunas:
#' \describe{
#'   \item{ensaio}{Inteiro: número do ensaio na fonte.}
#'   \item{fotoperiodo_h}{Numérico: horas de luz por dia (0, 12 ou 24).}
#'   \item{temperatura_c}{Numérico: temperatura da água (22, 27 ou 32 °C).}
#'   \item{salinidade_ppt}{Numérico: salinidade (28, 33 ou 38 ppt).}
#'   \item{eclosao_pct}{Numérico: porcentagem de eclosão dos cistos.}
#' }
#'
#' @details
#' É o planejamento de Box-Behnken: 13 combinações, com a do centro (12 h,
#' 27 °C, 33 ppt) repetida seis vezes.
#'
#' Três cuidados. O sorteio não foi completo: cada fotoperíodo ficou num só
#' conjunto de aquários, e cada temperatura, num só aquário dentro dele; por
#' isso o p do fotoperíodo é otimista. As seis repetições do centro estavam no
#' mesmo aquário, e não são unidades separadas: deixe
#' `avaliar_falta_de_ajuste = FALSE`. E a salinidade também variou; numa
#' superfície com luz e temperatura, o efeito dela fica no erro.
#'
#' O máximo calculado para a eclosão fica perto de 24 h de luz e 26 °C, mas a
#' sua região de confiança sai da faixa medida: não se relata como ótimo. Os
#' autores usaram um modelo com os três fatores e dois tipos de erro.
#'
#' @section Adaptações:
#' Tabela 3 do artigo, com todos os ensaios, na ordem da fonte. Os fatores, que
#' lá estão em código (-1, 0 e 1), voltaram à unidade real, dada no texto.
#' Saíram a parcela, que repete o fotoperíodo, e o tempo de eclosão; os dois
#' seguem no arquivo da fonte.
#'
#' @source
#' Arun, V. V.; Saharan, N.; Ramasubramanian, V.; Babitha Rani, A. M.; Salin,
#' K. R.; Sontakke, R.; Haridas, H.; Pazhayamadom, D. G. (2017). Multi-response
#' optimization of Artemia hatching process using split-split-plot design based
#' response surface methodology. Scientific Reports, 7, 40394.
#' \doi{10.1038/srep40394}.
#' Licença: CC BY 4.0.
#' A licença MIT do código não substitui os termos da origem dos dados.
#' Fontes e preparo: data-raw/D65_artemia_eclosao/.
#'
#' @examples
#' artemia <- carregar_dados("artemia_eclosao")
#' with(artemia, table(fotoperiodo_h, temperatura_c))
#' artemia |>
#'   modelar_superficie(resposta   = eclosao_pct,
#'                      preditores = c(fotoperiodo_h, temperatura_c))
#'
#' @docType data
#' @keywords datasets
"artemia_eclosao"
