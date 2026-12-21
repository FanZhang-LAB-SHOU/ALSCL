test_that("blocked TMBad standard errors include fixed and random effect covariance", {
  skip_on_cran()
  withr::local_options(list(ALSCL.framework = "TMBad", ALSCL.sd_cores = 1L,
                            ALSCL.se_level = "full", ALSCL.delta_method = "exact"))
  for (model in c("ACL", "ALSCL")) {
    fit <- fit_fixture(model)$result
    obj <- fit$obj
    par <- fit$opt$par
    obj$fn(par)
    reference <- TMB::sdreport(obj, par.fixed = par, getReportCovariance = FALSE)
    expect_true(reference$pdHess)
    expect_true(all(is.finite(reference$sd)))
    expect_true(any(names(reference$value) == "SSB"))
    obj$fn(par)
    original <- obj$env$ADGrad
    # Changing the session option must not change how this DLL is handled.
    blocked <- withr::with_options(list(ALSCL.framework = "CppAD"),
      ALSCL:::.acl_sdreport(obj, par, ncores = 1L, check_version = FALSE,
                            fallback = FALSE, delta = "blocked"))
    expect_identical(attr(blocked, "acl_sd_info")$delta_method, "blocked")
    expect_identical(obj$env$ADGrad, original)
    expect_identical(blocked$value, reference$value)
    expect_identical(blocked$cov.fixed, reference$cov.fixed)
    expect_identical(blocked$diag.cov.random, reference$diag.cov.random)
    relative <- abs(blocked$sd - reference$sd) / pmax(abs(reference$sd), 1e-12)
    expect_lt(max(relative), 1e-12, label = model)
  }
})

test_that("a single random effect gives a column in the mixed Hessian", {
  skip_on_cran()
  for (framework in c("CppAD", "TMBad")) {
    x <- withr::with_options(list(ALSCL.framework = framework), cpp_fixture("ACL"))
    map <- lapply(x$parameters, function(v) factor(rep(NA, length(v))))
    map$dev_log_R <- factor(c(1, NA, NA, NA))
    map$mean_log_R <- map$mean_log_F <- NULL
    obj <- TMB::MakeADFun(x$data, x$parameters, map = map, random = "dev_log_R",
                          DLL = x$info$dll_name, silent = TRUE)
    joint <- TMB::MakeADFun(x$data, x$parameters, map = map,
                            DLL = x$info$dll_name, silent = TRUE)
    obj$fn(obj$par)
    par <- obj$env$last.par
    r <- obj$env$random
    obj$env$f(par, order = 0, type = "ADGrad")
    mixed <- ALSCL:::.acl_mixed_hessian(obj, par)
    expect_identical(dim(mixed), c(2L, 1L))
    expect_equal(mixed, joint$he(par)[-r, r, drop = FALSE], tolerance = 1e-11)
  }
})

test_that("a block keeps one row per output when only one parameter is free", {
  skip_on_cran()
  x <- cpp_fixture("ACL")
  map <- lapply(x$parameters, function(v) factor(rep(NA, length(v))))
  map$mean_log_R <- NULL
  obj <- TMB::MakeADFun(x$data, x$parameters, map = map, DLL = x$info$dll_name, silent = TRUE)
  s <- ALSCL:::.acl_delta_state(obj, obj$par, matrix(1))
  index <- seq_len(5L)
  reference <- vapply(index, ALSCL:::.acl_delta_one, numeric(1), s = s)
  expect_equal(ALSCL:::.acl_delta_block(index, s), reference, tolerance = 1e-12)
})

test_that("a failed full gradient tape restores the original before exact fallback", {
  skip_on_cran()
  withr::local_options(list(ALSCL.framework = "TMBad", ALSCL.sd_cores = 1L))
  fit <- fit_fixture("ACL")$result
  obj <- fit$obj
  par <- fit$opt$par
  obj$fn(par)
  ref <- TMB::sdreport(obj, par.fixed = par, getReportCovariance = FALSE)
  original <- obj$env$ADGrad
  # Only fail inside the blocked calculation, not inside TMB::sdreport().
  mixed <- ALSCL:::.acl_mixed_hessian
  testthat::local_mocked_bindings(.acl_mixed_hessian = function(obj, par) {
    old <- obj$env$retape_adgrad
    on.exit(obj$env$retape_adgrad <- old)
    obj$env$retape_adgrad <- function(lazy = TRUE) {
      obj$env$ADGrad <- NULL
      stop("test retaping error")
    }
    mixed(obj, par)
  })
  obj$fn(par)
  expect_warning(ans <- ALSCL:::.acl_sdreport(obj, par, ncores = 1L, check_version = FALSE,
                                              delta = "blocked"), "Blocked delta method failed.*test retaping error")
  expect_identical(obj$env$ADGrad, original)
  expect_identical(attr(ans, "acl_sd_info")$delta_method, "exact")
  expect_identical(ans$sd, ref$sd)
})
