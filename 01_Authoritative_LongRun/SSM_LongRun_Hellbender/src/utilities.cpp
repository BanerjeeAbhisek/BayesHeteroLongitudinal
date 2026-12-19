// [[Rcpp::depends("RcppArmadillo")]]
// [[Rcpp::depends(BH)]]
// [[Rcpp::depends(RcppProgress)]]

#define BOOST_DISABLE_ASSERTS true

//#define ZTOL (DOUBLE_EPS*10.0)
#define ZTOL (2.220446e-16 * 10.0)

#include <RcppArmadillo.h>
#include <RcppArmadilloExtensions/sample.h>
#include <boost/random/normal_distribution.hpp>
#include <boost/random/chi_squared_distribution.hpp>
#include <sitmo.hpp>
#include <progress.hpp>
#include <progress_bar.hpp>

using namespace Rcpp;

// // [[Rcpp::plugins(cpp11)]]
// 
// using std::pow;
// using std::sqrt;
// using std::abs;
// using std::exp;
// using std::log;
// using std::floor;
// using std::ceil;
// using Rcpp::NumericVector;
// using std::tan;
// using std::atan;
// 
// static const double SQRT_2_PI    = 2.506628274631000241612;  // sqrt(2*pi)
// static const double PHI_0        = 0.3989422804014327028632; // dnorm(0)
// static const double LOG_2F       = 0.6931471805599452862268; // log(2)
// 
// static const double MIN_DIFF_EPS = 1e-8;
// 
// // MACROS
// 
// #define GETV(x, i)      x(i % x.n_elem)    // wrapped indexing of vector
// #define GETM(x, i, j)   x(i % x.n_rows, j)   // wrapped indexing of matrix
// #define VALID_PROB(p)   ((p >= 0.0) && (p <= 1.0))
// 
// 
// 
// inline double logpdf_hcauchy(double x, double sigma,
//                              bool& throw_warning) {
// #ifdef IEEE_754
//   if (ISNAN(x) || ISNAN(sigma))
//     return x+sigma;
// #endif
//   if (sigma <= 0.0) {
//     throw_warning = true;
//     return NAN;
//   }
//   if (x < 0.0)
//     return R_NegInf;
//   // 2.0/(M_PI*(1.0 + pow(x/sigma, 2.0)))/sigma;
//   return LOG_2F - log(M_PI) - log1p(exp( (log(x)-log(sigma)) * 2.0 )) - log(sigma);
// }
// 
// inline double cdf_hcauchy(double x, double sigma, bool& throw_warning) {
// #ifdef IEEE_754
//   if (ISNAN(x) || ISNAN(sigma))
//     return x+sigma;
// #endif
//   if (sigma <= 0.0) {
//     throw_warning = true;
//     return NAN;
//   }
//   if (x < 0.0)
//     return 0.0;
//   return 2.0/M_PI * atan(x/sigma);
// }
// 
// inline double invcdf_hcauchy(double p, double sigma,
//                              bool& throw_warning) {
// #ifdef IEEE_754
//   if (ISNAN(p) || ISNAN(sigma))
//     return p+sigma;
// #endif
//   if (sigma <= 0.0 || !VALID_PROB(p)) {
//     throw_warning = true;
//     return NAN;
//   }
//   return sigma * tan((M_PI*p)/2.0);
// }
// 
// inline double rng_hcauchy(double sigma, bool& throw_warning) {
//   if (ISNAN(sigma) || sigma <= 0.0) {
//     throw_warning = true;
//     return NA_REAL;
//   }
//   return abs(R::rcauchy(0.0, sigma));
// }
// 
// 
// // [[Rcpp::export]]
// arma::colvec cpp_dhcauchy(
//     const arma::colvec &x,
//     const arma::colvec &sigma,
//     const bool& log_prob = false
// ) {
//   
//   if (std::min({x.n_elem, sigma.n_elem}) < 1) {
//     return arma::zeros(1);
//   }
//   
//   int Nmax = std::max({
//     x.n_elem,
//     sigma.n_elem
//   });
//   arma::vec p(Nmax);
//   
//   bool throw_warning = false;
//   
//   for (int i = 0; i < Nmax; i++)
//     p[i] = logpdf_hcauchy(GETV(x, i), GETV(sigma, i),
//                           throw_warning);
//   
//   if (!log_prob)
//     p = arma::exp(p);
//   
//   if (throw_warning)
//     Rcpp::warning("NaNs produced");
//   
//   return p;
// }
// 
// 
// // [[Rcpp::export]]
// NumericVector cpp_phcauchy(
//     const NumericVector& x,
//     const NumericVector& sigma,
//     bool lower_tail = true, bool log_prob = false
// ) {
//   
//   if (std::min({x.length(), sigma.length()}) < 1) {
//     return NumericVector(0);
//   }
//   
//   int Nmax = std::max({
//     x.length(),
//     sigma.length()
//   });
//   NumericVector p(Nmax);
//   
//   bool throw_warning = false;
//   
//   for (int i = 0; i < Nmax; i++)
//     p[i] = cdf_hcauchy(GETV(x, i), GETV(sigma, i),
//                        throw_warning);
//   
//   if (!lower_tail)
//     p = 1.0 - p;
//   
//   if (log_prob)
//     p = Rcpp::log(p);
//   
//   if (throw_warning)
//     Rcpp::warning("NaNs produced");
//   
//   return p;
// }
// 
// 
// // [[Rcpp::export]]
// NumericVector cpp_qhcauchy(
//     const arma::vec& p,
//     const arma:;vec& sigma,
//     const bool& lower_tail = true,
//     const bool& log_prob = false
// ) {
//   
//   if (std::min({p.length(), sigma.length()}) < 1) {
//     return arma::vec(0);
//   }
//   
//   int Nmax = std::max({
//     p.n_elem,
//     sigma.n_elem
//   });
//   arma::vec q(Nmax);
//   arma::vec pp = Rcpp::clone(p);
//   
//   bool throw_warning = false;
//   
//   if (log_prob)
//     pp = Rcpp::exp(pp);
//   
//   if (!lower_tail)
//     pp = 1.0 - pp;
//   
//   for (int i = 0; i < Nmax; i++)
//     q[i] = invcdf_hcauchy(GETV(pp, i), GETV(sigma, i),
//                           throw_warning);
//   
//   if (throw_warning)
//     Rcpp::warning("NaNs produced");
//   
//   return q;
// }
// 
// 
// // [[Rcpp::export]]
// arma::vec cpp_rhcauchy(
//     const int& n,
//     const arma::vec &sigma
// ) {
//   
//   if (sigma.n_elem < 1) {
//     Rcpp::warning("NAs produced");
//     return arma::vec(n, NA_REAL);
//   }
//   
//   arma::vec x(n);
//   
//   bool throw_warning = false;
//   
//   for (int i = 0; i < n; i++)
//     x(i) = rng_hcauchy(GETV(sigma, i), throw_warning);
//   
//   if (throw_warning)
//     Rcpp::warning("NAs produced");
//   
//   return x;
// }







/****************************************************************************************
 * *********************** Generalized Inverse Gaussian Sampling ************************
 ****************************************************************************************/

double _gig_mode(double lambda, double omega) {
  /*---------------------------------------------------------------------------*/
  /* Compute mode of GIG distribution.                                         */
  /*                                                                           */
  /* Parameters:                                                               */
  /*   lambda .. parameter for distribution                                    */
  /*   omega ... parameter for distribution                                    */
  /*                                                                           */
  /* Return:                                                                   */
  /*   mode                                                                    */
  /*---------------------------------------------------------------------------*/
  
  if (lambda >= 1.) {
    /* mode of fgig(x) */
    return (sqrt((lambda-1.)*(lambda-1.) + omega*omega)+(lambda-1.))/omega;
  } else {
    /* 0 <= lambda < 1: use mode of f(1/x) */
    return omega / (sqrt((1.-lambda)*(1.-lambda) + omega*omega)+(1.-lambda));
  }
} /* end of _gig_mode() */
    
    /*---------------------------------------------------------------------------*/
    
    void _rgig_ROU_noshift (arma::rowvec &res, int n, double lambda, double lambda_old, 
                            double omega, double alpha) {
      /*---------------------------------------------------------------------------*/
      /* Tpye 1:                                                                   */
      /* Ratio-of-uniforms without shift.                                          */
      /*   Dagpunar (1988), Sect.~4.6.2                                            */
      /*   Lehner (1989)                                                           */
      /*---------------------------------------------------------------------------*/
      
      double xm, nc;     /* location of mode; c=log(f(xm)) normalization constant */
      double ym, um;     /* location of maximum of x*sqrt(f(x)); umax of MBR */
      double s, t;       /* auxiliary variables */
      double U, V, X;    /* random variables */
      
      int i;             /* loop variable (number of generated random variables) */
      int count = 0;     /* counter for total number of iterations */
      
      /* -- Setup -------------------------------------------------------------- */
      
      /* shortcuts */
      t = 0.5 * (lambda-1.);
      s = 0.25 * omega;
      
      /* mode = location of maximum of sqrt(f(x)) */
      xm = _gig_mode(lambda, omega);
      
      /* normalization constant: c = log(sqrt(f(xm))) */
      nc = t*log(xm) - s*(xm + 1./xm);
      
      /* location of maximum of x*sqrt(f(x)):           */
      /* we need the positive root of                   */
      /*    omega/2*y^2 - (lambda+1)*y - omega/2 = 0    */
      ym = ((lambda+1.) + sqrt((lambda+1.)*(lambda+1.) + omega*omega))/omega;
      
      /* boundaries of minmal bounding rectangle:                   */
      /* we us the "normalized" density f(x) / f(xm). hence         */
      /* upper boundary: vmax = 1.                                  */
      /* left hand boundary: umin = 0.                              */
      /* right hand boundary: umax = ym * sqrt(f(ym)) / sqrt(f(xm)) */
      um = exp(0.5*(lambda+1.)*log(ym) - s*(ym + 1./ym) - nc);
      
      /* -- Generate sample ---------------------------------------------------- */
      
      for (i=0; i<n; i++) {
        do {
          ++count;
          U = um * unif_rand();        /* U(0,umax) */
      V = unif_rand();             /* U(0,vmax) */
      X = U/V;
        }                              /* Acceptance/Rejection */
      while (((log(V)) > (t*log(X) - s*(X + 1./X) - nc)));
        
        /* store random point */
        res(i) = (lambda_old < 0.) ? (alpha / X) : (alpha * X);
      }
      
      /* -- End ---------------------------------------------------------------- */
      
      return;
    } /* end of _rgig_ROU_noshift() */
      
      
      /*---------------------------------------------------------------------------*/
      
      void _rgig_newapproach1 (arma::rowvec &res, int n, double lambda, 
                               double lambda_old, double omega, double alpha) {
        /*---------------------------------------------------------------------------*/
        /* Type 4:                                                                   */
        /* New approach, constant hat in log-concave part.                           */
        /* Draw sample from GIG distribution.                                        */
        /*                                                                           */
        /* Case: 0 < lambda < 1, 0 < omega < 1                                       */
        /*                                                                           */
        /* Parameters:                                                               */
        /*   n ....... sample size (positive integer)                                */
        /*   lambda .. parameter for distribution                                    */
        /*   omega ... parameter for distribution                                    */
        /*                                                                           */
        /* Return:                                                                   */
        /*   random sample of size 'n'                                               */
        /*---------------------------------------------------------------------------*/
        
        /* parameters for hat function */
        double A[3], Atot;  /* area below hat */
        double k0;          /* maximum of PDF */
        double k1, k2;      /* multiplicative constant */
        
        double xm;          /* location of mode */
        double x0;          /* splitting point T-concave / T-convex */
        double a;           /* auxiliary variable */
        
        double U, V, X;     /* random numbers */
        double hx;          /* hat at X */
        
        int i;              /* loop variable (number of generated random variables) */
        int count = 0;      /* counter for total number of iterations */
        
        /* -- Check arguments ---------------------------------------------------- */
        if (lambda >= 1. || omega >1.) {
          stop ("error: invalid parameters");
        }
        
        /* -- Setup -------------------------------------------------------------- */
        
        /* mode = location of maximum of sqrt(f(x)) */
        xm = _gig_mode(lambda, omega);
        
        /* splitting point */
        x0 = omega/(1.-lambda);
        
        /* domain [0, x_0] */
        k0 = exp((lambda-1.)*log(xm) - 0.5*omega*(xm + 1./xm));     /* = f(xm) */
        A[0] = k0 * x0;
        
        /* domain [x_0, Infinity] */
        if (x0 >= 2./omega) {
          k1 = 0.;
          A[1] = 0.;
          k2 = pow(x0, lambda-1.);
          A[2] = k2 * 2. * exp(-omega*x0/2.)/omega;
        } else {
          /* domain [x_0, 2/omega] */
          k1 = exp(-omega);
          A[1] = (lambda == 0.) 
            ? k1 * log(2./(omega*omega))
              : k1 / lambda * ( pow(2./omega, lambda) - pow(x0, lambda) );
          
          /* domain [2/omega, Infinity] */
          k2 = pow(2/omega, lambda-1.);
          A[2] = k2 * 2 * exp(-1.)/omega;
        }
        
        /* total area */
        Atot = A[0] + A[1] + A[2];
        
        /* -- Generate sample ---------------------------------------------------- */
        
        for (i=0; i<n; i++) {
          do {
            ++count;
            
            /* get uniform random number */
            V = Atot * unif_rand();
            
            do {
              
              /* domain [0, x_0] */
              if (V <= A[0]) {
                X = x0 * V / A[0];
                hx = k0;
                break;
              }
              
              /* domain [x_0, 2/omega] */
              V -= A[0];
              if (V <= A[1]) {
                if (lambda == 0.) {
                  X = omega * exp(exp(omega)*V);
                  hx = k1 / X;
                }
                else {
                  X = pow(pow(x0, lambda) + (lambda / k1 * V), 1./lambda);
                  hx = k1 * pow(X, lambda-1.);
                }
                break;
              }
              
              /* domain [max(x0,2/omega), Infinity] */
              V -= A[1];
              a = (x0 > 2./omega) ? x0 : 2./omega;
              X = -2./omega * log(exp(-omega/2. * a) - omega/(2.*k2) * V);
              hx = k2 * exp(-omega/2. * X);
              break;
              
            } while(0);
            
            /* accept or reject */
            U = unif_rand() * hx;
            
            if (log(U) <= (lambda-1.) * log(X) - omega/2. * (X+1./X)) {
              /* store random point */
              res(i) = (lambda_old < 0.) ? (alpha / X) : (alpha * X);
              break;
            }
          } while(1);
          
        }
        
        /* -- End ---------------------------------------------------------------- */
        
        return;
      } /* end of _rgig_newapproach1() */
        
        /*---------------------------------------------------------------------------*/
        
        void _rgig_ROU_shift_alt (arma::rowvec &res, int n, double lambda, double lambda_old, 
                                  double omega, double alpha) {
          /*---------------------------------------------------------------------------*/
          /* Type 8:                                                                   */
          /* Ratio-of-uniforms with shift by 'mode', alternative implementation.       */
          /*   Dagpunar (1989)                                                         */
          /*   Lehner (1989)                                                           */
          /*---------------------------------------------------------------------------*/
          
          double xm, nc;     /* location of mode; c=log(f(xm)) normalization constant */
          double s, t;       /* auxiliary variables */
          double U, V, X;    /* random variables */
          
          int i;             /* loop variable (number of generated random variables) */
          int count = 0;     /* counter for total number of iterations */
          
          double a, b, c;    /* coefficent of cubic */
          double p, q;       /* coefficents of depressed cubic */
          double fi, fak;    /* auxiliary results for Cardano's rule */
          
          double y1, y2;     /* roots of (1/x)*sqrt(f((1/x)+m)) */
          
          double uplus, uminus;  /* maximum and minimum of x*sqrt(f(x+m)) */
          
          /* -- Setup -------------------------------------------------------------- */
          
          /* shortcuts */
          t = 0.5 * (lambda-1.);
          s = 0.25 * omega;
          
          /* mode = location of maximum of sqrt(f(x)) */
          xm = _gig_mode(lambda, omega);
          
          /* normalization constant: c = log(sqrt(f(xm))) */
          nc = t*log(xm) - s*(xm + 1./xm);
          
          /* location of minimum and maximum of (1/x)*sqrt(f(1/x+m)):  */
          
          /* compute coeffients of cubic equation y^3+a*y^2+b*y+c=0 */
          a = -(2.*(lambda+1.)/omega + xm);       /* < 0 */
          b = (2.*(lambda-1.)*xm/omega - 1.);
          c = xm;
          
          /* we need the roots in (0,xm) and (xm,inf) */
          
          /* substitute y=z-a/3 for depressed cubic equation z^3+p*z+q=0 */
          p = b - a*a/3.;
          q = (2.*a*a*a)/27. - (a*b)/3. + c;
          
          /* use Cardano's rule */
          fi = acos(-q/(2.*sqrt(-(p*p*p)/27.)));
          fak = 2.*sqrt(-p/3.);
          y1 = fak * cos(fi/3.) - a/3.;
          y2 = fak * cos(fi/3. + 4./3.*M_PI) - a/3.;
          
          /* boundaries of minmal bounding rectangle:                  */
          /* we us the "normalized" density f(x) / f(xm). hence        */
          /* upper boundary: vmax = 1.                                 */
          /* left hand boundary: uminus = (y2-xm) * sqrt(f(y2)) / sqrt(f(xm)) */
          /* right hand boundary: uplus = (y1-xm) * sqrt(f(y1)) / sqrt(f(xm)) */
          uplus  = (y1-xm) * exp(t*log(y1) - s*(y1 + 1./y1) - nc);
          uminus = (y2-xm) * exp(t*log(y2) - s*(y2 + 1./y2) - nc);
          
          /* -- Generate sample ---------------------------------------------------- */
          
          for (i=0; i<n; i++) {
            do {
              ++count;
              U = uminus + unif_rand() * (uplus - uminus);    /* U(u-,u+)  */
          V = unif_rand();                                /* U(0,vmax) */
          X = U/V + xm;
            }                                         /* Acceptance/Rejection */
          while ((X <= 0.) || ((log(V)) > (t*log(X) - s*(X + 1./X) - nc)));
            
            /* store random point */
            res(i) = (lambda_old < 0.) ? (alpha / X) : (alpha * X);
          }
          
          /* -- End ---------------------------------------------------------------- */
          
          return;
        } /* end of _rgig_ROU_shift_alt() */
          
          /*---------------------------------------------------------------------------*/
          
          double _unur_bessel_k_nuasympt (double x, double nu, int islog, int expon_scaled) {
            /*---------------------------------------------------------------------------*/
            /* Asymptotic expansion of Bessel K_nu(x) function                           */
            /* when BOTH  nu and x  are large.                                           */
            /*                                                                           */
            /* parameters:                                                               */
            /*   x            ... argument for K_nu()                                    */
            /*   nu           ... order or Bessel function                               */
            /*   islog        ... return logarithm of result TRUE and result when FALSE  */
            /*   expon_scaled ... return exp(-x)*K_nu(x) when TRUE and K_nu(x) when FALSE*/
            /*                                                                           */
            /*---------------------------------------------------------------------------*/
            /*                                                                           */
            /* references:                                                               */
            /* ##  Abramowitz & Stegun , p.378, __ 9.7.8. __                             */
            /*                                                                           */
            /* ## K_nu(nu * z) ~ sqrt(pi/(2*nu)) * exp(-nu*eta)/(1+z^2)^(1/4)            */
            /* ##                   * {1 - u_1(t)/nu + u_2(t)/nu^2 - ... }               */
            /*                                                                           */
            /* ## where   t = 1 / sqrt(1 + z^2),                                         */
            /* ##       eta = sqrt(1 + z^2) + log(z / (1 + sqrt(1+z^2)))                 */
            /* ##                                                                        */
            /* ## and u_k(t)  from  p.366  __ 9.3.9 __                                   */
            /*                                                                           */
            /* ## u0(t) = 1                                                              */
            /* ## u1(t) = (3*t - 5*t^3)/24                                               */
            /* ## u2(t) = (81*t^2 - 462*t^4 + 385*t^6)/1152                              */
            /* ## ...                                                                    */
            /*                                                                           */
            /* ## with recursion  9.3.10    for  k = 0, 1, .... :                        */
            /* ##                                                                        */
            /* ## u_{k+1}(t) = t^2/2 * (1 - t^2) * u'_k(t) +                             */
            /* ##            1/8  \int_0^t (1 - 5*s^2)* u_k(s) ds                        */
            /*---------------------------------------------------------------------------*/
            /*                                                                           */
            /* Original implementation in R code (R package "Bessel" v. 0.5-3) by        */
            /*   Martin Maechler, Date: 23 Nov 2009, 13:39                               */
            /*                                                                           */
            /* Translated into C code by Kemal Dingic, Oct. 2011.                        */
            /*                                                                           */
            /* Modified by Josef Leydold on Tue Nov  1 13:22:09 CET 2011                 */
            /*                                                                           */
            /*---------------------------------------------------------------------------*/
            
#define M_LNPI     1.14472988584940017414342735135      /* ln(pi) */
            
            double z;                   /* rescaled argument for K_nu() */
            double sz, t, t2, eta;      /* auxiliary variables */
            double d, u1t,u2t,u3t,u4t;  /* (auxiliary) results for Debye polynomials */
            double res;                 /* value of log(K_nu(x)) [= result] */
            
            /* rescale: we comute K_nu(z * nu) */
            z = x / nu;
            
            /* auxiliary variables */
            sz = hypot(1,z);   /* = sqrt(1+z^2) */
            t = 1. / sz;
            t2 = t*t;
            
            eta = (expon_scaled) ? (1./(z + sz)) : sz;
            eta += log(z) - log1p(sz);                  /* = log(z/(1+sz)) */
            
            /* evaluate Debye polynomials u_j(t) */
            u1t = (t * (3. - 5.*t2))/24.;
            u2t = t2 * (81. + t2*(-462. + t2 * 385.))/1152.;
            u3t = t*t2 * (30375. + t2 * (-369603. + t2 * (765765. - t2 * 425425.)))/414720.;
            u4t = t2*t2 * (4465125. 
                             + t2 * (-94121676.
                             + t2 * (349922430. 
                             + t2 * (-446185740. 
                             + t2 * 185910725.)))) / 39813120.;
                             d = (-u1t + (u2t + (-u3t + u4t/nu)/nu)/nu)/nu;
                             
                             /* log(K_nu(x)) */
                             res = log(1.+d) - nu*eta - 0.5*(log(2.*nu*sz) - M_LNPI);
                             
                             return (islog ? res : exp(res));
          } /* end of _unur_bessel_k_nuasympt() */
                             
                             // [[Rcpp::export]]
                             arma::rowvec rgig_cpp(int n, double lambda, double chi, double psi) {
                               /*---------------------------------------------------------------------------*/
                               /* Draw sample from GIG distribution.                                        */
                               /* without calling GetRNGstate() ... PutRNGstate()                           */
                               /*                                                                           */
                               /* Parameters:                                                               */
                               /*   n ....... sample size (positive integer)                                */
                               /*   lambda .. parameter for distribution                                    */
                               /*   chi   ... parameter for distribution                                    */
                               /*   psi   ... parameter for distribution                                    */
                               /*                                                                           */
                               /* Return:                                                                   */
                               /*   random sample of size 'n'                                               */
                               /*---------------------------------------------------------------------------*/
                               
                               double omega, alpha;     /* parameters of standard distribution */
                               arma::rowvec res(n);
                               int i;
                               
                               /* check sample size */
                               if (n<=0) {
                                 stop("sample size 'n' must be positive integer.");
                               }
                               
                               /* check GIG parameters: */
                               if ( !(R_FINITE(lambda) && R_FINITE(chi) && R_FINITE(psi)) ||
                               (chi <  0. || psi < 0)      || 
                               (chi == 0. && lambda <= 0.) ||
                               (psi == 0. && lambda >= 0.) ) {
                                 stop("invalid parameters for GIG distribution: lambda=%g, chi=%g, psi=%g",
                                      lambda, chi, psi);
                               }
                               
                               if (chi < ZTOL) { 
                                 /* special cases which are basically Gamma and Inverse Gamma distribution */
                                 if (lambda > 0.0) {
                                   for (i=0; i<n; i++) res(i) = R::rgamma(lambda, 2.0/psi); 
                                 }
                                 else {
                                   for (i=0; i<n; i++) res(i) = 1.0/R::rgamma(-lambda, 2.0/psi); 
                                 }    
                               }
                               
                               else if (psi < ZTOL) {
                                 /* special cases which are basically Gamma and Inverse Gamma distribution */
                                 if (lambda > 0.0) {
                                   for (i=0; i<n; i++) res(i) = 1.0/R::rgamma(lambda, 2.0/chi); 
                                 }
                                 else {
                                   for (i=0; i<n; i++) res(i) = R::rgamma(-lambda, 2.0/chi); 
                                 }    
                                 
                               }
                               
                               else {
                                 double lambda_old = lambda;
                                 if (lambda < 0.) lambda = -lambda;
                                 alpha = sqrt(chi/psi);
                                 omega = sqrt(psi*chi);
                                 
                                 /* run generator */
                                 do {
                                   if (lambda > 2. || omega > 3.) {
                                     /* Ratio-of-uniforms with shift by 'mode', alternative implementation */
                                     _rgig_ROU_shift_alt(res, n, lambda, lambda_old, omega, alpha);
                                     break;
                                   }
                                   
                                   if (lambda >= 1.-2.25*omega*omega || omega > 0.2) {
                                     /* Ratio-of-uniforms without shift */
                                     _rgig_ROU_noshift(res, n, lambda, lambda_old, omega, alpha);
                                     break;
                                   }
                                   
                                   if (lambda >= 0. && omega > 0.) {
                                     /* New approach, constant hat in log-concave part. */
                                     _rgig_newapproach1(res, n, lambda, lambda_old, omega, alpha);
                                     break;
                                   }
                                   
                                   /* else */
                                   stop("parameters must satisfy lambda>=0 and omega>0.");
                                   
                                 } while (0);
                               }
                               
                               /* return result */
                               return res;
                               
                             }




