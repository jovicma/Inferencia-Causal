# Inferência Causal

Trabalhos da disciplina *Inferência Causal* (pós-graduação, UFRJ, 2026.2, Prof. Widemberg Nobre), feitos em R e Quarto.
Autor: João Victor Barboza.

## Conteúdo

| Pasta / arquivo | Tema |
|---|---|
| `Trabalho1.qmd` / `.html` e `Estimação da mediana via bootstrap + Espaços de Hilbert.pdf` | **Estimação da mediana via bootstrap + Espaços de Hilbert**: estimação, reamostragem, distribuição bootstrap e intervalo de confiança para a mediana; noções de espaços de Hilbert |
| `Trabalho2.qmd` / `.html` e `Inferência sob dados faltantes_ MCAR, MAR e MNAR.pdf` | **Inferência sob dados faltantes (MCAR, MAR e MNAR)**: por que a análise de casos completos falha, estimadores sob MCAR/MAR e estudo de simulação comparando quatro estimadores |
| `ex4_slide1.R` | Exercício de aula: bootstrap da mediana numa amostra pequena |
| `Trabalho Final/` | **Viés induzido por regularização e a forma da função prognóstica**: uma variação do Exemplo 1 de Hahn, Murray e Carvalho (2020) |

## Trabalho final

Estudo de simulação (n = 250, 200 réplicas por cenário, ATE verdadeiro τ = 1) sob seleção direcionada, variando a
nitidez do degrau da função prognóstica μ(x) em quatro cenários. Compara BART, BART com escore de propensão estimado,
BCF (*Bayesian Causal Forests*) e BCF com o escore verdadeiro, usando o pacote `stochtree`.

- O viés do BART cresce com a nitidez do degrau diagonal de μ (≈ 0,21 no cenário suave, 0,89 no íngreme e 2,30 no degrau) e cai quando o degrau é alinhado a um eixo (0,16).
- Incluir o escore de propensão estimado é o que reduz o viés; a parametrização separada do BCF não trouxe ganho adicional com efeito homogêneo.
- Quando π tem a mesma geometria difícil de μ, o escore é mal estimado e o viés reaparece (≈ 1,0 a 1,15 no cenário degrau, com cobertura de 9–13%); com o escore verdadeiro, o viés desaparece em todos os cenários (cobertura de 92–96%).

Arquivos:

- `relatorio.qmd` / `relatorio.pdf`: relatório (com o código da simulação no apêndice) e `referencias.bib`;
- `simulacao.R`: mecanismo gerador, cenários, estimadores e métricas;
- `rodar_simulacao.R`: roda os quatro cenários em paralelo e salva `res_completo_R200.rds`;
- `figuras.R`: gera `fig_mu.png`, `fig_pi.png` e `fig_mu_pi.png`;
- `res_*_R200.rds`: resultados da simulação usados no relatório.

## Como reproduzir

Requisitos: R com `stochtree`, `ggplot2` e `parallel`; Quarto (com TinyTeX) para os PDFs.

Com a pasta `Trabalho Final/` como diretório de trabalho (ou abrindo `Trabalho Final.Rproj`):

```r
source("rodar_simulacao.R")   # 4 cenários × 200 réplicas; salva res_completo_R200.rds
source("figuras.R")
```

Depois, `quarto render relatorio.qmd`. Os trabalhos 1 e 2 são autocontidos: `quarto render Trabalho1.qmd` e `quarto render Trabalho2.qmd`.
