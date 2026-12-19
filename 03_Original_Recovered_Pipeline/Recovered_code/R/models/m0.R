# Canonical recovered M0 sampler. Dependencies and shared utilities are loaded
# by R/load_project.R; this file has no working-directory side effects.


m0 <- function(data, n.sim) {
  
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
  sigma.r <- runif(1,0,10)
  c.sigma.r <- 0.0001   ## Inverse Gamma parameter 1
  d.sigma.r <- 0.0001   ## Inverse Gamma parameter 2
  
  ## DPM on w ##
  alpha = 1
  w.mat = matrix(rnorm(n*ni, 0, 1), nrow=n)
  k = 20  # Number of classes
  all.cls <- 1:k
  # Initialize c_i's for all observations
  cls <- sample(all.cls, dim(w.mat)[1], replace=TRUE)
  # Initialize sigma.s and rho for all classes
  sigma.s <- runif(k, 0, 10)
  mh.sig.sigms.s <- 0.2
  rho <- runif(k, -0.95, 0.95)
  mh.sig.rho <- 0.2
  l.prob.cls <- array(0, k)
  new.cls <- array(0, n)
  
  sigma = runif(1,0,10)
  c.sigma <- 0.0001   ## Inverse Gamma parameter 1
  d.sigma <- 0.0001   ## Inverse Gamma parameter 2
  mh.sig.sigma <- 0.2
  
  kappa <- sigma^2/(sigma^2 + (ni*sigma.r^2))
  Sigma<-diag(rep(sigma^2, ni))
  Sigma.inv <- diag(rep(1/sigma^2, ni))
  
  #### MCMC Configuration
  n.chain <- 1 # not used in this code
  n.sim <- n.sim # not used in this code
  thin <- 1 # not used in this code
  #burn <- 500 # not used in this code
  
  #### Storing Parameters ####
  
  save.beta <- array(0,dim=c(n.sim,p,n.chain))
  
  save.b <- array(0, dim=c(n.sim, n, n.chain))
  save.sigma.r <- array(0, dim=c(n.sim, n.chain))
  
  save.w <- array(0, dim=c(n.sim, n*ni, n.chain))
  save.sigma.s <- array(0, dim=c(n.sim, ncol=k, n.chain))
  save.rho <- array(0, dim=c(n.sim, ncol=k, n.chain))
  
  save.sigma <- array(0, dim=c(n.sim, n.chain))
  
  acc.sigma.total <- 0
  
  
  for (iter in 1:n.sim) {
    i.chain = 1
    
    #### Updating beta ####
    
    # S.beta = sigma^2 * solve(t(x.mat)%*%x.mat)/ni
    # mu.beta = 1/(sigma^2) * (S.beta %*% (t(x.mat) %*% apply(y.mat - b.mat - w.mat, 1, sum)))
    # beta <- mvrnorm(1, mu.beta, S.beta)
    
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
    
    kappa <-  sigma^2/(sigma^2 + (ni*sigma.r^2))
    mu.b = (1-kappa) * 
      apply(y.mat - matrix(rep(x.mat%*%beta, times=ni), nrow=n, byrow=FALSE) - w.mat, 1, mean)
    Sigma.b = sigma^2 * (1-kappa)/ni
    for (i in 1:n) {
      b[i] <- rnorm(1, mean=mu.b[i], sd=sqrt(Sigma.b))
      while (abs(b[i]) > 20 | b[i] == 0) {
        b[i] <- rnorm(1, mean=mu.b[i], sd=sqrt(Sigma.b))
      }
    }
    b.mat <- matrix(rep(b, each=ni), nrow=n, byrow=TRUE)
    
    
    #### Updating sigma.r ####
    
    sigma.r <- sqrt(rinvgamma(1, shape=c.sigma.r+n/2, rate=d.sigma.r+1/2*sum(b^2)))
    
    
    #### Updating w ####
    
    for (i in 1:n) {
      # The abandoned code computed this once using the final value of `i`
      # from a previous loop. It must be class-specific for every subject.
      h.inv <- solve(h.mat(ni, tt, rho[cls[i]]))
      idx <- (i-1)*ni + (1:ni)
      temp.mult <- solve(diag(1, ni) + 1/sigma.s[cls[i]]^2 * Sigma %*% h.inv)
      mu.w <- temp.mult %*% (y[idx] - rep(x.mat[i,]%*%beta + b[i], times=ni))
      Sigma.w <- solve(Sigma.inv + 1/sigma.s[cls[i]]^2 * h.inv)
      w.mat[i,] <- mvrnorm(1, mu.w, Sigma.w)
    }
    
    #### Updating sigma.s and rho ####
    
    ## for updating classes c_i | c_{-i}, \sigma.s's
    for (i in 1:n) {
      ## defining the class structure based on cls : i-th state of Markov chain
      cls.struct <- array(0, k)
      for (j in cls[-i]) {
        cls.struct <- cls.struct + (all.cls %in% j)
      }
      k_ = length(which(cls.struct != 0))  # Number of classes with no elements in y
      for (j in which(cls.struct != 0)) {
        l.prob <- dmvnorm(w.mat[i,], mean=rep(0,ni), sigma=create.Hmat(ni,tt, sigma.s[j], rho=rho[j]), log = TRUE)
        l.prob.cls[j] <- log(cls.struct[j]/(n-1+alpha)) + l.prob
      }
      for (j in which(cls.struct == 0)) {
        if (j == cls[i]) {
          temp.sigma.s <- sigma.s[j]
          temp.rho <- rho[j]
        } else {
          temp.sigma.s <- runif(1, 0, 10)
          temp.rho <- runif(1, -1, 1)
        }
        l.prob <- dmvnorm(w.mat[i,], mean=rep(0,ni), sigma=create.Hmat(ni,tt, temp.sigma.s,temp.rho), log = TRUE)
        l.prob.cls[j] <- log((alpha/(k-k_))/(n-1+alpha)) + l.prob
      }
      
      # Stable normalization avoids all-zero probabilities after underflow.
      prob.cls <- exp(l.prob.cls - max(l.prob.cls))
      if (!all(is.finite(prob.cls)) || sum(prob.cls) <= 0) {
        stop("M0 class probabilities became non-finite")
      }
      
      new.cls[i] <- sample(all.cls, 1, replace = TRUE, prob=prob.cls)
    }
    
    cls <- new.cls
    ## for updating \sigma.s_i's | c_i's
    cls.struct <- array(0, k)
    for (j in cls) {
      cls.struct <- cls.struct + (all.cls %in% j)
    }
    for (j in unique(cls)) {
      # Generate new sample value for sigma.s[j]
      temp.sigma.s <- propose_bounded_rw(sigma.s[j], mh.sig.sigms.s, 1e-4, 10)
      temp.rho <- propose_bounded_rw(rho[j], mh.sig.rho, -0.995, 0.995)
      w.cls <- w.mat[cls == j,,drop=FALSE]
      # Computing log posterior for new sample
      log.post.new <- 0
      for (l in 1:dim(w.cls)[1]) {
        log.post.new <- log.post.new + 
          dmvnorm(w.cls[l,], mean=rep(0,ni), sigma=create.Hmat(ni,tt,temp.sigma.s,rho =temp.rho), log=TRUE)
      }
      
      # Computing log posterior for current sample
      log.post.current <- 0
      for (l in 1:dim(w.cls)[1]) {
        log.post.current <- log.post.current + 
          dmvnorm(w.cls[l,], mean=rep(0,ni), sigma=create.Hmat(ni,tt,sigma.s[j],rho[j]), log=TRUE)
      }
      # This is a joint proposal and therefore must be accepted or rejected
      # jointly. The abandoned version updated the two coordinates separately.
      if (mh_accept(log.post.new - log.post.current)) {
        sigma.s[j] <- temp.sigma.s
        rho[j] <- temp.rho
      }
    }
    
    
    #### Updating sigma ####
    
    temp.sum <- sum((y.mat - matrix(rep(x.mat%*%beta, times=ni), nrow=n, byrow=FALSE) - b.mat - w.mat)^2)
    sigma <- sqrt(rinvgamma(1, shape = c.sigma+n*ni/2, 
                            rate = d.sigma+1/2*temp.sum))
    # while (sigma < 0.5) {
    #   sigma <- sqrt(rinvgamma(1, shape = c.sigma+n*ni/2, 
    #                           rate = d.sigma+1/2*temp.sum))
    # }
    
    
    #### Updating temporary parameters ####
    kappa <-  sigma^2/(sigma^2 + (ni*sigma.r^2))
    Sigma<-diag(rep(sigma^2, ni))
    Sigma.inv<-diag(rep(1/sigma^2, ni))
    
    
    #### Saving Parameters ####
    
    save.beta[iter,,i.chain] <- beta
    save.b[iter,,i.chain] <- b
    save.w[iter,,i.chain] <- array(t(w.mat))
    save.sigma.r[iter,i.chain] <- sigma.r
    save.sigma.s[iter,,i.chain] <- sigma.s
    save.rho[iter,,i.chain] <- rho
    save.sigma[iter,i.chain] <- sigma
    
    # if (iter %% 200 == 0) print(iter)
  }
  
  return (
    list(beta = save.beta,
         b = save.b,
         sigma.r = save.sigma.r,
         w = save.w,
         sigma.s = save.sigma.s,
         rho = save.rho,
         sigma = save.sigma
    )
  )
}