/****************************************************************************************
 * **************************** Multivariate Normal Sampling ****************************
 ****************************************************************************************/

// [[Rcpp::export]]
arma::mat rmvn_cpp(uint32_t n,  
                   arma::colvec &mu_t,  
                   arma::mat &sigma,
                   int ncores,
                   bool isChol)
{ 
  // uint32_t n = as<uint32_t>(n_);
  // arma::rowvec mu = as<arma::rowvec>(mu_);  
  // arma::mat sigma = as<arma::mat>(sigma_); 
  // unsigned int  ncores = as<unsigned int>(ncores_); 
  // bool isChol = as<bool>(isChol_); 
  
  arma::rowvec mu = mu_t.t();
  unsigned int d = mu.n_elem;
  
  arma::mat A(n,d);
  
  try {
    if(n < 1) stop("n should be a positive integer");
    if(ncores == 0) stop("ncores has to be positive");
    if(d != sigma.n_cols) stop("mu.n_elem != sigma.n_cols");
    if(d != sigma.n_rows) stop("mu.n_elem != sigma.n_rows");
    if(d != A.n_cols) stop("mu.n_elem != A.ncol()");
    if(n != A.n_rows) stop("n != A.nrow()");
    
    // The A matrix that will be filled with firstly with standard normal rvs,
    // and finally with multivariate normal rvs.
    // We A wrap into a arma::mat "tmp" without making a copy.
    arma::mat tmp( A.begin(), A.n_rows, A.n_cols, false );
    
    RNGScope scope; // Declare RNGScope after the output in order to avoid a known Rcpp bug.
    
    // Calculate cholesky dec unless sigma is already a cholesky dec.
    arma::mat cholDec;
    if( isChol == false ) {
      cholDec = trimatu( arma::chol(sigma) );
    }
    else{
      cholDec = trimatu( sigma );
    }
    
    // What I do to seed the sitmo::prng_engine is tricky. I produce "ncores" uniform numbers 
    // between 1 and the largest uint32_t, which are the seeds. I put the first one in "coreSeed". 
    // If there is no support for OpenMP only this seed will be used, as the computations will be 
    // sequential. If there is support for OpenMP, "coreSeed" will be over-written, so that each 
    // core will get its own seed. 
    // NumericVector seeds = runif(ncores, 1.0, std::numeric_limits<uint32_t>::max());
    
    NumericVector seeds(ncores);
    seeds[0] = runif(1, 1.0, std::numeric_limits<uint32_t>::max())[0];
    for (unsigned int j = 0;  j < ncores - 1; j++){
      seeds[j+1] = seeds[j] - 1.0;
      if (seeds[j+1] < 1.0) seeds[j] = std::numeric_limits<uint32_t>::max() - 1.0;
    }
    
#ifdef _OPENMP
#pragma omp parallel num_threads(ncores) if(ncores > 1)
{
#endif
  
  double acc;
  uint32_t irow, icol, ii;
  arma::rowvec work(d);
  
  uint32_t coreSeed = static_cast<uint32_t>(seeds[0]);
  
  // (Optionally) over-writing the seed here
#ifdef _OPENMP
  coreSeed = static_cast<uint32_t>( seeds[omp_get_thread_num()] );
#endif
  
  sitmo::prng_engine engine( coreSeed );
  boost::normal_distribution<> normal(0.0, 1.0);
  
  // Filling "out" with standard normal rvs
#ifdef _OPENMP
#pragma omp for schedule(static)
#endif
  for (irow = 0; irow < n; irow++) 
    for (icol = 0; icol < d; icol++) 
      A(irow, icol) = normal(engine);
  
  // Multiplying "out"" by cholesky decomposition of covariance and adding the
  // mean to obtain the desired multivariate normal data rvs.
#ifdef _OPENMP
#pragma omp for schedule(static)
#endif
  for(irow = 0; irow < n; irow++)
  {
    
    for(icol = 0; icol < d; icol++)
    {
      acc = 0.0;
      
      for(ii = 0; ii <= icol; ii++) acc += tmp.at(irow, ii) * cholDec.at(ii, icol); 
      
      work.at(icol) = acc; 
      
    }
    
    tmp(arma::span(irow), arma::span::all) = work + mu;       
  }
  
#ifdef _OPENMP
}
#endif

//return R_NilValue;

  } catch( std::exception& __ex__){
    forward_exception_to_r(__ex__);
  } catch(...){
    ::Rf_error( "c++ exception (unknown reason)" );
  }
  
  return A;
}

static double const log2pi = std::log(2.0*M_PI);

void inplace_tri_mat_mult(arma::rowvec &x, arma::mat const &trimat){
  arma::uword const n = trimat.n_cols;
  
  for(unsigned j = n; j-- > 0;){
    double tmp(0.);
    for(unsigned i = 0; i <= j; ++i)
      tmp += trimat.at(i, j) * x[i];
    x[j] = tmp;
  }
}

// [[Rcpp::export]]
arma::vec dmvn_cpp(arma::mat const &x,  
                   arma::rowvec const &mean,  
                   arma::mat const &sigma, 
                   bool const logd = false) { 
  using arma::uword;
  uword const n = x.n_rows, 
    xdim = x.n_cols;
  arma::vec out(n);
  arma::mat const rooti = arma::inv(trimatu(arma::chol(sigma)));
  double const rootisum = arma::sum(log(rooti.diag())), 
    constants = -(double)xdim/2.0 * log2pi, 
    other_terms = rootisum + constants;
  
  arma::rowvec z;
  for (uword i = 0; i < n; i++) {
    z = (x.row(i) - mean);
    inplace_tri_mat_mult(z, rooti);
    out(i) = other_terms - 0.5 * arma::dot(z, z);     
  }  
  
  if (logd)
    return out;
  return exp(out);
}

// [[Rcpp::export]]
double rgengamma_cpp(double shape, double scale, double p) {
  double sample = R::rgamma(shape, scale);
  return (std::pow(sample, p));
}

// [[Rcpp::export]]
double dgengamma_cpp(double x, double shape, double scale, double p, bool logd) {
  return (R::dgamma(std::pow(x,1./p), shape, scale, logd));
}

// [[Rcpp::export]]
arma::colvec dgengamma_vec_cpp(arma::vec &x, double shape, double scale, double p, bool logd) {
  NumericVector density_vec;
  density_vec = dgamma(pow(NumericVector(x.begin(), x.end()),1./p),
                       shape, scale, logd);
  arma::colvec density_vec_arma(density_vec.begin(), density_vec.size(), false);
  return(density_vec_arma);
}


/****************************************************************************************
 * ********************* Stochastic Differential Equation Sampling **********************
 ****************************************************************************************/


// [[Rcpp::export]]
arma::vec rcpp_update_z(List X, List D, int M, double delta, arma::mat &theta, arma::vec &pi_p, 
                        double sigma2) {
  List X_list(X);
  List D_list(D);
  int K = theta.n_rows;
  arma::vec log_prob_zi(K);
  arma::vec sample_cls(M);
  arma::vec mean_ij(2);
  for (int i = 0; i < M; i++) {
    // for every sde
    arma::mat Xi_mat = as<arma::mat>(X_list[i]);
    List Di_list(D_list[i]);
    // for every class
    for (int cl = 0; cl < K; cl++) {
      log_prob_zi(cl) = 0;
      for (int j = 0; j < Di_list.size(); j++) {
        if (j == 0) {
          log_prob_zi(cl) += log(pi_p(cl));
          continue;
        }
        arma::mat Dij_prev = as<arma::mat>(Di_list[j-1]);
        mean_ij = Xi_mat.row(j-1).t() + delta*(Dij_prev*theta.row(cl).t());
        arma::mat Sigma = arma::diagmat(sigma2*arma::ones(2));
        log_prob_zi(cl) += dmvn_cpp(Xi_mat.row(j), mean_ij.t(), Sigma, TRUE)(0,0);
      }
    }
    arma::vec prob_zi = arma::exp(log_prob_zi);
    sample_cls(i) = RcppArmadillo::sample(arma::linspace(1,K,K), 1, false, prob_zi)(0);
  }
  return(sample_cls);
}




/****************************************************************************************
 * ******************************     Horseshoe Sampling     ****************************
 ****************************************************************************************/


// [[Rcpp::export]]
SEXP horseshoe_sampler(arma::mat &X, arma::colvec &y, int n_iter) {
  int n = X.n_rows;
  int p = X.n_cols;
  arma::colvec theta = arma::zeros(p);
  arma::colvec lambda2 = arma::ones(p);
  arma::colvec log_lambda2 = arma::ones(p);
  double tau2 = 1.;
  arma::colvec gam = arma::ones(n);
  arma::mat inv_Sigma_gam2 = arma::diagmat(1/gam);
  double mh_sig_lambda2 = 0.5;
  double mh_sig_tau2 = 0.5;
  double sigma2 = 1.;
  double mh_log_ratio;
  
  // Temporary variables ---------------------------------------------------------
  arma::mat U(n,p);
  arma::mat Sigma_theta(p,p);
  arma::colvec mu_theta(p);
  arma::vec update_choice(2), update_prob(2); // MH related variables
  arma::vec log_post_lambda2;
  double lambda2_new;
  double log_post_lambda2_new = 0.;
  double p_lambda2 = 0.;
  double tau2_new;
  double p_tau2;
  
  // saving variables ------------------------------------------------------------
  arma::mat save_theta(n_iter, p);
  arma::mat save_gam(n_iter, n);
  arma::mat save_lambda2(n_iter, p);
  
  for (int iter = 0; iter < n_iter; iter++) {
    // updating theta ------------------------------------------------------------
    U = X % arma::repmat(y, 1, p);
    Sigma_theta = arma::inv(U.t()*inv_Sigma_gam2*U + arma::diagmat(1/(lambda2*tau2)));
    mu_theta = Sigma_theta * U.t() * inv_Sigma_gam2 * (1+gam);
    theta = rmvn_cpp(1, mu_theta, Sigma_theta, 1, false).row(0).t();
    
    // updating gam --------------------------------------------------------------
    for (int i = 0; i < n; i++) {
      gam(i) = rgig_cpp(1, 1/2, std::pow(1.-arma::dot(U.row(i), theta),2), 1.)(0);
    }
    inv_Sigma_gam2 = arma::diagmat(1/gam);
    
    // updating lambda2
    log_lambda2 = arma::log(lambda2);
    log_post_lambda2 = 
      -1/2*arma::pow(theta,2)/(lambda2*tau2) - 
      arma::log(lambda2) - arma::log(sigma2 + lambda2);
    mh_log_ratio = 0.;
    for (int i = 0; i < p; i++) {
      lambda2_new = (as<arma::vec>(rlnorm(1, (double) log_lambda2(i), 
                                          mh_sig_lambda2)))(0);
      log_post_lambda2_new = 
        -1/2*std::pow(theta(i),2) - std::log(lambda2_new) - 
        std::log(sigma2 + lambda2_new);
      mh_log_ratio =
        (R::dlnorm(lambda2(i), std::log(lambda2_new), mh_sig_lambda2, true) + 
        log_post_lambda2_new) -
        (R::dlnorm(lambda2_new, std::log(lambda2(i)), mh_sig_lambda2, true) + 
        log_post_lambda2(i));
      p_lambda2 = (1. < std::exp(mh_log_ratio) ? 1. : std::exp(mh_log_ratio));
      update_choice = {lambda2(i), lambda2_new};
      update_prob = {1-p_lambda2, p_lambda2};
      lambda2(i) = RcppArmadillo::sample(update_choice, 1, false, update_choice)(0);
    }
    
    // updating tau2
    tau2_new = (as<arma::vec>(rlnorm(1, std::log(tau2), mh_sig_tau2)))[0];
    p_tau2 = 0;
    mh_log_ratio = 
      (-1/(2*tau2_new)*arma::sum(arma::pow(theta,2)/lambda2) - 
      (p+1)/2*std::log(tau2_new) - 
      std::log(sigma2+tau2_new)) -
      (-1/(2*tau2)*arma::sum(arma::pow(theta,2)/lambda2) - 
      (p+1)/2*std::log(tau2) - 
      std::log(sigma2+tau2));
    p_tau2 = (1. < std::exp(mh_log_ratio) ? 1. : std::exp(mh_log_ratio));
    update_choice = {tau2, tau2_new};
    update_prob = {1-p_tau2, p_tau2};
    tau2 = RcppArmadillo::sample(update_choice, 1, false, update_choice)(0);
    
    // saving parameters
    save_theta.row(iter) = theta.t();
    save_gam.row(iter) = gam.t();
    save_lambda2.row(iter) = lambda2.t();
  }
  
  return List::create(Named("theta") = save_theta,
                      Named("gam") = save_gam,
                      Named("lambda2") = save_lambda2);
}

double sum(arma::vec &v) {
  return arma::sum(v);
}

// [[Rcpp::export]]
arma::mat h_mat(arma::colvec tt, double rho) {
  int ni = tt.n_elem;
  arma::mat H_mat = arma::zeros(ni, ni);
  for (int i=0; i<ni; i++) {
    for (int j=0; j<ni; j++) {
      H_mat(i,j) = std::pow(rho, std::abs(tt(j)-tt(i)));
    }
  }
  return H_mat;
}

