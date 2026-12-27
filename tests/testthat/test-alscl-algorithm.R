test_that("algorithm selection is explicit and validated before fitting", {
  for (bad in list("length", TRUE, "other", NA_character_, NULL, c("auto", "original"))) {
    expect_error(run_alscl(YTF_example, algorithm = bad), "algorithm")
    x <- YTF_example
    x$fit_config$alscl["algorithm"] <- list(bad)
    expect_false(check_alscl_data(x, "alscl")$valid)
  }
  expect_identical(.acl_algorithm("ORIGINAL"), "original")
  expect_true(.acl_length_eligible(list()))
  expect_false(.acl_length_eligible(list(q_age = c(1, .8))))
  d <- list(A = 2L, M_LAY = array(rep(c(.1, .3), 4), c(2, 2, 2)))
  expect_true(.acl_length_eligible(d))
  d$M_LAY[2, 2, 2] <- .3 + 1e-14
  expect_false(.acl_length_eligible(d))
})

test_that("the numbers at length are the sum over ages in exact whole-number arithmetic", {
  # R adds and multiplies whole numbers below 2^53 without rounding, so
  # identical() shows that the two calculations are equal, not only close.
  # A whole-number factor stands for exp(-Z), because the sum over ages does
  # not depend on the size of the factors.
  withr::local_seed(2510)
  L <- 4L; A <- 4L; Y <- 6L
  draw <- function(max, ...) array(sample.int(max, prod(...), replace = TRUE), ...)
  for (i in 1:20) {
    G <- draw(3L, c(L, L)) * lower.tri(diag(L), diag = TRUE)
    recruits <- draw(5L, c(L, Y))
    first <- draw(5L, c(L, A))
    for (by_age in c(FALSE, TRUE)) {
      survival <- draw(3L, c(L, A, Y))
      if (!by_age) survival[] <- survival[, rep(1L, A), ]
      # Follow every age; the plus group keeps the survivors of the last two.
      N <- array(0, c(L, A, Y))
      N[, , 1L] <- first
      for (t in 2:Y) {
        alive <- N[, , t - 1L] * survival[, , t - 1L]
        alive <- cbind(alive[, seq_len(A - 2L)], alive[, A - 1L] + alive[, A])
        N[, , t] <- cbind(recruits[, t], G %*% alive)
      }
      # Follow the sum over ages, with the factors of the first age.
      n <- matrix(0, L, Y)
      n[, 1L] <- rowSums(first)
      for (t in 2:Y) n[, t] <- recruits[, t] + G %*% (n[, t - 1L] * survival[, 1L, t - 1L])
      expect_lt(max(N, n), 2^53)
      expect_identical(identical(apply(N, c(1L, 3L), sum), n), !by_age)
    }
  }
})

test_that("both objective functions have matching values and derivatives", {
  withr::local_options(list(ALSCL.framework = "CppAD", ALSCL.sd_cores = 1))
  withr::local_seed(2512)
  dll <- .acl_compile("ALSCL")$dll_name
  for (n in c(2L, 5L)) for (alternative in c(TRUE, FALSE)) for (shared in c(TRUE, FALSE)) {
    f <- fixture_frames()
    f$nage <- n
    f$data.CatL[1, 2] <- NA_real_
    f$sel_L50 <- f$sel_L95 <- NULL
    f$survey_q <- matrix(runif(9 * 5, .3, 1), 9, 5)
    f$M <- seq(.1, .4, length.out = 9)
    f$structure <- list(set = if (alternative) "von_bertalanffy" else "original",
      initial_deviations = if (shared) "independent" else "cumulative")
    f$growth_step <- .25
    for (i in 1:3) names(f[[i]])[-1L] <- as.character(2000 + 0:4 / 4)
    p <- do.call(.acl_prepare_data, f)
    s <- .acl_model_setup("ALSCL", p, F_structure = if (shared) "year" else "group_year")
    make <- function(d) TMB::MakeADFun(d, s$parameters, DLL = dll, silent = TRUE)
    for (kind in c("length", "age", "q_age")) {
      d <- s$data
      if (kind == "age") d$M_LAY[2, 2, 1] <- .9
      if (kind == "q_age") d$q_age <- seq(.4, 1, length.out = n)
      base <- make(d)
      # Force the C++ switch directly to test its own age-specific guard.
      d$index_by_length <- 1L
      fast <- make(d)
      par <- base$par + rnorm(length(base$par), sd = .12)
      tol <- if (kind == "length") 1e-10 else 0
      for (op in c("fn", "gr", "he")) {
        a <- base[[op]](par)
        b <- fast[[op]](par)
        expect_true(all(is.finite(a)))
        expect_lte(max(abs(a - b) / pmax(1, abs(a))), tol)
      }
      expect_identical(base$report(par)$NLA, fast$report(par)$NLA)
    }
  }
})

