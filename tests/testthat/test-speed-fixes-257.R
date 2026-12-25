# The same survey is fitted with one free scalar in each model. The usual
# +0.001 perturbation would give negative length at the first age.
t0_survey <- function(model, t0 = .9995) {
  f <- fixture_frames()
  for (i in 1:3) f[[i]][[1L]] <- as.character(seq(15, 55, 5))
  p <- create_parameters(tolower(model))$parameters
  p$log_cv_len <- log(.25)
  p$log_vbk <- log(.45)
  p$log_Linf <- log(60)
  for (n in grep("^log_(std|sigma)_log_", names(p), value = TRUE)) p[[n]] <- log(.01)
  parameter <- if (model == "ACL") "t0" else "log_t0"
  p[[parameter]] <- if (model == "ACL") t0 else log(t0)
  map <- lapply(p, function(v) factor(NA))
  map[parameter] <- list(NULL)
  setup <- .acl_model_setup(model, do.call(.acl_prepare_data, f), parameters = p, map = map)
  obj <- TMB::MakeADFun(setup$data, setup$parameters, DLL = .acl_compile(model)$dll_name,
                        silent = TRUE)
  f$data.CatL[-1L] <- exp(obj$report(obj$par)$Elog_index)
  c(f, list(parameters = p, map = map, silent = TRUE))
}

test_that("ACL and both ALSCL objectives use local t0 curvature near recruitment age", {
  withr::local_options(list(ALSCL.sd_cores = 1L, ALSCL.se_level = "full",
                            ALSCL.delta_method = "exact", ALSCL.framework = "CppAD"))
  for (model in c("ACL", "ALSCL")) {
    input <- t0_survey(model)
    for (algorithm in if (model == "ACL") "ACL" else c("auto", "original")) {
      fit <- if (model == "ACL") run_acl(input) else run_alscl(input, algorithm = algorithm)
      if (model == "ALSCL")
        expect_identical(fit$algorithm, if (algorithm == "auto") "length" else "original")
      expect_true(fit$diagnostics$numerical_ok)
      expect_true(any(grepl("Wald intervals for t0", fit$diagnostics$notes)))
      expect_identical(fit$sd_info$t0_step, 1e-5)
      expect_true(all(is.finite(fit$est_std)))
      q <- fit$opt$par
      expect_length(q, 1L)
      h <- .acl_refinement_hessian(fit$obj, q)$value
      expect_equal(unname(solve(h)), unname(fit$vcov), tolerance = 1e-10)
      finer <- (fit$obj$gr(q + 1e-6) - fit$obj$gr(q - 1e-6)) / 2e-6
      expect_equal(as.numeric(h), as.numeric(finer), tolerance = 1e-5)
      # No fallback may conceal a bad Hessian in the parallel implementation.
      if (.Platform$OS.type == "unix") {
        fit$obj$fn(q)
        forked <- .acl_sdreport(fit$obj, q, ncores = 2L, compare = FALSE,
                                fallback = FALSE, backend = "fork")
        expect_identical(summary(forked), fit$est_std)
        expect_identical(attr(forked, "acl_sd_info")$t0_step, fit$sd_info$t0_step)
      }
    }
  }
})

test_that("only the crossing coordinate changes, including with a shifted log_t0", {
  withr::local_options(list(ALSCL.sd_cores = 1L))
  data <- list(age = c(.25, .5), t0_lower = -1)
  edge <- log(.25 - data$t0_lower)
  obj <- list(env = list(data = data), fn = function(p) sum(p^4),
              gr = function(p) {
                stopifnot(p[2L] < edge)
                4 * p^3
              })
  p <- c(log_vbk = -.7, log_t0 = edge - 1e-6, log_Linf = 4)
  eps <- .acl_hessian_steps(obj, p)
  expect_identical(eps[c(1L, 3L)], c(.001, .001))
  expect_equal(eps[2L], 1e-6 / 4)
  ref <- stats::optimHess(p, obj$fn, obj$gr, control = list(ndeps = eps))
  expect_identical(.acl_refinement_hessian(obj, p)$value, ref)
  expect_identical(.acl_optimhess(obj, p, 1L), ref)
  if (.Platform$OS.type == "unix") expect_identical(.acl_optimhess(obj, p, 2L), ref)
  p[2L] <- edge - .002
  expect_identical(.acl_hessian_steps(obj, p), rep(.001, 3))
  expect_identical(.acl_optimhess(obj, p, 1L), stats::optimHess(p, obj$fn, obj$gr))
  p[2L] <- edge
  expect_error(.acl_hessian_steps(obj, p), "recruitment age")

  # A positive diagonal alone must not pass if halving the step changes
  # the curvature substantially.
  unstable <- list(env = list(data = data), fn = function(x) 1e12 * (x - .2495)^4,
                   gr = function(x) 4e12 * (x - .2495)^3)
  expect_error(.acl_refinement_hessian(unstable, c(t0 = .2495)), "Unstable Hessian for t0")
  expect_error(.acl_optimhess(unstable, c(t0 = .2495), 1L), "Unstable Hessian for t0")
})

