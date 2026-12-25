# The number of threads of OpenBLAS changes results in the last digits, and a
# fit limits it to one. Many tests call internal functions outside a fit and
# compare the results, so the whole test run has the same limit.
openblas_limit <- new.env()
openblas_limit$end <- ALSCL:::.acl_limit_openblas()
withr::defer(openblas_limit$end(), testthat::teardown_env())

# Lift this limit until the end of a test.
local_openblas_threads <- function(env = parent.frame()) {
  openblas_limit$end()
  withr::defer(openblas_limit$end <- ALSCL:::.acl_limit_openblas(), envir = env)
}
