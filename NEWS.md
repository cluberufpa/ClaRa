# clara 0.47.0

- `grafico_superficie()`, nova: a superfície de resposta em 3D, com as curvas no chão, as observações e os seus resíduos. O lado e a altura de onde se olha vão em `giro` e `altura`. Como nos contornos, ela só aparece onde há dados, e o máximo ou o mínimo, quando se pode relatar. É feita com `persp()`, do próprio R: nenhum pacote a mais. A figura do artigo continua a ser `grafico_contornos()`.
- `salvar_figuras()` grava também essa figura.

- `cpue_tubarao`: a ficha agora diz a unidade da CPUE, kg/(dia·km), ou quilogramas de tubarão por dia no mar e por quilômetro de rede. Os números não mudaram.
- `cpue_tubarao`: MB, MC e SB são tipos de barco, e não três barcos. Cada linha é a média das viagens do mês. A ficha traz também os créditos (CEPNOR/ICMBio) e a referência.

# clara 0.46.0

Esta é a ClaRa da V1, a versão que a Trilha 1.0.0 usa.

- **Os nomes ficam.** As 47 funções e os argumentos delas não mudam mais de nome durante a V1. O roteiro que você escrever hoje continua valendo.
- **Os números são os mesmos** da 0.45.1. Nenhuma conta mudou.
- **Uma função para cada pergunta.** São 20 funções de análise, 15 de gráfico e 12 de apoio. Para ver a lista, rode `ajuda()`.
- **Três passos servem a quase tudo:** faça a análise, desenhe a figura e peça o texto com `escrever_resultados()`.
- **O R comum está sempre à vista.** Escreva `mostrar_codigo = TRUE` e veja o código que rodou por baixo.
- **Há 57 conjuntos de dados para treinar.** Veja a lista em `catalogo_dados` e abra um deles com `carregar_dados("nome")`.
- **Falta uma informação:** a ficha de `cpue_tubarao` ainda não diz a unidade da CPUE. Escreva só "CPUE" nos seus textos, sem supor a unidade.

# clara 0.45.1

- `grafico_proporcoes()` desenha a resposta com mais de oito categorias. Antes, contava as cores pelos grupos: nove espécies em três países davam erro na figura.

# clara 0.45.0

- `modelar_tendencia()` pede três anos completos (eram dois). Em séries simuladas sem tendência, com autocorrelação de 0,5, a análise acusava uma em 14% das vezes com dois anos, e em 5% a 10% com três.
- `medir_efeito()`: os limites de confiança do η², do ω² e do R² são calculados na própria receita, por `uniroot()`. O `effectsize` 1.0.3 os procura por aproximação e, em casos raros, parava antes: com F(5, 12) = 79,415, o limite de cima saía 0,962, abaixo do próprio η² (0,971); o certo é 0,985. Nos outros casos, os números são os mesmos.
- `modelar_superficie()`: a região de confiança do ponto ótimo é procurada também numa grade fina, em volta dele. Com erro muito pequeno, os limites saíam estreitos demais: em 200 ensaios simulados, continham o ótimo verdadeiro em menos de 12% das vezes; agora, em pelo menos 95%. O ponto não muda.
- `comparar_medias()` se dividiu, e fica com 19 argumentos no lugar de 23 (balanço da sessão 25 do plano da V1). As contas e os textos são os mesmos:
  - a ANCOVA é `comparar_medias_ajustadas()`, no lugar de `comparar_medias(covariavel = )`;
  - as medidas repetidas são `comparar_medidas_repetidas()`, no lugar de `comparar_medias(individuo = )`.
- As contagens são `modelar_contagem()`, no lugar de `relacionar_variaveis(familia = )`, que fica com 10 argumentos no lugar de 15. As contas e os textos são os mesmos.
- O nome de um grupo pode ter hífen ("Ração-1") em todas as análises. As comparações passam a se escrever "B - A" em todas elas; os números e as letras não mudam.
- `comparar_variancias()` pede `normalidade = ` sempre escrita, sem padrão: a escolha pode mudar a conclusão.
- O código de `mostrar_codigo = TRUE` roda com qualquer nome de base ou de resultado. Antes, um resultado chamado `teste` ou `modelo`, ou uma base chamada `amostra`, se misturava com as peças do código, e a função dava erro.
- Os mapas da PCA, da PCoA, do NMDS, dos agrupamentos e da PERMANOVA são `grafico_semelhancas()`, no lugar de `grafico_dispersao()`, que perde `eixos`, `setas` e `contorno`. No NMDS, `mostrar_stress` escreve o stress no canto. As figuras são as mesmas.

# clara 0.44.0

- Função nova, `modelar_tendencia()` (sessão 23C do plano da V1): num acompanhamento, a resposta aumenta ou diminui ao longo do tempo, descontada a época do ano, e quanto por ano?
  - O modelo é uma reta no tempo com o mês do ano e autocorrelação entre coletas vizinhas (`nlme::gls()`, AR(1)). Os graus de liberdade são corrigidos pela autocorrelação; `$caminhos` mostra o que daria ignorá-la.
  - `mudanca = ` vai sempre escrito: `"unidade"` ou `"porcentagem"` (a conta no logaritmo).
  - A conta é por mês: várias medidas do mês viram uma média. Mês sem dado fica sem dado, e a distância entre as coletas entra na conta. São precisos dois anos; com menos de cinco, a análise avisa.
  - `pontos = ` acompanha a média de vários pontos, descontado o nível de cada um; `$por_ponto` traz a tendência de cada um, sem teste entre elas.
  - Não há previsão.
- `grafico_dispersao()` desenha a série, os valores descontados do mês e a tendência.
- Exemplo novo: `exemplos/tendencia_no_tempo.R`.

# clara 0.43.0

- Função nova, `modelar_doses()` (sessão 20 do plano da V1): um fator com níveis numéricos (doses, densidades, temperaturas), por polinômios ortogonais, em DIC ou em blocos.
  - O efeito das doses sai dividido em linear, quadrático e cúbico, testados com o erro da ANOVA. Os coeficientes são calculados para as doses do experimento: servem espaços e repetições desiguais.
  - `grau = ` vai sempre escrito (0, 1, 2 ou 3); `$sugestao` diz o que os testes indicam, e `$falta_de_ajuste`, se a curva escolhida é simples demais.
  - A dose de máxima ou de mínima traz o intervalo de Fieller, e `$conclusao` diz se ela se relata: só com termo quadrático significativo e com o intervalo inteiro na faixa testada.
  - `unidade = ` usa a média de cada tanque quando há vários peixes por tanque.
- `grafico_dispersao()` desenha as unidades, a média de cada dose e a curva.
- Exemplo novo: `exemplos/polinomios_ortogonais.R`.
- Conjunto novo, `camarao_saponina` (D66): enzimas da hemolinfa do camarão em quatro doses de saponina de soja na dieta, com três tanques por dose (Kim, Lee e Han, 2026, CC BY 4.0).

# clara 0.42.0

- Função nova, `modelar_superficie()` (sessão 19 do plano da V1): a superfície de resposta, com dois preditores numéricos, os seus quadrados e a interação.
  - Os testes vêm em ordem: a superfície inteira, os três termos de segunda ordem juntos (a curva é necessária?), a interação e cada preditor inteiro.
  - `$ponto` traz o ponto estacionário, e `$conclusao` diz se ele se relata: só quando há curva, ele não é uma sela, está onde há dados e a sua região de confiança (Box e Hunter, 1954) também.
  - O ajuste usa os preditores de -1 a 1; os coeficientes saem nas duas escalas, e o ponto, na unidade original.
  - `avaliar_falta_de_ajuste = TRUE` compara a superfície com as médias das combinações repetidas. Não é o padrão: só quem fez a coleta sabe se as repetições são unidades separadas.
- Figura nova, `grafico_contornos()`: a superfície vista de cima, com os pontos medidos por cima e em branco onde não há dados.
- Exemplo novo: `exemplos/superficie_de_resposta.R`.
- Conjunto novo, `artemia_eclosao` (D65): eclosão de cistos de artêmia por luz, temperatura e salinidade, em 18 ensaios de um planejamento de Box-Behnken (Arun et al., 2017, CC BY 4.0).

# clara 0.41.0

- Função nova, `modelar_resposta()` (sessão 18 do plano da V1): a regressão linear múltipla, com dois ou mais preditores, numéricos ou de categorias.
  - `referencia = c(especie = "Adelie")` vai sempre escrita quando há um preditor de categorias.
  - `$preditores` traz o teste de cada um com os outros no modelo, o R² parcial e o VIF (nas categorias, o GVIF na mesma régua). O texto diz o que fazer quando o VIF é alto.
  - `$caminhos` põe lado a lado cada coeficiente com os outros preditores, sem eles, com o p robusto (HC3) e sem a linha de maior distância de Cook.
  - Não há seleção automática: `$comparacao` mostra o R² ajustado e o AIC do modelo sem cada preditor, e a escolha é de quem conhece o assunto.
  - São recusados, com a explicação: coluna constante, preditor que já está inteiro nos outros, categorias demais ou com menos de 3 observações, e poucas linhas para os coeficientes.
- `grafico_dispersao()` desenha um painel por preditor numérico, com os outros na média.
- Exemplo novo: `exemplos/regressao_multipla.R`.

# clara 0.40.0

Três funções novas, para cada chamada trazer só os argumentos da sua análise. As contas, as tabelas, as figuras e os textos não mudaram.

- `comparar_perfis(variaveis = , grupos = )`: a PERMANOVA, que saiu de `comparar_medias()`.
- `formar_grupos(variaveis = , metodo = "hierarquico")` ou `metodo = "kmeans"`: os agrupamentos, que saíram de `explorar_semelhancas()`. Ela fica com os mapas: `"pca"`, `"pcoa"` e `"nmds"`.
- `correlacionar(variavel_x = , variavel_y = , metodo = "pearson")` ou `metodo = "spearman"`: a correlação, que saiu de `relacionar_variaveis()`. O argumento `correlacao` passa a se chamar `metodo`.
- Os scripts escritos com as versões 0.26.0 a 0.39.0 precisam trocar o nome da função nessas três análises.

# clara 0.39.0

- Escalonamentos (sessão 17 do plano da V1), sem função nova: `explorar_semelhancas(metodo = "pcoa")`, o métrico, e `metodo = "nmds"`, o não métrico.
  - `distancia`, `dimensoes` e, conforme a distância, `padronizar` ou `transformar` vão sempre escritos.
  - A PCoA relata os autovalores negativos; com a euclidiana, dá o mesmo mapa da PCA. O NMDS traz o stress, com a leitura, e avisa quando não converge, quando há poucas observações e quando o stress perto de zero é um mapa degenerado.
  - `$caminhos` compara o mapa com o do outro método (Procrustes) e com outro número de dimensões. `grafico_residuos()` desenha a distância no mapa contra a medida.
