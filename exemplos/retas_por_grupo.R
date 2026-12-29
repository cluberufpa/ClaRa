# UMA RETA POR GRUPO COM A ClaRa
# x========================================================================x
# A relação entre duas medidas muda de um grupo para outro? Três conjuntos,
# três respostas:
#   A. Caranguejos (crabs_morfometria): as inclinações diferem entre os sexos.
#   B. Pinguins (pinguins): as retas são paralelas, em alturas diferentes.
#   C. Abalones (abalone_adultos): uma reta só basta para os dois sexos.
# A fonte de cada conjunto está na ajuda dele: ?crabs_morfometria.
# Rode a partir da raiz do projeto (abrindo o ClaRa.Rproj ou com Rscript):
#   Rscript exemplos/retas_por_grupo.R

# 1. Preparar o ambiente ---------------------------------------------------
library(dplyr)
library(ggplot2)
library(clara)

caranguejos <- carregar_dados("crabs_morfometria")
pinguins    <- carregar_dados("pinguins")
abalones    <- carregar_dados("abalone_adultos")

# 2. Inclinações diferentes: caranguejos -----------------------------------
# A cada milímetro de carapaça, a fêmea alarga mais do que o macho.
largura <- caranguejos |>
  relacionar_variaveis(resposta        = largura_posterior_mm,
                       preditor        = comprimento_carapaca_mm,
                       grupos          = sexo,
                       rotulo_resposta = "Largura posterior (mm)",
                       rotulo_preditor = "Comprimento da carapaça (mm)",
                       rotulo_grupos   = "Sexo",
                       confianca       = 0.95)

largura

grafico_largura <- largura |>
  grafico_reta()

grafico_largura

# Os resíduos de todas as retas, juntos: o modelo é um só.
largura |>
  grafico_residuos()

largura |>
  grafico_qq()

largura |>
  medir_efeito()

textos <- largura |>
  escrever_resultados()
textos

largura |>
  exibir_teste(nota = textos$nota_teste, tema = "cinza")

largura |>
  exibir_resumo(nota = textos$nota_tabela, tema = "cinza")

# 3. Retas paralelas: pinguins ---------------------------------------------
# A inclinação é parecida nas três espécies, mas uma reta fica acima da outra.
bico <- pinguins |>
  relacionar_variaveis(resposta        = comprimento_bico_mm,
                       preditor        = massa_g,
                       grupos          = especie,
                       rotulo_resposta = "Comprimento do bico (mm)",
                       rotulo_preditor = "Massa (g)",
                       rotulo_grupos   = "Espécie")

bico

grafico_bico <- bico |>
  grafico_reta()

grafico_bico

# Com retas paralelas, a ANCOVA compara as espécies com a massa no mesmo valor.
pinguins |>
  comparar_medias_ajustadas(resposta   = comprimento_bico_mm,
                            grupos     = especie,
                            covariavel = massa_g)

# 4. Uma reta só: abalones -------------------------------------------------
concha <- abalones |>
  relacionar_variaveis(resposta        = diametro_mm,
                       preditor        = comprimento_mm,
                       grupos          = sexo,
                       rotulo_resposta = "Diâmetro (mm)",
                       rotulo_preditor = "Comprimento (mm)",
                       rotulo_grupos   = "Sexo")

concha

# 5. Guardar as figuras ----------------------------------------------------
salvar_figuras(retas_caranguejos = grafico_largura,
               retas_pinguins    = grafico_bico,
               pasta             = "exemplos/figuras",
               largura           = 16,
               altura            = 11)
