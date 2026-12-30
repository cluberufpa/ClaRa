#' D03 - Tubarão: CPUE por tipo de barco e mês
#'
#' @description
#' Captura por unidade de esforço (CPUE) de tubarão com redes de emalhar, por
#' tipo de barco, mês e ano, entre 1995 e 2007, em kg/(dia·km). Cada linha é a
#' **média das viagens** de um tipo de barco que chegaram naquele mês. **Dados reais próprios**, conforme declaração do professor.
#' É um conjunto de dupla utilidade no ecossistema EAPA: serve de exemplo
#' canônico para o **teste de Kruskal-Wallis** (comparar a CPUE entre os anos,
#' com pós-teste de Dunn e letras de significância) e para a **tendência no
#' tempo** ([modelar_tendencia()], com a coluna `data`). A CPUE varia
#' fortemente entre os anos, com tendência de queda ao longo do período.
#'
#' @format A data frame with 424 observations and 5 variables:
#' \describe{
#'   \item{embarcacao}{Tipo de barco, e não um barco só (factor; *MB*, *MC*, *SB*; ver Detalhes).}
#'   \item{ano}{Ano do registro (integer; 1995 a 2007).}
#'   \item{mes}{Mês do registro (integer; 1 a 12).}
#'   \item{cpue}{CPUE média do mês, em quilogramas de tubarão por dia no mar e por quilômetro de rede, kg/(dia·km) (numeric).}
#'   \item{data}{Data do registro (Date).}
#' }
#'
#' @details
#' Em cada viagem, a CPUE é a captura de tubarão (kg) dividida pelo esforço: os
#' dias no mar vezes o comprimento da rede, em km. A coluna `cpue` é a média
#' simples dessas viagens. Os tipos juntam os códigos da planilha das viagens:
#' *MB*, barco de porte médio (mais de 12 m), reúne BMP, BAM, BIM e BIN; *MC*,
#' canoa motorizada (menos de 8 m), é CAM; *SB*, barco pequeno (8 a 11,9 m), é BPP. Conferido em
#' 29/12/2026: a conta refeita da planilha dá as 424 linhas, com diferença
#' menor que 0,5% (arredondamento).
#'
#' @source Projeto de Estatística Pesqueira do Centro Nacional de Pesquisa e
#' Conservação da Biodiversidade Marinha do Norte (CEPNOR), do Instituto Chico
#' Mendes de Conservação da Biodiversidade (ICMBio): censo da pesca e registro dos
#' desembarques. O tubarão é fauna acompanhante da pesca da pescada-amarela
#' (*Cynoscion acoupa*) com rede de emalhar, na costa norte do Brasil. Os dados
#' vêm do estudo de Lutz et al. (2023), de que o professor
#' Evaldo Martins da Silva é coautor, aqui resumidos por mês e tipo de barco.
#'
#' @references
#' Lutz, Í.; Pinaya, W. H. D.; Nascimento, M.; Lima, W.; Silva, E.; Nunes, Z.;
#' Bentes, B. (2023). Shark bycatch of the acoupa weakfish, *Cynoscion acoupa*
#' (Lacèpede, 1801), fisheries of the Amazon Shelf. *Frontiers in Marine
#' Science*, 10, 1101020. \doi{10.3389/fmars.2023.1101020}
#'
#' @section Migração para a ClaRa:
#' Adaptado de `EAPADados::cpue_tubarao`. Passada 1: conjunto provisório. Todas as linhas, ordem, colunas e ausências preservadas; nenhuma imputação, filtro novo ou conversão de unidade. O texto herdado descreve adaptações anteriores do EAPADados, que não foram repetidas.
#'
#' @section Licença da origem:
#' Uso interno na Trilha e na ClaRa autorizado pelo professor em 12/10/2026; dados próprios do professor, sem licença pública. A licença MIT do código da ClaRa não substitui a licença destes dados.
#'
#' @section Pendências para a curadoria:
#' Procedência própria confirmada. Créditos, referência, unidade da CPUE e nomes dos barcos completados em 29/12/2026. Falta a licença específica. Colunas renomeadas em 12/10/2026 (embarcacao, ano, mes, cpue, data), sem alterar valores.
#'
#' Preparo e fonte congelada: `data-raw/D03_tubarao_cpue/`.
#'
#' @docType data
#' @keywords datasets
#' @section Usos secundários:
#' Kruskal-Wallis: `comparar_medianas(cpue_tubarao, cpue, embarcacao)`
#' compara a CPUE dos três tipos de barco. Os registros de um tipo ao
#' longo dos anos não são independentes; leia o valor de p como aproximado.
#'
#' @examples
#' summary(cpue_tubarao)
"cpue_tubarao"
