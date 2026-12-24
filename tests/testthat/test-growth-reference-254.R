# The reference curve of plot_compare_growth() (ref_data). nls() fits the von
# Bertalanffy curve with exact derivatives, so readings about a curve with t0
# near 0 give a reference curve; nls_start is checked and can name Linf, k
# and t0 in any order; and the warnings for a figure without a reference
# curve say why and what to do.

growth_reference_fits <- function() list(
  growth_plot_fixture(list(model_type = "ACL", age = 1:15, report = list(Linf = 60, vbk = 0.2, t0 = 0))),
  growth_plot_fixture(list(model_type = "ALSCL", age = 1:12, report = list(Linf = 60, vbk = 0.2, t0 = 0))))

# The left panel of a figure of plot_compare_growth(), and the reference curve
# in it.
growth_reference_panel <- function(plot)
  Filter(function(p) inherits(p, "ggplot") && "Model" %in% names(p$data) && !"Probability" %in% names(p$data),
         ALSCL:::.acl_patches(plot)$plots)[[1L]]
growth_reference_curve <- function(plot, name = "Von Bertalanffy curve from age readings") {
  data <- growth_reference_panel(plot)$data
  data[data$Model == name, c("Age", "Length")]
}

# Two readings at each age from 1 to 18, placed symmetrically about a von
# Bertalanffy curve with Linf 60 and k 0.2: the least-squares curve is that
# curve.
growth_reference_readings <- function(t0, spread = 1) {
  readings <- data.frame(Age = rep(1:18, each = 2))
  readings$Length <- 60 * (1 - exp(-0.2 * (readings$Age - t0))) + rep(c(-1, 1), 18) * spread
  readings
}

# The simulated readings of the article on model comparison (section "Mean
# length at age of both models").
growth_reference_article_readings <- function() {
  withr::local_seed(42, .rng_kind = "Mersenne-Twister", .rng_normal_kind = "Inversion")
  ref <- data.frame(Age = rep(1:15, each = 5))
  ref$Length <- VB_func(60, .2, 1/60, ref$Age) + stats::rnorm(nrow(ref), 0, 2)
  ref
}

test_that("the derivatives of the reference curve are those of the von Bertalanffy curve", {
  age <- c(0.5, 1:20)
  for (pars in list(c(60, 0.2, -0.5), c(45, 0.35, 1.3))) {
    value <- ALSCL:::.acl_vb_with_gradient(age, pars[1], pars[2], pars[3])
    expect_equal(c(value), VB_func(pars[1], pars[2], pars[3], age))
    env <- list2env(list(age = age, Linf = pars[1], k = pars[2], t0 = pars[3]))
    numerical <- attr(stats::numericDeriv(quote(Linf * (1 - exp(-k * (age - t0)))), c("Linf", "k", "t0"), env),
                      "gradient")
    expect_identical(colnames(attr(value, "gradient")), c("Linf", "k", "t0"))
    expect_equal(unname(attr(value, "gradient")), numerical, tolerance = 1e-6)
  }
})

test_that("readings about a curve with t0 near 0 give a reference curve", {
  skip_if_not_installed("patchwork")
  old <- options(acl.theme = NULL); on.exit(options(old), add = TRUE)
  fits <- growth_reference_fits()
  # With numerical derivatives, nls() stopped with "singular gradient" for
  # some of these readings: the spread 1 on Windows and on Linux with R 4.1,
  # and the spreads 0.7 and 1.3 on macOS.
  for (t0 in c(0, 1e-9, -1e-9, 1e-7)) for (spread in c(0, 0.7, 1, 1.3)) {
    readings <- growth_reference_readings(t0, spread)
    expect_no_warning(plot <- plot_compare_growth(fits[[1L]], fits[[2L]], ref_data = readings))
    curve <- growth_reference_curve(plot)
    expect_gt(nrow(curve), 1L)
    expect_equal(curve$Length, 60 * (1 - exp(-0.2 * (curve$Age - t0))), tolerance = 1e-6)
    expect_match(growth_reference_panel(plot)$labels$subtitle,
                 "with asymptotic length (Linf) 60.0 and growth rate parameter (k) 0.200 per year", fixed = TRUE)
  }
})

