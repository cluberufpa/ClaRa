# DUAS PROPORÇÕES E McNEMAR COM A ClaRa
# x========================================================================x
# Duas perguntas parecidas, com dados reais do catálogo da ClaRa:
#   A. grupos independentes: a proporção de lebistes com parasitos difere
#      entre fêmeas e machos? (lebistes_parasitos)
#   B. pares: a histologia e a PCR, feitas nas mesmas garoupas, encontram a
#      mesma proporção de positivos? (garoupa_pcr_histologia)
# A fonte de cada conjunto está na ajuda dele, como em ?lebistes_parasitos.
# Rode a partir da raiz do projeto (abrindo o ClaRa.Rproj ou com Rscript):
#   Rscript exemplos/duas_proporcoes.R

# 1. Preparar o ambiente ---------------------------------------------------
library(dplyr)
library(ggplot2)
library(clara)

# 2. Duas proporções: fêmeas e machos --------------------------------------
# Os juvenis ficam de fora: a pergunta é sobre os dois sexos.
lebistes <- carregar_dados("lebistes_parasitos") |>
  filter(sexo != "juvenil")

count(lebistes, sexo, presenca_parasito)

# presenca_parasito vale 0 ou 1; rotulo_evento dá nome ao 1 nos textos.
resultado <- lebistes |>
  comparar_proporcoes(resposta        = presenca_parasito,
                      grupos          = sexo,
                      evento          = 1,
                      teste           = "qui_quadrado",   # ou "exato"
                      alternativa     = "bilateral",      # "maior" ou "menor"
                      rotulo_resposta = "Parasitos",
                      rotulo_grupos   = "Sexo",
                      rotulo_evento   = "peixes parasitados",
                      confianca       = 0.95)

resultado

resultado |>
  medir_efeito()

textos <- resultado |>
  escrever_resultados()
textos

resultado |>
  exibir_teste(nota = textos$nota_teste,
               tema = "cinza")

grafico_lebistes <- resultado |>
  grafico_proporcoes()

grafico_lebistes

# 3. McNemar: dois exames nos mesmos peixes --------------------------------
# O estudo teve duas réplicas; cada uma se analisa separada. Aqui, a 1.
garoupas <- carregar_dados("garoupa_pcr_histologia") |>
  filter(replica == "1")

count(garoupas, histologia, pcr)

exames <- garoupas |>
  comparar_proporcoes(antes         = histologia,
                      depois        = pcr,
                      evento        = "positivo",
                      teste         = "qui_quadrado",     # "exato", com menos de 25 discordantes
                      alternativa   = "bilateral",        # "maior": mais em depois que em antes
                      rotulo_antes  = "Histologia",
                      rotulo_depois = "PCR",
                      rotulo_evento = "peixes positivos",
                      confianca     = 0.95)

exames

textos_exames <- exames |>
  escrever_resultados()
textos_exames

exames |>
  exibir_resumo(nota = textos_exames$nota_tabela,
                tema = "cinza")

grafico_exames <- exames |>
  grafico_proporcoes()

grafico_exames

# 4. Guardar as figuras ----------------------------------------------------
salvar_figuras(duas_proporcoes_lebistes = grafico_lebistes,
               duas_proporcoes_mcnemar  = grafico_exames,
               pasta                    = "exemplos/figuras",
               largura                  = 18,
               altura                   = 7)