test_that("both libraries give the same likelihood, derivatives and report", {
  # TMBad records the matrix products of the models as one operation each,
  # CppAD every multiplication and addition (matrix_product() in model_math.hpp).
  skip_on_cran()
  withr::local_seed(2611)
  expect_close <- function(a, b, tolerance) {
    a <- as.numeric(a); b <- as.numeric(b)
    expect_true(all(is.finite(a)))
    expect_lte(max(abs(a - b)), tolerance * max(1, abs(a)))
  }
  for (model in c("ACL", "ALSCL")) {
    dll <- vapply(c("CppAD", "TMBad"), function(library) .acl_compile(model, library)$dll_name, "")
    # With two age classes the plus group follows directly on the first age.
    for (n in c(2L, 5L)) for (kind in c("constant", "M", "q_age")) {
      f <- fixture_frames()
      f$nage <- n
      if (kind == "M") f$M <- matrix(runif(n * 5, .1, .4), n, 5)
      if (kind == "q_age") f$survey_q_age <- seq(.4, 1, length.out = n)
      s <- .acl_model_setup(model, do.call(.acl_prepare_data, f))
      for (by_length in 0:(model == "ALSCL" && kind == "constant")) {
        if (by_length) s$data$index_by_length <- 1L
        both <- lapply(dll, function(d) TMB::MakeADFun(s$data, s$parameters, random = s$random,
                                                       map = s$map, DLL = d, silent = TRUE))
        # All parameters, the random effects included.
        at <- both[[1]]$env$par
        at <- at + rnorm(length(at), sd = .1)
        joint <- lapply(both, function(obj) list(value = obj$env$f(at), gradient = obj$env$f(at, order = 1),
          hessian = as.matrix(obj$env$spHess(at, random = TRUE)), report = obj$report(at)))
        for (part in c("value", "gradient", "hessian"))
          expect_close(joint[[1]][[part]], joint[[2]][[part]], 1e-10)
        expect_identical(names(joint[[1]]$report), names(joint[[2]]$report))
        for (quantity in names(joint[[1]]$report))
          expect_close(joint[[1]]$report[[quantity]], joint[[2]]$report[[quantity]], 1e-10)
      }
    }
  }
})

test_that("the default uses the shorter likelihood and retains full uncertainty", {
  withr::local_options(list(ALSCL.framework = "CppAD", ALSCL.sd_cores = 1L, ALSCL.delta_method = "exact",
                            ALSCL.se_level = "full"))
  for (fw in c("CppAD", "TMBad")) {
    options(ALSCL.framework = fw)
    f <- fit_fixture("ALSCL")
    x <- c(f$input, list(parameters = f$parameters, map = f$map, silent = TRUE))
    for (mode in c("year", "group_year")) {
      a <- run_alscl(x, F_structure = mode)
      b <- run_alscl(x, algorithm = "original", F_structure = mode)
      expect_identical(a$algorithm, "length")
      expect_equal(a$obj$env$data$index_by_length, 1)
      expect_null(a$algorithm_fallback)
      expect_identical(b$algorithm, "original")
      expect_null(b$obj$env$data$index_by_length)
      expect_true(a$diagnostics$numerical_ok && b$diagnostics$numerical_ok)
      expect_equal(a$opt$objective, b$opt$objective, tolerance = 1e-8)
      expect_equal(a$vcov, b$vcov, tolerance = 1e-7)
      expect_identical(dimnames(a$est_std), dimnames(b$est_std))
      expect_true(all(is.finite(a$est_std)))
      expect_lt(max(abs(a$est_std - b$est_std) / pmax(1, abs(b$est_std))), 1e-7)
      expect_equal(extract_estimates(a), extract_estimates(b), tolerance = 1e-7)
      expect_equal(a$report$NLA, b$report$NLA, tolerance = 1e-7)
    }
    expect_identical(refit_model(b)$algorithm, "original")
    expect_identical(refit_model(b, algorithm = "auto")$algorithm, "length")
    expect_identical(run_alscl(x, survey_q_age = seq(.7, 1, length.out = x$nage))$algorithm, "original")
    expect_identical(run_alscl(x, M = matrix(seq(.1, .4, length.out = x$nage)))$algorithm, "original")
  }
})

