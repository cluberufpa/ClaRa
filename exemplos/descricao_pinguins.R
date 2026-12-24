# DESCREVER OS DADOS COM A ClaRa: MÉDIA, MEDIANA E FREQUÊNCIAS
# x========================================================================x
# Antes de qualquer teste, três perguntas sobre três conjuntos:
#   A. Média: quanto pesam os pinguins de cada espécie e sexo?
#   B. Mediana: quantos parasitos leva um lebiste, quando quase todos levam zero?
#   C. Frequências: em que meses e tamanhos as lagostas foram medidas?
# A fonte de cada conjunto está na ajuda dele: ?pinguins, por exemplo.
# Rode a partir da raiz do projeto (abrindo o ClaRa.Rproj ou com Rscript):
#   Rscript exemplos/descricao_pinguins.R

# 1. Preparar o ambiente ---------------------------------------------------
library(dplyr)
library(ggplot2)
library(clara)

# 2. Média: a massa por espécie e sexo -------------------------------------
# Onze pinguins sem o sexo anotado ficam de fora, e o resultado diz quantos.
massa <- pinguins |>
  descrever_variaveis(variaveis = massa_g,
                      grupos    = c(especie, sexo),
                      medida    = "media",
                      rotulos   = c(massa_g = "Massa (g)",
                                    especie = "Espécie",
                                    sexo    = "Sexo"))
massa

grafico_massa <- massa |>
  grafico_boxplot()
grafico_massa

textos <- massa |>
  escrever_resultados(casas = 0)
textos

massa |>
  exibir_resumo(casas = 0,
                nota  = textos$nota_tabela,
                tema  = "cinza")

# 3. Mediana: a contagem de parasitos --------------------------------------
# Poucos peixes com muitos parasitos puxam a média para cima. Com "media", a
# ClaRa avisa; a troca pela mediana é escrita por quem analisa.
parasitos <- lebistes_parasitos |>
  descrever_variaveis(variaveis = contagem_parasitos,
                      grupos    = trecho_rio,
                      medida    = "mediana",
                      rotulos   = c(contagem_parasitos = "Parasitos por peixe",
                                    trecho_rio         = "Trecho do rio"))
parasitos

# Em contagens assim, uma escala que aproxima os valores altos ajuda a ver.
grafico_parasitos <- parasitos |>
  grafico_boxplot() +
  scale_y_continuous(transform = "log1p", breaks = c(0, 1, 5, 20, 100))
grafico_parasitos

# 4. Frequências: meses e classes de comprimento ---------------------------
meses <- lagostas_kelp_sexo |>
  descrever_variaveis(variaveis = mes_nome,
                      grupos    = sexo,
                      medida    = "frequencias",
                      rotulos   = c(mes_nome = "Mês", sexo = "Sexo"))
grafico_meses <- meses |>
  grafico_proporcoes()
grafico_meses

meses |>
  exibir_resumo(tema = "cinza")

classes <- lagostas_kelp_sexo |>
  descrever_variaveis(variaveis        = comprimento_cefalotorax_mm,
                      medida           = "frequencias",
                      amplitude_classe = 5,      # classes de 5 mm
                      acumulada        = TRUE,
                      rotulos          = c(comprimento_cefalotorax_mm = "Comprimento (mm)"))
classes

grafico_classes <- classes |>
  grafico_proporcoes()
grafico_classes

# 5. Guardar as figuras ----------------------------------------------------
salvar_figuras(descricao_pinguins_massa     = grafico_massa,
               descricao_lebistes_parasitos = grafico_parasitos,
               descricao_lagostas_meses     = grafico_meses,
               descricao_lagostas_classes   = grafico_classes,
               pasta                        = "exemplos/figuras",
               largura                      = 16,
               altura                       = 11)
