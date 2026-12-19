# Canonical recovered M2 sampler. Dependencies (including mvtnorm, which the
# abandoned script omitted) are loaded by R/load_project.R.


m2 <- function(data, n.sim) {
  
  #### Notes ####
  ## n:     number of subjects
  ## ni:    number of time points
  ## y:     response+++
    ## x.mat: covariates
    ## tt:    time points
    
    x.mat <- data$fixed.eff
    p <- dim(x.mat)[2]
    y.mat <- data$data
    y <- array(t(data$data))
    n <- dim(data$data)[1]
    ni <- dim(data$data)[2]
    tt <- 1:ni
    
    init.params <- function() {
      #### Initializations ####
      beta <<- runif(p,0,100)
      b <<- rnorm(n,0,1)
      b.mat <<- matrix(rep(b, each=ni), nrow=n, byrow=TRUE)
      sigma.r <<- runif(1,0,10)
      c.sigma.r <<- 0.0001   ## Inverse Gamma parameter 1
      d.sigma.r <<- 0.0001   ## Inverse Gamma parameter 2
      w.mat <<- matrix(rnorm(n*ni, 0, 1), nrow=n)
      lambda.s <<- array(1, n)
      tau.s <<- runif(1,0,10)
      mh.sig.tau.s <<- 0.5
      ############################################################################
      #rho <<- rep(mean(get.rho.est(sim.data$data)), n)  
      #mu.rho <<- mean(get.rho.est(sim.data$data))
      #sigma.rho <<- sd(get.rho.est(sim.data$data))
      rho <<- rep(safe_initial_rho(data$data), n)
      mu.rho <<- safe_initial_rho(data$data)
      sigma.rho <<- safe_rho_sd(data$data)
      ############################################################################
      mh.sig.rho <<- 0.2
      sigma <<- runif(1,0,10)
      mh.sig.sigma <<- 0.2
      alpha.s <<- rexp(1, rate=1)
      mh.sig.alpha.s <<- 0.25
      gamma.s <<- 1
      M.s <<- 20
      
      kappa <<- sigma^2/(sigma^2 + (ni*sigma.r^2))
      Sigma <<- diag(rep(sigma^2, ni))
      Sigma.inv <<- diag(rep(1/sigma^2, ni))
    }
    
    #### MCMC Configuration
    n.chain <-  1 # not used in this code
    n.sim <- n.sim
    thin <- 1 # not being used
    burn <- 1000 # not being used
    
    
    #### Storing Parameters ####
    
    save.beta <- array(0,dim=c(n.sim,p,n.chain))
    
    save.b <- array(0, dim=c(n.sim, n, n.chain))
    save.sigma.r <- array(0, dim=c(n.sim, n.chain))
    
    save.w <- array(0, dim=c(n.sim, n*ni, n.chain))
    save.lambda.s <- array(0, dim=c(n.sim, n, n.chain))
    save.alpha.s <- array(0, dim=c(n.sim, n.chain))
    save.gamma.s <- array(0, dim=c(n.sim, n.chain))
    save.tau.s <- array(0, dim=c(n.sim, n.chain))
    save.rho <- array(0, dim=c(n.sim, n, n.chain))
    save.mu.rho <- array(0, dim=c(n.sim, n.chain))
    
    save.M.s <- array(0, dim=c(n.sim, n.chain))
    save.sigma <- array(0, dim=c(n.sim, n.chain))
    
    acc.alpha.s.total <- acc.tau.s.total <- 0
    acc.rho <- rep(0,n)
    acc.rho.total <- rep(0, n)
    acc.sigma.total <- 0
    i.chain <- 1 
    
    #for (i.chain in 1:n.sim) {
    #i.chain = 1
    # cat(paste("Chain: ", i.chain, "\n"))
    #### Initializations ####
    beta <- runif(p,0,100)
    b <- rnorm(n,0,1)
    b.mat <- matrix(rep(b, each=ni), nrow=n, byrow=TRUE)
    sigma.r <- runif(1,0,10)
    c.sigma.r <- 0.0001   ## Inverse Gamma parameter 1
    d.sigma.r <- 0.0001   ## Inverse Gamma parameter 2
    w.mat <- matrix(rnorm(n*ni, 0, 1), nrow=n)
    lambda.s <- array(1, n)
    tau.s <- runif(1,0,10)
    mh.sig.tau.s <- 0.5
    ############################################################################
    #rho <- rep(mean(get.rho.est(sim.data$data)), n)
    #mu.rho <- mean(get.rho.est(sim.data$data))
    #sigma.rho <- sd(get.rho.est(sim.data$data))
    rho <- rep(safe_initial_rho(data$data), n)
    mu.rho <- safe_initial_rho(data$data)
    sigma.rho <- safe_rho_sd(data$data)
    ############################################################################
    mh.sig.rho <- 0.2
    sigma <- runif(1,0,10)
    mh.sig.sigma <- 0.2
    alpha.s <- rexp(1, rate=1)
    mh.sig.alpha.s <- 0.25
    gamma.s <- 1
    M.s <- 20
    
    kappa <- sigma^2/(sigma^2 + (ni*sigma.r^2))
    Sigma <- diag(rep(sigma^2, ni))
    Sigma.inv <- diag(rep(1/sigma^2, ni))
    
    for (iter in 1:n.sim) {
      #### Updating beta ####
      
      # S.beta = ni * solve(t(x.mat)%*%x.mat)
      S.beta = sigma^2 * solve(t(x.mat)%*%x.mat)/ni
      mu.beta = 1/(sigma^2) * (S.beta %*% (t(x.mat) %*% apply(y.mat - b.mat - w.mat, 1, sum)))
      beta <- mvrnorm(1, mu.beta, S.beta)
      # beta <- c(20,1)
      
      
      #### Updating b & kappa ####
      
      kappa <-  sigma^2/(sigma^2 + (ni*sigma.r^2))
      mu.b = (1-kappa) * 
        apply(y.mat - matrix(rep(x.mat%*%beta, times=ni), nrow=n, byrow=FALSE) - w.mat, 1, mean)
      Sigma.r = sigma^2 * (1-kappa)/ni
      for (i in 1:n) {
        b[i] <- rnorm(1, mean=mu.b[i], sd=sqrt(Sigma.r))
        while (abs(b[i]) > 20 | b[i] == 0) {
          b[i] <- rnorm(1, mean=mu.b[i], sd=sqrt(Sigma.r))
        }
      }
      # b <- mvrnorm(1, as.matrix(mu.b), Sigma.b)
      # b <- mu.b + mvrnorm(1, rep(0,n), diag(1, n)) * sigma * sqrt((1-kappa)/ni)
      b.mat <- matrix(rep(b, each=ni), nrow=n, byrow=TRUE)
      
      
      #### Updating sigma.r ####
      
      sigma.r <- sqrt(rinvgamma(1, shape=c.sigma.r+n/2, rate=d.sigma.r+1/2*sum(b^2)))
      
      
      #### Updating w ####
      
      for (i in 1:n) {
        h.inv <- solve(h.mat(ni,tt,rho[i]))
        idx <- (i-1)*ni + (1:ni)
        temp.mult <- solve(diag(1, ni) + 1/(lambda.s[i]^2*tau.s^2) * Sigma %*% h.inv)
        mu.w <- temp.mult %*% (y[idx] - rep(x.mat[i,]%*%beta + b[i], times=ni))
        Sigma.w <- solve(Sigma.inv + 1/(lambda.s[i]^2*tau.s^2) * h.inv)
        w.mat[i,] <- mvrnorm(1, mu.w, Sigma.w)
      }
      # w.mat <- w.mat.sp
      
      
      #### Updating lambda.s ####
      
      for (i in 1:n) {
        h.inv <- solve(h.mat(ni, tt, rho[i]))
        lambda.s[i] <- sqrt(rgig(1, lambda=alpha.s-ni/2, chi=(t(w.mat[i,]) %*% h.inv %*% w.mat[i,])/tau.s^2, psi=1/(gamma.s^2)))
        while (lambda.s[i] > 20 | lambda.s[i] < 0.01) {
          lambda.s[i] <- sqrt(rgig(1, lambda=alpha.s-ni/2, chi=(t(w.mat[i,]) %*% h.inv %*% w.mat[i,])/tau.s^2, psi=1/(gamma.s^2)))
        }
      }
      # lambda.s <- sqrt(lambda.s.sp)
      
      
      #### Updating alpha.s ####
      
      alpha.s.new <- exp(mh.sig.alpha.s^2 * rnorm(1)) * alpha.s
      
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
      while(tau.s.new > 100 | tau.s.new < 0.01) {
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
      
      for (i in 1:n) {
        # rho.new <- 2/pi * atan(tan(pi*rho[i]/2) + mh.sig.rho^2*rnorm(1))
        rho.new <- propose_bounded_rw(rho[i], mh.sig.rho, -0.995, 0.995)
        # rho.new <- runif(1,-0.5,0.5) + rho
        # while (rho.new > 1 | rho.new < -1) {
        #   rho.new <- 2/pi * atan(tan(pi*rho[i]/2) + mh.sig.rho^2*rnorm(1))
        #   # rho.new <- runif(1,-0.2,0.2) + rho
        # }
        
        # mh.rho.logratio <- 1/2*(log(det(h.mat(ni,tt,rho[i]))) - log(det(h.mat(ni,tt,rho.new))))
        # log.denom <- (rho.new-mu.rho)^2/(2*sigma.rho^2) - (rho[i]-mu.rho)^2/(2*sigma.rho^2)
        # temp.numer <- 0
        # h.inv.new <- solve(h.mat(ni, tt, rho.new))
        # h.inv <- solve(h.mat(ni, tt, rho[i]))
        # temp.numer <- t(w.mat[i,]) %*% (h.inv.new - h.inv) %*% w.mat[i,]
        # log.numer <- -temp.numer/(2*lambda.s[i]^2*tau.s^2)
        # mh.rho.logratio <- mh.rho.logratio + log.numer - log.denom
        # prob.rho <- min(1, exp(mh.rho.logratio))
        
        l.new <- dmvnorm(w.mat[i,], mean=rep(0,ni), sigma = lambda.s[i]^2*tau.s^2*h.mat(ni,tt,rho.new), log=TRUE)
        l.current <- dmvnorm(w.mat[i,], mean=rep(0,ni), sigma = lambda.s[i]^2*tau.s^2*h.mat(ni,tt,rho[i]), log=TRUE)
        log.prior.new <- stats::dnorm(rho.new, mean = mu.rho, sd = sigma.rho, log = TRUE)
        log.prior.current <- stats::dnorm(rho[i], mean = mu.rho, sd = sigma.rho, log = TRUE)
        acc.rho[i] <- as.integer(mh_accept(
          l.new - l.current + log.prior.new - log.prior.current
        ))
        if (acc.rho[i]) {
          rho[i] <- rho.new
        }
        # rho <- 0.25
        acc.rho.total[i] <- acc.rho.total[i] + acc.rho[i]
      }
      
      
      #### Updating mu.rho ####
      
      mu.rho <- rnorm(1, sum(rho)/(n+1), sd=sigma.rho/sqrt(n+1))
      while (mu.rho > 1 | mu.rho < -1) {
        mu.rho <- rnorm(1, sum(rho)/(n+1), sd=sigma.rho/sqrt(n+1))
      }
      
      
      #### Updating sigma^2 ####
      
      sigma.new <- exp(mh.sig.sigma^2 * rnorm(1)) * sigma
      
      while (sigma.new > 10) {
        sigma.new <- exp(mh.sig.sigma^2 * rnorm(1)) * sigma
      }
      
      mh.sigma.logratio <- log(sigma^2 + tau.s^2) - log(sigma.new^2 + tau.s^2) +
        (n*ni-1)*(log(sigma) - log(sigma.new)) + (-1/2)*(1/(sigma.new^2) - 1/(sigma^2))*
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
      
      
      #### Updating M.s ####
      
      M.s <- rgamma(1, shape=3, rate=1/(2*alpha.s*gamma.s^2*tau.s^2))
      while (M.s > 50) {
        M.s <- rgamma(1, shape=3, rate=1/(2*alpha.s*(gamma.s^2)*(tau.s^2)))
      }
      
      
      #### Updating temporary parameters ####
      kappa <-  sigma^2/(sigma^2 + (ni*sigma.r^2))
      Sigma <- diag(rep(sigma^2, ni))
      Sigma.inv<-diag(rep(1/sigma^2, ni))
      
      
      #### Saving Parameters ####
      
      save.beta[iter,,i.chain] <- beta
      
      save.b[iter,,i.chain] <- b
      save.sigma.r[iter,i.chain] <- sigma.r
      
      save.w[iter,,i.chain] <- array(t(w.mat))
      save.lambda.s[iter,,i.chain] <- lambda.s
      save.alpha.s[iter,i.chain] <- alpha.s
      save.gamma.s[iter,i.chain] <- gamma.s
      save.tau.s[iter,i.chain] <- tau.s
      save.rho[iter,,i.chain] <- rho
      save.mu.rho[iter, i.chain] <- mu.rho
      
      save.M.s[iter,i.chain] <- M.s
      save.sigma[iter,i.chain] <- sigma
      
      if (iter %% 200 == 0) print(iter)
    }
    
    
    return (
      list(beta = save.beta,
           b = save.b,
           sigma.r = save.sigma.r,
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

# Historical diagnostic retained only to document the recovered sampler object.
# Active workflows use summarize_fit()/write_analysis_outputs().
.abandoned_mcmc_diagnostics_m2 <- function(start.iter,n.sim, data, params, create.plot=TRUE,beta_param) {
  n <- dim(data$data)[1]
  ni <- dim(data$data)[2]
  if (create.plot) {
    #par(mfrow = c(4,2), mar = c(4,4,2,1))
    plot(params$beta[start.iter:n.sim, 1, 1], type="l", col="darkred", ylab="beta[1]")
    plot(params$beta[start.iter:n.sim, 2, 1], type="l", col="darkred", ylab="beta[2]")
    plot(params$b[start.iter:n.sim, 1, 1], type="l", col="darkred", ylab="b[1]")
    hist(apply(params$b, 2, mean), xlab="b")
    hist(apply(params$w, 2, mean), xlab="b")
    plot(params$sigma.r[start.iter:n.sim, 1], type="l", col="darkred", ylab="sigma.r")
    plot(params$sigma[start.iter:n.sim, 1], type="l", col="darkred", ylab="sigma")
    plot(params$w[start.iter:n.sim, 1, 1], type="l", col="darkred", ylab="w[1,1]")
    #par(mfrow = c(4,2), mar = c(4,4,2,1))
    plot(params$lambda.s[start.iter:n.sim, 1, 1], type="l", col="darkred", ylab="lambda.s[1]")
    plot(params$tau.s[start.iter:n.sim, 1], type="l", col="darkred", ylab="tau.s")
    hist(apply(params$lambda.s, 2, mean)*apply(params$tau.s,2, mean), xlab="sigma.s")
    plot(params$rho[start.iter:n.sim, 1,1], type="l", col="darkred", ylab="rho")
    hist(apply(params$rho, 2, mean), breaks=seq(-1,1,0.1), xlab="rho")
    plot(params$alpha.s[start.iter:n.sim, 1], type="l", col="darkred", ylab="alpha.s")
    plot(params$gamma.s[start.iter:n.sim, 1], type="l", col="darkred", ylab="gamma.s")
  }
  
  y.pred.mat <- matrix(rep(data$fixed.eff %*% apply(params$beta, 2, mean), each=ni), nrow=n, byrow=TRUE) + 
    matrix(rep(apply(params$b, 2, mean), each=ni), nrow=n, byrow=TRUE) +
    matrix(apply(params$w, 2, mean), nrow=n, byrow=TRUE)
  y.pred <- array(t(y.pred.mat))
  cov.y <- cov(data$data)[lower.tri(cov(data$data), diag=TRUE)]
  cov.y.pred <- cov(y.pred.mat)[lower.tri(cov(y.pred.mat), diag=TRUE)]
  
  return (
    list(beta.mean = apply(params$beta[,,1], 2, mean),
         beta.sd = apply(params$beta[,,1], 2, sd),
         b.mean = apply(params$b[,,1], 2, mean),
         b.sd = apply(params$b[,,1], 2, sd),
         sigma.r.mean = mean(params$sigma.r[,1]),
         sigma.r.sd = sd(params$sigma.r[,1]),
         lambda.s.mean = apply(params$lambda.s[,,1], 2, mean),
         lambda.s.sd = apply(params$lambda.s[,,1], 2, sd),
         tau.s.mean = mean(params$tau.s[,1]),
         tau.s.sd = sd(params$tau.s[,1]),
         alpha.s.mean = mean(params$alpha.s[,1]),
         alpha.s.sd = sd(params$alpha.s[,1]),
         gamma.s.mean = mean(params$gamma.s[,1]),
         gamma.s.sd = sd(params$gamma.s[,1]),
         rho.mean = apply(params$rho[,,1], 2, mean),
         rho.sd = apply(params$rho[,,1], 2, sd),
         sigma.mean = mean(params$sigma[,1]),
         sigma.sd = sd(params$sigma[,1]),
         y.pred.mat = y.pred.mat,
         y.msd = mean((data$data - y.pred.mat)^2),
         beta.msd = mean((apply(params$beta[,,1], 2, mean)-beta_param)^2),
         beta.msrd = mean((apply(params$beta[,,1], 2, mean)-beta_param)^2/beta_param),
         cov.msd.gamma = mean((cov.y - cov.y.pred)^2),
         cov.msrd.gamma = mean((cov.y - cov.y.pred)^2/cov.y)
    )
  )
}