- Distâncias novas: `"bray_curtis"`, com `transformar = "raiz"` ou `"nenhuma"`, e `"jaccard"`, só pela presença. Servem também ao agrupamento hierárquico, sem Ward e com a PCoA no mapa. Valores negativos, linhas só com zeros e variáveis padronizadas são recusados, com o que fazer.
- PERMANOVA em `comparar_medias(variaveis = , grupos = )`: os grupos diferem quando se olham todas as variáveis juntas?
  - `distancia`, `permutacoes` e `semente` vão sempre escritos.
  - A dispersão (`betadisper()`) é testada junto, e `$conclusao` junta as duas respostas: posição, espalhamento, as duas ou nenhuma.
  - `unidade = ` faz a média das subamostras e sorteia as unidades; `$caminhos` mostra ao lado a pseudorreplicação. Medidas repetidas, blocos e dois fatores ainda não entram.
  - Os pares trazem o p corrigido e o menor p que o par poderia ter: com 3 contra 3, ele não desce de 0,1.
- `grafico_dispersao()` ganha `contorno = `, que cerca os pontos de cada grupo; `grafico_boxplot()` desenha o espalhamento da PERMANOVA.
- `variaveis = starts_with("n_")` pega todas as colunas com o mesmo começo de nome.
- O pacote passa a usar o `vegan`.
- Exemplos novos: `exemplos/escalonamentos.R` e `exemplos/permanova.R`.

# clara 0.38.0

- Agrupamento por k-means (sessão 16 do plano da V1), sem função nova: `explorar_semelhancas(metodo = "kmeans")`.
  - `padronizar` e `numero_grupos` vão sempre escritos. A distância é a euclidiana, porque o centro é uma média: `distancia` e `ligacao` são recusadas, com a explicação.
  - São 50 começos, com a semente fixa. `$comecos` mostra em que solução cada um pararia sozinho, e os grupos são numerados da esquerda para a direita do mapa.
  - Quantos grupos: a mesma régua do hierárquico (a silhueta contra a de nuvens sem grupos), com as nuvens agrupadas pelo k-means. `$avaliacao` traz também a parte da variação que está entre os grupos, onde se vê o cotovelo; ele ajuda a ler e não decide. Com `numero_grupos = 1`, ninguém é dividido.
  - `$caminhos` compara com o agrupamento hierárquico de Ward e com a outra escala. As conferências avisam de grupos compridos, de tamanho ou espalhamento muito diferente e da observação que puxa o centro.
- `grafico_dispersao()` marca os centros do k-means com o número do grupo, e a legenda dos grupos formados diz quantas observações cada um tem.
- Exemplo novo: `exemplos/kmeans.R`.

# clara 0.37.0

- Agrupamento hierárquico (sessão 15 do plano da V1), em `explorar_semelhancas(metodo = "hierarquico")`.
  - `padronizar`, `distancia` (`"euclidiana"` ou `"manhattan"`), `ligacao` (`"ward"`, `"media"` ou `"completa"`) e `numero_grupos` vão sempre escritos. A ligação simples não entra, porque encadeia as observações.
  - O método sempre forma grupos. `$sugestao` compara a maior silhueta de 2 a 8 grupos com a de nuvens sorteadas com as mesmas correlações e sem grupo nenhum; se os dados não passam delas, ou de 0,25, sugere não cortar (`numero_grupos = 1`).
  - `grupo_conhecido = ` compara os grupos formados com um que já se conhece, como a espécie: a tabela dos dois e o índice de Rand ajustado. Não entra na conta e não é teste.
  - `$caminhos` refaz os grupos com as outras ligações e com a outra escala; `$perfil` traz as médias por grupo; os alertas apontam a observação isolada, o eixo de tamanho e a fronteira incerta.
- Função nova, `grafico_dendrograma()` (a sexta, aprovada pelo professor em 26/12/2026): a árvore, com os grupos em cores, o corte e uma faixa com o grupo conhecido. `nomes_por = ` escreve os nomes nas pontas.
- `grafico_dispersao()` desenha o mapa da PCA com as cores dos grupos formados.
- O pacote passa a usar o `cluster`, para a silhueta.
- Exemplo novo: `exemplos/agrupamentos.R`.

# clara 0.36.0

- Função nova, `explorar_semelhancas()` (sessão 14 do plano da V1; a quinta das cinco permitidas até ela): que observações se parecem, e que variáveis as separam? O primeiro método é a análise de componentes principais (`metodo = "pca"`).
  - `padronizar = TRUE` ou `FALSE` e `componentes = ` vão sempre escritos. `$caminhos` mostra a CP1 com e sem padronizar; `$retencao`, quantas componentes manteriam a análise paralela e a regra do autovalor maior que 1.
  - `$verificacoes` traz oito conferências: observações por variável, KMO, variáveis isoladas, colunas quase repetidas, variâncias muito diferentes, eixo geral (tamanho), soma fixa (porcentagens) e observação que domina o mapa. O alerta diz o que fazer em cada caso.
  - Só entram as linhas completas; as que saem são contadas por variável. Nada é estimado.
  - Um grupo não entra na conta: só colore os pontos. A PCA não testa diferenças, e `exibir_teste()`, `medir_efeito()` e os gráficos de resíduos dizem isso.
- `grafico_dispersao()` desenha o mapa da PCA, com os pontos e as setas das variáveis. `eixos = ` escolhe as componentes, e `setas = `, quantas variáveis aparecem (0 tira todas).
- `grafico_proporcoes()` desenha a variação explicada por componente, com a linha do acaso.
- O pacote passa a usar o `ggrepel`, para os nomes das variáveis não se cobrirem.
- Exemplo novo: `exemplos/pca.R`.

# clara 0.35.0

- Regressões de contagem (sessão 13 do plano da V1), sem função nova: em `relacionar_variaveis()`, o argumento `familia = "poisson"` ou `"binomial_negativa"` diz que a resposta é uma contagem.
  - A família vai sempre escrita. `$caminhos` e `textos$caminhos` mostram a conclusão nas duas, e `$familias` traz a dispersão, o θ, o AIC e o teste entre elas.
  - `esforco = ` recebe as horas, a área, o volume ou o total examinado, com o valor medido: as contagens viram taxas (offset). `rotulo_esforco = "hora"` dá o nome da unidade.
  - O preditor pode ser de categorias ou numérico. `ajustar_por = ` desconta mais uma variável, sem interação.
  - O teste é o da razão de verossimilhança; a razão de taxas sai com o intervalo e, com três ou mais categorias, com Tukey.
  - A variação e os zeros se conferem contra 1000 simulações do próprio modelo, e os resíduos são os quantílicos.
  - CPUE, medidas com decimais, resposta 0 e 1 e esforço zero dão erro, com o que fazer. Quando a contagem cabe inteira no esforço, o alerta lembra que a pergunta pode ser sobre uma proporção.
  - As figuras são `grafico_medias()`, com categorias, e `grafico_dispersao()`, com preditor numérico. O eixo vai em logaritmo quando poucas contagens são muito maiores que as outras.
- O pacote passa a usar o MASS, que já vem com o R.
- Exemplo novo: `exemplos/contagens.R`.

# clara 0.34.0

- Função nova, `comparar_variancias()` (sessão 12 do plano da V1; a quarta das cinco permitidas até ela): a variação, e não a média, é a pergunta.
  - Com `grupos = ` (dois grupos), o teste F, com a razão das variâncias e a dos desvios padrão e os seus intervalos. Com `dp_referencia = `, uma variância contra um valor de referência, pelo qui-quadrado; a referência é um desvio padrão, na unidade da medida.
  - `normalidade = TRUE` ou `FALSE`, escrito na chamada, escolhe o caminho que conclui. O F e o qui-quadrado dependem da distribuição normal, mesmo em amostras grandes; sem ela, valem o Levene centrado na mediana e o intervalo de Bonett. `$caminhos` mostra sempre os dois.
  - O resumo traz o coeficiente de variação (CV). Quando as médias são muito diferentes, `textos$cv` compara a variação relativa.
  - `medir_efeito()` traz a razão dos desvios padrão, a das variâncias e a dos CV. A figura é `grafico_boxplot()`, com a barra da média ± DP.
- Exemplo novo: `exemplos/variancias.R`.

# clara 0.33.0

- Parcelas subdivididas (sessão 11 do plano da V1), sem função nova: em `comparar_fatores()`, o argumento `parcela = ` diz de que parcela (tanque, viveiro, recife) é cada linha. O fator A é o da parcela inteira; o B, o das partes dela. `rotulo_parcela = ` dá o nome dela nas frases. Funciona com e sem `blocos = `.
  - São dois erros: o fator A se testa com o erro entre parcelas; o B e a interação, com o erro entre subparcelas. `$erros` traz os graus de liberdade, o quadrado médio e o CV de cada um.
  - O Tukey usa o erro certo em cada comparação, também no desdobramento: os níveis de A dentro de um nível de B, que estão em parcelas diferentes, vão com o erro combinado.
  - `$caminhos` põe lado a lado a conclusão (ANOVA com dois erros), a conferência (modelo misto) e o engano (o fatorial comum, com um erro só).
  - A parcela sem alguma das subparcelas sai inteira, é contada em `$amostra` e nomeada em `$incompletas` e nas frases. O modelo misto a aproveita.
  - A esfericidade entra nos pressupostos, com o p corrigido por Greenhouse-Geisser em `$esfericidade`: ela importa quando as partes não são sorteadas (períodos, zonas, profundidades).
  - `medir_efeito()` traz o η² parcial e o generalizado; `grafico_residuos()` e `grafico_qq()` têm um painel para cada erro.
  - Fatores trocados, código de parcela repetido, dados sem subparcelas e medida repetida dão erro, com o que fazer.
- `comparar_fatores()` aceita níveis com hífen no nome, como SY-PH.
- `grafico_interacao()`: com três ou mais linhas, as letras do desdobramento não se encostam mais.
- Exemplo novo: `exemplos/parcelas_subdivididas.R`.

# clara 0.32.0

- ANOVA com subamostras (sessão 10 do plano da V1), sem função nova: em `comparar_medias()`, o argumento `unidade = ` diz qual é a unidade independente (tanque, rio, praia) quando cada uma tem várias subamostras. `rotulo_unidade = ` dá o nome dela nas figuras e nas frases.
  - O teste é a ANOVA das médias por unidade, com Tukey: cada unidade vale um voto.
  - `$caminhos` põe lado a lado a conclusão (médias por unidade), a conferência (modelo misto, `nlme::lme()`) e o erro (cada subamostra como réplica, a pseudorreplicação). As frases dizem por que os números diferem e, se o modelo misto levar à conclusão contrária, mandam relatar os dois.
  - `$variancias` e `$cci` dizem quanto da variação está entre as unidades, com o intervalo da correlação intraclasse. Uma variância entre unidades estimada em zero sai como zero, e a frase lembra que a réplica continua a ser a unidade.
  - `grafico_medias()` mostra as subamostras de cada unidade em coluna, com a média da unidade por cima; `grafico_boxplot()` desenha uma caixa por unidade, num painel por grupo.
  - Unidade em mais de um grupo, grupo com uma unidade só e dados sem subamostras dão erro, com o que fazer.
