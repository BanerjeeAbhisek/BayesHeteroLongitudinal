# Canonical recovered M1 sampler. Dependencies and shared utilities are loaded
# by R/load_project.R.

h.mat <- function(ni, tt, rho) {
  H <- matrix(0, nrow=ni, ncol=ni)
  for (i in 1:ni) {
    for (j in 1:ni) {
      H[i,j] = rho^(abs(tt[j]-tt[i]))
    }
  }
  return (H)
}


m1 <- function(data, n.sim) {
  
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
  tau.r = 1
  mh.sig.tau.r <- 0.5
  rho <- safe_initial_rho(data$data)
  mu.rho <- rho
  sigma.rho <- safe_rho_sd(data$data)
  mh.sig.rho <- 0.25
  sigma.s = runif(1,0,10)
  c = 1; d = 1  ## IG Prior for sigma.s^2
  sigma = runif(1,0,10)
  mh.sig.sigma <- 0.25
  alpha.r=1
  mh.sig.alpha.r <- 0.5
  gamma.r = 1
  M.r <- 10
  
  kappa <- sigma^2/(sigma^2 + (ni*lambda.r^2*tau.r^2))
  Sigma<-diag(rep(sigma^2, ni))
  Sigma.inv <- diag(rep(1/sigma^2, ni))
  
  #### MCMC Configuration
  n.chain <- 1 # not being used
  n.sim <- n.sim
  thin <- 1 # not being used
  burn <- 500 # not being used
  
  
  #### Storing Parameters ####
  
  save.beta <- array(0,dim=c(n.sim,p,n.chain))
  save.b <- array(0, dim=c(n.sim, n, n.chain))
  save.w <- array(0, dim=c(n.sim, n*ni, n.chain))
  save.lambda.r <- array(0, dim=c(n.sim, n, n.chain))
  save.tau.r <- array(0, dim=c(n.sim, n.chain))
  save.rho <- array(0, dim=c(n.sim, n.chain))
  save.mu.rho <- array(0, dim=c(n.sim, n.chain))
  save.sigma.s <- array(0, dim=c(n.sim, n.chain))
  save.alpha.r <- array(0, dim=c(n.sim, n.chain))
  save.gamma.r <- array(0, dim=c(n.sim, n.chain))
  save.sigma <- array(0, dim=c(n.sim, n.chain))
  save.M.r <- array(0, dim=c(n.sim, n.chain))
  acc.rho.total <- acc.alpha.r.total <- acc.tau.r.total <- acc.sigma.total <- 0
  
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
    
    
    #### Updating b & kappa ####
    
    kappa <-  sigma^2/(sigma^2 + (ni*lambda.r^2*tau.r^2))
    mu.b = (1-kappa) * 
      apply(y.mat - matrix(rep(x.mat%*%beta, times=ni), nrow=n, byrow=FALSE) - w.mat, 1, mean)
    Sigma.b = diag(sigma^2 * (1-kappa)/ni)
    for (i in 1:n) {
      b[i] <- rnorm(1, mean=mu.b[i], sd=sqrt(Sigma.b[i,i]))
      while (abs(b[i]) > 20 | abs(b[i]) < 10^(-4)) {
        b[i] <- rnorm(1, mean=mu.b[i], sd=sqrt(Sigma.b[i,i]))
      }
    }
    # b <- mvrnorm(1, as.matrix(mu.b), Sigma.b)
    # b <- mu.b + mvrnorm(1, rep(0,n), diag(1, n)) * sigma * sqrt((1-kappa)/ni)
    b.mat <- matrix(rep(b, each=ni), nrow=n, byrow=TRUE)
    
    
    #### Updating lambda.r ####
    
    for (i in 1:n) {
      lambda.r[i] <- sqrt(rgig(1, lambda=alpha.r-1/2, chi=b[i]^2/tau.r^2, psi=1/(gamma.r^2)))
      while (lambda.r[i] > 20 | lambda.r[i] < 0.01) {
        lambda.r[i] <- sqrt(rgig(1, lambda=alpha.r-1/2, chi=b[i]^2/tau.r^2, psi=1/(gamma.r^2)))
      }
    }
    # lambda.r <- sqrt(lambda.r.sp)
    
    
    #### Updating alpha.r ####
    
    alpha.r.new <- exp(mh.sig.alpha.r^2 * rnorm(1)) * alpha.r
    
    mh.alpha.r.logratio <-
      -2*log(alpha.r.new) - 10*alpha.r.new - M.r/(2*alpha.r.new*gamma.r^2*tau.r^2) -
      (-2*log(alpha.r) - 10*alpha.r - M.r/(2*alpha.r*gamma.r^2*tau.r^2)) +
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
    
    tau.r.new <- sqrt(exp(mh.sig.tau.r^2 * rnorm(1)) * tau.r^2)
    while(tau.r.new > 10 | tau.r.new < 0.01) {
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
    acc.tau.r.total <- acc.tau.r.total + acc.tau.r
    
    
    #### Updating M.r ####
    
    M.r <- rgamma(1, shape=3, rate=1/(2*alpha.r*gamma.r^2*tau.r^2))
    while (M.r > 50) {
      M.r <- rgamma(1, shape=3, rate=1/(2*alpha.r*(gamma.r^2)*(tau.r^2)))
    }
    
    
    #### Updating w ####
    
    h.inv <- solve(h.mat(ni,tt,rho))
    for (i in 1:n) {
      idx <- (i-1)*ni + (1:ni)
      temp.mult <- solve(diag(1, ni) + 1/sigma.s^2 * Sigma %*% h.inv)
      mu.w <- temp.mult %*% (y[idx] - rep(x.mat[i,]%*%beta + b[i], times=ni))
      Sigma.w <- solve(Sigma.inv + 1/sigma.s^2 * h.inv)
      w.mat[i,] <- mvrnorm(1, mu.w, Sigma.w)
    }
    # w.mat <- w.mat.sp
    
    
    #### Updating rho ####
    
    # rho.new <- 2/pi * atan(tan(pi*rho/2) + mh.sig.rho^2*rnorm(1))
    # # rho.new <- runif(1,-0.5,0.5) + rho
    # while (rho.new > 1 | rho.new < -1) {
    #   rho.new <- 2/pi * atan(tan(pi*rho/2) + mh.sig.rho^2*rnorm(1))
    #   # rho.new <- runif(1,-0.2,0.2) + rho
    # }
    # 
    # mh.rho.logratio <- n/2*(log(det(h.mat(ni,tt,rho))) - log(det(h.mat(ni,tt,rho.new))))
    # log.denom <- (rho.new-mu.rho)^2/(2*sigma.rho^2) - (rho-mu.rho)^2/(2*sigma.rho^2)
    # temp.numer <- 0
    # h.inv.new <- solve(h.mat(ni, tt, rho.new))
    # for (i in 1:n) {
    #   temp.numer <- temp.numer + t(w.mat[i,]) %*% (h.inv.new - h.inv) %*% w.mat[i,]
    # }
    # log.numer <- -temp.numer/(2*sigma.s^2)
    # mh.rho.logratio <- mh.rho.logratio + log.numer - log.denom
    # prob.rho <- min(1, exp(mh.rho.logratio))
    # acc.rho <- sample(c(1,0), 1, prob=c(prob.rho, 1-prob.rho))
    # if (acc.rho) {
    #   rho <- rho.new
    # }
    
    # Symmetric reflected proposal on the full correlation support. The old
    # [0,1] truncation both excluded negative correlations and could yield NaN.
    rho.new <- propose_bounded_rw(rho, mh.sig.rho, -0.995, 0.995)
    l.new = l.current = 0
    for (i in 1:n) {
      l.new <- l.new + dmvnorm(w.mat[i,], mean=rep(0,ni), sigma = sigma.s^2 * h.mat(ni,tt,rho.new), log=TRUE)
      l.current <- l.current + dmvnorm(w.mat[i,], mean=rep(0,ni), sigma = sigma.s^2 * h.mat(ni,tt,rho), log=TRUE)
    }
    prob.rho <- min(1, exp(l.new-l.current))
    acc.rho <- sample(c(1,0), 1, prob=c(prob.rho, 1-prob.rho))
    if (acc.rho) {
      rho <- rho.new
    }
    
    acc.rho.total <- acc.rho.total + acc.rho
    
    
    #### Updating mu.rho ####
    
    # mu.rho <- rnorm(1, rho/2, sd=sigma.rho/sqrt(2))
    # while (mu.rho > 1 | mu.rho < -1) {
    #   mu.rho <- rnorm(1, rho/2, sd=sigma.rho/sqrt(2))
    # }
    
    
    #### Updating sigma.s ####
    
    temp.scale <- 0
    h.inv <- solve(h.mat(ni, tt, rho))
    for (i in 1:n) {
      temp.scale <- temp.scale + t(w.mat[i,]) %*% h.inv %*% (w.mat[i,])
    }
    sigma.s = 1/sqrt(rgamma(1, shape=ni*n/2-1, rate=temp.scale/(2)))
    
    
    #### Updating sigma^2 ####
    
    sigma.new <- exp(mh.sig.sigma^2 * rnorm(1)) * sigma
    
    while (sigma.new > 10) {
      sigma.new <- exp(mh.sig.sigma^2 * rnorm(1)) * sigma
    }
    
    mh.sigma.logratio <- log(sigma^2 + tau.r^2) - log(sigma.new^2 + tau.r^2) +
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
    save.sigma.s[iter,i.chain] <- sigma.s
    save.rho[iter,i.chain] <- rho
    # save.mu.rho[iter, i.chain] <- mu.rho
    
    save.M.r[iter,i.chain] <- M.r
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
         sigma.s = save.sigma.s,
         rho = save.rho,
         sigma = save.sigma
    )
  )
  
}

