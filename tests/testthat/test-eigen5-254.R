# TMB older than 1.9.25 with RcppEigen 0.5.0 or later (Eigen 5), found in
# version 2.5.4: TMB 1.9.21 and older stop in their own headers when they
# compile the model templates with Eigen 5. The error then names the two
# versions and what to do (.acl_eigen5_message()); any other error of
# TMB::compile() passes unchanged. No test here compiles or loads a template:
# TMB::compile() is replaced by a function that fails, and the cache folder is
# a temporary one.

# The message for TMB 1.9.17 and RcppEigen 0.5.0.1-1, written out in full.
eigen5_expected <- paste0(
  "TMB 1.9.17 could not compile the model templates with RcppEigen 0.5.0.1-1, ",
  "which uses Eigen 5. Update TMB to 1.9.25 or later. Where that is not possible ",
  "(Windows with R 4.1 to 4.2.2), install RcppEigen 0.3.4.0.2 with ",
  "remotes::install_version(\"RcppEigen\", \"0.3.4.0.2\"). Then restart R and fit again.")

# Let TMB::compile() fail with `error` and report the given installed
# versions of TMB and RcppEigen, until the calling test ends.
eigen5_local_failure <- function(error, tmb, rcppeigen, env = parent.frame()) {
  testthat::local_mocked_bindings(compile = function(...) stop(error), .package = "TMB", .env = env)
  versions <- c(TMB = tmb, RcppEigen = rcppeigen)
  testthat::local_mocked_bindings(.acl_installed_version = function(package) versions[[package]],
                                  .package = "ALSCL", .env = env)
}

# Arguments of .acl_build() for the ACL template with a new, empty cache
# folder, which is removed when the calling test ends.
eigen5_build_args <- function(env = parent.frame()) {
  root <- tempfile("eigen5-cache-"); dir.create(root)
  withr::defer(unlink(root, recursive = TRUE), envir = env)
  list(src = system.file("extdata", "ACL.cpp", package = "ALSCL"),
       header = system.file("extdata", "model_math.hpp", package = "ALSCL"),
       root = root, dll = "ACL_eigen5test", framework = "CppAD")
}

# Files and folders in a folder, hidden ones included.
eigen5_entries <- function(folder) list.files(folder, all.files = TRUE, no.. = TRUE)

test_that("the message names TMB older than 1.9.25 with RcppEigen 0.5.0 or later", {
  eigen5_message <- ALSCL:::.acl_eigen5_message
  expect_match(eigen5_message("1.9.17", "0.5.0.1-1"), eigen5_expected, fixed = TRUE)
  expect_identical(eigen5_message("1.9.17", "0.5.0.1-1"), eigen5_expected)
  for (tmb in c("1.9.17", "1.9.21", "1.9.24")) {
    text <- eigen5_message(tmb, "0.5.0.1-1")
    expect_type(text, "character")
    expect_length(text, 1L)
    # Both versions as their packages write them, not as packageVersion() prints them.
    expect_match(text, paste0("^TMB ", gsub(".", "\\.", tmb, fixed = TRUE),
                              " could not compile the model templates with ",
                              "RcppEigen 0\\.5\\.0\\.1-1, which uses Eigen 5\\. "))
    expect_false(grepl("0.5.0.1.1", text, fixed = TRUE))
    expect_false(grepl("[^ -~]", text))  # printable ASCII only
  }
  # TMB 1.9.25 compiles the templates with Eigen 5, and RcppEigen 0.3.4.0.2
  # is the last version with Eigen 3.
  expect_null(eigen5_message("1.9.25", "0.5.0.1-1"))
  expect_null(eigen5_message("1.9.17", "0.3.4.0.2"))
  expect_null(eigen5_message("1.10.0", "0.5.0.1-1"))
  # Versions that cannot be read leave the error as it is.
  expect_null(eigen5_message(NULL, "0.5.0.1-1"))
  expect_null(eigen5_message("1.9.17", NA_character_))
  expect_null(eigen5_message("unknown", "0.5.0.1-1"))
  expect_null(eigen5_message(c("1.9.17", "1.9.21"), "0.5.0.1-1"))
})

test_that("installed versions are read as the packages write them", {
  expect_identical(ALSCL:::.acl_installed_version("RcppEigen"),
                   utils::packageDescription("RcppEigen")$Version)
  expect_identical(ALSCL:::.acl_installed_version("TMB"), utils::packageDescription("TMB")$Version)
  expect_null(ALSCL:::.acl_installed_version("ALSCLNoSuchPackage"))
})

test_that("a failed compile with TMB 1.9.17 and RcppEigen 0.5.0.1-1 names the cause", {
  args <- eigen5_build_args()
  eigen5_local_failure("Compilation failed", tmb = "1.9.17", rcppeigen = "0.5.0.1-1")
  error <- tryCatch(do.call(ALSCL:::.acl_build, args), error = identity)
  expect_s3_class(error, "error")
  expect_identical(conditionMessage(error),
                   paste0("TMB::compile() stopped: Compilation failed\n", eigen5_expected))
  expect_null(conditionCall(error))
  # The build folder is removed and no cache entry is left.
  expect_length(eigen5_entries(args$root), 0L)
})

test_that("the message keeps only the first line of the error of TMB::compile()", {
  args <- eigen5_build_args()
  eigen5_local_failure("Compilation failed\nmore output", tmb = "1.9.21", rcppeigen = "0.5.0.1-1")
  error <- tryCatch(do.call(ALSCL:::.acl_build, args), error = identity)
  expect_identical(conditionMessage(error),
                   paste0("TMB::compile() stopped: Compilation failed\n",
                          ALSCL:::.acl_eigen5_message("1.9.21", "0.5.0.1-1")))
  expect_length(eigen5_entries(args$root), 0L)
})

test_that("other versions let the error of TMB::compile() through unchanged", {
  original <- simpleError("Compilation failed",
                          call = quote(TMB::compile(cpp, flags = "-O2", openmp = FALSE)))
  for (versions in list(c("1.9.25", "0.5.0.1-1"), c("1.9.17", "0.3.4.0.2"))) {
    args <- eigen5_build_args()
    eigen5_local_failure(original, tmb = versions[[1]], rcppeigen = versions[[2]])
    error <- tryCatch(do.call(ALSCL:::.acl_build, args), error = identity)
    expect_identical(error, original)
    expect_length(eigen5_entries(args$root), 0L)
  }
})

test_that("the first fit stops with the message and leaves the cache folder empty", {
  cache <- tempfile("eigen5-cache-")
  withr::defer(unlink(cache, recursive = TRUE))
  withr::local_options(ALSCL.tmb.cache = cache)
  loaded <- names(getLoadedDLLs())
  eigen5_local_failure("Compilation failed", tmb = "1.9.17", rcppeigen = "0.5.0.1-1")
  expect_error(ALSCL:::.acl_compile("ACL"),
               paste0("TMB::compile() stopped: Compilation failed\n", eigen5_expected), fixed = TRUE)
  expect_length(eigen5_entries(cache), 0L)
  expect_identical(names(getLoadedDLLs()), loaded)
})
