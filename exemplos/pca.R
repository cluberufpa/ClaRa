# ANÁLISE DE COMPONENTES PRINCIPAIS (PCA) COM A ClaRa
# x========================================================================x
# Várias medidas de cada observação, e duas perguntas: que observações se
# parecem, e que variáveis as separam? Três conjuntos, três lições:
#   A. Caranguejos: a componente pequena pode ser a que interessa.
#   B. Água do Lago Vitória: por que padronizar unidades diferentes.
#   C. Truta-do-lago: mais variáveis que aquários, em porcentagens.
# A fonte de cada conjunto está na ajuda dele: ?lago_vitoria, por exemplo.
# Rode a partir da raiz do projeto (abrindo o ClaRa.Rproj ou com Rscript):
#   Rscript exemplos/pca.R

# 1. Preparar o ambiente ---------------------------------------------------
library(dplyr)
library(clara)

# 2. Caranguejos: tamanho e forma ------------------------------------------
# As duas regras ficam só com a CP1, que explica 95,8% da variação. Ela é o
# tamanho: todas as medidas crescem com ela. A forma está na CP2 e na CP3.
caranguejos <- carregar_dados("crabs_morfometria") |>
  mutate(grupo = paste(forma_cor, sexo, sep = ", "))

pca_caranguejos <- caranguejos |>
  explorar_semelhancas(variaveis   = c(largura_lobo_frontal_mm, largura_posterior_mm,
                                       comprimento_carapaca_mm, largura_carapaca_mm,
                                       profundidade_corpo_mm),
                       metodo      = "pca",
                       padronizar  = TRUE,
                       componentes = 3,
                       rotulos     = c(largura_lobo_frontal_mm = "Lobo frontal",
                                       largura_posterior_mm    = "Largura posterior",
                                       comprimento_carapaca_mm = "Comprimento",
                                       largura_carapaca_mm     = "Largura",
                                       profundidade_corpo_mm   = "Profundidade"))
pca_caranguejos

# No mapa da CP2 com a CP3, as formas de cor e os sexos se separam. As cores
# não entraram na conta.
grafico_forma <- pca_caranguejos |>
  grafico_semelhancas(eixos        = c(2, 3),
                      colorir_por  = grupo,
                      rotulo_cores = "Forma e sexo")
grafico_forma

textos <- pca_caranguejos |>
  escrever_resultados()
textos

pca_caranguejos |>
  exibir_resumo(nota = textos$nota_tabela,
                tema = "cinza")

# 3. Lago Vitória: padronizar ou não? --------------------------------------
# Treze variáveis em unidades diferentes. Sem padronizar, o amônio, que tem a
# maior variância, faz a CP1 quase sozinho.
pca_lago <- lago_vitoria |>
  explorar_semelhancas(variaveis   = c(temperatura_c, nitrogenio_total_ugl, fosforo_total_ugl,
                                       nitrato_ugl, nitrito_ugl, fosforo_reativo_ugl, silica_ugl,
                                       amonio_ugl, clorofila_a, alcalinidade_mgl, dureza_mgl,
                                       oxigenio_dissolvido_mgl, condutividade_uscm),
                       metodo      = "pca",
                       padronizar  = TRUE,
                       componentes = 4)
pca_lago$caminhos

grafico_variancia <- pca_lago |>
  grafico_proporcoes()
grafico_variancia

# 4. Truta-do-lago: 27 ácidos graxos em 21 aquários ------------------------
# As porcentagens somam 100: quando um ácido sobe, outros descem por força da
# conta. O texto do alerta explica como ler.
pca_truta <- carregar_dados("truta_acidos_graxos") |>
  explorar_semelhancas(variaveis   = c(c12_0_pct, c14_0_pct, c15_0_pct, c16_0_pct, c16_1n9_pct,
                                       c16_1n7_pct, c17_0_pct, c17_1_pct, c18_0_pct, c18_1n9_pct,
                                       c18_1n7_pct, c18_2n6_pct, c18_3n3_pct, c18_4n3_pct,
                                       c20_0_pct, c20_1_pct, c20_2n6_pct, c20_3n6_pct, c20_4n6_pct,
                                       c20_3n3_pct, c20_4n3_pct, c20_5n3_pct, c22_0_pct,
                                       c22_4n6_pct, c22_5n6_pct, c22_5n3_pct, c22_6n3_pct),
                       metodo      = "pca",
                       padronizar  = TRUE,
                       componentes = 2)
escrever_resultados(pca_truta)$alerta

grafico_dietas <- pca_truta |>
  grafico_semelhancas(setas        = 8,
                      colorir_por  = dieta,
                      rotulo_cores = "Dieta")
grafico_dietas

# 5. Guardar as figuras ----------------------------------------------------
salvar_figuras(pca_caranguejos_forma = grafico_forma,
               pca_lago_variancia    = grafico_variancia,
               pca_truta_dietas      = grafico_dietas,
               pasta                 = "exemplos/figuras",
               largura               = 17,
               altura                = 12)
