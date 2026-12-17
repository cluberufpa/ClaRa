# REGRESSÃO LOGÍSTICA COM A ClaRa: MATURIDADE DO CABEZON
# x========================================================================x
# Pergunta: a probabilidade de uma fêmea de cabezon estar madura muda com o
# comprimento? Com que comprimento metade das fêmeas já está madura (L50)?
# Dados: 525 fêmeas de Scorpaenichthys marmoratus do Oregon, com a
# maturidade avaliada por histologia (Hannah, Blume e Thompson, 2009), lidas
# do pacote FSAdata por carregar_dados().
# Rode a partir da raiz do projeto (abrindo o ClaRa.Rproj ou com Rscript):
#   Rscript exemplos/logistica_cabezon.R

# 1. Preparar o ambiente ---------------------------------------------------
library(dplyr)
library(ggplot2)
library(clara)

# 2. Ler os dados ----------------------------------------------------------
cabezon_bruto <- carregar_dados("cabezon_maturidade")

glimpse(cabezon_bruto)
count(cabezon_bruto, maturidade)

# 3. Preparar a base -------------------------------------------------------
# A regressão logística usa uma resposta com duas categorias. As três
# fêmeas de maturidade desconhecida saem aqui, de propósito e à vista: elas
# não são imaturas nem maduras.
cabezon <- cabezon_bruto |>
  filter(maturidade != "desconhecida")

# 4. Ajustar a curva -------------------------------------------------------
# O evento (a categoria que vale 1) vai escrito: aqui, estar madura. Com
# probabilidades = c(0.5, 0.95) e nome_pontos = "L", a ClaRa estima o L50 e
# o L95, o comprimento em que 50% e 95% das fêmeas estão maduras.
resultado <- cabezon |>
  prever_ocorrencia(resposta        = maturidade,
                    preditor        = comprimento_total_cm,
                    evento          = "madura",
                    rotulo_evento   = "estar madura",
                    rotulo_preditor = "Comprimento total (cm)",
                    probabilidades  = c(0.5, 0.95),
                    nome_pontos     = "L",
                    confianca       = 0.95)

resultado

# 5. Medir o tamanho do efeito ---------------------------------------------
# A razão de chances (por centímetro) e a área sob a curva ROC.
resultado |>
  medir_efeito()

# 6. Tabelas ---------------------------------------------------------------
# Os coeficientes, com a razão de chances, e os pontos da curva (L50, L95).
textos <- resultado |>
  escrever_resultados(casas = 1)

resultado |>
  exibir_teste(nota = textos$nota_tabela,
               tema = "cinza")

resultado |>
  exibir_resumo(casas = 1,
                nota  = textos$nota_pontos,
                tema  = "cinza")

# 7. Mostrar a curva num gráfico -------------------------------------------
# A figura que vai para o artigo: todas as escolhas escritas. Os círculos
# (proporção de maduras em cada classe de comprimento) são a melhor
# conferência da curva: eles devem acompanhá-la.
grafico_principal <- resultado |>
  grafico_probabilidade(explicacao          = TRUE,     # FALSE tira a explicação do topo
                        mostrar_faixa       = TRUE,
                        mostrar_observacoes = TRUE,
                        mostrar_proporcoes  = TRUE,
                        classes             = 10,
                        mostrar_pontos      = TRUE,     # o tracejado do L50 e do L95
                        casas               = 1,
                        tamanho_texto       = 12,
                        fonte               = "sans")   # "sans" (Arial) ou "serif" (Times)

grafico_principal

# 8. Conferir os resíduos --------------------------------------------------
# Resíduos agrupados: o resíduo médio de cada classe de probabilidade
# prevista deve ficar perto do zero e entre as linhas cinza.
grafico_residuos_curva <- resultado |>
  grafico_residuos()

grafico_residuos_curva

# 9. Ver o código R por trás da ClaRa --------------------------------------
# Com mostrar_codigo = TRUE, a função imprime o código e depois o resultado.
cabezon |>
  prever_ocorrencia(resposta       = maturidade,
                    preditor       = comprimento_total_cm,
                    evento         = "madura",
                    mostrar_codigo = TRUE)

# 10. Escrever os resultados -----------------------------------------------
# As frases saem do resultado: se os dados mudam, o texto muda junto.
# No Quarto, cada frase entra no parágrafo com `r textos$pontos`.
textos

# 11. Guardar as figuras ---------------------------------------------------
# O nome antes do = vira o nome do arquivo: logistica_cabezon_curva.png...
salvar_figuras(logistica_cabezon_curva    = grafico_principal,
               logistica_cabezon_residuos = grafico_residuos_curva,
               pasta                      = "exemplos/figuras",
               largura                    = 18,
               altura                     = 12)