// [[Rcpp::export]]
SEXP m3_trend_sampler(List data, int n_sim, const int MAX_SAMPLE) {
  List data_list(data);
  arma::mat x_mat = as<arma::mat>(data_list["fixed.eff"]);
  arma::mat y_mat = as<arma::mat>(data_list["data"]);
  // arma::colvec lambda_s2 = arma::pow(as<arma::colvec>(data["serial.eff.sd"]), 2);
  const int p = x_mat.n_cols;
  const int n = x_mat.n_rows;
  const int ni = y_mat.n_cols;
  arma::colvec tt = arma::linspace(1,ni,ni);
  
  /* --- Initializations ---- */
  arma::colvec beta = as<arma::colvec>(runif(p,1,100));
  arma::mat b = arma::zeros(n,2);
  arma::colvec lambda_r2 = arma::ones(n);
  double mh_sig_lambda_r2 = 1.6;
  double alpha_r = 1.2;
  double mh_sig_alpha_r = 0.2;
  double mu_alpha_r = 1.;
  double mh_sig_mu_alpha_r = 40.;
  double gamma_r = 1.;
  double M_r = 10.;
  double rho_r = 0.;
  double mh_sig_rho_r = 0.4;
  
  arma::mat w_mat = arma::zeros(n,ni);
  arma::colvec lambda_s2 = arma::ones(n);
  double mh_sig_lambda_s2 = 0.5;
  double alpha_s = 3.;
  double mh_sig_alpha_s = 0.2;
  double mu_alpha_s = 0.25;
  double mh_sig_mu_alpha_s = 40.;
  double gamma_s = 1.;
  double rho_s = 0.;
  double mh_sig_rho_s = 0.2;
  double c = 1; double d = 1;
  double M_s = 10.;
  
  double sigma2 = 1.;
  double mh_sig_sigma2 = 0.5;
  
  arma::mat Sigma = arma::diagmat(sigma2*arma::ones(ni));
  arma::mat Sigma_inv = arma::diagmat(1/sigma2*arma::ones(ni));
  
  /* ----- Storing Parameters ----- */
  arma::mat save_beta = arma::zeros(n_sim, p);
  arma::mat save_b = arma::zeros(n_sim, 2*n);
  arma::mat save_lambda_r2 = arma::zeros(n_sim, n);
  arma::colvec save_alpha_r = arma::zeros(n_sim);
  arma::colvec save_mu_alpha_r = arma::zeros(n_sim);
  arma::colvec save_gamma_r = arma::zeros(n_sim);
  arma::colvec save_rho_r = arma::zeros(n_sim);
  arma::colvec save_M_r = arma::zeros(n_sim);
  
  arma::mat save_w = arma::zeros(n_sim, n*ni);
  arma::mat save_lambda_s2 = arma::zeros(n_sim, n);
  arma::colvec save_alpha_s = arma::zeros(n_sim);
  arma::colvec save_mu_alpha_s = arma::zeros(n_sim);
  arma::colvec save_gamma_s = arma::zeros(n_sim);
  arma::colvec save_rho_s = arma::zeros(n_sim);
  arma::colvec save_M_s = arma::zeros(n_sim);
  
  arma::colvec save_sigma2 = arma::zeros(n_sim);
  
  arma::colvec acc_lambda_r2 = arma::zeros(n);
  double acc_rho_r = 0.;
  double acc_alpha_r = 0.;
  double acc_mu_alpha_r = 0.;
  arma::colvec acc_lambda_s2 = arma::zeros(n);
  double acc_alpha_s = 0.;
  double acc_mu_alpha_s = 0.;
  double acc_rho_s = 0.;
  double acc_sigma2 = 0.;
  
  /* ----------------------------- MCMC Sampling ----------------------------- */
  
  /* ---- Temporary variables ---- */
  arma::mat xi_mat = arma::mat(ni,p);
  arma::mat Z = arma::ones(ni,2); Z.col(1) = tt;
  arma::mat Sigma_beta(p,p);
  arma::mat Sigma_beta_inv(p,p);
  arma::colvec mu_beta(p);
  arma::mat Sigma_r_prior(2,2);
  arma::mat Sigma_r_post(2,2);
  arma::colvec mu_r(2);
  double lambda_r2_new;
  arma::mat Sigma_r(2,2);
  arma::mat Sigma_r_new(2,2);
  double mh_log_lr;
  arma::rowvec zero_vec = arma::zeros(2).t();
  double rho_r_new;
  double alpha_r_new;
  double mu_alpha_r_new;
  arma::mat h_inv(ni,ni);
  arma::mat temp_mult(ni,ni);
  arma::colvec mu_w(ni);
  arma::mat Sigma_w(ni,ni);
  double lambda_s2_new;
  double alpha_s_new;
  double mu_alpha_s_new;
  double rho_s_new;
  arma::rowvec zero_vec_ni = arma::zeros(ni).t();
  arma::mat zero_mat_n_ni = arma::zeros(n,ni);
  arma::mat fixed_mat = arma::zeros(n,ni);
  int flag_sampling = 0;
  std::string err_msg;
  
  for (int iter=0; iter<n_sim; iter++) {
    
    /* ---- updating beta ---- */
    mu_beta = arma::zeros(p);
    Sigma_beta_inv = arma::zeros(p,p);
    for (int i=0; i<n; i++) {
      xi_mat = arma::zeros(ni,p);
      xi_mat.each_row() += x_mat.row(i);
      Sigma_beta_inv += (xi_mat.t() * xi_mat);
      mu_beta +=
        1/sigma2 * xi_mat.t() * (y_mat.row(i).t() - Z*b.row(i).t() - w_mat.row(i).t());
    }
    Sigma_beta = sigma2 * arma::inv(Sigma_beta_inv);
    mu_beta = Sigma_beta * mu_beta;
    // Rcout << "beta: " << iter;
    beta = rmvn_cpp(1, mu_beta, Sigma_beta, 1, false).row(0).t();
    // Rcout << "beta: " << beta;
    
    /* ---- updating b ---- */
    for (int i = 0; i<n; i++) {
      Sigma_r_prior = { {1., rho_r*std::sqrt(lambda_r2(i))},
      {rho_r*std::sqrt(lambda_r2(i)), lambda_r2(i)} };
      Sigma_r_post = arma::inv(arma::inv(Sigma_r_prior) + Z.t()*Sigma_inv*Z);
      mu_r = Sigma_r_post * Z.t() * Sigma_inv *
        (y_mat.row(i).t() - arma::dot(x_mat.row(i), beta)*arma::ones(ni) - 
        w_mat.row(i).t());
      b.row(i) = rmvn_cpp(1, mu_r, Sigma_r_post, 1, false).row(0);
    }
    // Rcout << "b: " << sum(b);
    
    /* ---- updating lambda.r2 ---- */
    for (int i=0; i<n; i++) {
      flag_sampling = 0;
      do {
        lambda_r2_new = R::rlnorm(std::log(lambda_r2[i]), mh_sig_lambda_r2);
        flag_sampling++;
      } while ((lambda_r2_new < 0.01 || lambda_r2_new > 50) && 
        flag_sampling < MAX_SAMPLE);
      if (flag_sampling >= MAX_SAMPLE) {
        err_msg = "lambda.r2[" + std::to_string(i) + "] sampled " + 
          std::to_string(flag_sampling) + " times. Aborted\n";
        stop(err_msg);
      }
      
      Sigma_r = { {1., rho_r*std::sqrt(lambda_r2[i])},
      {rho_r*std::sqrt(lambda_r2[i]), lambda_r2[i]} };
      Sigma_r_new = { {1., rho_r*std::sqrt(lambda_r2_new)},
      {rho_r*std::sqrt(lambda_r2_new), lambda_r2_new} };
      mh_log_lr =
        (R::dgamma(lambda_r2_new, alpha_r, (2*std::pow(gamma_r,2)), true) +
        R::dlnorm(lambda_r2[i], std::log(lambda_r2_new), mh_sig_lambda_r2, true) +
        dmvn_cpp(b.row(i), zero_vec, Sigma_r_new, true)[0]) -
        (R::dgamma(lambda_r2[i], alpha_r, (2*std::pow(gamma_r,2)), true) +
        R::dlnorm(lambda_r2_new, std::log(lambda_r2[i]), mh_sig_lambda_r2, true) +
        dmvn_cpp(b.row(i), zero_vec, Sigma_r, true)[0]);
      if (R::runif(0,1) < std::min(1.,std::exp(mh_log_lr))) {
        acc_lambda_r2[i]++;
        lambda_r2[i] = lambda_r2_new;
      }
    }
    // lambda_r2 = as<arma::colvec>(data_list["rand.eff.sd"]);
    // Rcout << "lambda.r2: " << sum(lambda_r2);
    
    /* ---- Updating rho_r ---- */
    rho_r_new = R::runif(std::max(rho_r-mh_sig_rho_r, -1.), 
                         std::min(rho_r+mh_sig_rho_r, 1.));
    mh_log_lr = 0.;
    // R::dbeta((rho_r_new+1)/2, 1,1, true)-
    // R::dbeta((rho_r+1)/2, 1,1, true);
    for (int i=0; i<n; i++) {
      Sigma_r = { {1., rho_r*std::sqrt(lambda_r2[i])},
      {rho_r*std::sqrt(lambda_r2[i]), lambda_r2[i]} };
      Sigma_r_new = { {1., rho_r_new*std::sqrt(lambda_r2[i])},
      {rho_r_new*std::sqrt(lambda_r2[i]), lambda_r2[i]} };
      mh_log_lr += (dmvn_cpp(b.row(i), zero_vec, Sigma_r_new, true)(0) -
        dmvn_cpp(b.row(i), zero_vec, Sigma_r, true)(0));
    }
    if (R::runif(0,1) < std::min(1., std::exp(mh_log_lr))) {
      acc_rho_r++;
      rho_r= rho_r_new;
    }
    // Rcout << "rho.r: " << rho_r;
    
    /* ---- Updating alpha.r ---- */
    alpha_r_new = R::rlnorm(std::log(alpha_r), mh_sig_alpha_r);
    mh_log_lr =
      (R::dexp(alpha_r_new, mu_alpha_r, true) +
      sum(dgamma(NumericVector(lambda_r2.begin(), lambda_r2.end()), 
                 alpha_r_new, (2.*std::pow(gamma_r,2)), true)) +
                   R::dlnorm(alpha_r, std::log(alpha_r_new), mh_sig_alpha_r, true) +
                   R::dgamma(std::pow(gamma_r,-2), 2., 1./(M_r/(2.*alpha_r_new)), true)) -
                   (R::dexp(alpha_r, mu_alpha_r, true) +
                   sum(dgamma(NumericVector(lambda_r2.begin(), lambda_r2.end()),
                              alpha_r, (2.*std::pow(gamma_r,2)), true)) +
                                R::dlnorm(alpha_r_new, std::log(alpha_r), mh_sig_alpha_r, true) +
                                R::dgamma(std::pow(gamma_r,-2), 2., 1./(M_r/(2.*alpha_r)), true));
    if (R::runif(0,1) < std::min(1., std::exp(mh_log_lr))) {
      acc_alpha_r++;
      alpha_r = alpha_r_new;
    }
    // Rcout << "alpha.r: " << alpha_r;
    
    /* ---- Updating mu_alpha_r ---- */
    mu_alpha_r_new = R::runif(std::max(0., mu_alpha_r-mh_sig_mu_alpha_r),
                              std::min(100., mu_alpha_r+mh_sig_mu_alpha_r));
    mh_log_lr =
      R::dexp(alpha_r, mu_alpha_r_new, true) -
      R::dexp(alpha_r, mu_alpha_r, true);
    if (R::runif(0,1) < std::min(1., std::exp(mh_log_lr))) {
      acc_mu_alpha_r++;
      mu_alpha_r = mu_alpha_r_new;
    }
    
    /* ---- Updating gamma_r^-2 ---- */
    gamma_r = 1/std::sqrt(R::rgamma(n*alpha_r+2.,
                                    1./(M_r/(2.*alpha_r) + 1/2.*arma::sum(lambda_r2))));
    // Rcout << "gamma.r: " << gamma_r;
    
    /* ---- Updating M_r ---- */
    M_r = R::rgamma(3, 2.*alpha_r*std::pow(gamma_r,2));
    // Rcout << "M.r: " << M_r;
    
    /* ---- Updating w ---- */
    h_inv = arma::inv(h_mat(tt,rho_s));
    for (int i=0; i<n; i++) {
      temp_mult = arma::inv(arma::diagmat(arma::ones(ni)) + 
        1./lambda_s2(i) * (Sigma * h_inv));
      mu_w = temp_mult * (y_mat.row(i).t() - 
        arma::dot(x_mat.row(i), beta)*arma::ones(ni) -
        Z*b.row(i).t());
      Sigma_w = arma::inv(Sigma_inv + 1./lambda_s2(i) * h_inv);
      w_mat.row(i) = rmvn_cpp(1, mu_w, Sigma_w, 1, false).row(0);
    }
    // Rcout << "w: " << arma::accu(w_mat);
    
    /* ---- Updating lambda_s2 ---- */
    h_inv = arma::inv(h_mat(tt,rho_s));
    for (int i=0; i<n; i++) {
      flag_sampling = 0;
      do {
        lambda_s2(i) = rgig_cpp(1,
                  alpha_s-ni/2,
                  (w_mat.row(i)*h_inv*w_mat.row(i).t()).eval()(0),
                  std::pow(gamma_s,-2))(0);
      } while ((lambda_s2(i) > 50 || lambda_s2(i) < 0.01) &&
        flag_sampling < MAX_SAMPLE);
      if (flag_sampling >= MAX_SAMPLE) {
        err_msg = "lambda_s2[" + std::to_string(i) + "] sampled " +
          std::to_string(flag_sampling) + " times. Aborted.\n";
        stop(err_msg);
      }
    }
    // flag_sampling = 0;
    // for (int i=0; i<n; i++) {
    //   do {
    //     lambda_s2_new = R::rlnorm(std::log(lambda_s2(i)), mh_sig_lambda_s2);
    //     flag_sampling++;
    //   } while ((lambda_s2_new < 0.01 || lambda_s2_new > 50) && 
    //     flag_sampling < MAX_SAMPLE);
    //   if (flag_sampling >= MAX_SAMPLE) {
    //     err_msg = "lambda.s2[" + std::to_string(i) + "] sampled " + 
    //       std::to_string(flag_sampling) + " times. Aborted\n";
    //     stop(err_msg);
    //   }
    //   mh_log_lr = 
    //     (R::dlnorm(lambda_s2(i), std::log(lambda_s2_new), mh_sig_lambda_s2, true) +
    //       dgengamma_cpp(lambda_s2_new, alpha_s, 2.*std::pow(gamma_s,2), 1./ni, true) +
    //       dmvn_cpp(w_mat.row(i), zero_vec_ni, lambda_s2_new*h_mat(tt,rho_s), true)(0)) -
    //     (R::dlnorm(lambda_s2_new, std::log(lambda_s2(i)), mh_sig_lambda_s2, true) +
    //       dgengamma_cpp(lambda_s2(i), alpha_s, 2.*std::pow(gamma_s,2), 1./ni, true) +
    //       dmvn_cpp(w_mat.row(i), zero_vec_ni, lambda_s2(i)*h_mat(tt,rho_s), true)(0));
    //   if (R::runif(0,1) < std::min(1., std::exp(mh_log_lr))) {
    //     acc_lambda_s2(i)++;
    //     lambda_s2(i) = lambda_s2_new;
    //   }
    // }
    // lambda_s2 = as<arma::colvec>(data_list["serial.eff.sd"]);
    // Rcout << "lambda.s2: " << sum(lambda_s2);
    
    /* ---- Updating alpha_s ---- */
    alpha_s_new = R::rlnorm(std::log(alpha_s), mh_sig_alpha_s);
    mh_log_lr =
      (R::dexp(alpha_s_new, mu_alpha_s, true) +
      sum(dgamma(NumericVector(lambda_s2.begin(), lambda_s2.end()),
                 alpha_s_new, (2.*std::pow(gamma_s,2)), true)) +
                   R::dlnorm(alpha_s, std::log(alpha_s_new), mh_sig_alpha_s, true) +
                   R::dgamma(std::pow(gamma_s,-2), 2., 1./(M_s/(2.*alpha_s_new)), true)) -
                   (R::dexp(alpha_s, mu_alpha_s, true) +
                   sum(dgamma(NumericVector(lambda_s2.begin(), lambda_s2.end()),
                              alpha_s, (2.*std::pow(gamma_s,2)), true)) +
                                R::dlnorm(alpha_s_new, std::log(alpha_s), mh_sig_alpha_s, true) +
                                R::dgamma(std::pow(gamma_s,-2), 2., 1./(M_s/(2.*alpha_s)), true));
    if (R::runif(0,1) < std::min(1., std::exp(mh_log_lr))) {
      acc_alpha_s++;
      alpha_s = alpha_s_new;
    }
    // alpha_s_new = R::rlnorm(std::log(alpha_s), mh_sig_alpha_s);
    // mh_log_lr =
    //   (R::dlnorm(alpha_s, std::log(alpha_s_new), mh_sig_alpha_s, true)+
    //     R::dexp(alpha_s_new, mu_alpha_s, true) +
    //     sum(dgengamma_vec_cpp(lambda_s2, alpha_s_new, 
    //                           2*std::pow(gamma_s,2), 1./ni, true)) +
    //     R::dgamma(std::pow(gamma_s,-2), 2, 2.*alpha_s_new/M_s, true)) -
    //   (R::dlnorm(alpha_s_new, std::log(alpha_s), mh_sig_alpha_s, true)+
    //     R::dexp(alpha_s, mu_alpha_s, true) +
    //     sum(dgengamma_vec_cpp(lambda_s2, alpha_s, 
    //                           2*std::pow(gamma_s,2), 1./ni, true)) +
    //     R::dgamma(std::pow(gamma_s,-2), alpha_s, 2.*alpha_s/M_s, true));
    // if (R::runif(0,1) < std::min(1., std::exp(mh_log_lr))) {
    //   acc_alpha_s++;
    //   alpha_s = alpha_s_new;
    // }
    // Rcout << "alpha.s: " << alpha_s;
    
    /* ---- Updating mu_alpha_s ---- */
    mu_alpha_s_new = R::runif(std::max(0., mu_alpha_s-mh_sig_mu_alpha_s),
                              std::min(100., mu_alpha_s+mh_sig_mu_alpha_s));
    mh_log_lr =
      R::dexp(alpha_s, mu_alpha_s_new, true) -
      R::dexp(alpha_s, mu_alpha_s, true);
    if (R::runif(0,1) < std::min(1., std::exp(mh_log_lr))) {
      acc_mu_alpha_s++;
      mu_alpha_s = mu_alpha_s_new;
    }
    // Rcout << "mu.alpha.s: " << mu_alpha_s;
    
    /* ---- Updating gamma_s ---- */
    // gamma_s = std::pow(R::rgamma(n*alpha_s + 2.,
    //                              1./(M_s/(2.*alpha_s) + 
    //                                0.5*arma::accu(arma::pow(lambda_s2,ni)))), 
    //                    -0.5);
    gamma_s = std::pow(R::rgamma(n*alpha_s + 2.,
                                 1./(M_s/(2.*alpha_s) + 
                                   0.5*arma::sum(lambda_s2))), 
                                   -0.5);
    // Rcout << "gamma.s: " << gamma_s;
    
    /* ---- Updating rho_s ---- */
    rho_s_new = R::runif(std::max(rho_s-mh_sig_rho_s, -1.), 
                         std::min(rho_s+mh_sig_rho_s, 1.));
    mh_log_lr = 0.;
    for (int i=0; i<n; i++) {
      mh_log_lr +=
        dmvn_cpp(w_mat.row(i), zero_vec_ni, lambda_s2(i)*h_mat(tt,rho_s_new), true)[0] -
        dmvn_cpp(w_mat.row(i), zero_vec_ni, lambda_s2(i)*h_mat(tt,rho_s), true)[0];
    }
    if (R::runif(0,1) < std::min(1., std::exp(mh_log_lr))) {
      acc_rho_s++;
      rho_s = rho_s_new;
    }
    // Rcout << "rho.s: " << rho_s;
    
    /* ---- updating M_s ---- */
    flag_sampling = 0;
    do {
      M_s = R::rgamma(3, 2.*alpha_s*std::pow(gamma_s,2));
      flag_sampling++;
    } while (M_s > 50 && flag_sampling < MAX_SAMPLE);
    if (flag_sampling >= MAX_SAMPLE) {
      err_msg = "M.s sampled " + std::to_string(flag_sampling) + "times. Aborted\n";
      stop(err_msg);
    }
    // Rcout << "M.s: " << M_s;
    
    /* ---- updating sigma2 ---- */
    fixed_mat = zero_mat_n_ni.each_col() + x_mat*beta;
    // Rcout << "Scale:" << 1/2.*arma::accu(arma::pow(y_mat-fixed_mat-b*Z.t()-w_mat,2)) << std::endl;
    sigma2 = 1./R::rgamma(n*ni/2.-1.,
                          1./(1/2.*arma::accu(arma::pow(y_mat-fixed_mat-b*Z.t()-
                            w_mat, 2))));
    // Rcout << "sigma2: " << sigma2;
    // sigma2 = 2.5;
    Sigma = arma::diagmat(sigma2*arma::ones(ni));
    Sigma_inv = arma::diagmat(1./sigma2*arma::ones(ni));
    
    /* ---- Saving parameters ---- */
    save_beta.row(iter) = beta.t();
    
    save_b.row(iter) = arma::vectorise(b).t();
    save_lambda_r2.row(iter) = lambda_r2.t();
    save_alpha_r(iter) = alpha_r;
    save_mu_alpha_r(iter) = mu_alpha_r;
    save_gamma_r(iter) = gamma_r;
    save_rho_r(iter)= rho_r;
    save_M_r(iter) = M_r;
    
    save_w.row(iter) = arma::vectorise(w_mat.t()).t();
    save_lambda_s2.row(iter) = lambda_s2.t();
    save_alpha_s(iter) = alpha_s;
    save_mu_alpha_s(iter) = mu_alpha_s;
    save_gamma_s(iter) = gamma_s;
    save_rho_s(iter) = rho_s;
    save_M_s(iter) = M_s;
    
    save_sigma2(iter) = sigma2;
  }
  
  return (
      List::create(
        Named("acc") = List::create(Named("lambda.r2") = acc_lambda_r2.t()/n_sim*100,
              Named("rho.r") = acc_rho_r/n_sim*100,
              Named("alpha.r") = acc_alpha_r/n_sim*100,
              Named("mu.alpha.r") = acc_mu_alpha_r/n_sim*100,
              Named("lambda.s2") = acc_lambda_s2.t()/n_sim*100,
              Named("alpha.s") = acc_alpha_s/n_sim*100,
              Named("mu.alpha.s") = acc_mu_alpha_s/n_sim*100,
              Named("rho.s") = acc_rho_s/n_sim*100),
              Named("mcmc.df") = List::create(Named("beta") = save_beta,
                    Named("b") = save_b,
                    Named("lambda.r2") = save_lambda_r2,
                    Named("alpha.r") = save_alpha_r,
                    Named("mu.alpha.r") = save_mu_alpha_r,
                    Named("gamma.r") = save_gamma_r,
                    Named("rho.r") = save_rho_r,
                    Named("M.r") = save_M_r,
                    Named("w") = save_w,
                    Named("lambda.s2") = save_lambda_s2,
                    Named("alpha.s") = save_alpha_s,
                    Named("mu.alpha.s") = save_mu_alpha_s,
                    Named("gamma.s") = save_gamma_s,
                    Named("rho.s") = save_rho_s,
                    Named("M.s") = save_M_s,
                    Named("sigma2") = save_sigma2)));
}

// [[Rcpp::export]]
double f_rho_r(double rho_r, arma::mat &b, arma::colvec &lambda_r2, double tau_r2, 
               bool logd) {
  arma::rowvec zero_vec = arma::zeros(2).t();
  int n = b.n_rows;
  double temp = 0;
  arma::mat Sigma_r;
  for (int i=0; i<n; i++) {
    Sigma_r = 
      { {1., rho_r*std::sqrt(lambda_r2(i)*tau_r2)},
      {rho_r*std::sqrt(lambda_r2(i)*tau_r2), lambda_r2(i)*tau_r2} };
    temp += dmvn_cpp(b.row(i), zero_vec, Sigma_r, true)(0);
  }
  
  return ((logd==TRUE) ? temp : std::exp(temp));
}

// [[Rcpp::export]]
double f_alpha_r(double alpha_r, arma::vec &lambda_r2, bool logd) {
  double den = 
    R::dgamma(alpha_r, 0.01, 100., true) +
    sum(dgamma(NumericVector(lambda_r2.begin(), lambda_r2.end()), 
               alpha_r, 1./alpha_r, true));
  return ((logd == true) ? den : std::exp(den));
}

// [[Rcpp::export]]
double f_tau_s2(double tau_s2, 
                arma::mat &w_mat, arma::colvec &lambda_s2, double rho_s, double sigma2, 
                bool logd) {
  int ni = w_mat.n_cols;
  int n = w_mat.n_rows;
  arma::colvec tt = arma::linspace(1,ni,ni);
  arma::rowvec zero_vec_ni = arma::zeros(ni).t();
  double temp = R::dcauchy(std::sqrt(tau_s2), 0., std::sqrt(sigma2), true);
  for (int i=0; i<n; i++) {
    temp += dmvn_cpp(w_mat.row(i), zero_vec_ni, 
                     lambda_s2(i)*tau_s2*h_mat(tt, rho_s), true)(0);
  }
  return ((logd==true) ? temp : std::exp(temp));
}


