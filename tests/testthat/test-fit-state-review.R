# Check the live objective before evaluating it again: calling fn first would
# conceal a perturbed state left by a numerical Hessian calculation.
expect_final_tmb_state <- function(fit) {
  joint <- fit$obj$env$last.par
  random <- fit$obj$env$random
  fixed <- if (length(random)) joint[-random] else joint
  expect_identical(unname(fixed), unname(fit$opt$par))
  live <- fit$obj$report()
  expect_equal(live[names(fit$report)], fit$report, tolerance = 1e-10)
  expect_equal(fit$obj$fn(fit$opt$par), fit$opt$objective, tolerance = 1e-10)
}

test_that("sequential uncertainty leaves the live objective at the fitted mode", {
  old <- options(ALSCL.sd_cores = 1, ALSCL.framework = "CppAD")
  on.exit(options(old), add = TRUE)
  for (framework in c("CppAD", "TMBad")) {
    options(ALSCL.framework = framework)
    for (model in c("ACL", "ALSCL")) {
      example <- fit_fixture(model)
      shared_f <- do.call(if (model == "ACL") run_acl else run_alscl,
        c(example$input, list(parameters = example$parameters, map = example$map,
                             F_structure = "year", silent = TRUE)))
      for (fit in list(example$result, shared_f)) {
        expect_true(fit$diagnostics$numerical_ok)
        expect_identical(fit$sd_info$method, "sequential")
        expect_final_tmb_state(fit)
      }
    }
  }
})

test_that("a difference from TMB::sdreport() restores the final objective without starting workers", {
  old <- options(ALSCL.sd_cores = 2, ALSCL.sd_backend = NULL,
                 ALSCL.sd_socket_min_seconds = 0, ALSCL.framework = "CppAD")
  on.exit(options(old), add = TRUE)
  testthat::local_mocked_bindings(.acl_sdreport_comparison = function(...)
    list(ok = FALSE, note = "the parallel calculation was not identical"))
  testthat::local_mocked_bindings(
    mclapply = function(...) stop("must not start fork workers"),
    makePSOCKcluster = function(...) stop("must not start socket workers"),
    .package = "parallel")
  for (model in c("ACL", "ALSCL")) for (backend in c("fork", "socket")) {
    options(ALSCL.sd_backend = backend)
    expect_no_warning(fit <- fit_fixture(model)$result)
    expect_identical(fit$sd_info$method, "sequential")
    expect_match(fit$sd_info$note, "not identical")
    expect_final_tmb_state(fit)
  }
})

test_that("a failed parallel calculation restores the fitted state after fallback", {
  old <- options(ALSCL.sd_cores = 2, ALSCL.sd_backend = "socket",
                 ALSCL.sd_socket_min_seconds = 0, ALSCL.framework = "CppAD")
  on.exit(options(old), add = TRUE)
  testthat::local_mocked_bindings(.acl_sdreport_comparison = function(...) list(ok = TRUE, note = ""))
  testthat::local_mocked_bindings(
    makePSOCKcluster = function(...) stop("deliberate worker startup failure"),
    .package = "parallel")
  for (model in c("ACL", "ALSCL")) {
    expect_warning(fit <- fit_fixture(model)$result,
                   "Parallel standard errors failed.*computing them sequentially")
    expect_identical(fit$sd_info$method, "sequential")
    expect_match(fit$sd_info$note, "deliberate worker startup failure")
    expect_true(fit$pdHess)
    expect_final_tmb_state(fit)
  }
})

test_that("unavailable uncertainty does not leave a perturbed live objective", {
  old <- options(ALSCL.sd_cores = 1, ALSCL.framework = "CppAD")
  on.exit(options(old), add = TRUE)
  testthat::local_mocked_bindings(.acl_sdreport = function(obj, par.fixed, ...) {
    obj$fn(par.fixed + 0.1)
    stop("deliberate standard-error failure")
  })
  for (model in c("ACL", "ALSCL")) {
    standard_error_warning <- expect_warning(fit <- fit_fixture(model)$result,
      paste("Standard errors could not be calculated (deliberate standard-error failure), so the fit",
            "has none and fails the convergence diagnostics; see summary(fit)."), fixed = TRUE)
    expect_null(conditionCall(standard_error_warning))
    expect_null(fit$est_std)
    expect_null(fit$vcov)
    expect_true(is.na(fit$pdHess))
    expect_false(fit$diagnostics$numerical_ok)
    expect_match(utils::capture.output(print(summary(fit))), "Convergence diagnostics: failed", all = FALSE)
    expect_final_tmb_state(fit)
  }
})

test_that("failure to restore the fitted objective is not swallowed as an SE error", {
  old <- options(ALSCL.sd_cores = 1, ALSCL.framework = "CppAD")
  on.exit(options(old), add = TRUE)
  make_ad_fun <- TMB::MakeADFun
  testthat::local_mocked_bindings(MakeADFun = function(...) {
    obj <- make_ad_fun(...)
    evaluate <- obj$fn
    env <- obj$env
    obj$fn <- function(...) {
      if (isTRUE(env$fail_restore)) stop("deliberate objective restoration failure")
      evaluate(...)
    }
    obj
  }, .package = "TMB")
  testthat::local_mocked_bindings(.acl_sdreport = function(obj, par.fixed, ...) {
    obj$env$fail_restore <- TRUE
    NULL
  })
  expect_error(fit_fixture("ACL"), "deliberate objective restoration failure")
})

# The issues and notes of a fit stored by ALSCL 2.5.8 or earlier, in the
# words of those versions.
former_note <- paste("nlminb() stopped with code 1 (iteration limit reached without convergence).",
  "The optimizer refinement then reached its gradient tolerance, with a maximum absolute gradient of",
  "2.97 x 10^-11, and the fit passes the numerical checks, which do not use the optimizer code.")
