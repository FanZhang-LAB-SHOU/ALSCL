# Fixes of version 2.5.4 found by three close readings of release 2.5.3: the
# reading of survey tables (R3), the statistics that judge fits and their help
# (R4) and the plots (R5). Each test fails on 2.5.3.

# One small ACL fit for the whole file (every parameter other than
# mean_log_R is fixed), and the inputs it was fitted to.
fixes254_fit <- local({
  fit <- NULL
  function() {
    if (is.null(fit)) fit <<- fit_fixture("ACL")
    fit
  }
})
# The text of a help page, with the white space of the Rd source collapsed.
fixes254_rd <- function(name) gsub("\\s+", " ", paste(as.character(test_rd_database()[[name]]), collapse = ""))

# A hand-made ACL result with a recipe, for compare_models(): the fitted
# index equals the observations times a factor, and the numerical checks
# pass. `args` replaces entries of the recipe.
fixes254_cmp_fit <- function(objective = 10, args = list(), model = "acl") {
  d <- fixture_frames()$data.CatL
  observed <- as.matrix(d[-1L])
  recipe <- list(schema_version = 1L, model = model,
                 args = list(M = 0.2, sel_L50 = 20, sel_L95 = 30, parameters = NULL, map = NULL,
                             F_structure = "group_year"))
  recipe$args[names(args)] <- args
  list(model_type = toupper(model), year = 2000:2004, age = 1:4, F_structure = "group_year",
    len_label = as.character(d[[1L]]), len_mid = c(10, 22.5, 27.5, 32.5, 37.5, 42.5, 47.5, 52.5, 57.5),
    observations = observed,
    report = list(Elog_index = log(observed * rep(c(.9, 1.1), length.out = length(observed)))),
    opt = list(par = c(mean_log_R = 1), objective = objective, convergence = 0L),
    convergence_code = 0L, converge = "converged", pdHess = TRUE,
    bound_hit = FALSE, gradient = 1e-8, max_abs_gradient = 1e-8,
    diagnostics = list(numerical_ok = TRUE, natural_boundary = FALSE, issues = character()),
    recipe = recipe)
}
fixes254_compare <- function(a, b, names = c("first", "second")) {
  out <- NULL
  utils::capture.output(out <- suppressWarnings(compare_models(a, b, fixture_frames()$data.CatL,
                                                               names[1L], names[2L])))
  out
}

# R4: statistics that judge fits ---------------------------------------------

test_that("compare_models() gives no preference when the maps of the random effects differ (R4 1)", {
  a <- fixes254_cmp_fit(10)
  # Same recipe: AIC still names the fit with the lower AIC.
  x <- fixes254_compare(a, fixes254_cmp_fit(20))
  expect_true(x$comparison$eligible)
  expect_identical(x$comparison$preferred, "first")
  # Recruitment deviations restricted by the map, with their SD and
  # correlation fixed as the map requires: no preference, through the map
  # alone.
  restricted_args <- list(
    map = list(log_std_log_R = factor(NA), logit_log_R = factor(NA), dev_log_R = factor(c(NA, NA, 3:5))),
    parameters = list(log_std_log_R = log(0.3)))
  restricted <- fixes254_cmp_fit(20, restricted_args)
  expect_warning(output <- utils::capture.output(x <- compare_models(a, restricted, fixture_frames()$data.CatL,
                                                                     "free R", "restricted R")),
                 "Automatic model preference withheld")
  expect_false(x$comparison$eligible)
  expect_null(x$comparison$preferred)
  expect_true(x$comparison$data_verified)
  expect_identical(x$comparison$issues, paste(
    "the fits differ in the map of the recruitment deviations (dev_log_R: free and restricted by the map).",
    "The objective keeps the density of the complete arrays of random effects whatever the map,",
    "so the objectives (and AIC) are not comparable"))
  expect_identical(x$comparison$reason, "the fits differ in assumptions that the objective cannot compare; see issues")
  expect_match(paste(output, collapse = " "),
               "no preference: the fits differ in the maps of the random effects, which AIC cannot compare",
               fixed = TRUE)
  # AIC and BIC are still reported.
  expect_equal(x$comparison$delta_aic, 20)
  expect_true(all(c("AIC", "BIC", "Delta AIC") %in% x$summary$Metric))
  # Two different maps, and two maps of different arrays in one sentence.
  tied <- fixes254_cmp_fit(10, utils::modifyList(restricted_args, list(map = list(dev_log_R = factor(c(1, 1, 3:5))))))
  x <- fixes254_compare(tied, restricted)
  expect_null(x$comparison$preferred)
  expect_match(x$comparison$issues, "(dev_log_R: different maps)", fixed = TRUE)
  both <- fixes254_cmp_fit(20, utils::modifyList(restricted_args, list(map = list(
    log_std_log_N0 = factor(NA), dev_log_N0 = factor(c(NA, 1:3))))))
  x <- fixes254_compare(a, both)
  expect_match(x$comparison$issues, paste("the fits differ in the map of the recruitment deviations",
    "(dev_log_R: free and restricted by the map) and the map of the initial deviations",
    "(dev_log_N0: free and restricted by the map)."), fixed = TRUE)
  # Even with identical maps, the density of the fixed deviations changes
  # when the fixed SD changes. The raw AIC difference remains available.
  x <- fixes254_compare(fixes254_cmp_fit(10, restricted_args),
    fixes254_cmp_fit(20, utils::modifyList(restricted_args, list(parameters = list(log_std_log_R = log(0.4))))))
  expect_false(x$comparison$eligible)
  expect_null(x$comparison$preferred)
  expect_match(x$comparison$issues, "recruitment deviations (dev_log_R)", fixed = TRUE)
  expect_equal(x$comparison$delta_aic, 20)
  # ACL and ALSCL with the default fixes of each model are compared.
  alscl <- fixes254_cmp_fit(20, model = "alscl")
  x <- fixes254_compare(a, alscl)
  expect_true(x$comparison$eligible)
  expect_identical(x$comparison$preferred, "first")
  # A fit without a recipe gives no preference, and the verdict says that
  # its assumptions could not be read, not that they differ.
  bare <- a; bare$recipe <- NULL
  expect_warning(output <- utils::capture.output(x <- compare_models(bare, fixes254_cmp_fit(20),
                                                                     fixture_frames()$data.CatL, "first", "second")),
                 "could not be read from a stored recipe")
  expect_null(x$comparison$preferred)
  expect_match(x$comparison$issues, "the settings of first could not be read from a stored recipe", fixed = TRUE)
  expect_identical(x$comparison$reason, "the assumptions of the fits could not be checked; see issues")
  expect_match(paste(output, collapse = " "),
               "no preference: the assumptions of first could not be read from a stored recipe", fixed = TRUE)
  # Several reasons in one verdict, and a failed fit with different assumptions.
  output <- utils::capture.output(suppressWarnings(compare_models(a, fixes254_cmp_fit(20,
    utils::modifyList(restricted_args, list(M = 0.4))), fixture_frames()$data.CatL)))
  expect_match(paste(output, collapse = " "),
               "the fits differ in the maps of the random effects and M, which AIC cannot compare", fixed = TRUE)
  failed <- restricted; failed$pdHess <- FALSE
  x <- fixes254_compare(a, failed)
  expect_identical(x$comparison$reason, paste("data not verified or a fit failed the convergence diagnostics, and the",
    "fits differ in assumptions that the objective cannot compare; see issues"))
  # The help says so.
  rd <- fixes254_rd("compare_models.Rd")
  expect_match(rd, "No preference is given either when the two fits differ in assumptions that the objective cannot compare",
               fixed = TRUE)
})

