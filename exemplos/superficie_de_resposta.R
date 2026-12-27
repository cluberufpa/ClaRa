# SUPERFÍCIE DE RESPOSTA COM A ClaRa
# x========================================================================x
# Que combinação de dois preditores acompanha a maior, ou a menor, resposta?
#   A. Solha, temperatura e salinidade: há curva, mas o ponto é uma sela.
#   B. Solha, oxigênio e profundidade: o máximo calculado fica fora dos dados.
#   C. Truta, ração e tamanho: a curva não é necessária.
#   D. Camarão, comprimento e cefalotórax: repetições e quadro mal coberto.
# Nenhum dos quatro tem um ponto ótimo para relatar, e isso é comum: o cálculo
# devolve um ponto sempre; os dados, nem sempre.
# As fontes estão na ajuda de cada conjunto, como em ?solha_baltico_2008_t4.
# Rode a partir da raiz do projeto (abrindo o ClaRa.Rproj ou com Rscript):
#   Rscript exemplos/superficie_de_resposta.R

# 1. Preparar o ambiente ---------------------------------------------------
library(dplyr)
library(ggplot2)
library(clara)

# 2. Solha, temperatura e salinidade: a sela ----------------------------------
solha <- carregar_dados("solha_baltico_2008_t4")

sela <- solha |>
  modelar_superficie(resposta        = log_cpue_g,
                     preditores      = c(temperatura_fundo_c, salinidade),
                     rotulo_resposta = "ln(CPUE)",
                     rotulos         = c(temperatura_fundo_c = "Temperatura do fundo (°C)",
                                         salinidade          = "Salinidade"),
                     confianca       = 0.95)

sela

grafico_sela <- sela |>
  grafico_contornos()

grafico_sela

sela |>
  grafico_residuos()

sela |>
  medir_efeito()

sela |>
  escrever_resultados()

# 3. Solha, oxigênio e profundidade: o ponto fora dos dados --------------------
fora <- solha |>
  modelar_superficie(resposta   = log_cpue_g,
                     preditores = c(oxigenio_dissolvido_mg_l, profundidade_m))

# Um a um, nenhum termo de segunda ordem parece contar; juntos, contam.
fora$coeficientes
fora$testes

# O máximo cairia em 10,7 mg/L, e o maior oxigênio medido foi 8,1.
fora$ponto
escrever_resultados(fora)$ponto

# 4. Truta: a curva não é necessária -------------------------------------------
# A temperatura mudou junto com a ração, e os peixes dividiram tanques: os p
# daqui são otimistas. Mesmo assim, não há evidência de curva.
truta <- carregar_dados("truta_riacho_crescimento") |>
  modelar_superficie(resposta   = crescimento_especifico_pct_dia,
                     preditores = c(racao_g, massa_inicial_g))

escrever_resultados(truta)$curva
escrever_resultados(truta)$ponto

# 5. Camarão: as repetições e o que fica em branco -----------------------------
# Cada linha é um camarão: dois com as mesmas medidas são mesmo dois animais, e
# a falta de ajuste se testa.
camarao <- carregar_dados("camarao_vannamei_biometria") |>
  modelar_superficie(resposta                = peso_g,
                     preditores              = c(comprimento_cm, cefalotorax_cm),
                     rotulo_resposta         = "Peso (g)",
                     rotulos                 = c(comprimento_cm = "Comprimento (cm)",
                                                 cefalotorax_cm = "Cefalotórax (cm)"),
                     avaliar_falta_de_ajuste = TRUE)

camarao$falta_de_ajuste

grafico_camarao <- camarao |>
  grafico_contornos()

grafico_camarao

# 6. Guardar as figuras -------------------------------------------------------
salvar_figuras(superficie_solha   = grafico_sela,
               superficie_camarao = grafico_camarao,
               pasta   = "exemplos/figuras",
               largura = 16,
               altura  = 11)