- O pacote passa a usar o `nlme`, que já vem com o R.
- Exemplo novo: `exemplos/subamostras.R`.

# clara 0.31.0

- Medidas repetidas e Friedman (sessão 9 do plano da V1), sem função nova: o argumento `individuo = ` diz quem foi medido em três ou mais condições.
- `comparar_medias(resposta = , grupos = , individuo = )` faz a ANOVA de medidas repetidas:
  - `esfericidade = FALSE` (o padrão) corrige os graus de liberdade por Greenhouse-Geisser; `TRUE` supõe esfericidade. O teste de Mauchly entra nos pressupostos;
  - os pares vêm do teste t pareado com ajuste de Bonferroni, no p e no intervalo: cada par usa as suas próprias diferenças e não depende da esfericidade;
  - `medir_efeito()` traz o η² parcial e o η² generalizado.
- `comparar_medianas(resposta = , grupos = , individuo = )` faz o teste de Friedman, que serve também a blocos:
  - os pares comparam os postos médios (Dunn para medidas repetidas), com `ajuste_p`; a letra vai no posto médio;
  - `medir_efeito()` traz o W de Kendall.
- Nas duas, quem não tem todas as medidas sai inteiro, é contado em `$amostra` e nomeado em `$incompletos` e nas frases.
- `grafico_medias()` e `grafico_medianas()` ligam por uma linha as medidas do mesmo indivíduo.
- Exemplo novo: `exemplos/medidas_repetidas.R`.

# clara 0.30.0

- `relacionar_variaveis(resposta = , preditor = , grupos = )`: uma reta por grupo (sessão 8 do plano da V1), sem função nova. O resultado responde, em ordem:
  - as inclinações diferem? É o F da interação, em `$teste`, com as inclinações duas a duas pelo Tukey em `$pares` e as letras em `$retas`;
  - se não diferem, as alturas das retas diferem? Se sim, as retas são paralelas; se não, uma reta só basta.
- As frases dizem qual das três situações apareceu e o próximo passo: com retas paralelas, a ANCOVA (`comparar_medias(covariavel = )`), que as supõe; com inclinações diferentes, elas explicam por que a ANCOVA não cabe.
- `grafico_reta()` desenha cada reta só na faixa em que o grupo foi medido, com a equação e o R² na legenda. `medir_efeito()` traz o R² e o η² parcial.
- Uma inclinação pequena não sai mais como 0,00: ela ganha as casas de que precisa (0,0032), também na regressão com uma reta só.
- Exemplo novo: `exemplos/retas_por_grupo.R`.

# clara 0.29.0

- `modelar_curva()` ganhou quatro curvas (sessão 7 do plano da V1):
  - `curva = "exponencial"`: y = a × exp(b × x), pela reta do logaritmo da resposta. As frases dizem quanto a resposta muda, em %, a cada unidade do preditor, e em quanto tempo ela dobra ou cai à metade;
  - `curva = "logaritmica"`: y = a + b × ln(x), lida como a mudança da resposta cada vez que o preditor dobra;
  - `curva = "polinomial"`, com `grau = 2` ou `grau = 3` sempre escrito: `$teste` diz se o termo de maior grau melhora a curva e, com grau 2, `$vertice` traz o ponto de máximo ou de mínimo;
  - `curva = "logistica"`: o crescimento em S, com a assíntota, a taxa r e o ponto médio. Quando não se ajusta, a mensagem diz que parte do S falta nos dados.
- `grafico_dispersao()`: numa curva que desce, a equação vai para o canto direito, que fica livre.
- `exemplos/curvas_da_pesca.R` agora mostra as seis curvas.

# clara 0.28.0

- Função nova `modelar_curva()`: que curva descreve a relação? (sessão 6 do plano da V1). A curva é escrita na chamada:
  - `curva = "potencia"`: y = a × x^b, o peso em função do comprimento, ajustada pela reta dos logaritmos. Com `referencia = 3`, testa se o crescimento é isométrico. Traz o fator de correção para estimar a média;
  - `curva = "von_bertalanffy"`: o comprimento em função da idade, com Linf, k e t0, por `nls()`, com o ponto de partida achado sozinho e o intervalo de confiança pelo perfil de verossimilhança.
- Quando a curva de Von Bertalanffy não se ajusta, a mensagem diz o que falta nos dados (idades mais velhas, idades jovens...), no lugar do erro em inglês do R.
- `grafico_dispersao()` desenha também as curvas, com a faixa do intervalo de confiança (`mostrar_faixa`) e a equação no canto. `escrever_resultados()`, `exibir_teste()`, `exibir_resumo()`, `grafico_residuos()` e `grafico_qq()` servem às duas; `medir_efeito()` recusa, porque os parâmetros já dizem o tamanho do que se mediu.
- Exemplo novo: `exemplos/curvas_da_pesca.R`.

# clara 0.27.1

- McNemar: a nota da tabela dos pares não começa mais por um nome de coluna em minúscula ("Nas linhas, histologia; nas colunas, pcr").

# clara 0.27.0

- Função nova `descrever_variaveis()`: como são os dados, antes de qualquer teste (sessão 5 do plano da V1). Descreve uma ou várias variáveis, no conjunto ou em até dois grupos, e a medida é escrita na chamada:
  - `medida = "media"`: média, desvio padrão e coeficiente de variação; a ClaRa avisa quando a distribuição é muito assimétrica, mas não troca a medida;
  - `medida = "mediana"`: mediana e quartis;
  - `medida = "frequencias"`: contagem e porcentagem de cada categoria ou, com `amplitude_classe = 5`, de cada classe de uma medida; `acumulada = TRUE` traz as acumuladas.
- `$resumo` conta os valores que faltam em cada variável, e `$amostra`, as linhas sem grupo, que ficam de fora. `rotulos = c(massa_g = "Massa (g)")` dá nome às colunas nas tabelas, figuras e frases.
- As figuras são as que já existiam. `grafico_boxplot()` desenha as medidas, com um painel por variável e uma cor por nível do segundo grupo, e ganhou `titulo`, `explicacao`, `tamanho_texto` e `fonte`, que valem também para as médias e as medianas. `grafico_proporcoes()` desenha as frequências em barras ou, com classes, um histograma.
- `escrever_resultados()` e `exibir_resumo()` servem à descrição; `exibir_teste()`, `medir_efeito()`, `grafico_residuos()` e `grafico_qq()` recusam, porque não há teste.
- Correção em todas as tabelas (`exibir_teste()`, `exibir_resumo()` e `exibir_tabela()`): um *n* de mil ou mais saía com a vírgula de milhar do inglês (1,457), que em português se lê como decimal. Agora sai 1457. Os números com casas de `exibir_tabela()` também saem com a vírgula decimal.
- Exemplo novo: `exemplos/descricao_pinguins.R`.

# clara 0.26.0

- `relacionar_variaveis(variavel_x = , variavel_y = , correlacao = )`: a correlação de Pearson e a de Spearman (sessão 4 do plano da V1). O método é escrito na chamada, sem resposta nem preditor, com `alternativa`, `rotulo_x` e `rotulo_y`. O resultado traz:
  - `$teste`, com o coeficiente, o intervalo pela transformação z de Fisher (no Spearman, com o erro padrão de Bonett e Wright, 2000), a estatística e o p;
  - `$coeficientes`, o r e o ρ lado a lado; quando se afastam, as frases avisam que a relação pode ser curva ou ter pontos extremos;
  - `$resumo` de cada variável e `$pressupostos`: Shapiro-Wilk (Pearson) ou a conta dos empates (Spearman).
- Função nova `grafico_dispersao()`: a figura principal da correlação, com os pontos, uma linha tracejada que guia o olhar (reta no Pearson, curva suave no Spearman) e o coeficiente no canto.
- `medir_efeito()`, `escrever_resultados()`, `exibir_teste()` e `exibir_resumo()` servem às duas; `grafico_qq()`, ao Pearson, com um painel por variável.
- Exemplo novo: `exemplos/correlacao_solha.R`.

# clara 0.25.0

- `comparar_proporcoes()` com dois grupos, duas categorias e um `evento`: é o teste de duas proporções (sessão 3 do plano da V1). O resultado ganha `$diferenca`, a proporção do primeiro grupo menos a do segundo, com o intervalo de Newcombe, que vai também às frases e à tabela do teste, em pontos percentuais. Só nesse caso, entre grupos, `alternativa` aceita `"maior"` e `"menor"` (com `"qui_quadrado"` ou `"exato"`).
- `comparar_proporcoes(antes = , depois = )`: o McNemar, para duas medidas do mesmo indivíduo (antes e depois, ou dois exames), com `evento`, `rotulo_antes` e `rotulo_depois`. O teste é `"qui_quadrado"` (sem a correção de continuidade) ou `"exato"`, e a diferença é depois menos antes, com o intervalo de Bonett-Price. Traz ainda `$tabela`, `$pares` e, em `$pressupostos`, a conta dos pares discordantes (pelo menos 25 para o qui-quadrado).
- `medir_efeito()` dá o g de Cohen nos pares, com sinal e intervalo exato; as outras funções para qualquer análise servem às duas. `grafico_proporcoes()` liga as duas medidas por uma linha.
- Argumento novo `rotulo_evento`: dá nome ao evento nos textos e na figura quando a categoria é um código, como 1.
- Exemplo novo: `exemplos/duas_proporcoes.R`.

# clara 0.24.0

- `comparar_proporcoes(referencia = )`: uma proporção e aderência, sem grupos, no mesmo desenho do teste t de uma amostra (sessão 2 do plano da V1).
  - Um número só, `referencia = 0.5`, com o `evento`: o teste binomial exato de uma proporção, com `alternativa = "bilateral"`, `"maior"` ou `"menor"`. `$teste` traz a proporção, a referência, a diferença, o intervalo e o p.
  - Um número por categoria, `referencia = c("Fêmea" = 1, "Macho" = 1)`: a aderência (razão sexual 1:1, segregação 9:3:3:1). Razões, proporções e porcentagens valem do mesmo jeito. O teste é `"qui_quadrado"`, `"exato"` (duas categorias) ou `"monte_carlo"`, escrito na chamada; `$celulas` traz as esperadas e os resíduos, e `$pressupostos`, a regra de Cochran.
  - Na figura das duas, a porcentagem e a contagem ficam numa coluna à direita, longe da linha ou do losango da referência.
