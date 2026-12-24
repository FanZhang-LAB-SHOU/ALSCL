# Follow-ups of the review of release 2.5.4: what a seed restores, the
# verdict on a fit without stored diagnostics whose gradient is not finite,
# and the statements of the documentation on the bounds that starts
# change, the rows of M, the y axis of F and the von Bertalanffy growth
# increment.

# Run `call` after `consume` normal draws under `normal_kind` and return
# whether the generator kind and .Random.seed were restored, the next two
# normal deviates without the call (expected) and with it (actual).
audit_rng_after <- function(call, normal_kind, consume) {
  previous <- RNGkind()
  on.exit(suppressWarnings(do.call(RNGkind, as.list(previous))), add = TRUE)
  set.seed(4321, kind = "Mersenne-Twister", normal.kind = normal_kind, sample.kind = "Rejection")
  invisible(stats::rnorm(consume))
  expected <- stats::rnorm(2L)
  set.seed(4321, kind = "Mersenne-Twister", normal.kind = normal_kind, sample.kind = "Rejection")
  invisible(stats::rnorm(consume))
  kind <- RNGkind()
  seed <- .Random.seed
  call()
  list(restored = identical(RNGkind(), kind) && identical(.Random.seed, seed),
       expected = expected, actual = stats::rnorm(2L))
}

test_that("a seed restores the generator kind and .Random.seed of the session", {
  skip_on_cran()
  params <- initialize_params(nyear = 3, burn_in = 0)
  fixture <- fit_fixture("ACL")
  multistart <- c(fixture$input, list(parameters = fixture$parameters, map = fixture$map,
                                      ncores = 1, nstarts = 2, silent = TRUE))
  calls <- list(
    sim_data = function() utils::capture.output(sim_data(sim_cal(params), params, iter_range = 1L,
                                                         output_dir = withr::local_tempdir())),
    simulate_example_data = function() suppressMessages(simulate_example_data(seed = 7)),
    simulate_fit = function() simulate_fit(fixture$result, seed = 7),
    run_acl = function() do.call(run_acl, multistart))
  for (name in names(calls)) {
    # The default Inversion sampler, and Box-Muller after an even number of
    # draws: the random numbers of the session continue as without the call.
    for (setting in list(c("Inversion", 1L), c("Box-Muller", 2L))) {
      result <- audit_rng_after(calls[[name]], setting[1L], as.integer(setting[2L]))
      expect_true(result$restored, label = paste(name, setting[1L]))
      expect_identical(result$actual, result$expected, label = paste(name, setting[1L]))
    }
    # Box-Muller after an odd number of draws: the kind and .Random.seed are
    # restored, but R kept the second deviate of the pair outside
    # .Random.seed, so it is lost and the next deviate differs.
    result <- audit_rng_after(calls[[name]], "Box-Muller", 1L)
    expect_true(result$restored, label = name)
    expect_false(identical(result$actual[1L], result$expected[1L]), label = name)
    expect_identical(result$actual[1L], result$expected[2L], label = name)
  }
})

test_that("a fit without stored diagnostics fails the source screen when its gradient is not finite", {
  skip_on_cran()
  expect_false(exists(".acl_source_fit_verdict", envir = asNamespace("ALSCL"), inherits = FALSE))
  screen <- ALSCL:::.acl_source_screen
  fit <- fit_fixture("ACL")$result
  legacy <- fit
  legacy$diagnostics <- NULL
  expect_true(is.na(screen(legacy)))
  for (value in list(Inf, -Inf, NaN)) {
    bad <- legacy
    bad$gradient[1L] <- value
    expect_false(screen(bad))
    # The fields are read in the order gradient, max_abs_gradient,
    # final_outer_mgc, as in the numerical checks.
    bad <- legacy
    bad$gradient <- NULL
    bad$max_abs_gradient <- value
    expect_false(screen(bad))
    bad$max_abs_gradient <- NULL
    bad$final_outer_mgc <- value
    expect_false(screen(bad))
  }
  # NA (not available) and no gradient leave the status unknown.
  missing <- legacy
  missing$gradient[1L] <- NA
  expect_true(is.na(screen(missing)))
  missing$gradient <- missing$max_abs_gradient <- missing$final_outer_mgc <- NULL
  expect_true(is.na(screen(missing)))
  # A stored verdict is used as it is.
  stored <- fit
  stored$gradient[1L] <- Inf
  expect_true(screen(stored))
})

