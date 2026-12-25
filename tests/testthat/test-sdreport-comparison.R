# Comparison of the parallel calculation of standard errors with
# TMB::sdreport() on a small model (.acl_sdreport_comparison()). It runs before
# the first parallel calculation of a session and decides whether the fits of
# the session use that calculation.

# Remove the comparisons of this session until the calling test ends.
local_comparisons <- function(env = parent.frame()) {
  done <- ALSCL:::.acl_comparisons
  before <- as.list(done)
  rm(list = ls(done), envir = done)
  withr::defer({
    rm(list = ls(done), envir = done)
    list2env(before, envir = done)
  }, envir = env)
  done
}
backends <- if (.Platform$OS.type == "unix") c("fork", "socket") else "socket"
not_identical <- "the parallel calculation was not identical to TMB::sdreport() in the comparison on this computer"

test_that("the small model has a positive definite Hessian and finite standard errors", {
  for (framework in c("CppAD", "TMBad")) for (model in c("ACL", "ALSCL")) {
    label <- paste(framework, model)
    obj <- ALSCL:::.acl_small_model(ALSCL:::.acl_compile(model, framework)$dll_name)
    reference <- TMB::sdreport(obj, par.fixed = obj$par, getReportCovariance = FALSE)
    expect_length(obj$par, 4L)
    expect_true(length(obj$env$random) > 0L, label = label)
    expect_true(reference$pdHess, label = label)
    expect_true(all(is.finite(reference$sd)), label = label)
    expect_true(all(c("SSB", "Rec", "B", "N") %in% names(reference$value)), label = label)
  }
})

test_that("forked processes, socket workers and the blocked delta method agree with the installed TMB", {
  local_comparisons()
  for (framework in c("CppAD", "TMBad")) for (model in c("ACL", "ALSCL")) {
    dll <- ALSCL:::.acl_compile(model, framework)$dll_name
    for (method in c(backends, "blocked"))
      expect_identical(ALSCL:::.acl_sdreport_comparison(dll, method), list(ok = TRUE, note = ""),
                       label = paste(framework, model, method))
  }
  done <- ALSCL:::.acl_comparison_table()
  expect_identical(nrow(done), 4L * (length(backends) + 1L))
  expect_true(all(done$outcome == "identical"))
})

test_that("the comparison finds a difference in the last digits", {
  local_comparisons()
  dll <- ALSCL:::.acl_compile("ACL")$dll_name
  # The last line of .acl_delta_one() is the variance of one quantity. Socket
  # workers receive this function without ALSCL, so it is changed in place.
  changed <- ALSCL:::.acl_delta_one
  body(changed)[[length(body(changed))]] <- quote((term1 + term2) * (1 + 1e-12))
  testthat::local_mocked_bindings(.acl_delta_one = changed, .package = "ALSCL")
  for (method in backends)
    expect_identical(ALSCL:::.acl_sdreport_comparison(dll, method), list(ok = FALSE, note = not_identical),
                     label = method)
  # The blocked delta method agrees to rounding only, so it has a tolerance.
  original <- ALSCL:::.acl_delta_block
  for (error in c(1e-6, 1e-12)) {
    local_comparisons()
    testthat::local_mocked_bindings(.acl_delta_block = function(...) original(...) * (1 + error), .package = "ALSCL")
    expect_identical(ALSCL:::.acl_sdreport_comparison(dll, "blocked"), if (error == 1e-12) list(ok = TRUE, note = "")
      else list(ok = FALSE, note = paste("the blocked delta method did not agree with TMB::sdreport() in the",
                                         "comparison on this computer")))
  }
})

