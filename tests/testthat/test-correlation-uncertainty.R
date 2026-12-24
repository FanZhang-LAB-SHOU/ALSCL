# The logit estimate and SE in the first test approximate those from
# whiting_example (2005-2024) under the positive correlation range. A small
# gradient and a positive definite Hessian do not make this SE usable.
correlation_fit <- function(x, se, range = "positive") {
  par <- c(mean_log_R = 5, logit_log_R = x, logit_log_F_y = 1)
  covariance <- diag(c(.01, se^2, .04))
  dimnames(covariance) <- list(names(par), names(par))
  fit <- list(opt = list(par = par, objective = 330), vcov = covariance,
    structure = list(correlation_range = range), model_type = "ALSCL",
    year = 2005:2024, F_structure = "group_year", convergence_code = 0L,
    max_abs_gradient = 3e-8, pdHess = TRUE, bound_hit = FALSE)
  fit$diagnostics <- ALSCL:::.acl_fit_diagnostics(fit)
  class(fit) <- c("alscl_fit", "list")
  fit
}

test_that("a correlation at an endpoint cannot report a spurious small SE", {
  fit <- correlation_fit(-20.56, 15804)
  d <- fit$diagnostics
  expect_true(d$natural_boundary)
  expect_false(d$numerical_ok)
  expect_length(d$wide_correlation_intervals, 0L)
  expect_match(d$advice, "standard error and Wald interval are unreliable", fixed = TRUE)
  expect_match(d$advice, "if negative correlations are plausible", fixed = TRUE)
  expect_identical(d$limit_parameters$parameter, "logit_log_R")
  raw <- extract_parameters(fit, "internal")
  expect_equal(raw$estimate, unname(fit$opt$par))
  for (tab in list(raw, extract_parameters(fit), summary(fit)$parameters)) {
    expect_false(any(tab$numerical_ok))
    expect_true(all(is.na(tab[2, c("std_error", "conf_low", "conf_high")])))
    expect_true(all(is.finite(tab$std_error[-2L])))
  }
  expect_equal(vcov(fit)["logit_log_R", "logit_log_R"], 15804^2)
  # Keep the guard on an old fit without stored diagnostics.
  fit$diagnostics <- NULL
  expect_true(is.na(extract_parameters(fit)$std_error[2]))
  expect_false(summary(fit)$diagnostics$numerical_ok)
})

test_that("an interior estimate with a full-range Wald interval is a separate finding", {
  for (range in c("positive", "symmetric")) {
    fit <- correlation_fit(0, 8, range)
    # A saved covariance matrix can have the parameter names in a different order.
    fit$vcov <- fit$vcov[c(2, 3, 1), c(2, 3, 1)]
    d <- fit$diagnostics <- ALSCL:::.acl_fit_diagnostics(fit)
    expect_false(d$natural_boundary)
    expect_false(d$at_limit)
    expect_false(d$numerical_ok)
    expect_identical(d$wide_correlation_intervals, "logit_log_R")
    expect_match(d$issues, "spans both practical correlation limits", fixed = TRUE)
    tab <- extract_parameters(fit, "internal", conf_level = .5)
    expect_equal(tab$std_error, c(.1, NA_real_, .2))
    expect_true(is.na(tab$conf_low[2]) && is.na(tab$conf_high[2]))
    expect_false(any(tab$numerical_ok))
    # Reaching only one practical limit is not a full-range interval.
    one <- correlation_fit(2, 8, range)
    expect_true(one$diagnostics$numerical_ok)
    expect_equal(extract_parameters(one, "internal")$std_error[2], 8)
  }
})

test_that("symmetric correlations can include zero and either endpoint is screened", {
  fit <- correlation_fit(0, .6, "symmetric")
  expect_true(fit$diagnostics$numerical_ok)
  tab <- extract_parameters(fit)
  expect_equal(tab$estimate[2], 0)
  expect_equal(tab$std_error[2], .3)
  expect_equal(tab$conf_high[2], -tab$conf_low[2])
  for (x in c(-11, 11)) {
    end <- correlation_fit(x, .5, "symmetric")
    expect_true(end$diagnostics$natural_boundary)
    expect_true(is.na(extract_parameters(end)$std_error[2]))
  }
})

test_that("a stored verdict predating the wide-correlation check cannot bypass it", {
  f <- correlation_fit(0, 8, "symmetric")
  # Reconstruct the stored diagnostics of a pre-screen release.
  f$diagnostics <- correlation_fit(0, .5, "symmetric")$diagnostics
  f$diagnostics$wide_correlation_intervals <- NULL
  expect_true(f$diagnostics$numerical_ok)
  expect_false(ALSCL:::.acl_source_screen(f))
  expect_false(ALSCL:::.acl_fit_status(f)$numerical_ok)
  expect_false(summary(f)$diagnostics$numerical_ok)
  expect_match(summary(f)$diagnostics$issues, "both practical correlation limits")
  expect_false(any(extract_parameters(f)$numerical_ok))
  expect_error(extract_parameters(f, mean_log_R_ci = "profile"), "convergence diagnostics")
  expect_error(extract_parameters(f, mean_log_R_ci = "bootstrap"), "convergence diagnostics")
  f$vcov[2L, 2L] <- .25
  expect_true(ALSCL:::.acl_source_screen(f))
  f$diagnostics$numerical_ok <- FALSE
  expect_false(ALSCL:::.acl_source_screen(f))
})
