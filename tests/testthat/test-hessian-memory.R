# With TMBad, a fit that would need more memory than
# options(ALSCL.hessian_memory = ) for the Hessian of the random effects uses
# the compressed form of TMB, which needs less (docs/SPEED.md). The setting of
# TMB must not reach other fits. Earlier versions of TMB do not use this form.
compressed <- utils::packageVersion("TMB") >= "1.9.18"

# The setting of TMB in the compiled model of this process.
compression <- function(dll) TMB::config(DLL = dll)$tmbad.sparse_hessian_compress

hessian_input <- function(model = "ALSCL", ...) {
  z <- fit_fixture(model)
  c(z$input, list(parameters = z$parameters, map = z$map, silent = TRUE), list(...))
}

test_that("the memory limit is one number of GB", {
  withr::local_options(list(ALSCL.hessian_memory = NULL))
  limit <- ALSCL:::.acl_hessian_limit
  expect_identical(limit(), 8)
  for (good in list(0, 4L, 2.5, Inf)) {
    options(ALSCL.hessian_memory = good)
    expect_identical(limit(), as.numeric(good))
  }
  for (bad in list(NA_real_, NaN, -1, "8", TRUE, c(4, 8), numeric(), list(8))) {
    options(ALSCL.hessian_memory = bad)
    for (check in list(limit, ALSCL:::.acl_check_speed_options, alscl_speed_info))
      expect_error(check(), "options(ALSCL.hessian_memory = ) must be one number of GB, 0 or larger.", fixed = TRUE)
  }
  options(ALSCL.hessian_memory = "8")
  expect_error(run_alscl(hessian_input()), "ALSCL.hessian_memory")
})

test_that("only a fit above the limit uses the compressed form", {
  local_mocked_bindings(.acl_hessian_memory = function(obj) obj)
  info <- function(memory, limit, tmb = "1.9.25") {
    withr::local_options(list(ALSCL.hessian_memory = limit))
    ALSCL:::.acl_hessian_info(memory, tmb = package_version(tmb))
  }
  expect_identical(info(12, 8), list(memory = 12, limit = 8, compressed = TRUE))
  expect_identical(info(12, NULL), list(memory = 12, limit = 8, compressed = TRUE))
  expect_false(info(8, 8)$compressed)
  expect_false(info(12, Inf)$compressed)
  expect_true(info(.001, 0)$compressed)
  # CppAD does not report the size, and TMB improved the form in 1.9.18.
  expect_false(info(NA_real_, 0)$compressed)
  expect_true(info(12, 8, "1.9.18")$compressed)
  expect_false(info(12, 8, "1.9.17")$compressed)
})

test_that("the expected memory grows with the length of the series and is NA with CppAD", {
  skip_on_cran()
  x <- YTF_example
  memory <- function(years, ...) {
    y <- x
    for (table in c("data.CatL", "data.wgt", "data.mat")) y[[table]] <- y[[table]][, seq_len(years + 1L)]
    found <- numeric()
    local_mocked_bindings(.acl_hessian_info = function(obj, ...) {
      found <<- c(found, ALSCL:::.acl_hessian_memory(obj))
      stop("stopped by the test")
    })
    expect_error(run_alscl(y, ..., silent = TRUE), "stopped by the test")
    found[1L]  # after an error, the length algorithm is followed by the original one
  }
  short <- memory(4, framework = "TMBad", algorithm = "original")
  long <- memory(8, framework = "TMBad", algorithm = "original")
  # Twice the years give about twice the random effects and twice the
  # calculation for each of them.
  expect_gt(long, 3 * short)
  expect_lt(long, 6 * short)
  expect_lt(memory(8, framework = "TMBad"), long)
  expect_identical(memory(4, framework = "CppAD", algorithm = "original"), NA_real_)
})

test_that("the setting of TMB is on during the fit only", {
  skip_on_cran()
  withr::local_options(list(ALSCL.hessian_memory = NULL, ALSCL.sd_cores = 1L))
  seen <- integer()
  optimize <- ALSCL:::.acl_optimize
  errors <- ALSCL:::.acl_sdreport
  local_mocked_bindings(
    .acl_optimize = function(obj, ...) {
      seen <<- c(seen, compression(obj$env$DLL))
      optimize(obj, ...)
    },
    .acl_sdreport = function(obj, ...) {
      seen <<- c(seen, compression(obj$env$DLL))
      errors(obj, ...)
    })
  run <- function(expected, model = "ALSCL", ...) {
    args <- hessian_input(model, ...)  # makes a fit of its own
    seen <<- integer()
    fit <- (if (model == "ACL") run_acl else run_alscl)(args)
    expect_identical(seen, rep(as.integer(expected), 2L))
    expect_identical(fit$hessian_info$compressed, expected)
    expect_identical(fit$hessian_info$limit, getOption("ALSCL.hessian_memory", 8))
    expect_identical(is.na(fit$hessian_info$memory), fit$framework == "CppAD")
    expect_identical(compression(fit$obj$env$DLL), 0L)
  }
  run(FALSE, framework = "TMBad", algorithm = "original")
  options(ALSCL.hessian_memory = 0)
  run(compressed, framework = "TMBad", algorithm = "original")
  run(compressed, framework = "TMBad")
  run(compressed, "ACL", framework = "TMBad")
  run(FALSE, framework = "CppAD", algorithm = "original")
})

