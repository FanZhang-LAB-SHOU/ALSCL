test_that("one natural mortality rate has the same meaning through prediction", {
  withr::local_options(list(ALSCL.sd_cores = 1L))
  for (model in c("acl", "alscl")) {
    f <- fit_fixture(toupper(model))
    x <- c(f$input, list(parameters = f$parameters, map = f$map, silent = TRUE))
    project <- function(fit, M = NULL) project_model(fit, M = M, F = .2, recruitment = 100,
      weight = matrix(1, 9, 1), maturity = matrix(.5, 9, 1))
    reference <- project(f$result)
    held_out <- hindcast_model(x, model = model, horizon = 1L, nfolds = 1L)
    for (one in list(matrix(.2, 1, 1), array(.2, 1L))) {
      x$M <- one
      expect_true(check_alscl_data(x, model)$valid)
      fit <- if (model == "acl") run_acl(x) else run_alscl(x)
      expect_true(fit$diagnostics$numerical_ok)
      expect_identical(fit$obj$env$data$M, .2)
      expect_identical(project(fit), reference)
      expect_identical(project(fit, one), reference)
      out <- hindcast_model(x, model = model, horizon = 1L, nfolds = 1L)
      expect_true(out$diagnostics$numerical_ok)
      expect_true(out$diagnostics$prediction_ok)
      expect_identical(out$predictions$predicted_log, held_out$predictions$predicted_log)
    }
    # A matrix with several entries still denotes rates by age.
    x$M <- matrix(.2, 1, 2)
    expect_false(check_alscl_data(x, model)$valid)
    expect_error(project(f$result, x$M), "rows")
    expect_error(project(f$result, matrix(-.2, 1, 1)), "nonnegative")
    legacy <- f$result
    legacy$recipe <- NULL
    expect_error(project(legacy), "unavailable")
    expect_identical(project(legacy, matrix(.2, 1, 1)), project(legacy, .2))
  }
})

test_that("a local block error recovers the exact estimates and covariance in both models", {
  withr::local_options(list(ALSCL.sd_cores = 1L, ALSCL.sd_backend = "socket",
                            ALSCL.se_level = "full", ALSCL.delta_method = "exact"))
  attempts <- 0L
  # The comparison on the small model would fail with the same error.
  local_mocked_bindings(.acl_sdreport_comparison = function(...) list(ok = TRUE, note = ""), .acl_delta_block = function(...) {
    attempts <<- attempts + 1L
    stop("injected block solve failure")
  })
  for (model in c("ACL", "ALSCL")) {
    ref <- fit_fixture(model)$result
    attempts <- 0L
    expect_warning(fit <- withr::with_options(list(ALSCL.delta_method = "blocked"),
      refit_model(ref, silent = TRUE)), "Blocked delta method failed.*injected block solve failure.*sdreport")
    expect_identical(attempts, 1L)
    expect_null(fit$sd_error)
    expect_null(fit$algorithm_fallback)
    expect_true(fit$diagnostics$numerical_ok)
    expect_identical(fit$est_std, ref$est_std)
    expect_identical(fit$vcov, ref$vcov)
    expect_identical(fit$sd_info$delta_method, "exact")
    expect_match(fit$sd_info$note, "injected block solve failure")
  }
})

test_that("blocked fallback covers setup and incomplete output without catching interrupts", {
  withr::local_options(list(ALSCL.sd_cores = 1L, ALSCL.delta_method = "exact"))
  fit <- fit_fixture("ACL")$result
  blocked <- function(fallback = TRUE) {
    fit$obj$fn(fit$opt$par)
    .acl_sdreport(fit$obj, fit$opt$par, ncores = 1L, compare = FALSE,
                  fallback = fallback, delta = "blocked")
  }
  state <- .acl_delta_state
  failure <- "setup"
  local_mocked_bindings(.acl_delta_state = function(...) {
    if (failure == "setup") stop("injected state error")
    if (failure == "interrupt")
      signalCondition(structure(list(message = "interrupted"), class = c("interrupt", "condition")))
    state(...)
  }, .acl_delta_block = function(...) numeric())
  expect_error(blocked(FALSE), "injected state error")
  expect_warning(recovered <- blocked(), "Blocked delta method failed.*injected state error")
  expect_identical(summary(recovered), fit$est_std)
  failure <- "incomplete"
  expect_warning(recovered <- blocked(), "incomplete blocked standard errors")
  expect_identical(summary(recovered), fit$est_std)
  failure <- "interrupt"
  expect_identical(tryCatch(blocked(), interrupt = conditionMessage), "interrupted")
  expect_error(withr::with_options(list(ALSCL.delta_method = "invalid"), refit_model(fit)),
               "ALSCL.delta_method")
})

test_that("final convergence diagnostics detect overflow even after an ALSCL retry", {
  withr::local_options(list(ALSCL.sd_cores = 1L, ALSCL.se_level = "full",
                            ALSCL.delta_method = "exact", ALSCL.framework = "CppAD"))
  f <- fit_fixture("ALSCL")
  x <- c(f$input, list(parameters = f$parameters, map = f$map, silent = TRUE))
  x$data.wgt[1, 2] <- 1e155
  fit <- run_alscl(x, algorithm = "auto")
  expect_identical(fit$algorithm, "original")
  expect_match(fit$algorithm_fallback, "invalid estimates or standard errors")
  expect_true(fit$diagnostics$stationary)
  expect_true(fit$diagnostics$covariance_ok)
  expect_true(any(!is.finite(fit$est_std[, 2L])))
  expect_false(fit$diagnostics$report_ok)
  expect_false(fit$diagnostics$numerical_ok)
  expect_true(any(grepl("invalid estimates or standard errors", fit$diagnostics$issues)))
})

test_that("the report check respects omitted uncertainty and catches invalid values", {
  withr::local_options(list(ALSCL.sd_cores = 1L, ALSCL.se_level = "full"))
  ref <- fit_fixture("ACL")$result
  for (bad in list(-1, NaN, Inf, NA_real_)) {
    fit <- ref
    fit$est_std[1L, 2L] <- bad
    expect_false(.acl_fit_diagnostics(fit)$numerical_ok)
  }
  for (level in c("hessian", "none")) {
    fit <- withr::with_options(list(ALSCL.se_level = level), refit_model(ref, silent = TRUE))
    expect_true(fit$diagnostics$report_ok)
    expect_null(.acl_retry_reason(fit, level))
    if (level == "hessian") {
      expect_true(fit$diagnostics$numerical_ok)
      bad <- fit
      bad$est_std[1L, 1L] <- Inf
      expect_false(.acl_fit_diagnostics(bad)$numerical_ok)
    }
    fit$report$B[1L] <- Inf
    fit$diagnostics <- .acl_fit_diagnostics(fit)
    expect_false(fit$diagnostics$report_ok)
    expect_false(fit$diagnostics$numerical_ok)
    expect_match(.acl_retry_reason(fit, level), "nonfinite values in the model report")
  }
})
