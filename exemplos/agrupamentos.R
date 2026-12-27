# AGRUPAMENTO HIERÁRQUICO COM A ClaRa
# x========================================================================x
# Que observações se parecem a ponto de formar grupos? O método sempre forma
# grupos, mesmo quando não há nenhum. Três conjuntos, três lições:
#   A. Presas marinhas: os grupos acompanham, em parte, as espécies.
#   B. Médias por espécie: o dendrograma com nomes, que se lê no papel.
#   C. Caranguejos: grupos que são só o tamanho, e como agrupar pela forma.
# A fonte de cada conjunto está na ajuda dele: ?crabs_morfometria.
# Rode a partir da raiz do projeto (abrindo o ClaRa.Rproj ou com Rscript):
#   Rscript exemplos/agrupamentos.R

# 1. Preparar o ambiente ---------------------------------------------------
library(dplyr)
library(clara)

# 2. Presas marinhas: a espécie aparece sozinha? ---------------------------
# Dez ácidos graxos de 302 presas. A espécie não entra na conta: vai em
# grupo_conhecido, só para comparar.
presas <- carregar_dados("qfasa_presas")

presas_agrupadas <- presas |>
  explorar_semelhancas(variaveis        = c(c14.0, c16.0, c16.1w7, c18.0, c18.1w9, c18.1w7,
                                            c20.1w9, c20.5w3, c22.1w11, c22.6w3),
                       metodo           = "hierarquico",
                       padronizar       = TRUE,
                       distancia        = "euclidiana",
                       ligacao          = "ward",
                       numero_grupos    = 8,
                       grupo_conhecido  = Species,
                       rotulo_conhecido = "a espécie")
presas_agrupadas

grafico_presas <- presas_agrupadas |>
  grafico_dendrograma()
grafico_presas

# Os grupos mudam com a ligação?
presas_agrupadas$caminhos

# 3. Médias por espécie: um dendrograma com nomes --------------------------
# Todas as variáveis são % dos ácidos graxos: sem padronizar, pesam mais os
# ácidos mais abundantes, que são os que mais variam.
especies <- presas |>
  summarise(across(where(is.numeric), mean), .by = Species)

especies_agrupadas <- especies |>
  explorar_semelhancas(variaveis     = c(c14.0, c16.0, c16.1w7, c18.0, c18.1w9, c18.1w7,
                                         c20.1w9, c20.5w3, c22.1w11, c22.6w3),
                       metodo        = "hierarquico",
                       padronizar    = FALSE,
                       distancia     = "euclidiana",
                       ligacao       = "media",
                       numero_grupos = 1)

grafico_especies <- especies_agrupadas |>
  grafico_dendrograma(nomes_por = Species)
grafico_especies

# 4. Caranguejos: tamanho ou forma? ----------------------------------------
# A silhueta de 0,52 parece boa, mas uma nuvem só, sem grupos, daria 0,54: os
# dois grupos são os grandes e os pequenos.
caranguejos <- carregar_dados("crabs_morfometria") |>
  mutate(forma_sexo = paste(forma_cor, sexo, sep = ", "))

por_tamanho <- caranguejos |>
  explorar_semelhancas(variaveis     = c(largura_lobo_frontal_mm, largura_posterior_mm,
                                         comprimento_carapaca_mm, largura_carapaca_mm,
                                         profundidade_corpo_mm),
                       metodo        = "hierarquico",
                       padronizar    = TRUE,
                       distancia     = "euclidiana",
                       ligacao       = "ward",
                       numero_grupos = 2)
por_tamanho$sugestao

grafico_tamanho <- por_tamanho |>
  grafico_dispersao()
grafico_tamanho

# Tirar o tamanho: o logaritmo de cada medida menos a média dos logaritmos
# da linha. O que sobra é a proporção entre as medidas, a forma.
formas <- caranguejos |>
  mutate(across(ends_with("_mm"), log)) |>
  mutate(tamanho = rowMeans(across(ends_with("_mm"))),
         across(ends_with("_mm"), function(x) x - tamanho))

por_forma <- formas |>
  explorar_semelhancas(variaveis        = c(largura_lobo_frontal_mm, largura_posterior_mm,
                                            comprimento_carapaca_mm, largura_carapaca_mm,
                                            profundidade_corpo_mm),
                       metodo           = "hierarquico",
                       padronizar       = TRUE,
                       distancia        = "euclidiana",
                       ligacao          = "ward",
                       numero_grupos    = 4,
                       grupo_conhecido  = forma_sexo,
                       rotulo_conhecido = "a forma e o sexo")

textos <- por_forma |>
  escrever_resultados()
textos$quantos
textos$conhecido

grafico_forma <- por_forma |>
  grafico_dendrograma()
grafico_forma

por_forma |>
  exibir_resumo(nota = textos$nota_tabela,
                tema = "cinza")

# 5. Guardar as figuras ----------------------------------------------------
salvar_figuras(agrupamentos_presas      = grafico_presas,
               agrupamentos_especies    = grafico_especies,
               agrupamentos_tamanho     = grafico_tamanho,
               agrupamentos_caranguejos = grafico_forma,
               pasta                    = "exemplos/figuras",
               largura                  = 17,
               altura                   = 12)
