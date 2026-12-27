# The likelihoods of Zhang and Cadigan (2022, doi 10.1111/faf.12673), written
# in R from the equations of the paper and compared with the compiled models.

# Negative log-density of a multivariate normal vector with mean 0.
pe_mvn <- function(x, covariance) {
  U <- chol(covariance)
  sum(log(diag(U))) + sum(backsolve(U, x, transpose = TRUE)^2) / 2 + length(x) / 2 * log(2 * pi)
}

# AR(1) covariance from the standard deviation of the innovations, which is the
# sigma of the paper (equation 7 and text after equation 8).
pe_ar1 <- function(sigma, phi, n) sigma^2 / (1 - phi^2) * phi^abs(outer(seq_len(n), seq_len(n), "-"))

# Probabilities of the length bins for normal lengths. The first bin has no
# lower and the last bin no upper bound (section 2.1 and Table 2). Above the
# mean the upper tails are subtracted, because the lower ones round to 1.
pe_bins <- function(border, mean, sd) {
  lower <- c(-Inf, border); upper <- c(border, Inf)
  ifelse(lower > mean, pnorm(lower, mean, sd, lower.tail = FALSE) - pnorm(upper, mean, sd, lower.tail = FALSE),
         pnorm(upper, mean, sd) - pnorm(lower, mean, sd))
}

# Numbers, length distributions and joint negative log-likelihood. `p` holds
# the parameters on the scale of the paper, `d` the data of the package.
pe_model <- function(model, p, d, independent) {
  L <- d$L; A <- d$A; Y <- d$Y
  # Length at age: equation 10 and, for the recruits, equation 9.
  mean_length <- p$Linf * (1 - exp(-p$k * (d$age - p$a0)))
  pla <- vapply(mean_length, function(m) pe_bins(d$len_border, m, m * p$cv_init), numeric(L))
  r <- p$r * exp(p$eps_r)
  # First time step, equation 11. The default of the package adds the
  # deviations up over the ages after the first one.
  eps <- if (independent) p$eps_a else cumsum(c(0, p$eps_a))
  first <- r[1] * exp(-p$Zinit * (seq_len(A) - 1)) * exp(eps)
  Fm <- p$mu_F * exp(p$dev_F)
  survival <- exp(-(Fm + d$M))
  if (model == "ALSCL") {
    # Growth transition matrix, equations 3, 5 and 6. The paper gives no values
    # of l50 and l95 and no rule for time steps shorter than a year; both are
    # those of the package. Fish do not shrink: they stay in their bin.
    G <- vapply(seq_len(L), function(j) {
      x <- d$len_mid[j]
      l50 <- .5 * p$Linf; l95 <- .05 * p$Linf
      increment <- d$growth_step * (1 - exp(-p$k)) * p$Linf / (1 + exp(-log(19) * (x - l50) / (l95 - l50)))
      to <- pe_bins(d$len_border, x + increment, increment * p$cv_inc)
      c(rep(0, j - 1L), sum(to[seq_len(j)]), to[seq_len(L) > j])
    }, numeric(L))
    n <- array(0, c(L, A, Y))
    n[, , 1] <- pla * rep(first, each = L)
    for (t in 2:Y) {
      n[, 1, t] <- r[t] * pla[, 1]                                             # equation 9
      for (a in seq_len(A)[-c(1L, A)])
        n[, a, t] <- G %*% (n[, a - 1, t - 1] * survival[, t - 1])             # equation 1
      n[, A, t] <- G %*% (n[, A - 1, t - 1] * survival[, t - 1] +
                            n[, A, t - 1] * survival[, t - 1])                 # equation 2
    }
    at_length <- apply(n, c(1, 3), sum)
  } else {
    # Appendix S1B.
    G <- NULL
    n <- matrix(0, A, Y)
    n[, 1] <- first
    for (t in 2:Y) {
      alive <- n[, t - 1] * survival[, t - 1]
      n[, t] <- c(r[t], alive[seq_len(A - 2L)], alive[A - 1L] + alive[A])
    }
    at_length <- pla %*% n
  }
  # Equation 7 and its form by age, equation 8, equation 11 and equation 12.
  groups <- nrow(p$dev_F)
  nll <- pe_mvn(as.vector(p$dev_F), p$sigma_F^2 * kronecker(pe_ar1(1, p$phi_T, Y), pe_ar1(1, p$phi_S, groups))) +
    pe_mvn(p$eps_r, pe_ar1(p$sigma_r, p$phi_r, Y)) -
    sum(dnorm(p$eps_a, 0, p$sigma_init, log = TRUE)) -
    sum(dnorm(d$logN_at_len, d$log_q + log(at_length), p$sigma_I, log = TRUE)[d$na_matrix > 0])
  list(nll = nll, n = n, at_length = at_length, pla = pla, G = G)
}