# Historical diagnostic retained only to document the recovered sampler object.
# Active workflows use summarize_fit()/write_analysis_outputs().
.abandoned_mcmc_diagnostics_m0 <- function(start.iter, n.sim, data, params, create.plot=TRUE,beta_param) {
  n <- dim(data$data)[1]
  ni <- dim(data$data)[2]
  if (create.plot) {
    #par(mfrow=c(5,2))
    plot(params$beta[start.iter:n.sim, 1, 1], type="l", col="darkred", ylab="beta[1]")
    plot(params$beta[start.iter:n.sim, 2, 1], type="l", col="darkred", ylab="beta[2]")
    plot(params$b[start.iter:n.sim, 1, 1], type="l", col="darkred", ylab="b[1]")
    hist(apply(params$b[start.iter:n.sim,,1], 2, mean), xlab="b", breaks=seq(-30,30,1))
    plot(params$w[start.iter:n.sim, 1, 1], type="l", col="darkred", ylab="w[1,1]")
    hist(apply(params$w[start.iter:n.sim,,1], 2, mean), xlab="b", breaks=seq(-50,50,1))
    plot(params$sigma.r[start.iter:n.sim, 1], type="l", col="darkred", ylab="sigma.r")
    hist(apply(params$rho[start.iter:n.sim,,1], 2, mean), breaks=seq(-1,1,0.1))
    hist(apply(params$sigma.s[start.iter:n.sim,,1], 2, mean), breaks=seq(0,20,0.1))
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
         sigma.r.mean = mean(params$sigma.r[start.iter:n.sim,1]),
         sigma.r.sd = sd(params$sigma.r[start.iter:n.sim,1]),
         w.mean = apply(params$w[start.iter:n.sim,,1], 2, mean),
         w.sd = apply(params$w[start.iter:n.sim,,1], 2, sd),
         sigma.s.mean = apply(params$sigma.s[start.iter:n.sim,,1], 2, mean),
         sigma.s.sd = apply(params$sigma.s[start.iter:n.sim,,1], 2, sd),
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