test_that("three exact readings at distinct ages fit a reference curve in different length units", {
  skip_if_not_installed("patchwork")
  fits <- growth_reference_fits()
  # The last pair is incomplete. The first three determine the curve.
  readings <- data.frame(Age = c(1, 6, 10, 99))
  for (Linf in c(0.006, 60, 60000)) {
    readings$Length <- VB_func(Linf, 0.2, 0, readings$Age)
    readings$Length[4] <- NA_real_
    expect_no_warning(plot <- plot_compare_growth(fits[[1L]], fits[[2L]], ref_data = readings))
    curve <- growth_reference_curve(plot)
    expect_gt(nrow(curve), 1L)
    expect_equal(curve$Length / Linf, -expm1(-0.2 * curve$Age), tolerance = 1e-9)
    expect_identical(growth_reference_panel(plot)$layers[[2L]]$data$Age, readings$Age[1:3])
  }
})

test_that("the readings of the article and of the help example give the same reference curves", {
  skip_if_not_installed("patchwork")
  old <- options(acl.theme = NULL); on.exit(options(old), add = TRUE)
  fits <- growth_reference_fits()
  # The figure of the article, with the subtitle of 2.5.4 before the change.
  plot <- plot_compare_growth(fits[[1L]], fits[[2L]], age_range = c(1, 15),
                              ref_data = growth_reference_article_readings(), ref_name = "Simulated age readings",
                              nls_start = list(Linf = 60, k = 0.2, t0 = 1/60))
  expect_match(growth_reference_panel(plot)$labels$subtitle,
               "Simulated age readings with asymptotic length (Linf) 61.4 and growth rate parameter (k) 0.181 per year",
               fixed = TRUE)
  # The age-length pairs of the help example, with the default starting values.
  obs <- data.frame(Age = c(1, 1, 2, 2, 3, 3, 4, 5, 6, 7), Length = c(20, 22, 30, 28, 38, 35, 42, 48, 50, 52))
  plot <- plot_compare_growth(fits[[1L]], fits[[2L]], ref_data = obs)
  expect_match(growth_reference_panel(plot)$labels$subtitle,
               "Von Bertalanffy curve from age readings with asymptotic length (Linf) 63.1 and growth rate parameter (k) 0.234 per year",
               fixed = TRUE)
})

test_that("nls_start can name Linf, k and t0 in any order", {
  skip_if_not_installed("patchwork")
  old <- options(acl.theme = NULL); on.exit(options(old), add = TRUE)
  fits <- growth_reference_fits()
  ref <- growth_reference_article_readings()
  curve <- function(start)
    growth_reference_curve(plot_compare_growth(fits[[1L]], fits[[2L]], ref_data = ref, nls_start = start))
  expected <- curve(list(Linf = 60, k = 0.2, t0 = 1/60))
  expect_gt(nrow(expected), 1L)
  expect_identical(curve(list(t0 = 1/60, k = 0.2, Linf = 60)), expected)
  expect_identical(curve(list(k = 0.2, Linf = 60, t0 = 1/60)), expected)
  # A named numeric vector, such as the coefficients of an earlier fit, is
  # accepted as well.
  expect_identical(curve(c(t0 = 1/60, Linf = 60, k = 0.2)), expected)
})

