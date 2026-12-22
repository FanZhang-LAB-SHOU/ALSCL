# A quadratic profile with known roots in log-recruitment units.
profile_fixture_257 <- function() {
  par <- c(mean_log_R = 5, logit_log_R = 0)
  cov <- diag(c(1, .04))
  dimnames(cov) <- list(names(par), names(par))
  list(opt = list(par = par, objective = 10), vcov = cov,
    year = 2000:2007, observations = matrix(1, 2L, 8L),
    convergence_code = 0L, max_abs_gradient = 0, pdHess = TRUE,
    bound_hit = FALSE, model_type = "ACL",
    par_low_up = cbind(lower = c(mean_log_R = -1000, logit_log_R = -20), upper = 1000))
}

test_that("the search rechecks both ends and suspect points with full standard errors", {
  withr::local_options(list(ALSCL.profile_method = "auto", ALSCL.se_level = "none",
                            ALSCL.delta_method = "exact"))
  levels <- character()
  checked <- numeric()
  local_mocked_bindings(profile_model = function(fit, parameter, values, scale, ncores) {
    level <- ALSCL:::.acl_se_level()
    levels <<- c(levels, level)
    if (level == "full") checked <<- c(checked, values)
    bad <- values == 11
    issues <- ifelse(bad, if (level == "full") "Hessian and SE" else "Hessian", "")
    list(grid = data.frame(internal_value = values, delta_nll = (values - 5)^2 / 2,
                           numerical_ok = !bad, issues = issues, error = NA))
  })
  run <- function() extract_parameters(profile_fixture_257(), "internal", mean_log_R_ci = "profile")
  expect_no_warning(z <- run())
  info <- attr(z, "profile_info")
  e <- attr(z, "profile_endpoints")
  expect_identical(info$method, "auto")
  expect_identical(info$full_values, sort(c(11, e$internal_value)))
  expect_identical(sort(checked), info$full_values)
  expect_identical(unique(levels), c("hessian", "full"))
  expect_identical(getOption("ALSCL.se_level"), "none")
  expect_identical(attr(z, "profile")$issues[attr(z, "profile")$value == 11], "Hessian and SE")
  levels <- character()
  options(ALSCL.profile_method = "full")
  ref <- run()
  expect_identical(unique(levels), "full")
  expect_identical(attr(ref, "profile_info")$full_values, setdiff(attr(ref, "profile")$value, 5))
  attr(ref, "profile_info") <- attr(z, "profile_info") <- NULL
  expect_identical(z, ref)
  options(ALSCL.profile_method = "auto", ALSCL.delta_method = "blocked")
  expect_identical(attr(run(), "profile_info")$method, "full")
})

test_that("a changed root or screening result discards the search and repeats all refits", {
  withr::local_options(list(ALSCL.profile_method = "auto", ALSCL.delta_method = "exact"))
  change <- "none"
  local_mocked_bindings(profile_model = function(fit, parameter, values, scale, ncores) {
    cheap <- ALSCL:::.acl_se_level() == "hessian"
    d <- (values - 5)^2 / 2
    if (cheap && change == "root") d <- d * .99
    if (cheap && change == "error") d[1L] <- NA_real_
    if (cheap && change == "lower") d[1L] <- -1
    list(grid = data.frame(internal_value = values, delta_nll = d, error = NA,
                           numerical_ok = !(cheap && change == "screen")))
  })
  run <- function() extract_parameters(profile_fixture_257(), mean_log_R_ci = "profile")
  ref <- run()
  attr(ref, "profile_info") <- NULL
  for (change in c("root", "screen", "error", "lower")) {
    expect_warning(z <- run(), "Repeated the entire profile")
    info <- attr(z, "profile_info")
    expect_identical(info$method, "full")
    expect_true(nzchar(info$fallback))
    attr(z, "profile_info") <- NULL
    expect_identical(z, ref)
  }
})