// [[Rcpp::export]]
SEXP m3_trend_gl_sampler(List data, int n_sim, const int MAX_SAMPLE) {
  List data_list(data);
  arma::mat x_mat = as<arma::mat>(data_list["fixed.eff"]);
  arma::mat y_mat = as<arma::mat>(data_list["data"]);
  arma::mat b_true_mat = as<arma::mat>(data_list("rand.eff"));
  arma::mat w_true_mat = as<arma::mat>(data_list("serial.eff"));
  // arma::colvec lambda_s2 = arma::pow(as<arma::colvec>(data["serial.eff.sd"]), 2);
  const int p = x_mat.n_cols;
  const int n = x_mat.n_rows;
  const int ni = y_mat.n_cols;
  arma::colvec tt = arma::linspace(1,ni,ni);
  
  /* --- Initializations ---- */
  arma::colvec beta = as<arma::colvec>(runif(p,1,100));
  arma::mat b = arma::zeros(n,2);
  arma::colvec lambda_r2 = arma::ones(n);
  double mh_sig_lambda_r2 = 2.;
  double alpha_r = 1.;
  double mh_sig_alpha_r = 0.75;
  double tau_r2 = 0.5;
  double mh_sig_tau_r2 = 0.3;
  double rho_r = 0.;
  double mh_sig_rho_r = 1;
  
  arma::mat w_mat = arma::zeros(n,ni);
  arma::colvec lambda_s2 = arma::ones(n);
  double mh_sig_lambda_s2 = 2.;
  double alpha_s = 1.;
  double mh_sig_alpha_s = 0.75;
  double tau_s2 = 0.5;
  double mh_sig_tau_s2 = 0.3;
  double rho_s = 0.;
  double mh_sig_rho_s = 0.2;
  
  double sigma2 = 1.;
  double mh_sig_sigma2 = 0.25;
  
  double log_slice_y,temp_y, u,v, L,L1,R,R1;
  int J,K;
  double unit_size = 0.05;
  double len_slice = 10;
  
  arma::mat Sigma = arma::diagmat(sigma2*arma::ones(ni));
  arma::mat Sigma_inv = arma::diagmat(1/sigma2*arma::ones(ni));
  
  /* ----- Storing Parameters ----- */
  arma::mat save_beta = arma::zeros(n_sim, p);
  arma::mat save_b = arma::zeros(n_sim, 2*n);
  arma::mat save_lambda_r2 = arma::zeros(n_sim, n);
  arma::colvec save_alpha_r = arma::zeros(n_sim);
  arma::colvec save_tau_r2 = arma::zeros(n_sim);
  arma::colvec save_rho_r = arma::zeros(n_sim);
  
  arma::mat save_w = arma::zeros(n_sim, n*ni);
  arma::mat save_lambda_s2 = arma::zeros(n_sim, n);
  arma::colvec save_alpha_s = arma::zeros(n_sim);
  arma::colvec save_tau_s2 = arma::zeros(n_sim);
  arma::colvec save_rho_s = arma::zeros(n_sim);
  
  arma::colvec save_sigma2 = arma::zeros(n_sim);
  
  arma::colvec acc_lambda_r2 = arma::zeros(n);
  double acc_rho_r = 0.;
  double acc_alpha_r = 0.;
  double acc_tau_r2 = 0.;
  arma::colvec acc_lambda_s2 = arma::zeros(n);
  double acc_alpha_s = 0.;
  double acc_rho_s = 0.;
  double acc_tau_s2 = 0.;
  double acc_sigma2 = 0.;
  
  /* ----------------------------- MCMC Sampling ----------------------------- */
  
  /* ---- Temporary variables ---- */
  arma::mat xi_mat = arma::mat(ni,p);
  arma::mat Z = arma::ones(ni,2); Z.col(1) = tt;
  arma::mat Sigma_beta(p,p);
  arma::mat Sigma_beta_inv(p,p);
  arma::colvec mu_beta(p);
  arma::mat Sigma_r_prior(2,2);
  arma::mat Sigma_r_post(2,2);
  arma::colvec mu_r(2);
  double lambda_r2_new;
  arma::mat Sigma_r(2,2);
  arma::mat Sigma_r_new(2,2);
  double mh_log_lr;
  arma::rowvec zero_vec = arma::zeros(2).t();
  double rho_r_new;
  double alpha_r_new;
  double tau_r2_new;
  arma::mat h_inv(ni,ni);
  arma::mat temp_mult(ni,ni);
  arma::colvec mu_w(ni);
  arma::mat Sigma_w(ni,ni);
  double lambda_s2_new;
  double alpha_s_new;
  double tau_s2_new;
  double rho_s_new;
  double sigma2_new;
  arma::rowvec zero_vec_ni = arma::zeros(ni).t();
  arma::mat zero_mat_n_ni = arma::zeros(n,ni);
  arma::mat fixed_mat = arma::zeros(n,ni);
  int flag_sampling = 0;
  std::string err_msg;
  
  for (int iter=0; iter<n_sim; iter++) {
    
    /* ---- updating beta ---- */
    mu_beta = arma::zeros(p);
    Sigma_beta_inv = arma::zeros(p,p);
    for (int i=0; i<n; i++) {
      xi_mat = arma::zeros(ni,p);
      xi_mat.each_row() += x_mat.row(i);
      Sigma_beta_inv += (xi_mat.t() * xi_mat);
      mu_beta +=
        1./sigma2 * xi_mat.t() * (y_mat.row(i).t() - Z*b.row(i).t() - w_mat.row(i).t());
    }
    Sigma_beta = sigma2 * arma::inv(Sigma_beta_inv);
    mu_beta = Sigma_beta * mu_beta;
    // Rcout << "beta: " << iter;
    beta = rmvn_cpp(1, mu_beta, Sigma_beta, 1, false).row(0).t();
    // Rcout << "beta: " << beta;
    
    /* ---- updating b ---- */
    for (int i = 0; i<n; i++) {
      Sigma_r_prior = { {1., rho_r*std::sqrt(lambda_r2(i)*tau_r2*sigma2)},
      {rho_r*std::sqrt(lambda_r2(i)*tau_r2*sigma2), lambda_r2(i)*tau_r2*sigma2} };
      Sigma_r_post = arma::inv(arma::inv(Sigma_r_prior) + Z.t()*Sigma_inv*Z);
      mu_r = Sigma_r_post * Z.t() * Sigma_inv *
        (y_mat.row(i).t() - arma::dot(x_mat.row(i), beta)*arma::ones(ni) - 
        w_mat.row(i).t());
      b.row(i) = rmvn_cpp(1, mu_r, Sigma_r_post, 1, false).row(0);
    }
    // b = b_true_mat;
    // Rcout << "b: " << sum(b);
    
    /* ---- updating lambda.r2 ---- */
    for (int i=0; i<n; i++) {
      flag_sampling = 0;
      do {
        lambda_r2_new = R::rlnorm(std::log(lambda_r2[i]), mh_sig_lambda_r2);
        flag_sampling++;
      } while ((lambda_r2_new < 0.01 || lambda_r2_new > 50) && 
        flag_sampling < MAX_SAMPLE);
      if (flag_sampling >= MAX_SAMPLE) {
        err_msg = "lambda.r2[" + std::to_string(i) + "] sampled " + 
          std::to_string(flag_sampling) + " times. Aborted\n";
        stop(err_msg);
      }
      
      Sigma_r = { {1., rho_r*std::sqrt(lambda_r2(i)*tau_r2*sigma2)},
      {rho_r*std::sqrt(lambda_r2(i)*tau_r2*sigma2), lambda_r2(i)*tau_r2*sigma2} };
      Sigma_r_new = { {1., rho_r*std::sqrt(lambda_r2_new*tau_r2*sigma2)},
      {rho_r*std::sqrt(lambda_r2_new*tau_r2*sigma2), lambda_r2_new*tau_r2*sigma2} };
      mh_log_lr =
        (R::dgamma(lambda_r2_new, alpha_r, 1./alpha_r, true) +
        R::dlnorm(lambda_r2[i], std::log(lambda_r2_new), mh_sig_lambda_r2, true) +
        dmvn_cpp(y_mat.row(i) - 
        arma::dot(x_mat.row(i), beta)*arma::ones(ni).t(), 
        zero_vec_ni, 
        Z*Sigma_r_new*Z.t() + 
          lambda_s2(i)*tau_s2*sigma2*h_mat(tt, rho_s) +
          arma::diagmat(sigma2*arma::ones(ni)), true)[0]) -
          (R::dgamma(lambda_r2[i], alpha_r, 1./alpha_r, true) +
          R::dlnorm(lambda_r2_new, std::log(lambda_r2[i]), mh_sig_lambda_r2, true) +
          dmvn_cpp(y_mat.row(i) - 
          arma::dot(x_mat.row(i), beta)*arma::ones(ni).t(), 
          zero_vec_ni, 
          Z*Sigma_r*Z.t() + 
            lambda_s2(i)*tau_s2*sigma2*h_mat(tt, rho_s) +
            arma::diagmat(sigma2*arma::ones(ni)), true)[0]);
      if (R::runif(0,1) < std::min(1.,std::exp(mh_log_lr))) {
        acc_lambda_r2(i)++;
        lambda_r2(i) = lambda_r2_new;
      }
    }
    // lambda_r2 = as<arma::colvec>(data_list["rand.eff.sd"]);
    // Rcout << "lambda.r2: " << sum(lambda_r2);
    
    /* ---- Updating rho_r ---- */
    rho_r_new = R::runif(std::max(rho_r-mh_sig_rho_r, -1.),
                         std::min(rho_r+mh_sig_rho_r, 1.));
    mh_log_lr = 0.;
    // R::dbeta((rho_r_new+1)/2, 1,1, true)-
    // R::dbeta((rho_r+1)/2, 1,1, true);
    for (int i=0; i<n; i++) {
      Sigma_r = { {1., rho_r*std::sqrt(lambda_r2[i]*tau_r2*sigma2)},
      {rho_r*std::sqrt(lambda_r2[i]*tau_r2*sigma2), lambda_r2[i]*tau_r2*sigma2} };
      Sigma_r_new = { {1., rho_r_new*std::sqrt(lambda_r2[i]*tau_r2*sigma2)},
      {rho_r_new*std::sqrt(lambda_r2[i]*tau_r2*sigma2), lambda_r2[i]*tau_r2*sigma2} };
      mh_log_lr +=
        (dmvn_cpp(y_mat.row(i) - 
        arma::dot(x_mat.row(i), beta)*arma::ones(ni).t(), 
        zero_vec_ni, 
        Z*Sigma_r_new*Z.t() + 
          lambda_s2(i)*tau_s2*sigma2*h_mat(tt, rho_s) +
          arma::diagmat(sigma2*arma::ones(ni)), true)(0) -
          dmvn_cpp(y_mat.row(i) - 
          arma::dot(x_mat.row(i), beta)*arma::ones(ni).t(), 
          zero_vec_ni, 
          Z*Sigma_r*Z.t() + 
            lambda_s2(i)*tau_s2*sigma2*h_mat(tt, rho_s) +
            arma::diagmat(sigma2*arma::ones(ni)), true)(0));
    }
    if (R::runif(0,1) < std::min(1., std::exp(mh_log_lr))) {
      acc_rho_r++;
      rho_r = rho_r_new;
    }
    // Using slice sampler
    // finding y
    // unit_size = 0.1; len_slice = 10;
    // temp_y = f_rho_r(rho_r, b, lambda_r2, tau_r2, true);
    // log_slice_y = temp_y-R::rexp(1.);
    // // stepping out
    // u = R::runif(0,1);
    // L = std::max(-0.99,rho_r - unit_size*u);
    // R = std::min(0.99, L + unit_size);
    // v = R::runif(0,1);
    // J = std::floor(len_slice*v);
    // K = (len_slice - 1) - J;
    // // Rcout << "obtained y\n";
    // 
    // while (J>0 && log_slice_y < f_rho_r(L, b, lambda_r2, tau_r2, true)) 
    // { L = std::max(-0.99, L - unit_size); J--; }
    // while (K>0 && log_slice_y < f_rho_r(R, b, lambda_r2, tau_r2, true)) 
    // { R = std::min(0.99, R + unit_size); K--; }
    // // Rcout << "Stepping out ended, L:" << L << ", R:" << R << "\n";
    // 
    // //shrinkage
    // L1 = L; R1 = R;
    // while (true) {
    //   u = R::runif(0,1);
    //   rho_r_new = L1 + u*(R1-L1);
    //   if (rho_r_new <= 1 && rho_r_new >= -1 && 
    //       log_slice_y < f_rho_r(rho_r_new, b, lambda_r2, tau_r2, true)) 
    //   { rho_r = rho_r_new; break; }
    //   if (rho_r_new < rho_r) { L1 = rho_r_new; } 
    //   else { R1 = rho_r_new; }
    // }
    // Rcout << "Shrinkage ended, rho = " << rho_r << "\n";
    
    // rho_r = -0.25;
    // Rcout << "rho.r: " << rho_r;
    
    /* ---- Updating alpha.r ---- */
    alpha_r_new = R::rlnorm(std::log(alpha_r), mh_sig_alpha_r);
    mh_log_lr =
      // (R::dexp(alpha_r_new, 1., true) +
      (R::dgamma(alpha_r_new, 0.01, 100., true) +
      sum(dgamma(NumericVector(lambda_r2.begin(), lambda_r2.end()),
                 alpha_r_new, 1./alpha_r_new, true)) +
                   R::dlnorm(alpha_r, std::log(alpha_r_new), mh_sig_alpha_r, true)) -
                   // (R::dexp(alpha_r, 1., true) +
                   (R::dgamma(alpha_r, 0.01, 100., true) +
                   sum(dgamma(NumericVector(lambda_r2.begin(), lambda_r2.end()),
                              alpha_r, 1./alpha_r, true)) +
                                R::dlnorm(alpha_r_new, std::log(alpha_r), mh_sig_alpha_r, true));
    if (R::runif(0,1) < std::min(1., std::exp(mh_log_lr))) {
      acc_alpha_r++;
      alpha_r = alpha_r_new;
    }
    // unit_size = 10; len_slice = 20;
    // temp_y = f_alpha_r(alpha_r, lambda_r2, true);
    // log_slice_y = temp_y-R::rexp(1.);
    // // stepping out
    // u = R::runif(0,1);
    // L = std::max(0.001,alpha_r - unit_size*u);
    // R = L + unit_size;
    // v = R::runif(0,1);
    // J = std::floor(len_slice*v);
    // K = (len_slice - 1) - J;
    // // Rcout << "obtained y\n";
    // 
    // while (J>0 && log_slice_y < f_alpha_r(L, lambda_r2, true)) 
    // { L = std::max(0.001, L - unit_size); J--; }
    // while (K>0 && log_slice_y < f_alpha_r(R, lambda_r2, true)) 
    // { R = R + unit_size; K--; }
    // // Rcout << "Stepping out ended, L:" << L << ", R:" << R << "\n";
    // 
    // //shrinkage
    // L1 = L; R1 = R;
    // while (true) {
    //   u = R::runif(0,1);
    //   alpha_r_new = L1 + u*(R1-L1);
    //   if (alpha_r_new > 0 && 
    //       log_slice_y < f_alpha_r(alpha_r_new, lambda_r2, true)) 
    //   { alpha_r = alpha_r_new; break; }
    //   if (alpha_r_new < alpha_r) { L1 = alpha_r_new; } 
    //   else { R1 = alpha_r_new; }
    // }
    // Rcout << "Shrinkage ended, rho = " << rho_r << "\n";
    
    // Rcout << "alpha.r: " << alpha_r;
    
    /* ---- Updating tau_r2 ---- */
    flag_sampling = 0;
    do {
      tau_r2_new = R::rlnorm(std::log(tau_r2), mh_sig_tau_r2);
      flag_sampling++;
    } while ((tau_r2_new < 0.01 || tau_r2_new > 50) && 
      flag_sampling < MAX_SAMPLE);
    if (flag_sampling >= MAX_SAMPLE) {
      err_msg = "tau.r2 sampled " + 
        std::to_string(flag_sampling) + " times. Aborted\n";
      stop(err_msg);
    }
    mh_log_lr = 
      (R::dlnorm(tau_r2, std::log(tau_r2_new), mh_sig_tau_r2, true) +
      R::dcauchy(std::sqrt(tau_r2_new), 0., 1., true) -
      std::log(tau_r2_new)/2.) - // +log(2) will be cancelled
      (R::dlnorm(tau_r2_new, std::log(tau_r2), mh_sig_tau_r2, true) +
      R::dcauchy(std::sqrt(tau_r2), 0., 1., true) -
      std::log(tau_r2)/2.);
    for (int i=0; i<n; i++) {
      Sigma_r = { {1., rho_r*std::sqrt(lambda_r2[i]*tau_r2*sigma2)},
      {rho_r*std::sqrt(lambda_r2[i]*tau_r2*sigma2), lambda_r2[i]*tau_r2*sigma2} };
      Sigma_r_new = { {1., rho_r*std::sqrt(lambda_r2[i]*tau_r2_new*sigma2)},
      {rho_r*std::sqrt(lambda_r2[i]*tau_r2_new*sigma2), lambda_r2[i]*tau_r2_new*sigma2} };
      mh_log_lr +=
        (dmvn_cpp(b.row(i), zero_vec, Sigma_r_new, true)[0]) -
        (dmvn_cpp(b.row(i), zero_vec, Sigma_r, true)[0]);
    }
    if (R::runif(0,1) < std::min(1., std::exp(mh_log_lr))) {
      acc_tau_r2++;
      tau_r2 = tau_r2_new;
    }
    
    /* ---- Updating w ---- */
    h_inv = arma::inv(h_mat(tt,rho_s));
    for (int i=0; i<n; i++) {
      temp_mult = arma::inv(arma::diagmat(arma::ones(ni)) + 
        1./(lambda_s2(i)*tau_s2*sigma2) * (Sigma * h_inv));
      mu_w = temp_mult * (y_mat.row(i).t() - 
        arma::dot(x_mat.row(i), beta)*arma::ones(ni) - Z*b.row(i).t());
      Sigma_w = arma::inv(Sigma_inv + 1./(lambda_s2(i)*tau_s2*sigma2) * h_inv);
      w_mat.row(i) = rmvn_cpp(1, mu_w, Sigma_w, 1, false).row(0);
    }
    // w_mat = w_true_mat;
    // Rcout << "w: " << arma::accu(w_mat);
    
    /* ---- Updating lambda_s2 ---- */
    // h_inv = arma::inv(h_mat(tt,rho_s));
    // for (int i=0; i<n; i++) {
    //   flag_sampling = 0;
    //   do {
    //     lambda_s2(i) = rgig_cpp(1,
    //               alpha_s-ni/2,
    //               1./tau_s2*(w_mat.row(i)*h_inv*w_mat.row(i).t()).eval()(0),
    //               2.*alpha_s)(0);
    //   } while ((lambda_s2(i) > 50 || lambda_s2(i) < 0.01) &&
    //     flag_sampling < MAX_SAMPLE);
    //   if (flag_sampling >= MAX_SAMPLE) {
    //     err_msg = "lambda_s2[" + std::to_string(i) + "] sampled " +
    //       std::to_string(flag_sampling) + " times. Aborted.\n";
    //     stop(err_msg);
    //   }
    // }
    for (int i=0; i<n; i++) {
      flag_sampling = 0;
      do {
        lambda_s2_new = R::rlnorm(std::log(lambda_s2(i)), mh_sig_lambda_s2);
        flag_sampling++;
      } while ((lambda_s2_new < 0.01 || lambda_s2_new > 50) &&
        flag_sampling < MAX_SAMPLE);
      if (flag_sampling >= MAX_SAMPLE) {
        err_msg = "lambda.s2[" + std::to_string(i) + "] sampled " +
          std::to_string(flag_sampling) + " times. Aborted\n";
        stop(err_msg);
      }
      Sigma_r = { {1., rho_r*std::sqrt(lambda_r2(i)*tau_r2*sigma2)},
      {rho_r*std::sqrt(lambda_r2(i)*tau_r2*sigma2), lambda_r2(i)*tau_r2*sigma2} };
      
      mh_log_lr =
        (R::dgamma(lambda_s2_new, alpha_s, 1./alpha_s, true) +
        R::dlnorm(lambda_s2(i), std::log(lambda_s2_new), mh_sig_lambda_s2, true) +
        dmvn_cpp(y_mat.row(i),
                 arma::dot(x_mat.row(i), beta)*arma::ones(ni).t(), 
                 Z*Sigma_r*Z.t() +
                   lambda_s2_new*tau_s2*sigma2*h_mat(tt, rho_s) +
                   arma::diagmat(sigma2*arma::ones(ni)), 
                   true)[0]) -
                     (R::dgamma(lambda_s2[i], alpha_s, 1./alpha_s, true) +
                     R::dlnorm(lambda_s2_new, std::log(lambda_s2[i]), mh_sig_lambda_s2, true) +
                     dmvn_cpp(y_mat.row(i),
                              arma::dot(x_mat.row(i), beta)*arma::ones(ni).t(), 
                              Z*Sigma_r*Z.t() +
                                lambda_s2(i)*tau_s2*sigma2*h_mat(tt, rho_s) +
                                arma::diagmat(sigma2*arma::ones(ni)), 
                                true)[0]);
      if (R::runif(0,1) < std::min(1.,std::exp(mh_log_lr))) {
        acc_lambda_s2(i)++;
        lambda_s2(i) = lambda_s2_new;
      }
    }
    // lambda_s2 = as<arma::colvec>(data_list["serial.eff.sd"]);
    // Rcout << "lambda.s2: " << sum(lambda_s2);
    
    /* ---- Updating alpha_s ---- */
    alpha_s_new = R::rlnorm(std::log(alpha_s), mh_sig_alpha_s);
    mh_log_lr =
      // (R::dexp(alpha_s_new, 1., true) +
      (R::dgamma(alpha_s_new, 0.01, 100., true) +
      sum(dgamma(NumericVector(lambda_s2.begin(), lambda_s2.end()), 
                 alpha_s_new, 1./alpha_s_new, true)) +
                   R::dlnorm(alpha_s, std::log(alpha_s_new), mh_sig_alpha_s, true)) -
                   // (R::dexp(alpha_s, 1., true) +
                   (R::dgamma(alpha_s, 0.01, 100., true) +
                   sum(dgamma(NumericVector(lambda_s2.begin(), lambda_s2.end()),
                              alpha_s, 1./alpha_s, true)) +
                                R::dlnorm(alpha_s_new, std::log(alpha_s), mh_sig_alpha_s, true));
    if (R::runif(0,1) < std::min(1., std::exp(mh_log_lr))) {
      acc_alpha_s++;
      alpha_s = alpha_s_new;
    }
    
    /* ---- Updating tau_s2 ---- */
    flag_sampling = 0;
    do {
      tau_s2_new = R::rlnorm(std::log(tau_s2), mh_sig_tau_s2);
      flag_sampling++;
    } while ((tau_s2_new < 0.01 || tau_s2_new > 50) &&
      flag_sampling < MAX_SAMPLE);
    if (flag_sampling >= MAX_SAMPLE) {
      err_msg = "tau.s2 sampled " +
        std::to_string(flag_sampling) + " times. Aborted\n";
      stop(err_msg);
    }
    mh_log_lr =
      (R::dlnorm(tau_s2, std::log(tau_s2_new), mh_sig_tau_s2, true) +
      R::dcauchy(std::sqrt(tau_s2_new), 0., 1., true) -
      std::log(tau_s2_new)/2.) - // +log(2) will be cancelled
      (R::dlnorm(tau_s2_new, std::log(tau_s2), mh_sig_tau_s2, true) +
      R::dcauchy(std::sqrt(tau_s2), 0., 1., true) -
      std::log(tau_s2)/2.);
    for (int i=0; i<n; i++) {
      Sigma_r = { {1., rho_r*std::sqrt(lambda_r2(i)*tau_r2*sigma2)},
      {rho_r*std::sqrt(lambda_r2(i)*tau_r2*sigma2), lambda_r2(i)*tau_r2*sigma2} };
      mh_log_lr +=
        (dmvn_cpp(y_mat.row(i) - 
        arma::dot(x_mat.row(i), beta)*arma::ones(ni).t(), 
        zero_vec_ni,
        Z*Sigma_r*Z.t() +
          lambda_s2(i)*tau_s2_new*sigma2*h_mat(tt, rho_s) +
          arma::diagmat(sigma2*arma::ones(ni)), 
          true)[0]) -
            (dmvn_cpp(y_mat.row(i) - 
            arma::dot(x_mat.row(i), beta)*arma::ones(ni).t(), 
            zero_vec_ni,
            Z*Sigma_r*Z.t() +
              lambda_s2(i)*tau_s2*sigma2*h_mat(tt, rho_s) +
              arma::diagmat(sigma2*arma::ones(ni)), 
              true)[0]);
    }
    if (R::runif(0,1) < std::min(1., std::exp(mh_log_lr))) {
      acc_tau_s2++;
      tau_s2 = tau_s2_new;
    }
    // unit_size = 5; len_slice = 5;
    // temp_y = f_tau_s2(tau_s2, w_mat, lambda_s2, rho_s, sigma2, true);
    // log_slice_y = temp_y-R::rexp(1.);
    // // stepping out
    // u = R::runif(0,1);
    // L = std::max(0.001, tau_s2 - unit_size*u);
    // R = L + unit_size;
    // v = R::runif(0,1);
    // J = std::floor(len_slice*v);
    // K = (len_slice - 1) - J;
    // // Rcout << "obtained y\n";
    // 
    // while (J>0 &&
    //        log_slice_y < f_tau_s2(L, w_mat, lambda_s2, rho_s, sigma2, true))
    // { L = std::max(0.001, L - unit_size); J--; }
    // while (K>0 &&
    //        log_slice_y < f_tau_s2(R, w_mat, lambda_s2, rho_s, sigma2, true))
    // { R = R + unit_size; K--; }
    // // Rcout << "Stepping out ended, L:" << L << ", R:" << R << "\n";
    // 
    // //shrinkage
    // L1 = L; R1 = R;
    // while (true) {
    //   u = R::runif(0,1);
    //   tau_s2_new = L1 + u*(R1-L1);
    //   if (tau_s2_new > 0 &&
    //       log_slice_y <
    //         f_tau_s2(tau_s2_new, w_mat, lambda_s2, rho_s, sigma2, true))
    //   { tau_s2 = tau_s2_new; break; }
    //   if (tau_s2_new < tau_s2) { L1 = tau_s2_new; }
    //   else { R1 = tau_s2_new; }
    // }
    // Rcout << "Shrinkage ended, tau_s2 = " << tau_s2 << "\n";
    
    /* ---- Updating rho_s ---- */
    rho_s_new = R::runif(std::max(rho_s-mh_sig_rho_s, -1.), 
                         std::min(rho_s+mh_sig_rho_s, 1.));
    mh_log_lr = 0.;
    for (int i=0; i<n; i++) {
      Sigma_r = { {1., rho_r*std::sqrt(lambda_r2(i)*tau_r2*sigma2)},
      {rho_r*std::sqrt(lambda_r2(i)*tau_r2*sigma2), lambda_r2(i)*tau_r2*sigma2} };
      mh_log_lr +=
        dmvn_cpp(y_mat.row(i) - 
        arma::dot(x_mat.row(i), beta)*arma::ones(ni).t(), 
        zero_vec_ni, 
        Z*Sigma_r*Z.t() + 
          lambda_s2(i)*tau_s2*sigma2*h_mat(tt, rho_s_new) +
          arma::diagmat(sigma2*arma::ones(ni)), true)[0] -
          dmvn_cpp(y_mat.row(i) - 
          arma::dot(x_mat.row(i), beta)*arma::ones(ni).t(), 
          zero_vec_ni, 
          Z*Sigma_r*Z.t() + 
            lambda_s2(i)*tau_s2*sigma2*h_mat(tt, rho_s) +
            arma::diagmat(sigma2*arma::ones(ni)), true)[0];
    }
    if (R::runif(0,1) < std::min(1., std::exp(mh_log_lr))) {
      acc_rho_s++;
      rho_s = rho_s_new;
    }
    // Rcout << "rho.s: " << rho_s;
    
    /* ---- updating sigma2 ---- */
    // fixed_mat = zero_mat_n_ni.each_col() + x_mat*beta;
    // Rcout << "Scale:" << 1/2.*arma::accu(arma::pow(y_mat-fixed_mat-b*Z.t()-w_mat,2)) << std::endl;
    // sigma2 = 1./R::rgamma(n*ni/2.-1.,
    //                       1./(1/2.*arma::accu(arma::pow(y_mat-fixed_mat-b*Z.t()-
    //                         w_mat, 2))));
    sigma2_new = R::rlnorm(std::log(sigma2), mh_sig_sigma2);
    // mh_log_lr =
    //   (R::dlnorm(sigma2, std::log(sigma2_new), mh_sig_sigma2, true) +
    //   R::dcauchy(std::sqrt(tau_r2), 0.0, std::sqrt(sigma2_new), true) +
    //   R::dcauchy(std::sqrt(tau_s2), 0.0, std::sqrt(sigma2_new), true)) -
    //   (R::dlnorm(sigma2_new, std::log(sigma2), mh_sig_sigma2, true) +
    //   R::dcauchy(std::sqrt(tau_r2), 0.0, std::sqrt(sigma2), true) +
    //   R::dcauchy(std::sqrt(tau_s2), 0.0, std::sqrt(sigma2), true));
    mh_log_lr =
      R::dlnorm(sigma2, std::log(sigma2_new), mh_sig_sigma2, true) -
      R::dlnorm(sigma2_new, std::log(sigma2), mh_sig_sigma2, true);
    for (int i=0; i<n; i++) {
      xi_mat = arma::zeros(ni,p);
      xi_mat.each_row() += x_mat.row(i);
      Sigma_r = { {1., rho_r*std::sqrt(lambda_r2(i)*tau_r2*sigma2)},
      {rho_r*std::sqrt(lambda_r2(i)*tau_r2*sigma2), lambda_r2(i)*tau_r2*sigma2} };
      Sigma_r_new = { {1., rho_r*std::sqrt(lambda_r2(i)*tau_r2*sigma2_new)},
      {rho_r*std::sqrt(lambda_r2(i)*tau_r2*sigma2_new), lambda_r2(i)*tau_r2*sigma2_new} };
      mh_log_lr +=
        (dmvn_cpp(y_mat.row(i), (xi_mat*beta).t(),
                  Z*Sigma_r_new*Z.t() +
                    lambda_s2(i)*tau_s2*sigma2_new*h_mat(tt, rho_s) + 
                    arma::diagmat(sigma2_new*arma::ones(ni)), true)[0]) -
                    (dmvn_cpp(y_mat.row(i), (xi_mat*beta).t(),
                              Z*Sigma_r*Z.t() +
                                lambda_s2(i)*tau_s2*sigma2*h_mat(tt, rho_s) +
                                arma::diagmat(sigma2*arma::ones(ni)), true)[0]);
    }
    if (R::runif(0,1) < std::min(1., std::exp(mh_log_lr))) {
      acc_sigma2++;
      sigma2 = sigma2_new;
    }
    
    // Rcout << "sigma2: " << sigma2;
    // sigma2 = 2.5;
    Sigma = arma::diagmat(sigma2*arma::ones(ni));
    Sigma_inv = arma::diagmat(1./sigma2*arma::ones(ni));
    
    /* ---- Saving parameters ---- */
    save_beta.row(iter) = beta.t();
    
    save_b.row(iter) = arma::vectorise(b).t();
    save_lambda_r2.row(iter) = lambda_r2.t();
    save_alpha_r(iter) = alpha_r;
    save_tau_r2(iter) = tau_r2;
    save_rho_r(iter)= rho_r;
    
    save_w.row(iter) = arma::vectorise(w_mat.t()).t();
    save_lambda_s2.row(iter) = lambda_s2.t();
    save_alpha_s(iter) = alpha_s;
    save_tau_s2(iter) = tau_s2;
    save_rho_s(iter) = rho_s;
    
    save_sigma2(iter) = sigma2;
  }
  
  return (
      List::create(
        Named("acc") = 
          List::create(Named("lambda.r2") = acc_lambda_r2.t()/n_sim*100,
                       Named("rho.r") = acc_rho_r/n_sim*100,
                       Named("alpha.r") = acc_alpha_r/n_sim*100,
                       Named("tau.r2") = acc_tau_r2/n_sim*100,
                       Named("alpha.s") = acc_alpha_s/n_sim*100,
                       Named("tau.s2") = acc_tau_s2/n_sim*100,
                       Named("rho.s") = acc_rho_s/n_sim*100,
                       Named("sigma2") = acc_sigma2/n_sim*100),
                       Named("mcmc.df") = 
                         List::create(Named("beta") = save_beta,
                                      Named("b") = save_b,
                                      Named("lambda.r2") = save_lambda_r2,
                                      Named("alpha.r") = save_alpha_r,
                                      Named("tau.r2") = save_tau_r2,
                                      Named("rho.r") = save_rho_r,
                                      Named("w") = save_w,
                                      Named("lambda.s2") = save_lambda_s2,
                                      Named("alpha.s") = save_alpha_s,
                                      Named("tau.s2") = save_tau_s2,
                                      Named("rho.s") = save_rho_s,
                                      Named("sigma2") = save_sigma2)));
}