test_that("each compiled model and method is compared once in a session, also after an error", {
  local_comparisons()
  calls <- character()
  testthat::local_mocked_bindings(.acl_compare_sdreport = function(dll, method) {
    calls <<- c(calls, paste(dll, method))
    if (dll == "ACL_3") stop("the workers did not answer")
    if (method == "socket") "different" else "identical"
  }, .package = "ALSCL")
  compare <- ALSCL:::.acl_sdreport_comparison
  # An error gives one warning. It is not repeated, because each attempt to
  # start socket workers can take two minutes.
  expect_warning(first <- compare("ACL_3", "socket"), paste(
    "The comparison with TMB::sdreport() on a small model failed (the workers did not answer);",
    "computing standard errors sequentially in this session."), fixed = TRUE)
  expect_identical(first, list(ok = FALSE, note =
    "the comparison with TMB::sdreport() failed: the workers did not answer"))
  for (i in 1:2) {
    expect_no_warning(expect_identical(compare("ACL_3", "socket"), first))
    expect_identical(compare("ACL_1", "fork"), list(ok = TRUE, note = ""))
    expect_identical(compare("ACL_1", "socket"), list(ok = FALSE, note = not_identical))
    expect_identical(compare("ACL_2", "fork"), list(ok = TRUE, note = ""))
  }
  expect_identical(calls, c("ACL_3 socket", "ACL_1 fork", "ACL_1 socket", "ACL_2 fork"))
})

test_that("an earlier outcome for socket workers is used before the Hessian is computed", {
  withr::local_options(list(ALSCL.sd_cores = 1L, ALSCL.sd_socket_min_seconds = 0,
                            ALSCL.se_level = NULL, ALSCL.delta_method = NULL))
  done <- local_comparisons()
  fit <- fit_fixture("ALSCL")$result
  dll <- fit$obj$env$DLL
  computed <- 0L
  hessian <- ALSCL:::.acl_optimhess
  testthat::local_mocked_bindings(.acl_optimhess = function(...) {
    computed <<- computed + 1L
    hessian(...)
  }, .acl_compare_sdreport = function(...) "different", .package = "ALSCL")
  sd <- function() {
    fit$obj$fn(fit$opt$par)
    ALSCL:::.acl_sdreport(fit$obj, fit$opt$par, ncores = 2L, backend = "socket")
  }
  # The first calculation compares just before the workers would start.
  first <- sd()
  expect_identical(computed, 1L)
  expect_identical(done[[paste(dll, "socket")]], "different")
  second <- sd()
  expect_identical(computed, 1L)
  expect_identical(attr(second, "acl_sd_info")$note, not_identical)
  expect_identical(second$sd, first$sd)
  expect_identical(second$cov.fixed, first$cov.fixed)
})

test_that("the comparison leaves the random numbers and the options of the session unchanged", {
  withr::local_preserve_seed()
  dll <- ALSCL:::.acl_compile("ACL")$dll_name
  settings <- options()[grep("^ALSCL", names(options()))]
  for (method in backends) {
    set.seed(42, kind = "L'Ecuyer-CMRG", normal.kind = "Box-Muller")
    kind <- RNGkind(); seed <- .Random.seed
    expect_identical(ALSCL:::.acl_compare_sdreport(dll, method), "identical")
    expect_identical(RNGkind(), kind, label = method)
    expect_identical(.Random.seed, seed, label = method)
    # A session that has not used random numbers has no seed.
    rm(".Random.seed", envir = globalenv())
    expect_identical(ALSCL:::.acl_compare_sdreport(dll, method), "identical")
    expect_false(exists(".Random.seed", envir = globalenv(), inherits = FALSE), label = method)
  }
  expect_identical(options()[grep("^ALSCL", names(options()))], settings)
})

test_that("the first parallel fit of a session compares and then uses the parallel calculation", {
  withr::local_options(list(ALSCL.sd_cores = 1L, ALSCL.sd_backend = NULL, ALSCL.sd_socket_min_seconds = 0,
                            ALSCL.se_level = NULL, ALSCL.delta_method = NULL))
  local_comparisons()
  for (model in c("ACL", "ALSCL")) {
    options(ALSCL.sd_cores = 1L)
    serial <- fit_fixture(model)$result
    expect_false(model %in% ALSCL:::.acl_comparison_table()$model)  # not needed with one core
    options(ALSCL.sd_cores = 2L)
    for (backend in backends) {
      options(ALSCL.sd_backend = backend)
      expect_no_warning(fit <- fit_fixture(model)$result)
      done <- ALSCL:::.acl_comparison_table()
      expect_identical(done$outcome[done$model == model & done$method == backend], "identical")
      expect_identical(fit$sd_info$method,
                       if (backend == "fork") "forked processes" else "socket workers (delta method)")
      expect_identical(fit$est_std, serial$est_std, label = paste(model, backend))
      expect_identical(fit$vcov, serial$vcov, label = paste(model, backend))
    }
  }
})

