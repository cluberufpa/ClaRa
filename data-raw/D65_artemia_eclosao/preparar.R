# Executar na raiz da ClaRa (precisa do digest, só aqui no preparo).
# D65 entra em 27/12/2026, aprovado pelo professor na sessão 19 da V1: faltava um
# conjunto com dois fatores numéricos cruzados para a superfície de resposta.
pasta <- "data-raw/D65_artemia_eclosao"
fonte <- file.path(pasta, "fonte")
partes <- strsplit(readLines(file.path(fonte, "SHA256.txt")), "  ", fixed = TRUE)[[1]]
stopifnot(identical(digest::digest(file.path(fonte, partes[2]), algo = "sha256", file = TRUE), partes[1]))

brutos <- utils::read.csv(file.path(fonte, "tabela_3.csv"))
stopifnot(identical(dim(brutos), c(18L, 7L)))

# Os códigos -1, 0 e 1 voltam aos valores usados no laboratório. Ficam só as colunas do
# estudo (pedido do professor): saem a parcela, que repete o fotoperíodo, e o tempo de eclosão.
artemia_eclosao <- data.frame(
  ensaio         = brutos$run,
  fotoperiodo_h  = 12 + 12 * brutos$photoperiod,
  temperatura_c  = 27 + 5 * brutos$temperature,
  salinidade_ppt = 33 + 5 * brutos$salinity,
  eclosao_pct    = brutos$hatching_percentage
)

# Cada parcela teve um só fotoperíodo; treze combinações, uma delas seis vezes.
stopifnot(
  identical(sub(".*[(]", "(", brutos$wholeplot), paste0("(", artemia_eclosao$fotoperiodo_h, " h)")),
  nrow(unique(artemia_eclosao[2:4])) == 13L,
  sum(artemia_eclosao$fotoperiodo_h == 12 & artemia_eclosao$temperatura_c == 27) == 6L,
  !anyNA(artemia_eclosao)
)

usethis::use_data(artemia_eclosao, overwrite = TRUE, compress = "xz")
source("data-raw/registrar_catalogo.R")
registrar_catalogo(file.path(pasta, "metadados.json"))