// [[Rcpp::export]]
SEXP m3_trend_gl_ar_sampler(List data, int n_sim, const int MAX_SAMPLE, int nb=10) {
  List data_list(data);
  arma::mat x_mat = as<arma::mat>(data_list["fixed.eff"]);
  arma::mat y_mat = as<arma::mat>(data_list["data"]);
  // arma::mat b_true_mat = as<arma::mat>(data_list("rand.eff"));
  // arma::colvec lambda_s2 = arma::pow(as<arma::colvec>(data["serial.eff.sd"]), 2);
  const int p = x_mat.n_cols;
  const int n = x_mat.n_rows;
  const int ni = y_mat.n_cols;
  arma::colvec tt = arma::linspace(1,ni,ni);
  
  /* --- Initializations ---- */
  arma::colvec beta = as<arma::colvec>(runif(p,1,100));
  arma::mat b = arma::zeros(n,2);
  arma::colvec lambda_r2 = arma::ones(n);
  double mh_sig_lambda_r2 = 1.;
  double alpha_r = 0.2;
  double mh_sig_alpha_r = 0.2;
  double tau_r2 = 0.5;
  double mh_sig_tau_r2 = 0.1;
  double rho_r = -0.3;
  double mh_sig_rho_r = 0.2;
  
  arma::colvec lambda_e2 = arma::ones(n);
  double mh_sig_lambda_e2 = 1.;
  double alpha_e = 0.66;
  double mh_sig_alpha_e = 0.2;
  double tau_e2 = 31.36;
  double mh_sig_tau_e2 = 0.5;
  double rho_e = 0.;
  double mh_sig_rho_e = 0.1;
  
  double sigma2 = 1.;
  double mh_sig_sigma2= 1.;
  
  double log_slice_y,temp_y, u,v, L,L1,R,R1;
  int J,K;
  double unit_size = 0.05;
  double len_slice = 10;
  
  arma::mat Sigma = arma::diagmat(sigma2*arma::ones(ni));
  arma::mat Sigma_inv = arma::diagmat(1/sigma2*arma::ones(ni));
  
  /* ----- Storing Parameters ----- */
  arma::mat save_beta = arma::zeros(n_sim, p);
  arma::mat save_b = arma::zeros(n_sim, 2*n);
  arma::mat save_lambda_r2 = arma::zeros(n_sim, n);
  arma::colvec save_alpha_r = arma::zeros(n_sim);
  arma::colvec save_tau_r2 = arma::zeros(n_sim);
  arma::colvec save_rho_r = arma::zeros(n_sim);
  arma::mat save_sigma_r2 = arma::zeros(n_sim, n);
  
  arma::mat save_lambda_e2 = arma::zeros(n_sim, n);
  arma::colvec save_alpha_e = arma::zeros(n_sim);
  arma::colvec save_tau_e2 = arma::zeros(n_sim);
  arma::colvec save_rho_e = arma::zeros(n_sim);
  arma::mat save_sigma_e2 = arma::zeros(n_sim, n);
  
  arma::colvec save_sigma2 = arma::zeros(n_sim);
  
  arma::colvec acc_lambda_r2 = arma::zeros(n);
  double acc_rho_r = 0.;
  double acc_alpha_r = 0.;
  double acc_tau_r2 = 0.;
  arma::colvec acc_lambda_e2 = arma::zeros(n);
  double acc_alpha_e = 0.;
  double acc_rho_e = 0.;
  double acc_tau_e2 = 0.;
  double acc_sigma2 = 0.;
  
  /* ----------------------------- MCMC Sampling ----------------------------- */
  
  /* ---- Temporary variables ---- */
  arma::mat xi_mat = arma::mat(ni,p);
  arma::mat Z = arma::ones(ni,2); Z.col(1) = tt;
  arma::mat Sigma_beta(p,p);
  arma::mat Sigma_beta_inv(p,p);
  arma::colvec mu_beta(p);
  arma::mat Sigma_r_prior(2,2);
  arma::mat Sigma_r_post(2,2);
  arma::colvec mu_r(2);
  double lambda_r2_new;
  arma::mat Sigma_r(2,2);
  arma::mat Sigma_r_new(2,2);
  double mh_log_lr;
  arma::rowvec zero_vec = arma::zeros(2).t();
  double rho_r_new;
  double alpha_r_new;
  double tau_r2_new;
  arma::mat h_inv(ni,ni);
  arma::mat temp_mult(ni,ni);
  arma::colvec temp_vec(ni);
  double lambda_e2_new;
  double alpha_e_new;
  double tau_e2_new;
  double rho_e_new;
  double sigma2_new;
  arma::rowvec zero_vec_ni = arma::zeros(ni).t();
  arma::mat zero_mat_n_ni = arma::zeros(n,ni);
  arma::mat fixed_mat = arma::zeros(n,ni);
  int flag_sampling = 0;
  std::string err_msg;
  
  Progress pb(n_sim, true);
  for (int iter=0; iter<n_sim; iter++) {
    if (Progress::check_abort()) {
      err_msg = "Aborted.\n";
      stop(err_msg);
    }
    
    /* ---- updating beta ---- */
    mu_beta = arma::zeros(p);
    Sigma_beta_inv = arma::zeros(p,p);
    for (int i=0; i<n; i++) {
      xi_mat = arma::zeros(ni,p);
      xi_mat.each_row() += x_mat.row(i);
      Sigma_beta_inv += 
        (xi_mat.t() * 1./(lambda_e2(i)*tau_e2)*arma::inv(h_mat(tt, rho_e)) * xi_mat);
      mu_beta +=
        xi_mat.t() * 1./(lambda_e2(i)*tau_e2)*arma::inv(h_mat(tt, rho_e)) *
        (y_mat.row(i).t() - Z*b.row(i).t());
    }
    Sigma_beta = arma::inv(Sigma_beta_inv);
    mu_beta = Sigma_beta * mu_beta;
    // Rcout << "beta: " << iter;
    beta = rmvn_cpp(1, mu_beta, Sigma_beta, 1, false).row(0).t();
    // Rcout << "beta: " << beta;
    
    /* ---- updating b ---- */
    for (int i = 0; i<n; i++) {
      Sigma_r_prior = { {1., rho_r*std::sqrt(lambda_r2(i)*tau_r2)},
      {rho_r*std::sqrt(lambda_r2(i)*tau_r2), lambda_r2(i)*tau_r2} };
      Sigma_r_post = arma::inv(arma::inv(Sigma_r_prior) + 
        Z.t() * 1./(lambda_e2(i)*tau_e2)*arma::inv(h_mat(tt, rho_e)) * Z);
      mu_r = Sigma_r_post * Z.t() * 1./(lambda_e2(i)*tau_e2)*arma::inv(h_mat(tt, rho_e)) *
        (y_mat.row(i).t() - arma::dot(x_mat.row(i), beta)*arma::ones(ni));
      b.row(i) = rmvn_cpp(1, mu_r, Sigma_r_post, 1, false).row(0);
    }
    // b = b_true_mat;
    // Rcout << "b: " << sum(b);
    
    /* ---- updating lambda.r2 ---- */
    for (int i=0; i<n; i++) {
      flag_sampling = 0;
      do {
        lambda_r2_new = R::rlnorm(std::log(lambda_r2[i]), mh_sig_lambda_r2);
        flag_sampling++;
      } while ((lambda_r2_new < 0.01 || lambda_r2_new > 50) && 
        flag_sampling < MAX_SAMPLE);
      if (flag_sampling >= MAX_SAMPLE) {
        err_msg = "lambda.r2[" + std::to_string(i) + "] sampled " + 
          std::to_string(flag_sampling) + " times. Aborted\n";
        stop(err_msg);
      }
      
      Sigma_r = { {1., rho_r*std::sqrt(lambda_r2(i)*tau_r2)},
      {rho_r*std::sqrt(lambda_r2(i)*tau_r2), lambda_r2(i)*tau_r2} };
      Sigma_r_new = { {1., rho_r*std::sqrt(lambda_r2_new*tau_r2)},
      {rho_r*std::sqrt(lambda_r2_new*tau_r2), lambda_r2_new*tau_r2} };
      mh_log_lr =
        (R::dgamma(lambda_r2_new, alpha_r, 1./alpha_r, true) +
        R::dlnorm(lambda_r2[i], std::log(lambda_r2_new), mh_sig_lambda_r2, true) +
        dmvn_cpp(b.row(i), zero_vec, Sigma_r_new, true)[0]) -
        (R::dgamma(lambda_r2[i], alpha_r, 1./alpha_r, true) +
        R::dlnorm(lambda_r2_new, std::log(lambda_r2[i]), mh_sig_lambda_r2, true) +
        dmvn_cpp(b.row(i), zero_vec, Sigma_r, true)[0]);
      if (R::runif(0,1) < std::min(1.,std::exp(mh_log_lr))) {
        acc_lambda_r2(i)++;
        lambda_r2(i) = lambda_r2_new;
      }
    }
    // lambda_r2 = as<arma::colvec>(data_list["rand.eff.sd"]);
    // Rcout << "lambda.r2: " << sum(lambda_r2);
    
    /* ---- Updating rho_r ---- */
    rho_r_new = R::runif(std::max(rho_r-mh_sig_rho_r, -1.),
                         std::min(rho_r+mh_sig_rho_r, 1.));
    mh_log_lr = 0.;
    // R::dbeta((rho_r_new+1)/2, 1,1, true)-
    // R::dbeta((rho_r+1)/2, 1,1, true);
    for (int i=0; i<n; i++) {
      Sigma_r = { {1., rho_r*std::sqrt(lambda_r2[i]*tau_r2)},
      {rho_r*std::sqrt(lambda_r2[i]*tau_r2), lambda_r2[i]*tau_r2} };
      Sigma_r_new = { {1., rho_r_new*std::sqrt(lambda_r2[i]*tau_r2)},
      {rho_r_new*std::sqrt(lambda_r2[i]*tau_r2), lambda_r2[i]*tau_r2} };
      mh_log_lr +=
        dmvn_cpp(b.row(i), zero_vec, Sigma_r_new, true)(0) -
        dmvn_cpp(b.row(i), zero_vec, Sigma_r, true)(0);
    }
    if (R::runif(0,1) < std::min(1., std::exp(mh_log_lr))) {
      acc_rho_r++;
      rho_r = rho_r_new;
    }
    // rho_r = -0.25;
    //Using slice sampler
    // finding y
    // unit_size = 0.4; len_slice = 10;
    // temp_y = f_rho_r(rho_r, b, lambda_r2, tau_r2, true);
    // log_slice_y = temp_y-R::rexp(1.);
    // // stepping out
    // u = R::runif(0,1);
    // L = std::max(-0.99, rho_r - unit_size*u);
    // R = std::min(0.99, L + unit_size);
    // v = R::runif(0,1);
    // J = std::floor(len_slice*v);
    // K = (len_slice - 1) - J;
    // // Rcout << "obtained y\n";
    // 
    // while (J>0 && log_slice_y < f_rho_r(L, b, lambda_r2, tau_r2, true))
    // { L = std::max(-0.99, L - unit_size); J--; }
    // while (K>0 && log_slice_y < f_rho_r(R, b, lambda_r2, tau_r2, true))
    // { R = std::min(0.99, R + unit_size); K--; }
    // // Rcout << "Stepping out ended, L:" << L << ", R:" << R << "\n";
    // 
    // //shrinkage
    // L1 = L; R1 = R;
    // while (true) {
    //   u = R::runif(0,1);
    //   rho_r_new = L1 + u*(R1-L1);
    //   if (rho_r_new <= 1 && rho_r_new >= -1 &&
    //       log_slice_y < f_rho_r(rho_r_new, b, lambda_r2, tau_r2, true))
    //   { rho_r = rho_r_new; break; }
    //   if (rho_r_new < rho_r) { L1 = rho_r_new; }
    //   else { R1 = rho_r_new; }
    // }
    // Rcout << "Shrinkage ended, rho = " << rho_r << "\n";
    
    // rho_r = -0.25;
    // Rcout << "rho.r: " << rho_r;
    
    /* ---- Updating alpha.r ---- */
    flag_sampling = 0;
    do {
      flag_sampling++;
      alpha_r_new = R::rlnorm(std::log(alpha_r), mh_sig_alpha_r);
    } while (alpha_r_new > 10. && flag_sampling <= MAX_SAMPLE);
    if (flag_sampling > MAX_SAMPLE) {
      err_msg = "alpha_r sampled " +
        std::to_string(flag_sampling) + " times. Aborted.\n";
      stop(err_msg);
    }
    
    mh_log_lr =
      (R::dlnorm(alpha_r, std::log(alpha_r_new), mh_sig_alpha_r, true) +
      R::dexp(alpha_r_new, 1., true) +
      // R::dgamma(alpha_r_new, 0.01, 100., true) +
      sum(dgamma(NumericVector(lambda_r2.begin(), lambda_r2.end()),
                 alpha_r_new, 1./alpha_r_new, true))) -
                   (R::dlnorm(alpha_r_new, std::log(alpha_r), mh_sig_alpha_r, true) +
                   R::dexp(alpha_r, 1., true) +
                   // R::dgamma(alpha_r, 0.01, 100., true) +
                   sum(dgamma(NumericVector(lambda_r2.begin(), lambda_r2.end()),
                              alpha_r, 1./alpha_r, true)));
    if (R::runif(0,1) < std::min(1., std::exp(mh_log_lr))) {
      acc_alpha_r++;
      alpha_r = alpha_r_new;
    }
    // unit_size = 10; len_slice = 20;
    // temp_y = f_alpha_r(alpha_r, lambda_r2, true);
    // log_slice_y = temp_y-R::rexp(1.);
    // // stepping out
    // u = R::runif(0,1);
    // L = std::max(0.001,alpha_r - unit_size*u);
    // R = L + unit_size;
    // v = R::runif(0,1);
    // J = std::floor(len_slice*v);
    // K = (len_slice - 1) - J;
    // // Rcout << "obtained y\n";
    // 
    // while (J>0 && log_slice_y < f_alpha_r(L, lambda_r2, true)) 
    // { L = std::max(0.001, L - unit_size); J--; }
    // while (K>0 && log_slice_y < f_alpha_r(R, lambda_r2, true)) 
    // { R = R + unit_size; K--; }
    // // Rcout << "Stepping out ended, L:" << L << ", R:" << R << "\n";
    // 
    // //shrinkage
    // L1 = L; R1 = R;
    // while (true) {
    //   u = R::runif(0,1);
    //   alpha_r_new = L1 + u*(R1-L1);
    //   if (alpha_r_new > 0 && 
    //       log_slice_y < f_alpha_r(alpha_r_new, lambda_r2, true)) 
    //   { alpha_r = alpha_r_new; break; }
    //   if (alpha_r_new < alpha_r) { L1 = alpha_r_new; } 
    //   else { R1 = alpha_r_new; }
    // }
    // Rcout << "Shrinkage ended, rho = " << rho_r << "\n";
    
    // Rcout << "alpha.r: " << alpha_r;
    
    /* ---- Updating tau_r2 ---- */
    flag_sampling = 0;
    do {
      tau_r2_new = R::rlnorm(std::log(tau_r2), mh_sig_tau_r2);
      flag_sampling++;
    } while ((tau_r2_new < 0.01 || tau_r2_new > 50) && 
      flag_sampling < MAX_SAMPLE);
    if (flag_sampling >= MAX_SAMPLE) {
      err_msg = "tau.r2 sampled " + 
        std::to_string(flag_sampling) + " times. Aborted\n";
      stop(err_msg);
    }
    mh_log_lr = 
      (R::dlnorm(tau_r2, std::log(tau_r2_new), mh_sig_tau_r2, true) +
      R::dcauchy(std::sqrt(tau_r2_new), 0., std::sqrt(sigma2), true) -
      std::log(tau_r2_new)/2.) - // +log(2) will be cancelled
      (R::dlnorm(tau_r2_new, std::log(tau_r2), mh_sig_tau_r2, true) +
      R::dcauchy(std::sqrt(tau_r2), 0., std::sqrt(sigma2), true) -
      std::log(tau_r2)/2.);
    for (int i=0; i<n; i++) {
      Sigma_r = { {1., rho_r*std::sqrt(lambda_r2(i)*tau_r2)},
      {rho_r*std::sqrt(lambda_r2(i)*tau_r2), lambda_r2(i)*tau_r2} };
      Sigma_r_new = { {1., rho_r*std::sqrt(lambda_r2(i)*tau_r2_new)},
      {rho_r*std::sqrt(lambda_r2(i)*tau_r2_new), lambda_r2(i)*tau_r2_new} };
      mh_log_lr +=
        (dmvn_cpp(b.row(i), zero_vec, Sigma_r_new, true)(0) -
        dmvn_cpp(b.row(i), zero_vec, Sigma_r, true)(0));
    }
    if (R::runif(0,1) < std::min(1., std::exp(mh_log_lr))) {
      acc_tau_r2++;
      tau_r2 = tau_r2_new;
    }
    // tau_r2 = 6.25;
    
    /* ---- Updating lambda_e2 ---- */
    h_inv = arma::inv(h_mat(tt,rho_e));
    for (int i=0; i<n; i++) {
      flag_sampling = 0;
      temp_vec = y_mat.row(i).t() - arma::dot(x_mat.row(i), beta)*arma::ones(ni) -
        Z*b.row(i).t();
      do {
        lambda_e2(i) = 
          rgig_cpp(1,
                   alpha_e-ni/2,
                   1./tau_e2*(temp_vec.t()*h_inv*temp_vec).eval()(0),
                   2.*alpha_e)(0);
      } while ((lambda_e2(i) > 50 || lambda_e2(i) < 0.01) &&
        flag_sampling < MAX_SAMPLE);
      if (flag_sampling >= MAX_SAMPLE) {
        err_msg = "lambda.e2[" + std::to_string(i) + "] sampled " +
          std::to_string(flag_sampling) + " times. Aborted.\n";
        stop(err_msg);
      }
    }
    // lambda_e2 = as<arma::colvec>(data_list["error.sd"]);
    // Rcout << "lambda.e2: " << sum(lambda_e2);
    
    /* ---- Updating alpha_e ---- */
    flag_sampling = 0;
    do {
      flag_sampling++;
      alpha_e_new = R::rlnorm(std::log(alpha_e), mh_sig_alpha_e);
    } while (alpha_e_new > 10 && flag_sampling <= MAX_SAMPLE);
    if (flag_sampling > MAX_SAMPLE) {
      err_msg = "alpha_e sampled " +
        std::to_string(flag_sampling) + " times. Aborted.\n";
      stop(err_msg);
    }
    
    mh_log_lr =
      // (R::dexp(alpha_s_new, 1., true) +
      (R::dgamma(alpha_e_new, 0.01, 100., true) +
      R::dlnorm(alpha_e, std::log(alpha_e_new), mh_sig_alpha_e, true) +
      sum(dgamma(NumericVector(lambda_e2.begin(), lambda_e2.end()), 
                 alpha_e_new, 1./alpha_e_new, true))) -
                   // (R::dexp(alpha_s, 1., true) +
                   (R::dgamma(alpha_e, 0.01, 100., true) +
                   R::dlnorm(alpha_e_new, std::log(alpha_e), mh_sig_alpha_e, true) +
                   sum(dgamma(NumericVector(lambda_e2.begin(), lambda_e2.end()),
                              alpha_e, 1./alpha_e, true)));
    if (R::runif(0,1) < std::min(1., std::exp(mh_log_lr))) {
      acc_alpha_e++;
      alpha_e = alpha_e_new;
    }
    // if (iter <= 2000) alpha_e = 3.76;
    
    /* ---- Updating tau_e2 ---- */
    flag_sampling = 0;
    do {
      tau_e2_new = R::rlnorm(std::log(tau_e2), mh_sig_tau_e2);
      flag_sampling++;
    } while ((tau_e2_new < 0.01 || tau_e2_new > 50) &&
      flag_sampling < MAX_SAMPLE);
    if (flag_sampling >= MAX_SAMPLE) {
      err_msg = "tau.e2 sampled " +
        std::to_string(flag_sampling) + " times. Aborted\n";
      stop(err_msg);
    }
    mh_log_lr =
      (R::dlnorm(tau_e2, std::log(tau_e2_new), mh_sig_tau_e2, true) +
      R::dcauchy(std::sqrt(tau_e2_new), 0., std::sqrt(sigma2), true) -
      std::log(tau_e2_new)/2.) - // +log(2) will be cancelled
      (R::dlnorm(tau_e2_new, std::log(tau_e2), mh_sig_tau_e2, true) +
      R::dcauchy(std::sqrt(tau_e2), 0., std::sqrt(sigma2), true) -
      std::log(tau_e2)/2.);
    for (int i=0; i<n; i++) {
      Sigma_r = { {1., rho_r*std::sqrt(lambda_r2(i)*tau_r2)},
      {rho_r*std::sqrt(lambda_r2(i)*tau_r2), lambda_r2(i)*tau_r2} };
      mh_log_lr +=
        (dmvn_cpp(y_mat.row(i),
                  arma::dot(x_mat.row(i), beta)*arma::ones(ni).t(), 
                  Z*Sigma_r*Z.t() + lambda_e2(i)*tau_e2_new*h_mat(tt, rho_e),
                  true)[0]) -
                    (dmvn_cpp(y_mat.row(i),
                              arma::dot(x_mat.row(i), beta)*arma::ones(ni).t(), 
                              Z*Sigma_r*Z.t() + lambda_e2(i)*tau_e2*h_mat(tt, rho_e), 
                              true)[0]);
    }
    if (R::runif(0,1) < std::min(1., std::exp(mh_log_lr))) {
      acc_tau_e2++;
      tau_e2 = tau_e2_new;
    }
    // unit_size = 5; len_slice = 5;
    // temp_y = f_tau_s2(tau_s2, w_mat, lambda_s2, rho_s, sigma2, true);
    // log_slice_y = temp_y-R::rexp(1.);
    // // stepping out
    // u = R::runif(0,1);
    // L = std::max(0.001, tau_s2 - unit_size*u);
    // R = L + unit_size;
    // v = R::runif(0,1);
    // J = std::floor(len_slice*v);
    // K = (len_slice - 1) - J;
    // // Rcout << "obtained y\n";
    // 
    // while (J>0 &&
    //        log_slice_y < f_tau_s2(L, w_mat, lambda_s2, rho_s, sigma2, true))
    // { L = std::max(0.001, L - unit_size); J--; }
    // while (K>0 &&
    //        log_slice_y < f_tau_s2(R, w_mat, lambda_s2, rho_s, sigma2, true))
    // { R = R + unit_size; K--; }
    // // Rcout << "Stepping out ended, L:" << L << ", R:" << R << "\n";
    // 
    // //shrinkage
    // L1 = L; R1 = R;
    // while (true) {
    //   u = R::runif(0,1);
    //   tau_s2_new = L1 + u*(R1-L1);
    //   if (tau_s2_new > 0 &&
    //       log_slice_y <
    //         f_tau_s2(tau_s2_new, w_mat, lambda_s2, rho_s, sigma2, true))
    //   { tau_s2 = tau_s2_new; break; }
    //   if (tau_s2_new < tau_s2) { L1 = tau_s2_new; }
    //   else { R1 = tau_s2_new; }
    // }
    // Rcout << "Shrinkage ended, tau_s2 = " << tau_s2 << "\n";
    
    /* ---- Updating rho_s ---- */
    rho_e_new = R::runif(std::max(rho_e-mh_sig_rho_e, -1.), 
                         std::min(rho_e+mh_sig_rho_e, 1.));
    mh_log_lr = 0.;
    for (int i=0; i<n; i++) {
      Sigma_r = { {1., rho_r*std::sqrt(lambda_r2(i)*tau_r2)},
      {rho_r*std::sqrt(lambda_r2(i)*tau_r2), lambda_r2(i)*tau_r2} };
      mh_log_lr +=
        dmvn_cpp(y_mat.row(i),
                 arma::dot(x_mat.row(i), beta)*arma::ones(ni).t(), 
                 Z*Sigma_r*Z.t() + lambda_e2(i)*tau_e2*h_mat(tt, rho_e_new), 
                 true)[0] -
                   dmvn_cpp(y_mat.row(i),
                            arma::dot(x_mat.row(i), beta)*arma::ones(ni).t(), 
                            Z*Sigma_r*Z.t() + lambda_e2(i)*tau_e2*h_mat(tt, rho_e), 
                            true)[0];
    }
    if (R::runif(0,1) < std::min(1., std::exp(mh_log_lr))) {
      acc_rho_e++;
      rho_e = rho_e_new;
    }
    // Rcout << "rho.s: " << rho_s;
    
    /* ---- updating sigma2 ---- */
    // fixed_mat = zero_mat_n_ni.each_col() + x_mat*beta;
    // Rcout << "Scale:" << 1/2.*arma::accu(arma::pow(y_mat-fixed_mat-b*Z.t()-w_mat,2)) << std::endl;
    // sigma2 = 1./R::rgamma(n*ni/2.-1.,
    //                       1./(1/2.*arma::accu(arma::pow(y_mat-fixed_mat-b*Z.t()-
    //                         w_mat, 2))));
    // flag_sampling = 0;
    // do {
    //   sigma2_new = R::rlnorm(std::log(sigma2), mh_sig_sigma2);
    //   flag_sampling++;
    // } while ((sigma2_new < 0.01 || sigma2_new > 50) && flag_sampling <= MAX_SAMPLE);
    // if (flag_sampling > MAX_SAMPLE) {
    //   err_msg = "sigma2 sampled " +
    //     std::to_string(MAX_SAMPLE) + " times. Aborted\n";
    //   stop(err_msg);
    // }
    // mh_log_lr =
    //   (R::dlnorm(sigma2, std::log(sigma2_new), mh_sig_sigma2, true) +
    //   R::dgamma(1./sigma2_new, 0.01, 100., true) +
    //   R::dcauchy(std::sqrt(tau_r2), 0.0, std::sqrt(sigma2_new), true) +
    //   R::dcauchy(std::sqrt(tau_e2), 0.0, std::sqrt(sigma2_new), true)) -
    //   (R::dlnorm(sigma2_new, std::log(sigma2), mh_sig_sigma2, true) +
    //   R::dgamma(1./sigma2, 0.001, 1000., true) +
    //   R::dcauchy(std::sqrt(tau_r2), 0.0, std::sqrt(sigma2), true) +
    //   R::dcauchy(std::sqrt(tau_e2), 0.0, std::sqrt(sigma2), true));
    // // mh_log_lr =
    // //   R::dlnorm(sigma2, std::log(sigma2_new), mh_sig_sigma2, true) -
    // //   R::dlnorm(sigma2_new, std::log(sigma2), mh_sig_sigma2, true);
    // // for (int i=0; i<n; i++) {
    // //   mh_log_lr +=
    // //     (dmvn_cpp(y_mat.row(i), (xi_mat*beta).t(),
    // //               Z*Sigma_r_new*Z.t() +
    // //                 lambda_s2(i)*tau_s2*sigma2_new*h_mat(tt, rho_s) + 
    // //                 arma::diagmat(sigma2_new*arma::ones(ni)), true)[0]) -
    // //                 (dmvn_cpp(y_mat.row(i), (xi_mat*beta).t(),
    // //                           Z*Sigma_r*Z.t() +
    // //                             lambda_s2(i)*tau_s2*sigma2*h_mat(tt, rho_s) +
    // //                             arma::diagmat(sigma2*arma::ones(ni)), true)[0]);
    // // }
    // if (R::runif(0,1) < std::min(1., std::exp(mh_log_lr))) {
    //   acc_sigma2++;
    //   sigma2 = sigma2_new;
    // }
    sigma2 = 1.;
    
    // Rcout << "sigma2: " << sigma2;
    // sigma2 = 2.5;
    Sigma = arma::diagmat(sigma2*arma::ones(ni));
    Sigma_inv = arma::diagmat(1./sigma2*arma::ones(ni));
    
    /* ---- Saving parameters ---- */
    save_beta.row(iter) = beta.t();
    
    save_b.row(iter) = arma::vectorise(b).t();
    save_lambda_r2.row(iter) = lambda_r2.t();
    save_alpha_r(iter) = alpha_r;
    save_tau_r2(iter) = tau_r2;
    save_rho_r(iter)= rho_r;
    save_sigma_r2.row(iter) = lambda_r2.t() * tau_r2;
    
    save_lambda_e2.row(iter) = lambda_e2.t();
    save_alpha_e(iter) = alpha_e;
    save_tau_e2(iter) = tau_e2;
    save_rho_e(iter) = rho_e;
    save_sigma_e2.row(iter) = lambda_e2.t() * tau_e2;
    
    save_sigma2(iter) = sigma2;
    
    pb.increment();
  }
  
  return (
      List::create(
        Named("acc") = 
          List::create(Named("lambda.r2") = acc_lambda_r2.t()/n_sim*100,
                       Named("rho.r") = acc_rho_r/n_sim*100,
                       Named("alpha.r") = acc_alpha_r/n_sim*100,
                       Named("tau.r2") = acc_tau_r2/n_sim*100,
                       Named("alpha.e") = acc_alpha_e/n_sim*100,
                       Named("tau.e2") = acc_tau_e2/n_sim*100,
                       Named("rho.e") = acc_rho_e/n_sim*100,
                       Named("sigma2") = acc_sigma2/n_sim*100),
                       Named("mcmc.df") = 
                         List::create(Named("beta") = save_beta,
                                      Named("b") = save_b,
                                      Named("lambda.r2") = save_lambda_r2,
                                      Named("alpha.r") = save_alpha_r,
                                      Named("tau.r2") = save_tau_r2,
                                      Named("rho.r") = save_rho_r,
                                      Named("sigma.r2") = save_sigma_r2,
                                      Named("lambda.e2") = save_lambda_e2,
                                      Named("alpha.e") = save_alpha_e,
                                      Named("tau.e2") = save_tau_e2,
                                      Named("rho.e") = save_rho_e,
                                      Named("sigma.e2") = save_sigma_e2,
                                      Named("sigma2") = save_sigma2)));
}


