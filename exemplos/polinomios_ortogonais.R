# DOSES E POLINÔMIOS ORTOGONAIS COM A ClaRa
# x========================================================================x
# Como a resposta muda com a dose? Um fator com níveis numéricos.
#   A. Camarão, saponina: quatro doses; a resposta sobe e desce.
#   B. Tilápia, sobrevivência: três doses, e a dose de máxima se relata.
#   C. Tilápia, peso final: o ponto calculado cai fora da faixa testada.
#   D. Tilápia, triglicerídeos: a reta basta.
#   E. Whitefish, salinidade: sem efeito, com peixes do mesmo tanque.
# Na tilápia, o controle (0%) é o mesmo nas duas microalgas da tilápia, e os tanques variaram
# muito pouco entre si: por isso os F são enormes. Não espere F assim.
# As fontes estão na ajuda de cada conjunto, como em ?camarao_saponina.
# Rode a partir da raiz do projeto (abrindo o ClaRa.Rproj ou com Rscript):
#   Rscript exemplos/polinomios_ortogonais.R

# 1. Preparar o ambiente ---------------------------------------------------
library(dplyr)
library(ggplot2)
library(clara)

# 2. Camarão: 0, 4, 8 e 12 g/kg de saponina, três tanques por dose --------------
camaroes <- carregar_dados("camarao_saponina")

# A dieta foi dada ao tanque: os três camarões de cada tanque são subamostras.
camaroes |>
  count(saponina_g_kg, tanque)

defesa <- camaroes |>
  modelar_doses(resposta        = sod_u_ml,
                doses           = saponina_g_kg,
                unidade         = tanque,
                grau            = 2,
                rotulo_resposta = "SOD (U/mL)",
                rotulo_doses    = "Saponina (g/kg)",
                rotulo_unidade  = "tanque")

defesa

# O termo linear não é significativo, e mesmo assim há efeito: sobe e desce.
defesa$termos

grafico_defesa <- defesa |>
  grafico_dispersao()

grafico_defesa

defesa |>
  escrever_resultados()

# Um cuidado: a lisozima, a AST e a ALT não mudaram com a dose.
lisozima <- camaroes |>
  modelar_doses(resposta = lisozima_u_ml,
                doses    = saponina_g_kg,
                unidade  = tanque,
                grau     = 0)

escrever_resultados(lisozima)$teste

# 3. Tilápia: 0, 25 e 50% de Nannochloropsis, três tanques por dose -------------
nannochloropsis <- carregar_dados("tilapia_microalgas") |>
  filter(tipo_microalga != "tetraselmis")

nannochloropsis |>
  count(nivel_substituicao_pct)

sobrevivencia <- nannochloropsis |>
  modelar_doses(resposta        = sobrevivencia_pct,
                doses           = nivel_substituicao_pct,
                grau            = 2,
                rotulo_resposta = "Sobrevivência (%)",
                rotulo_doses    = "Microalga na ração (%)",
                confianca       = 0.95)

sobrevivencia

grafico_sobrevivencia <- sobrevivencia |>
  grafico_dispersao()

grafico_sobrevivencia

# Os coeficientes ortogonais de três doses com espaços iguais: -1, 0, 1 e 1, -2, 1.
sobrevivencia$contrastes

sobrevivencia |>
  grafico_residuos()

sobrevivencia |>
  medir_efeito()

sobrevivencia |>
  escrever_resultados()

# 4. O peso final: o mínimo calculado fica fora da faixa ------------------------
peso <- nannochloropsis |>
  modelar_doses(resposta = peso_final_medio_g,
                doses    = nivel_substituicao_pct,
                grau     = 2)

# O mínimo cairia em 55%, e a maior dose foi 50%: não se relata.
peso$ponto
escrever_resultados(peso)$ponto

# 5. Triglicerídeos com Tetraselmis: a reta basta -------------------------------
triglicerideos <- carregar_dados("tilapia_microalgas") |>
  filter(tipo_microalga != "nannochloropsis") |>
  modelar_doses(resposta        = triglicerideos_mg_dl,
                doses           = nivel_substituicao_pct,
                grau            = 1,
                rotulo_resposta = "Triglicerídeos (mg/dL)",
                rotulo_doses    = "Microalga na ração (%)")

# Com três doses, a falta de ajuste da reta é o termo quadrático.
triglicerideos$termos
triglicerideos$falta_de_ajuste

grafico_triglicerideos <- triglicerideos |>
  grafico_dispersao()

grafico_triglicerideos

# 6. Whitefish: a salinidade foi dada ao tanque, e não ao peixe ------------------
# O tanque 17 aparece nos dois ensaios: o código junta o tanque e o ensaio.
whitefish <- carregar_dados("whitefish_salinidade") |>
  mutate(tanque = paste(id_tanque, grupo_temperatura))

lactato <- whitefish |>
  modelar_doses(resposta        = lactato_mmol_l,
                doses           = salinidade_ppt,
                unidade         = tanque,
                grau            = 0,
                rotulo_resposta = "Lactato (mmol/L)",
                rotulo_doses    = "Salinidade (ppt)")

# 59 peixes, 19 tanques: a repetição é o tanque.
lactato$amostra
escrever_resultados(lactato)$sintese

# 7. Guardar as figuras -------------------------------------------------------
salvar_figuras(doses_saponina       = grafico_defesa,
               doses_sobrevivencia  = grafico_sobrevivencia,
               doses_triglicerideos = grafico_triglicerideos,
               pasta   = "exemplos/figuras",
               largura = 16,
               altura  = 11)