test_that("after a difference fits use TMB::sdreport() without workers and without a warning", {
  withr::local_options(list(ALSCL.sd_cores = 1L, ALSCL.sd_backend = NULL, ALSCL.sd_socket_min_seconds = 0,
                            ALSCL.se_level = NULL, ALSCL.delta_method = NULL))
  local_comparisons()
  compared <- character()
  testthat::local_mocked_bindings(.acl_compare_sdreport = function(dll, method) {
    compared <<- c(compared, method)
    "different"
  }, .package = "ALSCL")
  testthat::local_mocked_bindings(mclapply = function(...) stop("must not fork"),
                                  makePSOCKcluster = function(...) stop("must not start workers"),
                                  .package = "parallel")
  for (model in c("ACL", "ALSCL")) {
    options(ALSCL.sd_cores = 1L)
    serial <- fit_fixture(model)$result
    options(ALSCL.sd_cores = 2L)
    for (backend in backends) {
      options(ALSCL.sd_backend = backend)
      compared <- character()
      for (i in 1:2) {
        expect_no_warning(fit <- fit_fixture(model)$result)
        for (part in c("est_std", "vcov", "pdHess", "report", "gradient"))
          expect_identical(fit[[part]], serial[[part]], label = paste(model, backend, part))
        expect_identical(fit$opt$par, serial$opt$par)
        expect_identical(fit$sd_info[c("method", "cores", "note")],
                         list(method = "sequential", cores = 1L, note = not_identical))
      }
      expect_identical(compared, backend)
    }
  }
  # The blocked delta method is also replaced by TMB::sdreport().
  options(ALSCL.delta_method = "blocked", ALSCL.sd_cores = 1L)
  expect_no_warning(fit <- fit_fixture("ALSCL")$result)
  expect_identical(fit$est_std, serial$est_std)
  expect_identical(fit$sd_info$delta_method, "exact")
  expect_match(fit$sd_info$note, "the blocked delta method did not agree with TMB::sdreport()", fixed = TRUE)
})

test_that("no comparison runs when nothing is computed in parallel", {
  withr::local_options(list(ALSCL.se_level = NULL, ALSCL.delta_method = NULL))
  local_comparisons()
  calls <- 0L
  testthat::local_mocked_bindings(.acl_compare_sdreport = function(...) {
    calls <<- calls + 1L
    "identical"
  }, .package = "ALSCL")
  testthat::local_mocked_bindings(makePSOCKcluster = function(...) stop("must not start workers"),
                                  .package = "parallel")
  fit <- withr::with_options(list(ALSCL.sd_cores = 1L), fit_fixture("ALSCL")$result)
  expect_identical(fit$sd_info$note, "one core")
  sd <- function(...) {
    fit$obj$fn(fit$opt$par)
    attr(ALSCL:::.acl_sdreport(fit$obj, fit$opt$par, ...), "acl_sd_info")
  }
  expect_null(sd(ncores = 2L, level = "none"))
  expect_identical(sd(ncores = 2L, backend = "socket", level = "hessian")$method, "sequential")
  # A short calculation starts no socket workers, so none are started for the
  # comparison either.
  withr::local_options(list(ALSCL.sd_socket_min_seconds = 1e6))
  expect_identical(sd(ncores = 2L, backend = "socket")$note, "too little work to start socket workers")
  expect_identical(calls, 0L)
})