test_that("a failed accelerated fit is retried once using the original inputs", {
  withr::local_options(list(ALSCL.sd_cores = 1L, ALSCL.se_level = "full"))
  f <- fit_fixture("ALSCL")
  original <- .acl_fit_attempt
  calls <- list()
  for (mode in c("boundary", "bad_se", "error")) {
    calls <- list()
    local_mocked_bindings(.acl_fit_attempt = function(d, ...) {
      calls[[length(calls) + 1L]] <<- d
      if (!is.null(d$index_by_length)) {
        if (mode == "error") stop("objective unavailable")
        if (mode == "bad_se")
          return(list(diagnostics = list(numerical_ok = TRUE), opt = list(objective = 3),
                      est_std = matrix(c(1, NaN), 1L)))
        return(list(diagnostics = list(numerical_ok = FALSE, issues = "boundary")))
      }
      original(d, ...)
    })
    z <- refit_model(f$result, algorithm = "auto")
    expect_identical(z$algorithm, "original")
    expect_match(z$algorithm_fallback, switch(mode, boundary = "boundary",
                                              bad_se = "standard errors", error = "unavailable"))
    expect_length(calls, 2L)
    calls[[1L]]$index_by_length <- NULL
    expect_identical(calls[[1L]], calls[[2L]])
    expect_true(z$diagnostics$numerical_ok)
  }
})

test_that("a fit at a parameter limit is not refitted unless NaN values occurred", {
  withr::local_options(list(ALSCL.sd_cores = 1L, ALSCL.se_level = "full"))
  f <- fit_fixture("ALSCL")
  original <- .acl_fit_attempt
  for (nan in c(0L, 3L)) {
    calls <- 0L
    local_mocked_bindings(.acl_fit_attempt = function(d, ...) {
      calls <<- calls + 1L
      r <- original(d, ...)
      if (!is.null(d$index_by_length)) {
        r$diagnostics$numerical_ok <- FALSE
        r$diagnostics$at_limit <- TRUE
        r$diagnostics$issues <- "parameter at its limit in practice: logit_log_R"
        r$nan_evaluations <- nan
      }
      r
    })
    z <- refit_model(f$result, algorithm = "auto")
    if (nan == 0L) {
      expect_identical(calls, 1L)
      expect_identical(z$algorithm, "length")
      expect_null(z$algorithm_fallback)
      expect_false(z$diagnostics$numerical_ok)
    } else {
      expect_identical(calls, 2L)
      expect_identical(z$algorithm, "original")
      expect_match(z$algorithm_fallback, "limit in practice")
      expect_true(z$diagnostics$numerical_ok)
    }
  }
  expect_false(.acl_limit_failure(list(diagnostics = list(issues = "large gradient"), nan_evaluations = 0L)))
  expect_true(.acl_limit_failure(list(bound_hit = TRUE, diagnostics = list(), nan_evaluations = 0L)))
  expect_true(.acl_limit_failure(list(diagnostics = list(wide_correlation_intervals = "logit_log_R"),
                                      nan_evaluations = 0L)))
  expect_false(.acl_limit_failure(list(diagnostics = list(natural_boundary = TRUE))))
})

test_that("a successful retry reports the first SE failure only in the fit record", {
  withr::local_options(list(ALSCL.sd_cores = 1L, ALSCL.se_level = "full"))
  original <- .acl_sdreport
  local_mocked_bindings(.acl_sdreport = function(obj, ...) {
    if (isTRUE(obj$env$data$index_by_length == 1L)) stop("temporary SE failure")
    original(obj, ...)
  })
  expect_no_warning(f <- fit_fixture("ALSCL")$result)
  expect_identical(f$algorithm, "original")
  expect_match(f$algorithm_fallback, "temporary SE failure")
  expect_true(f$diagnostics$numerical_ok)
  expect_true(all(is.finite(f$est_std)))
})

test_that("a parameter limit does not mask independent failures of the fast fit", {
  fit <- list(opt = list(objective = 10), bound_hit = TRUE, pdHess = TRUE,
    diagnostics = list(numerical_ok = FALSE, stationary = TRUE, covariance_ok = TRUE),
    est_std = matrix(c(2, .1), nrow = 1L), nan_evaluations = 0L)
  expect_null(.acl_retry_reason(fit, "full"))
  for (field in c("stationary", "covariance_ok", "pdHess")) {
    bad <- fit
    if (field == "pdHess") bad$pdHess <- FALSE else bad$diagnostics[[field]] <- FALSE
    for (level in c("full", "hessian"))
      expect_match(.acl_retry_reason(bad, level), "convergence diagnostics failed")
  }
  fit$est_std[1, 2] <- NaN
  expect_match(.acl_retry_reason(fit, "full"), "invalid estimates or standard errors")
  expect_null(.acl_retry_reason(fit, "hessian"))
  fit$pdHess <- NA
  fit$diagnostics$covariance_ok <- FALSE
  fit$diagnostics$natural_boundary <- fit$diagnostics$at_limit <- FALSE
  expect_null(.acl_retry_reason(fit, "none"))
  fit$diagnostics$stationary <- FALSE
  expect_match(.acl_retry_reason(fit, "none"), "convergence diagnostics failed")
})