- `medir_efeito()` dá o h de Cohen (uma proporção) e o w de Cohen (aderência); `escrever_resultados()`, `exibir_teste()`, `exibir_resumo()` e `grafico_proporcoes()` servem às duas. Com duas categorias, as frases trazem a razão observada (1,62:1).
- Exemplo novo: `exemplos/razao_sexual_lagosta.R`.

# clara 0.23.1

- As notas das tabelas da regressão linear, da logística e das proporções não trazem mais os asteriscos do itálico (`*p*`): a nota da `flextable` não lê Markdown, e eles apareciam no Word e na tela. As frases do texto seguem com o itálico.

# clara 0.23.0

- `comparar_proporcoes()`: o qui-quadrado de independência, a pedido do professor (17/12/2026), para a Trilha exportar o qui-quadrado pela rota ClaRa. Pergunta: a proporção difere entre os grupos? A tabela de contingência nasce dos dados brutos (uma linha por observação) ou de uma tabela já contada (`frequencia = `). O teste é escrito na chamada, porque a ClaRa não escolhe sozinha: `"qui_quadrado"` (Pearson, sem a correção de Yates), `"exato"` (Fisher; Fisher-Freeman-Halton acima de 2 × 2) ou `"monte_carlo"` (100 000 tabelas, semente fixa). `evento = ` põe uma categoria em destaque nos textos e no gráfico. O resultado traz:
  - `$teste`, com o qui-quadrado de Pearson, os GL, o p e de onde ele veio;
  - `$tabela` (a tabela de contingência), `$proporcoes` e `$geral`, com o intervalo exato de Clopper-Pearson (o do `binom.test()`);
  - `$celulas`, com as esperadas e o resíduo padronizado ajustado; `$pressupostos`, com a regra de Cochran (no máximo 20% das esperadas abaixo de 5, nenhuma abaixo de 1).
- `grafico_proporcoes()`: a figura principal, com a proporção de cada grupo, o intervalo exato e a contagem escrita ("3 de 22"); com um evento, a proporção do conjunto ao fundo.
- `medir_efeito()` dá o V de Cramér com IC, lido pela convenção de Cohen com limites divididos pela raiz de k - 1; `escrever_resultados()` escreve a amostra, o teste, as proporções, o efeito, os resíduos, a regra de Cochran e um alerta de pouco poder quando a categoria mais rara tem menos de 10 observações; `exibir_teste()` e `exibir_resumo()` (a tabela de contingência com "n (%)" e o IC do evento) servem às proporções. `grafico_residuos()` e `grafico_qq()` recusam, apontando `$celulas`.
- Exemplo novo: `exemplos/qui_quadrado_espadarte.R` (Dufflocq et al., 2022).

# clara 0.22.1

- `exibir_teste()` da logística: B e EP saem com 4 casas, quaisquer que sejam as `casas` pedidas (que ficam para os pontos da curva). Com `casas = 1`, a inclinação por milímetro do comprimento (0,0335) saía 0,0, e o erro padrão também.

# clara 0.22.0

- `prever_ocorrencia()`: a regressão logística binária, a pedido do professor (16/12/2026), para a Trilha exportar a logística pela rota ClaRa. Pergunta: a chance de um evento muda com o preditor? O evento (a categoria que vale 1) é sempre escrito na chamada, como `evento = "madura"`; sem ele, a mensagem lista as categorias. O resultado traz:
  - `$coeficientes`, na escala do logito, com IC por perfil de verossimilhança, z e p de Wald e a razão de chances com o seu IC;
  - `$ajuste`, com o teste da razão de verossimilhança, os R² de McFadden e de Nagelkerke, a área sob a curva ROC (AUC) e o AIC;
  - `$pontos`, o valor do preditor em que a probabilidade chega a cada valor de `probabilidades` (0.5 dá o L50 da maturação), com erro padrão pelo método delta (o mesmo do `MASS::dose.p()`), IC e o aviso de extrapolação; `nome_pontos = "L"` dá L50 e L95;
  - `$pressupostos`: calibração (Hosmer-Lemeshow, com a tabela em `$calibracao`), forma da curva (Box-Tidwell, só com o preditor positivo) e eventos suficientes (10 na categoria mais rara); `$influencia`, como na regressão linear.
- `grafico_probabilidade()`: a figura principal, com a curva, a faixa de confiança, a proporção observada em classes do preditor, as observações em 0 e 1 e o tracejado do L50.
- `medir_efeito()` (razão de chances e AUC, com IC de Hanley e McNeil), `escrever_resultados()`, `exibir_teste()` (coeficientes com a razão de chances), `exibir_resumo()` (os pontos da curva) e `grafico_residuos()` (resíduos agrupados) servem à logística; `grafico_qq()` a recusa e aponta os resíduos agrupados.
- Novo roteiro: `exemplos/logistica_cabezon.R` (maturidade de fêmeas de cabezon, L50 e L95).

# clara 0.21.3

- `comparar_medias()` com `blocos =` (DBC) ou `linhas =` e `colunas =` (DQL): o Tukey passa a comparar as médias do modelo (`emmeans`), como no fatorial e na ANCOVA. Com o experimento completo, o resultado é o mesmo do `TukeyHSD()`; com parcela perdida, o `TukeyHSD()` comparava as médias simples, sem descontar o bloco que faltou, e agora a comparação é a justa. Os pares saem na ordem do `emmeans` (B-A, C-A, C-B...), com a mesma notação de antes.
- `resultado$amostra$equilibrado` diz se cada grupo aparece o mesmo número de vezes em cada bloco (ou em cada linha e coluna). Quando faltou parcela, a frase das comparações avisa que o teste comparou as médias ajustadas pelo modelo, que podem diferir das médias simples da tabela.

# clara 0.21.2

- Quando uma função de gráfico recebe o resultado de outra análise, a recusa agora aponta a figura certa desse resultado (`conferir_resultado()` com `figura_principal()`). Antes, várias apontavam a figura errada: `grafico_medias()` com o fatorial mandava usar `grafico_medianas()`; `grafico_reta()` e `grafico_medianas()` com o fatorial ou com a ANCOVA mandavam usar `grafico_medias()`, que também os recusa; e `grafico_pares()` com o Wilcoxon pareado falava das comparações de Dunn, que ele não tem.

# clara 0.21.1

- `grafico_interacao()`: as letras do desdobramento ficam todas na mesma altura, acima do ponto ou da haste mais alta, como em `grafico_medias()` e `grafico_medianas()`. Antes, elas ficavam logo acima da haste de cada média e, com muitas observações (os 993 caranguejos de `caranguejos_biometria`), se escondiam entre os pontos. A pedido do professor, para a aula de delineamento fatorial (15/12/2026).
- `grafico_pares()` com o resultado de `comparar_fatores()` dizia que as comparações eram de Dunn, das medianas; agora diz que, no fatorial, elas estão em `resultado$pares` e a figura é `grafico_interacao()`.

# clara 0.21.0

- `comparar_medianas()` ganha `antes =` e `depois =` (com `rotulo_antes` e `rotulo_depois`): o Wilcoxon pareado (dos postos sinalizados), a pedido do professor (15/12/2026), no mesmo desenho do teste t pareado, para a Trilha exportar o Wilcoxon pela rota ClaRa. A diferença de cada par é depois menos antes, e `alternativa = "maior"` quer dizer que os valores em depois tendem a ser maiores:
  - `$resumo` tem uma linha para cada medida e uma para a diferença (n, mediana, quartis e amplitude interquartil);
  - `$teste` traz o deslocamento (estimativa de Hodges-Lehmann das diferenças) com IC, V e p; o p é exato sem empates nem zeros e com menos de 50 pares;
  - `$pressupostos`, a simetria das diferenças pelo coeficiente de assimetria (acima de 1, sem o sinal, o teste compara a distribuição das diferenças, não só a mediana);
  - `$amostra$iguais` conta os pares com as duas medidas iguais, que ficam fora dos postos.

  A análise anotada é `wilcoxon_pareado`, sem letras. `resposta` e `grupos` passam a ter padrão `NULL`; `rotulo_grupos` e `ajuste_p` são recusados nos pares com mensagem em português, e são exigidos pelo menos 6 pares com as duas medidas diferentes (com menos, o IC não se fecha).
- `grafico_medianas()` desenha os pares: as duas medidas lado a lado, uma linha ligando as de cada indivíduo, a mediana e os quartis. `grafico_boxplot()`, `grafico_residuos()` e `grafico_qq()` recusam os pares e dizem o que usar.
- `medir_efeito()` (a correlação bisserial dos postos pareada), `escrever_resultados()`, `exibir_teste()` e `exibir_resumo()` servem ao Wilcoxon pareado.
- Correção: no teste t pareado, `antes =` sem `depois =` dava um erro do R em vez da mensagem em português.

# clara 0.20.0

- `comparar_medias()` responde a duas perguntas sem grupos, a pedido do professor (14/12/2026), para a Trilha exportar o teste t de uma amostra e o pareado pela rota ClaRa:
  - `resposta = peso, referencia = 500`: o teste t de uma amostra (a média difere de um valor de referência?). `$teste` traz a média, a referência, a diferença entre elas com IC, t, gl e p; o pressuposto é a normalidade da resposta;
  - `antes = peso_inicial, depois = peso_final`: o teste t pareado, sobre a diferença de cada par (depois menos antes). Os dados ganham a coluna `diferenca`; `$resumo` tem uma linha para cada medida e uma para a diferença; o pressuposto é a normalidade das diferenças. `rotulo_antes` e `rotulo_depois` dão nome às duas medidas.

  Nas duas, `alternativa = "maior"` ou `"menor"` vale (a média maior que a referência; a média de depois maior que a de antes). As análises anotadas são `teste_t_uma_amostra` e `teste_t_pareado`, sem letras. `resposta` e `grupos` passam a ter padrão `NULL`, e os argumentos da comparação entre grupos (grupos, controle local, covariável, `variancias_iguais`) são recusados nelas com mensagem em português.
- `grafico_medias()` desenha as duas: na amostra, os pontos, a média com a haste e a linha tracejada da referência; nos pares, as duas medidas lado a lado, com uma linha ligando as de cada indivíduo. `grafico_boxplot()`, `grafico_pares()` e `grafico_residuos()` recusam as duas e dizem o que usar.
- `medir_efeito()` (d e g de Hedges na amostra; dz e gz nos pares, por `repeated_measures_d()`), `escrever_resultados()`, `exibir_teste()`, `exibir_resumo()` e `grafico_qq()` (das observações ou das diferenças) servem às duas.

# clara 0.19.0

