#' D44 - Percas: consumo de oxigênio sob hipóxia
#'
#' Consumo de oxigênio de 40 Perca fluviatilis sob redução progressiva
#' da saturação de ar, em três grupos de origem e exposição térmica.
#'
#' @format Um `data.frame` com 449 linhas e 4 colunas:
#' \describe{
#'   \item{id_peixe}{Identificador original do peixe, como texto.}
#'   \item{grupo}{Fator: Referência a 18 °C (Baltic), Aquecimento crônico a 23 °C (Biotest) e Aquecimento agudo a 23 °C (Balt@Bio).}
#'   \item{saturacao_ar_pct}{Saturação de ar em porcentagem, variável explicativa.}
#'   \item{consumo_o2_mg_kg_h}{Taxa metabólica de rotina, em mg de O2 por kg por hora; 23 NA preservados.}
#' }
#'
#' @details
#' Os grupos reúnem 13, 11 e 16 peixes, respectivamente. Não constituem
#' um fatorial completo de origem por temperatura. Cada peixe tem 8 a 12
#' respostas válidas. O protocolo reduz o oxigênio ao longo do tempo:
#' ordem de exposição e nível de oxigênio estão associados.
#' Observações do mesmo peixe não são réplicas independentes.
#'
#' Há três linhas a 100% de saturação, todas com resposta ausente;
#' não preencher com o metabolismo de outra aba. Somente Biotest chega
#' a 15%. A cobertura desigual limita comparações nos extremos.
#' Não atribuir os NA ou a interrupção do protocolo a uma causa específica.
#' Curvas com platô são possibilidades exploratórias; não impor
#' Michaelis-Menten nem chamar um limiar ajustado de PCrit do artigo.
#' Dentro de um grupo, comparar_medias() com individuo = id_peixe compara as saturações; o efeito do grupo e o do tempo juntos pedem um modelo misto.
#'
#' @section Adaptações:
#' Selecionada a aba Hyp. Prot. - RMR, com todas as 449 linhas na ordem
#' original. Traduzidos nomes das quatro colunas e os três grupos;
#' identificadores, saturações e respostas preservados sem arredondamento.
#' Não incluídas medidas cardiorrespiratórias nem valores de outras abas.
#'
#' @source
#' Ekström, A. (2021). Dryad, \doi{10.5061/dryad.tmpg4f4z3}.
#' Licença CC0 1.0. Artigo: Ekström et al., \doi{10.1242/jeb.241554}.
#' Arquivo original obtido no espelho \url{https://zenodo.org/records/4591899}.
#' Fonte e preparo: data-raw/D44_percas_hipoxia/.
#'
#' @examples
#' percas <- carregar_dados("percas_hipoxia")
#' # Contar peixes, não linhas, para conhecer o tamanho de cada grupo.
#' with(unique(percas[c("id_peixe", "grupo")]), table(grupo))
#' with(percas, table(saturacao_ar_pct, is.na(consumo_o2_mg_kg_h)))
#'
#' @docType data
#' @keywords datasets
"percas_hipoxia"

