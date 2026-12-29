# PCoA E NMDS COM A ClaRa
# x========================================================================x
# Um mapa das observações a partir da distância entre elas. Três lições:
#   A. Macroinvertebrados de rios: a mesma distância nos dois métodos.
#   B. Quando o stress perto de zero engana.
#   C. Pinguins: com a distância euclidiana, a PCoA é a PCA.
# A fonte de cada conjunto está na ajuda dele: ?enobieta_baci.
# Rode a partir da raiz do projeto (abrindo o ClaRa.Rproj ou com Rscript):
#   Rscript exemplos/escalonamentos.R

# 1. Preparar o ambiente ---------------------------------------------------
library(dplyr)
library(clara)

# 2. Uma linha por local e campanha ----------------------------------------
# A base tem cinco subamostras de cada local em cada campanha. As colunas das
# espécies começam com n_.
locais <- carregar_dados("enobieta_baci") |>
  summarise(across(starts_with("n_"), mean),
            .by = c(local_id, campanha, condicao))

# 3. A PCoA e o NMDS com a distância de Bray-Curtis ------------------------
# transformar = "raiz": as espécies muito abundantes pesam menos.
por_pcoa <- locais |>
  explorar_semelhancas(variaveis   = starts_with("n_"),
                       metodo      = "pcoa",
                       distancia   = "bray_curtis",
                       transformar = "raiz",
                       dimensoes   = 2)
por_pcoa

por_nmds <- locais |>
  explorar_semelhancas(variaveis   = starts_with("n_"),
                       metodo      = "nmds",
                       distancia   = "bray_curtis",
                       transformar = "raiz",
                       dimensoes   = 2)

# Os dois mapas contam a mesma história? concordancia: 1, mapas iguais.
por_nmds$caminhos

grafico_nmds <- por_nmds |>
  grafico_semelhancas(colorir_por  = condicao,
                      rotulo_cores = "Condição",
                      contorno     = TRUE,
                      cores        = c("#0F3B5F", "#E89B3C", "#62B6B7"),
                      setas        = 6)
grafico_nmds

# A figura que confere o mapa: um ponto por par de observações.
por_nmds |>
  grafico_residuos()

# 4. Quando o stress perto de zero engana ----------------------------------
# Só com a presença, um local muito pobre fica longe de todos, e os outros se
# juntam num ponto. O stress é quase zero, e o mapa não serve.
so_presenca <- locais |>
  explorar_semelhancas(variaveis = starts_with("n_"),
                       metodo    = "nmds",
                       distancia = "jaccard",
                       dimensoes = 2)
textos <- so_presenca |>
  escrever_resultados()
textos$ajuste
textos$alerta

# 5. Pinguins: a PCoA da distância euclidiana é a PCA ----------------------
pinguins_no_mapa <- carregar_dados("pinguins") |>
  explorar_semelhancas(variaveis  = c(comprimento_bico_mm, profundidade_bico_mm,
                                      comprimento_nadadeira_mm, massa_g),
                       metodo     = "pcoa",
                       distancia  = "euclidiana",
                       padronizar = TRUE,
                       dimensoes  = 2)
pinguins_no_mapa$variancia

# 6. Guardar a figura ------------------------------------------------------
salvar_figuras(nmds_macroinvertebrados = grafico_nmds,
               pasta                   = "exemplos/figuras",
               largura                 = 17,
               altura                  = 14)
