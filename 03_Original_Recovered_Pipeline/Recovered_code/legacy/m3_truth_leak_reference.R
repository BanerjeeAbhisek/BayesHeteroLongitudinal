library(MASS)
library()
library(GIGrvg)
library(mvtnorm)
library(invgamma)

h.mat <- function(ni, tt, rho) {
  H <- matrix(0, nrow=ni, ncol=ni)
  for (i in 1:ni) {
    for (j in 1:ni) {
      H[i,j] = rho^(abs(tt[j]-tt[i]))
    }
  }
  return (H)
}


m3 <- function(data, n.sim) {
  
  #### Notes ####
  ## n:     number of subjects
  ## ni:    number of time points
  ## y:     response
  ## x.mat: covariates
  ## tt:    time points
  
  x.mat <- data$fixed.eff
  p <- dim(x.mat)[2]
  y.mat <- data$data
  y <- array(t(data$data))
  n <- dim(data$data)[1]
  ni <- dim(data$data)[2]
  tt <- 1:ni
  
  #### Initializations ####
  beta = runif(p,0,100)
  b = rnorm(n,0,1)
  b.mat <- matrix(rep(b, each=ni), nrow=n, byrow=TRUE)
  w.mat = matrix(rnorm(n*ni, 0, 1), nrow=n)
  lambda.r = array(1, n)
  lambda.s = array(1, n)
  tau.r = 0.5
  mh.sig.tau.r <- 0.5
  tau.s = 1
  mh.sig.tau.s <- 0.5
  rho.est = get.rho.est(data$data)
  rho = rep(mean(rho.est[!is.nan(rho.est)]), n)
  # rho = rep(0,n)
  mu.rho <- mean(get.rho.est(data$data))
  sigma.rho <- sd(get.rho.est(data$data))
  mh.sig.rho <- 0.25
  c = 1; d = 1  ## IG Prior for sigma.s^2
  sigma = 2.5
  mh.sig.sigma <- 0.5
  alpha.r=0.3
  mh.sig.alpha.r <- 0.5
  alpha.s = 3
  mh.sig.alpha.s <- 0.5
  gamma.r = 1
  gamma.s = 1
  M.r <- 10
  M.s <- 10
  
  kappa <- sigma^2/(sigma^2 + (ni*lambda.r^2*tau.r^2))
  Sigma<-diag(rep(sigma^2, ni))
  Sigma.inv <- diag(rep(1/sigma^2, ni))
  
  #### MCMC Configuration
  n.chain <- 1 # not being used
  n.sim <- n.sim # not being used
  thin <- 1 # not being used
  burn <- 1000
  
  
  #### Storing Parameters ####
  
  save.beta <- array(0,dim=c(n.sim,p,n.chain))
  
  save.b <- array(0, dim=c(n.sim, n, n.chain))
  save.lambda.r <- array(0, dim=c(n.sim, n, n.chain))
  save.alpha.r <- array(0, dim=c(n.sim, n.chain))
  save.gamma.r <- array(0, dim=c(n.sim, n.chain))
  save.tau.r <- array(0, dim=c(n.sim, n.chain))
  
  save.w <- array(0, dim=c(n.sim, n*ni, n.chain))
  save.lambda.s <- array(0, dim=c(n.sim, n, n.chain))
  save.alpha.s <- array(0, dim=c(n.sim, n.chain))
  save.gamma.s <- array(0, dim=c(n.sim, n.chain))
  save.tau.s <- array(0, dim=c(n.sim, n.chain))
  save.rho <- array(0, dim=c(n.sim, n, n.chain))
  save.mu.rho <- array(0, dim=c(n.sim, n.chain))
  
  save.M.r <- array(0, dim=c(n.sim, n.chain))
  save.M.s <- array(0, dim=c(n.sim, n.chain))
  save.sigma <- array(0, dim=c(n.sim, n.chain))
  
  acc.alpha.r.total <- acc.tau.r.total <- 0
  acc.alpha.s.total <- acc.tau.s.total <- 0
  acc.rho <- rep(0,n)
  acc.rho.total <- rep(0, n)
  acc.sigma.total <- 0
  
  for (iter in 1:n.sim) {
    i.chain = 1
    #### Updating beta ####
    
    # S.beta = ni * solve(t(x.mat)%*%x.mat)
    # S.beta = sigma^2 * solve(t(x.mat)%*%x.mat)/ni
    # mu.beta = 1/(sigma^2) * (S.beta %*% (t(x.mat) %*% apply(y.mat - b.mat - w.mat, 1, sum)))
    # beta <- mvrnorm(1, mu.beta, S.beta)
    # beta <- c(20,1)
    
    Sigma.beta.inv <- matrix(0, nrow=p, ncol=p)
    mu.beta <- array(0, p)
    for (i in 1:n) {
      xi.mat <- matrix(rep(x.mat[i,],ni), nrow=ni, byrow=TRUE)
      Sigma.beta.inv <- Sigma.beta.inv + (t(xi.mat) %*% xi.mat)
      mu.beta <- mu.beta + 1/sigma^2 * array(t(xi.mat) %*% (y.mat[i,]-b.mat[i,]-w.mat[i,]))
    }
    Sigma.beta <- sigma^2 * solve(Sigma.beta.inv)
    mu.beta <- Sigma.beta %*% mu.beta
    beta <- mvrnorm(1, mu.beta, Sigma.beta)
    beta <- c(20,1,5)
    
    
    #### Updating b & kappa ####
    
    kappa <-  sigma^2/(sigma^2 + (ni*lambda.r^2*tau.r^2))
    mu.b = (1-kappa) * 
      apply(y.mat - matrix(rep(x.mat%*%beta, times=ni), nrow=n, byrow=FALSE) - w.mat, 1, mean)
    Sigma.b = diag(sigma^2 * (1-kappa)/ni)
    for (i in 1:n) {
      b[i] <- rnorm(1, mean=mu.b[i], sd=sqrt(Sigma.b[i,i]))
      while (abs(b[i]) > 20) {
        b[i] <- rnorm(1, mean=mu.b[i], sd=sqrt(Sigma.b[i,i]))
      }
    }
    # b <- mvrnorm(1, as.matrix(mu.b), Sigma.b)
    # b <- mu.b + mvrnorm(1, rep(0,n), diag(1, n)) * sigma * sqrt((1-kappa)/ni)
    # b.mat <- matrix(rep(b, each=ni), nrow=n, byrow=TRUE)
    b <- data$rand.eff
    b.mat <- matrix(rep(data$rand.eff, each=ni), nrow=n, byrow=TRUE)
    
    
    #### Updating lambda.r ####
    
    for (i in 1:n) {
      lambda.r[i] <- sqrt(rgig(1, lambda=alpha.r-1/2, chi=b[i]^2/tau.r^2, psi=1/(gamma.r^2)))
      while (lambda.r[i] > 50) {
        lambda.r[i] <- sqrt(rgig(1, lambda=alpha.r-1/2, chi=b[i]^2/tau.r^2, psi=1/(gamma.r^2)))
      }
    }
    # lambda.r <- sqrt(lambda.r.sp)
    
    
    #### Updating alpha.r ####
    
    alpha.r.new <- exp(mh.sig.alpha.r^2 * rnorm(1)) * alpha.r
    while (alpha.r.new < 0) {
      alpha.r.new <- exp(mh.sig.alpha.r^2 * rnorm(1)) * alpha.r
    }
    
    mh.alpha.r.logratio <-
      -2*log(alpha.r.new) - alpha.r.new - M.r/(2*alpha.r.new*gamma.r^2*tau.r^2) -
      (-2*log(alpha.r) - alpha.r - M.r/(2*alpha.r*gamma.r^2*tau.r^2)) +
      n*(log(gamma(alpha.r)) - log(gamma(alpha.r.new))) +
      (alpha.r.new-alpha.r) * (-n*(log(2) + 2*log(gamma.r)) + 2*sum(log(lambda.r)))
    prob.alpha.r <- min(1, exp(mh.alpha.r.logratio))
    acc.alpha.r <- sample(c(1,0), 1, prob = c(prob.alpha.r, 1-prob.alpha.r))
    if (acc.alpha.r) {
      alpha.r <- alpha.r.new
    }
    # alpha.r <- 2
    acc.alpha.r.total <- acc.alpha.r.total + acc.alpha.r
    
    
    #### Updating gamma.r^{-2} ####
    
    gamma.r <- 1/sqrt(rgamma(1, shape=n*alpha.r+2, 
                             rate = M.r/(2*alpha.r*tau.r^2) + 1/2*sum(lambda.r^2)))
    # gamma.r <- 1.2
    
    
    #### Updating tau.r ####
    
    tau.r.new <- exp(mh.sig.tau.r^2 * rnorm(1)) * tau.r
    while(tau.r.new > 20) {
      tau.r.new <- exp(mh.sig.tau.r^2 * rnorm(1)) * tau.r
    }
    
    mh.tau.r.logratio <- (n+5)*(log(tau.r)-log(tau.r.new)) +
      log(sigma^2 + tau.r^2) - log(sigma^2 + tau.r.new^2) +
      (-(1/tau.r.new^2-1/tau.r^2)*(M.r/(2*alpha.r*gamma.r^(2)) + 1/2*sum(b^2/lambda.r^2)))
    prob.tau.r <- min(1, exp(mh.tau.r.logratio))
    acc.tau.r <- sample(c(1,0), 1, prob=c(prob.tau.r, 1-prob.tau.r))
    if (acc.tau.r) {
      tau.r <- tau.r.new
    }
    # tau.r <- 1.6
    # tau.r <- 1/sqrt(rgamma(1, 0.5+n/2+4, 0.5+0.5*sum(b^2/lambda.r^2)+M.r/(2*alpha.r*gamma.r^2)))
    # tau.r <- 0.1
    acc.tau.r.total <- acc.tau.r.total + acc.tau.r
    
    
    #### Updating M.r ####
    
    M.r <- rgamma(1, shape=3, rate=1/(2*alpha.r*gamma.r^2*tau.r^2))
    while (M.r > 20) {
      M.r <- rgamma(1, shape=3, rate=1/(2*alpha.r*gamma.r^2*tau.r^2))
    }
    
    
    #### Updating w ####
    
    for (i in 1:n) {
      h.inv <- solve(h.mat(ni,tt,rho[i]))
      idx <- (i-1)*ni + (1:ni)
      temp.mult <- solve(diag(1, ni) + 1/(lambda.s[i]^2*tau.s^2) * Sigma %*% h.inv)
      mu.w <- temp.mult %*% (y.mat[i,] - rep(x.mat[i,]%*%beta + b[i], times=ni))
      Sigma.w <- solve(Sigma.inv + 1/(lambda.s[i]^2*tau.s^2) * h.inv)
      w.mat[i,] <- mvrnorm(1, mu.w, Sigma.w)
    }
    # w.mat <- w.mat.sp
    w.mat <- data$serial.eff
    
    
    #### Updating lambda.s ####
    
    for (i in 1:n) {
      h.inv <- solve(h.mat(ni, tt, rho[i]))
      lambda.s[i] <- sqrt(rgig(1, lambda=alpha.s-ni/2, chi=(t(w.mat[i,]) %*% h.inv %*% w.mat[i,])/tau.s^2, psi=1/(gamma.s^2)))
      while (lambda.s[i] > 50 | lambda.s[i] < 0.01) {
        lambda.s[i] <- sqrt(rgig(1, lambda=alpha.s-ni/2, chi=(t(w.mat[i,]) %*% h.inv %*% w.mat[i,])/tau.s^2, psi=1/(gamma.s^2)))
      }
    }
    # lambda.s <- sqrt(lambda.s.sp)
    
    
    #### Updating alpha.s ####
    
    alpha.s.new <- exp(mh.sig.alpha.s^2 * rnorm(1)) * alpha.s
    while (alpha.s.new < 0) {
      alpha.s.new <- exp(mh.sig.alpha.s^2 * rnorm(1)) * alpha.s
    }
    
    mh.alpha.s.logratio <-
      -2*log(alpha.s.new) - alpha.s.new - M.s/(2*alpha.s.new*gamma.s^2*tau.s^2) -
      (-2*log(alpha.s) - alpha.s - M.s/(2*alpha.s*gamma.s^2*tau.s^2)) +
      n*(log(gamma(alpha.s)) - log(gamma(alpha.s.new))) +
      (alpha.s.new-alpha.s) * (-n*(log(2) + 2*log(gamma.s)) + 2*sum(log(lambda.s)))
    prob.alpha.s <- min(1, exp(mh.alpha.s.logratio))
    acc.alpha.s <- sample(c(1,0), 1, prob = c(prob.alpha.s, 1-prob.alpha.s))
    if (acc.alpha.s) {
      alpha.s <- alpha.s.new
    }
    # alpha.s <- 2
    acc.alpha.s.total <- acc.alpha.s.total + acc.alpha.s
    
    
    #### Updating gamma.s^{-2} ####
    
    gamma.s <- 1/sqrt(rgamma(1, shape=n*alpha.s+2, 
                             rate = M.s/(2*alpha.s*tau.s^2) + 1/2*sum(lambda.s^2)))
    # gamma.s <- 1.2
    
    
    #### Updating tau.s ####
    
    tau.s.new <- exp(mh.sig.tau.s^2 * rnorm(1)) * tau.s
    while(tau.s.new > 20 | tau.s.new < 0.01) {
      tau.s.new <- exp(mh.sig.tau.s^2 * rnorm(1)) * tau.s
    }
    
    temp.sum <- 0
    for (i in 1:n) {
      temp.sum <- temp.sum + 
        (t(w.mat[i,]) %*% solve(h.mat(ni,tt,rho[i])) %*% w.mat[i,])/lambda.s[i]^2
    }
    
    mh.tau.s.logratio <- (n*ni+5)*(log(tau.s)-log(tau.s.new)) +
      log(sigma^2 + tau.s^2) - log(sigma^2 + tau.s.new^2) +
      (-(1/tau.s.new^2-1/tau.s^2)*(M.s/(2*alpha.s*gamma.s^(2)) + 1/2*temp.sum))
    prob.tau.s <- min(1, exp(mh.tau.s.logratio))
    acc.tau.s <- sample(c(1,0), 1, prob=c(prob.tau.s, 1-prob.tau.s))
    if (acc.tau.s) {
      tau.s <- tau.s.new
    }
    # tau.s <- 1.6
    acc.tau.s.total <- acc.tau.s.total + acc.tau.s
    
    
    #### Updating rho ####
    
    # For heterogeneous correlation
    for (i in 1:n) {
      rho.new <- runif(1, max(rho[i]-mh.sig.rho, 0), min(rho[i]+mh.sig.rho, 1))
      # rho.new <- runif(1,-0.5,0.5) + rho
      # while (rho.new > 1 | rho.new < -1) {
      #   rho.new <- 2/pi * atan(tan(pi*rho[i]/2) + mh.sig.rho^2*rnorm(1))
      #   # rho.new <- runif(1,-0.2,0.2) + rho
      # }

      l.new <- dmvnorm(w.mat[i,], mean=rep(0,ni), sigma = lambda.s[i]^2*tau.s^2*h.mat(ni,tt,rho.new), log=TRUE)
      l.current <- dmvnorm(w.mat[i,], mean=rep(0,ni), sigma = lambda.s[i]^2*tau.s^2*h.mat(ni,tt,rho[i]), log=TRUE)
      prob.rho <- min(1, exp(l.new - l.current))

      acc.rho[i] <- sample(c(1,0), 1, prob=c(prob.rho, 1-prob.rho))
      if (acc.rho[i]) {
        # rho[i] <- rho.new
        rho[i] <- 0.25
      }
      # rho <- 0.25
      acc.rho.total[i] <- acc.rho.total[i] + acc.rho[i]
    }
    
    # # For homogeneous correlation
    # rho.new <- runif(1, max(rho[1]-mh.sig.rho, -1), min(rho[1]+mh.sig.rho, 1))
    # l.new = l.current = 0
    # for (i in 1:n) {
    #   l.new <- l.new + dmvnorm(w.mat[i,], mean=rep(0,ni), sigma = lambda.s[i]^2*tau.s^2*h.mat(ni,tt,rho.new), log=TRUE)
    #   l.current <- l.current + dmvnorm(w.mat[i,], mean=rep(0,ni), sigma = lambda.s[i]^2*tau.s^2*h.mat(ni,tt,rho[1]), log=TRUE)
    # }
    # prob.rho <- min(1, exp(l.new-l.current))
    # acc.rho[1] <- sample(c(1,0), 1, prob=c(prob.rho, 1-prob.rho))
    # if (acc.rho[1]) {
    #   rho <- rep(rho.new, n)
    # }
    
    
    #### Updating mu.rho ####
    
    # mu.rho <- rnorm(1, sum(rho)/(n+1), sd=sigma.rho/sqrt(n+1))
    # while (mu.rho > 1 | mu.rho < -1) {
    #   mu.rho <- rnorm(1, sum(rho)/(n+1), sd=sigma.rho/sqrt(n+1))
    # }
    
    
    #### Updating sigma^2 ####
    
    sigma.new <- sqrt(exp(mh.sig.sigma^2 * rnorm(1)) * sigma^2)
    
    # while (sigma.new < 1 | sigma.new > 10) {
    #   sigma.new <- exp(mh.sig.sigma^2 * rnorm(1)) * sigma
    # }
    
    a.sigma <- 1/10; b.sigma <- 1/10
    mh.sigma.logratio <- 
      2*(-a.sigma-1)*(log(sigma.new) - log(sigma)) - b.sigma*(1/sigma.new^2 - 1/sigma^2) +
      log(sigma^2 + tau.r^2) - log(sigma.new^2 + tau.r^2) +
      log(sigma^2 + tau.s^2) - log(sigma.new^2 + tau.s^2) +
      (n*ni-2)*(log(sigma) - log(sigma.new)) + (-1/2)*(1/(sigma.new^2) - 1/(sigma^2))*
      sum((y.mat - matrix(rep(x.mat%*%beta, times=ni), nrow=n, byrow=FALSE) - b.mat - w.mat)^2)
    prob.sigma <- min(1, exp(mh.sigma.logratio))
    acc.sigma <- sample(c(1,0), 1, prob=c(prob.sigma, 1-prob.sigma))
    if (acc.sigma) {
      sigma <- sigma.new
    }
    # sigma <- 1.6
    Sigma<-diag(rep(sigma^2, ni))
    Sigma.inv<-diag(rep(1/sigma^2, ni))
    acc.sigma.total <- acc.sigma.total + acc.sigma
    sigma <- 2.5
    
    
    #### Updating M.s ####
    
    M.s <- rgamma(1, shape=3, rate=1/(2*alpha.s*gamma.s^2*tau.s^2))
    while (M.s > 50) {
      M.s <- rgamma(1, shape=3, rate=1/(2*alpha.s*(gamma.s^2)*(tau.s^2)))
    }
    
    
    #### Updating temporary parameters ####
    kappa <-  sigma^2/(sigma^2 + (ni*lambda.r^2*tau.r^2))
    Sigma<-diag(rep(sigma^2, ni))
    Sigma.inv<-diag(rep(1/sigma^2, ni))
    
    
    #### Saving Parameters ####
    
    save.beta[iter,,i.chain] <- beta
    
    save.b[iter,,i.chain] <- b
    save.lambda.r[iter,,i.chain] <- lambda.r
    save.alpha.r[iter,i.chain] <- alpha.r
    save.gamma.r[iter,i.chain] <- gamma.r
    save.tau.r[iter,i.chain] <- tau.r
    
    save.w[iter,,i.chain] <- array(t(w.mat))
    save.lambda.s[iter,,i.chain] <- lambda.s
    save.alpha.s[iter,i.chain] <- alpha.s
    save.gamma.s[iter,i.chain] <- gamma.s
    save.tau.s[iter,i.chain] <- tau.s
    save.rho[iter,,i.chain] <- rho
    save.mu.rho[iter, i.chain] <- mu.rho
    
    save.M.r[iter,i.chain] <- M.r
    save.M.s[iter,i.chain] <- M.s
    save.sigma[iter,i.chain] <- sigma
    
    if (iter %% 200 == 0) print(iter)
  }
  
  return (
    list(beta = save.beta,
         b = save.b,
         lambda.r = save.lambda.r,
         alpha.r = save.alpha.r,
         gamma.r = save.gamma.r,
         tau.r = save.tau.r,
         M.r = save.M.r,
         w = save.w,
         lambda.s = save.lambda.s,
         alpha.s = save.alpha.s,
         gamma.s = save.gamma.s,
         tau.s = save.tau.s,
         M.s = save.M.s,
         rho = save.rho,
         sigma = save.sigma
    )
  )
}

