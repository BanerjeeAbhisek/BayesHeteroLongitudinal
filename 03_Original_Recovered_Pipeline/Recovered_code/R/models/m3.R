# Canonical recovered M3 sampler: the latest direct residual-covariance
# formulation. Dependencies and shared utilities are loaded by R/load_project.R.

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
  lambda.r = array(1, n)
  lambda.e = array(1, n)
  tau.r = 0.5
  a.r <- 0.001
  b.r <- 0.001
  a.e <- 0.001
  b.e <- 0.001
  mh.sig.tau.r <- 0.5
  tau.e = 1
  mh.sig.tau.e <- 0.5
  rho.est <- get.rho.est(data$data)
  rho <- rep(safe_initial_rho(data$data), n)
  mu.rho <- safe_initial_rho(data$data)
  sigma.rho <- safe_rho_sd(data$data)
  mh.sig.rho <- 0.25
  sigma = runif(1,0,10)
  mh.sig.sigma <- 0.5
  alpha.r=0.3
  mh.sig.alpha.r <- 0.5
  alpha.e = 3
  mh.sig.alpha.e <- 0.5
  gamma.r = 1
  gamma.e = 1
  M.r <- 10
  M.e <- 10
  
  # kappa <- sigma^2/(sigma^2 + (ni*lambda.r^2*tau.r^2))
  # Sigma<-diag(rep(sigma^2, ni))
  # Sigma.inv <- diag(rep(1/sigma^2, ni))
  
  #### MCMC Configuration
  n.chain <- 1
  n.sim <- n.sim
  thin <- 1
  burn <- 1000
  
  
  #### Storing Parameters ####
  
  save.beta <- array(0,dim=c(n.sim,p,n.chain))
  
  save.b <- array(0, dim=c(n.sim, n, n.chain))
  save.lambda.r <- array(0, dim=c(n.sim, n, n.chain))
  save.alpha.r <- array(0, dim=c(n.sim, n.chain))
  save.gamma.r <- array(0, dim=c(n.sim, n.chain))
  save.tau.r <- array(0, dim=c(n.sim, n.chain))
  
  # save.w <- array(0, dim=c(n.sim, n*ni, n.chain))
  save.lambda.e <- array(0, dim=c(n.sim, n, n.chain))
  save.alpha.e <- array(0, dim=c(n.sim, n.chain))
  save.gamma.e <- array(0, dim=c(n.sim, n.chain))
  save.tau.e <- array(0, dim=c(n.sim, n.chain))
  save.rho <- array(0, dim=c(n.sim, n, n.chain))
  save.mu.rho <- array(0, dim=c(n.sim, n.chain))
  
  save.M.r <- array(0, dim=c(n.sim, n.chain))
  save.M.e <- array(0, dim=c(n.sim, n.chain))
  # save.sigma <- array(0, dim=c(n.sim, n.chain))
  
  acc.alpha.r.total <- acc.tau.r.total <- 0
  acc.alpha.e.total <- acc.tau.e.total <- 0
  acc.rho <- rep(0,n)
  acc.rho.total <- rep(0, n)
  # acc.sigma.total <- 0
  
  for (iter in 1:n.sim) {
    i.chain = 1
    #### Updating beta ####
    
    Sigma.beta.inv <- matrix(0, nrow=p, ncol=p)
    mu.beta <- array(0, p)
    for (i in 1:n) {
      xi.mat <- matrix(rep(x.mat[i,],ni), nrow=ni, byrow=TRUE)
      Sigma.beta.inv <- Sigma.beta.inv + t(xi.mat) %*% solve(create.Hmat(ni, tt, lambda.e[i]*tau.e, rho[i])) %*% xi.mat
      mu.beta <- mu.beta + c(t(xi.mat) %*% solve(create.Hmat(ni, tt, lambda.e[i]*tau.e, rho[i])) %*% (y.mat[i,]-b.mat[i,]))
    }
    Sigma.beta <- solve(Sigma.beta.inv)
    mu.beta <- Sigma.beta %*% mu.beta
    beta <- mvrnorm(1, mu.beta, Sigma.beta)
    
    
    
    #### Updating b & kappa ####
    
    for (i in 1:n) {
      xi.mat <- matrix(rep(x.mat[i,],ni), nrow=ni, byrow=TRUE)
      Sigma.e.i <- create.Hmat(ni, tt, lambda.e[i]*tau.e, rho[i])
      sigma.b.i <- ((lambda.r[i]*tau.r)^(-2) + sum(solve(Sigma.e.i)))^(-1/2)
      mean.b.i <- sigma.b.i^2 * sum(solve(Sigma.e.i) %*% (y.mat[i,] - xi.mat%*%beta))
      b[i] <- rnorm(1, mean=mean.b.i, sd=sigma.b.i)
    }
    b.mat <- matrix(rep(b, each=ni), nrow=n, byrow=TRUE) 
    
    
    #### Updating lambda.r ####
    
    for (i in 1:n) {
      lambda.r[i] <- sqrt(rgig(1, lambda=alpha.r-1/2, chi=b[i]^2/tau.r^2, psi=1/(gamma.r^2)))
      while (lambda.r[i] > 50 | lambda.r[i] < 0.01) {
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
    
    
    #### Updating tau.r ####
    
    tau.r <- sqrt(rinvgamma(1, shape = a.r+n/2+4, 
                            rate = b.r + 1/2*sum(b^2/lambda.r^2) + M.r/(2*alpha.r*gamma.r^2)))
    while (tau.r > 10 | tau.r < 0.01) {
      tau.r <- sqrt(rinvgamma(1, shape = a.r+n/2+4, 
                              rate = b.r + 1/2*sum(b^2/lambda.r^2) + M.r/(2*alpha.r*gamma.r^2)))
    }
    
    
    #### Updating M.r ####
    
    M.r <- rgamma(1, shape=3, rate=1/(2*alpha.r*gamma.r^2*tau.r^2))
    while (M.r > 50) {
      M.r <- rgamma(1, shape=3, rate=1/(2*alpha.r*gamma.r^2*tau.r^2))
    }
    
    
    #### Updating lambda.e ####
    
    for (i in 1:n) {
      xi.mat <- matrix(rep(x.mat[i,],ni), nrow=ni, byrow=TRUE)
      h.inv <- solve(h.mat(ni, tt, rho[i]))
      lambda.e[i] <- sqrt(rgig(1, lambda=alpha.e-ni/2, chi=(t(y.mat[i,]-xi.mat%*%beta-b.mat[i,]) %*% h.inv %*% (y.mat[i,]-xi.mat%*%beta-b.mat[i,]))/tau.e^2, psi=1/(gamma.e^2)))
      while (lambda.e[i] > 50 | lambda.e[i] < 0.01) {
        lambda.e[i] <- sqrt(rgig(1, lambda=alpha.e-ni/2, chi=(t(y.mat[i,]-xi.mat%*%beta-b.mat[i,]) %*% h.inv %*% (y.mat[i,]-xi.mat%*%beta-b.mat[i,]))/tau.e^2, psi=1/(gamma.e^2)))
      }
    }
    # lambda.e <- sqrt(lambda.e.sp)
    
    
    #### Updating alpha.e ####
    
    alpha.e.new <- exp(mh.sig.alpha.e^2 * rnorm(1)) * alpha.e
    while (alpha.e.new < 0) {
      alpha.e.new <- exp(mh.sig.alpha.e^2 * rnorm(1)) * alpha.e
    }
    
    mh.alpha.e.logratio <-
      -2*log(alpha.e.new) - alpha.e.new - M.e/(2*alpha.e.new*gamma.e^2*tau.e^2) -
      (-2*log(alpha.e) - alpha.e - M.e/(2*alpha.e*gamma.e^2*tau.e^2)) +
      n*(log(gamma(alpha.e)) - log(gamma(alpha.e.new))) +
      (alpha.e.new-alpha.e) * (-n*(log(2) + 2*log(gamma.e)) + 2*sum(log(lambda.e)))
    prob.alpha.e <- min(1, exp(mh.alpha.e.logratio))
    acc.alpha.e <- sample(c(1,0), 1, prob = c(prob.alpha.e, 1-prob.alpha.e))
    if (acc.alpha.e) {
      alpha.e <- alpha.e.new
    }
    # alpha.e <- 2
    acc.alpha.e.total <- acc.alpha.e.total + acc.alpha.e
    
    
    #### Updating gamma.e^{-2} ####
    
    gamma.e <- 1/sqrt(rgamma(1, shape=n*alpha.e+2, 
                             rate = M.e/(2*alpha.e*tau.e^2) + 1/2*sum(lambda.e^2)))
    # gamma.e <- 1.2
    
    
    #### Updating tau.e ####
    
    temp.sum <- 0
    for (i in 1:n) {
      xi.mat <- matrix(rep(x.mat[i,],ni), nrow=ni, byrow=TRUE)
      temp.sum <- temp.sum + 
        (t(y.mat[i,] - xi.mat%*%beta - b.mat[i,]) %*% solve(h.mat(ni,tt,rho[i])) %*% 
           (y.mat[i,] - xi.mat%*%beta - b.mat[i,]))/lambda.e[i]^2
    }
    tau.e <- sqrt(rinvgamma(1, shape = a.e+n*ni/2+2, 
                            rate = b.e + 1/2*temp.sum + M.e/(2*alpha.e*gamma.e^2)))
    while (tau.e > 10 | tau.e < 0.01) {
      tau.e <- sqrt(rinvgamma(1, shape = a.e+n*ni/2+2, 
                              rate = b.e + 1/2*temp.sum + M.e/(2*alpha.e*gamma.e^2)))
    }
    
    
    #### Updating rho ####
    
    # For heterogeneous correlation
    for (i in 1:n) {
      rho.new <- propose_bounded_rw(rho[i], mh.sig.rho, -0.995, 0.995)
      # rho.new <- runif(1,-0.5,0.5) + rho
      # while (rho.new > 1 | rho.new < -1) {
      #   rho.new <- 2/pi * atan(tan(pi*rho[i]/2) + mh.sig.rho^2*rnorm(1))
      #   # rho.new <- runif(1,-0.2,0.2) + rho
      # }
      xi.mat <- matrix(rep(x.mat[i,],ni), nrow=ni, byrow=TRUE)
      l.new <- dmvnorm(y.mat[i,], mean=xi.mat%*%beta + b.mat[i,], 
                       sigma = create.Hmat(ni, tt, lambda.e[i]*tau.e, rho.new), log=TRUE)
      l.current <- dmvnorm(y.mat[i,], mean=xi.mat%*%beta + b.mat[i,], 
                           sigma = create.Hmat(ni, tt, lambda.e[i]*tau.e, rho[i]), log=TRUE)
      log.prior.new <- stats::dnorm(rho.new, mean = mu.rho, sd = sigma.rho, log = TRUE)
      log.prior.current <- stats::dnorm(rho[i], mean = mu.rho, sd = sigma.rho, log = TRUE)
      acc.rho[i] <- as.integer(mh_accept(
        l.new - l.current + log.prior.new - log.prior.current
      ))
      if (acc.rho[i]) {
        rho[i] <- rho.new
      }
      # rho[i] <- 0.25
      acc.rho.total[i] <- acc.rho.total[i] + acc.rho[i]
    }
    
    # # For homogeneous correlation
    # rho.new <- runif(1, max(rho[1]-mh.sig.rho, -1), min(rho[1]+mh.sig.rho, 1))
    # l.new = l.current = 0
    # for (i in 1:n) {
    #   l.new <- l.new + dmvnorm(w.mat[i,], mean=rep(0,ni), sigma = lambda.e[i]^2*tau.e^2*h.mat(ni,tt,rho.new), log=TRUE)
    #   l.current <- l.current + dmvnorm(w.mat[i,], mean=rep(0,ni), sigma = lambda.e[i]^2*tau.e^2*h.mat(ni,tt,rho[1]), log=TRUE)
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
    
    # sigma.new <- sqrt(exp(mh.sig.sigma^2 * rnorm(1)) * sigma^2)
    
    # while (sigma.new < 1 | sigma.new > 10) {
    #   sigma.new <- exp(mh.sig.sigma^2 * rnorm(1)) * sigma
    # }
    
    # mh.sigma.logratio <- 
    #   log(sigma^2 + tau.r^2) - log(sigma.new^2 + tau.r^2) +
    #   log(sigma^2 + tau.e^2) - log(sigma.new^2 + tau.e^2) +
    #   (n*ni-2)*(log(sigma) - log(sigma.new)) + (-1/2)*(1/(sigma.new^2) - 1/(sigma^2))*
    #   sum((y.mat - matrix(rep(x.mat%*%beta, times=ni), nrow=n, byrow=FALSE) - b.mat - w.mat)^2)
    # prob.sigma <- min(1, exp(mh.sigma.logratio))
    # acc.sigma <- sample(c(1,0), 1, prob=c(prob.sigma, 1-prob.sigma))
    # if (acc.sigma) {
    #   sigma <- sigma.new
    # }
    
    # sigma <- sqrt(rinvgamma(1, shape=n*ni/2-1, 
    # rate = 1/2*sum((y.mat - matrix(rep(x.mat%*%beta, times=ni), nrow=n, byrow=FALSE) - b.mat - w.mat)^2)))
    # sigma <- 1.8
    
    # sigma <- 1.6
    # Sigma<-diag(rep(sigma^2, ni))
    # Sigma.inv<-diag(rep(1/sigma^2, ni))
    # acc.sigma.total <- acc.sigma.total + acc.sigma
    
    
    #### Updating M.e ####
    
    M.e <- rgamma(1, shape=3, rate=1/(2*alpha.e*gamma.e^2*tau.e^2))
    while (M.e > 50) {
      M.e <- rgamma(1, shape=3, rate=1/(2*alpha.e*(gamma.e^2)*(tau.e^2)))
    }
    
    
    #### Updating temporary parameters ####
    # kappa <-  sigma^2/(sigma^2 + (ni*lambda.r^2*tau.r^2))
    # Sigma<-diag(rep(sigma^2, ni))
    # Sigma.inv<-diag(rep(1/sigma^2, ni))
    
    
    #### Saving Parameters ####
    
    save.beta[iter,,i.chain] <- beta
    
    save.b[iter,,i.chain] <- b
    save.lambda.r[iter,,i.chain] <- lambda.r
    save.alpha.r[iter,i.chain] <- alpha.r
    save.gamma.r[iter,i.chain] <- gamma.r
    save.tau.r[iter,i.chain] <- tau.r
    
    # save.w[iter,,i.chain] <- array(t(w.mat))
    save.lambda.e[iter,,i.chain] <- lambda.e
    save.alpha.e[iter,i.chain] <- alpha.e
    save.gamma.e[iter,i.chain] <- gamma.e
    save.tau.e[iter,i.chain] <- tau.e
    save.rho[iter,,i.chain] <- rho
    # save.mu.rho[iter, i.chain] <- mu.rho
    
    save.M.r[iter,i.chain] <- M.r
    save.M.e[iter,i.chain] <- M.e
    # save.sigma[iter,i.chain] <- sigma
    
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
         # w = save.w,
         lambda.e = save.lambda.e,
         alpha.e = save.alpha.e,
         gamma.e = save.gamma.e,
         tau.e = save.tau.e,
         M.e = save.M.e,
         rho = save.rho
         # sigma = save.sigma
    )
  )
}
