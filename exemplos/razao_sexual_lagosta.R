# UMA PROPORÇÃO E ADERÊNCIA COM A ClaRa: A RAZÃO SEXUAL DA LAGOSTA
# x========================================================================x
# Pergunta: a razão sexual das lagostas amostradas na floresta de kelp é de
# 1:1? Dados: lagostas_kelp_sexo, do catálogo da ClaRa, uma linha por
# animal (a fonte está em ?lagostas_kelp_sexo).
# Rode a partir da raiz do projeto (abrindo o ClaRa.Rproj ou com Rscript):
#   Rscript exemplos/razao_sexual_lagosta.R

# 1. Preparar o ambiente ---------------------------------------------------
library(dplyr)
library(ggplot2)
library(clara)

# 2. Ler a base e olhar as contagens ---------------------------------------
lagostas <- carregar_dados("lagostas_kelp_sexo")

count(lagostas, sexo)

# 3. Aderência: as duas categorias contra a razão esperada -----------------
# referencia traz um número por categoria. A razão 1:1 vem da teoria, e não
# dos dados. Os números podem ser razões (1 e 1), proporções ou porcentagens.
resultado <- lagostas |>
  comparar_proporcoes(resposta        = sexo,
                      referencia      = c("fêmea" = 1, "macho" = 1),
                      teste           = "qui_quadrado",   # "exato" ou "monte_carlo"
                      rotulo_resposta = "Sexo",
                      confianca       = 0.95)

resultado

resultado |>
  medir_efeito()

textos <- resultado |>
  escrever_resultados()
textos

resultado |>
  exibir_teste(nota = textos$nota_teste,
               tema = "cinza")

resultado |>
  exibir_resumo(nota = textos$nota_tabela,
                tema = "cinza")

grafico_aderencia <- resultado |>
  grafico_proporcoes(explicacao        = TRUE,
                     mostrar_geral     = TRUE,     # os losangos das esperadas
                     mostrar_contagens = TRUE,
                     casas             = 1,
                     tamanho_texto     = 12,
                     fonte             = "sans")

grafico_aderencia

# 4. Uma proporção: as fêmeas contra a metade ------------------------------
# A mesma pergunta, feita a uma categoria só: referencia é um número, e o
# evento diz de quem é a proporção. O teste é o binomial exato.
femeas <- lagostas |>
  comparar_proporcoes(resposta        = sexo,
                      referencia      = 0.5,
                      evento          = "fêmea",
                      teste           = "exato",
                      alternativa     = "bilateral",      # "maior" ou "menor"
                      rotulo_resposta = "Sexo",
                      confianca       = 0.95)

femeas

femeas |>
  escrever_resultados()

grafico_femeas <- femeas |>
  grafico_proporcoes()

grafico_femeas

# 5. Guardar as figuras ----------------------------------------------------
salvar_figuras(razao_sexual_lagosta_aderencia = grafico_aderencia,
               razao_sexual_lagosta_femeas    = grafico_femeas,
               pasta                          = "exemplos/figuras",
               largura                        = 18,
               altura                         = 7)