// [[Rcpp::export]]
SEXP m3_trend_gl_ar_sampler_I(List data, int n_sim, const int MAX_SAMPLE, int nb=10) {
  List data_list(data);
  arma::mat x_mat = as<arma::mat>(data_list["fixed.eff"]);
  arma::mat y_mat = as<arma::mat>(data_list["data"]);
  // arma::mat b_true_mat = as<arma::mat>(data_list("rand.eff"));
  // arma::colvec lambda_s2 = arma::pow(as<arma::colvec>(data["serial.eff.sd"]), 2);
  const int p = x_mat.n_cols;
  const int n = x_mat.n_rows;
  const int ni = y_mat.n_cols;
  arma::colvec tt = arma::linspace(1,ni,ni);
  
  /* --- Initializations ---- */
  arma::colvec beta = as<arma::colvec>(runif(p,1,100));
  
  arma::mat b = arma::zeros(n,2);
  double sigma_02 = 2.42;
  double mh_sig_sigma_02 = 0.16;
  arma::colvec lambda_r2 = arma::ones(n);
  double mh_sig_lambda_r2 = 1.;
  double alpha_r = 1.;
  double mh_sig_alpha_r = 0.2;
  double tau_r2 = 6.5;
  double mh_sig_tau_r2 = 0.1;
  double rho_r = -0.5;
  double mh_sig_rho_r = 0.1;
  
  arma::colvec lambda_e2 = arma::ones(n);
  double mh_sig_lambda_e2 = 1.;
  double alpha_e = 0.2;
  double mh_sig_alpha_e = 0.2;
  double tau_e2 = 6.17;
  double mh_sig_tau_e2 = 0.2;
  double rho_e = 0.2;
  double mh_sig_rho_e = 0.1;
  
  double sigma2 = 1.;
  double mh_sig_sigma2= 1.;
  
  double log_slice_y,temp_y, u,v, L,L1,R,R1;
  int J,K;
  double unit_size = 0.05;
  double len_slice = 10;
  
  arma::mat Sigma = arma::diagmat(sigma2*arma::ones(ni));
  arma::mat Sigma_inv = arma::diagmat(1/sigma2*arma::ones(ni));
  
  /* ----- Storing Parameters ----- */
  arma::mat save_beta = arma::zeros(n_sim, p);
  arma::mat save_b = arma::zeros(n_sim, 2*n);
  arma::mat save_sigma_02 = arma::zeros(n_sim);
  arma::mat save_lambda_r2 = arma::zeros(n_sim, n);
  arma::colvec save_alpha_r = arma::zeros(n_sim);
  arma::colvec save_tau_r2 = arma::zeros(n_sim);
  arma::colvec save_rho_r = arma::zeros(n_sim);
  arma::mat save_sigma_r2 = arma::zeros(n_sim, n);
  
  arma::mat save_lambda_e2 = arma::zeros(n_sim, n);
  arma::colvec save_alpha_e = arma::zeros(n_sim);
  arma::colvec save_tau_e2 = arma::zeros(n_sim);
  arma::colvec save_rho_e = arma::zeros(n_sim);
  arma::mat save_sigma_e2 = arma::zeros(n_sim, n);
  
  arma::colvec save_sigma2 = arma::zeros(n_sim);
  
  double acc_sigma_02 = 0.;
  arma::colvec acc_lambda_r2 = arma::zeros(n);
  double acc_rho_r = 0.;
  double acc_alpha_r = 0.;
  double acc_tau_r2 = 0.;
  arma::colvec acc_lambda_e2 = arma::zeros(n);
  double acc_alpha_e = 0.;
  double acc_rho_e = 0.;
  double acc_tau_e2 = 0.;
  double acc_sigma2 = 0.;
  
  /* ----------------------------- MCMC Sampling ----------------------------- */
  
  /* ---- Temporary variables ---- */
  arma::mat xi_mat = arma::mat(ni,p);
  arma::mat Z = arma::ones(ni,2); Z.col(1) = tt;
  arma::mat Sigma_beta(p,p);
  arma::mat Sigma_beta_inv(p,p);
  arma::colvec mu_beta(p);
  double rate = 0.;
  double sigma_02_new;
  arma::mat Sigma_r_prior(2,2);
  arma::mat Sigma_r_post(2,2);
  arma::colvec mu_r(2);
  double lambda_r2_new;
  arma::mat Sigma_r(2,2);
  arma::mat Sigma_r_new(2,2);
  double mh_log_lr;
  arma::rowvec zero_vec = arma::zeros(2).t();
  double rho_r_new;
  double alpha_r_new;
  double tau_r2_new;
  arma::mat h_inv(ni,ni);
  arma::mat temp_mult(ni,ni);
  arma::colvec temp_vec(ni);
  double lambda_e2_new;
  double alpha_e_new;
  double tau_e2_new;
  double rho_e_new;
  double sigma2_new;
  arma::rowvec zero_vec_ni = arma::zeros(ni).t();
  arma::mat zero_mat_n_ni = arma::zeros(n,ni);
  arma::mat fixed_mat = arma::zeros(n,ni);
  int flag_sampling = 0;
  std::string err_msg;
  
  Progress pb(n_sim, true);
  for (int iter=0; iter<n_sim; iter++) {
    if (Progress::check_abort()) {
      err_msg = "Aborted.\n";
      stop(err_msg);
    }
    
    /* ---- updating beta ---- */
    mu_beta = arma::zeros(p);
    Sigma_beta_inv = arma::zeros(p,p);
    for (int i=0; i<n; i++) {
      xi_mat = arma::zeros(ni,p);
      xi_mat.each_row() += x_mat.row(i);
      Sigma_beta_inv += 
        (xi_mat.t() * 1./(lambda_e2(i)*tau_e2)*arma::inv(h_mat(tt, rho_e)) * xi_mat);
      mu_beta +=
        xi_mat.t() * 1./(lambda_e2(i)*tau_e2)*arma::inv(h_mat(tt, rho_e)) *
        (y_mat.row(i).t() - Z*b.row(i).t());
    }
    Sigma_beta = arma::inv(Sigma_beta_inv);
    mu_beta = Sigma_beta * mu_beta;
    // Rcout << "beta: " << iter;
    beta = rmvn_cpp(1, mu_beta, Sigma_beta, 1, false).row(0).t();
    // Rcout << "beta: " << beta << "\n";
    
    /* ---- updating b ---- */
    for (int i = 0; i<n; i++) {
      Sigma_r_prior = { {sigma_02, rho_r*std::sqrt(sigma_02*lambda_r2(i)*tau_r2)},
      {rho_r*std::sqrt(sigma_02*lambda_r2(i)*tau_r2), lambda_r2(i)*tau_r2} };
      Sigma_r_post = arma::inv(arma::inv(Sigma_r_prior) + 
        Z.t() * 1./(lambda_e2(i)*tau_e2)*arma::inv(h_mat(tt, rho_e)) * Z);
      mu_r = Sigma_r_post * Z.t() * 1./(lambda_e2(i)*tau_e2)*arma::inv(h_mat(tt, rho_e)) *
        (y_mat.row(i).t() - arma::dot(x_mat.row(i), beta)*arma::ones(ni));
      b.row(i) = rmvn_cpp(1, mu_r, Sigma_r_post, 1, false).row(0);
    }
    // b = b_true_mat;
    // Rcout << "b: " << sum(b);
    
    /* ---- updating sigma_02 ---- */
    // rate = 1.;
    // for (arma::uword i = 0; i < n; i++) {
    //   Sigma_r = { {1., rho_r*std::sqrt(lambda_r2(i)*tau_r2)},
    //   {rho_r*std::sqrt(lambda_r2(i)*tau_r2), lambda_r2(i)*tau_r2} };
    //   Sigma_r = sigma_02 * Sigma_r;
    //   rate += 0.5 * (b.row(i) * arma::inv(Sigma_r) * b.row(i).t()).eval()(0);
    // }
    // sigma_02 = 1./R::rgamma(1.+n, 1./rate);
    flag_sampling = 0;
    do {
      sigma_02_new = R::rlnorm(std::log(sigma_02), mh_sig_sigma_02);
      flag_sampling++;
    } while (sigma_02_new > 50 && flag_sampling <= MAX_SAMPLE);
    if (flag_sampling > MAX_SAMPLE) {
      err_msg = "sigma.02 samplied " + std::to_string(MAX_SAMPLE) + " times. Aborted.\n";
      stop(err_msg);
    }
    mh_log_lr =
      (R::dlnorm(sigma_02, std::log(sigma_02_new), mh_sig_sigma_02, true) +
      R::dgamma(1./sigma_02_new, 1., 1., true)) -
      (R::dlnorm(sigma_02_new, std::log(sigma_02), mh_sig_sigma_02, true) +
      R::dgamma(1./sigma_02, 1., 1., true));
    for (arma::uword i = 0; i < n; i++) {
      Sigma_r = { {sigma_02, rho_r*std::sqrt(sigma_02*lambda_r2(i)*tau_r2)},
      {rho_r*std::sqrt(sigma_02*lambda_r2(i)*tau_r2), lambda_r2(i)*tau_r2} };
      Sigma_r_new = 
        { {sigma_02_new, rho_r*std::sqrt(sigma_02_new*lambda_r2(i)*tau_r2)},
        {rho_r*std::sqrt(sigma_02_new*lambda_r2(i)*tau_r2), lambda_r2(i)*tau_r2} };
      mh_log_lr +=
        dmvn_cpp(b.row(i), zero_vec, Sigma_r_new, true)(0) -
        dmvn_cpp(b.row(i), zero_vec, Sigma_r, true)(0);
    }
    if (R::runif(0,1) < std::min(1., std::exp(mh_log_lr))) {
      sigma_02 = sigma_02_new;
      acc_sigma_02++;
    }
    // Rcout << "sigma_02: " << sigma_02 << "\n";
    // sigma_02 = 6.5*6.5;
    
    /* ---- updating lambda.r2 ---- */
    for (int i=0; i<n; i++) {
      flag_sampling = 0;
      do {
        lambda_r2_new = R::rlnorm(std::log(lambda_r2[i]), mh_sig_lambda_r2);
        flag_sampling++;
      } while ((lambda_r2_new < 0.0001 || lambda_r2_new > 200) && 
        flag_sampling < MAX_SAMPLE);
      if (flag_sampling >= MAX_SAMPLE) {
        err_msg = "lambda.r2[" + std::to_string(i) + "] sampled " + 
          std::to_string(flag_sampling) + " times. Aborted\n";
        stop(err_msg);
      }
      
      Sigma_r = { {sigma_02, rho_r*std::sqrt(sigma_02*lambda_r2(i)*tau_r2)},
      {rho_r*std::sqrt(sigma_02*lambda_r2(i)*tau_r2), lambda_r2(i)*tau_r2} };
      Sigma_r_new = { {sigma_02, rho_r*std::sqrt(sigma_02*lambda_r2_new*tau_r2)},
      {rho_r*std::sqrt(sigma_02*lambda_r2_new*tau_r2), lambda_r2_new*tau_r2} };
      mh_log_lr =
        (R::dgamma(lambda_r2_new, alpha_r, 1./alpha_r, true) +
        R::dlnorm(lambda_r2[i], std::log(lambda_r2_new), mh_sig_lambda_r2, true) +
        dmvn_cpp(b.row(i), zero_vec, Sigma_r_new, true)[0]) -
        (R::dgamma(lambda_r2[i], alpha_r, 1./alpha_r, true) +
        R::dlnorm(lambda_r2_new, std::log(lambda_r2[i]), mh_sig_lambda_r2, true) +
        dmvn_cpp(b.row(i), zero_vec, Sigma_r, true)[0]);
      if (R::runif(0,1) < std::min(1.,std::exp(mh_log_lr))) {
        acc_lambda_r2(i)++;
        lambda_r2(i) = lambda_r2_new;
      }
    }
    // lambda_r2 = as<arma::colvec>(data_list["rand.eff.sd"]);
    // Rcout << "lambda.r2: " << sum(lambda_r2) << "\n";
    
    /* ---- Updating rho_r ---- */
    rho_r_new = R::runif(std::max(rho_r-mh_sig_rho_r, -1.),
                         std::min(rho_r+mh_sig_rho_r, 1.));
    mh_log_lr = 0.;
    // R::dbeta((rho_r_new+1)/2, 1,1, true)-
    // R::dbeta((rho_r+1)/2, 1,1, true);
    for (int i=0; i<n; i++) {
      Sigma_r = { {sigma_02, rho_r*std::sqrt(sigma_02*lambda_r2[i]*tau_r2)},
      {rho_r*std::sqrt(sigma_02*lambda_r2[i]*tau_r2), lambda_r2[i]*tau_r2} };
      Sigma_r_new = { {sigma_02, rho_r_new*std::sqrt(sigma_02*lambda_r2[i]*tau_r2)},
      {rho_r_new*std::sqrt(sigma_02*lambda_r2[i]*tau_r2), lambda_r2[i]*tau_r2} };
      mh_log_lr +=
        dmvn_cpp(b.row(i), zero_vec, Sigma_r_new, true)(0) -
        dmvn_cpp(b.row(i), zero_vec, Sigma_r, true)(0);
    }
    if (R::runif(0,1) < std::min(1., std::exp(mh_log_lr))) {
      acc_rho_r++;
      rho_r = rho_r_new;
    }
    
    // if (iter <= 2000) rho_r = -0.46;
    // Rcout << "rho.r: " << rho_r << "\n";
    
    /* ---- Updating alpha.r ---- */
    flag_sampling = 0;
    do {
      flag_sampling++;
      alpha_r_new = R::rlnorm(std::log(alpha_r), mh_sig_alpha_r);
    } while (alpha_r_new > 10. && flag_sampling <= MAX_SAMPLE);
    if (flag_sampling > MAX_SAMPLE) {
      err_msg = "alpha_r sampled " +
        std::to_string(flag_sampling) + " times. Aborted.\n";
      stop(err_msg);
    }
    
    mh_log_lr =
      (R::dlnorm(alpha_r, std::log(alpha_r_new), mh_sig_alpha_r, true) +
      R::dexp(alpha_r_new, 1., true) +
      // R::dgamma(alpha_r_new, 0.01, 100., true) +
      sum(dgamma(NumericVector(lambda_r2.begin(), lambda_r2.end()),
                 alpha_r_new, 1./alpha_r_new, true))) -
                   (R::dlnorm(alpha_r_new, std::log(alpha_r), mh_sig_alpha_r, true) +
                   R::dexp(alpha_r, 1., true) +
                   // R::dgamma(alpha_r, 0.01, 100., true) +
                   sum(dgamma(NumericVector(lambda_r2.begin(), lambda_r2.end()),
                              alpha_r, 1./alpha_r, true)));
    if (R::runif(0,1) < std::min(1., std::exp(mh_log_lr))) {
      acc_alpha_r++;
      alpha_r = alpha_r_new;
    }
    
    // Rcout << "alpha.r: " << alpha_r << "\n";
    
    /* ---- Updating tau_r2 ---- */
    flag_sampling = 0;
    do {
      tau_r2_new = R::rlnorm(std::log(tau_r2), mh_sig_tau_r2);
      flag_sampling++;
    } while ((tau_r2_new < 0.0001 || tau_r2_new > 50) && 
      flag_sampling < MAX_SAMPLE);
    if (flag_sampling >= MAX_SAMPLE) {
      err_msg = "tau.r2 sampled " + 
        std::to_string(flag_sampling) + " times. Aborted\n";
      stop(err_msg);
    }
    mh_log_lr = 
      (R::dlnorm(tau_r2, std::log(tau_r2_new), mh_sig_tau_r2, true) +
      R::dcauchy(std::sqrt(tau_r2_new), 0., std::sqrt(sigma2), true) -
      std::log(tau_r2_new)/2.) - // +log(2) will be cancelled
      (R::dlnorm(tau_r2_new, std::log(tau_r2), mh_sig_tau_r2, true) +
      R::dcauchy(std::sqrt(tau_r2), 0., std::sqrt(sigma2), true) -
      std::log(tau_r2)/2.);
    for (int i=0; i<n; i++) {
      Sigma_r = { {sigma_02, rho_r*std::sqrt(sigma_02*lambda_r2(i)*tau_r2)},
      {rho_r*std::sqrt(sigma_02*lambda_r2(i)*tau_r2), lambda_r2(i)*tau_r2} };
      Sigma_r_new = 
        { {sigma_02, rho_r*std::sqrt(sigma_02*lambda_r2(i)*tau_r2_new)},
           {rho_r*std::sqrt(sigma_02*lambda_r2(i)*tau_r2_new), lambda_r2(i)*tau_r2_new} };
      mh_log_lr +=
        (dmvn_cpp(b.row(i), zero_vec, Sigma_r_new, true)(0) -
        dmvn_cpp(b.row(i), zero_vec, Sigma_r, true)(0));
    }
    if (R::runif(0,1) < std::min(1., std::exp(mh_log_lr))) {
      acc_tau_r2++;
      tau_r2 = tau_r2_new;
    }
    // if (iter <= 2000) tau_r2 = 1.1 * 1.1;
    // Rcout << "tau.r2: " << tau_r2 << "\n";
    
    /* ---- Updating lambda_e2 ---- */
    h_inv = arma::inv(h_mat(tt,rho_e));
    for (int i=0; i<n; i++) {
      flag_sampling = 0;
      temp_vec = y_mat.row(i).t() - arma::dot(x_mat.row(i), beta)*arma::ones(ni) -
        Z*b.row(i).t();
      // Rcout << "1: " << alpha_e-ni/2 << " 2: " << 
      //   1./tau_e2*(temp_vec.t()*h_inv*temp_vec).eval()(0) <<
      //     " 3: " << 2.*alpha_e << "\n";
      do {
        lambda_e2(i) = 
          rgig_cpp(1,
                   alpha_e-ni/2,
                   1./tau_e2*(temp_vec.t()*h_inv*temp_vec).eval()(0),
                   2.*alpha_e)(0);
      } while ((lambda_e2(i) > 200 || lambda_e2(i) < 0.0001) &&
        flag_sampling < MAX_SAMPLE);
      if (flag_sampling >= MAX_SAMPLE) {
        err_msg = "lambda.e2[" + std::to_string(i) + "] sampled " +
          std::to_string(flag_sampling) + " times. Aborted.\n";
        stop(err_msg);
      }
    }
    // lambda_e2 = as<arma::colvec>(data_list["error.sd"]);
    // Rcout << "lambda.e2: " << sum(lambda_e2) << "\n";
    
    /* ---- Updating alpha_e ---- */
    flag_sampling = 0;
    do {
      flag_sampling++;
      alpha_e_new = R::rlnorm(std::log(alpha_e), mh_sig_alpha_e);
    } while (alpha_e_new > 10 && flag_sampling <= MAX_SAMPLE);
    if (flag_sampling > MAX_SAMPLE) {
      err_msg = "alpha_e sampled " +
        std::to_string(flag_sampling) + " times. Aborted.\n";
      stop(err_msg);
    }
    
    mh_log_lr =
      (R::dexp(alpha_e_new, 1., true) +
      // (R::dgamma(alpha_e_new, 0.01, 100., true) +
      R::dlnorm(alpha_e, std::log(alpha_e_new), mh_sig_alpha_e, true) +
      sum(dgamma(NumericVector(lambda_e2.begin(), lambda_e2.end()), 
                 alpha_e_new, 1./alpha_e_new, true))) -
                   (R::dexp(alpha_e, 1., true) +
                   // (R::dgamma(alpha_e, 0.01, 100., true) +
                   R::dlnorm(alpha_e_new, std::log(alpha_e), mh_sig_alpha_e, true) +
                   sum(dgamma(NumericVector(lambda_e2.begin(), lambda_e2.end()),
                              alpha_e, 1./alpha_e, true)));
    if (R::runif(0,1) < std::min(1., std::exp(mh_log_lr))) {
      acc_alpha_e++;
      alpha_e = alpha_e_new;
    }
    // if (iter <= 2000) alpha_e = 3.76;
    // Rcout << "alpha.e: " << alpha_e << "\n";
    
    /* ---- Updating tau_e2 ---- */
    flag_sampling = 0;
    do {
      tau_e2_new = R::rlnorm(std::log(tau_e2), mh_sig_tau_e2);
      flag_sampling++;
    } while ((tau_e2_new < 0.0001 || tau_e2_new > 50) &&
      flag_sampling < MAX_SAMPLE);
    if (flag_sampling >= MAX_SAMPLE) {
      err_msg = "tau.e2 sampled " +
        std::to_string(flag_sampling) + " times. Aborted\n";
      stop(err_msg);
    }
    mh_log_lr =
      (R::dlnorm(tau_e2, std::log(tau_e2_new), mh_sig_tau_e2, true) +
      R::dcauchy(std::sqrt(tau_e2_new), 0., std::sqrt(sigma2), true) -
      std::log(tau_e2_new)/2.) - // +log(2) will be cancelled
      (R::dlnorm(tau_e2_new, std::log(tau_e2), mh_sig_tau_e2, true) +
      R::dcauchy(std::sqrt(tau_e2), 0., std::sqrt(sigma2), true) -
      std::log(tau_e2)/2.);
    for (int i=0; i<n; i++) {
      Sigma_r = { {sigma_02, rho_r*std::sqrt(sigma_02*lambda_r2(i)*tau_r2)},
      {rho_r*std::sqrt(sigma_02*lambda_r2(i)*tau_r2), lambda_r2(i)*tau_r2} };
      mh_log_lr +=
        (dmvn_cpp(y_mat.row(i),
                  arma::dot(x_mat.row(i), beta)*arma::ones(ni).t(), 
                  Z*Sigma_r*Z.t() + lambda_e2(i)*tau_e2_new*h_mat(tt, rho_e),
                  true)[0]) -
                    (dmvn_cpp(y_mat.row(i),
                              arma::dot(x_mat.row(i), beta)*arma::ones(ni).t(), 
                              Z*Sigma_r*Z.t() + lambda_e2(i)*tau_e2*h_mat(tt, rho_e), 
                              true)[0]);
    }
    if (R::runif(0,1) < std::min(1., std::exp(mh_log_lr))) {
      acc_tau_e2++;
      tau_e2 = tau_e2_new;
    }
    // Rcout << "tau.e2: " << tau_e2 << "\n";
    
    /* ---- Updating rho_e ---- */
    rho_e_new = R::runif(std::max(rho_e-mh_sig_rho_e, -1.), 
                         std::min(rho_e+mh_sig_rho_e, 1.));
    mh_log_lr = 0.;
    for (int i=0; i<n; i++) {
      Sigma_r = { {sigma_02, rho_r*std::sqrt(sigma_02*lambda_r2(i)*tau_r2)},
      {rho_r*std::sqrt(sigma_02*lambda_r2(i)*tau_r2), lambda_r2(i)*tau_r2} };
      mh_log_lr +=
        dmvn_cpp(y_mat.row(i),
                 arma::dot(x_mat.row(i), beta)*arma::ones(ni).t(), 
                 Z*Sigma_r*Z.t() + lambda_e2(i)*tau_e2*h_mat(tt, rho_e_new), 
                 true)[0] -
                   dmvn_cpp(y_mat.row(i),
                            arma::dot(x_mat.row(i), beta)*arma::ones(ni).t(), 
                            Z*Sigma_r*Z.t() + lambda_e2(i)*tau_e2*h_mat(tt, rho_e), 
                            true)[0];
    }
    if (R::runif(0,1) < std::min(1., std::exp(mh_log_lr))) {
      acc_rho_e++;
      rho_e = rho_e_new;
    }
    // Rcout << "rho.e: " << rho_e << "\n";
    
    /* ---- updating sigma2 ---- */
    // fixed_mat = zero_mat_n_ni.each_col() + x_mat*beta;
    // // Rcout << "Scale:" << 1/2.*arma::accu(arma::pow(y_mat-fixed_mat-b*Z.t()-w_mat,2)) << std::endl;
    // // sigma2 = 1./R::rgamma(n*ni/2.-1.,
    // //                       1./(1/2.*arma::accu(arma::pow(y_mat-fixed_mat-b*Z.t()-
    // //                         w_mat, 2))));
    // flag_sampling = 0;
    // do {
    //   sigma2_new = R::rlnorm(std::log(sigma2), mh_sig_sigma2);
    //   flag_sampling++;
    // } while ((sigma2_new < 0.01 || sigma2_new > 50) && flag_sampling <= MAX_SAMPLE);
    // if (flag_sampling > MAX_SAMPLE) {
    //   err_msg = "sigma2 sampled " +
    //     std::to_string(MAX_SAMPLE) + " times. Aborted\n";
    //   stop(err_msg);
    // }
    // mh_log_lr =
    //   (R::dlnorm(sigma2, std::log(sigma2_new), mh_sig_sigma2, true) +
    //   R::dgamma(1./sigma2_new, 0.01, 100., true) +
    //   R::dcauchy(std::sqrt(tau_r2), 0.0, std::sqrt(sigma2_new), true) +
    //   R::dcauchy(std::sqrt(tau_e2), 0.0, std::sqrt(sigma2_new), true)) -
    //   (R::dlnorm(sigma2_new, std::log(sigma2), mh_sig_sigma2, true) +
    //   R::dgamma(1./sigma2, 0.001, 1000., true) +
    //   R::dcauchy(std::sqrt(tau_r2), 0.0, std::sqrt(sigma2), true) +
    //   R::dcauchy(std::sqrt(tau_e2), 0.0, std::sqrt(sigma2), true));
    // // mh_log_lr =
    // //   R::dlnorm(sigma2, std::log(sigma2_new), mh_sig_sigma2, true) -
    // //   R::dlnorm(sigma2_new, std::log(sigma2), mh_sig_sigma2, true);
    // // for (int i=0; i<n; i++) {
    // //   mh_log_lr +=
    // //     (dmvn_cpp(y_mat.row(i), (xi_mat*beta).t(),
    // //               Z*Sigma_r_new*Z.t() +
    // //                 lambda_s2(i)*tau_s2*sigma2_new*h_mat(tt, rho_s) +
    // //                 arma::diagmat(sigma2_new*arma::ones(ni)), true)[0]) -
    // //                 (dmvn_cpp(y_mat.row(i), (xi_mat*beta).t(),
    // //                           Z*Sigma_r*Z.t() +
    // //                             lambda_s2(i)*tau_s2*sigma2*h_mat(tt, rho_s) +
    // //                             arma::diagmat(sigma2*arma::ones(ni)), true)[0]);
    // // }
    // if (R::runif(0,1) < std::min(1., std::exp(mh_log_lr))) {
    //   acc_sigma2++;
    //   sigma2 = sigma2_new;
    // }
    sigma2 = 1.;
    
    // Rcout << "sigma2: " << sigma2;
    // sigma2 = 2.5;
    Sigma = arma::diagmat(sigma2*arma::ones(ni));
    Sigma_inv = arma::diagmat(1./sigma2*arma::ones(ni));
    
    /* ---- Saving parameters ---- */
    save_beta.row(iter) = beta.t();
    
    save_b.row(iter) = arma::vectorise(b).t();
    save_sigma_02(iter) = sigma_02;
    save_lambda_r2.row(iter) = lambda_r2.t();
    save_alpha_r(iter) = alpha_r;
    save_tau_r2(iter) = tau_r2;
    save_rho_r(iter)= rho_r;
    save_sigma_r2.row(iter) = lambda_r2.t() * tau_r2;
    
    save_lambda_e2.row(iter) = lambda_e2.t();
    save_alpha_e(iter) = alpha_e;
    save_tau_e2(iter) = tau_e2;
    save_rho_e(iter) = rho_e;
    save_sigma_e2.row(iter) = lambda_e2.t() * tau_e2;
    
    save_sigma2(iter) = sigma2;
    
    pb.increment();
  }
  
  return (
      List::create(
        Named("acc") = 
          List::create(Named("sigma.02") = acc_sigma_02/n_sim*100,
                       Named("lambda.r2") = acc_lambda_r2.t()/n_sim*100,
                       Named("rho.r") = acc_rho_r/n_sim*100,
                       Named("alpha.r") = acc_alpha_r/n_sim*100,
                       Named("tau.r2") = acc_tau_r2/n_sim*100,
                       Named("alpha.e") = acc_alpha_e/n_sim*100,
                       Named("tau.e2") = acc_tau_e2/n_sim*100,
                       Named("rho.e") = acc_rho_e/n_sim*100,
                       Named("sigma2") = acc_sigma2/n_sim*100),
                       Named("mcmc.df") = 
                         List::create(Named("beta") = save_beta,
                                      Named("b") = save_b,
                                      Named("sigma.02") = save_sigma_02,
                                      Named("lambda.r2") = save_lambda_r2,
                                      Named("alpha.r") = save_alpha_r,
                                      Named("tau.r2") = save_tau_r2,
                                      Named("rho.r") = save_rho_r,
                                      Named("sigma.r2") = save_sigma_r2,
                                      Named("lambda.e2") = save_lambda_e2,
                                      Named("alpha.e") = save_alpha_e,
                                      Named("tau.e2") = save_tau_e2,
                                      Named("rho.e") = save_rho_e,
                                      Named("sigma.e2") = save_sigma_e2,
                                      Named("sigma2") = save_sigma2)));
}


