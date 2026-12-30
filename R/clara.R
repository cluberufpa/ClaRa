# =============================================================================
#  ClaRa: o R escrito com clareza
# =============================================================================
#
#  Cada função da ClaRa responde a uma pergunta da pesquisa, em português.
#  Por trás de cada uma há uma "receita": código R comum, no estilo do
#  tidyverse. Com mostrar_codigo = TRUE, a função imprime a receita com os
#  nomes das suas colunas e depois a executa. O código mostrado é exatamente
#  o código que rodou.
#
#  No roteiro, carregue o pacote:
#
#      library(clara)
#
#  A pasta R/ tem um arquivo por pergunta da pesquisa. Quem quiser estudar
#  uma pergunta abre um arquivo só e encontra tudo dela (Ctrl+Shift+O mostra
#  o sumário):
#    clara_descricao.R .......... descrever_variaveis(): medidas e frequências
#    clara_medias.R ............. comparar_medias(), grafico_medias(),
#                                 grafico_boxplot(), grafico_pares()
#    clara_medias_subamostras.R . as subamostras: unidade =
#    clara_ancova.R ............. comparar_medias_ajustadas(),
#                                 grafico_retas_paralelas()
#    clara_medias_repetidas.R ... comparar_medidas_repetidas()
#    clara_fatores.R ............ comparar_fatores(), grafico_interacao()
#    clara_fatores_parcelas.R ... as parcelas subdivididas: parcela =
#    clara_medianas.R ........... comparar_medianas(), grafico_medianas()
#    clara_variancias.R ......... comparar_variancias(): uma e duas variâncias
#    clara_regressao.R .......... relacionar_variaveis(), grafico_reta()
#    clara_retas.R .............. uma reta por grupo: grupos =
#    clara_multipla.R ........... modelar_resposta(): vários preditores juntos
#    clara_superficie.R ......... modelar_superficie(), grafico_contornos(), grafico_superficie()
#    clara_correlacao.R ......... correlacionar(), grafico_dispersao()
#    clara_contagem.R ........... modelar_contagem(): Poisson e binomial negativa
#    clara_curvas.R ............. modelar_curva(): seis curvas com nome
#    clara_doses.R .............. modelar_doses(): polinômios ortogonais
#    clara_tendencia.R .......... modelar_tendencia(): a tendência no tempo
#    clara_logistica.R .......... prever_ocorrencia(), grafico_probabilidade()
#    clara_proporcoes.R ......... comparar_proporcoes(), grafico_proporcoes()
#    clara_proporcoes_pares.R ... o McNemar: antes = e depois =
#    clara_semelhancas.R ........ explorar_semelhancas() e
#                                 grafico_semelhancas()
#    clara_agrupamentos.R ....... formar_grupos() e
#                                 grafico_dendrograma()
#    clara_escalonamentos.R ..... a PCoA, o NMDS e as distâncias entre espécies
#    clara_perfis.R ............. comparar_perfis(): a PERMANOVA
#    clara_qualquer_analise.R ... medir_efeito(), escrever_resultados(),
#                                 grafico_residuos(), grafico_qq(),
#                                 salvar_tabelas(), salvar_figuras(),
#                                 registrar_ambiente()
#    clara_motor.R .............. ajuda() e as peças internas
#
#  A ordem de carga está no campo Collate do DESCRIPTION: o motor primeiro,
#  porque os outros usam as peças dele; depois "qualquer análise", com as
#  listas de receitas vazias; por fim cada pergunta, que acrescenta as suas
#  receitas a essas listas.
#
#  As colunas podem ser escritas sem aspas (peso_g) ou com aspas ("peso_g").
#  Para ver a lista de funções: ajuda(). Para uma delas: ajuda(comparar_medias)
#  ou ?comparar_medias.
# =============================================================================

#' ClaRa: o R escrito com clareza
#'
#' Cada função da ClaRa responde a uma pergunta da pesquisa, em português:
#' [comparar_medias()], [comparar_medianas()], [grafico_medias()],
#' [escrever_resultados()]. Por trás de cada uma há uma receita de R comum,
#' no estilo do tidyverse, que aparece com `mostrar_codigo = TRUE`: o código
#' mostrado é exatamente o código que rodou.
#'
#' Para ver a lista de funções, agrupadas por pergunta: [ajuda()].
#'
#' @keywords internal
#' @importFrom broom tidy
#' @importFrom car leveneTest
#' @importFrom cluster silhouette
#' @importFrom effectsize eta_squared
#' @importFrom emmeans emmeans
#' @importFrom flextable flextable
#' @importFrom ggrepel geom_label_repel geom_text_repel
#' @importFrom multcompView multcompLetters
#' @importFrom MASS glm.nb
#' @importFrom nlme lme
#' @importFrom pwr pwr.anova.test
#' @importFrom stringr str_wrap
#' @importFrom tidyr pivot_wider
#' @importFrom vegan adonis2
"_PACKAGE"

# Os pacotes acima são usados dentro das receitas, que são texto; o
# @importFrom os declara para o R CMD check saber que são usados.
