test_that("both simulation models return the selected replicate", {
  for (species in c("flatfish", "tuna")) {
    params <- initialize_params(species = species, nyear = 4L, burn_in = 1L)
    biology <- sim_cal(params)
    folder <- withr::local_tempdir()
    ids <- c(3L, 1L)
    invisible(capture.output(default <- sim_data(biology, params, output_dir = folder, iter_range = ids)))
    invisible(capture.output(selected <- sim_data(biology, params,
      output_dir = folder, iter_range = ids, return_iter = 1L)))
    expect_identical(default$provenance$seed, 3L)
    expect_identical(selected$provenance$seed, 1L)
  }
})

test_that("the additional Newton steps record a nonfinite Hessian without moving the estimates", {
  local_mocked_bindings(.acl_refinement_hessian = function(...) {
    list(value = matrix(NaN), method = "sequential", cores = 1L, note = "")
  }, .package = "ALSCL")
  obj <- list(fn = function(x) x^2, gr = function(x) 2 * x)
  refinement <- ALSCL:::.acl_polish(obj, 1, -10, 10)
  expect_identical(refinement$status, "hessian_unusable")
  expect_identical(refinement$hessian_message, "The Hessian of the additional Newton steps contains nonfinite entries.")
  expect_identical(refinement$par, 1)
  expect_identical(refinement$steps, 0L)
})

test_that("worker failures retain the reason and condition used by the sequential fallback", {
  local_mocked_bindings(mclapply = function(X, ...) X, .package = "parallel")
  failures <- list(try(stop("worker failed"), silent = TRUE),
                   structure("fatal error in wrapper code", class = "try-error"), NULL)
  reasons <- c("worker failed", "fatal error in wrapper code", "a worker returned no result")
  for (i in seq_along(failures)) {
    err <- tryCatch(ALSCL:::.acl_mclapply(failures[i], identity, 2L),
                    acl_parallel_error = identity)
    expect_s3_class(err, "acl_parallel_error")
    expect_null(conditionCall(err))
    expect_identical(conditionMessage(err), reasons[i])
  }
})

test_that("fork failures report the worker's reason without a second warning from mclapply", {
  skip_on_os("windows")
  skip_on_cran()
  expect_no_warning(err <- tryCatch(
    ALSCL:::.acl_mclapply(1:2, function(i) { if (i == 1L) stop("worker failed"); i }, 2L),
    acl_parallel_error = identity))
  expect_null(conditionCall(err))
  expect_identical(conditionMessage(err), "worker failed")
  # Warnings from the calculation itself still reach the caller.
  expect_warning(ALSCL:::.acl_mclapply(1L, function(i) {warning("numerical warning"); i}, 1L),
                 "numerical warning")
})

test_that("the session has a temporary folder again after a forked process crashed", {
  skip_on_os("windows")
  skip_on_cran()
  # R deletes the temporary folder when a process crashes, and a forked process
  # shares the folder of the session. The test runs in its own R session, so
  # that this one keeps its folder.
  run <- ALSCL:::.acl_mclapply
  problem <- ALSCL:::.acl_parallel_error
  no_limit <- function() function() NULL
  environment(run) <- environment(problem) <- environment(no_limit) <- globalenv()
  functions <- withr::local_tempfile(fileext = ".rds")
  saveRDS(list(run = run, .acl_parallel_error = problem, .acl_limit_openblas = no_limit), functions)
  code <- paste(sep = "\n",
    "invisible(list2env(readRDS(Sys.getenv('ALSCL_FUNCTIONS')), globalenv()))",
    "crash <- function(i) { unlink(tempdir(), recursive = TRUE); tools::pskill(Sys.getpid(), tools::SIGKILL) }",
    "reason <- tryCatch(run(1:2, crash, 2L), acl_parallel_error = conditionMessage)",
    "cat(reason, dir.exists(tempdir()), file.create(tempfile()), sep = '\\n')")
  withr::local_envvar(ALSCL_FUNCTIONS = functions, R_TESTS = "")
  out <- system2(file.path(R.home("bin"), "Rscript"), c("--vanilla", "-e", shQuote(code)), stdout = TRUE)
  expect_identical(out, c("a worker returned no result", "TRUE", "TRUE"))
})

test_that("a fork wrapper failure completes the Hessian of the additional Newton steps sequentially", {
  local_mocked_bindings(.acl_cores = function() 2L, .acl_sd_backend = function() "fork",
                        .acl_sdreport_comparison = function(...) list(ok = TRUE, note = ""), .package = "ALSCL")
  local_mocked_bindings(mclapply = function(...) list(
    structure("fatal error in wrapper code", class = "try-error")), .package = "parallel")
  obj <- list(fn = function(x) sum(x^2), gr = function(x) 2 * x)
  par <- c(x = 1, y = 2)
  warnings <- list()
  result <- withCallingHandlers(ALSCL:::.acl_refinement_hessian(obj, par), warning = function(w) {
    warnings[[length(warnings) + 1L]] <<- w
    invokeRestart("muffleWarning")
  })
  expect_length(warnings, 1L)
  expect_null(conditionCall(warnings[[1L]]))
  expect_identical(conditionMessage(warnings[[1L]]),
    "The parallel Hessian of the additional Newton steps failed (fatal error in wrapper code); computing it sequentially.")
  expect_identical(result$method, "sequential")
  expect_identical(result$note, "parallel calculation failed: fatal error in wrapper code")
  expect_identical(result$value, stats::optimHess(par, obj$fn, obj$gr))
})
