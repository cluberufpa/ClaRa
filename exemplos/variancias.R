# COMPARAR VARIÂNCIAS COM A ClaRa
# x========================================================================x
# Quando a pergunta é a variação, e não a média. Quatro casos do catálogo:
#   A. a captura por viagem varia mais no período chuvoso que no seco?
#      (captura_pescada_amarela: dados normais, conclui o teste F)
#   B. o peso dos camarões varia mais na fazenda que no viveiro?
#      (camarao_vannamei_biometria: sem normalidade e com médias muito
#      diferentes, os dois cuidados desta análise)
#   C. a taxa de crescimento varia mais numa ração que na outra?
#      (artemia_racao: sem diferença, mas com pouca precisão)
#   D. a massa das fêmeas de Adelie varia mais ou menos que um DP de 300 g?
#      (pinguins: uma variância; o 300 é só ilustração)
# Rode a partir da raiz do projeto (abrindo o ClaRa.Rproj ou com Rscript):
#   Rscript exemplos/variancias.R
#
# Se o que você quer comparar são as médias, não comece por aqui: a variância
# é então um pressuposto, que comparar_medias() já confere.

# 1. Preparar o ambiente ---------------------------------------------------
library(dplyr)
library(ggplot2)
library(clara)

# 2. Duas variâncias, com dados normais: o teste F -------------------------
# As viagens são das mesmas 7 embarcações: não são de todo independentes, e o
# p deve ser lido com essa ressalva.
capturas <- carregar_dados("captura_pescada_amarela")

resultado <- capturas |>
  comparar_variancias(resposta        = peso_balanca,
                      grupos          = periodo_sazonal,
                      normalidade     = TRUE,          # conclui o F
                      alternativa     = "bilateral",   # "maior" ou "menor"
                      rotulo_resposta = "Captura por viagem (kg)",
                      rotulo_grupos   = "Período",
                      confianca       = 0.95)

resultado

# Os dois caminhos: o que supõe distribuição normal e o que não supõe.
resultado$caminhos

resultado |>
  medir_efeito()

textos <- resultado |>
  escrever_resultados(casas = 0)
textos

grafico_capturas <- resultado |>
  grafico_boxplot()
grafico_capturas

resultado |>
  grafico_qq()

# 3. Sem normalidade e com médias muito diferentes -------------------------
camaroes <- carregar_dados("camarao_vannamei_biometria")

pesos <- camaroes |>
  comparar_variancias(resposta        = peso_g,
                      grupos          = origem,
                      normalidade     = FALSE,         # conclui o Levene
                      rotulo_resposta = "Peso (g)",
                      rotulo_grupos   = "Origem")
pesos

# O DP da fazenda é quase quatro vezes o do viveiro, mas os camarões dela são
# mais de três vezes mais pesados. O CV compara a variação relativa.
textos_pesos <- pesos |>
  escrever_resultados()
textos_pesos$cv

grafico_camaroes <- pesos |>
  grafico_boxplot()
grafico_camaroes

# A variação relativa também se testa: a variância do logaritmo.
relativa <- camaroes |>
  mutate(log_peso = log(peso_g)) |>
  comparar_variancias(resposta    = log_peso,
                      grupos      = origem,
                      normalidade = FALSE)
relativa$teste

# 4. Sem evidência não é prova de igualdade --------------------------------
crescimento <- carregar_dados("artemia_racao") |>
  comparar_variancias(resposta        = taxa_crescimento_mg_dia,
                      grupos          = racao,
                      rotulo_resposta = "Taxa de crescimento (mg/dia)",
                      rotulo_grupos   = "Ração",
                      normalidade     = TRUE)

textos_crescimento <- crescimento |>
  escrever_resultados()
textos_crescimento$precisao

# 5. Uma variância contra um valor de referência ---------------------------
# O valor viria de uma norma ou da literatura. Aqui, 300 g é só ilustração.
femeas <- carregar_dados("pinguins") |>
  filter(especie == "Adelie", sexo == "fêmea")

massa <- femeas |>
  comparar_variancias(resposta        = massa_g,
                      dp_referencia   = 300,
                      rotulo_resposta = "Massa (g)",
                      normalidade     = TRUE)
massa

grafico_massa <- massa |>
  grafico_boxplot()
grafico_massa

# 6. Guardar as figuras ----------------------------------------------------
salvar_figuras(variancias_capturas = grafico_capturas,
               variancias_camaroes = grafico_camaroes,
               variancias_massa    = grafico_massa,
               pasta               = "exemplos/figuras",
               largura             = 16,
               altura              = 11)