test_that("only the active scales of a restricted process must agree", {
  tied <- factor(c(1, 1, 3:5))
  r <- list(map = list(dev_log_R = tied, log_std_log_R = factor(NA), logit_log_R = factor(NA)))
  a <- fixes254_cmp_fit(10, r)
  # Default and supplied values agree on the natural scale, also across
  # models and under the symmetric correlation range.
  r$structure <- list(correlation_range = "symmetric")
  expect_true(fixes254_compare(a, fixes254_cmp_fit(20, r))$comparison$eligible)
  r$parameters <- list(log_std_log_R = log(.2), logit_log_R = qlogis(.875), log_std_log_F = log(.1))
  expect_identical(fixes254_compare(a, fixes254_cmp_fit(20, r))$comparison$preferred, "first")
  r$parameters$logit_log_R <- qlogis(.75)
  expect_false(fixes254_compare(a, fixes254_cmp_fit(20, r))$comparison$eligible)
  s <- list(map = list(dev_log_R = tied, log_sigma_log_R = factor(NA), logit_log_R = factor(NA)))
  expect_false(fixes254_compare(a, fixes254_cmp_fit(20, s, "alscl"))$comparison$eligible)
  s$parameters <- list(log_sigma_log_R = log(.2), logit_log_R = qlogis(.75))
  expect_true(fixes254_compare(a, fixes254_cmp_fit(20, s, "alscl"))$comparison$eligible)

  n <- list(map = list(dev_log_N0 = factor(c(NA, 1, 2)), log_std_log_N0 = factor(NA)))
  a <- fixes254_cmp_fit(10, n)
  n$parameters <- list(log_std_log_N0 = log(.3))
  expect_match(fixes254_compare(a, fixes254_cmp_fit(20, n))$comparison$issues, "dev_log_N0")
  for (model in c("acl", "alscl")) {
    group <- if (model == "acl") "logit_log_F_a" else "logit_log_F_l"
    f <- list(map = list(dev_log_F = rep(tied, if (model == "acl") 4 else 9),
                         logit_log_F_y = factor(NA)))
    f$map[[group]] <- factor(NA)
    a <- fixes254_cmp_fit(10, f, model)
    f$parameters <- stats::setNames(list(qlogis(.1)), group)
    expect_match(fixes254_compare(a, fixes254_cmp_fit(20, f, model))$comparison$issues, "dev_log_F")
    # With F shared by groups, its group correlation is inactive.
    f$map$dev_log_F <- tied
    f$F_structure <- "year"
    a <- fixes254_cmp_fit(10, f, model)
    f$parameters[[group]] <- qlogis(.3)
    b <- fixes254_cmp_fit(20, f, model)
    a$F_structure <- b$F_structure <- "year"
    expect_true(fixes254_compare(a, b)$comparison$eligible)
    b$recipe$args$parameters$logit_log_F_y <- qlogis(.4)
    expect_false(fixes254_compare(a, b)$comparison$eligible)
  }
})

test_that("a density constant alone cannot select a fit with fixed recruitment deviations", {
  skip_on_cran()
  base <- fixes254_fit()
  fit <- function(sd) {
    p <- base$parameters
    p$log_std_log_R <- log(sd)
    map <- base$map
    map$dev_log_R <- factor(rep(NA, 5))
    do.call(run_acl, c(base$input, list(parameters = p, map = map, silent = TRUE)))
  }
  a <- fit(.2)
  b <- fit(.4)
  expect_true(a$diagnostics$numerical_ok && b$diagnostics$numerical_ok)
  expect_equal(a$report$Elog_index, b$report$Elog_index, tolerance = 1e-6)
  expect_warning(utils::capture.output(x <- compare_models(a, b, base$input$data.CatL)),
                 "Automatic model preference withheld")
  expect_equal(x$comparison$delta_aic, 2 * 5 * log(2), tolerance = 1e-6)
  expect_null(x$comparison$preferred)
  expect_true(is.na(x$correlation$Correlation[x$correlation$Quantity == "Rec"]))
  expect_no_warning(utils::capture.output(same <- compare_models(a, a, base$input$data.CatL)))
  expect_true(same$comparison$eligible)
})

