test_that("a failed socket start suggests keeping the requested number of sets of starting values", {
  testthat::local_mocked_bindings(
    makeCluster = function(...) stop("cannot open the server socket"),
    .package = "parallel")
  expect_error(ALSCL:::.acl_start_fit_workers(2L, nstarts = 5L),
               "start 2 socket workers.*cannot open the server socket.*ncores = 1, nstarts = 5",
               class = "acl_parallel_error")
})

test_that("batch failures preserve the cause and do not run tasks", {
  calls <- 0L
  task <- function(i) {
    calls <<- calls + 1L
    i
  }
  testthat::local_mocked_bindings(.acl_compile = function(...) list(cpp_path = "model.cpp"))
  testthat::local_mocked_bindings(
    makeCluster = function(...) stop("connection refused"), .package = "parallel")
  expect_error(ALSCL:::.acl_cluster_lapply(1:3, task, 2L, "acl"),
               "connection refused.*ncores = 1[.]$", class = "acl_parallel_error")
  expect_identical(calls, 0L)
  expect_identical(ALSCL:::.acl_cluster_lapply(1:3, task, 1L, "acl"), as.list(1:3))
  expect_identical(calls, 3L)
})

test_that("a worker setup error survives cleanup of a broken cluster", {
  stopped <- FALSE
  testthat::local_mocked_bindings(
    makeCluster = function(...) "cluster",
    stopCluster = function(cl) {
      stopped <<- identical(cl, "cluster")
      stop("connection closed")
    }, .package = "parallel")
  testthat::local_mocked_bindings(
    .acl_initialize_workers = function(...) stop("incompatible TMB installation"))
  expect_error(ALSCL:::.acl_start_fit_workers(2L),
               "initialize 2 socket workers.*incompatible TMB installation.*ncores = 1",
               class = "acl_parallel_error")
  expect_true(stopped)
})

test_that("batch workers receive the cache and settings and stop only after the tasks", {
  events <- character()
  testthat::local_mocked_bindings(
    makeCluster = function(spec, type) {
      stopifnot(spec == 2L, type == "PSOCK")
      "cluster"
    },
    parLapply = function(cl, X, fun, ...) {
      stopifnot(cl == "cluster")
      events <<- c(events, "apply")
      lapply(X, fun, ...)
    },
    stopCluster = function(cl) events <<- c(events, "stop"),
    .package = "parallel")
  testthat::local_mocked_bindings(
    .acl_compile = function(...) list(cpp_path = file.path("cache", "ACL", "model.cpp")),
    .acl_initialize_workers = function(cl, cache, settings) {
      stopifnot(cl == "cluster", cache == "cache", settings$ALSCL.sd_cores == 1L)
      events <<- c(events, "setup")
    })
  out <- ALSCL:::.acl_cluster_lapply(1:3, function(i) i + 1L, 2L, "acl")
  expect_identical(out, as.list(2:4))
  expect_identical(events, c("setup", "apply", "stop"))
})
