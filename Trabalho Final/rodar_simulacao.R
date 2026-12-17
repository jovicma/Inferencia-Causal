# Roda a simulação completa: 4 cenários em paralelo (um por núcleo).
# No RStudio: abra este arquivo e use "Source as Background Job",
# com o diretório de trabalho na pasta do trabalho.
library(parallel)

R_rep <- 200
dir_trab <- getwd()
n_nucleos <- min(4, max(1, detectCores() - 1))

cl <- makeCluster(n_nucleos)
clusterCall(cl, setwd, dir_trab)
clusterEvalQ(cl, source("simulacao.R"))
clusterExport(cl, "R_rep")

inicio <- Sys.time()
res_lista <- parLapply(cl, c("S1_suave", "S2_ingreme", "S3_degrau", "S4_controle"),
                       function(nome) rodar_cenario(nome, R = R_rep))
stopCluster(cl)
print(Sys.time() - inicio)

source("simulacao.R")
res <- do.call(rbind, res_lista)
saveRDS(res, paste0("res_completo_R", R_rep, ".rds"))
print(metricas(res))