mcmc.diagnostics.m3 <- function(start.iter, n.sim, data, params, create.plot=TRUE,beta_param) {
  n <- dim(data$data)[1]
  ni <- dim(data$data)[2]
  if (create.plot) {
    par(mfrow=c(5,2))
    plot(params$beta[start.iter:n.sim, 1, 1], type="l", col="darkred", ylab="beta[1]")
    plot(params$beta[start.iter:n.sim, 2, 1], type="l", col="darkred", ylab="beta[2]")
    plot(params$b[start.iter:n.sim, 1, 1], type="l", col="darkred", ylab="b[1]")
    hist(apply(params$b[start.iter:n.sim,,1], 2, mean), xlab="b", breaks=seq(-15,15,1))
    plot(params$lambda.r[start.iter:n.sim, 1, 1], type="l", col="darkred", ylab="lambda.r[1]")
    plot(params$tau.r[start.iter:n.sim, 1], type="l", col="darkred", ylab="tau.r")
    plot(params$alpha.r[start.iter:n.sim, 1], type="l", col="darkred", ylab="alpha.r")
    plot(params$gamma.r[start.iter:n.sim, 1], type="l", col="darkred", ylab="gamma.r")
    hist(apply(params$lambda.r[start.iter:n.sim,,1], 2, mean)*mean(params$tau.r[start.iter:n.sim,]), 
         breaks=seq(0,20,0.1), xlab="sigma.r", main=expression(sigma[r]))
    plot(params$sigma[start.iter:n.sim, 1], type="l", col="darkred", ylab="sigma")
    
    par(mfrow=c(5,2))
    plot(params$w[start.iter:n.sim, 1, 1], type="l", col="darkred", ylab="w[1,1]")
    hist(apply(params$w[start.iter:n.sim,,1], 2, mean), xlab="w", breaks=seq(-20,20,1))
    plot(params$lambda.s[start.iter:n.sim, 1, 1], type="l", col="darkred", ylab="lambda.s[1]")
    plot(params$tau.s[start.iter:n.sim, 1], type="l", col="darkred", ylab="tau.s")
    hist(apply(params$lambda.s[start.iter:n.sim,,1], 2, mean)*mean(params$tau.s[start.iter:n.sim,]), breaks=seq(0,10,0.1), xlab="sigma.s")
    plot(params$rho[start.iter:n.sim, 1,1], type="l", col="darkred", ylab="rho")
    hist(apply(params$rho[start.iter:n.sim,,1], 2, mean), xlab="rho", breaks=seq(-1,1,0.1), main="Histogram for rho")
    plot(params$alpha.s[start.iter:n.sim, 1], type="l", col="darkred", ylab="alpha.s")
    plot(params$gamma.s[start.iter:n.sim, 1], type="l", col="darkred", ylab="gamma.s")
    plot(params$sigma[start.iter:n.sim, 1], type="l", col="darkred", ylab="sigma")
  }
  
  y.pred.mat <- matrix(rep(data$fixed.eff %*% apply(params$beta[start.iter:n.sim,,1], 2, mean), each=ni), nrow=n, byrow=TRUE) + 
    matrix(rep(apply(params$b[start.iter:n.sim,,1], 2, mean), each=ni), nrow=n, byrow=TRUE) +
    matrix(apply(params$w[start.iter:n.sim,,1], 2, mean), nrow=n, byrow=TRUE)
  y.pred <- array(t(y.pred.mat))
  cov.y <- cov(data$data)[lower.tri(cov(data$data), diag=TRUE)]
  cov.y.pred <- cov(y.pred.mat)[lower.tri(cov(y.pred.mat), diag=TRUE)]
  
  return (
    list(beta.mean = apply(params$beta[start.iter:n.sim,,1], 2, mean),
         beta.sd = apply(params$beta[start.iter:n.sim,,1], 2, sd),
         b.mean = apply(params$b[start.iter:n.sim,,1], 2, mean),
         b.sd = apply(params$b[start.iter:n.sim,,1], 2, sd),
         lambda.r.mean = apply(params$lambda.r[start.iter:n.sim,,1], 2, mean),
         lambda.r.sd = apply(params$lambda.r[start.iter:n.sim,,1], 2, sd),
         alpha.r.mean = mean(params$alpha.r[start.iter:n.sim,1]),
         alpha.r.sd = sd(params$alpha.r[start.iter:n.sim,1]),
         gamma.r.mean = mean(params$gamma.r[start.iter:n.sim,1]),
         gamma.r.sd = sd(params$gamma.r[start.iter:n.sim,1]),
         tau.r.mean = mean(params$tau.r[start.iter:n.sim,1]),
         tau.r.sd = sd(params$tau.r[start.iter:n.sim,1]),
         w.mean = apply(params$w[start.iter:n.sim,,1], 2, mean),
         w.sd = apply(params$w[start.iter:n.sim,,1], 2, sd),
         lambda.s.mean = apply(params$lambda.s[start.iter:n.sim,,1], 2, mean),
         lambda.s.sd = apply(params$lambda.s[start.iter:n.sim,,1], 2, sd),
         alpha.s.mean = mean(params$alpha.s[start.iter:n.sim,1]),
         alpha.s.sd = sd(params$alpha.s[start.iter:n.sim,1]),
         gamma.s.mean = mean(params$gamma.s[start.iter:n.sim,1]),
         gamma.s.sd = sd(params$gamma.s[start.iter:n.sim,1]),
         tau.s.mean = mean(params$tau.s[start.iter:n.sim,1]),
         tau.s.sd = mean(params$tau.s[start.iter:n.sim,1]),
         rho.mean = apply(params$rho[start.iter:n.sim,,1], 2, mean),
         rho.sd = apply(params$rho[start.iter:n.sim,,1], 2, sd),
         sigma.mean = mean(params$sigma[start.iter:n.sim,1]),
         sigma.sd = sd(params$sigma[start.iter:n.sim,1]),
         y.pred = y.pred,
         y.msd = mean((data$data - y.pred.mat)^2),
         beta.msd = mean((apply(params$beta[start.iter:n.sim,,1], 2, mean)-beta_param)^2),
         beta.msrd = mean((apply(params$beta[start.iter:n.sim,,1], 2, mean)-beta_param)^2/beta_param),
         cov.msd.gamma = mean((cov.y - cov.y.pred)^2), 
         cov.msrd.gamma = mean((cov.y - cov.y.pred)^2/cov.y) 
    )
  )
}