test_that("compare_models() compares fits that differ in a process SD or correlation by AIC (R4 1)", {
  a <- fixes254_cmp_fit(10)
  sd3 <- list(map = list(log_std_log_R = factor(NA)), parameters = list(log_std_log_R = log(0.3)))
  sd4 <- list(map = list(log_std_log_R = factor(NA)), parameters = list(log_std_log_R = log(0.4)))
  # A standard deviation estimated in one fit and fixed in the other: nested
  # models on the same marginal likelihood.
  expect_silent(utils::capture.output(x <- compare_models(a, fixes254_cmp_fit(20, sd3),
                                                          fixture_frames()$data.CatL, "first", "second")))
  expect_true(x$comparison$eligible)
  expect_identical(x$comparison$preferred, "first")
  expect_length(x$comparison$issues, 0L)
  expect_identical(x$comparison$reason, NA_character_)
  # Fixed at 0.3 in one fit and at 0.4 in the other; the second fit has the
  # lower AIC.
  x <- fixes254_compare(fixes254_cmp_fit(20, sd3), fixes254_cmp_fit(10, sd4))
  expect_true(x$comparison$eligible)
  expect_identical(x$comparison$preferred, "second")
  expect_length(x$comparison$issues, 0L)
  # An AIC difference below 2 gives the usual reason.
  x <- fixes254_compare(fixes254_cmp_fit(10, sd3), fixes254_cmp_fit(10.5, sd4))
  expect_true(x$comparison$eligible)
  expect_null(x$comparison$preferred)
  expect_identical(x$comparison$reason, "absolute AIC difference below 2")
  expect_length(x$comparison$issues, 0L)
  # A released default fix of ACL (the F correlation over time), and an
  # estimated correlation of the recruitment deviations fixed in the other fit.
  x <- fixes254_compare(a, fixes254_cmp_fit(20, list(map = list(logit_log_F_y = NULL))))
  expect_true(x$comparison$eligible)
  expect_identical(x$comparison$preferred, "first")
  expect_length(x$comparison$issues, 0L)
  x <- fixes254_compare(a, fixes254_cmp_fit(20, list(map = list(logit_log_R = factor(NA)))))
  expect_identical(x$comparison$preferred, "first")
  # The help says so, and no longer lists these settings in the rule.
  rd <- fixes254_rd("compare_models.Rd")
  expect_match(rd, paste("Two fits in which a process standard deviation or correlation is fixed in one and",
                         "estimated in the other are compared by AIC"), fixed = TRUE)
  expect_no_match(rd, "the values at which they are fixed", fixed = TRUE)
  expect_no_match(rd, "ACL and ALSCL fitted with their defaults are compared", fixed = TRUE)
})

test_that("compare_models() gives no preference when M or survey catchability differ (R4 2)", {
  a <- fixes254_cmp_fit(10)
  x <- fixes254_compare(a, fixes254_cmp_fit(20, list(M = 0.4)), c("M = 0.2", "M = 0.4"))
  expect_false(x$comparison$eligible)
  expect_null(x$comparison$preferred)
  expect_match(x$comparison$issues, "different natural mortality rates (M)", fixed = TRUE)
  # The same M in another form is the same assumption.
  x <- fixes254_compare(a, fixes254_cmp_fit(20, list(M = matrix(0.2, 4, 1))))
  expect_identical(x$comparison$preferred, "first")
  x <- fixes254_compare(a, fixes254_cmp_fit(20, list(sel_L50 = 22)))
  expect_null(x$comparison$preferred)
  expect_match(x$comparison$issues, "different survey catchability at length", fixed = TRUE)
  # survey_q equal to the logistic curve of sel_L50 and sel_L95.
  logistic <- stats::plogis(log(19) * (a$len_mid - 20) / 10)
  x <- fixes254_compare(a, fixes254_cmp_fit(20, list(survey_q = logistic, sel_L50 = NULL, sel_L95 = NULL)))
  expect_identical(x$comparison$preferred, "first")
  x <- fixes254_compare(a, fixes254_cmp_fit(20, list(survey_q_age = c(0.5, 1, 1, 1))))
  expect_null(x$comparison$preferred)
  expect_match(x$comparison$issues, "survey selectivity at age (survey_q_age)", fixed = TRUE)
  x <- fixes254_compare(a, fixes254_cmp_fit(20, list(survey_q_age = rep(1, 4))))
  expect_identical(x$comparison$preferred, "first")
  # The printed verdict gives the reason.
  output <- utils::capture.output(suppressWarnings(compare_models(a, fixes254_cmp_fit(20, list(M = 0.4)),
                                                                  fixture_frames()$data.CatL)))
  expect_true(any(grepl("no preference: the fits differ in M, which AIC cannot", output, fixed = TRUE)))
  expect_false(any(grepl("has lower AIC", output)))
})

test_that("compare_models() keeps fit_metrics at full precision and defines SD_log_resid (R4 3, R4 5)", {
  a <- fixes254_cmp_fit(10); b <- fixes254_cmp_fit(20)
  d <- fixture_frames()$data.CatL
  # A survey index divided by 1000 has fit statistics below 1e-4.
  d[-1L] <- d[-1L] / 1000
  a$observations <- b$observations <- as.matrix(d[-1L])
  a$report$Elog_index <- log(a$observations * 1.01)
  b$report$Elog_index <- log(b$observations * 0.98)
  utils::capture.output(x <- compare_models(a, b, d))
  full <- ALSCL:::.acl_survey_metrics(d, a)
  expect_identical(x$fit_metrics[[2L]], unname(full[c("MSE", "RMSE", "MAE", "Rsquared", "MAPE", "SMAPE", "SD_log_resid")]))
  expect_true(all(x$fit_metrics[[2L]][1:3] > 0))
  expect_true(x$fit_metrics[[2L]][1L] < 1e-4)
  expect_identical(x$fit_metrics$Metric, c("MSE", "RMSE", "MAE", "R2", "MAPE", "SMAPE", "SD_log_resid"))
  rd <- fixes254_rd("compare_models.Rd")
  expect_match(rd, "SD_log_resid, the sample standard deviation of the log residuals", fixed = TRUE)
  expect_match(rd, "at full precision", fixed = TRUE)
})

test_that("the help states the residual standard deviation that a script reproduces (R4 4)", {
  for (page in c("check_fit.Rd", "residuals.alscl_fit.Rd")) {
    rd <- fixes254_rd(page)
    expect_false(grepl("0.91 to 0.96", rd, fixed = TRUE))
    expect_match(rd, "0.94 to 0.98", fixed = TRUE)
  }
  expect_match(fixes254_rd("residuals.alscl_fit.Rd"),
               "in each of these 47 the standard deviation of the standardized conditional residuals was below one",
               fixed = TRUE)
})

test_that("the help separates the convergence diagnostics from the optimizer code (R4 6)", {
  rd <- fixes254_rd("run_acl.Rd")
  expect_false(grepl("Besides the optimizer code", rd, fixed = TRUE))
  expect_match(rd, "not the raw optimizer code, which is reported separately", fixed = TRUE)
})

test_that("summarize_simulations() defines bias, relative_bias and rmse (R4 7)", {
  rd <- fixes254_rd("summarize_simulations.Rd")
  expect_match(rd, "bias is the mean of estimate minus true value", fixed = TRUE)
  expect_match(rd, "relative_bias is the mean of (estimate - true value) / true value", fixed = TRUE)
  expect_match(rd, "which reports the median relative error", fixed = TRUE)
  expect_match(fixes254_rd("self_test.Rd"), "which is the mean of estimate minus true value", fixed = TRUE)
})