- `comparar_medias()` ganha `covariavel =` (e `rotulo_covariavel =`): a ANCOVA, a pedido do professor (14/12/2026), para a Trilha exportar a análise de covariância pela rota ClaRa. Os grupos são comparados com a covariável no mesmo valor para todos (o peso final com o mesmo peso inicial):
  - modelo `lm(resposta ~ covariavel + grupos)`, uma reta por grupo com a mesma inclinação, e tabela com somas de quadrados do Tipo II (`car::Anova`);
  - médias ajustadas pelo `emmeans`, na média geral da covariável (guardada em `$covariavel_media`), com Tukey e letras sobre elas; o `$resumo` traz a média da covariável, a média observada ± DP e a ajustada (EP, IC e letra);
  - `$inclinacao`, a inclinação comum das retas, com IC;
  - `$pressupostos` com o Shapiro-Wilk e o Levene nos resíduos e o paralelismo das retas (a interação covariável × grupos).

  A análise anotada é `ancova`, e o resultado tem a classe `clara_ancova` além de `clara_medias`. Com dois grupos continua sendo a ANCOVA (não o teste t). A covariável precisa ser numérica, sem controle local, e `variancias_iguais = FALSE` é recusado com mensagem em português.
- Figura nova `grafico_retas_paralelas()`: a resposta contra a covariável, com as retas do modelo, o losango da média ajustada na média da covariável (linha tracejada) e as letras; `mostrar_retas_livres = TRUE` acrescenta a reta de cada grupo com a sua própria inclinação, para olhar o paralelismo. `grafico_medias()` recusa a ANCOVA e aponta para ela.
- `medir_efeito()` (η² e ω² parciais dos grupos), `escrever_resultados()`, `exibir_teste()`, `exibir_resumo()`, `grafico_residuos()`, `grafico_qq()` e `grafico_pares()` servem à ANCOVA. No alerta, o paralelismo vem primeiro: sem ele, as médias ajustadas valem só na média da covariável.

# clara 0.18.0

- Função nova `comparar_fatores(dados, resposta, fator_a, fator_b, blocos = NULL)`, a pedido do professor (14/12/2026), para a Trilha exportar o fatorial e o fatorial em blocos pela rota ClaRa. Responde se o efeito de um fator depende do nível do outro:
  - ANOVA fatorial `resposta ~ [bloco +] A * B`, com somas de quadrados do Tipo II (`car::Anova`): com parcela perdida, a ordem dos fatores não muda o resultado;
  - médias e comparações de Tukey pelo `emmeans`, com o erro do experimento inteiro;
  - com interação significativa, o desdobramento: cada fator dentro de cada nível do outro, com as letras em `$resumo$letra` (minúscula compara A dentro de B; maiúscula, B dentro de A);
  - sem ela, os efeitos principais em `$principais` (cada fator pela média sobre o outro, com IC e letras);
  - `$cv`, `$pressupostos` (Shapiro-Wilk e Levene nos resíduos) e `$interacao_significativa`.
- Figura nova `grafico_interacao()`: as médias de cada combinação, com o fator A no eixo x e uma linha por nível de B, hastes (IC, EP ou DP), pontos e as letras do desdobramento.
- `medir_efeito()`, `escrever_resultados()`, `exibir_teste()`, `exibir_resumo()`, `grafico_residuos()` e `grafico_qq()` servem ao fatorial. A tabela das médias é de dupla entrada com interação (A nas linhas, B nas colunas) e, sem ela, uma linha por nível de cada fator. No fatorial, `destacar` aceita só `"maior"` ou `"menor"` (a combinação de maior ou de menor média).
- Os pacotes `emmeans` e `tidyr` entram em `Imports`.
- Correção: um marcador com dois valores, o primeiro vazio, deixava a receita sem preencher.

# clara 0.17.0

- `comparar_medias()` passa a analisar experimentos com controle local, a pedido do professor (14/12/2026), para a Trilha exportar o DBC e o DQL pela rota ClaRa:
  - `blocos = tanque`: delineamento em blocos casualizados (DBC), com o modelo `resposta ~ bloco + grupos`;
  - `linhas = ...` e `colunas = ...`: delineamento em quadrado latino (DQL), com `resposta ~ linhas + colunas + grupos`.

  Com eles, a análise (`resultado$nomes$analise == "anova_blocos"`) é sempre a ANOVA clássica com Tukey, mesmo com dois tratamentos; `variancias_iguais = FALSE` e a hipótese unilateral são recusados com mensagem em português. O resultado ganha `$cv` (coeficiente de variação do experimento), e `$pressupostos` ganha o teste de não aditividade de Tukey (1 GL). O Levene usa os resíduos, porque a resposta ainda carrega a variação dos blocos.
- `medir_efeito()` dá η² e ω² parciais dos tratamentos; `escrever_resultados()` cita o controle local e o CV e traz a frase nova `nota_anova` (o CV, para a nota da tabela da ANOVA); `exibir_teste()` mostra as linhas Blocos (ou Linhas e Colunas) antes da dos tratamentos; os gráficos servem sem mudança.
- O console (`print`) procura a linha dos grupos na tabela da ANOVA pelo nome, não pela posição, e mostra a tabela inteira nos experimentos com controle local.

# clara 0.16.1

- Versão nova só para marcar o catálogo de 13/10/2026 (55 conjuntos): quem tinha a 0.16.0 com 52 conjuntos não recebia as mudanças abaixo, porque o número da versão não tinha mudado.

- D64 `platycephalus_crescimento` (402 x 6, CC0), por decisão do professor (13/10/2026): idade (pelos otólitos), comprimento e sexo de peixes de *Platycephalus richardsoni* (tiger flathead), de Morrongiello e Thresher (2014, Dryad, DOI 10.5061/dryad.q9h64). O depósito tem 4.318 peixes, mais do que uma curva de crescimento precisa: ficou um recorte natural de uma pescaria e de um ano (área EBS, arrasto de fundo, 2000; 252 fêmeas e 150 machos), porque amostras aleatórias pequenas dão curvas instáveis. O arquivo da fonte tem uma linha por anel de otólito; aqui há uma por peixe. A curva de von Bertalanffy dá L∞ de 47 cm nas fêmeas e 44 cm nos machos. O defeito de sexo do depósito (444 peixes com sexo contraditório, quase todos de 2009 e 2010) não alcança o recorte e fica documentado. O D54 `haemulon_crescimento` (xira-branca, pontos lidos de uma figura) fica no catálogo, por decisão do professor: faixa de idade maior, L∞ mais estável e é do Brasil. Catálogo com 55 conjuntos (47 internos, sete do FSAdata e um do MASS).

- Saem D24 `darter_ontario` (54 pontos lidos de uma figura) e D31 `qfasa_predadores` (10 amostras de só 4
  animais), por decisão do professor (13/10/2026), sem substituto: o Mann-Whitney tem D42 e D50, e a PCA tem D32,
  D29 e D04. Fontes e receitas em `data-raw/retirados/`. Catálogo com 54 conjuntos (46 internos, sete do FSAdata
  e um do MASS).
- Usos secundários destacados no catálogo, nas fichas e nas ajudas (seção "Usos secundários"), para não buscar
  dados novos: Kruskal-Wallis em D03 (CPUE por embarcação), D62 (larvas por local) e D41 (crescimento por
  tratamento); teste t pareado em D41 (comprimento inicial e final de cada peixe); qui-quadrado de aderência em
  D28 (razão sexual 1:1); regressão logística em D55 (maturidade x comprimento) e D50 (infecção x comprimento);
  ANCOVA em D15 (por espécie) e D16 (por sexo ou local).
- D38 `truta_riacho_crescimento` deixa de ser "ANCOVA candidata": os peixes dividem tanques, e a unidade
  experimental é o tanque. A análise principal passa a ser a pseudorreplicação (médias por tanque).

- Decisões do professor sobre a revisão dos dados (13/10/2026):
  - `catalogo_dados$situacao` passa a ter vocabulário fixo: `provisório` (36), `revisado` (17) ou
    `sintético de treino` (D11, D36, D37). O que vinha escrito depois do termo foi para a coluna nova
    `limites`, sem perda. `registrar_catalogo()` recusa outro termo.
  - D13 `artemia_fitoesterois` ganha `esterol_rotulo`: o nome químico sem hífen, para `comparar_medias()`
    dentro de cada experimento; `esterol` continua como na fonte.
  - D35 `tilapia_microalgas` ganha `dieta` (controle, nannochloropsis_25, nannochloropsis_50, tetraselmis_25,
    tetraselmis_50), conforme o artigo de dados (Amira et al. 2021, *Data in Brief* 38:107422): cinco dietas,
    três aquários cada. A ANOVA sai direto com `comparar_medias(tilapia_microalgas, sgr_pct_dia, dieta)`.
  - O livro de Ivo e Fonteles Filho (1997) dispensa termo de consentimento: D20, D42 e D46 ficam com uso
    didático e citação da obra. O D42 tem 20 linhas, conferidas pelo professor no livro impresso. Os termos do
    livro de Bhujel (2011), no D01, seguem em consulta ao autor.

- Revisão dos dados com o livro de Ivo e Fonteles Filho (1997), *Estatística pesqueira: aplicação em Engenharia
  de Pesca* (13/10/2026), a partir de um extrato trazido pelo professor:
  - D20 `cangulo_crescimento` ganha fonte: é a Tabela 11.2 do livro (cangulo, *Balistes vetula*, Ceará), conferida
    valor a valor. As colunas passam a dizer o que guardam: `p1`, `p2`, `p3` viram `peso1_g`, `peso2_g`,
    `peso3_g`; `peso_g` vira `peso_medio_g`; os logaritmos, `ln_comprimento` e `ln_peso_medio`, na ordem do
    livro. A licença dizia "dados de coleta do grupo", o que não era verdade.
  - D42 passa a `artemia_racao` (20 x 2): exercício 82, crescimento de *Artemia salina* com farelo de arroz (A)
    ou de babaçu (B), para o teste t unilateral. É a fonte do antigo `EAPADados::artemia`, que tinha só 14 das
    20 linhas e se dizia fictício.
  - D46 passa a `lagosta_cpue_esforco` (14 x 2): exercício 11.1, CPUE e esforço de pesca da lagosta-verde
    (*Panulirus laevicauda*), para a regressão exponencial (modelo de Fox).
  - Os três: uso didático com citação da obra, sem termo de consentimento (decisão do professor), sem licença
    pública.
  - D28 `lagostas_kelp_sexo` e D01 `bagre_racao_isoproteica` também diziam "dados de coleta do grupo". O D28 é
    de Malyenge (2025), Mendeley Data, DOI 10.17632/y4vc857g9y.1, CC BY 4.0; o D01 é a Tabela 7.4 de Bhujel
    (2011), um livro. Licenças corrigidas.
  - `verbo_clara` preenchido onde um verbo existente roda e responde a uma pergunta do conjunto: D15, D16, D20,
    D24, D28, D42, D46, D50 e D52. Catálogo com 56 conjuntos.

