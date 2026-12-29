# MEDIDAS REPETIDAS E FRIEDMAN COM A ClaRa
# x========================================================================x
# O mesmo indivíduo foi medido em três ou mais condições. Alguma delas muda
# a resposta?
#   A. Esgana-gata (esgana_gata_ruido): a velocidade de cada peixe em quatro
#      ruídos visuais. A esfericidade falha, e a correção entra.
#   B. Percas (percas_hipoxia): o consumo de oxigênio em quatro saturações.
#      Três peixes não têm todas as medidas e saem da análise.
#   C. Tilápia (tilapia_sensorial): as notas que cada avaliador deu ao aroma
#      de três filés. São notas, com muitos empates: Friedman.
# A fonte de cada conjunto está na ajuda dele: ?esgana_gata_ruido.
# Rode a partir da raiz do projeto (abrindo o ClaRa.Rproj ou com Rscript):
#   Rscript exemplos/medidas_repetidas.R

# 1. Preparar o ambiente ---------------------------------------------------
library(dplyr)
library(tidyr)
library(ggplot2)
library(clara)

peixes   <- carregar_dados("esgana_gata_ruido")
percas   <- carregar_dados("percas_hipoxia")
tilapias <- carregar_dados("tilapia_sensorial")

# 2. Medidas repetidas com a correção: esgana-gata -------------------------
# individuo diz de quem é cada medida. esfericidade = FALSE corrige os graus
# de liberdade por Greenhouse-Geisser; é a escolha que nunca faz mal.
velocidade <- peixes |>
  comparar_medidas_repetidas(resposta        = velocidade_mm_s,
                             grupos          = ruido_visual,
                             individuo       = id_peixe,
                             esfericidade    = FALSE,
                             rotulo_resposta = "Velocidade (mm/s)",
                             rotulo_grupos   = "Ruído visual",
                             confianca       = 0.95)

velocidade

# Cada linha cinza é um peixe.
grafico_velocidade <- velocidade |>
  grafico_medias()

grafico_velocidade

velocidade |>
  grafico_pares()

velocidade |>
  grafico_residuos()

velocidade |>
  grafico_qq()

velocidade |>
  medir_efeito()

textos <- velocidade |>
  escrever_resultados()
textos

velocidade |>
  exibir_teste(nota = textos$nota_anova, tema = "cinza")

velocidade |>
  exibir_resumo(nota = textos$nota_tabela, tema = "cinza")

# 3. Indivíduos sem todas as medidas: percas -------------------------------
# A saturação caiu na mesma ordem para todos os peixes: o efeito dela se
# confunde com o do tempo no respirômetro.
consumo <- percas |>
  filter(grupo == "Aquecimento agudo a 23 °C",
         saturacao_ar_pct == 30 | saturacao_ar_pct == 50 |
           saturacao_ar_pct == 70 | saturacao_ar_pct == 90) |>
  comparar_medidas_repetidas(resposta        = consumo_o2_mg_kg_h,
                             grupos          = saturacao_ar_pct,
                             individuo       = id_peixe,
                             esfericidade    = TRUE,
                             rotulo_resposta = "Consumo de oxigênio (mg/kg/h)",
                             rotulo_grupos   = "Saturação do ar (%)")

consumo

# Quem saiu, e quantas medidas tinha.
consumo$incompletos

# 4. Friedman: as notas do aroma -------------------------------------------
# A planilha tem uma coluna por filé; empilhamos, para ficar uma nota por
# linha, com o avaliador ao lado.
aromas <- tilapias |>
  pivot_longer(cols         = c(aroma_controle, aroma_lippia, aroma_ocimum),
               names_to     = "file",
               names_prefix = "aroma_",
               values_to    = "aroma")

notas <- aromas |>
  comparar_medianas(resposta        = aroma,
                    grupos          = file,
                    individuo       = id_avaliador,
                    ajuste_p        = "holm",
                    rotulo_resposta = "Nota do aroma",
                    rotulo_grupos   = "Filé")

notas

grafico_notas <- notas |>
  grafico_medianas()

grafico_notas

# O W de Kendall: o quanto os avaliadores concordam na ordem dos filés.
notas |>
  medir_efeito()

notas |>
  escrever_resultados()

# 5. Guardar as figuras ----------------------------------------------------
salvar_figuras(repetidas_velocidade = grafico_velocidade,
               friedman_aroma       = grafico_notas,
               pasta                = "exemplos/figuras",
               largura              = 16,
               altura               = 11)