# Historical diagnostic retained only to document the recovered sampler object.
# Active workflows use summarize_fit()/write_analysis_outputs().
.abandoned_mcmc_diagnostics_m1 <- function(start.iter, n.sim, data, params, create.plot=TRUE,beta_param) {
  n <- dim(data$data)[1]
  ni <- dim(data$data)[2]
  if (create.plot) {
    #par(mfrow = c(4,2), mar = c(4,4,2,1))
    plot(params$beta[start.iter:n.sim, 1, 1], type="l", col="darkred", ylab="beta[1]")
    plot(params$beta[start.iter:n.sim, 2, 1], type="l", col="darkred", ylab="beta[2]")
    plot(params$b[start.iter:n.sim, 1, 1], type="l", col="darkred", ylab="b[1]")
    hist(apply(params$b[start.iter:n.sim,,1], 2, mean), xlab="b")
    plot(params$lambda.r[start.iter:n.sim, 1, 1], type="l", col="darkred", ylab="lambda.r[1]")
    plot(params$tau.r[start.iter:n.sim, 1], type="l", col="darkred", ylab="tau.r")
    hist(apply(params$lambda.r[start.iter:n.sim,,1], 2, mean)*mean(params$tau.r[start.iter:n.sim,]), xlab="sigma.r")
    plot(params$alpha.r[start.iter:n.sim, 1], type="l", col="darkred", ylab="alpha.r")
    #par(mfrow = c(3,2), mar = c(4,4,2,1))
    plot(params$gamma.r[start.iter:n.sim, 1], type="l", col="darkred", ylab="gamma.r")
    plot(params$w[start.iter:n.sim, 1, 1], type="l", col="darkred", ylab="w[1,1]")
    hist(apply(params$w[start.iter:n.sim,,1], 2, mean), xlab="w")
    plot(params$sigma.s[start.iter:n.sim, 1], type="l", col="darkred", ylab="sigma.s")
    plot(params$rho[start.iter:n.sim, 1], type="l", col="darkred", ylab="rho")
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
         sigma.s.mean = mean(params$sigma.s[start.iter:n.sim,1]),
         sigma.s.sd = sd(params$sigma.s[start.iter:n.sim,1]),
         rho.mean = mean(params$rho[start.iter:n.sim,1]),
         rho.sd = sd(params$rho[start.iter:n.sim,1]),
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
