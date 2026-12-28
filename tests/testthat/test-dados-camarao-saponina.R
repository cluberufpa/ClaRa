test_that("camarao_saponina traz 12 tanques, 4 doses e 3 camarões por tanque", {
  x <- carregar_dados("camarao_saponina")
  expect_identical(dim(x), c(36L, 7L))
  expect_false(anyNA(x))
  expect_setequal(x$saponina_g_kg, c(0, 4, 8, 12))
  expect_equal(nrow(unique(x[c("tanque", "saponina_g_kg")])), 12)
  expect_true(all(table(x$tanque) == 3))
  expect_equal(x$sod_u_ml[x$tanque == 2], c(4.26, 3.87, 4.17))
  registro <- catalogo_dados[catalogo_dados$nome == "camarao_saponina", ]
  expect_identical(registro$codigo, "D66")
  expect_match(registro$licenca, "CC BY 4.0", fixed = TRUE)
})

test_that("no camarão a SOD sobe e desce: só o termo quadrático conta, e o máximo se relata", {
  x <- carregar_dados("camarao_saponina")
  r <- modelar_doses(x, sod_u_ml, saponina_g_kg, unidade = tanque, grau = 2)
  medias <- aggregate(sod_u_ml ~ saponina_g_kg + tanque, x, mean)
  comum <- summary(aov(sod_u_ml ~ factor(saponina_g_kg), medias))[[1]]
  termos <- summary(aov(sod_u_ml ~ saponina_g_kg + I(saponina_g_kg^2) + I(saponina_g_kg^3), medias))[[1]]
  expect_equal(r$anova$f[1], comum[1, "F value"])
  expect_equal(r$termos$f, termos[1:3, "F value"])
  expect_equal(round(r$termos$p, 3), c(0.316, 0.001, 0.516))
  expect_equal(r$sugestao, 2)
  expect_identical(r$conclusao, "maximo")
  expect_equal(round(r$ponto$saponina_g_kg, 2), 6.35)
})
