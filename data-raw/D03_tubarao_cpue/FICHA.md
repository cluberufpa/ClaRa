# D03_tubarao_cpue — Tubarão: CPUE por tipo de barco e mês

- Código: D03. Objeto definitivo: `cpue_tubarao`. Origem EAPADados: `cpue_tubarao`.
- Dimensões: 424 × 5. Unidade: média mensal das viagens de um tipo de barco.
- Natureza: medição real, conforme origem; limites abaixo.
- Créditos: Projeto de Estatística Pesqueira do CEPNOR/ICMBio (texto do manuscrito, enviado pelo professor em 29/12/2026).
- Referência: Lutz, Í.; Pinaya, W. H. D.; Nascimento, M.; Lima, W.; Silva, E.; Nunes, Z.; Bentes, B. (2023). Shark bycatch of the acoupa weakfish, Cynoscion acoupa (Lacèpede, 1801), fisheries of the Amazon Shelf. Frontiers in Marine Science, 10, 1101020. https://doi.org/10.3389/fmars.2023.1101020 (o professor confirmou em 29/12/2026 que os dados vêm deste estudo, de que é coautor).
- Licença: Uso na ClaRa autorizado pelo professor; licença específica a definir. A licença MIT do código não relicencia os dados.
- Situação: provisório; migração autorizada pelo professor em 11/10/2026.

## Linhas, colunas e de-para

Todas as linhas, colunas, ordem e ausências preservadas. Nenhuma seleção nova,
imputação ou conversão de unidade. Classe normalizada para data.frame sem
remover fatores ou datas. Codificação Latin-1 como no D01.

De-para: identidade; nenhuma mudança nova de nomes ou categorias.

Fontes congeladas em `fonte/`, com SHA256: objeto do EAPADados, documentação
roxygen e `dados_brutos_eapadados.xlsx`. O preparo verifica hashes e dimensões.
A documentação herdada preserva o histórico das adaptações já aplicadas.

## Uso didático

## Conferência da passada 1

Conferido com a aba original `cpue_tubarao` do workbook preservado: 424 × 5,
mesma ordem, embarcação, ano, mês, CPUE e datas. A data mantém classe Date;
nenhum recorte de CPUE foi aplicado. O xz ocupa 3.376 bytes; `data/` soma
12.368 bytes com três conjuntos e catálogo. Documentação gerada; 226
expectativas passaram, zero falhas, erros, avisos ou skips. Persistiu a
violação de acesso preexistente no encerramento do processo R.

## Análises

Séries temporais; Kruskal-Wallis e Dunn; Estatística descritiva. Verbo: aguarda verbo da ClaRa para a análise principal; exemplo usa summary().

## Pendências para a curadoria

Procedência própria confirmada pelo professor em 11/10/2026, com publicação em outro formato. Falta a licença específica. Manter Vessel, Year, Month, CPUE e Data nesta passada; tradução fica para a passada 2.

Instalação e check completo serão conferidos ao fim do bloco. Falhas do
ambiente R não serão contornadas com mudanças nas funções da ClaRa.

## Unidade da CPUE (29/12/2026)

**kg/(dia·km)**: quilogramas de tubarão por dia no mar e por quilômetro de rede de emalhar.

O professor trouxe a fórmula da planilha das viagens: `S = U/(J*(N/1000))`, ou captura (kg) ÷ (dias no mar × rede
em km). Planilha: `Dados do tubarão com redes de emalhar + Mes v3.xls`, aba `Tubarão rede PES=MLH (2)`, 5.777
viagens; fica com o professor, fora do repositório. Os dias no mar contam a saída e a chegada.

A CPUE do conjunto é a média simples da coluna S por mês de chegada e tipo de barco: MB = BMP + BAM + BIM + BIN;
MC = CAM; SB = BPP. Assim, as 424 linhas batem (diferença menor que 0,5%, de arredondamento). CAN e MON ficaram fora.

O manuscrito confirma: a legenda da Figura 3 diz "CPUE (kg/1,000m of gillnet/day)", e a tabela dos barcos define MC, canoa
motorizada (menos de 8 m); SB, barco pequeno (8 a 11,9 m); MB, barco de porte médio (mais de 12 m).

Não é por 100 m. O registro SB de janeiro de 1996 (10,10) é uma viagem só: 100 kg em 11 dias, com 900 m de rede. Dá 10,10 por
quilômetro e 1,01 por 100 m. A versão `+ Mes_2.xls` traz a CPUE por 100 m, dez vezes menor que a do conjunto.

Atenção: outras versões da planilha trazem uma coluna de CPUE dez ou cem vezes menor que a S. A escala do conjunto é a da v3.

## Usos secundários (13/10/2026)

Kruskal-Wallis: `comparar_medianas(cpue_tubarao, cpue, embarcacao)` compara a CPUE dos três tipos de barco. Os registros de um tipo ao longo dos anos não são independentes; leia o valor de p como aproximado.