test_that("the help of diagnostic_metrics() and diagnose_model() gives scale, AIC, BIC and rows (R4 8)", {
  rd <- fixes254_rd("diagnostic_metrics.Rd")
  expect_match(rd, "median of the lognormal observation distribution", fixed = TRUE)
  expect_match(rd, "2 * k + 2 * objective", fixed = TRUE)
  expect_match(rd, "number of positive observations", fixed = TRUE)
  rd <- fixes254_rd("diagnose_model.Rd")
  expect_match(rd, "Covariance condition number (the largest over the smallest eigenvalue", fixed = TRUE)
  expect_match(rd, "Highly correlated parameter pairs", fixed = TRUE)
  bare <- fixes254_cmp_fit(); bare$diagnostics <- NULL
  output <- utils::capture.output(print(diagnose_model(fixture_frames()$data.CatL, bare)))
  expect_true(any(grepl("Explained Variance Score:", output, fixed = TRUE)))
  expect_true(any(grepl("Max Error:", output, fixed = TRUE)))
})

test_that("a coefficient of variation near zero is a parameter at its limit in practice (R4 9)", {
  fit <- list(model_type = "ALSCL",
              opt = list(par = c(log_cv_grow = -10.83, log_sigma_index = -0.55)),
              max_abs_gradient = 1e-8, convergence_code = 0L, pdHess = TRUE, bound_hit = FALSE)
  limits <- ALSCL:::.acl_limit_parameters(fit)
  expect_identical(limits$parameter, "log_cv_grow")
  expect_identical(limits$description, "log_cv_grow = -10.8 (coefficient of variation 1.98 x 10^-5)")
  expect_match(limits$advice, "so the variance of the growth increment is estimated at zero", fixed = TRUE)
  diagnostics <- ALSCL:::.acl_fit_diagnostics(fit)
  natural <- diagnostics$natural_parameters
  expect_identical(natural$scale[natural$parameter == "log_cv_grow"], "CV")
  expect_true(natural$near_boundary[natural$parameter == "log_cv_grow"])
  expect_false(diagnostics$numerical_ok)
  expect_true(any(grepl("parameter at its limit in practice: log_cv_grow", diagnostics$issues, fixed = TRUE)))
  # cv_len is checked as well; a value above the threshold is not.
  fit$opt$par <- c(log_cv_len = -9.5)
  expect_identical(ALSCL:::.acl_limit_parameters(fit)$parameter, "log_cv_len")
  fit$opt$par <- c(log_cv_len = log(0.1))
  expect_identical(nrow(ALSCL:::.acl_limit_parameters(fit)), 0L)
  expect_match(fixes254_rd("run_acl.Rd"), "deviation or of a coefficient of variation (cv_len, and cv_grow of ALSCL) below -9",
               fixed = TRUE)
})

# R5: plots -------------------------------------------------------------------

# The geoms of a plot and the data of each layer.
fixes254_layers <- function(p) {
  lapply(p$layers, function(layer) list(geom = class(layer$geom)[1L],
    data = if (is.data.frame(layer$data)) layer$data else p$data, params = layer$aes_params))
}

test_that("predicted catch and F are drawn so that they differ from estimates (R5 1)", {
  fit <- fixes254_fit()$result
  last <- max(fit$year)
  # Bars: the predicted time step has a light fill and a dashed outline.
  res <- plot_catch(fit, geom = "bar", return_data = TRUE)
  expect_identical(names(res$data), c("CN", "Year", "extrapolated"))
  expect_identical(res$data$extrapolated, fit$year == last)
  expect_identical(res$data$extrapolated,
                   extract_estimates(fit, "CN")$extrapolated)
  layers <- fixes254_layers(res$plot)
  bars <- layers[vapply(layers, function(l) l$geom == "GeomCol", logical(1))]
  expect_length(bars, 2L)
  expect_identical(bars[[2L]]$data$Year, last)
  expect_identical(bars[[2L]]$params$linetype, "dashed")
  expect_equal(bars[[2L]]$params$alpha, 0.35)
  expect_match(res$plot$labels$caption, "Light bars with dashed outlines: predicted values, which no survey observation informs.",
               fixed = TRUE)
  # Lines: the segment into the last time step is dashed.
  p <- plot_catch(fit, geom = "line", se = TRUE, title = "My title")
  expect_identical(p$labels$title, "My title")
  lines <- Filter(function(l) l$geom == "GeomLine", fixes254_layers(p))
  expect_length(lines, 2L)
  expect_identical(lines[[2L]]$data$Year, tail(fit$year, 2L))
  expect_identical(lines[[2L]]$params$linetype, "22")
  expect_match(p$labels$caption, "^Dashed lines and open points: predicted values")
  # Without observations in the last two time steps, three are predicted.
  g <- fit; g$observations[, 4:5] <- NA
  res <- plot_catch(g, type = "CNA", return_data = TRUE)
  expect_identical(sort(unique(res$data$Year[res$data$extrapolated])), fit$year[3:5])
  # F over time and F at age.
  p <- plot_fishing_mortality(fit)
  lines <- Filter(function(l) l$geom == "GeomLine", fixes254_layers(p))
  expect_identical(sort(unique(lines[[2L]]$data$Year)), tail(fit$year, 2L))
  res <- plot_fishing_mortality(fit, type = "age", return_data = TRUE)
  lines <- Filter(function(l) l$geom == "GeomLine", fixes254_layers(res$plot))
  expect_identical(unique(lines[[2L]]$data$Year), last)
  expect_true("extrapolated" %in% names(res$data))
  expect_match(res$plot$labels$caption, "Dashed lines", fixed = TRUE)
  # Relative catch, and the classic style.
  expect_match(plot_relative_catch(fit)$labels$caption, "Dashed lines", fixed = TRUE)
  old <- acl_theme_set(style = "classic")
  on.exit(do.call(acl_theme_set, old), add = TRUE)
  expect_match(plot_catch(fit)$labels$caption, "Dashed lines", fixed = TRUE)
  do.call(acl_theme_set, old)
  # Comparison plots: dotted lines and open points, and only catch is marked.
  res <- plot_compare_ts(fit, fit, c("SSB", "CN"), model1_name = "A", model2_name = "B", return_data = TRUE)
  expect_identical(res$data$extrapolated, res$data$Quantity == "Catch in numbers" & res$data$Year == last)
  layers <- fixes254_layers(res$plot)
  expect_true(any(vapply(layers, function(l) identical(l$params$linetype, "dotted"), logical(1))))
  points <- Filter(function(l) l$geom == "GeomPoint", layers)
  expect_identical(points[[1L]]$params$shape, 21)
  expect_match(res$plot$labels$caption, "Dotted lines and open points", fixed = TRUE)
  p <- plot_compare_F_ts(fit, fit, model1_name = "A", model2_name = "B")
  points <- Filter(function(l) l$geom == "GeomPoint", fixes254_layers(p))
  expect_identical(points[[2L]]$params$shape, 21)
  expect_identical(unique(points[[2L]]$data$Year), last)
  expect_match(p$labels$caption, "A takes the maximum across 4 ages and B the maximum across 4 ages.\nDotted lines and open points",
               fixed = TRUE)
  # No predicted step, no caption.
  expect_null(plot_SSB(fit)$labels$caption)
})

