# TENDÊNCIA NO TEMPO COM A ClaRa
# x========================================================================x
# A resposta aumenta ou diminui ao longo dos anos, descontada a época do ano?
#   A. Tubarões: a CPUE de três tipos de barco cai, de 1995 a 2007.
#   B. Pescada-amarela: ignorar a autocorrelação mudaria a conclusão.
#   C. Anchova: há queda, mas em degraus; a reta sozinha enganaria.
# As fontes estão na ajuda de cada conjunto, como em ?cpue_tubarao.
# Rode a partir da raiz do projeto (abrindo o ClaRa.Rproj ou com Rscript):
#   Rscript exemplos/tendencia_no_tempo.R

# 1. Preparar o ambiente ---------------------------------------------------
library(dplyr)
library(ggplot2)
library(clara)

# 2. Tubarões: a CPUE em três tipos de barco -----------------------------------------
# A CPUE varia mais quando é maior: a mudança vai em porcentagem por ano.
tubaroes <- carregar_dados("cpue_tubarao")

# Cada linha é a média do mês num tipo de barco, em kg/(dia·km). Faltam alguns meses.
tubaroes |>
  count(embarcacao)

cpue <- tubaroes |>
  modelar_tendencia(resposta        = cpue,
                    data            = data,
                    pontos          = embarcacao,
                    mudanca         = "porcentagem",
                    rotulo_resposta = "CPUE (kg/(dia·km))",
                    rotulo_pontos   = "Tipo de barco",
                    confianca       = 0.95)

cpue

# A figura antes da conclusão: a queda é gradual ou foi um degrau?
grafico_cpue <- cpue |>
  grafico_dispersao()

grafico_cpue

cpue |>
  grafico_residuos()

cpue |>
  medir_efeito()

cpue |>
  escrever_resultados()

# Os três tipos de barco contam a mesma história.
cpue$por_ponto

# 3. Pescada-amarela: três anos de captura por viagem -------------------------------
captura <- carregar_dados("captura_pescada_amarela") |>
  modelar_tendencia(resposta        = peso_balanca,
                    data            = mes_ano,
                    pontos          = embarcacao,
                    mudanca         = "unidade",
                    rotulo_resposta = "Captura por viagem",
                    rotulo_pontos   = "Embarcação")

grafico_captura <- captura |>
  grafico_dispersao()

grafico_captura

# Meses vizinhos se parecem (0,60). Ignorando isso, a regressão comum veria um
# aumento que 36 meses não sustentam.
captura$caminhos
escrever_resultados(captura)$caminhos

# 4. Anchova: uma queda em degraus ----------------------------------------------------
anchova <- carregar_dados("anchova_norte_california") |>
  modelar_tendencia(resposta        = desembarque_lb,
                    data            = data,
                    mudanca         = "porcentagem",
                    rotulo_resposta = "Desembarque (lb)")

# O primeiro pressuposto foi rejeitado: a mudança não foi a mesma no período todo.
anchova$pressupostos
escrever_resultados(anchova)$alerta

grafico_anchova <- anchova |>
  grafico_dispersao()

grafico_anchova

# 5. Guardar as figuras -------------------------------------------------------
salvar_figuras(tendencia_cpue    = grafico_cpue,
               tendencia_captura = grafico_captura,
               tendencia_anchova = grafico_anchova,
               pasta   = "exemplos/figuras",
               largura = 16,
               altura  = 11)
