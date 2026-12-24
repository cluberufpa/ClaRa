# QUI-QUADRADO COM A ClaRa: FRAUDE NA VENDA DE ESPADARTE
# x========================================================================x
# Pergunta: a proporção de fraude na venda de espadarte (Xiphias gladius)
# muda com o local de venda? Dados: 47 amostras vendidas como "Albacora" em
# Santiago do Chile, identificadas por DNA (gene COI); a fraude é tubarão
# vendido como espadarte (Dufflocq, Larraín e Araneda, 2022, Food Control
# 133: 108607, Tabela 1).
# Rode a partir da raiz do projeto (abrindo o ClaRa.Rproj ou com Rscript):
#   Rscript exemplos/qui_quadrado_espadarte.R

# 1. Preparar o ambiente ---------------------------------------------------
library(dplyr)
library(ggplot2)
library(clara)

# 2. Montar os dados brutos ------------------------------------------------
# O artigo traz a tabela já contada. Aqui ela vira os dados brutos, uma
# linha por amostra, como sai da planilha de laboratório: a ClaRa monta a
# tabela de contingência a partir deles.
contagens_artigo <- tibble(
  local    = c("Mercado de peixe", "Mercado de peixe", "Feira livre", "Feira livre",
               "Supermercado"),
  situacao = c("correta", "fraude", "correta", "fraude", "correta"),
  amostras = c(19, 3, 19, 1, 5)
)

espadarte <- contagens_artigo |>
  tidyr::uncount(amostras) |>
  mutate(local    = factor(local, levels = c("Mercado de peixe", "Feira livre", "Supermercado")),
         situacao = factor(situacao, levels = c("fraude", "correta")))

count(espadarte, local, situacao)

# 3. Escolher o teste ------------------------------------------------------
# Com só 4 fraudes em 47 amostras, as frequências esperadas ficam pequenas
# demais para o qui-quadrado (a regra de Cochran, em $pressupostos). O teste
# vai escrito: aqui, o exato de Fisher, que não depende delas.
resultado <- espadarte |>
  comparar_proporcoes(resposta        = situacao,
                      grupos          = local,
                      teste           = "exato",
                      evento          = "fraude",
                      rotulo_resposta = "Situação da amostra",
                      rotulo_grupos   = "Local de venda",
                      confianca       = 0.95)

resultado

# Onde o qui-quadrado falharia: as esperadas de cada célula.
resultado$celulas

# 4. Medir o tamanho do efeito ---------------------------------------------
# O V de Cramér, com o intervalo de confiança.
resultado |>
  medir_efeito()

# 5. Tabelas ---------------------------------------------------------------
# O teste e a tabela de contingência como nas revistas: número de amostras,
# porcentagem dentro de cada local e o intervalo da proporção de fraude.
textos <- resultado |>
  escrever_resultados()

resultado |>
  exibir_teste(nota = textos$nota_teste,
               tema = "cinza")

resultado |>
  exibir_resumo(nota = textos$nota_tabela,
                tema = "cinza")

# 6. Mostrar as proporções num gráfico -------------------------------------
# A figura que vai para o artigo: a proporção de fraude de cada local, com
# o intervalo exato, e a do conjunto. Os intervalos largos mostram por que
# 47 amostras não bastam para comparar os locais.
grafico_principal <- resultado |>
  grafico_proporcoes(explicacao        = TRUE,     # FALSE tira a explicação do topo
                     mostrar_geral     = TRUE,
                     mostrar_contagens = TRUE,
                     casas             = 1,
                     tamanho_texto     = 12,
                     fonte             = "sans")   # "sans" (Arial) ou "serif" (Times)

grafico_principal

# 7. Ver o código R por trás da ClaRa --------------------------------------
# Com mostrar_codigo = TRUE, a função imprime o código e depois o resultado.
espadarte |>
  comparar_proporcoes(resposta       = situacao,
                      grupos         = local,
                      teste          = "exato",
                      mostrar_codigo = TRUE)

# 8. Escrever os resultados ------------------------------------------------
# As frases saem do resultado: se os dados mudam, o texto muda junto.
# No Quarto, cada frase entra no parágrafo com `r textos$proporcoes`.
textos

# 9. Guardar a figura ------------------------------------------------------
salvar_figuras(qui_quadrado_espadarte_proporcoes = grafico_principal,
               pasta                             = "exemplos/figuras",
               largura                           = 18,
               altura                            = 10)