# Open points of predicted time steps: point layers with shape 21.
fixes254_open_points <- function(p)
  Filter(function(l) l$geom == "GeomPoint" && identical(l$params$shape, 21), fixes254_layers(p))

test_that("predicted time steps of one fit carry open points on a time axis (R5 1)", {
  withr::local_options(list(acl.theme = NULL))
  fit <- fixes254_fit()$result
  last <- max(fit$year)
  # Catch at age: one open point per age class at the last time step.
  p <- plot_catch(fit, type = "CNA")
  points <- fixes254_open_points(p)
  expect_length(points, 1L)
  expect_identical(unique(points[[1L]]$data$Year), last)
  expect_identical(nrow(points[[1L]]$data), nlevels(p$data$AgeGroup))
  # Total catch as a line with intervals: the point is white with the colour
  # of the line and is drawn above the ribbon.
  p <- plot_catch(fit, geom = "line", se = TRUE)
  layers <- fixes254_layers(p)
  points <- fixes254_open_points(p)
  expect_length(points, 1L)
  expect_identical(points[[1L]]$data$Year, last)
  expect_identical(points[[1L]]$params$fill, "white")
  expect_identical(points[[1L]]$params$colour, layers[[1L]]$params$colour)
  expect_equal(points[[1L]]$params$size, acl_theme("point_size"))
  expect_identical(layers[[length(layers)]]$geom, "GeomPoint")
  expect_true(max(which(vapply(layers, function(l) l$geom == "GeomRibbon", logical(1)))) < length(layers))
  expect_identical(p$labels$caption, "Dashed lines and open points: predicted values, which no survey observation informs.")
  # F over time and relative catch have them too; F at age (one panel per
  # time step) and bars do not.
  expect_length(fixes254_open_points(plot_fishing_mortality(fit)), 1L)
  expect_length(fixes254_open_points(plot_relative_catch(fit)), 1L)
  expect_length(fixes254_open_points(plot_catch(fit, geom = "line")), 1L)
  age <- plot_fishing_mortality(fit, type = "age")
  expect_length(fixes254_open_points(age), 0L)
  expect_match(age$labels$caption, "^Dashed lines: predicted values")
  expect_length(fixes254_open_points(plot_catch(fit, geom = "bar")), 0L)
  # A line of a single time step is already a point: it is opened, not
  # drawn twice.
  d <- data.frame(Year = c(2000, 2001, 2002, 2002), y = 1:4, g = c("a", "a", "a", "b"),
                  extrapolated = c(FALSE, FALSE, TRUE, TRUE))
  q <- ggplot2::ggplot(d, ggplot2::aes(Year, y)) + ggplot2::geom_line(colour = "red") + ggplot2::facet_wrap(~g)
  q <- ALSCL:::.acl_mark_predicted(ALSCL:::.acl_show_singletons(q, "g"), "Year", "g", mark_points = "top")
  drawn <- do.call(rbind, lapply(Filter(function(l) l$geom == "GeomPoint", fixes254_layers(q)),
                                 function(l) l$data[c("Year", "g")]))
  expect_identical(nrow(drawn), 2L)
  expect_setequal(drawn$g, c("a", "b"))
  # Comparison plots keep their dotted lines with open points after each line.
  cmp <- fixes254_layers(plot_compare_ts(fit, fit, c("SSB", "CN"), model1_name = "A", model2_name = "B"))
  dotted <- which(vapply(cmp, function(l) identical(l$params$linetype, "dotted"), logical(1)))
  expect_identical(cmp[[dotted[1L] + 1L]]$geom, "GeomPoint")
})

# A hand-made ACL result with the ages `ages`, for the age axes.
fixes254_age_fit <- function(ages = 1:15, years = 2000:2019) {
  A <- length(ages); Y <- length(years)
  observed <- matrix(seq_len(5 * Y) + 1, 5, Y)
  list(model_type = "ACL", F_structure = "group_year", year = years, age = ages, growth_step = 1,
       len_mid = seq(10, 50, 10), len_label = as.character(seq(10, 50, 10)), observations = observed,
       report = list(F = matrix(seq_len(A * Y) / (A * Y), A, Y), Elog_index = log(observed)))
}
# Tick labels and minor tick marks of the x axis of one panel.
fixes254_x_axis <- function(p, panel = 1L) {
  x <- ggplot2::ggplot_build(p)$layout$panel_params[[panel]]$x
  labels <- as.vector(x$get_labels())
  list(labels = labels[!is.na(labels)], minor = x$get_breaks_minor())
}

test_that("age axes label the first and the last age, as time axes do (R5 1)", {
  withr::local_options(list(acl.theme = NULL))
  # F at age of 15 age classes, one panel per time step in 5 columns: the
  # first and the last age, and the multiples of 5, with a minor tick at
  # every age (2.5.3 labelled 3, 7, 11 and 15+, so age 1 had no tick).
  p <- plot_fishing_mortality(fixes254_age_fit(), type = "age")
  axis <- fixes254_x_axis(p)
  expect_identical(axis$labels, c("1", "5", "10", "15+"))
  expect_true(all(1:15 %in% round(axis$minor, 8)))
  expect_identical(fixes254_x_axis(p, 20L)$labels, c("1", "5", "10", "15+"))
  # Wider panels take more labels; a label that would touch an end label
  # is left out.
  wide <- fixes254_x_axis(plot_fishing_mortality(fixes254_age_fit(), type = "age", facet_ncol = 2))
  expect_identical(wide$labels, c("1", "2", "4", "6", "8", "10", "12", "14", "15+"))
  expect_identical(ALSCL:::.acl_age_breaks(1:15, cols = 5)(c(0.8, 15.2)), c(1, 5, 10, 15))
  expect_identical(ALSCL:::.acl_age_breaks(1:14, cols = 5)(c(1, 14)), c(1, 5, 10, 14))
  expect_identical(ALSCL:::.acl_age_breaks(1:15, cols = 12)(c(1, 15)), c(1, 15))
  expect_identical(ALSCL:::.acl_age_breaks(1:10)(c(1, 10)), as.numeric(1:10))
  # Ages that do not start at a multiple of the step.
  expect_identical(ALSCL:::.acl_age_breaks(3:17, cols = 5)(c(3, 17)), c(3, 5, 10, 17))
  # Breaks given in the call are kept.
  chosen <- plot_fishing_mortality(fixes254_age_fit(), type = "age", x_breaks = c(2, 8))
  expect_identical(fixes254_x_axis(chosen)$labels, c("2", "8"))
})

