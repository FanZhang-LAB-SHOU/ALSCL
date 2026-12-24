# A known profile in SE units. The model refits in the last tests check the
# same public API against the actual survey and optimizer settings.
profile_case_256 <- function() {
  par <- c(mean_log_R = 5, logit_log_R = 0)
  cov <- diag(c(1, .04))
  dimnames(cov) <- list(names(par), names(par))
  list(opt = list(par = par, objective = 10), vcov = cov,
    year = 2000:2007, observations = matrix(1, 2L, 8L),
    convergence_code = 0L, max_abs_gradient = 0, pdHess = TRUE,
    bound_hit = FALSE, model_type = "ACL",
    par_low_up = cbind(lower = c(mean_log_R = -1000, logit_log_R = -20), upper = 1000))
}

test_that("both profile endpoints are evaluated beyond 10 SE and inverted on the log scale", {
  withr::local_options(list(ALSCL.profile_method = "auto", ALSCL.delta_method = "exact"))
  fit <- profile_case_256()
  cutoff <- ALSCL:::.acl_recruitment_profile_cutoff(8L, .95)
  evaluated <- numeric()
  rechecked <- numeric()
  local_mocked_bindings(profile_model = function(fit, parameter, values, scale, ncores) {
    if (ALSCL:::.acl_se_level() == "full") rechecked <<- c(rechecked, values)
    else evaluated <<- c(evaluated, values)
    k <- (values - 5) / ifelse(values < 5, 10.72, 11.17)
    list(grid = data.frame(internal_value = values, delta_nll = cutoff^2 * k^4 / 2,
                           numerical_ok = TRUE, error = NA))
  })
  expect_no_warning(z <- extract_parameters(fit, "internal", mean_log_R_ci = "profile"))
  e <- attr(z, "profile_endpoints")
  ends <- c(z$conf_low[1], z$conf_high[1])
  expect_equal(ends, 5 + c(-10.72, 11.17), tolerance = 1e-6)
  expect_identical(e$side, c("lower", "upper"))
  expect_identical(e$status, c("verified", "verified"))
  expect_identical(e$internal_value, ends)
  expect_true(all(ends %in% evaluated))
  expect_false(anyDuplicated(evaluated) > 0L)
  expect_identical(sort(rechecked), sort(ends))
  expect_lt(max(e$cutoff_error), 1e-7)
  expect_equal(e$r, c(cutoff, -cutoff), tolerance = 1e-7)
})

test_that("the profile expands only the missing side and distinguishes limits from crossings", {
  fit <- profile_case_256()
  local_mocked_bindings(profile_model = function(fit, parameter, values, scale, ncores) {
    d <- ifelse(values < 5, (values - 5)^2 / 2, 0)
    list(grid = data.frame(internal_value = values, delta_nll = d,
                           numerical_ok = TRUE, error = NA))
  })
  profile <- function() extract_parameters(fit, "internal", mean_log_R_ci = "profile")
  expect_warning(z <- profile(), "upper side")
  expect_equal(z$conf_low[1L], 5 - attr(z, "cutoff"))
  expect_identical(z$conf_high[1L], Inf)
  expect_identical(attr(z, "profile_endpoints")$status, c("verified", "search_limit"))
  expect_equal(range(attr(z, "profile")$value), 5 + c(-10, 320))
  fit$par_low_up["mean_log_R", "upper"] <- 17
  expect_warning(z <- profile(), "upper side")
  expect_identical(attr(z, "profile_endpoints")$status, c("verified", "parameter_bound"))
  expect_identical(max(attr(z, "profile")$value), 17)
})

test_that("a failed or discontinuous profile cannot provide a validated numerical endpoint", {
  fit <- profile_case_256()
  shape <- "failed"
  local_mocked_bindings(profile_model = function(fit, parameter, values, scale, ncores) {
    d <- (values - 5)^2 / 2
    if (shape == "jump") d[values >= 7] <- d[values >= 7] + 5
    if (shape == "error") d[values >= 7] <- NA_real_
    list(grid = data.frame(internal_value = values, delta_nll = d,
                           numerical_ok = shape != "failed" | values <= 5,
                           error = ifelse(is.na(d), "refit error", NA)))
  })
  profile <- function() extract_parameters(fit, mean_log_R_ci = "profile")
  expect_warning(z <- profile(), "did not confirm the cutoff at the upper endpoint")
  expect_identical(attr(z, "profile_endpoints")$status, c("verified", "refit_failed"))
  expect_true(is.na(z$conf_high[1]))
  shape <- "jump"
  expect_warning(z <- profile(), "did not confirm the cutoff at the upper endpoint")
  expect_identical(attr(z, "profile_endpoints")$status, c("verified", "unverified"))
  expect_true(is.na(z$conf_high[1]))
  shape <- "error"
  expect_error(profile(), "profile fit of mean_log_R failed.*refit error")
})

