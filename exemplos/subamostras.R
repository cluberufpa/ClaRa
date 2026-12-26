# ANOVA COM SUBAMOSTRAS COM A ClaRa
# x========================================================================x
# Em cada local ou tanque foram medidas várias amostras ou peixes. Quem é a
# réplica: a amostra ou o local?
#   A. barragem (enobieta_baci), novembro de 2017: a riqueza de
#      táxons em quatro locais de controle e quatro a jusante da barragem
#      (impacto), com cinco amostras do fundo em cada local.
#   B. O mesmo estudo em novembro de 2020: a diversidade de Shannon. As médias
#      dos locais quase não variam, e o modelo misto estima essa variância em
#      zero.
#   C. Whitefish (whitefish_salinidade), dia 252: a osmolaridade do plasma em
#      três salinidades, com dois ou três peixes medidos em cada tanque.
# No estudo da barragem há uma barragem só: a análise compara os locais, e não
# prova que a barragem é a causa da diferença.
# A fonte de cada conjunto está na ajuda dele: ?enobieta_baci.
# Rode a partir da raiz do projeto (abrindo o ClaRa.Rproj ou com Rscript):
#   Rscript exemplos/subamostras.R

# 1. Preparar o ambiente ---------------------------------------------------
library(dplyr)
library(ggplot2)
library(clara)

locais <- carregar_dados("enobieta_baci")
peixes <- carregar_dados("whitefish_salinidade")

# 2. A réplica é o local ---------------------------------------------------
# unidade diz de que local é cada amostra. O teste usa uma média por local.
riqueza <- locais |>
  filter(campanha == "2017-11") |>
  comparar_medias(resposta        = riqueza_taxons,
                  grupos          = condicao,
                  unidade         = local_id,
                  rotulo_resposta = "Riqueza de táxons",
                  rotulo_grupos   = "Condição",
                  rotulo_unidade  = "Local",
                  confianca       = 0.95)

riqueza

# Os três caminhos lado a lado. Na última linha, as 40 amostras contam como 40
# réplicas, e aparece uma diferença que os oito locais não sustentam.
riqueza$caminhos

# Pontos grandes: a média de cada local; pequenos: as amostras.
grafico_riqueza <- riqueza |>
  grafico_medias()

grafico_riqueza

# Uma caixa por local: os locais da mesma condição variam muito entre si.
grafico_locais <- riqueza |>
  grafico_boxplot()

grafico_locais

riqueza |>
  grafico_residuos()

# A correlação intraclasse: quanto da variação está entre os locais.
riqueza |>
  medir_efeito()

textos <- riqueza |>
  escrever_resultados()
textos

riqueza |>
  exibir_teste(nota = textos$nota_anova, tema = "cinza")

riqueza |>
  exibir_resumo(nota = textos$nota_tabela, tema = "cinza")

# 3. Quando a variância entre os locais é estimada em zero -----------------
# O modelo misto passa a usar o erro das amostras; as médias, não.
diversidade <- locais |>
  filter(campanha == "2020-11") |>
  comparar_medias(resposta        = shannon,
                  grupos          = condicao,
                  unidade         = local_id,
                  rotulo_resposta = "Diversidade de Shannon",
                  rotulo_grupos   = "Condição",
                  rotulo_unidade  = "Local")

diversidade

diversidade |>
  grafico_pares()

# 4. Tanques com números diferentes de peixes ------------------------------
# Cada tanque vale um voto, com dois ou com três peixes medidos.
osmolaridade <- peixes |>
  filter(dia == 252) |>
  comparar_medias(resposta        = osmolaridade_total_mosm,
                  grupos          = salinidade_ppt,
                  unidade         = id_tanque,
                  rotulo_resposta = "Osmolaridade (mOsm)",
                  rotulo_grupos   = "Salinidade",
                  rotulo_unidade  = "Tanque")

osmolaridade

# A média e o número de peixes de cada tanque.
osmolaridade$unidades

# 5. Guardar as figuras ----------------------------------------------------
salvar_figuras(subamostras_riqueza = grafico_riqueza,
               subamostras_locais  = grafico_locais,
               pasta               = "exemplos/figuras",
               largura             = 16,
               altura              = 11)
