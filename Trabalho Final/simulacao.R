# =====================================================================
# Trabalho final - Inferência Causal
# Exemplo 1 de Hahn, Murray e Carvalho (2020) com variações em mu(x1, x2)
# =====================================================================
library(stochtree)

# ---------------------------------------------------------------------
# 1. Cenários para a função prognóstica mu(x1, x2) = E[Y(0) | x1, x2]
#    Todos variam em [-3, 3], como na Figura 3 do artigo.
# ---------------------------------------------------------------------
cenarios_mu <- list(
  S1_suave    = function(x1, x2) 6 * pnorm(2 * (x1 - x2)) - 3,
  S2_ingreme  = function(x1, x2) 6 * pnorm(8 * (x1 - x2)) - 3,
  S3_degrau   = function(x1, x2) 3 * sign(x1 - x2),
  S4_controle = function(x1, x2) 6 * pnorm(8 * (x1 - 0.5)) - 3
)

# Escore de propensão: equação (4.5) do artigo (crescente em mu)
propensao <- function(mu, x1, x2) {
  0.8 * pnorm(mu / (0.1 * (2 - x1 - x2) + 0.25)) + 0.025 * (x1 + x2) + 0.05
}

# ---------------------------------------------------------------------
# 2. Geração de uma base. Efeito homogêneo tau = 1:
#    Y = mu(x1, x2) + Z + erro  (equivalente ao artigo com tau = -1)
# ---------------------------------------------------------------------
gerar_dados <- function(mu_fun, n = 250) {
  x1 <- runif(n)
  x2 <- runif(n)
  mu <- mu_fun(x1, x2)
  e  <- propensao(mu, x1, x2)
  z  <- rbinom(n, 1, e)
  y  <- mu + z + rnorm(n)
  list(X = cbind(x1 = x1, x2 = x2), z = z, y = y, mu = mu, e = e)
}

# ---------------------------------------------------------------------
# 3. Ajuste dos estimadores numa mesma base
#    - BART      : g-computation com (x1, x2, z)
#    - BART + pi : g-computation com (x1, x2, pi_hat, z)
#    - BCF       : mu(x, pi_hat) + z * tau(x)
#    - BCF oráculo: BCF com o pi verdadeiro (diagnóstico)
#    O mesmo pi_hat é usado em BART + pi e no BCF, de modo que a
#    diferença entre os dois isola a parametrização separada de tau(x).
# ---------------------------------------------------------------------
resumo_posteriori <- function(draws_ate) {
  c(est = mean(draws_ate),
    li  = unname(quantile(draws_ate, 0.025)),
    ls  = unname(quantile(draws_ate, 0.975)))
}

ate_gcomp_bart <- function(X, z, y, semente, num_gfr, num_burnin, num_mcmc) {
  Xz  <- cbind(X, z = z)
  fit <- bart(X_train = Xz, y_train = y,
              num_gfr = num_gfr, num_burnin = num_burnin, num_mcmc = num_mcmc,
              general_params = list(random_seed = semente))
  X1 <- Xz; X1[, "z"] <- 1
  X0 <- Xz; X0[, "z"] <- 0
  dif <- predict(fit, X = X1)$y_hat - predict(fit, X = X0)$y_hat  # n x draws
  resumo_posteriori(colMeans(dif))                                  # ATE por draw
}

ajustar_metodos <- function(dados, semente,
                            num_gfr = 10, num_burnin = 200, num_mcmc = 500) {
  X <- dados$X; z <- dados$z; y <- dados$y

  # Escore de propensão estimado (mesmo procedimento interno do bcf())
  fit_pi <- bart(X_train = X, y_train = z, num_gfr = 10, num_burnin = 0,
                 num_mcmc = 10, general_params = list(random_seed = semente))
  pi_hat <- rowMeans(fit_pi$y_hat_train)

  bart_simples <- ate_gcomp_bart(X, z, y, semente, num_gfr, num_burnin, num_mcmc)
  bart_pi      <- ate_gcomp_bart(cbind(X, pi_hat = pi_hat), z, y, semente,
                                 num_gfr, num_burnin, num_mcmc)

  fit_bcf <- bcf(X_train = X, Z_train = z, y_train = y,
                 propensity_train = pi_hat,
                 num_gfr = num_gfr, num_burnin = num_burnin, num_mcmc = num_mcmc,
                 general_params = list(random_seed = semente))
  bcf_res <- resumo_posteriori(colMeans(fit_bcf$tau_hat_train))

  # Diagnóstico: BCF com o escore de propensão verdadeiro (oráculo, inviável na prática)
  fit_bcf_or <- bcf(X_train = X, Z_train = z, y_train = y,
                    propensity_train = dados$e,
                    num_gfr = num_gfr, num_burnin = num_burnin, num_mcmc = num_mcmc,
                    general_params = list(random_seed = semente))
  bcf_or <- resumo_posteriori(colMeans(fit_bcf_or$tau_hat_train))

  rbind(BART = bart_simples, BART_pi = bart_pi, BCF = bcf_res, BCF_oraculo = bcf_or)
}

# ---------------------------------------------------------------------
# 4. Loop de simulação (salva cada cenário ao terminar)
# ---------------------------------------------------------------------
rodar_cenario <- function(nome, R = 200, n = 250, semente_base = 2026) {
  arquivo <- paste0("res_", nome, "_R", R, ".rds")
  if (file.exists(arquivo)) return(readRDS(arquivo))
  res <- vector("list", R)
  for (r in seq_len(R)) {
    set.seed(semente_base + r)
    dados <- gerar_dados(cenarios_mu[[nome]], n)
    est   <- ajustar_metodos(dados, semente = semente_base + r)
    res[[r]] <- data.frame(cenario = nome, rep = r, metodo = rownames(est),
                           est, row.names = NULL)
    if (r %% 10 == 0) message(nome, ": ", r, "/", R)
  }
  res <- do.call(rbind, res)
  saveRDS(res, arquivo)
  res
}

# ---------------------------------------------------------------------
# 5. Métricas: viés, variância, RMSE e cobertura do IC 95%
# ---------------------------------------------------------------------
metricas <- function(res, tau = 1) {
  grupos <- split(res, list(res$cenario, res$metodo), drop = TRUE)
  out <- lapply(grupos, function(d) {
    data.frame(cenario = d$cenario[1], metodo = d$metodo[1],
               vies = mean(d$est - tau),
               variancia = var(d$est),
               rmse = sqrt(mean((d$est - tau)^2)),
               cobertura = mean(d$li <= tau & tau <= d$ls))
  })
  out <- do.call(rbind, out)
  out[order(out$cenario, out$metodo), ]
}

# ---------------------------------------------------------------------
# Execução: ver rodar_simulacao.R (4 cenários em paralelo).
# Teste rápido com 2 réplicas por cenário:
# res_teste <- do.call(rbind, lapply(names(cenarios_mu), rodar_cenario, R = 2))
# metricas(res_teste)