test_that("time axes have no minor ticks outside the time steps of the series (R5 1)", {
  withr::local_options(list(acl.theme = NULL))
  # Limits wider than the series: ticks from the first to the last time step.
  minor <- ALSCL:::.acl_time_minor(1, c(2000, 2019))
  expect_identical(minor(c(1998.55, 2020.45)), as.numeric(2000:2019))
  quarterly <- ALSCL:::.acl_time_minor(0.25, c(2000.25, 2004.75))
  expect_identical(quarterly(c(1999.5, 2005.5)), seq(2000.25, 2004.75, by = 0.25))
  expect_identical(minor(c(2005.2, 2010.8)), as.numeric(2006:2010))
  # F over time of 15 age classes in 20 time steps: the open points of the
  # predicted time step widen the x axis of each panel by more than a year at
  # the right, and no minor tick marks 2020.
  x <- ggplot2::ggplot_build(plot_fishing_mortality(fixes254_age_fit()))$layout$panel_params[[1L]]$x
  expect_gt(max(x$continuous_range), 2020)
  expect_identical(round(x$get_breaks_minor(), 8), as.numeric(2000:2019))
})

test_that("x axes get room for points only at the ends that points reach (R5 1)", {
  withr::local_options(list(acl.theme = NULL))
  x_range <- function(p) ggplot2::ggplot_build(p)$layout$panel_params[[1L]]$x$continuous_range
  # F over time: open points only at the last time step. The left end keeps
  # the default expansion (0.01 of the range), the right end has room for
  # the point.
  r <- x_range(plot_fishing_mortality(fixes254_age_fit()))
  expect_equal(r[1L], 2000 - 0.01 * 19)
  expect_gt(r[2L], 2019 + 0.05 * 19)
  # Catch at age of the test fit: the same.
  fit <- fixes254_fit()$result
  r <- x_range(plot_catch(fit, type = "CNA"))
  expect_equal(r[1L], 2000 - 0.01 * 4)
  expect_gt(r[2L], 2004 + 0.02 * 4)
  # Points at both ends keep their room on both sides.
  r <- x_range(plot_deviance(fit))
  expect_equal(2000 - r[1L], r[2L] - 2004)
  expect_gt(2000 - r[1L], 0.01 * 4)
  # A single point keeps its room on both sides.
  single <- ggplot2::ggplot(data.frame(x = 2000, y = 1), ggplot2::aes(x, y)) + ggplot2::geom_point() +
    ALSCL:::.acl_scale_x(values = 2000, time = TRUE)
  r <- x_range(ALSCL:::.acl_tidy_axes(single))
  expect_equal(2000 - r[1L], r[2L] - 2000)
})

test_that("default facet layouts are never taller than wide (R5 2)", {
  columns <- vapply(4:40, ALSCL:::.acl_facet_columns, numeric(1))
  expect_true(all(ceiling((4:40) / columns) <= columns))
  expect_identical(ALSCL:::.acl_facet_columns(4), 2L)
  expect_identical(ALSCL:::.acl_facet_columns(15), 5L)
  expect_identical(ALSCL:::.acl_facet_columns(20), 5L)
  expect_identical(ALSCL:::.acl_facet_columns(23), 6L)
  expect_identical(ALSCL:::.acl_facet_columns(21), 6L)
  expect_identical(ALSCL:::.acl_facet_columns(33), 6L)
  expect_identical(ALSCL:::.acl_facet_columns(23, nchar("Length bin 122.5")), 5L)
  # A layout given in the call is kept.
  fit <- list(year = 1990:2010, age = 1:8, growth_step = 1, report = list(F = matrix(0.2, 8, 21)))
  p <- plot_fishing_mortality(fit, type = "age")
  expect_identical(p$facet$params$ncol, 6L)
  p <- plot_fishing_mortality(fit, type = "age", facet_ncol = 3)
  expect_identical(p$facet$params$ncol, 3)
})

test_that("resid_cap changes only what is drawn (R5 3)", {
  fit <- fixes254_fit()$result
  set.seed(1)
  fit$report$resid_index[] <- stats::rnorm(length(fit$report$resid_index), 0, 0.2)
  smooth <- function(p) {
    i <- which(vapply(p$layers, function(l) inherits(l$geom, "GeomSmooth"), logical(1)))
    lapply(i, function(k) ggplot2::layer_data(p, k)[c("x", "y")])
  }
  plain <- plot_residuals(fit)
  expect_message(capped <- plot_residuals(fit, resid_cap = 0.05, return_data = TRUE), "capped at \\+/-0.05")
  expect_identical(smooth(capped$plot), smooth(plain))
  expect_true(max(abs(capped$data$residual), na.rm = TRUE) > 0.05)
  expect_identical(max(abs(capped$data$residual_drawn), na.rm = TRUE), 0.05)
  expect_identical(capped$data$residual, plot_residuals(fit, return_data = TRUE)$data$residual)
  lines <- ggplot2::layer_data(capped$plot, 1L)
  expect_true(max(abs(lines$y)) <= 0.05)
  expect_match(fixes254_rd("plot_residuals.Rd"), "the trend lines are fitted to the residuals as they are", fixed = TRUE)
})

test_that("a global x_breaks reaches only axes of its kind (R5 4)", {
  old <- acl_theme_set(x_breaks = seq(2000, 2020, 5))
  on.exit(do.call(acl_theme_set, old), add = TRUE)
  expect_identical(ALSCL:::.acl_global_breaks(c(1990, 2010), "time"), seq(2000, 2020, 5))
  expect_null(ALSCL:::.acl_global_breaks(c(1500, 3000), "value"))
  expect_null(ALSCL:::.acl_global_breaks(c(1500, 3000), "length"))
  # The SSB axis of plot_SSB_Rec() keeps automatic breaks.
  fit <- fixes254_fit()$result
  fit$report$SSB <- seq(1500, 3000, length.out = length(fit$year))
  breaks <- ggplot2::ggplot_build(plot_SSB_Rec(fit))$layout$panel_params[[1L]]$x$breaks
  expect_false(all(stats::na.omit(breaks) %in% seq(2000, 2020, 5)))
  # Age breaks on a length axis are left out; length breaks are used.
  acl_theme_set(x_breaks = c(1, 3, 5, 7, 9))
  expect_null(ALSCL:::.acl_global_breaks(c(5, 49), "length"))
  expect_identical(ALSCL:::.acl_global_breaks(c(1, 15), "age"), c(1, 3, 5, 7, 9))
  acl_theme_set(x_breaks = seq(10, 50, 10))
  expect_identical(ALSCL:::.acl_global_breaks(c(5, 49), "length"), seq(10, 50, 10))
  # A per-call x_breaks is used as given.
  expect_identical(ALSCL:::.acl_scale_x(c(1, 2), values = c(1500, 3000))$breaks, c(1, 2))
  expect_match(fixes254_rd("acl_theme_set.Rd"), "never used on an axis of values", fixed = TRUE)
})