// [[Rcpp::export]]
SEXP m3_serial_sampler(List data, int n_sim, const int MAX_SAMPLE) {
  List data_list(data);
  arma::mat x_mat = as<arma::mat>(data_list["fixed.eff"]);
  arma::mat y_mat = as<arma::mat>(data_list["data"]);
  // arma::colvec lambda_s2 = arma::pow(as<arma::colvec>(data["serial.eff.sd"]), 2);
  const int p = x_mat.n_cols;
  const int n = x_mat.n_rows;
  const int ni = y_mat.n_cols;
  arma::colvec tt = arma::linspace(1,ni,ni);
  
  /* --- Initializations ---- */
  arma::colvec beta = as<arma::colvec>(runif(p,1,100));
  
  arma::mat w_mat = arma::zeros(n,ni);
  arma::colvec lambda_s2 = arma::ones(n);
  double mh_sig_lambda_s2 = 0.2;
  double alpha_s = 1.;
  double mh_sig_alpha_s = 0.15;
  double mu_alpha_s = 1.;
  double mh_sig_mu_alpha_s = 25.;
  double gamma_s = 1.;
  double rho_s = 0.;
  double mh_sig_rho_s = 0.1;
  double c = 1; double d = 1;
  double M_s = 10.;
  
  double sigma2 = 1.;
  double mh_sig_sigma2 = 0.5;
  
  arma::mat Sigma = arma::diagmat(sigma2*arma::ones(ni));
  arma::mat Sigma_inv = arma::diagmat(1/sigma2*arma::ones(ni));
  
  /* ----- Storing Parameters ----- */
  arma::mat save_beta = arma::zeros(n_sim, p);
  
  arma::mat save_w = arma::zeros(n_sim, n*ni);
  arma::mat save_lambda_s2 = arma::zeros(n_sim, n);
  arma::colvec save_alpha_s = arma::zeros(n_sim);
  arma::colvec save_mu_alpha_s = arma::zeros(n_sim);
  arma::colvec save_gamma_s = arma::zeros(n_sim);
  arma::colvec save_rho_s = arma::zeros(n_sim);
  arma::colvec save_M_s = arma::zeros(n_sim);
  
  arma::colvec save_sigma2 = arma::zeros(n_sim);
  
  arma::colvec acc_lambda_s2 = arma::zeros(n);
  double acc_alpha_s = 0.;
  double acc_mu_alpha_s = 0.;
  double acc_rho_s = 0.;
  double acc_sigma2 = 0.;
  
  /* ----------------------------- MCMC Sampling ----------------------------- */
  
  /* ---- Temporary variables ---- */
  arma::mat xi_mat = arma::mat(ni,p);
  arma::mat Sigma_beta(p,p);
  arma::mat Sigma_beta_inv(p,p);
  arma::colvec mu_beta(p);
  double mh_log_lr;
  arma::mat h_inv(ni,ni);
  arma::mat temp_mult(ni,ni);
  arma::colvec mu_w(ni);
  arma::mat Sigma_w(ni,ni);
  double lambda_s2_new;
  double alpha_s_new;
  double mu_alpha_s_new;
  double rho_s_new;
  arma::rowvec zero_vec_ni = arma::zeros(ni).t();
  arma::mat zero_mat_n_ni = arma::zeros(n,ni);
  arma::mat fixed_mat = arma::zeros(n,ni);
  int flag_sampling = 0;
  std::string err_msg;
  
  for (int iter=0; iter<n_sim; iter++) {
    
    /* ---- updating beta ---- */
    mu_beta = arma::zeros(p);
    Sigma_beta_inv = arma::zeros(p,p);
    for (int i=0; i<n; i++) {
      xi_mat = arma::zeros(ni,p);
      xi_mat.each_row() += x_mat.row(i);
      Sigma_beta_inv += (xi_mat.t() * xi_mat);
      mu_beta +=
        1/sigma2 * xi_mat.t() * (y_mat.row(i).t() - w_mat.row(i).t());
    }
    Sigma_beta = sigma2 * arma::inv(Sigma_beta_inv);
    mu_beta = Sigma_beta * mu_beta;
    // Rcout << "beta: " << iter;
    beta = rmvn_cpp(1, mu_beta, Sigma_beta, 1, false).row(0).t();
    // Rcout << "beta: " << beta;
    
    /* ---- Updating w ---- */
    h_inv = arma::inv(h_mat(tt,rho_s));
    for (int i=0; i<n; i++) {
      temp_mult = arma::inv(arma::diagmat(arma::ones(ni)) + 
        1./lambda_s2(i) * (Sigma * h_inv));
      mu_w = temp_mult * (y_mat.row(i).t() - 
        arma::dot(x_mat.row(i), beta)*arma::ones(ni));
      Sigma_w = arma::inv(Sigma_inv + 1./lambda_s2(i) * h_inv);
      w_mat.row(i) = rmvn_cpp(1, mu_w, Sigma_w, 1, false).row(0);
    }
    // Rcout << "w: " << arma::accu(w_mat);
    
    /* ---- Updating lambda_s2 ---- */
    h_inv = arma::inv(h_mat(tt,rho_s));
    for (int i=0; i<n; i++) {
      flag_sampling = 0;
      do {
        lambda_s2(i) = rgig_cpp(1,
                  alpha_s-ni/2,
                  (w_mat.row(i)*h_inv*w_mat.row(i).t()).eval()(0),
                  std::pow(gamma_s,-2))(0);
        flag_sampling++;
      } while ((lambda_s2(i) > 50 || lambda_s2(i) < 0.01) &&
        flag_sampling < MAX_SAMPLE);
      if (flag_sampling >= MAX_SAMPLE) {
        err_msg = "lambda_s2[" + std::to_string(i) + "] sampled " +
          std::to_string(flag_sampling) + " times. Aborted.\n";
        stop(err_msg);
      }
    }
    // flag_sampling = 0;
    // for (int i=0; i<n; i++) {
    //   do {
    //     lambda_s2_new = R::rlnorm(std::log(lambda_s2(i)), mh_sig_lambda_s2);
    //     flag_sampling++;
    //   } while ((lambda_s2_new < 0.01 || lambda_s2_new > 50) && 
    //     flag_sampling < MAX_SAMPLE);
    //   if (flag_sampling >= MAX_SAMPLE) {
    //     err_msg = "lambda.s2[" + std::to_string(i) + "] sampled " + 
    //       std::to_string(flag_sampling) + " times. Aborted\n";
    //     stop(err_msg);
    //   }
    //   mh_log_lr = 
    //     (R::dlnorm(lambda_s2(i), std::log(lambda_s2_new), mh_sig_lambda_s2, true) +
    //     dgengamma_cpp(lambda_s2_new, alpha_s, 2.*std::pow(gamma_s,2), 1./ni, true) +
    //     dmvn_cpp(w_mat.row(i), zero_vec_ni, lambda_s2_new*h_mat(tt,rho_s), true)(0)) -
    //     (R::dlnorm(lambda_s2_new, std::log(lambda_s2(i)), mh_sig_lambda_s2, true) +
    //     dgengamma_cpp(lambda_s2(i), alpha_s, 2.*std::pow(gamma_s,2), 1./ni, true) +
    //     dmvn_cpp(w_mat.row(i), zero_vec_ni, lambda_s2(i)*h_mat(tt,rho_s), true)(0));
    //   if (R::runif(0,1) < std::min(1., std::exp(mh_log_lr))) {
    //     acc_lambda_s2(i)++;
    //     lambda_s2(i) = lambda_s2_new;
    //   }
    // }
    // lambda_s2 = as<arma::colvec>(data_list["serial.eff.sd"]);
    // Rcout << "lambda.s2: " << sum(lambda_s2);
    
    /* ---- Updating alpha_s ---- */
    alpha_s_new = R::rlnorm(std::log(alpha_s), mh_sig_alpha_s);
    mh_log_lr =
      (R::dexp(alpha_s_new, mu_alpha_s, true) +
      sum(dgamma(NumericVector(lambda_s2.begin(), lambda_s2.end()),
                 alpha_s_new, (2.*std::pow(gamma_s,2)), true)) +
                   R::dlnorm(alpha_s, std::log(alpha_s_new), mh_sig_alpha_s, true) +
                   R::dgamma(std::pow(gamma_s,-2), 2., 1./(M_s/(2.*alpha_s_new)), true)) -
                   (R::dexp(alpha_s, mu_alpha_s, true) +
                   sum(dgamma(NumericVector(lambda_s2.begin(), lambda_s2.end()),
                              alpha_s, (2.*std::pow(gamma_s,2)), true)) +
                                R::dlnorm(alpha_s_new, std::log(alpha_s), mh_sig_alpha_s, true) +
                                R::dgamma(std::pow(gamma_s,-2), 2., 1./(M_s/(2.*alpha_s)), true));
    if (R::runif(0,1) < std::min(1., std::exp(mh_log_lr))) {
      acc_alpha_s++;
      alpha_s = alpha_s_new;
    }
    // alpha_s_new = R::rlnorm(std::log(alpha_s), mh_sig_alpha_s);
    // mh_log_lr =
    //   (R::dlnorm(alpha_s, std::log(alpha_s_new), mh_sig_alpha_s, true)+
    //   R::dexp(alpha_s_new, mu_alpha_s, true) +
    //   sum(dgengamma_vec_cpp(lambda_s2, alpha_s_new, 
    //                         2*std::pow(gamma_s,2), 1./ni, true)) +
    //                           R::dgamma(std::pow(gamma_s,-2), 2, 2.*alpha_s_new/M_s, true)) -
    //                           (R::dlnorm(alpha_s_new, std::log(alpha_s), mh_sig_alpha_s, true)+
    //                           R::dexp(alpha_s, mu_alpha_s, true) +
    //                           sum(dgengamma_vec_cpp(lambda_s2, alpha_s, 
    //                                                 2*std::pow(gamma_s,2), 1./ni, true)) +
    //                                                   R::dgamma(std::pow(gamma_s,-2), alpha_s, 2.*alpha_s/M_s, true));
    // if (R::runif(0,1) < std::min(1., std::exp(mh_log_lr))) {
    //   acc_alpha_s++;
    //   alpha_s = alpha_s_new;
    // }
    // Rcout << "alpha.s: " << alpha_s;
    
    /* ---- Updating mu_alpha_s ---- */
    mu_alpha_s_new = R::runif(std::max(0., mu_alpha_s-mh_sig_mu_alpha_s),
                              std::min(50., mu_alpha_s+mh_sig_mu_alpha_s));
    mh_log_lr =
      R::dexp(alpha_s, mu_alpha_s_new, true) -
      R::dexp(alpha_s, mu_alpha_s, true);
    if (R::runif(0,1) < std::min(1., std::exp(mh_log_lr))) {
      acc_mu_alpha_s++;
      mu_alpha_s = mu_alpha_s_new;
    }
    // Rcout << "mu.alpha.s: " << mu_alpha_s;
    
    /* ---- Updating gamma_s ---- */
    gamma_s = std::pow(R::rgamma(n*alpha_s + 2.,
                                 1./(M_s/(2.*alpha_s) + 
                                   0.5*arma::sum(lambda_s2))), 
                                   -0.5);
    // Rcout << "gamma.s: " << gamma_s;
    
    /* ---- Updating rho_s ---- */
    rho_s_new = R::runif(std::max(rho_s-mh_sig_rho_s, -1.), 
                         std::min(rho_s+mh_sig_rho_s, 1.));
    mh_log_lr = 0.;
    for (int i=0; i<n; i++) {
      mh_log_lr +=
        dmvn_cpp(w_mat.row(i), zero_vec_ni, lambda_s2(i)*h_mat(tt,rho_s_new), true)[0] -
        dmvn_cpp(w_mat.row(i), zero_vec_ni, lambda_s2(i)*h_mat(tt,rho_s), true)[0];
    }
    if (R::runif(0,1) < std::min(1., std::exp(mh_log_lr))) {
      acc_rho_s++;
      rho_s = rho_s_new;
    }
    // Rcout << "rho.s: " << rho_s;
    
    /* ---- updating M_s ---- */
    flag_sampling = 0;
    do {
      M_s = R::rgamma(3, 2.*alpha_s*std::pow(gamma_s,2));
      flag_sampling++;
    } while (M_s > 50 && flag_sampling < MAX_SAMPLE);
    if (flag_sampling >= MAX_SAMPLE) {
      err_msg = "M.s sampled " + std::to_string(flag_sampling) + "times. Aborted\n";
      stop(err_msg);
    }
    // Rcout << "M.s: " << M_s;
    
    /* ---- updating sigma2 ---- */
    fixed_mat = zero_mat_n_ni.each_col() + x_mat*beta;
    // Rcout << "Scale:" << 1/2.*arma::accu(arma::pow(y_mat-fixed_mat-b*Z.t()-w_mat,2)) << std::endl;
    sigma2 = 1./R::rgamma(n*ni/2.-1.,
                          1./(1/2.*arma::accu(arma::pow(y_mat-fixed_mat-
                            w_mat, 2))));
    // Rcout << "sigma2: " << sigma2;
    // sigma2 = 2.5;
    Sigma = arma::diagmat(sigma2*arma::ones(ni));
    Sigma_inv = arma::diagmat(1./sigma2*arma::ones(ni));
    
    /* ---- Saving parameters ---- */
    save_beta.row(iter) = beta.t();
    
    save_w.row(iter) = arma::vectorise(w_mat.t()).t();
    save_lambda_s2.row(iter) = lambda_s2.t();
    save_alpha_s(iter) = alpha_s;
    save_mu_alpha_s(iter) = mu_alpha_s;
    save_gamma_s(iter) = gamma_s;
    save_rho_s(iter) = rho_s;
    save_M_s(iter) = M_s;
    
    save_sigma2(iter) = sigma2;
  }
  
  return (
      List::create(
        Named("acc") = 
          List::create(Named("lambda.s2") = acc_lambda_s2.t()/n_sim*100,
                       Named("alpha.s") = acc_alpha_s/n_sim*100,
                       Named("mu.alpha.s") = acc_mu_alpha_s/n_sim*100,
                       Named("rho.s") = acc_rho_s/n_sim*100),
                       Named("mcmc.df") = 
                         List::create(Named("beta") = save_beta,
                                      Named("w") = save_w,
                                      Named("lambda.s2") = save_lambda_s2,
                                      Named("alpha.s") = save_alpha_s,
                                      Named("mu.alpha.s") = save_mu_alpha_s,
                                      Named("gamma.s") = save_gamma_s,
                                      Named("rho.s") = save_rho_s,
                                      Named("M.s") = save_M_s,
                                      Named("sigma2") = save_sigma2)));
}


double rho_den(double rho) {
  return (0);
}