test_that("a wrong nls_start stops with a message that says what to give", {
  fits <- growth_reference_fits()
  readings <- growth_reference_readings(-0.5)
  message <- paste("nls_start must be NULL, a named list or a named numeric vector. Give one finite number for each of Linf, k and t0,",
                   "such as list(Linf = 60, k = 0.2, t0 = 0).")
  err <- tryCatch(plot_compare_growth(fits[[1L]], fits[[2L]], ref_data = readings,
                                      nls_start = list(Linf = 60, k = 0.2)), error = function(e) e)
  expect_identical(conditionMessage(err), message)
  expect_null(conditionCall(err))
  for (bad in list(list(Linf = 60, k = 0.2, t0 = 0, x = 1), list(L = 60, k = 0.2, t0 = 0),
                   list(Linf = NA, k = 0.2, t0 = 0), list(Linf = Inf, k = 0.2, t0 = 0),
                   list(Linf = "60", k = 0.2, t0 = 0), list(Linf = c(60, 61), k = 0.2, t0 = 0),
                   list(Linf = 60, k = 0.2, k = 0.3), list(60, 0.2, 0), c(60, 0.2, 0), "a",
                   list(Linf = matrix(60), k = 0.2, t0 = 0), data.frame(Linf = 60, k = 0.2, t0 = 0)))
    expect_error(plot_compare_growth(fits[[1L]], fits[[2L]], ref_data = readings, nls_start = bad),
                 message, fixed = TRUE)
})

test_that("reference ages and lengths must be finite numeric measurements or missing", {
  fits <- growth_reference_fits()
  expect_error(plot_compare_growth(fits[[1L]], fits[[2L]],
                                   ref_data = cbind(Age = 1:3, Length = c(5, 10, 12))),
               "Give ref_data as a data frame with columns 'Age' and 'Length'.", fixed = TRUE)
  for (bad in list(data.frame(Age = c(1, Inf), Length = c(5, 10)),
                   data.frame(Age = c(1, 2), Length = c("5", "10")))) {
    err <- tryCatch(plot_compare_growth(fits[[1L]], fits[[2L]], ref_data = bad), error = identity)
    expect_identical(conditionMessage(err), paste("Give finite numeric ages in ref_data$Age and lengths in",
      "ref_data$Length. Use NA for missing measurements."))
    expect_null(conditionCall(err))
  }
})

test_that("fewer than three distinct measured ages retain both model curves and the complete pairs", {
  skip_if_not_installed("patchwork")
  fits <- growth_reference_fits()
  pairs <- list(data.frame(Age = NA, Length = NA),
                data.frame(Age = c(1, 1, 2), Length = c(10, 12, NA)),
                data.frame(Age = c(1, 1, 2, NA), Length = c(10, 12, 21, 30)))
  reasons <- c("no complete age-length pairs", "complete pairs at only one age", "complete pairs at only two ages")
  for (i in seq_along(pairs)) {
    warnings <- list()
    plot <- withCallingHandlers(plot_compare_growth(fits[[1L]], fits[[2L]], ref_data = pairs[[i]]),
      warning = function(w) {
        warnings <<- c(warnings, list(w))
        invokeRestart("muffleWarning")
      })
    expect_length(warnings, 1L)
    expect_identical(conditionMessage(warnings[[1L]]), paste0("ref_data contains ", reasons[i],
      ", so the figure has no reference curve. Give both Age and Length at three or more distinct ages in ref_data."))
    expect_null(conditionCall(warnings[[1L]]))
    panel <- growth_reference_panel(plot)
    expect_equal(length(unique(panel$data$Model)), 2L)
    valid <- stats::complete.cases(pairs[[i]])
    expect_equal(panel$layers[[2L]]$data$Age, pairs[[i]]$Age[valid])
    expect_equal(panel$layers[[2L]]$data$Length, pairs[[i]]$Length[valid])
    expect_no_warning(ggplot2::ggplot_build(panel))
  }
})

