# D65 — Artêmia: eclosão por luz, temperatura e salinidade

- Registro: `D65_artemia_eclosao`; objeto: `artemia_eclosao`.
- Entra em 27/12/2026, aprovado pelo professor na sessão 19 da V1: faltava um conjunto com dois fatores
  numéricos cruzados. Pedido dele: formato *tidy*, só com o que o estudo usa. Candidato a exemplo do livro.
- Fonte: Arun et al. (2017), *Scientific Reports* 7:40394, DOI 10.1038/srep40394, Tabela 3; **CC BY 4.0**.
- Dimensões: **18 × 5**; unidade: garrafa de 600 mL com cistos em incubação.
- Natureza: real. Situação: revisado.

## Colunas

| Coluna | Na fonte |
|---|---|
| `ensaio` | `Run` |
| `fotoperiodo_h` | `Photoperiod`, em código: -1, 0, 1 = 0, 12, 24 h |
| `temperatura_c` | `Temperature`: 22, 27, 32 °C |
| `salinidade_ppt` | `Salinity`: 28, 33, 38 ppt |
| `eclosao_pct` | `Hatching percentage` |

Saíram `Hatching time` (outra resposta) e `wholeplot` (repete o fotoperíodo). Os dois seguem em
`fonte/tabela_3.csv`.

## Conferência (`lm()`): eclosão por luz e temperatura

Segunda ordem F(3, 12) = 26,12, p < 0,001; R² de 0,779 (plano) para 0,971. Máximo em 23,8 h e 26,2 °C; a
região de confiança sai dos dados, e a ClaRa o classifica como `"impreciso"`.

## Limites

- O sorteio foi restrito (*split-split-plot*): três conjuntos de aquários, um por fotoperíodo; dentro de cada
  um, um aquário por temperatura; dentro do aquário, garrafas com salinidades sorteadas. O efeito do
  fotoperíodo não tem repetição de verdade.
- As seis repetições do centro estavam no mesmo aquário: não servem para testar a falta de ajuste.
- A salinidade fica no erro quando se usam só luz e temperatura. Os autores ajustaram os três fatores por REML
  e acharam interação entre temperatura e salinidade (p = 0,041).

Reproduzir na raiz: `source("data-raw/D65_artemia_eclosao/preparar.R")`.