current_note <- paste("nlminb() stopped with code 1 (iteration limit reached without convergence).",
  "The additional Newton steps then reached their gradient tolerance, with a maximum absolute gradient of",
  "2.97 x 10^-11, and the fit passes the convergence diagnostics, which do not use the optimizer code.")
former_issues <- c("nlminb() stopped with code 1 (false convergence)", "optimizer-scale boundary",
  "optimizer refinement stopped before its gradient tolerance (iteration_limit)",
  "starts converged to different optima (objective range 1.25 over 3 converged starts; the lowest is reported)")
current_issues <- c("nlminb() stopped with code 1 (false convergence)", "working-scale boundary",
  "additional Newton steps stopped before their gradient tolerance (iteration_limit)",
  paste("runs from different starting values reached different optima",
        "(objective range 1.25 over 3 converged runs; the lowest is reported)"))
former_words <- "numerical check|optimizer-scale|optimizer refinement|converged starts"
one_line <- function(x) gsub("\\s+", " ", paste(x, collapse = " "))

test_that("a passing fit of an earlier version is reported in the current terms", {
  for (model in c("ACL", "ALSCL")) {
    fit <- fit_fixture(model)$result
    fit$convergence_code <- fit$opt$convergence <- 1L
    fit$diagnostics$issues <- former_issues[3L]
    fit$diagnostics$notes <- former_note
    path <- withr::local_tempfile(fileext = ".rds")
    save_assessment(fit, path)
    # A file written by an earlier version holds the former texts.
    stored <- readRDS(path)
    expect_match(paste(unlist(stored), collapse = " "), "optimizer refinement", fixed = TRUE)
    for (x in list(fit, read_assessment(path))) {
      expect_true(.acl_source_screen(x))
      status <- .acl_fit_status(x)
      expect_true(status$numerical_ok)
      expect_identical(status$issues, current_issues[3L])
      s <- summary(x)
      expect_identical(s$notes, current_note)
      shown <- one_line(capture.output(print(s)))
      expect_match(shown, paste("Note:", current_note), fixed = TRUE)
      diagnosis <- capture.output(d <- diagnose_model(fit_fixture(model)$input$data.CatL, x))
      expect_match(one_line(diagnosis), paste("Note:", current_note), fixed = TRUE)
      expect_equal(d$Value[d$Metric == "Convergence diagnostics passed"], 1)
      expect_no_match(c(shown, one_line(diagnosis), status$issues), former_words)
    }
    expect_identical(read_assessment(path)$diagnostics$notes, current_note)
    expect_identical(read_assessment(path)$diagnostics$issues, current_issues[3L])
  }
})

test_that("a failed fit of an earlier version is reported once and in the current terms", {
  for (model in c("ACL", "ALSCL")) {
    fit <- fit_fixture(model)$result
    fit$convergence_code <- fit$opt$convergence <- 1L
    fit$bound_hit <- TRUE
    fit$diagnostics$numerical_ok <- FALSE
    fit$diagnostics$issues <- former_issues
    path <- withr::local_tempfile(fileext = ".rds")
    save_assessment(fit, path)
    for (x in list(fit, read_assessment(path))) {
      expect_false(.acl_source_screen(x))
      status <- .acl_fit_status(x)
      expect_false(status$numerical_ok)
      # The boundary is also found from bound_hit and is not listed twice.
      expect_identical(status$issues, paste(current_issues, collapse = "; "))
      shown <- one_line(capture.output(print(summary(x))))
      expect_match(shown, "Convergence diagnostics: failed", fixed = TRUE)
      expect_match(shown, "working-scale boundary", fixed = TRUE)
      expect_no_match(shown, former_words)
    }
    replicates <- summarize_simulations(list(a = fit), list(a = list(year = fit$year, SSB = fit$report$SSB)),
                                        quantities = "SSB")$replicates
    expect_identical(replicates$failure_reasons, "working-scale boundary")
    expect_identical(replicates$issues, paste(current_issues, collapse = "; "))
  }
})

test_that("the note that a stored fit passes is dropped, in either wording, when its report is invalid", {
  fit <- fit_fixture("ACL")$result
  fit$diagnostics$report_ok <- NULL
  fit$report$B[1L] <- Inf
  for (note in c(former_note, current_note)) {
    fit$diagnostics$notes <- c(note, "another note")
    checked <- .acl_stored_diagnostics(fit)
    expect_false(checked$numerical_ok)
    expect_identical(checked$notes, "another note")
  }
})

test_that("stored diagnostics without former terms are returned unchanged", {
  expect_identical(.acl_current_terms(former_note), current_note)
  expect_identical(.acl_current_terms(former_issues), current_issues)
  expect_identical(.acl_current_terms(current_note), current_note)
  expect_identical(.acl_current_terms(current_issues), current_issues)
  expect_null(.acl_current_terms(NULL))
  fit <- fit_fixture("ACL")$result
  expect_identical(.acl_stored_diagnostics(fit), fit$diagnostics)
  fit$diagnostics <- NULL
  expect_null(.acl_stored_diagnostics(fit))
  # A table of diagnose_model() stored with the former name of the first row
  # keeps TRUE and FALSE in print().
  old <- structure(data.frame(Metric = c("Numerical checks passed", "Natural-scale boundary"), Value = c(1, 0)),
                   class = c("alscl_diagnosis", "data.frame"))
  shown <- capture.output(print(old))
  expect_match(shown, "Numerical checks passed +TRUE", all = FALSE)
  expect_match(shown, "Natural-scale boundary +FALSE", all = FALSE)
})
