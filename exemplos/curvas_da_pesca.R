# CURVAS DA PESCA COM A ClaRa
# x========================================================================x
# Seis curvas com nome, cada uma com parâmetros que se interpretam:
#   A. Potência: o peso acompanha o cubo do comprimento? (ruffe_biometria)
#   B. Von Bertalanffy: até que tamanho os peixes crescem, e com que rapidez?
#      (haemulon_crescimento)
#   C. Exponencial: quanto a energia da secagem aumenta por minuto?
#      (secagem_bagre)
#   D. Logarítmica: quanto o peixe cresce quando a idade dobra?
#      (platycephalus_crescimento)
#   E. Polinomial: o peso faz uma curva, e não uma reta? (cangulo_crescimento)
#   F. Logística: até que tamanho cresce um peixe acompanhado da vida toda?
#      (molinesias_crescimento)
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

# 4. Exponencial: energia e tempo ------------------------------------------
# São só 10 pontos: veja a largura do intervalo do tempo de dobrar.
energia <- carregar_dados("secagem_bagre") |>
  modelar_curva(resposta        = energia_mj,
                preditor        = tempo_min,
                curva           = "exponencial",
                rotulo_resposta = "Energia (MJ)",
                rotulo_preditor = "Tempo de secagem (min)",
                confianca       = 0.95)

energia

grafico_energia <- energia |>
  grafico_dispersao()

grafico_energia

# 5. Logarítmica: comprimento e idade --------------------------------------
idade <- carregar_dados("platycephalus_crescimento") |>
  modelar_curva(resposta        = comprimento_cm,
                preditor        = idade_decimal,
                curva           = "logaritmica",
                rotulo_resposta = "Comprimento (cm)",
                rotulo_preditor = "Idade (anos)",
                confianca       = 0.95)

idade

idade |>
  grafico_dispersao()

# 6. Polinomial: o grau vai sempre escrito ---------------------------------
# A parábola passa perto dos pontos, mas a potência explica melhor o peso: o b
# da potência tem significado, e os coeficientes da parábola, não.
parabola <- carregar_dados("cangulo_crescimento") |>
  modelar_curva(resposta        = peso_medio_g,
                preditor        = comprimento_cm,
                curva           = "polinomial",
                grau            = 2,
                rotulo_resposta = "Peso (g)",
                rotulo_preditor = "Comprimento (cm)",
                confianca       = 0.95)

parabola

parabola |>
  grafico_dispersao()

# 7. Logística: um peixe acompanhado do nascimento ao adulto ---------------
# O conjunto tem 34 peixes medidos várias vezes. Medidas do mesmo peixe não são
# independentes; por isso, a curva é a de um peixe só.
um_peixe <- carregar_dados("molinesias_crescimento") |>
  filter(id_peixe == "m1_19") |>
  modelar_curva(resposta        = comprimento_padrao_cm,
                preditor        = idade_dias,
                curva           = "logistica",
                rotulo_resposta = "Comprimento padrão (cm)",
                rotulo_preditor = "Idade (dias)",
                confianca       = 0.95)

um_peixe

grafico_um_peixe <- um_peixe |>
  grafico_dispersao()

grafico_um_peixe

# 8. Guardar as figuras ----------------------------------------------------
salvar_figuras(curva_potencia_ruffe     = grafico_peso,
               curva_bertalanffy_haemulon = grafico_crescimento,
               curva_exponencial_secagem  = grafico_energia,
               curva_logistica_molinesia  = grafico_um_peixe,
               pasta                    = "exemplos/figuras",
               largura                  = 16,
               altura                   = 11)
