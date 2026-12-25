# OpenBLAS starts one thread for each core in every R process. A fit limits it
# to one thread and gives the threads back when it ends.
debian <- "/usr/lib/x86_64-linux-gnu/openblas-pthread/libblas.so.3"
fedora <- "FlexiBLAS OPENBLAS-OPENMP"
# An empty record of the library and of the limit, until the end of a test.
local_blas_state <- function(env = parent.frame()) {
  state <- ALSCL:::.acl_blas_state
  before <- as.list(state)
  withr::defer({
    rm(list = ls(state), envir = state)
    list2env(before, state)
  }, envir = env)
  rm(list = ls(state), envir = state)
  state
}

test_that("ALSCL limits OpenBLAS unless several threads were set for it", {
  local_mocked_bindings(.acl_openmp_threads = function(n = NULL) 4L, .package = "ALSCL")
  for (kind in c("pthreads", "OpenMP")) {
    local_mocked_bindings(.acl_openblas = function(blas) list(threads = kind), .package = "ALSCL")
    limits <- function(...) ALSCL:::.acl_limits_openblas(debian, c(MKL_NUM_THREADS = "", ...))
    expect_true(limits())
    # OMP_NUM_THREADS is often set for other programs, for example on a cluster.
    expect_true(limits(OMP_NUM_THREADS = "8"))
    expect_false(limits(OPENBLAS_NUM_THREADS = "4"))
    expect_false(limits(OPENBLAS_DEFAULT_NUM_THREADS = "4"))
    expect_false(limits(OPENBLAS_NUM_THREADS = "4", OMP_NUM_THREADS = "1"))
    # OpenBLAS reads its settings when R starts. A line in .Renviron comes
    # later, so one thread is set again.
    expect_true(limits(OPENBLAS_NUM_THREADS = "1"))
    expect_true(limits(OPENBLAS_NUM_THREADS = "1", OPENBLAS_DEFAULT_NUM_THREADS = "4"))
    expect_true(limits(OMP_NUM_THREADS = "1"))
  }
  # TMB cannot set the OpenMP threads when it was compiled without OpenMP.
  local_mocked_bindings(.acl_openmp_threads = function(n = NULL) NULL, .package = "ALSCL")
  expect_false(limits())
  local_mocked_bindings(.acl_openblas = function(blas) list(threads = ""), .package = "ALSCL")
  expect_false(limits())
})

test_that("the kind of threads comes from the library", {
  local_blas_state()
  kind <- function(blas) ALSCL:::.acl_openblas(blas)$threads
  expect_identical(kind(fedora), "OpenMP")
  expect_identical(kind("/usr/lib/x86_64-linux-gnu/openblas-openmp/libblas.so.3"), "OpenMP")
  # Other libraries, and files that do not provide the function of OpenBLAS.
  for (other in c("", "/opt/R/lib/libRblas.so", "/usr/lib/libmkl_rt.so", "FlexiBLAS NETLIB",
                  "/usr/lib/x86_64-linux-gnu/openblas-serial/libblas.so.3",
                  file.path(tempdir(), "libopenblasp-r0.3.30.so")))
    expect_identical(kind(other), "", label = other)
})

test_that("the limit sets one thread and returns to the number before it", {
  state <- local_blas_state()
  numbers <- 4L
  local_mocked_bindings(.acl_openmp_threads = function(n = NULL) {
    if (!is.null(n)) numbers <<- c(numbers, n)
    numbers[length(numbers)]
  }, .package = "ALSCL")
  end <- ALSCL:::.acl_limit_openblas(list(threads = "OpenMP"))
  expect_identical(numbers, c(4L, 1L))
  # A limit within a limit changes nothing.
  expect_null(ALSCL:::.acl_limit_openblas(list(threads = "OpenMP"))())
  expect_identical(numbers, c(4L, 1L))
  end()
  expect_identical(numbers, c(4L, 1L, 4L))
  # No limit for another library.
  expect_null(ALSCL:::.acl_limit_openblas(NULL)())
  expect_false(isTRUE(state$limited))
})

test_that("a number of threads that was set during the session returns", {
  number <- ALSCL:::.acl_openblas_number
  expect_identical(number("no.such.package"), 0L)
  # A loaded package without the function that reads the number.
  expect_identical(number("stats"), 0L)
  # Not a suggested package, so this part runs only where it is installed.
  skip_if_not_installed("RhpcBLASctl")
  skip_if_not(ALSCL:::.acl_limits_openblas(), "R does not use OpenBLAS with several threads")
  local_openblas_threads()
  # The OpenMP build takes the number of OpenMP threads of the process at every
  # call (num_cpu_avail() in common_thread.h of OpenBLAS).
  functions <- if (ALSCL:::.acl_openblas()$threads == "OpenMP") c("omp_get_max_threads", "omp_set_num_threads") else
    c("blas_get_num_procs", "blas_set_num_threads")
  threads <- function() as.integer(getExportedValue("RhpcBLASctl", functions[1L])())
  set_threads <- getExportedValue("RhpcBLASctl", functions[2L])
  skip_if(threads() < 3L, "fewer than three threads")
  started <- threads()
  withr::defer(set_threads(started))
  set_threads(2L)
  end <- ALSCL:::.acl_limit_openblas()
  expect_identical(threads(), 1L)
  end()
  expect_identical(threads(), 2L)
})

