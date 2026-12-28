# DOSES E POLINÔMIOS ORTOGONAIS COM A ClaRa
# x========================================================================x
# Como a resposta muda com a dose? Um fator com níveis numéricos.
#   A. Tilápia, sobrevivência: há curva, e a dose de máxima se relata.
#   B. Tilápia, peso final: o ponto calculado cai fora da faixa testada.
#   C. Tilápia, triglicerídeos: a reta basta.
#   D. Whitefish, salinidade: sem efeito, com peixes do mesmo tanque.
# O controle (0%) é o mesmo nas duas microalgas da tilápia, e os tanques variaram
# muito pouco entre si: por isso os F são enormes. Não espere F assim.
# As fontes estão na ajuda de cada conjunto, como em ?tilapia_microalgas.
# Rode a partir da raiz do projeto (abrindo o ClaRa.Rproj ou com Rscript):
#   Rscript exemplos/polinomios_ortogonais.R

# 1. Preparar o ambiente ---------------------------------------------------
library(dplyr)
library(ggplot2)
library(clara)

# 2. Tilápia: 0, 25 e 50% de Nannochloropsis, três tanques por dose -------------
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

# 3. O peso final: o mínimo calculado fica fora da faixa ------------------------
peso <- nannochloropsis |>
  modelar_doses(resposta = peso_final_medio_g,
                doses    = nivel_substituicao_pct,
                grau     = 2)

# O mínimo cairia em 55%, e a maior dose foi 50%: não se relata.
peso$ponto
escrever_resultados(peso)$ponto

# 4. Triglicerídeos com Tetraselmis: a reta basta -------------------------------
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

# 5. Whitefish: a salinidade foi dada ao tanque, e não ao peixe ------------------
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

# 6. Guardar as figuras -------------------------------------------------------
salvar_figuras(doses_sobrevivencia  = grafico_sobrevivencia,
               doses_triglicerideos = grafico_triglicerideos,
               pasta   = "exemplos/figuras",
               largura = 16,
               altura  = 11)