test_that("edge length bins read <20 and >55 in the check_fit() heat map and the residual boxplot (R5 5)", {
  d <- fixture_frames()$data.CatL
  observed <- as.matrix(d[-1L])
  fit <- list(model_type = "ACL", year = 2000:2004, growth_step = 1, len_label = d[[1L]],
    len_mid = c(10, 22.5, 27.5, 32.5, 37.5, 42.5, 47.5, 52.5, 57.5), observations = observed,
    report = list(Elog_index = log(observed * 1.05), std_index = 0.2,
                  resid_index = log(observed) - log(observed * 1.05)),
    opt = list(par = c(a = 1), objective = 1))
  heat <- check_fit(fit, max_lag = 1)$plots$heatmap
  labels <- ggplot2::ggplot_build(heat)$layout$panel_params[[1L]]$y$get_labels()
  expect_identical(unname(labels[c(1L, 9L)]), c("<20", ">55"))
  expect_identical(unname(labels[2L]), "20-25")
  p <- plot_compare_residuals(fit, fit, d)
  find <- function(p) {
    out <- list()
    if (inherits(p, "patchwork")) for (child in p$patches$plots) out <- c(out, find(child))
    c(out, list(p))
  }
  plots <- find(p)
  titles <- vapply(plots, function(q) as.character(q$labels$title %||% NA), character(1))
  box <- plots[[which(titles == "Absolute log residual by length bin")]]
  class(box) <- setdiff(class(box), "patchwork")
  labels <- ggplot2::ggplot_build(box)$layout$panel_params[[1L]]$x$get_labels()
  expect_identical(unname(labels[c(1L, 9L)]), c("<20", ">55"))
  # Single-number labels are unchanged.
  fit$len_label <- as.character(fit$len_mid)
  labels <- ggplot2::ggplot_build(check_fit(fit, max_lag = 1)$plots$heatmap)$layout$panel_params[[1L]]$y$get_labels()
  expect_identical(unname(labels[c(1L, 9L)]), c("10", "57.5"))
})

test_that("a residual panel without observations has the x range of the others (R5 6)", {
  fit <- fixes254_fit()$result
  fit$observations[2L, ] <- NA
  p <- plot_residuals(fit)
  blank <- Filter(function(layer) inherits(layer$geom, "GeomBlank"), p$layers)
  expect_length(blank, 1L)
  expect_identical(as.character(unique(blank[[1L]]$data$LengthGroup)), "Length bin 20")
  expect_identical(blank[[1L]]$data$year, range(fit$year))
  ranges <- lapply(ggplot2::ggplot_build(p)$layout$panel_params, function(x) x$x.range)
  expect_identical(ranges[[2L]], ranges[[1L]])
  # facet_by = "year": a time step without observations.
  fit <- fixes254_fit()$result
  fit$observations[, 3L] <- NA
  p <- plot_residuals(fit, facet_by = "year")
  blank <- Filter(function(layer) inherits(layer$geom, "GeomBlank"), p$layers)
  expect_identical(blank[[1L]]$data$length, range(fit$len_mid))
})

# R3: reading survey tables ------------------------------------------------------

# A workbook with three sheets; the time labels of the header row are dates
# (stored as Excel day numbers with a date format) when `dates` is TRUE.
fixes254_workbook <- function(tables, dates = FALSE) {
  folder <- tempfile(); dir.create(folder)
  for (path in c("_rels", "xl/_rels", "xl/worksheets"))
    dir.create(file.path(folder, path), recursive = TRUE, showWarnings = FALSE)
  write_xml <- function(text, path) writeLines(text, file.path(folder, path), useBytes = TRUE)
  n <- seq_along(tables)
  main <- "http://schemas.openxmlformats.org/spreadsheetml/2006/main"
  relation <- "http://schemas.openxmlformats.org/officeDocument/2006/relationships/"
  write_xml(paste0('<Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types">',
    '<Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/>',
    '<Default Extension="xml" ContentType="application/xml"/>',
    '<Override PartName="/xl/workbook.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.sheet.main+xml"/>',
    '<Override PartName="/xl/styles.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.styles+xml"/>',
    paste0('<Override PartName="/xl/worksheets/sheet', n, '.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.worksheet+xml"/>', collapse = ''),
    '</Types>'), '[Content_Types].xml')
  write_xml(paste0('<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">',
    '<Relationship Id="rId1" Type="', relation, 'officeDocument" Target="xl/workbook.xml"/></Relationships>'), '_rels/.rels')
  write_xml(paste0('<workbook xmlns="', main, '" xmlns:r="', relation, '"><sheets>',
    paste0('<sheet name="', names(tables), '" sheetId="', n, '" r:id="rId', n, '"/>', collapse = ''),
    '</sheets></workbook>'), 'xl/workbook.xml')
  write_xml(paste0('<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">',
    paste0('<Relationship Id="rId', n, '" Type="', relation, 'worksheet" Target="worksheets/sheet', n, '.xml"/>', collapse = ''),
    '<Relationship Id="rIdS" Type="', relation, 'styles" Target="styles.xml"/></Relationships>'), 'xl/_rels/workbook.xml.rels')
  # Style 1 is the built-in date format 14.
  write_xml(paste0('<styleSheet xmlns="', main, '"><fonts count="1"><font/></fonts><fills count="1"><fill/></fills>',
    '<borders count="1"><border/></borders><cellStyleXfs count="1"><xf/></cellStyleXfs>',
    '<cellXfs count="2"><xf numFmtId="0"/><xf numFmtId="14" applyNumberFormat="1"/></cellXfs></styleSheet>'),
    'xl/styles.xml')
  for (i in n) {
    cells <- rbind(names(tables[[i]]), as.matrix(tables[[i]]))
    rows <- vapply(seq_len(nrow(cells)), function(r) {
      reference <- paste0(LETTERS[seq_len(ncol(cells))], r)
      xml <- paste0('<c r="', reference, '" t="inlineStr"><is><t>', cells[r, ], '</t></is></c>')
      if (dates && r == 1L) {
        days <- as.numeric(as.Date(paste0(cells[1L, -1L], "-01-01")) - as.Date("1899-12-30"))
        xml[-1L] <- paste0('<c r="', reference[-1L], '" s="1"><v>', days, '</v></c>')
      }
      paste0('<row r="', r, '">', paste(xml, collapse = ''), '</row>')
    }, character(1))
    write_xml(paste0('<worksheet xmlns="', main, '"><sheetData>', paste(rows, collapse = ''),
                     '</sheetData></worksheet>'), paste0('xl/worksheets/sheet', i, '.xml'))
  }
  workbook <- tempfile(fileext = '.xlsx')
  withr::with_dir(folder, utils::zip(workbook,
    list.files('.', recursive = TRUE, all.files = TRUE, no.. = TRUE), flags = '-q'))
  workbook
}

