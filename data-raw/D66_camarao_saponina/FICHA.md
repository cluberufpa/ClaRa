# D66 — Camarão: saponina de soja na dieta e hemolinfa

- Registro: `D66_camarao_saponina`; objeto: `camarao_saponina`.
- Entra em 27/12/2026, aprovado pelo professor na sessão 20 da V1: faltava um experimento com quatro doses
  sorteadas e as repetições linha a linha. É o conjunto principal de `modelar_doses()`.
- Fonte: Kim, Lee e Han (2026), Zenodo, DOI 10.5281/zenodo.21988608; **CC BY 4.0**.
- Dimensões: **36 × 7**; unidade experimental: tanque (12); subamostra: camarão (3 por tanque).
- Natureza: real. Situação: revisado.

## Colunas

| Coluna | Na fonte (aba `Hemolymph`) |
|---|---|
| `tanque` | `Tank`, 1 a 12 |
| `camarao` | número do camarão no tanque, tirado de `Sample` (1-1, 1-2...) |
| `saponina_g_kg` | `Treatment`: SS0, SS4, SS8, SS12 = 0, 4, 8, 12 g/kg |
| `ast_u_l`, `alt_u_l` | `AST_U_L`, `ALT_U_L` |
| `sod_u_ml` | `SOD_U_mL` |
| `lisozima_u_ml` | `Lysozyme_U_mL` |

## Conferência (`aov()` e `poly()`, com a média de cada tanque, n 12)

- SOD: F(3, 8) = 10,49, p 0,004; linear 1,14, p 0,316; quadrático 29,88, p < 0,001; cúbico 0,46, p 0,516.
  Máximo em 6,35 g/kg (IC 95%: 5,57 a 7,28), dentro da faixa.
- AST F 0,44; ALT 0,67; lisozima 1,44: sem efeito.

## Limites

- A SOD foi a única, de nove medidas do estudo examinadas, com efeito das doses. Crescimento, conversão, sobrevivência e
  digestibilidade da proteína não mudaram: a dose de máxima SOD não é a dose que engorda mais.
- A dose é da preparação comercial de saponina, e não da saponina pura.
- Três tanques por dose: 8 graus de liberdade no erro.

Reproduzir na raiz: `source("data-raw/D66_camarao_saponina/preparar.R")`.
