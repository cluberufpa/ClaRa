# REGRESSÃO LINEAR MÚLTIPLA COM A ClaRa
# x========================================================================x
# O que acompanha a resposta, quando se olham vários preditores juntos?
#   A. Barbo: que medidas acompanham a altura do corpo? O caso limpo.
#   B. Pinguins: o coeficiente depende de quem mais está no modelo.
#   C. Abalone: duas medidas que são quase a mesma (colinearidade).
#   D. Camarão: uma linha só que muda a conclusão.
# As fontes estão na ajuda de cada conjunto, como em ?pinguins.
# Rode a partir da raiz do projeto (abrindo o ClaRa.Rproj ou com Rscript):
#   Rscript exemplos/regressao_multipla.R

# 1. Preparar o ambiente ---------------------------------------------------
library(dplyr)
library(ggplot2)
library(clara)

# 2. Barbo: o caso limpo ----------------------------------------------------
altura <- carregar_dados("morfometria_barbo") |>
  modelar_resposta(resposta        = altura_maxima_corpo,
                   preditores      = c(distancia_dorsal_pelvica, comprimento_cabeca,
                                       diametro_horizontal_olho, comprimento_pre_anal),
                   rotulo_resposta = "Altura do corpo (mm)",
                   rotulos         = c(distancia_dorsal_pelvica = "Dorsal à pélvica (mm)",
                                       comprimento_cabeca       = "Cabeça (mm)",
                                       diametro_horizontal_olho = "Olho (mm)",
                                       comprimento_pre_anal     = "Pré-anal (mm)"),
                   confianca       = 0.95)

altura

# Cada painel mostra um preditor, com os outros na média.
grafico_altura <- altura |>
  grafico_dispersao()

grafico_altura

altura |>
  grafico_residuos()

altura |>
  medir_efeito()

altura |>
  escrever_resultados()

# Nenhum preditor é retirado. O que o modelo perderia sem cada um:
altura$comparacao

# 3. Pinguins: com a espécie e sem ela ---------------------------------------
pinguins <- carregar_dados("pinguins")

sem_especie <- pinguins |>
  modelar_resposta(resposta   = massa_g,
                   preditores = c(comprimento_nadadeira_mm, comprimento_bico_mm, profundidade_bico_mm))

com_especie <- pinguins |>
  modelar_resposta(resposta   = massa_g,
                   preditores = c(comprimento_nadadeira_mm, comprimento_bico_mm, profundidade_bico_mm,
                                  especie),
                   referencia = c(especie = "Adelie"))

# A profundidade do bico: sem a espécie, 20 g por mm e p alto; com ela, 140.
sem_especie$coeficientes
com_especie$coeficientes

grafico_pinguins <- com_especie |>
  grafico_dispersao(colorir_por  = especie,
                    rotulo_cores = "Espécie")

grafico_pinguins

# 4. Abalone: colinearidade --------------------------------------------------
# O comprimento e o diâmetro da concha têm r = 0,97 e VIF perto de 18.
abalone <- carregar_dados("abalone_adultos") |>
  modelar_resposta(resposta   = peso_carne_g,
                   preditores = c(comprimento_mm, diametro_mm, altura_mm))

abalone$preditores
abalone$correlacoes
escrever_resultados(abalone)$colinearidade

# 5. Camarão: a linha que pesa -----------------------------------------------
# O único camarão de 4 cm (linha 65) não parece erro de digitação: tem 1 g. O
# peso cresce em curva, e a reta não o acompanha. Sem ele, a conclusão sobre o
# cefalotórax muda. O logaritmo do peso e das medidas é o caminho a tentar.
camarao <- carregar_dados("camarao_vannamei_biometria") |>
  modelar_resposta(resposta   = peso_g,
                   preditores = c(comprimento_cm, cefalotorax_cm))

camarao$caminhos
escrever_resultados(camarao)$influencia

# 6. Guardar as figuras -------------------------------------------------------
salvar_figuras(regressao_multipla_barbo    = grafico_altura,
               regressao_multipla_pinguins = grafico_pinguins,
               pasta   = "exemplos/figuras",
               largura = 18,
               altura  = 14)