- D11 passa a `treino_biometria` (71 x 10, sintético de treino), por decisão do professor (13/10/2026): a aba
  `biometria` da planilha de treino da Trilha (`Treino-Transformacoes.xlsx`) entra na ClaRa como o conjunto do
  menu de preparo, com todos os defeitos de propósito (texto inconsistente, 11 ausentes, 3 duplicatas, coluna
  composta, data como texto) e o guia de qual coluna exercita cada recurso na ajuda. A aba `desembarques_largo`
  não entra, porque repete o exercício de empilhar do D37 `treino_desembarque`; o D36 `treino_coletas` fica, porque
  o capítulo 5 do livro o usa. Catálogo com 54 conjuntos.

- D52 passa a `secagem_bagre` (10 x 6, CC BY 4.0), por decisão do professor (13/10/2026): o código vago volta a
  ter uma curva de secagem, agora de pescado. Ohijeagbon et al. (2018, *Data in Brief* 18:641-647): um lote de
  bagres-africanos eviscerados num secador a gás a 80 °C, pesado de hora em hora de 0 a 540 min (8,53 -> 2,03 kg).
  Com a massa relativa, o modelo de Page vence o de Lewis e a reta (k = 0,00242 por minuto, n = 1,42). É uma só
  curva, sem réplicas: ensina o primeiro `nls()` e a comparação de modelos, não o efeito da temperatura. A
  umidade publicada não fecha com as massas e fica só para discussão. Catálogo com 53 conjuntos.

- Sai o D52 `secagem_beterraba_gengibre` (13/10/2026), por decisão do professor: é de vegetais, e há muitos
  estudos de secagem de pescado. O conjunto ensinava regressão não linear com curvas de secagem (razão de umidade
  ao longo do tempo). O código D52 fica vago até a busca de um substituto com pescado
  (`TRILHA/docs/prompts_busca/14_secagem_pescado.md`); fonte, receita, `.rda` e ajuda vão para
  `data-raw/substituidos/D52_secagem_vegetais/`, e a arrumação leve deixa de tocar nele. Catálogo com 52 conjuntos.

- D60 passa a `esgana_gata_ruido` (576 x 11, CC0), por decisão do professor (13/10/2026): o quadrado latino
  passa a ter peixes. Matchette e Herbert-Read (2021, *Animal Behaviour* 177:39-48; Dryad 10.5061/dryad.sj3tx962p):
  144 esgana-gatas focais, cada uma sob quatro ruídos visuais (estático, lento, médio, rápido) em quatro períodos;
  sequência x período forma um quadrado latino 4 x 4, repetido em 36 peixes por sequência. O período foi
  reconstruído pela Tabela A1 do artigo. Nas médias das 16 células, ruído F = 16,2 (p = 0,003); com o peixe como
  bloco, F = 10,1 (p = 2e-6). Saem `suinos_castracao` (D60) e o exercício `gatos_cardiacos` (D63), que nunca
  chegaram a um commit; as curadorias e a de `vacas_fistuladas` ficam em `data-raw/substituidos/`. O catálogo
  fica com 53 conjuntos.

- Arrumação leve de 25 conjuntos (12/10/2026), sem alterar valores nem linhas; script em
  `data-raw/arrumacao_leve_20261012.R`, aplicado depois dos `preparar.R` (que ainda geram a versão anterior).
  Removidas colunas constantes ou que repetiam outra: `area_surber_m2` (enobieta_baci), `arquivo_origem`
  (camarao_vannamei_biometria), `sterol_id` (artemia_fitoesterois), `semana` (truta_acidos_graxos), `id_tanque` e
  `peixes_estocados` (tilapia_microalgas), `data_inicial` (mesocosmos_secagem), `grupo_local_especie`
  (molinesias_parasitos), `id_amostra` (secagem_beterraba_gengibre), `ano` e `especie` (pollock_alasca),
  `categoria_mercado` e `porto` (anchova_norte_california), `rio` (morfometria_barbo), `especie_codigo`
  (peixes_morfometria_multivariada), `cluster_autores` (peixes_nutricao_portugal) e `linha_fonte`
  (solha_baltico_2008_t4). Renomeadas: cpue_tubarao (`embarcacao`, `ano`, `mes`, `cpue`, `data`),
  `formalin` -> `formalina` (salvelino_formalina_remocao) e as quatro colunas em inglês da artemia_fitoesterois
  (`experimento`, `esterol`, `biomassa_mg`, `massa_individual_ug`). Texto com poucas categorias virou fator
  (enobieta_baci, camarao_vannamei_biometria, artemia_fitoesterois, cowichan_amostragem, lebistes_parasitos,
  aquicultura_br) e `linha`, `coluna` e `operador` do trigo_quadrado_latino também, como a ANOVA do quadrado
  latino exige. Rótulos padronizados em português com acento (fêmea/macho, março, centro/borda/fora,
  verão/inverno, baixa/alta). Ficam de fora, de propósito, os conjuntos bagunçados de treino de preparo e os da
  QFASA (nomes exigidos pelo pacote). Ajuda, catálogo e testes atualizados.

- Licenças dos dez conjuntos que estavam sem licença resolvida (D01, D03, D14, D16, D20, D21, D22, D25, D28, D61)
  passam a "uso interno na Trilha e na ClaRa autorizado pelo professor" (12/10/2026), por decisão do professor:
  são dados de pesquisa e coleta do grupo ou de fonte pública (D14: revista Peixe-BR, de acesso livre; D25: Comex
  Stat, do governo federal; D61: CDFW/NOAA ERDDAP). A natureza pública de D14 e D25 é informação do professor, não
  conferida na fonte. Nenhum foi retirado. **Atenção antes de publicar no CRAN:** a autorização vale para o uso
  interno do grupo; nenhum desses dez declara licença aberta nomeada (CC, MIT etc.). Confira antes de distribuir o
  pacote fora do grupo.

- D19: `lebistes_parasitos` (Walsman et al. 2022, Dryad, CC0), 4715 lebistes selvagens (*Poecilia reticulata*) com sexo,
  peso e infecção por *Gyrodactylus*, substitui `camaroes_sexo` (tabela de livro sem referência) por decisão do
  professor (12/10/2026). Dados individuais para o qui-quadrado de independência: a tabela de contingência é
  montada pelo aluno depois do preparo (sexo × presença, 3 × 2, χ² = 200,3). Também serve ao teste de proporções
  e à comparação de peso. Limites na ficha e na ajuda: peixes agrupados em sítios, 113 NA no peso, 3 peixes com
  presença 1 e contagem 0, conferência com o CSV original do Dryad pendente. Catálogo mantém 53 conjuntos.

- D17: `solha_baltico_2008_t4` (Dryad, CC0 1.0, DOI 10.5061/dryad.kb2f352), 179 arrastos ou estações de
  solha-europeia no quarto trimestre de 2008, substitui o provisório `camarao_ecogreen` por decisão do professor
  (12/10/2026). A regressão de `log_cpue_g` pelos seis preditores ambientais e espaciais tem R² = 0,646 e VIF máximo
  4,21; CPUE tem 37 zeros, preservados por `log1p()`. O recorte é didático, não uma base para inferir todo o Báltico.
  Catálogo mantém 53 conjuntos.

- D04: `lago_vitoria` (Okechi et al. 2025, Dryad, CC0), 217 leituras de água em 25 colunas em português,
  substitui `doubs_ambiente` (ade4, GPL), por decisão do professor (12/10/2026). Gaiolas de tilápia e controle em
  quatro locais do Lago Vitória, 2023 e 2024. Todas as linhas, os 81 NA de `profundidade_local_m` e os valores
  estranhos (24 turbidezes negativas) preservados; limites de dependência entre profundidades e unidades a
  conferir documentados na ficha e na ajuda. Catálogo mantém 53 conjuntos.

- Retirados do pacote por decisão do professor (12/10/2026): D42
  `plantas_crescimento`, D45 `insetos_inseticidas`, D51 `seguros_sinistros`,
  D53 `navios_incidentes` e D59 `peixes_recrutamento`. D51 e D53 têm
  `larvas_peixes_captura` (D62) como substituto; D59 tem
  `anchova_norte_california` (D61); D42 e D45 saem sem substituto. Fontes e
  receitas em `data-raw/retirados/`. Catálogo com 53 conjuntos (44 internos,
  oito do FSAdata e um do MASS). Resta sem substituto o D04 `doubs_ambiente` (resolvido abaixo).

- Retirados do pacote, sem substituto, por decisão do professor
  (12/10/2026): D11 `puromicina_reacao`, D43 `ervilhas_adubacao`, D46
  `carros_frenagem` e D49 `aveia_parcelas` (todos de pacotes GPL, fora do
  contexto de pesca e aquicultura). Objetos, ajuda e linhas do catálogo
  removidos; fontes e receitas preservadas em `data-raw/retirados/`. Catálogo
  com 58 conjuntos (49 internos, oito do FSAdata e um do MASS).

- D60 passa a `vacas_fistuladas` (16 x 8, CC BY 4.0), substituindo `trigo_quadrado_latino` (agridat), por decisão
  do professor (12/10/2026): o trigo estava fora do contexto do ecossistema. Quadrado latino 4 x 4 de verdade (4 vacas
  fistuladas em pastagem, 4 períodos, 4 dietas = oferta de forragem x suplemento), do Experimento II de Merino et al.
  (2021, *Animals* 11:919). Os sete horários de coleta por célula viram a média (a unidade é a célula vaca x período).
  As ANOVAs reproduzem a Tabela 4 do artigo (oferta p = 0,810, suplemento 0,856, interação 0,528 no pH) e o efeito de
  período (F = 13,1; p = 0,005) mostra o ganho do bloqueio. Os códigos 1/2 da planilha foram resolvidos pelas médias da
  tabela. Fonte e receita em `data-raw/D60_vacas_fistuladas/`; o trigo foi para `data-raw/substituidos/`.
  Catálogo mantém 53 conjuntos.

- D12 passa a `garoupa_pcr_histologia` (123 x 4, CC BY 3.0 Austrália), substituindo `ovinos_caprinos_fmdv`, por
  decisão do professor (13/10/2026): o exemplo de McNemar passa a ser de pesca e aquicultura. Reconstrução, a partir das
  Tabelas 32 e 34 do relatório FRDC 2010/034 (Bowater 2015), do PCR e da histologia para *Streptococcus agalactiae*
  nos mesmos juvenis de garoupa-de-Queensland em desafio por coabitação, em duas réplicas (74 e 49 peixes). Só as
  contagens são reais; a ficha, a ajuda e o catálogo (`natureza`) dizem isso. McNemar com discordância de um lado só
  (2 contra 50; p = 7,1e-11): o PCR detecta mais positivos, o que não é sensibilidade absoluta. A réplica 1
  é a planilha do professor, na ordem dela. Os resultados por peixe e por órgão estão nos Apêndices 8 e 9 do relatório e
  podem tornar o conjunto real. Fonte e receita em `data-raw/D12_garoupa_pcr/`; os ovinos foram para
  `data-raw/substituidos/`. O D12 segue um só conjunto no catálogo.

