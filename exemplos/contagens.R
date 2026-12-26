# CONTAGENS COM A ClaRa
# x========================================================================x
# Quando a resposta é uma contagem (0, 1, 2, ...). Quatro casos do catálogo:
#   A. a riqueza de espécies nos recifes de ostras muda com a estação?
#      (recifes_ostras_heatmap: o Poisson cabe)
#   B. o número de parasitos difere entre duas espécies de molinésia?
#      (molinesias_parasitos: a família muda a conclusão)
#   C. a captura de larvas por hora difere entre os locais?
#      (larvas_peixes_captura: contagem com esforço)
#   D. a remoção dos ovos mortos aumenta a eclosão?
#      (salvelino_formalina_remocao: total conhecido, contagem ou proporção?)
# Rode a partir da raiz do projeto (abrindo o ClaRa.Rproj ou com Rscript):
#   Rscript exemplos/contagens.R
#
# A CPUE não é contagem: é uma divisão. Use a contagem bruta em resposta e as
# horas em esforco.

# 1. Preparar o ambiente ---------------------------------------------------
library(dplyr)
library(ggplot2)
library(clara)

# 2. Quando o Poisson cabe -------------------------------------------------
# Os levantamentos repetem os mesmos recifes: leia o p com essa ressalva.
recifes <- carregar_dados("recifes_ostras_heatmap")

resultado <- recifes |>
  relacionar_variaveis(resposta        = riqueza_especies_zona,
                       preditor        = estacao,
                       familia         = "poisson",
                       rotulo_resposta = "Riqueza de espécies",
                       rotulo_preditor = "Estação",
                       confianca       = 0.95)

resultado

resultado |>
  medir_efeito()

textos <- resultado |>
  escrever_resultados()
textos

grafico_recifes <- resultado |>
  grafico_medias()
grafico_recifes

# 3. Quando a família muda a conclusão -------------------------------------
# As contagens de parasitos variam 85 vezes mais do que o Poisson espera. Com
# ele, as espécies "diferem" (p < 0,001); com a binomial negativa, não há
# evidência disso (p = 0,232).
molinesias <- carregar_dados("molinesias_parasitos")

parasitos <- molinesias |>
  relacionar_variaveis(resposta        = parasitos_total_n,
                       preditor        = especie,
                       familia         = "binomial_negativa",
                       ajustar_por     = local,      # desconta o local
                       rotulo_resposta = "Parasitos por peixe",
                       rotulo_preditor = "Espécie",
                       rotulo_ajuste   = "Local",
                       confianca       = 0.95)

parasitos

# A conclusão nas duas famílias, lado a lado.
parasitos$caminhos
escrever_resultados(parasitos)$caminhos

# Muitos zeros não são excesso de zeros: 31 observados, 31 esperados.
parasitos$zeros

parasitos |>
  grafico_residuos()

# 4. Contagem com esforço --------------------------------------------------
# As horas de coleta mudam de um evento para outro: o modelo compara larvas
# por hora, sem dividir a contagem.
larvas <- carregar_dados("larvas_peixes_captura")

captura <- larvas |>
  relacionar_variaveis(resposta        = numero_larvas,
                       preditor        = local,
                       familia         = "binomial_negativa",
                       esforco         = esforco_h,
                       ajustar_por     = estacao,
                       rotulo_resposta = "Larvas",
                       rotulo_preditor = "Local",
                       rotulo_esforco  = "hora",
                       rotulo_ajuste   = "Estação",
                       confianca       = 0.95)

captura
captura$pares

grafico_captura <- captura |>
  grafico_medias()
grafico_captura

# 5. Contagem ou proporção? ------------------------------------------------
# O total de ovos é conhecido, e nenhuma eclosão passa dele: a pergunta também
# é sobre uma proporção. A eclosão foi baixa (menos de 13% em cada unidade), e
# por isso as duas contas dão quase o mesmo.
ovos <- carregar_dados("salvelino_formalina_remocao")

eclosao <- ovos |>
  relacionar_variaveis(resposta        = ovos_eclodidos,
                       preditor        = remocao_semanal,
                       familia         = "binomial_negativa",
                       esforco         = ovos_iniciais,
                       ajustar_por     = formalina,
                       rotulo_resposta = "Ovos eclodidos",
                       rotulo_preditor = "Remoção semanal",
                       rotulo_esforco  = "ovo incubado",
                       rotulo_ajuste   = "Formalina",
                       confianca       = 0.95)

eclosao
escrever_resultados(eclosao)$alerta

# A proporção em cada unidade experimental, comparada pela ANOVA.
ovos |>
  mutate(eclosao_pct = 100 * ovos_eclodidos / ovos_iniciais) |>
  comparar_fatores(resposta = eclosao_pct,
                   fator_a  = formalina,
                   fator_b  = remocao_semanal)

# 6. Guardar as figuras ----------------------------------------------------
salvar_figuras(contagens_recifes = grafico_recifes,
               contagens_larvas  = grafico_captura,
               pasta             = "exemplos/figuras",
               largura           = 16,
               altura            = 11)