test_that("old passing assessments are screened for invalid reports and standard errors", {
  withr::local_options(list(ALSCL.sd_cores = 1L, ALSCL.se_level = "full"))
  for (model in c("ACL", "ALSCL")) {
    ref <- fit_fixture(model)$result
    ref$diagnostics$report_ok <- NULL
    expect_true(.acl_stored_diagnostics(ref)$report_ok)
    bad <- ref
    bad$est_std["SSB", 2L] <- NaN
    path <- withr::local_tempfile(fileext = ".rds")
    save_assessment(bad, path)
    saved <- read_assessment(path)
    for (fit in list(bad, saved)) {
      expect_false(.acl_source_screen(fit))
      expect_false(.acl_fit_status(fit)$numerical_ok)
      expect_false(summary(fit)$diagnostics$numerical_ok)
      expect_false(any(extract_parameters(fit)$numerical_ok))
      expect_false(any(extract_estimates(fit, quantities = "SSB")$numerical_ok))
    }
    expect_false(saved$diagnostics$report_ok)
    expect_false(saved$diagnostics$numerical_ok)
    expect_true(any(grepl("invalid estimates or standard errors", saved$diagnostics$issues)))
    bad$report$B[1L] <- Inf
    expect_true(any(grepl("nonfinite values in the model report", .acl_stored_diagnostics(bad)$issues)))
    # Only derived standard errors are deliberately absent in Hessian-only fits.
    bad$sd_info$level <- "hessian"
    expect_false(.acl_stored_diagnostics(bad)$report_ok)
    bad$report <- ref$report
    expect_true(.acl_stored_diagnostics(bad)$numerical_ok)
    ref$diagnostics$numerical_ok <- FALSE
    expect_identical(.acl_stored_diagnostics(ref), ref$diagnostics)
  }
})

test_that("only controls for the active BLAS can permit automatic forking", {
  safe <- function(blas, ...) .acl_fork_safe("unix", "X11", c("", ""), blas, c(...))
  expect_false(safe("libopenblaso.so", MKL_NUM_THREADS = "1", OMP_NUM_THREADS = "8"))
  expect_false(safe("libopenblaso.so", OPENBLAS_NUM_THREADS = "1", OMP_NUM_THREADS = "8"))
  expect_false(safe("libopenblaso.so", OPENBLAS_DEFAULT_NUM_THREADS = "4", OMP_NUM_THREADS = "1"))
  expect_true(safe("libopenblaso.so", OMP_NUM_THREADS = "1", MKL_NUM_THREADS = "8"))
  expect_false(safe("libmkl_rt.so", OMP_NUM_THREADS = "1", MKL_NUM_THREADS = "8"))
  expect_false(safe("libmkl_rt.so", MKL_NUM_THREADS = "1", MKL_DOMAIN_NUM_THREADS = "MKL_DOMAIN_BLAS=4"))
  expect_false(safe("libmkl_rt.so", OMP_NUM_THREADS = "8", MKL_NUM_THREADS = "1"))
  expect_false(safe("libblis.so", OMP_NUM_THREADS = "1", BLIS_NUM_THREADS = "8"))
  expect_false(safe("libblis.so", BLIS_NUM_THREADS = "1", BLIS_JC_NT = "4"))
  expect_false(safe("libflexiblas.so", OMP_NUM_THREADS = "1", MKL_NUM_THREADS = "8"))
})

test_that("socket timing limits are checked before fitting and displaying settings", {
  withr::local_options(list(ALSCL.sd_cores = 2L, ALSCL.sd_backend = "socket",
                            ALSCL.sd_socket_min_seconds = 0))
  expect_true(.acl_check_speed_options())
  for (bad in list(NA_real_, NaN, Inf, -1, c(0, 1), numeric(), matrix(1), "0", FALSE)) {
    options(ALSCL.sd_socket_min_seconds = bad)
    expect_error(alscl_speed_info(), "ALSCL.sd_socket_min_seconds")
    expect_error(.acl_check_speed_options(), "ALSCL.sd_socket_min_seconds")
  }
  # No model setup, optimization or algorithm retry is needed to find this.
  local_mocked_bindings(.acl_model_setup = function(...) stop("setup called"))
  expect_error(run_alscl(fixture_frames(), silent = TRUE), "ALSCL.sd_socket_min_seconds")
  expect_error(run_acl(fixture_frames(), silent = TRUE), "ALSCL.sd_socket_min_seconds")
})

test_that("speed information distinguishes eligible socket work and reduced levels", {
  withr::local_options(list(ALSCL.sd_cores = 2L, ALSCL.sd_backend = "socket",
    ALSCL.sd_socket_min_seconds = 0, ALSCL.delta_method = "blocked", ALSCL.se_level = "full"))
  differs <- FALSE
  local_mocked_bindings(.acl_unconfirmed = function(...) if (differs) "the comparison found different results")
  check <- function(n, text) {
    info <- alscl_speed_info()
    expect_identical(info$value[info$item == "cores for standard errors"], as.character(n))
    expect_match(info$value[info$item == "standard errors computed by"], text)
  }
  check(1, "sequential.*blocked")
  fit <- fit_fixture("ACL")$result
  expect_identical(fit$sd_info$method, "sequential")
  expect_identical(fit$sd_info$cores, 1L)
  expect_match(fit$sd_info$note, "blocked")
  options(ALSCL.se_level = "hessian")
  check(1, "sequential.*Hessian only")
  options(ALSCL.se_level = "none")
  check(0, "skipped")
  options(ALSCL.se_level = "full", ALSCL.delta_method = "exact")
  check(2, "socket workers")
  differs <- TRUE
  check(1, "sequential")
  differs <- FALSE
  if (.Platform$OS.type == "unix") {
    options(ALSCL.sd_backend = "fork", ALSCL.delta_method = "blocked")
    check(2, "forked processes.*blocked")
    options(ALSCL.se_level = "hessian")
    check(2, "forked processes.*Hessian only")
  }
})