test_that("the limit covers one fit and ends with it, also after an error", {
  # With one core no processes are forked, which would set the limit again.
  withr::local_options(ALSCL.sd_cores = 1L)
  calls <- character()
  local_mocked_bindings(.acl_limit_openblas = function(...) {
    calls <<- c(calls, "limit")
    function() calls <<- c(calls, "end")
  }, .package = "ALSCL")
  fixture <- fit_fixture("ACL")
  expect_identical(calls, c("limit", "end"))
  local_mocked_bindings(.acl_fit_attempt = function(...) stop("the fit stopped"), .package = "ALSCL")
  calls <- character()
  args <- c(fixture$input, list(parameters = fixture$parameters, map = fixture$map, silent = TRUE))
  expect_error(do.call(run_acl, args), "the fit stopped")
  expect_identical(calls, c("limit", "end"))
})

test_that("forked processes start during the limit, also outside a fit", {
  skip_on_os("windows")
  calls <- character()
  local_mocked_bindings(.acl_limit_openblas = function(...) {
    calls <<- c(calls, "limit")
    function() calls <<- c(calls, "end")
  }, .package = "ALSCL")
  local_mocked_bindings(mclapply = function(X, ...) { calls <<- c(calls, "fork"); as.list(X) }, .package = "parallel")
  expect_identical(ALSCL:::.acl_mclapply(1:2, identity, 2L), list(1L, 2L))
  expect_identical(calls, c("limit", "fork", "end"))
  calls <- character()
  local_mocked_bindings(mclapply = function(...) stop("unable to fork"), .package = "parallel")
  expect_error(ALSCL:::.acl_mclapply(1:2, identity, 2L), "unable to fork")
  expect_identical(calls, c("limit", "end"))
})

test_that("new processes start with one thread and the settings of this session return", {
  skip_on_cran()
  settings <- c("OPENBLAS_NUM_THREADS", "OMP_NUM_THREADS")
  withr::local_envvar(OPENBLAS_NUM_THREADS = NA, OMP_NUM_THREADS = "8")
  read <- function() unname(Sys.getenv(settings, unset = NA))
  seen <- function(limit) {
    cl <- ALSCL:::.acl_start_processes(1L, limit)
    on.exit(parallel::stopCluster(cl))
    unname(parallel::clusterCall(cl, Sys.getenv, settings, unset = NA)[[1L]])
  }
  expect_identical(seen(TRUE), c("1", "1"))
  expect_identical(read(), c(NA, "8"))
  expect_identical(seen(FALSE), c(NA, "8"))
  local_mocked_bindings(makePSOCKcluster = function(...) stop("no connection"), .package = "parallel")
  expect_error(ALSCL:::.acl_start_processes(1L, TRUE), "no connection")
  expect_identical(read(), c(NA, "8"))
})

test_that("OpenBLAS runs one thread during the limit and its own number afterwards", {
  skip_on_cran()
  skip_if_not(ALSCL:::.acl_limits_openblas(), "R does not use OpenBLAS with several threads")
  skip_if(parallel::detectCores() < 2L, "one core")
  local_openblas_threads()
  a <- matrix(stats::rnorm(4e6), 2000)
  # Processor time divided by elapsed time is about one with one thread.
  threads <- function() {
    time <- system.time(for (i in 1:3) crossprod(a))
    sum(time[c("user.self", "sys.self")]) / time[["elapsed"]]
  }
  before <- threads()
  end <- ALSCL:::.acl_limit_openblas()
  withr::defer(end())
  expect_lt(threads(), 1.2)
  # A forked process can call the library, although it ran several threads
  # before. A process that does not end is stopped after 60 seconds.
  expect_true(ALSCL:::.acl_fork_safe(gui = "X11", front_ends = c("", "")))
  job <- parallel::mcparallel(threads())
  ratio <- parallel::mccollect(job, wait = FALSE, timeout = 60)[[1L]]
  if (is.null(ratio)) tools::pskill(job$pid)
  expect_type(ratio, "double")
  expect_lt(ratio, 1.2)
  end()
  after <- threads()
  expect_gt(before, 1.3)
  expect_gt(after, 1.3)
})