// [[Rcpp::export]]
SEXP homogeneous_sampler1(List data, int n_sim, const int MAX_SAMPLE) {
  List data_list(data);
  arma::mat x_mat = as<arma::mat>(data_list["fixed.eff"]);
  arma::mat y_mat = as<arma::mat>(data_list["data"]);
  // arma::colvec lambda_s2 = arma::pow(as<arma::colvec>(data["serial.eff.sd"]), 2);
  const int p = x_mat.n_cols;
  const int n = x_mat.n_rows;
  const int ni = y_mat.n_cols;
  arma::colvec tt = arma::linspace(1,ni,ni);
  
  /* --- Initializations ---- */
  arma::colvec beta = as<arma::colvec>(runif(p,1,100));
  arma::colvec b = arma::zeros(n);
  double lambda_r2 = 1.;
  double mh_sig_lambda_r2 = 0.1;
  double c_r = 0.001; double d_r = 0.001;
  
  arma::mat w_mat = arma::zeros(n,ni);
  double lambda_s2 = 1.;
  double c_s = 0.001; double d_s = 0.001;
  double rho_s = 0.;
  double mh_sig_rho_s = 0.025;
  
  double sigma2 = 1.;
  double c = 0.001; double d = 0.001;
  
  arma::mat Sigma = arma::diagmat(sigma2*arma::ones(ni));
  arma::mat Sigma_inv = arma::diagmat(1/sigma2*arma::ones(ni));
  
  /* ----- Storing Parameters ----- */
  arma::mat save_beta = arma::zeros(n_sim, p);
  arma::mat save_b = arma::zeros(n_sim, n);
  arma::mat save_lambda_r2 = arma::zeros(n_sim);
  arma::mat save_w = arma::zeros(n_sim, n*ni);
  arma::mat save_lambda_s2 = arma::zeros(n_sim);
  arma::colvec save_rho_s = arma::zeros(n_sim);
  arma::colvec save_sigma2 = arma::zeros(n_sim);
  
  double acc_lambda_r2 = 0;
  double acc_rho_r = 0.;
  double acc_rho_s = 0.;
  
  /* ----------------------------- MCMC Sampling ----------------------------- */
  
  /* ---- Temporary variables ---- */
  arma::mat xi_mat = arma::mat(ni,p);
  arma::colvec Z = arma::ones(ni);
  arma::mat Sigma_beta(p,p);
  arma::mat Sigma_beta_inv(p,p);
  arma::colvec mu_beta(p);
  double mu_r;
  double lambda_r2_new, sigma_r;
  double mh_log_lr;
  // arma::rowvec zero_vec = arma::zeros(2).t();
  arma::mat h_inv(ni,ni);
  arma::mat temp_mult(ni,ni);
  arma::colvec mu_w(ni);
  arma::mat Sigma_w(ni,ni);
  double lambda_s2_new;
  double temp_rate;
  double rho_s_new;
  arma::rowvec zero_vec_ni = arma::zeros(ni).t();
  arma::mat zero_mat_n_ni = arma::zeros(n,ni);
  arma::mat fixed_mat = arma::zeros(n,ni);
  double sigma2_new;
  int flag_sampling = 0;
  std::string err_msg;
  
  Progress pb(n_sim, true);
  for (int iter=0; iter<n_sim; iter++) {
    if (Progress::check_abort()) {
      err_msg = "Aborted.\n";
      stop(err_msg);
    }
    
    /* ---- updating beta ---- */
    mu_beta = arma::zeros(p);
    Sigma_beta_inv = arma::zeros(p,p);
    for (int i=0; i<n; i++) {
      xi_mat = arma::zeros(ni,p);
      xi_mat.each_row() += x_mat.row(i);
      Sigma_beta_inv += (xi_mat.t() * xi_mat);
      mu_beta +=
        1./sigma2 * xi_mat.t() * (y_mat.row(i).t() - Z*b(i) - w_mat.row(i).t());
    }
    Sigma_beta = sigma2 * arma::inv(Sigma_beta_inv);
    mu_beta = Sigma_beta * mu_beta;
    // Rcout << "beta: " << iter;
    beta = rmvn_cpp(1, mu_beta, Sigma_beta, 1, false).row(0).t();
    // Rcout << "beta: " << beta;
    
    /* ---- updating b ---- */
    for (int i = 0; i<n; i++) {
      mu_r = 
        sum(y_mat.row(i) - 
        arma::dot(x_mat.row(i), beta)*arma::ones(ni).t() - 
        w_mat.row(i)) /
          (sigma2*(1./lambda_r2 + (double)ni/sigma2));
      sigma_r = std::sqrt(1./(1./lambda_r2 + (double)ni/sigma2));
      // Rcout << "mu_r: " << mu_r << " sigma_r: " << sigma_r << "\n";
      b(i) = R::rnorm(mu_r, sigma_r);
    }
    // Rcout << "b: " << sum(arma::pow(b,2));
    
    /* ---- updating lambda.r2 ---- */
    lambda_r2 = 1./R::rgamma(c_r + (double)n/2., 
                             1./(d_r + 0.5*arma::accu(arma::pow(b,2))));
    // lambda_r2 = as<arma::colvec>(data_list["rand.eff.sd"]);
    // Rcout << "lambda.r2: " << lambda_r2;
    
    /* ---- Updating w ---- */
    h_inv = arma::inv(h_mat(tt,rho_s));
    for (int i=0; i<n; i++) {
      temp_mult = arma::inv(arma::diagmat(arma::ones(ni)) + 1./lambda_s2 * (Sigma * h_inv));
      mu_w = temp_mult * 
        (y_mat.row(i).t() - (arma::dot(x_mat.row(i), beta)+b(i))*arma::ones(ni));
      Sigma_w = arma::inv(Sigma_inv + 1./lambda_s2 * h_inv);
      w_mat.row(i) = rmvn_cpp(1, mu_w, Sigma_w, 1, false).row(0);
    }
    // Rcout << "w: " << arma::accu(w_mat);
    
    /* ---- Updating lambda_s2 ---- */
    h_inv = arma::inv(h_mat(tt,rho_s));
    temp_rate = 0;
    for (int i=0; i<n; i++) {
      temp_rate += (w_mat.row(i) * h_inv * w_mat.row(i).t()).eval()(0);
    }
    lambda_s2 = 1./R::rgamma(c_s + n*ni/2., 1./(d_s + 1./2.*temp_rate));
    // lambda_s2 = as<arma::colvec>(data_list["serial.eff.sd"]);
    // Rcout << "lambda.s2: " << lambda_s2;
    
    /* ---- Updating rho_s ---- */
    rho_s_new = R::runif(std::max(rho_s-mh_sig_rho_s, -1.), 
                         std::min(rho_s+mh_sig_rho_s, 1.));
    mh_log_lr = 0.;
    for (int i=0; i<n; i++) {
      mh_log_lr +=
        dmvn_cpp(w_mat.row(i), zero_vec_ni, lambda_s2*h_mat(tt,rho_s_new), true)[0] -
        dmvn_cpp(w_mat.row(i), zero_vec_ni, lambda_s2*h_mat(tt,rho_s), true)[0];
    }
    if (R::runif(0,1) < std::min(1., std::exp(mh_log_lr))) {
      acc_rho_s++;
      rho_s = rho_s_new;
    }
    // Rcout << "rho.s: " << rho_s;
    
    /* ---- updating sigma2 ---- */
    fixed_mat = zero_mat_n_ni.each_col() + x_mat*beta;
    flag_sampling = 0;
    do {
      flag_sampling++;
      sigma2_new = 1./R::rgamma(c + n*ni/2.,
                                1./(d + 1./2.*arma::accu(arma::pow(y_mat-
                                  fixed_mat-
                                  b*Z.t()-
                                  w_mat, 
                                  2))));
    } while (sigma2_new < 0.01 & flag_sampling < MAX_SAMPLE);
    if (sigma2_new < 0.01) {
      err_msg = "sigma2 sampled " + std::to_string(flag_sampling) + " times. Aborted\n";
      stop(err_msg);
    } else {
      sigma2 = sigma2_new;
    }
    // Rcout << "sigma2: " << sigma2 << '\n';
    // sigma2 = 2.5;
    Sigma = arma::diagmat(sigma2*arma::ones(ni));
    Sigma_inv = arma::diagmat(1./sigma2*arma::ones(ni));
    
    /* ---- Saving parameters ---- */
    save_beta.row(iter) = beta.t();
    save_b.row(iter) = b.t();
    save_lambda_r2(iter) = lambda_r2;
    save_w.row(iter) = arma::vectorise(w_mat.t()).t();
    save_lambda_s2(iter) = lambda_s2;
    save_rho_s(iter) = rho_s;
    save_sigma2(iter) = sigma2;
    
    pb.increment();
  }
  
  return (
      List::create(
        Named("acc") = 
          List::create(Named("sigma.r2") = acc_lambda_r2/n_sim*100,
                       Named("rho.s") = acc_rho_s/n_sim*100),
                       Named("mcmc.df") = 
                         List::create(Named("beta") = save_beta,
                                      Named("b") = save_b,
                                      Named("lambda.r2") = save_lambda_r2,
                                      Named("w") = save_w,
                                      Named("lambda.s2") = save_lambda_s2,
                                      Named("rho.s") = save_rho_s,
                                      Named("sigma2") = save_sigma2)));
}

// [[Rcpp::export]]
SEXP homogeneous_sampler2(List data, int n_sim, const int MAX_SAMPLE) {
  List data_list(data);
  arma::mat x_mat = as<arma::mat>(data_list["fixed.eff"]);
  arma::mat y_mat = as<arma::mat>(data_list["data"]);
  // arma::colvec lambda_s2 = arma::pow(as<arma::colvec>(data["serial.eff.sd"]), 2);
  const int p = x_mat.n_cols;
  const int n = x_mat.n_rows;
  const int ni = y_mat.n_cols;
  arma::colvec tt = arma::linspace(1,ni,ni);
  
  /* --- Initializations ---- */
  arma::colvec beta = as<arma::colvec>(runif(p,1,100));
  arma::mat b = arma::zeros(n,2);
  double lambda_r2 = 1.;
  double mh_sig_lambda_r2 = 0.1;
  double c_r = 0.001; double d_r = 0.001;
  double rho_r = 0.;
  double mh_sig_rho_r = 0.1;
  
  arma::mat w_mat = arma::zeros(n,ni);
  double lambda_s2 = 1.;
  double c_s = 0.001; double d_s = 0.001;
  double rho_s = 0.;
  double mh_sig_rho_s = 0.025;
  
  double sigma2 = 1.;
  double c = 0.001; double d = 0.001;
  
  arma::mat Sigma = arma::diagmat(sigma2*arma::ones(ni));
  arma::mat Sigma_inv = arma::diagmat(1/sigma2*arma::ones(ni));
  
  /* ----- Storing Parameters ----- */
  arma::mat save_beta = arma::zeros(n_sim, p);
  arma::mat save_b = arma::zeros(n_sim, 2*n);
  arma::mat save_lambda_r2 = arma::zeros(n_sim);
  arma::colvec save_rho_r = arma::zeros(n_sim);
  
  arma::mat save_w = arma::zeros(n_sim, n*ni);
  arma::mat save_lambda_s2 = arma::zeros(n_sim);
  arma::colvec save_rho_s = arma::zeros(n_sim);
  
  arma::colvec save_sigma2 = arma::zeros(n_sim);
  
  double acc_lambda_r2 = 0;
  double acc_rho_r = 0.;
  double acc_rho_s = 0.;
  
  /* ----------------------------- MCMC Sampling ----------------------------- */
  
  /* ---- Temporary variables ---- */
  arma::mat xi_mat = arma::mat(ni,p);
  arma::mat Z = arma::ones(ni,2); Z.col(1) = tt;
  arma::mat Sigma_beta(p,p);
  arma::mat Sigma_beta_inv(p,p);
  arma::colvec mu_beta(p);
  arma::mat Sigma_r_prior(2,2);
  arma::mat Sigma_r_post(2,2);
  arma::colvec mu_r(2);
  double lambda_r2_new;
  arma::mat Sigma_r(2,2);
  arma::mat Sigma_r_new(2,2);
  double mh_log_lr;
  arma::rowvec zero_vec = arma::zeros(2).t();
  double rho_r_new;
  arma::mat h_inv(ni,ni);
  arma::mat temp_mult(ni,ni);
  arma::colvec mu_w(ni);
  arma::mat Sigma_w(ni,ni);
  double lambda_s2_new;
  double temp_rate;
  double rho_s_new;
  arma::rowvec zero_vec_ni = arma::zeros(ni).t();
  arma::mat zero_mat_n_ni = arma::zeros(n,ni);
  arma::mat fixed_mat = arma::zeros(n,ni);
  int flag_sampling = 0;
  std::string err_msg;
  
  Progress pb(n_sim, true);
  for (int iter=0; iter<n_sim; iter++) {
    if (Progress::check_abort()) {
      err_msg = "Aborted.\n";
      stop(err_msg);
    }
    
    /* ---- updating beta ---- */
    mu_beta = arma::zeros(p);
    Sigma_beta_inv = arma::zeros(p,p);
    for (int i=0; i<n; i++) {
      xi_mat = arma::zeros(ni,p);
      xi_mat.each_row() += x_mat.row(i);
      Sigma_beta_inv += (xi_mat.t() * xi_mat);
      mu_beta +=
        1/sigma2 * xi_mat.t() * (y_mat.row(i).t() - Z*b.row(i).t() - w_mat.row(i).t());
    }
    Sigma_beta = sigma2 * arma::inv(Sigma_beta_inv);
    mu_beta = Sigma_beta * mu_beta;
    // Rcout << "beta: " << iter;
    beta = rmvn_cpp(1, mu_beta, Sigma_beta, 1, false).row(0).t();
    // Rcout << "beta: " << beta;
    
    /* ---- updating b ---- */
    for (int i = 0; i<n; i++) {
      Sigma_r_prior = { {1., rho_r*std::sqrt(lambda_r2)},
      {rho_r*std::sqrt(lambda_r2), lambda_r2} };
      Sigma_r_post = arma::inv(arma::inv(Sigma_r_prior) + Z.t()*Sigma_inv*Z);
      mu_r = Sigma_r_post * Z.t() * Sigma_inv *
        (y_mat.row(i).t() - arma::dot(x_mat.row(i), beta)*arma::ones(ni) - w_mat.row(i).t());
      b.row(i) = rmvn_cpp(1, mu_r, Sigma_r_post, 1, false).row(0);
    }
    // Rcout << "b: " << sum(b);
    
    /* ---- updating lambda.r2 ---- */
    flag_sampling = 0;
    do {
      lambda_r2_new = R::rlnorm(std::log(lambda_r2), mh_sig_lambda_r2);
    } while ((lambda_r2_new < 0.01 || lambda_r2_new > 50) && flag_sampling <= MAX_SAMPLE);
    if (flag_sampling > MAX_SAMPLE) {
      err_msg = "lambda.r2 sampled " + std::to_string(flag_sampling) + " times. Aborted\n";
      stop(err_msg);
    }
    Sigma_r = { {1., rho_r*std::sqrt(lambda_r2)},
    {rho_r*std::sqrt(lambda_r2), lambda_r2} };
    Sigma_r_new = { {1., rho_r*std::sqrt(lambda_r2_new)},
    {rho_r*std::sqrt(lambda_r2_new), lambda_r2_new} };
    mh_log_lr = 
      (R::dgamma(1/lambda_r2_new, c_r, 1./d_r, true) +
      R::dlnorm(lambda_r2, std::log(lambda_r2_new), mh_sig_lambda_r2, true)) -
      (R::dgamma(1/lambda_r2, c_r, 1./d_r, true) +
      R::dlnorm(lambda_r2_new, std::log(lambda_r2), mh_sig_lambda_r2, true));
    for (int i=0; i<n; i++) {
      mh_log_lr += dmvn_cpp(b.row(i), zero_vec, Sigma_r_new, true)(0) -
        dmvn_cpp(b.row(i), zero_vec, Sigma_r, true)(0);
    }
    if (R::runif(0,1) < std::min(1., std::exp(mh_log_lr))) {
      acc_lambda_r2++;
      lambda_r2 = lambda_r2_new;
    }
    // lambda_r2 = as<arma::colvec>(data_list["rand.eff.sd"]);
    // Rcout << "lambda.r2: " << lambda_r2;
    
    /* ---- Updating rho_r ---- */
    rho_r_new = R::runif(std::max(rho_r-mh_sig_rho_r, -1.), std::min(rho_r+mh_sig_rho_r, 1.));
    mh_log_lr = 0.;
    // R::dbeta((rho_r_new+1)/2, 1,1, true)-
    // R::dbeta((rho_r+1)/2, 1,1, true);
    Sigma_r = { {1., rho_r*std::sqrt(lambda_r2)},
    {rho_r*std::sqrt(lambda_r2), lambda_r2} };
    Sigma_r_new = { {1., rho_r_new*std::sqrt(lambda_r2)},
    {rho_r_new*std::sqrt(lambda_r2), lambda_r2} };
    for (int i=0; i<n; i++) {
      mh_log_lr += (dmvn_cpp(b.row(i), zero_vec, Sigma_r_new, true)(0) -
        dmvn_cpp(b.row(i), zero_vec, Sigma_r, true)(0));
    }
    if (R::runif(0,1) < std::min(1., std::exp(mh_log_lr))) {
      acc_rho_r++;
      rho_r= rho_r_new;
    }
    // using slice sampler
    
    
    // Rcout << "rho.r: " << rho_r;
    
    /* ---- Updating w ---- */
    h_inv = arma::inv(h_mat(tt,rho_s));
    for (int i=0; i<n; i++) {
      temp_mult = arma::inv(arma::diagmat(arma::ones(ni)) + 1./lambda_s2 * (Sigma * h_inv));
      mu_w = temp_mult * (y_mat.row(i).t() - 
        arma::dot(x_mat.row(i), beta)*arma::ones(ni) - Z*b.row(i).t());
      Sigma_w = arma::inv(Sigma_inv + 1./lambda_s2 * h_inv);
      w_mat.row(i) = rmvn_cpp(1, mu_w, Sigma_w, 1, false).row(0);
    }
    // Rcout << "w: " << arma::accu(w_mat);
    
    /* ---- Updating lambda_s2 ---- */
    h_inv = arma::inv(h_mat(tt,rho_s));
    temp_rate = 0;
    for (int i=0; i<n; i++) {
      temp_rate += (w_mat.row(i) * h_inv * w_mat.row(i).t()).eval()(0);
    }
    flag_sampling = 0;
    do {
      lambda_s2 = 1./R::rgamma(c_s + n*ni/2., 1./(d_s + 1./2.*temp_rate));
      flag_sampling++;
    } while ((lambda_s2 < 0.01 || lambda_s2 > 50) && flag_sampling <= MAX_SAMPLE);
    if (flag_sampling > MAX_SAMPLE) {
      err_msg = "lambda.s2 sampled " + std::to_string(flag_sampling) + " times. Aborted\n";
      stop(err_msg);
    }
    // lambda_s2 = as<arma::colvec>(data_list["serial.eff.sd"]);
    // Rcout << "lambda.s2: " << lambda_s2;
    
    /* ---- Updating rho_s ---- */
    rho_s_new = R::runif(std::max(rho_s-mh_sig_rho_s, -1.), std::min(rho_s+mh_sig_rho_s, 1.));
    mh_log_lr = 0.;
    for (int i=0; i<n; i++) {
      mh_log_lr +=
        dmvn_cpp(w_mat.row(i), zero_vec_ni, lambda_s2*h_mat(tt,rho_s_new), true)[0] -
        dmvn_cpp(w_mat.row(i), zero_vec_ni, lambda_s2*h_mat(tt,rho_s), true)[0];
    }
    if (R::runif(0,1) < std::min(1., std::exp(mh_log_lr))) {
      acc_rho_s++;
      rho_s = rho_s_new;
    }
    // Rcout << "rho.s: " << rho_s;
    
    /* ---- updating sigma2 ---- */
    fixed_mat = zero_mat_n_ni.each_col() + x_mat*beta;
    // Rcout << "Scale:" << 1/2.*arma::accu(arma::pow(y_mat-fixed_mat-b*Z.t()-w_mat,2)) << std::endl;
    flag_sampling = 0;
    do {
      sigma2 = 1./R::rgamma(c + n*ni/2.,
                            1./(d + 1./2.*arma::accu(arma::pow(y_mat-fixed_mat-b*Z.t()-w_mat, 2))));
    } while ((sigma2 < 0.01 || sigma2 > 50) && flag_sampling <= MAX_SAMPLE);
    if (flag_sampling > MAX_SAMPLE) {
      err_msg = "sigma2 sampled " + std::to_string(flag_sampling) + " times. Aborted\n";
      stop(err_msg);
    }
    // Rcout << "sigma2: " << sigma2 << '\n';
    // sigma2 = 2.5;
    Sigma = arma::diagmat(sigma2*arma::ones(ni));
    Sigma_inv = arma::diagmat(1./sigma2*arma::ones(ni));
    
    /* ---- Saving parameters ---- */
    save_beta.row(iter) = beta.t();
    save_b.row(iter) = arma::vectorise(b).t();
    save_lambda_r2(iter) = lambda_r2;
    save_rho_r(iter)= rho_r;
    save_w.row(iter) = arma::vectorise(w_mat.t()).t();
    save_lambda_s2(iter) = lambda_s2;
    save_rho_s(iter) = rho_s;
    save_sigma2(iter) = sigma2;
    
    pb.increment();
  }
  
  return (
      List::create(
        Named("acc") = List::create(Named("sigma.r2") = acc_lambda_r2/n_sim*100,
              Named("rho.r") = acc_rho_r/n_sim*100,
              Named("rho.s") = acc_rho_s/n_sim*100),
              Named("mcmc.df") = List::create(Named("beta") = save_beta,
                    Named("b") = save_b,
                    Named("lambda.r2") = save_lambda_r2,
                    Named("rho.r") = save_rho_r,
                    Named("w") = save_w,
                    Named("lambda.s2") = save_lambda_s2,
                    Named("rho.s") = save_rho_s,
                    Named("sigma2") = save_sigma2)));
}


// [[Rcpp::export]]
double test(List data) {
  List data_list(data);
  arma::mat x_mat = as<arma::mat>(data_list["fixed.eff"]);
  arma::mat y_mat = as<arma::mat>(data_list["data"]);
  int p = x_mat.n_cols;
  int n = x_mat.n_rows;
  int ni = y_mat.n_cols;
  arma::colvec tt = arma::linspace(1,ni,ni);
  arma::mat b = arma::zeros(n,2);
  arma::mat xi_mat(ni,p);
  arma::mat w_mat = arma::zeros(n,ni);
  double sigma2 = 1;
  arma::mat Z = arma::ones(ni,2); Z.col(1) = tt;
  
  double rho_r = 0.5;
  arma::colvec lambda_r2 = arma::ones(n);
  arma::mat Sigma_inv = arma::diagmat(1./sigma2 * arma::ones(ni));
  arma::mat Sigma = arma::diagmat(sigma2 * arma::ones(ni));
  
  arma::colvec beta = {1,2,3};
  double alpha_s_new;
  double mh_sig_alpha_s = 0.2;
  double M_s = 10;
  arma::mat Sigma_r_new(2,2);
  arma::mat Sigma_r(2,2);
  double mh_log_lr;
  double alpha_r = 1;
  double gamma_r = 1;
  arma::rowvec zero_vec = arma::zeros(2).t();
  arma::mat h_inv(ni,ni);
  double rho_s = 0.5;
  arma::mat temp_mult(ni,ni);
  // arma::colvec lambda_s2 = arma::ones(n);
  arma::colvec mu_w(ni);
  arma::mat Sigma_w(ni,ni);
  double alpha_s = ni;
  double gamma_s = 1;
  arma::mat zero_mat_n_ni = arma::zeros(n,ni);
  arma::mat fixed_mat(n,ni);
  
  fixed_mat = zero_mat_n_ni.each_col() + x_mat*beta;
  sigma2 = 1./R::rgamma(n*ni/2.-1.,
                        1./(1/2.*arma::accu(arma::pow(y_mat-fixed_mat-b*Z.t()-w_mat, 2))));
  
  // for (int i=0; i<n; i++) {
  //   h_inv = arma::inv(h_mat(tt,rho_s));
  //   temp_mult = arma::inv(arma::diagmat(arma::ones(ni)) + 1/lambda_s2(i) * Sigma * h_inv);
  //   mu_w = temp_mult * (y_mat.row(i).t() - 
  //     arma::dot(x_mat.row(i), beta)*arma::ones(ni) -
  //     Z*b.row(i).t());
  //   Sigma_w = arma::inv(Sigma_inv + 1./lambda_s2(i) * h_inv);
  //   w_mat.row(i) = rmvn_cpp(1, mu_w, Sigma_w, 1, false).row(0);
  // }
  arma::colvec lambda_s2 = as<arma::colvec>(data_list["serial.eff.sd"]);
  return(sum(dgamma(NumericVector(lambda_s2.begin(), lambda_s2.end()), 
                    2., 1./2., true)));
}

double f(double x) {
  return (std::exp(-x*x/2));
}

// [[Rcpp::export]]
arma::colvec slice_sampler(double x_init, 
                           double unit_size, int len_slice, int n) {
  arma::colvec x(n);
  double x0, x1, y, u, L, L1, R, R1, v;
  int J, K;
  x(0) = x_init;
  for (int i=1; i<n; i++) {
    x0 = x(i-1);
    // finding y
    y = R::runif(0, f(x0));
    // stepping out
    u = R::runif(0,1);
    L = x0 - unit_size*u;
    R = L + unit_size;
    v = R::runif(0,1);
    J = std::floor(len_slice*v);
    K = (len_slice - 1) - J;
    
    while (J>0 && y < f(L)) { L = L - unit_size; J--; }
    while (K>0 && y < f(R)) { R = R + unit_size; J++; }
    
    //shrinkage
    L1 = L; R1 = R;
    while (true) {
      u = R::runif(0,1);
      x1 = L1 + u*(R1-L1);
      if (y < f(x1)) break;
      if (x1 < x0) { L1 = x1; } 
      else { R1 = x1; }
    }
    x(i) = x1;
  }
  return (x);
}


