# The parameters of the package on the scale of the paper. The package has the
# standard deviations of the F and recruitment deviations themselves, the paper
# those of their innovations.
pe_parameters <- function(model, p) {
  F_name <- if (model == "ALSCL") c("log_sigma_log_F", "logit_log_F_l") else c("log_std_log_F", "logit_log_F_a")
  pick <- function(...) p[[intersect(c(...), names(p))]]
  phi_T <- plogis(p$logit_log_F_y); phi_S <- plogis(p[[F_name[2L]]]); phi_r <- plogis(p$logit_log_R)
  list(Linf = exp(p$log_Linf), k = exp(p$log_vbk), a0 = if (model == "ALSCL") exp(p$log_t0) else p$t0,
       cv_init = exp(p$log_cv_len), cv_inc = if (model == "ALSCL") exp(p$log_cv_grow),
       Zinit = exp(p$log_init_Z), r = exp(p$mean_log_R), eps_r = p$dev_log_R, phi_r = phi_r,
       sigma_r = exp(pick("log_sigma_log_R", "log_std_log_R")) * sqrt(1 - phi_r^2),
       mu_F = exp(p$mean_log_F), dev_F = p$dev_log_F, phi_T = phi_T, phi_S = phi_S,
       sigma_F = exp(p[[F_name[1L]]]) * sqrt((1 - phi_S^2) * (1 - phi_T^2)),
       eps_a = p$dev_log_N0, sigma_init = exp(pick("log_sigma_log_N0", "log_std_log_N0")),
       sigma_I = exp(pick("log_sigma_index", "log_std_index")))
}

test_that("both models have the likelihood of Zhang and Cadigan (2022)", {
  skip_on_cran()
  withr::local_seed(2022)
  for (model in c("ACL", "ALSCL")) for (step in c(1, .25)) for (independent in c(TRUE, FALSE)) {
    f <- fixture_frames()
    f$nage <- if (step < 1) 20 else 6
    f$data.CatL[2, 3] <- NA_real_
    f$growth_step <- step
    if (step < 1) for (i in 1:3) names(f[[i]])[-1L] <- as.character(2000 + 0:4 * step)
    if (independent) f$structure <- list(initial_deviations = "independent")
    setup <- .acl_model_setup(model, do.call(.acl_prepare_data, f))
    # Every parameter and random effect away from its starting value.
    p <- lapply(setup$parameters, function(x) { x[] <- x + rnorm(length(x), sd = .15); x })
    expected <- pe_model(model, pe_parameters(model, p), setup$data, independent)
    for (library in c("CppAD", "TMBad")) for (by_length in 0:(model == "ALSCL")) {
      d <- setup$data
      if (by_length) d$index_by_length <- 1L
      obj <- TMB::MakeADFun(d, p, DLL = .acl_compile(model, library)$dll_name, silent = TRUE)
      report <- obj$report(obj$par)
      expect_equal(as.numeric(obj$fn(obj$par)), expected$nll, tolerance = 1e-10)
      expect_equal(unname(report$pla), unname(expected$pla), tolerance = 1e-10)
      expect_equal(unname(report$NL), unname(expected$at_length), tolerance = 1e-10)
      expect_equal(unname(if (model == "ALSCL") report$NLA else report[["NA"]]), unname(expected$n), tolerance = 1e-10)
      if (model == "ALSCL") expect_equal(unname(report$G), unname(expected$G), tolerance = 1e-10)
    }
  }
})
