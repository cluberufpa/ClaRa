#' D66 - Camarão: saponina de soja na dieta e hemolinfa
#'
#' Quanta saponina de soja na ração muda as defesas do camarão? Doze tanques
#' receberam, por 63 dias, dietas com 0, 4, 8 ou 12 g/kg de uma preparação de
#' saponina, três tanques por dose. No fim, mediu-se a hemolinfa de três
#' camarões de cada tanque. Unidade experimental: o tanque.
#'
#' @format Um `data.frame` com 36 linhas e 7 colunas:
#' \describe{
#'   \item{tanque}{Inteiro: número do tanque, de 1 a 12.}
#'   \item{camarao}{Inteiro: número do camarão dentro do tanque, de 1 a 3.}
#'   \item{saponina_g_kg}{Numérico: dose na dieta (0, 4, 8 ou 12 g/kg).}
#'   \item{ast_u_l}{Numérico: aspartato aminotransferase, AST (U/L).}
#'   \item{alt_u_l}{Numérico: alanina aminotransferase, ALT (U/L).}
#'   \item{sod_u_ml}{Numérico: superóxido dismutase, SOD (U/mL), uma defesa
#'     contra a oxidação.}
#'   \item{lisozima_u_ml}{Numérico: lisozima (U/mL), uma defesa contra
#'     bactérias.}
#' }
#'
#' @details
#' A dieta foi dada ao tanque, e não ao camarão: os três camarões do mesmo
#' tanque são subamostras, e a análise usa a média do tanque (`unidade = tanque`).
#'
#' A SOD sobe e desce. O termo linear não é significativo, e o quadrático é:
#' quem olhasse só a reta diria que a saponina não faz nada. O máximo estimado
#' fica em 6,35 g/kg (IC 95%: 5,57 a 7,28).
#'
#' Um cuidado: AST, ALT e lisozima não mostraram efeito das doses, nem o
#' crescimento, a conversão alimentar e a sobrevivência, que estão no arquivo da
#' fonte. Entre várias respostas testadas, uma pode dar p baixo por acaso; e a
#' dose de máxima SOD não é a que mais engorda.
#'
#' @section Adaptações:
#' Aba `Hemolymph` do depósito, com todas as linhas, na ordem da fonte. O código
#' da dieta (SS0 a SS12) virou a dose em número, e o da amostra, o número do
#' camarão no tanque.
#'
#' @source
#' Kim, S.; Lee, S.; Han, H. S. (2026). Dataset for "Effects of dietary soybean
#' saponin on growth performance, nutrient digestibility, and hemolymph
#' responses in juvenile Pacific white shrimp, Penaeus vannamei". Zenodo.
#' \doi{10.5281/zenodo.21988608}.
#' Licença: CC BY 4.0.
#' A licença MIT do código não substitui os termos da origem dos dados.
#' Fontes e preparo: data-raw/D66_camarao_saponina/.
#'
#' @examples
#' camaroes <- carregar_dados("camarao_saponina")
#' with(camaroes, table(saponina_g_kg, tanque))
#' camaroes |>
#'   modelar_doses(resposta = sod_u_ml,
#'                 doses    = saponina_g_kg,
#'                 unidade  = tanque,
#'                 grau     = 2)
#'
#' @docType data
#' @keywords datasets
"camarao_saponina"