test_that("a starting value given in parameters changes the bounds that a fit derives from its starting values", {
  f <- fixture_frames()
  args <- c(f[c("data.CatL", "data.wgt", "data.mat")],
            list(rec.age = 1, nage = 4, M = 1, sel_L50 = 20, sel_L95 = 30))
  bounds <- function(model, ...) {
    config <- suppressWarnings(suppressMessages(
      ALSCL:::.acl_preflight(utils::modifyList(args, list(...)), model)$setup$config))
    c(lower_Linf = exp(config$parameters.L$log_Linf), upper_Linf = exp(config$parameters.U$log_Linf),
      upper_init_Z = exp(config$parameters.U$log_init_Z))
  }
  # The default start of log_init_Z, log(M + 0.3), raises the upper bound;
  # a start of log_init_Z keeps the default upper bound.
  expect_equal(bounds("acl")[["upper_init_Z"]], 2 * (1 + 0.3))
  expect_equal(bounds("acl", parameters = list(log_init_Z = log(0.5)))[["upper_init_Z"]],
               exp(create_parameters("acl")$parameters.U$log_init_Z))
  expect_equal(bounds("alscl", M = 10)[["upper_init_Z"]], 2 * (10 + 0.3))
  expect_equal(bounds("alscl", M = 10, parameters = list(log_init_Z = log(0.5)))[["upper_init_Z"]],
               exp(create_parameters("alscl")$parameters.U$log_init_Z))
  # In ACL, a start of Linf outside 0.7 to 2 times the largest midpoint
  # (57.5) sets the bounds of Linf from the data.
  expect_equal(unname(bounds("acl")[c("lower_Linf", "upper_Linf")]), c(10, 100))
  expect_equal(unname(bounds("acl", parameters = list(log_Linf = log(120)))[c("lower_Linf", "upper_Linf")]),
               c(10, 2 * 57.5))
})

test_that("if any row name of M is a number, all must be ages", {
  f <- fixture_frames()
  prepare <- function(M) do.call(ALSCL:::.acl_prepare_data,
    c(f[c("data.CatL", "data.wgt", "data.mat")], list(rec.age = 1, nage = 4, M = M, sel_L50 = 20, sel_L95 = 30)))
  M <- matrix(c(.8, .5, .3, .1), 4L, 5L, dimnames = list(c("1", "2", "adult", "4"), NULL))
  expect_error(prepare(M), paste0("row 3 is named \"adult\", which is not an age class of the model, ",
                                  "but the model reads row 3 as the age class 3."), fixed = TRUE)
  rownames(M) <- c("young", "juvenile", "adult", "old")
  expect_identical(prepare(M)$natural_mortality, prepare(unname(M))$natural_mortality)
})

test_that("the y axis of plot_fishing_mortality() includes zero and negative values", {
  skip_on_cran()
  # The default style, which sets y_zero = TRUE.
  old <- options(acl.theme = NULL)
  on.exit(options(old), add = TRUE)
  expect_true(acl_theme("y_zero"))
  fit <- fit_fixture("ACL")$result
  fit$report$F[1L, 1L] <- -0.01
  for (type in c("year", "age")) {
    built <- ggplot2::ggplot_build(plot_fishing_mortality(fit, type = type))
    lower <- vapply(built$layout$panel_params, function(panel) panel$y.range[1L], numeric(1))
    # The panel with the negative value starts at that value, the others at zero.
    expect_equal(lower, c(-0.01, rep(0, length(lower) - 1L)), label = type)
  }
})

test_that("the von Bertalanffy growth increment matches the documented values", {
  increment <- function(L) ALSCL:::.acl_growth_increment(L, 60, 0.2, 1, "von_bertalanffy")
  plain <- function(L) (60 - L) * (1 - exp(-0.2))
  below <- seq(1, 0.95 * 60, length.out = 200L)
  expect_lt(max(abs(increment(below) / plain(below) - 1)), 0.002)
  expect_equal(round(increment(60), 3), 0.075)
  expect_equal(round(increment(59.4), 3), 0.143)
  above <- increment(c(60, 60.5, 61, 65, 80))
  expect_true(all(above > 0) && all(diff(above) < 0))
})