- D12 passa a `ovinos_caprinos_fmdv` (418 x 11, CC0 para os dados; artigo CC BY 4.0), substituindo
  `cabras_toxoplasma`, que reconstruía linhas a partir de tabelas publicadas. Dados individuais reais de
  Gubbins et al. (2025, *Veterinary Research* 56:76): 418 pares de soro e swab oral por rRT-PCR para o vírus
  da febre aftosa em ovinos e caprinos do norte da Nigéria, 323 animais (152 linhas de animais repetidos).
  McNemar com discordantes nos dois sentidos (8 e 9; p = 1; o artigo relata p > 0,9 e kappa = 0,08), uma coleta
  por animal para discutir independência (308, 8, 6, 1) e ELISA NSP contra PCR para o contraste (p ~ 1e-36).
  Planilha de partida montada pelo professor, fonte e receita em `data-raw/D12_ovinos_fmdv/`; as cabras e a
  erva-marinha foram para `data-raw/substituidos/`. Catálogo mantém 53 conjuntos.

- Fusão das branches `dados` e `codex/substitutos-literatura-20261012`
  (12/10/2026). D12 `bufalos_estrongilos` (418 × 6, CC0) substituiu
  temporariamente `bacterias_tratamento` (MASS::bacteria) e D52 `secagem_beterraba_gengibre`
  (594 × 8, CC BY 4.0) substitui `paciente_peso` (MASS::wtloss); os códigos D
  foram mantidos. Fontes GPL antigas em `data-raw/substituidos/`. Para D44 e
  D48 valem os objetos da `dados` (`percas_hipoxia` e `molinesias_crescimento`,
  com 1.178 medições); as variantes da outra branch (`percas_respirometria` e
  o recorte equilibrado de 340 medições das molinésias) ficam arquivadas em
  `data-raw/alternativas_codex/`, fora do pacote. Relatório da outra branch em
  `docs/RELATORIO_INCORPORACAO_20261012.md`.

- Corrige a colisão provisória de registros entre checkouts: D61 permanece
  `anchova_norte_california`; `larvas_peixes_captura` passa a D62. Ambos
  preservados no catálogo consolidado, agora com 62 conjuntos (53 internos,
  oito FSAdata e um MASS). Fichas, preparo, ajuda e testes atualizados.

- D44/D48: `percas_hipoxia` (449 medições, 40 peixes, CC0) e `molinesias_crescimento` (1178 medições, 34 peixes, CC BY 4.0) substituem CO2 e Orange por decisão do autor. Fontes arquivadas, preparo reproduzível, colunas em português, NA preservados e limites de medidas repetidas documentados. Catálogo permanece com 61 registros.

- D47: `pollock_alasca` (NOAA/DisMAP, CC0), 523 lances de 2023 e oito colunas em português, substitui `terremotos_fiji`. Coordenadas WGS84, profundidade, CPUE kg/ha, estratos e 91 zeros preservados; fonte antiga arquivada. Dois pontos junto à costa exigem conferência cartográfica, sem deslocamento ou exclusão. Catálogo mantém 61 registros.

- D62: `larvas_peixes_captura`, Dryad CC0, 58 eventos e sete colunas em português. Esforço reconstruído de horas e minutos; todos os eventos preservados. Inclusão autorizada em 12/10/2026, catálogo com 61 registros. D51 e D53 preservados. Fonte, preparo e limites do delineamento documentados.

# clara 0.16.0

- D18: `truta_acidos_graxos` (Happel et al., Mendeley Data V2, CC BY 4.0) substitui `cabritos_acidos_graxos`, por decisão do autor. Semana 12, 21 aquários, sete dietas e 27 ácidos; 31 colunas. Fontes originais e preparo em R preservados. Catálogo tem 61 conjuntos após a inclusão do D61. Biplot exploratório aprovado como referência para futura reprodução em R.

# clara 0.15.0

- `carregar_dados()` oferece uma porta de entrada para os 61 conjuntos do catálogo.
- Oito conjuntos do FSAdata e `MASS::crabs` passam a ser lidos e traduzidos na hora. Retiradas as nove cópias de `data/` e as cópias binárias das respectivas pastas de fontes; códigos D e nomes preservados.
- Catálogo com `fonte_dados` (`clara`, `FSAdata` ou `MASS`); fornecedores opcionais em Suggests. Mensagens em português explicam como instalar o fornecedor quando necessário.
- Receitas conferidas contra os nove objetos anteriores com `identical()`, inclusive os quatro que passaram pelo EAPADados. Preservados filtro de idade e quartis anteriores ao filtro em `snapper_hg`.
- Para esses nove conjuntos, substituir `data(nome, package = "clara")` ou `clara::nome` por `carregar_dados("nome")`. Ajuda e referências continuam disponíveis.

# clara 0.14.0 (11 de outubro de 2026)

- Dados: D50 `molinesias_parasitos` (128 peixes, oito colunas, CC0) substitui `escolares_ausencias` (MASS::quine), mantendo o código D50 por decisão do professor. Objeto antigo retirado do pacote; fontes preservadas no histórico.

- D39: `cowichan_amostragem`, fonte CC0, substitui `walleye_erie` por decisão do professor; 246 peixes e oito colunas. Comprimento do registro 234 a conferir.

- Dados: D09 `tilapia_sensorial`, provisório, da literatura; 122 avaliadores, notas pareadas e escala pendente de interpretação.

- Dados: D08 `pinguins`, provisório, adaptado de `EAPADados::pinguins`; fonte preservada.

- Dados: D07 `camarao_vannamei_biometria`, provisório, adaptado de `EAPADados::camarao_vannamei_biometria`; fonte preservada.

- Dados: D06 `salvelino_formalina_remocao`, provisório, adaptado de `EAPADados::salvelino_formalina_remocao`; fonte preservada.

- Dados: D05 `abalone_adultos`, provisório, adaptado de `EAPADados::abalone_adultos`; fonte preservada.

- Dados: D04 `doubs_ambiente`, provisório, adaptado de `EAPADados::doubs_ambiente`; fonte preservada.

- Dados: D03 `cpue_tubarao`, provisório, adaptado de `EAPADados::cpue_tubarao`; fonte preservada.

- Dados: D02 `morfometria_barbo`, provisório, adaptado de `EAPADados::morfometria_barbo`; fonte preservada.

* D01: `bagre_racao_isoproteica`, com 19 observações preservadas, documentação, catálogo e preparo reproduzível; curadoria aprovada e autorização dos autores pendente.


Ajuste do p nas comparações de Dunn (decisão do professor, 11/10/2026),
pedido pela Trilha, cuja tela do Kruskal-Wallis oferece Bonferroni, Holm e
BH.

* `comparar_medianas(..., ajuste_p = "holm")`, com `"bonferroni"` e `"bh"`
  (Benjamini-Hochberg). Holm continua o padrão, então quem já usa a função
  sem escrever o ajuste não vê mudança. Só vale com três ou mais grupos;
  com dois, a função recusa com mensagem. A escolha fica em
  `resultado$nomes$ajuste_p`, e a receita escreve o método no
  `p.adjust()`.
* As frases (comparações, nota da tabela e legenda) e o console citam o
  ajuste escolhido.

# clara 0.13.0 (10 de outubro de 2026)

Mann-Whitney unilateral, pedido pela Trilha, cuja tela do Mann-Whitney
oferece a hipótese unilateral. Segue a decisão do professor para o teste t
(0.11.0): é argumento, não função nova.

* `comparar_medianas(..., alternativa = "bilateral")`, com `"maior"` ou
  `"menor"` (as observações do primeiro grupo, na ordem dos níveis, tendem
  a valores maiores ou menores que as do segundo). Só com dois grupos: o
  Kruskal-Wallis é sempre bilateral, e a função recusa com mensagem. A
  escolha fica em `resultado$nomes$alternativa`, e a receita escreve
  `alternative =` no `wilcox.test()`.
* No unilateral, o intervalo do deslocamento (Hodges-Lehmann) fica aberto
  de um lado; frases, tabela e console escrevem `+∞` ou `-∞`. Com
  dispersões parecidas, a frase fala da mediana; com dispersões
  diferentes, das observações como um todo. O intervalo do tamanho de
  efeito continua bilateral.
* `escrever_resultados()` das medianas (Mann-Whitney e Kruskal-Wallis)
  passa a trazer `$nota_tabela` e `$legenda_figura`, como as médias, para
  o relatório na Trilha.
* Arrumação: `alternativas_r` e a conferência da alternativa
  (`escolher_alternativa()`) passam para o motor, usadas pelas médias e
  pelas medianas.

# clara 0.12.0 (10 de outubro de 2026)

Relacionar variáveis (decisões do professor de 10/10/2026), pedida pela
Trilha para levar a regressão linear simples para a ClaRa. Nova pergunta,
em `R/clara_regressao.R`.

* `relacionar_variaveis(dados, resposta, preditor, rotulo_resposta,
  rotulo_preditor, confianca = 0.95, avaliar_autocorrelacao = FALSE)`: a
  regressão linear simples. Devolve `$coeficientes` (intercepto e
  inclinação, com EP, IC, t e p), `$ajuste` (n, R², R² ajustado, erro
  padrão dos resíduos e F), `$pressupostos` (Shapiro-Wilk e
  Breusch-Pagan nos resíduos; Durbin-Watson só com
  `avaliar_autocorrelacao = TRUE`, com `set.seed(1)` porque o p vem de
  reamostragem), `$influencia` (as observações com resíduo padronizado
  acima de 3, alavancagem acima de 2p/n ou Cook acima de 4/n, com
  `linha_da_base`), `$amostra`, `$dados` e `$modelo`. Os testes são os
  mesmos da tela da Trilha (`car::ncvTest()` dá o mesmo p de
  `performance::check_heteroscedasticity()`).
* `grafico_reta()`: a figura principal, com os pontos, a reta, a faixa de
  confiança (calculada com `predict()`, no nível da análise) e a equação
  com o R². `colorir_por` dá uma cor por grupo aos pontos, só para a
  leitura: a reta continua uma só.