test_that("alscl_speed_info() reports the comparisons, the libraries and the folder", {
  done <- local_comparisons()
  withr::local_options(list(ALSCL.sd_cores = 2L, ALSCL.sd_backend = "socket", ALSCL.framework = NULL,
                            ALSCL.se_level = NULL, ALSCL.delta_method = NULL,
                            ALSCL.tmb.cache = file.path(tempdir(), "ALSCL-tmb")))
  # It only reports.
  testthat::local_mocked_bindings(.acl_build = function(...) stop("must not compile"),
                                  .acl_compare_sdreport = function(...) stop("must not compare"),
                                  .package = "ALSCL")
  testthat::local_mocked_bindings(mclapply = function(...) stop("must not fork"),
                                  makePSOCKcluster = function(...) stop("must not start workers"),
                                  .package = "parallel")
  value <- function(item) {
    info <- alscl_speed_info()
    info$value[info$item == item]
  }
  comparison <- "comparison with TMB::sdreport()"
  expect_identical(value(comparison), "runs before the first parallel calculation of a session")
  done[["ACL_1 socket"]] <- done[["ACL_2 socket"]] <- "identical"
  expect_identical(value(comparison), "identical for ACL (socket workers)")
  done[["ALSCL_1 socket"]] <- "identical"
  expect_identical(value(comparison), "identical for ACL and ALSCL (socket workers)")
  # A difference for one model leaves the parallel calculation of the other.
  done[["ALSCL_1 socket"]] <- "different"
  expect_identical(value(comparison), paste0("identical for ACL (socket workers); different for ALSCL ",
                                             "(socket workers), so its standard errors are sequential"))
  expect_identical(value("cores for standard errors"), "2")
  done[["ACL_1 socket"]] <- done[["ACL_2 socket"]] <- "different"
  expect_identical(value(comparison),
                   "different for ACL and ALSCL (socket workers), so their standard errors are sequential")
  expect_identical(value("cores for standard errors"), "1")
  expect_match(value("standard errors computed by"), "^sequential")
  expect_match(value("reason"), "the comparison with TMB::sdreport\\(\\) found different results on this computer")
  # The blocked delta method does not use socket workers, so the difference
  # found for them does not matter.
  options(ALSCL.delta_method = "blocked")
  expect_match(value("standard errors computed by"), "^sequential \\(Hessian and blocked delta method\\)$")
  expect_match(value("reason"), "^only the full, per-quantity delta method can use socket workers$")
  options(ALSCL.delta_method = NULL)
  # A comparison that stopped with an error.
  done[["ACL_1 socket"]] <- done[["ACL_2 socket"]] <- "failed: the workers did not answer"
  expect_identical(value(comparison), paste0("different for ALSCL (socket workers), so its standard errors are ",
    "sequential; failed for ACL (socket workers), so its standard errors are sequential"))
  expect_identical(value("cores for standard errors"), "1")
  expect_identical(value("reason"), paste("the comparison with TMB::sdreport() failed: the workers did not",
                                          "answer, so TMB::sdreport() is used"))
  # What was found for socket workers says nothing about forked processes.
  if (.Platform$OS.type == "unix") {
    options(ALSCL.sd_backend = "fork")
    expect_match(value("standard errors computed by"), "^forked processes on 2 cores")
    expect_match(value("Hessian, additional Newton steps"), "^up to 2 forked processes")
    # The additional Newton steps do not use the blocked delta method.
    options(ALSCL.delta_method = "blocked")
    done[["ALSCL_1 blocked"]] <- "different"
    expect_match(value("standard errors computed by"), "^sequential \\(Hessian and delta method\\)$")
    expect_match(value("Hessian, additional Newton steps"), "^up to 2 forked processes")
    options(ALSCL.delta_method = NULL)
    done[["ALSCL_1 fork"]] <- "different"
    expect_identical(value("Hessian, additional Newton steps"), "sequential")
    # With one core the blocked delta method needs no forked processes.
    done[["ALSCL_1 blocked"]] <- "identical"
    options(ALSCL.sd_cores = 1L, ALSCL.delta_method = "blocked")
    expect_match(value("standard errors computed by"), "^sequential \\(Hessian and blocked delta method\\)$")
    options(ALSCL.sd_cores = 2L, ALSCL.delta_method = NULL)
  }
  done[["ALSCL_1 blocked"]] <- "identical"
  expect_match(value(comparison), "equal to rounding for ALSCL (blocked delta method)", fixed = TRUE)
  options(ALSCL.sd_cores = 1L)
  expect_identical(value(comparison), "not needed with one core")

  expect_identical(value("framework"), sprintf("auto: CppAD for ACL, %s for ALSCL", ALSCL:::.acl_framework("ALSCL")))
  options(ALSCL.framework = "tmbad")
  expect_identical(value("framework"), "TMBad")
  expect_identical(value("TMB version"), as.character(utils::packageVersion("TMB")))
  folder <- "folder for compiled models"
  expect_match(value(folder), "/ALSCL-tmb \\(this session only\\)$")
  testthat::local_mocked_bindings(.acl_session_only = function(path) FALSE, .package = "ALSCL")
  options(ALSCL.tmb.cache = file.path(path.expand("~"), "models"))
  expect_identical(value(folder), "~/models")
})
