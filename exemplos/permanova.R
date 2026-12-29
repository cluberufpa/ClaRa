# PERMANOVA COM A ClaRa
# x========================================================================x
# Os grupos diferem quando se olham todas as variáveis juntas? Três lições:
#   A. Macroinvertebrados: a unidade é o local, e não a subamostra.
#   B. Barbos: quando os grupos diferem na posição e no espalhamento.
#   C. Trutas: três tanques por dieta não bastam para comparar os pares.
# A fonte de cada conjunto está na ajuda dele: ?enobieta_baci.
# Rode a partir da raiz do projeto (abrindo o ClaRa.Rproj ou com Rscript):
#   Rscript exemplos/permanova.R

# 1. Preparar o ambiente ---------------------------------------------------
library(clara)

# 2. Macroinvertebrados: 135 subamostras de 11 locais ----------------------
# Cada local está numa condição só. unidade = local_id faz a média de cada
# local e sorteia os locais entre as condições.
rios <- carregar_dados("enobieta_baci") |>
  comparar_perfis(variaveis      = starts_with("n_"),
                  grupos         = condicao,
                  unidade        = local_id,
                  distancia      = "bray_curtis",
                  transformar    = "raiz",
                  permutacoes    = 999,
                  semente        = 1,
                  rotulo_grupos  = "Condição",
                  rotulo_unidade = "Local")
rios

# O erro de contar cada subamostra como se fosse um local está ao lado.
rios$caminhos

textos <- rios |>
  escrever_resultados()
textos$teste
textos$alerta

grafico_rios <- rios |>
  grafico_semelhancas(setas = 6)
grafico_rios

rios |>
  exibir_teste(nota = textos$nota_teste,
               tema = "cinza")

# 3. Barbos: a posição e o espalhamento ------------------------------------
barbos <- carregar_dados("morfometria_barbo") |>
  comparar_perfis(variaveis     = c(comprimento_cabeca, comprimento_pre_anal,
                                    focinho_occipital, distancia_pre_peitoral,
                                    distancia_dorsal_pelvica, focinho_operculo_ventral,
                                    distancia_pre_dorsal, distancia_dorsal_peitoral,
                                    diametro_horizontal_olho, altura_maxima_corpo),
                  grupos        = populacao,
                  distancia     = "euclidiana",
                  padronizar    = TRUE,
                  permutacoes   = 999,
                  semente       = 1,
                  rotulo_grupos = "População")
textos_barbos <- barbos |>
  escrever_resultados()
textos_barbos$dispersao
textos_barbos$conclusao

# O espalhamento de cada população em torno do seu centro.
barbos |>
  grafico_boxplot()

# 4. Trutas: poucos tanques por dieta --------------------------------------
# Com 3 contra 3, há só 10 divisões possíveis: o p de um par não passa de 0,1
# para baixo. O teste geral vale; os pares, não.
trutas <- carregar_dados("truta_acidos_graxos") |>
  comparar_perfis(variaveis   = starts_with("c"),
                  grupos      = dieta,
                  distancia   = "bray_curtis",
                  transformar = "nenhuma",
                  permutacoes = 999,
                  semente     = 1)
trutas$permanova
trutas$pares

# 5. Guardar a figura ------------------------------------------------------
salvar_figuras(permanova_macroinvertebrados = grafico_rios,
               pasta                        = "exemplos/figuras",
               largura                      = 17,
               altura                       = 14)