* Receitas da regressão nos verbos para qualquer análise:
  `medir_efeito()` (r de Pearson e R², com IC; leitura de Cohen para r,
  que ao quadrado vale para o R²), `escrever_resultados()` (com
  `$equacao` e `$influencia`; `$nota_tabela` e `$legenda_figura` da
  regressão), `exibir_teste()` (os coeficientes), `exibir_resumo()` (o
  ajuste do modelo), `grafico_residuos()` (nuvem única com uma curva loess,
  para mostrar curvatura e funil) e `grafico_qq()` (resíduos
  padronizados, como na ANOVA).
* `exibir_teste()` ganhou `rotulo_preditor` e `casas` (só a regressão os usa)
  e `nota`, a nota de rodapé, como `exibir_resumo()` (em todas as análises);
  `escrever_resultados()` ganhou `rotulo_preditor`, que só vale para a
  regressão.
* Dados de treino novos: `real_barbo_morfometria` (reta limpa, cinco
  populações) e `real_cangulo_peso_comprimento` (relação curva). Roteiro
  novo: `exemplos/regressao_barbo.R`.

# clara 0.11.0 (10 de outubro de 2026)

Teste t unilateral (decisão do professor, 10/10/2026), para a Trilha levar
o teste t de duas amostras para a ClaRa sem perder a hipótese unilateral
que a tela dela oferece.

* `comparar_medias(..., alternativa = "bilateral")`: com dois grupos,
  `"maior"` (a média do primeiro grupo, na ordem dos níveis, é maior que a
  do segundo) ou `"menor"`. Com três ou mais grupos, só `"bilateral"`: a
  ANOVA é sempre bilateral, e a função recusa com mensagem. A escolha fica
  em `resultado$nomes$alternativa`, e a receita escreve `alternative =` no
  `t.test()`.
* No unilateral, o intervalo da diferença é aberto de um lado. As frases
  de `escrever_resultados()`, a tabela de `exibir_teste()` (coluna
  "IC 95% unilateral") e o console escrevem `+∞` ou `-∞`;
  `grafico_pares()` tem receita própria, com uma seta no lado aberto. O
  intervalo do tamanho de efeito continua bilateral.
* No unilateral, o poder é calculado no sentido da hipótese; se a
  diferença saiu no sentido contrário, `$poder` diz isso.
* `escrever_resultados()` do teste t passa a trazer `$nota_tabela` e
  `$legenda_figura`, como a ANOVA (para o relatório do teste t na Trilha).
* `formatar_numero()` e as tabelas escrevem `+∞` e `-∞` no lugar de `Inf`.

# clara 0.10.0 (9 de outubro de 2026)

Formatar e exibir (decisões B, C e D do professor): uma só versão das
funções de formatação que hoje se repetem nos moldes da Trilha
(`fmt()`, `formatar_p()`, `flextable_ocean()`) e no EAPADados
(`flextable_ocean()`, `flextable_cinza()`).

* `formatar_numero()`: vírgula decimal, casas fixas e traço no `NA`; faz
  o que o `fmt()` dos moldes fazia.
* `formatar_p()`: `"0,032"`, `"< 0,001"` e, com `no_texto = TRUE`,
  `"p = 0,032"`; traço no `NA`.
* `exibir_tabela()`: qualquer tabela no tema `"ocean"` (relatório Word,
  Times New Roman 10, cabeçalho azul-marinho) ou `"cinza"` (Viewer, letra
  de console, fundo verde acinzentado).
* `exibir_teste()` e `exibir_resumo()`: as duas tabelas do relatório a
  partir do resultado, com uma receita por análise (ANOVA, ANOVA de Welch,
  teste t, Kruskal-Wallis e Mann-Whitney) e o código visível com
  `mostrar_codigo = TRUE`. `exibir_resumo()` põe a letra das comparações
  sobrescrita à média (ou à mediana) e aceita a nota de rodapé de
  `escrever_resultados()` em `nota = textos$nota_tabela`.
* flextable entra em Imports.
* Os `print()` dos resultados usam `formatar_numero()` e `formatar_p()`; as
  peças internas `numero()` e `escrever_p()` saíram. A saída no console não
  mudou.

# clara 0.9.0 (9 de outubro de 2026)

A ClaRa vira pacote R (`library(clara)`). As funções, os argumentos e os
resultados são os mesmos da ClaRa 0.8.9: os seis roteiros de `exemplos/`
dão os mesmos números e as mesmas figuras.

* Instalação: `remotes::install_github("cluberufpa/ClaRa")`. No roteiro,
  `library(clara)` no lugar de `source("R/clara.R")`.
* Documentação pelo roxygen2: cada função tem a sua página no painel Help
  (`?comparar_medias`), com a pergunta da pesquisa como título e exemplos
  que rodam com dados do próprio R (`PlantGrowth`, `ToothGrowth`,
  `InsectSprays`).
* `ajuda()` lista as funções a partir das páginas de ajuda do pacote e
  abre a página de uma função no painel Help. O argumento `onde` passa a
  aceitar `"painel"` (padrão) ou `"console"`.
* As receitas rodam sem `library()`: os pacotes ficam visíveis só para a
  receita, e o caminho de busca do aluno não muda. O código mostrado com
  `mostrar_codigo = TRUE` traz os `library()` no topo, para a receita
  copiada rodar numa sessão nova.
* A semente aleatória do aluno é preservada, mesmo quando a receita usa
  `set.seed()` (o intervalo do ε² por bootstrap).
* A versão vem do `DESCRIPTION` (`packageVersion("clara")`); acabou o
  `versao_clara` em `R/clara.R`.
* Testes com testthat: os números conferem com `aov()`, `TukeyHSD()`,
  `oneway.test()`, `t.test()`, `kruskal.test()` e `wilcox.test()`, e a
  receita mostrada, rodada sem a ClaRa, dá o mesmo resultado da função.

- Passada 1: D10 `enobieta_baci`, macroinvertebrados para planejamento BACI; fonte completa preservada.

- Dados: D11 `puromicina_reacao`, provisório, com fonte e decisões anteriores registradas.

- Dados: D12 `bacterias_tratamento`, provisório, com fonte e decisões anteriores registradas.

- Dados: D13 `artemia_fitoesterois`, provisório, com fonte e decisões anteriores registradas.

- Dados: D14 `aquicultura_br`, provisório, com fonte e decisões anteriores registradas.

- Dados: D15 `peixes_neotropicais_biometria`, provisório, com fonte e decisões anteriores registradas.

- Dados: D16 `caranguejos_biometria`, provisório, com fonte e decisões anteriores registradas.

- Dados: D17 `salmouras_carbonatos`, provisório, com fonte e decisões anteriores registradas.

- Dados: D18 `cabritos_acidos_graxos`, provisório, com fonte e decisões anteriores registradas.

- Dados: D19 `camaroes_sexo`, provisório, com fonte e decisões anteriores registradas.

- Dados: D20 `cangulo_crescimento`, provisório, com fonte e decisões anteriores registradas.

- Dados: D21 `captura_pescada_amarela`, provisório, com fonte e decisões anteriores registradas.

- Dados: D22 `captura_pescada_amarela_bruta`, provisório, com fonte e decisões anteriores registradas.

- Dados: D23 `crabs_morfometria`, provisório, com fonte e decisões anteriores registradas.

- Dados: D24 `darter_ontario`, provisório, com fonte e decisões anteriores registradas.

- Dados: D25 `exportacao_pargo`, provisório, com fonte e decisões anteriores registradas.

- Dados: D26 `gammarus_dieta_temperatura_resumo`, provisório, com fonte e decisões anteriores registradas.

- Dados: D27 `idades_savel_repetibilidade`, provisório, com fonte e decisões anteriores registradas.

- Dados: D28 `lagostas_kelp_sexo`, provisório, com fonte e decisões anteriores registradas.

- Dados: D29 `peixes_morfometria_multivariada`, provisório, com fonte e decisões anteriores registradas.

- Dados: D30 `peixes_nutricao_portugal`, provisório, com fonte e decisões anteriores registradas.

- Dados: D31 `qfasa_predadores`, provisório, com fonte e decisões anteriores registradas.

- Dados: D32 `qfasa_presas`, provisório, com fonte e decisões anteriores registradas.

- Dados: D33 `recifes_ostras_heatmap`, provisório, com fonte e decisões anteriores registradas.

- Dados: D34 `snapper_hg`, provisório, com fonte e decisões anteriores registradas.

- Dados: D35 `tilapia_microalgas`, provisório, com fonte e decisões anteriores registradas.

- Dados: D36 `treino_coletas`, provisório, com fonte e decisões anteriores registradas.

- Dados: D37 `treino_desembarque`, provisório, com fonte e decisões anteriores registradas.

- Dados: D38 `truta_riacho_crescimento`, provisório, com fonte e decisões anteriores registradas.

- Dados: D40 `whitefish_salinidade`, provisório, com fonte e decisões anteriores registradas.

- Dados: D41 `mesocosmos_secagem`, provisório, com fonte e decisões anteriores registradas.

- Dados: D42 `plantas_crescimento`, provisório, com fonte e decisões anteriores registradas.

- Dados: D43 `ervilhas_adubacao`, provisório, com fonte e decisões anteriores registradas.

- Dados: D44 `plantas_absorcao_co2`, provisório, com fonte e decisões anteriores registradas.

- Dados: D45 `insetos_inseticidas`, provisório, com fonte e decisões anteriores registradas.

- Dados: D46 `carros_frenagem`, provisório, com fonte e decisões anteriores registradas.

- Dados: D47 `terremotos_fiji`, provisório, com fonte e decisões anteriores registradas.

- Dados: D48 `laranjeiras_crescimento`, provisório, com fonte e decisões anteriores registradas.

- Dados: D49 `aveia_parcelas`, provisório, com fonte e decisões anteriores registradas.

- Dados: D50 `escolares_ausencias`, provisório, com fonte e decisões anteriores registradas.

- Dados: D51 `seguros_sinistros`, provisório, com fonte e decisões anteriores registradas.

- Dados: D52 `paciente_peso`, provisório, com fonte e decisões anteriores registradas.

- Dados: D53 `navios_incidentes`, provisório, com fonte e decisões anteriores registradas.

- Dados: D54 `haemulon_crescimento`, provisório, com fonte e decisões anteriores registradas.

- Dados: D55 `cabezon_maturidade`, provisório, com fonte e decisões anteriores registradas.

- Dados: D56 `ruffe_biometria`, provisório, com fonte e decisões anteriores registradas.

- Dados: D57 `bighill_amostras`, provisório, com fonte e decisões anteriores registradas.

- Dados: D58 `bighill_peixes`, provisório, com fonte e decisões anteriores registradas.

- Dados: D59 `peixes_recrutamento`, provisório, com fonte e decisões anteriores registradas.

- Dados: D60 `trigo_quadrado_latino`, provisório, com fonte e decisões anteriores registradas.
