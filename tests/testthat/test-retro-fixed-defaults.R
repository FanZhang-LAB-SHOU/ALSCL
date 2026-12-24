# The last time step moves the bin at which the cumulative survey index
# reaches 99 percent from 100 to 180. ACL therefore starts Linf at 110
# without that time step and at 198 with it.
retro_large_bins <- function() {
  x <- fixture_frames()
  for (nm in c("data.CatL", "data.wgt", "data.mat"))
    x[[nm]][[1L]] <- as.character(seq(100, 180, 10))
  x$data.CatL[-1L] <- 1
  x$data.CatL[1L, 2:6] <- 2000
  x$data.CatL[9L, 6L] <- 2000
  x
}

test_that("a fixed ACL Linf uses the full survey even after the largest fish disappear", {
  x <- retro_large_bins()
  x$M <- outer(c(.1, .2, .3, .4), 1:5)
  x$survey_q_age <- c(.5, 1, 1, 1)
  x$map <- list(log_Linf = factor(NA), log_init_Z = factor(NA), mean_log_R = factor(NA))
  # A bound is not a supplied start.
  x$parameters.U <- list(log_Linf = log(220), mean_log_R = 25)
  starts <- function(args) {
    tab <- inspect_parameters(args, "acl")
    tab$natural_start[match(names(x$map), tab$parameter)]
  }
  totals <- colSums(as.matrix(x$data.CatL[-1L]))
  expected <- c(198, .55, mean(totals) / .5)
  expect_equal(starts(x), expected)
  # Check the actual map and starts of each peel without compiling TMB.
  seen <- list()
  collect <- function(args) {
    seen[[length(seen) + 1L]] <<- starts(args)
    years <- as.numeric(names(args$data.CatL)[-1L])
    values <- seq_along(years)
    list(year = years, report = list(B = values, Rec = values, SSB = values, N = values),
         opt = list(par = c(log_vbk = 1), objective = 10, convergence = 0L),
         max_abs_gradient = 0, pdHess = TRUE, bound_hit = FALSE,
         diagnostics = list(numerical_ok = TRUE, natural_boundary = FALSE))
  }
  mock <- run_acl
  body(mock) <- quote(collect(mget(names(formals(mock)), envir = environment())))
  environment(mock) <- environment()
  local_mocked_bindings(run_acl = mock, .package = "ALSCL")
  result <- retro_acl(x, nyear = 2, silent = TRUE)
  expect_equal(nrow(result$errors), 0L)
  expect_equal(seen, rep(list(expected), 3L))

  seen <- list()
  retro_model(x, nyear = 1, model_type = "ACL", silent = TRUE,
              parameters = list(log_Linf = log(170), mean_log_R = log(500)))
  expect_equal(seen, rep(list(c(170, .55, 500)), 2L))

  # Free parameters still start from each peel's data.
  seen <- list()
  retro_acl(x, nyear = 1, map = NULL, silent = TRUE)
  expect_equal(seen[[1L]], expected)
  expect_equal(seen[[2L]], c(110, .55, mean(totals[1:4]) / .5))
})

test_that("retrospective defaults respect the model and keep existing starting values", {
  x <- retro_large_bins()
  x$map <- list(log_Linf = factor(NA))
  x$parameters <- list(log_vbk = log(.3))
  fixed <- ALSCL:::.acl_retro_fixed_scalars(x, "acl")
  expect_equal(exp(fixed$parameters$log_Linf), 198)
  expect_identical(fixed$parameters$log_vbk, x$parameters$log_vbk)
  expect_identical(ALSCL:::.acl_retro_fixed_scalars(x, "alscl"), x)
  # With the default length range, use ACL's ordinary Linf start.
  ordinary <- fixture_frames()
  ordinary$map <- x$map
  expect_equal(exp(ALSCL:::.acl_retro_fixed_scalars(ordinary, "acl")$parameters$log_Linf), 60)
  # If preparation fails, retro_model() still records the errors from the fits.
  x$M <- -1
  expect_identical(ALSCL:::.acl_retro_fixed_scalars(x, "acl"), x)
  expect_error(retro_acl(x, nyear = 1, silent = TRUE),
               "The full model and every retrospective peel failed.", fixed = TRUE)
})
