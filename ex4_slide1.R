# dados
X <- c(7,11,9,14,12,8,17,13,10,21,15,32)
n <- length(X) # tamanho da amostra
median(X)


# Bootstrap
B <- 2000
vector.boot <- numeric(B)

for(b in 1:B){
  Id.boot <- sample(x=X,size = n,replace = TRUE)
  vector.boot[b] <- median(Id.boot)
}

x11()
hist(vector.boot)
sort(unique(vector.boot))
table(vector.boot)

mean(vector.boot)
sd(vector.boot)
quantile(vector.boot, c(0.025, 0.975))