test_that("profile options are checked and a failed final refit restores the session", {
  withr::local_options(list(ALSCL.profile_method = "auto", ALSCL.delta_method = "exact",
                            ALSCL.se_level = "hessian"))
  run <- function() extract_parameters(profile_fixture_257(), mean_log_R_ci = "profile")
  local_mocked_bindings(profile_model = function(fit, parameter, values, scale, ncores) {
    if (ALSCL:::.acl_se_level() == "full") stop("check failed")
    list(grid = data.frame(internal_value = values, delta_nll = (values - 5)^2 / 2,
                           numerical_ok = TRUE, error = NA))
  })
  expect_error(run(), "check failed")
  expect_identical(getOption("ALSCL.se_level"), "hessian")
  for (value in list(NA, c("auto", "full"), "fast", 1)) {
    options(ALSCL.profile_method = value)
    expect_error(run(), "ALSCL.profile_method")
  }
})

test_that("even a small cutoff requires two distinct checked endpoints", {
  f <- profile_fixture_257()
  local_mocked_bindings(profile_model = function(fit, parameter, values, scale, ncores)
    list(grid = data.frame(internal_value = values, delta_nll = (values - 5)^2 / 2,
                           numerical_ok = TRUE, error = NA)))
  for (method in c("full", "auto")) {
    withr::local_options(list(ALSCL.profile_method = method))
    z <- extract_parameters(f, "internal", conf_level = 1e-9, mean_log_R_ci = "profile")
    end <- attr(z, "profile_endpoints")
    expect_identical(end$status, rep("verified", 2L))
    expect_equal(sign(end$internal_value - 5), c(-1, 1))
    expect_true(all(end$internal_value %in% attr(z, "profile_info")$full_values))
    expect_error(extract_parameters(f, conf_level = 1e-30, mean_log_R_ci = "profile"),
                 "distinct profile cutoff")
  }
})

test_that("an ALSCL algorithm switch outside the proposed roots triggers a full search", {
  withr::local_options(list(ALSCL.profile_method = "auto", ALSCL.delta_method = "exact"))
  f <- profile_fixture_257()
  f$model_type <- "ALSCL"
  f$algorithm <- "length"
  local_mocked_bindings(profile_model = function(fit, parameter, values, scale, ncores) {
    r <- abs(values - 5)
    if (ALSCL:::.acl_se_level() == "full")
      r[values >= 8] <- 1.5 + pmax(0, values[values >= 8] - 9)
    list(grid = data.frame(internal_value = values, delta_nll = r^2 / 2,
                           numerical_ok = TRUE, error = NA))
  })
  run <- function() extract_parameters(f, "internal", mean_log_R_ci = "profile")
  warnings <- character()
  z <- withCallingHandlers(run(), warning = function(w) {
    warnings <<- c(warnings, conditionMessage(w))
    invokeRestart("muffleWarning")
  })
  expect_true(any(grepl("Repeated the entire profile", warnings)))
  expect_identical(attr(z, "profile_info")$method, "full")
  expect_gt(attr(z, "profile_endpoints")$internal_value[2], 9)
  options(ALSCL.profile_method = "full")
  expect_warning(ref <- run(), "higher objective")
  attr(ref, "profile_info") <- attr(z, "profile_info") <- NULL
  expect_identical(z, ref)
})

test_that("large reports and fits without full SEs bypass the reduced search", {
  withr::local_options(list(ALSCL.profile_method = "auto", ALSCL.delta_method = "exact"))
  local_mocked_bindings(profile_model = function(fit, parameter, values, scale, ncores) {
    if (ALSCL:::.acl_se_level() != "full") stop("unexpected reduced search")
    list(grid = data.frame(internal_value = values, delta_nll = (values - 5)^2 / 2,
                           numerical_ok = TRUE, error = NA))
  })
  for (x in list(list(report = list(SSB = 1e155)), list(sd_info = list(level = "hessian"), est_std = matrix(c(1, NA_real_), 1)),
                 list(algorithm_fallback = "invalid standard errors"))) {
    f <- c(profile_fixture_257(), x)
    z <- extract_parameters(f, "internal", mean_log_R_ci = "profile")
    expect_identical(attr(z, "profile_info")$method, "full")
  }
})
