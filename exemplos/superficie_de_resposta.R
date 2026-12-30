# SUPERFÍCIE DE RESPOSTA COM A ClaRa
# x========================================================================x
# Que combinação de dois preditores acompanha a maior, ou a menor, resposta?
#   A. Artêmia, luz e temperatura: um experimento com níveis planejados.
#   B. Solha, temperatura e salinidade: há curva, mas o ponto é uma sela.
#   C. Solha, oxigênio e profundidade: o máximo calculado fica fora dos dados.
#   D. Truta, ração e tamanho: a curva não é necessária.
#   E. Camarão, comprimento e cefalotórax: repetições e quadro mal coberto.
# Nenhum dos cinco tem um ponto ótimo para relatar, e isso é comum: o cálculo
# devolve um ponto sempre; os dados, nem sempre.
# As fontes estão na ajuda de cada conjunto, como em ?solha_baltico_2008_t4.
# Rode a partir da raiz do projeto (abrindo o ClaRa.Rproj ou com Rscript):
#   Rscript exemplos/superficie_de_resposta.R

# 1. Preparar o ambiente ---------------------------------------------------
library(dplyr)
library(ggplot2)
library(clara)

# 2. Artêmia: luz e temperatura na eclosão dos cistos --------------------------
artemia <- carregar_dados("artemia_eclosao")

# Os níveis foram planejados: 0, 12 e 24 h de luz; 22, 27 e 32 °C.
artemia |>
  count(fotoperiodo_h, temperatura_c)

# As repetições do centro ficaram no mesmo aquário: não são unidades separadas,
# e a falta de ajuste não se testa.
eclosao <- artemia |>
  modelar_superficie(resposta                = eclosao_pct,
                     preditores              = c(fotoperiodo_h, temperatura_c),
                     rotulo_resposta         = "Eclosão (%)",
                     rotulos                 = c(fotoperiodo_h = "Luz (horas por dia)",
                                                 temperatura_c = "Temperatura (°C)"),
                     avaliar_falta_de_ajuste = FALSE)

eclosao

grafico_artemia <- eclosao |>
  grafico_contornos()

grafico_artemia

# A mesma superfície em 3D. Mude giro e altura para olhar de outro lado.
eclosao |>
  grafico_superficie(giro = -40, altura = 20)

# O máximo calculado cai dentro dos dados, mas a incerteza dele sai da faixa:
# a luz não passa de 24 h, e a eclosão ainda subia.
eclosao$ponto
escrever_resultados(eclosao)$ponto

# 3. Solha, temperatura e salinidade: a sela ----------------------------------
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

# 4. Solha, oxigênio e profundidade: o ponto fora dos dados --------------------
fora <- solha |>
  modelar_superficie(resposta   = log_cpue_g,
                     preditores = c(oxigenio_dissolvido_mg_l, profundidade_m))

# Um a um, nenhum termo de segunda ordem parece contar; juntos, contam.
fora$coeficientes
fora$testes

# O máximo cairia em 10,7 mg/L, e o maior oxigênio medido foi 8,1.
fora$ponto
escrever_resultados(fora)$ponto

# 5. Truta: a curva não é necessária -------------------------------------------
# A temperatura mudou junto com a ração, e os peixes dividiram tanques: os p
# daqui são otimistas. Mesmo assim, não há evidência de curva.
truta <- carregar_dados("truta_riacho_crescimento") |>
  modelar_superficie(resposta   = crescimento_especifico_pct_dia,
                     preditores = c(racao_g, massa_inicial_g))

escrever_resultados(truta)$curva
escrever_resultados(truta)$ponto

# 6. Camarão: as repetições e o que fica em branco -----------------------------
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

# 7. Guardar as figuras -------------------------------------------------------
salvar_figuras(superficie_artemia = grafico_artemia,
               superficie_solha   = grafico_sela,
               superficie_camarao = grafico_camarao,
               pasta   = "exemplos/figuras",
               largura = 16,
               altura  = 11)
