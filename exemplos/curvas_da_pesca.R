# CURVAS DA PESCA: POTÊNCIA E VON BERTALANFFY COM A ClaRa
# x========================================================================x
# Duas curvas com nome, cada uma com parâmetros que se interpretam:
#   A. Potência: o peso acompanha o cubo do comprimento? (ruffe_biometria)
#   B. Von Bertalanffy: até que tamanho os peixes crescem, e com que rapidez?
#      (haemulon_crescimento)
# As fontes dos conjuntos estão na ajuda deles: ?ruffe_biometria.
# Rode a partir da raiz do projeto (abrindo o ClaRa.Rproj ou com Rscript):
#   Rscript exemplos/curvas_da_pesca.R

# 1. Preparar o ambiente ---------------------------------------------------
library(dplyr)
library(ggplot2)
library(clara)

# 2. Potência: peso e comprimento ------------------------------------------
# Com referencia = 3, o b é comparado com o do crescimento isométrico.
peso <- carregar_dados("ruffe_biometria") |>
  modelar_curva(resposta        = peso_g,
                preditor        = comprimento_total_mm,
                curva           = "potencia",
                referencia      = 3,
                rotulo_resposta = "Peso (g)",
                rotulo_preditor = "Comprimento total (mm)",
                confianca       = 0.95)

peso

grafico_peso <- peso |>
  grafico_dispersao()

grafico_peso

# Os resíduos dos menores peixes se afastam: a balança mede de 0,1 em 0,1 g,
# e esse arredondamento pesa muito num peixe de 0,1 g.
peso |>
  grafico_residuos()

textos <- peso |>
  escrever_resultados()
textos

peso |>
  exibir_teste(nota = textos$nota_tabela,
               tema = "cinza")

# 3. Von Bertalanffy: comprimento e idade ----------------------------------
# Quase não há peixes jovens: o t0 sai com um intervalo muito largo.
crescimento <- carregar_dados("haemulon_crescimento") |>
  modelar_curva(resposta        = comprimento_total_mm,
                preditor        = idade_anos,
                curva           = "von_bertalanffy",
                rotulo_resposta = "Comprimento total (mm)",
                rotulo_preditor = "Idade (anos)",
                confianca       = 0.95)

crescimento

grafico_crescimento <- crescimento |>
  grafico_dispersao()

grafico_crescimento

crescimento |>
  escrever_resultados()

# 4. Guardar as figuras ----------------------------------------------------
salvar_figuras(curva_potencia_ruffe     = grafico_peso,
               curva_bertalanffy_haemulon = grafico_crescimento,
               pasta                    = "exemplos/figuras",
               largura                  = 16,
               altura                   = 11)