test_that("a nuisance parameter at a bound cannot hide another failed convergence diagnostic", {
  fit <- profile_case_256()
  failure <- NULL
  local_mocked_bindings(profile_model = function(fit, parameter, values, scale, ncores) {
    bad <- values > 5
    fits <- lapply(bad, function(hit) {
      pl <- cbind(estimate = c(logit_log_R = if (hit) 1 else 0), lower = -1, upper = 1)
      d <- list(stationary = TRUE, covariance_ok = TRUE, report_ok = TRUE,
                natural_boundary = FALSE, at_limit = FALSE)
      if (hit && failure != "pdHess") d[[failure]] <- FALSE
      list(par_low_up = pl, diagnostics = d, pdHess = !(hit && failure == "pdHess"))
    })
    list(grid = data.frame(internal_value = values, delta_nll = (values - 5)^2 / 2,
                           numerical_ok = !bad, issues = ifelse(bad, failure, ""), error = NA),
         fits = fits)
  })
  for (failure in c("pdHess", "stationary", "covariance_ok", "report_ok")) {
    expect_warning(z <- extract_parameters(fit, "internal", mean_log_R_ci = "profile"),
                   "did not confirm the cutoff at the upper endpoint")
    e <- attr(z, "profile_endpoints")
    expect_identical(e$status, c("verified", "refit_failed"))
    expect_identical(e$at_bound, c("", "logit_log_R"))
    expect_identical(e$issues[2L], failure)
    expect_true(is.na(z$conf_high[1L]))
  }
})

test_that("the profile cutoff ignores trailing predictions and preserves internal gaps", {
  fit <- profile_case_256()
  local_mocked_bindings(profile_model = function(fit, parameter, values, scale, ncores) {
    list(grid = data.frame(internal_value = values, delta_nll = (values - 5)^2 / 2,
                           numerical_ok = TRUE, error = NA))
  })
  profile <- function() extract_parameters(fit, "internal", mean_log_R_ci = "profile")
  fit$observations[, c(3, 6, 8)] <- NA_real_
  fit$observations[, 7] <- 0
  fit$observations[1, 5] <- 0
  z <- profile()
  expect_identical(attr(z, "profile_n"), 5L)
  expect_equal(attr(z, "cutoff"), ALSCL:::.acl_recruitment_profile_cutoff(5L, .95))
  fit$observations[, 2:5] <- NA_real_
  expect_error(profile(), "at least two time steps")
  fit$observations <- fit$observations[, 1:7]
  expect_error(profile(), "match the fitted time steps")
})

test_that("bootstrap checks the actual fixed Linf and both effective optimizer bounds", {
  skip_on_cran()
  args <- fit_fixture("ACL")$result$recipe$args
  for (nm in c("data.CatL", "data.wgt", "data.mat"))
    args[[nm]][[1L]] <- as.character(seq(15, 95, 10))
  args$structure <- list(correlation_range = "symmetric")
  for (nm in grep("^logit", names(args$parameters), value = TRUE))
    args$parameters[[nm]] <- qlogis((1 + plogis(args$parameters[[nm]])) / 2)
  args$parameters$log_std_log_R <- log(.45)
  args$parameters$logit_log_R <- qlogis(.6)
  args$parameters$log_std_index <- log(.5)
  args$parameters$log_Linf <- log(70)
  surveys <- simulate_fit(do.call(run_acl, args), seed = 28, nsim = 2, process = "resample")
  # Both fits fix log_Linf by the same map. Its value depends on the survey.
  args$parameters$log_Linf <- NULL
  args$map$logit_log_R <- NULL
  fits <- lapply(surveys$simulations, function(s) {
    args$data.CatL <- s$x$data.CatL
    do.call(run_acl, args)
  })
  design <- ALSCL:::.acl_recruitment_design
  a <- design(fits[[1]])
  b <- design(fits[[2]])
  expect_identical(a$settings, b$settings)
  expect_identical(a$mask, b$mask)
  expect_equal(exp(c(a$fixed$log_Linf, b$fixed$log_Linf)), c(60.5, 71.5))
  st <- self_test(fits[[1]], nsim = 2, seed = 2026, process = "resample",
                  quantities = "Rec", recruitment_rho = .4)
  expect_identical(st$simulation$recruitment_design, a)
  calibrate <- function(fit, run = st)
    extract_parameters(fit, mean_log_R_ci = "bootstrap", calibration = run)
  # A compatible run reaches the rank check. Two refits cannot calibrate 95%.
  expect_error(calibrate(fits[[1]]), "Too few passing")
  expect_error(calibrate(fits[[2]]), "fixed values for log_Linf")
  # A different measured index with the same mask and the same effective
  # Linf (now supplied explicitly) remains compatible with the source.
  other <- fits[[1]]$recipe$args
  other$data.CatL[[2L]][1L] <- other$data.CatL[[2L]][1L] * 1.01
  other$parameters$log_Linf <- a$fixed$log_Linf
  expect_error(calibrate(do.call(run_acl, other)), "Too few passing")
  for (name in c("lower", "upper")) {
    f <- fits[[1]]
    f$par_low_up["mean_log_R", name] <- f$par_low_up["mean_log_R", name] + .001
    expect_error(calibrate(f), paste(name, "optimizer bounds for mean_log_R"))
  }
  old <- st
  old$simulation$recruitment_design$fixed <- NULL
  expect_error(calibrate(fits[[1]], old), "Run self_test")
})
