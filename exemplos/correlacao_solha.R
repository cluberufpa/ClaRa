# CORRELAÇÃO DE PEARSON E DE SPEARMAN COM A ClaRa
# x========================================================================x
# Duas perguntas com as mesmas estações de pesca do Mar Báltico, no fim de
# 2008 (solha_baltico_2008_t4):
#   A. Pearson: a temperatura do fundo acompanha a profundidade?
#   B. Spearman: a captura de solhas acompanha o oxigênio do fundo?
# Na correlação não há resposta nem preditor: as duas variáveis têm o mesmo
# papel, e o coeficiente não muda se elas trocam de lugar.
# A fonte do conjunto está na ajuda dele: ?solha_baltico_2008_t4.
# Rode a partir da raiz do projeto (abrindo o ClaRa.Rproj ou com Rscript):
#   Rscript exemplos/correlacao_solha.R

# 1. Preparar o ambiente ---------------------------------------------------
library(dplyr)
library(ggplot2)
library(clara)

solhas <- carregar_dados("solha_baltico_2008_t4")

# 2. Pearson: temperatura e profundidade -----------------------------------
# Duas medidas quase simétricas, com uma tendência perto de uma linha reta.
temperatura <- solhas |>
  relacionar_variaveis(variavel_x  = profundidade_m,
                       variavel_y  = temperatura_fundo_c,
                       correlacao  = "pearson",
                       alternativa = "bilateral",         # "maior" ou "menor"
                       rotulo_x    = "Profundidade (m)",
                       rotulo_y    = "Temperatura do fundo (°C)",
                       confianca   = 0.95)

temperatura

# A figura vem antes da conclusão: ela mostra o que o coeficiente esconde.
grafico_temperatura <- temperatura |>
  grafico_dispersao()

grafico_temperatura

temperatura |>
  grafico_qq()

temperatura |>
  medir_efeito()

textos <- temperatura |>
  escrever_resultados()
textos

temperatura |>
  exibir_teste(nota = textos$nota_tabela,
               tema = "cinza")

# 3. Spearman: captura e oxigênio ------------------------------------------
# A captura por unidade de esforço (CPUE) é muito assimétrica e tem várias estações com zero: o r
# fica abaixo do ρ, que usa só a ordem dos valores.
captura <- solhas |>
  relacionar_variaveis(variavel_x  = oxigenio_dissolvido_mg_l,
                       variavel_y  = cpue_g,
                       correlacao  = "spearman",
                       alternativa = "bilateral",
                       rotulo_x    = "Oxigênio dissolvido no fundo (mg/L)",
                       rotulo_y    = "CPUE de solha (g)",
                       confianca   = 0.95)

captura
captura$coeficientes

grafico_captura <- captura |>
  grafico_dispersao()

grafico_captura

textos_captura <- captura |>
  escrever_resultados()
textos_captura

captura |>
  exibir_resumo(tema = "cinza")

# 4. Guardar as figuras ----------------------------------------------------
salvar_figuras(correlacao_solha_pearson  = grafico_temperatura,
               correlacao_solha_spearman = grafico_captura,
               pasta                     = "exemplos/figuras",
               largura                   = 16,
               altura                    = 11)