test_that("a figure without a reference curve warns with the reason and what to do", {
  skip_if_not_installed("patchwork")
  old <- options(acl.theme = NULL); on.exit(options(old), add = TRUE)
  fits <- growth_reference_fits()
  # The warning of a call, after checking that the figure has no reference
  # curve.
  warning_of <- function(...) {
    caught <- NULL
    plot <- withCallingHandlers(plot_compare_growth(...), warning = function(w) {
      caught <<- w
      invokeRestart("muffleWarning")
    })
    expect_false("Von Bertalanffy curve from age readings" %in% growth_reference_panel(plot)$data$Model)
    expect_s3_class(caught, "warning")
    expect_null(conditionCall(caught))
    conditionMessage(caught)
  }

  # At k = 0 the first derivatives with respect to Linf and t0 are zero.
  # With enough distinct ages, a failed fit reports the reason from nls().
  readings <- growth_reference_readings(0)
  start <- list(Linf = 60, k = 0, t0 = 0)
  failure <- tryCatch(stats::nls(Length ~ ALSCL:::.acl_vb_with_gradient(Age, Linf, k, t0), data = readings,
                                 start = start,
                                 control = stats::nls.control(maxiter = 200)),
                      error = function(e) conditionMessage(e))
  expect_type(failure, "character")
  expect_identical(warning_of(fits[[1L]], fits[[2L]], ref_data = readings, nls_start = start), paste0(
    "nls() could not fit the von Bertalanffy curve to ref_data (", failure, "), so the figure has no ",
    "reference curve. Check the Age and Length values in ref_data, or try other starting values with nls_start."))

  # A curve that rises ever faster with age, with negative Linf and k.
  fit8 <- growth_plot_fixture(list(model_type = "ACL", age = 1:8, report = list(Linf = 60, vbk = 0.2, t0 = 0.1)))
  rising <- data.frame(Age = 1:6)
  rising$Length <- -60 * (1 - exp(0.2 * rising$Age)) + sin(rising$Age)
  expect_identical(warning_of(fit8, fit8, ref_data = rising, nls_start = list(Linf = -60, k = -0.2, t0 = 0)),
    paste("The von Bertalanffy curve fitted to ref_data has Linf = -51.1, k = -0.213 and t0 = -0.172, but a",
          "reference curve needs a positive Linf and k and a finite t0, so the figure has no reference curve.",
          "Check the Age and Length values in ref_data, or try other starting values with nls_start."))

  # t0 at or above the oldest age of the figure: that of age_range, or the
  # oldest fitted age without age_range.
  late <- data.frame(Age = 3:10)
  late$Length <- 60 * (1 - exp(-0.2 * (late$Age - 2))) + c(0.01, -0.01, 0.015, -0.01, 0.01, -0.015, 0.01, -0.01)
  expect_identical(warning_of(fit8, fit8, age_range = c(1, 1.5), ref_data = late,
                              nls_start = list(Linf = 60, k = 0.2, t0 = 2)),
    paste("The von Bertalanffy curve fitted to ref_data has t0 = 2, and the oldest age in age_range is 1.5.",
          "The curve is drawn only from age t0 on, so the figure has no reference curve. Set age_range to",
          "include ages above t0, or check the Age and Length values in ref_data."))
  fit3 <- growth_plot_fixture(list(model_type = "ACL", age = 1:3, report = list(Linf = 60, vbk = 0.2, t0 = 0)))
  older <- data.frame(Age = rep(5:15, each = 2))
  older$Length <- 60 * (1 - exp(-0.2 * (older$Age - 4))) + rep(c(-1, 1), 11)
  expect_match(warning_of(fit3, fit3, ref_data = older),
               "has t0 = 4, and the oldest fitted age is 3. The curve is drawn only from age t0 on", fixed = TRUE)

  # Both fits have one age class, the same, and age_range is not given.
  one <- growth_plot_fixture(list(model_type = "ACL", age = 3, report = list(Linf = 60, vbk = 0.2, t0 = 0)))
  expect_identical(warning_of(one, one, ref_data = growth_reference_readings(-0.5)),
    paste("Both fits have only age class 3, so there is no range of ages to draw the von Bertalanffy curve",
          "fitted to ref_data over, and the figure has no reference curve. Set age_range to a range of ages",
          "that contains 3."))
})
