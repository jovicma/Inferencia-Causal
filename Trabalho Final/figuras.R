library(ggplot2)
# Gera fig_mu_pi.png (μ e π nos 4 cenários). Rode com a pasta do trabalho como diretório.
source("simulacao.R")
g <- expand.grid(x1 = seq(0, 1, length.out = 150), x2 = seq(0, 1, length.out = 150))
rot <- c(S1_suave = "S1 suave", S2_ingreme = "S2 íngreme", S3_degrau = "S3 degrau", S4_controle = "S4 controle")
df <- do.call(rbind, lapply(names(cenarios_mu), function(s) {
  mu <- cenarios_mu[[s]](g$x1, g$x2)
  data.frame(g, cenario = rot[[s]], mu = mu, pi = propensao(mu, g$x1, g$x2))
}))
df$cenario <- factor(df$cenario, levels = rot)
tema <- theme_minimal(base_size = 11) + theme(panel.grid = element_blank(), axis.text = element_text(size = 7))
p1 <- ggplot(df, aes(x1, x2, fill = mu)) + geom_raster() + facet_wrap(~cenario, nrow = 1) + coord_equal() +
  scale_fill_gradient2(low = "#2166ac", mid = "white", high = "#b2182b", name = expression(mu(x))) +
  scale_x_continuous(breaks = c(0, .5, 1)) + scale_y_continuous(breaks = c(0, .5, 1)) +
  labs(x = NULL, y = expression(x[2])) + tema
p2 <- ggplot(df, aes(x1, x2, fill = pi)) + geom_raster() + facet_wrap(~cenario, nrow = 1) + coord_equal() +
  scale_fill_viridis_c(name = expression(pi(x)), limits = c(0, 1)) +
  scale_x_continuous(breaks = c(0, .5, 1)) + scale_y_continuous(breaks = c(0, .5, 1)) +
  labs(x = expression(x[1]), y = expression(x[2])) + tema + theme(strip.text = element_blank())
png("fig_mu_pi.png", width = 7, height = 3.9, units = "in", res = 200)
grid::grid.newpage(); grid::pushViewport(grid::viewport(layout = grid::grid.layout(2, 1)))
print(p1, vp = grid::viewport(layout.pos.row = 1)); print(p2, vp = grid::viewport(layout.pos.row = 2))
dev.off()
