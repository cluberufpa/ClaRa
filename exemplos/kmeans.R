# AGRUPAMENTO POR K-MEANS COM A ClaRa
# x========================================================================x
# Dividir as observações em torno de centros. Três conjuntos, três lições:
#   A. Três peixes: por que um começo só não basta.
#   B. Caranguejos: a forma separa o que o tamanho escondia, e a comparação
#      com o agrupamento hierárquico.
#   C. Barbos: quando os dados não têm grupos.
# A fonte de cada conjunto está na ajuda dele: ?peixes_morfometria_multivariada.
# Rode a partir da raiz do projeto (abrindo o ClaRa.Rproj ou com Rscript):
#   Rscript exemplos/kmeans.R

# 1. Preparar o ambiente ---------------------------------------------------
library(dplyr)
library(clara)

# 2. Três peixes: os centros sorteados -------------------------------------
# A espécie não entra na conta: vai em grupo_conhecido, só para comparar.
peixes <- carregar_dados("peixes_morfometria_multivariada")

peixes_divididos <- peixes |>
  explorar_semelhancas(variaveis        = c(hl, ld, hh, eh, ev, pre, da, dpl, la, ppl, pa, pd),
                       metodo           = "kmeans",
                       padronizar       = TRUE,
                       numero_grupos    = 3,
                       grupo_conhecido  = especie,
                       rotulo_conhecido = "a espécie")
peixes_divididos

# Cada linha é um sorteio dos centros. Acima de 1, a tentativa parou numa
# solução pior; por isso são 50, e fica a melhor.
peixes_divididos$comecos

grafico_peixes <- peixes_divididos |>
  grafico_dispersao(setas = 5)
grafico_peixes

# 3. Caranguejos: a forma, sem o tamanho -----------------------------------
# O logaritmo de cada medida menos a média dos logaritmos da linha: o que
# sobra é a proporção entre as medidas.
formas <- carregar_dados("crabs_morfometria") |>
  mutate(forma_sexo = paste(forma_cor, sexo, sep = ", "),
         across(ends_with("_mm"), log)) |>
  mutate(tamanho = rowMeans(across(ends_with("_mm"))),
         across(ends_with("_mm"), function(x) x - tamanho))

por_forma <- formas |>
  explorar_semelhancas(variaveis        = c(largura_lobo_frontal_mm, largura_posterior_mm,
                                            comprimento_carapaca_mm, largura_carapaca_mm,
                                            profundidade_corpo_mm),
                       metodo           = "kmeans",
                       padronizar       = TRUE,
                       numero_grupos    = 4,
                       grupo_conhecido  = forma_sexo,
                       rotulo_conhecido = "a forma e o sexo")

textos <- por_forma |>
  escrever_resultados()
textos$quantos
textos$conhecido

# O agrupamento hierárquico formaria os mesmos grupos?
por_forma$caminhos

grafico_forma <- por_forma |>
  grafico_dispersao(setas = 5)
grafico_forma

por_forma |>
  exibir_resumo(nota = textos$nota_tabela,
                tema = "cinza")

# 4. Barbos: quando não há grupos ------------------------------------------
# A silhueta não passa da que uma nuvem só daria: fica 1, sem dividir.
barbos_juntos <- carregar_dados("morfometria_barbo") |>
  explorar_semelhancas(variaveis     = c(comprimento_cabeca, comprimento_pre_anal,
                                         distancia_pre_dorsal, altura_maxima_corpo,
                                         diametro_horizontal_olho),
                       metodo        = "kmeans",
                       padronizar    = TRUE,
                       numero_grupos = 1)
barbos_juntos$sugestao

# 5. Guardar as figuras ----------------------------------------------------
salvar_figuras(kmeans_peixes      = grafico_peixes,
               kmeans_caranguejos = grafico_forma,
               pasta              = "exemplos/figuras",
               largura            = 17,
               altura             = 14)