test_that("the setting is off again after an error", {
  skip_on_cran()
  withr::local_options(list(ALSCL.hessian_memory = 0, ALSCL.sd_cores = 1L))
  dll <- NULL
  local_mocked_bindings(.acl_polish = function(obj, ...) {
    dll <<- obj$env$DLL
    expect_identical(compression(dll), as.integer(compressed))
    stop("stopped by the test")
  })
  expect_error(run_alscl(hessian_input(framework = "TMBad", algorithm = "original")), "stopped by the test")
  expect_identical(compression(dll), 0L)
})

test_that("a fit says that it uses the compressed form", {
  skip_on_cran()
  skip_if_not(compressed)
  withr::local_options(list(ALSCL.hessian_memory = 0, ALSCL.sd_cores = 1L))
  args <- hessian_input(framework = "TMBad")
  expect_no_message(run_alscl(args), message = "compressed form")
  args$silent <- FALSE
  expect_message(utils::capture.output(run_alscl(args)),
                 "more than the limit of 0 GB. It uses the compressed form of TMB")
})

test_that("both forms give the same results to rounding", {
  skip_on_cran()
  withr::local_options(list(ALSCL.sd_cores = 1L))
  for (model in c("ACL", "ALSCL")) {
    fits <- lapply(c(on = 0, off = Inf), function(limit) {
      withr::local_options(list(ALSCL.hessian_memory = limit))
      (if (model == "ACL") run_acl else run_alscl)(hessian_input(model, framework = "TMBad"))
    })
    expect_identical(fits$on$hessian_info$compressed, compressed)
    expect_false(fits$off$hessian_info$compressed)
    expect_true(fits$on$diagnostics$numerical_ok)
    expect_equal(fits$on$opt$par, fits$off$opt$par, tolerance = 1e-8)
    expect_equal(fits$on$opt$objective, fits$off$opt$objective, tolerance = 1e-10)
    expect_equal(fits$on$est_std, fits$off$est_std, tolerance = 1e-7)
    expect_equal(fits$on$vcov, fits$off$vcov, tolerance = 1e-7)
  }
})

test_that("workers that start from other values use the same form", {
  skip_on_cran()
  withr::local_options(list(ALSCL.hessian_memory = 0, ALSCL.sd_cores = 1L))
  args <- hessian_input(framework = "TMBad", algorithm = "original", nstarts = 2)
  one <- run_alscl(args)
  two <- run_alscl(args, ncores = 2)
  expect_identical(two$workers, 2L)
  expect_identical(two$est_std, one$est_std)
  expect_identical(two$start_diagnostics$objective, one$start_diagnostics$objective)
  expect_identical(two$hessian_info, one$hessian_info)
  # A worker receives no model object and sets the form itself.
  env <- one$obj$env
  bounds <- list(start = one$opt$par, lower = one$opt$par - 1, upper = one$opt$par + 1)
  local_mocked_bindings(.acl_optimize = function(obj, start, ...) list(objective = obj$fn(start), convergence = 0L))
  withr::defer(ALSCL:::.acl_set_compression(env$DLL, 0L))
  for (compress in c(TRUE, FALSE)) {
    ALSCL:::.acl_set_compression(env$DLL, 0L)
    start <- ALSCL:::.acl_fit_start(1L, data = env$data, params = env$parameters, mapping = list(),
      random = unique(names(env$par[env$random])), dll = env$DLL, bounds = bounds, train_times = 1L,
      control = list(), compress = compress)
    expect_equal(start$objective, one$opt$objective, tolerance = 1e-8)
    expect_identical(compression(env$DLL), as.integer(compress))
  }
})

test_that("workers of a batch use the limit of the session", {
  skip_on_cran()
  ask <- function(i) getOption("ALSCL.hessian_memory")
  environment(ask) <- globalenv()
  for (limit in list(NULL, 0, 2, Inf)) {
    withr::local_options(list(ALSCL.hessian_memory = limit))
    expected <- if (is.null(limit)) 8 else limit
    expect_identical(ALSCL:::.acl_cluster_lapply(1:2, ask, 2L, "acl"), list(expected, expected))
  }
})