test_that("read_survey_excel() stops at time labels stored as dates (R3 1)", {
  skip_if_not_installed("readxl")
  skip_if(!nzchar(Sys.which("zip")), "A zip executable is needed to write the test workbook")
  tables <- fixture_frames()[c("data.CatL", "data.wgt", "data.mat")]
  expect_identical(read_survey_excel(fixes254_workbook(tables)), prepare_alscl_data(tables)[names(tables)])
  dated <- fixes254_workbook(tables, dates = TRUE)
  expect_error(read_survey_excel(dated),
    "The header row of sheet data.CatL holds dates as time labels (the first is 2000-01-01). Enter the time labels as numbers, for example 2000 or 2000.25",
    fixed = TRUE)
  expect_error(prepare_alscl_data(file = dated, format = "excel"), "holds dates as time labels", fixed = TRUE)
  expect_match(fixes254_rd("read_survey_excel.Rd"), "a header row with a date is an error that names the sheet",
               fixed = TRUE)
})

test_that("the reader checks name the table, the row or length bin, the time step and the value (R3 2)", {
  tables <- fixture_frames()[c("data.CatL", "data.wgt", "data.mat")]
  bad <- tables
  bad$data.CatL[[4L]] <- as.character(bad$data.CatL[[4L]])
  bad$data.CatL[[4L]][5L] <- "1,234.5"
  expect_error(prepare_alscl_data(bad),
    "data.CatL must hold numbers (NA marks a missing value). Not a number in length bin 35-40, time step 2002: \"1,234.5\".",
    fixed = TRUE)
  bad <- tables; bad$data.wgt[[6L]][7L] <- NA
  expect_error(prepare_alscl_data(bad),
    "Weights must be finite and nonnegative. data.wgt has length bin 45-50, time step 2004: NA.", fixed = TRUE)
  bad <- tables; bad$data.mat[[2L]][1L] <- 1.2
  expect_error(prepare_alscl_data(bad),
    "Maturity must be finite and in [0, 1]. data.mat has length bin 0-20, time step 2000: 1.2.", fixed = TRUE)
  bad <- tables; names(bad$data.CatL)[4L] <- ""
  expect_error(prepare_alscl_data(bad),
    "data.CatL: column 4 has no name in the header row (it follows the column 2001).", fixed = TRUE)
  bad <- tables; bad$data.CatL[[1L]][3L] <- ""
  expect_error(prepare_alscl_data(bad),
    "data.CatL: row 3 below the header row (after length bin 20-25) has values but no length label", fixed = TRUE)
  bad <- tables; bad$data.CatL[3L, ] <- NA
  expect_error(prepare_alscl_data(bad), "data.CatL: row 3 below the header row (after length bin 20-25) is empty.",
               fixed = TRUE)
  bad <- tables; bad$data.CatL[[1L]][3L] <- "0-20"
  expect_error(prepare_alscl_data(bad), "the length label \"0-20\" appears more than once (rows 1 and 3",
               fixed = TRUE)
  # The fitting functions name the cell of a missing weight as well.
  x <- c(tables, list(rec.age = 1, nage = 4, M = 0.2, sel_L50 = 20, sel_L95 = 30))
  x$data.wgt[[3L]][2L] <- NA
  expect_match(check_alscl_data(x, "acl")$errors, "data.wgt has length bin 20-25, time step 2001: NA.", fixed = TRUE)
})

test_that("read_survey_csv() drops empty rows and columns after the table (R3 3)", {
  tables <- fixture_frames()[c("data.CatL", "data.wgt", "data.mat")]
  folder <- tempfile(); dir.create(folder)
  write <- function(extra_row = FALSE, extra_column = FALSE) for (name in names(tables)) {
    path <- file.path(folder, paste0(name, ".csv"))
    utils::write.csv(tables[[name]], path, row.names = FALSE)
    lines <- readLines(path)
    if (extra_column) lines <- paste0(lines, ",")
    if (extra_row) lines <- c(lines, strrep(",", ncol(tables[[name]]) - 1L + extra_column), strrep(",", 3L))
    writeLines(lines, path)
  }
  write()
  clean <- read_survey_csv(folder)
  write(extra_row = TRUE)
  expect_identical(read_survey_csv(folder), clean)
  write(extra_column = TRUE)
  expect_identical(read_survey_csv(folder), clean)
  write(extra_row = TRUE, extra_column = TRUE)
  expect_identical(read_survey_csv(folder), clean)
  # An empty row inside the table is still an error.
  path <- file.path(folder, "data.CatL.csv")
  lines <- readLines(path)
  writeLines(c(lines[1:3], strrep(",", 5L), lines[-(1:3)]), path)
  expect_error(read_survey_csv(folder), "data.CatL: row 3 below the header row (after length bin 20-25) is empty.",
               fixed = TRUE)
})

test_that("the message for future M of one time step uses the singular (R3 4)", {
  M <- matrix(c(0.2, 0.25), 4L, 5L, byrow = TRUE)
  expect_error(ALSCL:::.acl_projection_M(M, NULL, "ACL", 9L, 4L, 5L, 1L),
               "or a matrix with 4 rows (one per age class) and one column.", fixed = TRUE)
  expect_error(ALSCL:::.acl_projection_M(M, NULL, "ACL", 9L, 4L, 5L, 2L),
               "and 2 columns (one per future time step) or one column.", fixed = TRUE)
})
