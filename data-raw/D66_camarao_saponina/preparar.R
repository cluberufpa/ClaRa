# Executar na raiz da ClaRa (precisa do digest e do readxl, só aqui no preparo).
# D66 entra em 27/12/2026, aprovado pelo professor na sessão 20 da V1: faltava um
# experimento com quatro doses e as repetições linha a linha para modelar_doses().
pasta <- "data-raw/D66_camarao_saponina"
fonte <- file.path(pasta, "fonte")
partes <- strsplit(readLines(file.path(fonte, "SHA256.txt")), "  ", fixed = TRUE)[[1]]
stopifnot(identical(digest::digest(file.path(fonte, partes[2]), algo = "sha256", file = TRUE), partes[1]))

brutos <- as.data.frame(readxl::read_excel(file.path(fonte, partes[2]), sheet = "Hemolymph"))
stopifnot(identical(dim(brutos), c(36L, 7L)))

# O código da dieta (SS4) traz a dose, 4 g/kg; o da amostra (2-1), o tanque e o camarão.
camarao_saponina <- data.frame(
  tanque        = as.integer(brutos$Tank),
  camarao       = as.integer(sub(".*-", "", brutos$Sample)),
  saponina_g_kg = as.numeric(sub("SS", "", brutos$Treatment)),
  ast_u_l       = brutos$AST_U_L,
  alt_u_l       = brutos$ALT_U_L,
  sod_u_ml      = brutos$SOD_U_mL,
  lisozima_u_ml = brutos$Lysozyme_U_mL
)

# Doze tanques, cada um com uma só dose e três camarões.
stopifnot(
  identical(sub("-.*", "", brutos$Sample), as.character(camarao_saponina$tanque)),
  nrow(unique(camarao_saponina[c("tanque", "saponina_g_kg")])) == 12L,
  all(table(camarao_saponina$tanque) == 3L),
  all(table(camarao_saponina$saponina_g_kg) == 9L),
  !anyNA(camarao_saponina)
)

usethis::use_data(camarao_saponina, overwrite = TRUE, compress = "xz")
source("data-raw/registrar_catalogo.R")
registrar_catalogo(file.path(pasta, "metadados.json"))
