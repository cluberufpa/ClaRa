# PARCELAS SUBDIVIDIDAS COM A ClaRa
# x========================================================================x
# Um fator foi aplicado ao tanque inteiro (a parcela), e o outro, às partes
# dele (as subparcelas). Que erro testa cada fator?
#   A. Recifes de ostras (recifes_ostras_heatmap), verão de 2021: a riqueza de
#      espécies em três sítios e três zonas de cada recife. O recife é a
#      parcela, e está num sítio só. Há interação.
#   B. Os mesmos recifes no inverno de 2020, em dois sítios: sem interação.
#   C. barragem (enobieta_baci): a riqueza de táxons em oito locais, quatro de
#      controle e quatro a jusante, em três períodos. Aqui se vê o engano de
#      usar um erro só.
# Nenhum destes estudos sorteou as subparcelas, e nenhum tem blocos: as zonas
# de um recife e os períodos de um local não se sorteiam. A conta dos dois erros
# é a mesma, mas é preciso conferir a esfericidade. Num experimento com blocos,
# acrescente blocos = à chamada.
# A fonte de cada conjunto está na ajuda dele: ?recifes_ostras_heatmap.
# Rode a partir da raiz do projeto (abrindo o ClaRa.Rproj ou com Rscript):
#   Rscript exemplos/parcelas_subdivididas.R

# 1. Preparar o ambiente ---------------------------------------------------
library(dplyr)
library(ggplot2)
library(clara)

recifes <- carregar_dados("recifes_ostras_heatmap")
locais  <- carregar_dados("enobieta_baci")

# 2. Com interação ---------------------------------------------------------
# parcela diz de que recife é cada linha; fator_a é o do recife inteiro.
verao <- recifes |>
  filter(estacao == "verão", ano == 2021) |>
  comparar_fatores(resposta        = riqueza_especies_zona,
                   fator_a         = sitio,
                   fator_b         = zona_recife,
                   parcela         = id_recife,
                   rotulo_resposta = "Riqueza de espécies",
                   rotulo_fator_a  = "Sítio",
                   rotulo_fator_b  = "Zona",
                   rotulo_parcela  = "Recife",
                   confianca       = 0.95)

verao

# Os recifes que não tinham as três zonas contadas ficaram de fora.
verao$incompletas

# Os dois erros. O sítio se compara com o primeiro, que é o maior.
verao$erros

grafico_verao <- verao |>
  grafico_interacao()

grafico_verao

# Um painel para cada erro.
grafico_verao_residuos <- verao |>
  grafico_residuos()

grafico_verao_residuos

verao |>
  grafico_qq()

verao |>
  medir_efeito()

textos <- verao |>
  escrever_resultados()
textos

verao |>
  exibir_teste(nota = textos$nota_anova, tema = "cinza")

verao |>
  exibir_resumo(nota = textos$nota_tabela, tema = "cinza")

# 3. Sem interação ---------------------------------------------------------
# O sítio OP-CR não tem a zona do centro neste levantamento, e sai.
inverno <- recifes |>
  filter(estacao == "inverno", ano == 2020, sitio != "OP-CR") |>
  comparar_fatores(resposta        = riqueza_especies_zona,
                   fator_a         = sitio,
                   fator_b         = zona_recife,
                   parcela         = id_recife,
                   rotulo_resposta = "Riqueza de espécies",
                   rotulo_fator_a  = "Sítio",
                   rotulo_fator_b  = "Zona",
                   rotulo_parcela  = "Recife")

inverno

# 4. O engano do erro único ------------------------------------------------
# Primeiro, um valor por local e período: a média das amostras do fundo.
barragem <- locais |>
  filter(baci_elegivel) |>
  group_by(local_id, condicao, periodo) |>
  summarise(riqueza = mean(riqueza_taxons), .groups = "drop") |>
  comparar_fatores(resposta        = riqueza,
                   fator_a         = condicao,
                   fator_b         = periodo,
                   parcela         = local_id,
                   rotulo_resposta = "Riqueza de táxons",
                   rotulo_fator_a  = "Condição",
                   rotulo_fator_b  = "Período",
                   rotulo_parcela  = "Local")

# Com dois erros, a condição tem p = 0,104. Com um erro só, teria p = 0,024: um
# efeito que os oito locais não sustentam.
barragem$caminhos

escrever_resultados(barragem)$erro_unico

grafico_barragem <- barragem |>
  grafico_interacao()

grafico_barragem

# 5. Guardar as figuras ----------------------------------------------------
salvar_figuras(parcelas_recifes          = grafico_verao,
               parcelas_recifes_residuos = grafico_verao_residuos,
               parcelas_barragem         = grafico_barragem,
               pasta                     = "exemplos/figuras",
               largura                   = 16,
               altura                    = 11)
