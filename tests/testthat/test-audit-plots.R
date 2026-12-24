# Plot fixes from the audit of version 2.5.4: isolated survey observations
# (item 1), monthly times written with three decimals (2), the cells of
# plot_compare_growth() (3), labels of the open length bins (4), the rows of
# plot_compare_F() (5), quarterly labels of plot_retro() (6), survey
# catchability of a fit without a recipe (7), legends (8), undefined
# statistics in plot_compare_metrics() (9) and the time step rule of
# plot_compare_F_ts() (10). Item 11 changes only the help of plot_pla().

# A hand-made fit with what the comparison plots read (as in
# test-review-plots-compare-theme.R): three length bins, ages `ages`, time
# steps `years` of length `step`, and F, SSB, numbers and their standard
# errors.
audit_fit <- function(model = "ACL", ages = 1:4, years = 2000:2004, step = 1) {
  A <- length(ages); Y <- length(years)
  field <- function(n) matrix(seq_len(n * Y) / 100 + .1, n, Y)
  observed <- matrix(seq_len(3L * Y) + 5, 3L, Y)
  report <- list(SSB = seq_len(Y) * 2, Rec = seq_len(Y) * 3, B = seq_len(Y) * 4,
    N = seq_len(Y) * 10, CN = seq_len(Y) * 1.5, Elog_index = log(observed),
    resid_index = matrix(0.1, 3L, Y), Linf = 60, vbk = .2, t0 = -.5,
    pla = matrix(1 / 3, 3L, A))
  if (model == "ALSCL") {
    report$FL <- field(3L)
    report$FA <- (field(A) * 2)[-A, -Y, drop = FALSE]
  } else report[["F"]] <- field(A)
  rate <- report[c("SSB", "Rec", "B", "N", "CN", if (model == "ALSCL") c("FL", "FA") else "F")]
  blocks <- lapply(rate, function(x) cbind(Estimate = as.numeric(x), "Std. Error" = .1 * as.numeric(x)))
  est_std <- do.call(rbind, blocks)
  rownames(est_std) <- rep(names(blocks), vapply(blocks, nrow, integer(1)))
  list(model_type = model, F_structure = "group_year", year = years, age = ages, growth_step = step,
       len_mid = c(10, 20, 30), len_label = c("10", "20", "30"), observations = observed,
       report = report, est_std = est_std)
}

# Twelve monthly time steps, as the fit holds them and as a spreadsheet
# writes them with three decimals (2000.083).
audit_months <- 2000 + (0:11) / 12
audit_months_3dp <- round(audit_months, 3)

# A monthly fit with twelve monthly age classes and what the growth plots read.
audit_monthly_fit <- function() {
  growth_plot_fixture(audit_fit(ages = (1:12) / 12, years = audit_months, step = 1 / 12))
}

# The survey table of a hand-made fit, as in test-comparison-plots-224.R.
audit_survey_table <- function(fit) {
  data <- data.frame(LengthBin = fit$len_label, fit$observations, check.names = FALSE)
  names(data)[-1L] <- as.character(fit$year)
  data
}

# Labels of the guide of `aesthetic` (NULL when the plot has none).
audit_guide_labels <- function(p, aesthetic = "colour") {
  guide <- ggplot2::get_guide_data(p, aesthetic)
  if (is.null(guide)) NULL else as.character(guide$.label)
}

# Number of legend boxes drawn by a plot.
audit_legend_boxes <- function(p) {
  g <- ggplot2::ggplotGrob(p)
  boxes <- g$grobs[grepl("guide-box", g$layout$name)]
  sum(!vapply(boxes, inherits, logical(1), "zeroGrob"))
}

test_that("plot_CatL() draws isolated survey observations by year with a legend (item 1)", {
  withr::local_options(list(acl.theme = NULL))
  # Each time step has observations in the first and the last length bin only,
  # so every observation is isolated.
  fit <- list(year = 2000:2001, len_mid = c(10, 20, 30),
              observations = matrix(c(1, NA, 3, 2, NA, 4), nrow = 3),
              report = list(Elog_index = log(matrix(1:6, nrow = 3))))
  p <- plot_CatL(fit, facet_by = "year")
  expect_no_error(ggplot2::ggplotGrob(p))
  expect_identical(audit_guide_labels(p), c("Observed", "Fitted"))
  path <- withr::local_tempfile(fileext = ".png")
  expect_no_error(acl_save_plot(p, path, dpi = 300))
  expect_true(file.exists(path))
  # Runs of two observations next to isolated ones.
  fit$observations <- matrix(c(1, 2, NA, 2, NA, 4), nrow = 3)
  p <- plot_CatL(fit, facet_by = "year")
  expect_no_error(ggplot2::ggplotGrob(p))
  expect_identical(audit_guide_labels(p), c("Observed", "Fitted"))
})

test_that("plot_length_at_age() keeps both legend keys with isolated readings (item 1)", {
  withr::local_options(list(acl.theme = NULL))
  fit <- audit_monthly_fit()
  p <- plot_length_at_age(fit, observed = data.frame(year = audit_months[c(1, 5)], age = 1 / 12,
                                                     mean_length = c(20, 30)), ages = 1 / 12)
  expect_no_error(ggplot2::ggplotGrob(p))
  expect_identical(audit_guide_labels(p), c("Model", "Age readings"))
  # The shared legend helper keeps a key for a series whose layer has no
  # rows, so the keys always match the values given for them.
  p <- ggplot2::ggplot() +
    ggplot2::geom_line(ggplot2::aes(x = x, y = y, color = "Model"), data = data.frame(x = 1:2, y = 1:2)) +
    ggplot2::geom_point(ggplot2::aes(x = x, y = y, color = "Age readings"),
                        data = data.frame(x = numeric(), y = numeric())) +
    ALSCL:::.acl_series_legend(c("Model", "Age readings"), c("black", "red"), c("solid", "blank"), c(NA, 16))
  expect_no_error(ggplot2::ggplotGrob(p))
  expect_identical(audit_guide_labels(p), c("Model", "Age readings"))
})

test_that("monthly times written with three decimals match the time steps (item 2)", {
  withr::local_options(list(acl.theme = NULL))
  fit <- audit_monthly_fit()
  # Relative catch: twelve months, each divided by the mean of all twelve.
  r <- plot_relative_catch(fit, data.frame(year = audit_months_3dp, catch = 1:12), return_data = TRUE)
  expect_equal(nrow(r$observed), 12L)
  expect_equal(r$observed$relative, (1:12) / 6.5)
  expect_equal(r$observed$Year, audit_months)
  expect_equal(r$plot$labels$subtitle, "Divided by the mean of the time steps 2000.00-2000.92")
  r <- plot_relative_catch(fit, years = audit_months_3dp, return_data = TRUE)
  expect_equal(r$plot$labels$subtitle, "Divided by the mean of the time steps 2000.00-2000.92")
  # Two rows for one time step are still an error.
  expect_error(plot_relative_catch(fit, data.frame(year = c(audit_months_3dp[2], audit_months[2]), catch = 1:2)),
               "observed must have one reported catch per time step.", fixed = TRUE)
  # Length at age: the readings of every month are drawn.
  p <- plot_length_at_age(fit, observed = data.frame(year = audit_months_3dp, age = 1 / 12,
                                                     mean_length = 10 + (1:12) / 4),
                          ages = 1 / 12, years = audit_months_3dp)
  expect_equal(vapply(ggplot2::ggplot_build(p)$data, nrow, integer(1)), c(12L, 12L))
  # Comparison of survey fits: one panel per month.
  m1 <- fit; m1$model_type <- "ALSCL"; m1$report$FL <- m1$report[["F"]][1:3, ]
  m2 <- m1; m2$F_structure <- "year"
  p <- plot_compare_CatL(m1, m2, audit_survey_table(m1), years = audit_months_3dp)
  expect_equal(nlevels(droplevels(p$data$year_fct)), 12L)
  # A second fit read from labels with three decimals, without the first month.
  later <- audit_fit(ages = (1:12) / 12, years = audit_months_3dp[-1], step = 1 / 12)
  p <- plot_compare_F_ts(fit, later, basis = "age")
  expect_match(p$labels$caption, "in the 11 time steps that they share", fixed = TRUE)
  p <- plot_compare_F_ts(fit, later)
  expect_equal(sort(unique(p$data$Year)), audit_months)
  ts <- plot_compare_ts(fit, later, quantities = "SSB", return_data = TRUE)
  expect_equal(ts$data$Year, c(audit_months, audit_months[-1]))
  # Two times that stand for one time step are an error that names them.
  expect_error(ALSCL:::.acl_time_index(c(2000.083, 2000.0834), audit_months, 1 / 12, unique = TRUE),
               paste("Two of the times (2000.083 and 2000.0834) stand for the same time step",
                     "2000.08333333333 of the fit. Give each time step once."), fixed = TRUE)
})

test_that("plot_compare_growth() draws each cell from border to border (item 3)", {
  withr::local_options(list(acl.theme = NULL))
  # Length bins 0-20, 20-25, ..., 55-60: the first bin is four times wider.
  fit <- growth_plot_fixture(list(model_type = "ACL", age = 1:4, len_mid = c(10, seq(22.5, 57.5, 5)),
                                  len_border = seq(20, 55, 5), report = list(Linf = 60, vbk = .4, t0 = 0)),
                             year = 2000:2004)
  cells <- function(fit) {
    d <- ggplot2::ggplot_build(plot_compare_growth(fit, fit)[[2]])$data[[1]]
    d <- d[d$PANEL == 1 & d$x == min(d$x), ]
    d[order(d$y), ]
  }
  d <- cells(fit)
  expect_equal(d$ymin, c(0, seq(20, 55, 5)))
  expect_equal(d$ymax, c(seq(20, 55, 5), 60))
  expect_equal(d$ymin[-1], d$ymax[-nrow(d)])
  # Without borders the cells meet halfway between the midpoints.
  fit$len_border <- NULL
  d <- cells(fit)
  expect_equal(d$ymin[-1], d$ymax[-nrow(d)])
})

test_that("labels of the open end bins give the border with the next bin (item 4)", {
  withr::local_options(list(acl.theme = NULL))
  mids <- seq(15, 55, 5)
  labels <- paste(mids - 2, mids + 2, sep = "-")
  fit <- list(model_type = "ACL", year = 2000:2001, age = 1:4, len_mid = mids, len_label = labels,
              len_border = seq(17.5, 52.5, 5), observations = matrix(1:18, 9),
              report = list(pla = matrix(1 / 9, 9, 4), Elog_index = log(matrix(1:18, 9))))
  pla_levels <- levels(plot_pla(fit)$data$LengthGroup)
  expect_identical(pla_levels[c(1, 9)], c("<17.5", ">52.5"))
  expect_identical(pla_levels[2:8], labels[2:8])
  catl_levels <- levels(plot_CatL(fit, return_data = TRUE)$data1$LengthGroup)
  expect_identical(catl_levels[c(1, 9)], c("Length bin <17.5", "Length bin >52.5"))
  # Without borders the labels are as before.
  fit$len_border <- NULL
  expect_identical(levels(plot_pla(fit)$data$LengthGroup)[c(1, 9)], c("<17", ">53"))
  expect_identical(ALSCL:::.acl_fix_len_labels(c("<17", "18-22", ">53"), border = c(17.5, 22.5)),
                   c("Length bin <17", "Length bin 18-22", "Length bin >53"))
})

test_that("plot_compare_F() keeps the length bins of each ALSCL fit in order (item 5)", {
  withr::local_options(list(acl.theme = NULL))
  bins <- function(mid, border) list(model_type = "ALSCL", F_structure = "group_year", year = 2000:2002,
    len_mid = mid, len_label = as.character(mid), len_border = border,
    report = list(FL = matrix(seq_len(length(mid) * 3) / 100, length(mid), 3)))
  fine <- bins(seq(15, 55, 5), seq(17.5, 52.5, 5))
  coarse <- bins(seq(15, 55, 10), seq(20, 50, 10))
  # Labels from the bottom of each panel to the top: the shortest bin is at the top.
  rows <- function(p) {
    b <- ggplot2::ggplot_build(p)
    lapply(b$layout$panel_params, function(x) x$y$get_labels())
  }
  suppressMessages({
    expect_identical(rows(plot_compare_F(coarse, fine)),
                     list(as.character(seq(55, 15, -10)), as.character(seq(55, 15, -5))))
    expect_identical(rows(plot_compare_F(fine, coarse)),
                     list(as.character(seq(55, 15, -5)), as.character(seq(55, 15, -10))))
  })
})

test_that("plot_retro() labels quarters across a change of decade (item 6)", {
  withr::local_options(list(acl.theme = NULL))
  # A retrospective result as plot_retro() reads it (as in
  # test-round4-254.R), with quarterly time steps from 8 to 10.25 and the
  # first peel failing the numerical checks.
  times <- seq(8, 10.25, .25); peels <- 3L; Y <- length(times)
  d <- expand.grid(step = seq_len(Y), Peel = 0:peels, Variable = c("B", "Rec", "SSB", "N"),
                   stringsAsFactors = FALSE)
  d <- d[d$step <= Y - d$Peel, ]
  d$Year <- times[d$step]
  terminal <- times[Y - d$Peel]
  d$Value <- 1e5 + 1e3 * d$step + 100 * d$Peel
  d$NumericalOK <- d$Peel != 1L
  d$RetrospectiveYear <- factor(terminal, levels = rev(times[seq.int(Y - peels, Y)]))
  d$step <- NULL
  retro <- list(results = d, last_points = d[d$Year == terminal, ],
    rho_text = data.frame(Variable = c("B", "Rec", "SSB", "N"), Rho = NA_real_, Year = times[2L],
                          Valid = FALSE, ValidPeels = peels - 1L, RequestedPeels = peels),
    model_type = "acl",
    fit_diagnostics = data.frame(Peel = 0:peels, RetrospectiveYear = times[Y - 0:peels], error = "",
                                 numerical_ok = 0:peels != 1L))
  p <- plot_retro(retro)
  colour <- ggplot2::ggplot_build(p)$plot$scales$get_scales("colour")
  expect_identical(colour$get_labels(), c("10 Q2", "10 Q1", "9 Q4", "9 Q3"))
  expect_match(p$labels$subtitle, "The fit with terminal period 10 Q1 failed the convergence diagnostics.", fixed = TRUE)
})

test_that("survey catchability of a fit without a recipe follows the TMB data (item 7)", {
  withr::local_options(list(acl.theme = NULL))
  q <- outer(seq(.1, .5, .05), c(1, 1, 1.5, 1.5, 1.5))
  fit <- list(model_type = "ACL", year = 2000:2004, len_mid = seq(15, 55, 5),
              len_label = as.character(seq(15, 55, 5)),
              obj = list(env = list(data = list(log_q = log(q[, 1]), log_q_LY = log(q)))))
  # Catchability by length and time step comes first: two distinct curves.
  r <- plot_survey_catchability(fit, return_data = TRUE)
  expect_identical(levels(r$data$Curve), c("2000-2001", "2002-2004"))
  expect_equal(r$data$Value, c(q[, 1], q[, 3]))
  # Catchability above one is drawn.
  fit$obj$env$data$log_q_LY <- NULL
  fit$obj$env$data$log_q <- log(seq(.3, 1.5, .15))
  r <- plot_survey_catchability(fit, return_data = TRUE)
  expect_equal(range(r$data$Value), c(.3, 1.5))
  expect_equal(plot_compare_selectivity(fit, fit)$data$Selectivity, rep(seq(.3, 1.5, .15), 2))
  # A catchability of zero (a log of -Inf) is kept as before.
  q <- c(0, .15, .3, .45, .6, .75, .9, 1.05, 1.2)
  fit$obj$env$data$log_q <- log(q)
  expect_equal(plot_compare_selectivity(fit, fit)$data$Selectivity, rep(q, 2))
})

test_that("legends survive predicted series and list the models once (item 8)", {
  withr::local_options(list(acl.theme = NULL))
  # Only the first time step has survey observations, so F is predicted in
  # every time step.
  a <- audit_fit(); a$observations[, -1] <- NA
  b <- a; b$F_structure <- "year"; b$report[["F"]] <- b$report[["F"]] * 1.2
  p <- plot_compare_F_ts(a, b)
  expect_identical(audit_guide_labels(p), c("ACL (group_year)", "ACL (year)"))
  expect_equal(audit_legend_boxes(p), 1L)
  expect_identical(audit_guide_labels(plot_compare_ts(a, b, quantities = "CN")),
                   c("ACL (group_year)", "ACL (year)"))
  # One legend in the order of the arguments, also with an ALSCL fit first.
  alscl <- audit_fit("ALSCL"); acl <- audit_fit("ACL")
  p <- plot_compare_ts(alscl, acl, quantities = "SSB", se = TRUE)
  expect_equal(audit_legend_boxes(p), 1L)
  for (aesthetic in c("colour", "linetype", "fill"))
    expect_identical(audit_guide_labels(p, aesthetic), c("ALSCL", "ACL"))
  # A single time step of plot_length_at_age(): filled circles of the model,
  # open triangles of the readings and point keys.
  fit <- audit_monthly_fit()
  readings <- data.frame(year = audit_months[1], age = (1:3) / 12, mean_length = c(20, 30, 40))
  p <- plot_length_at_age(fit, observed = readings, ages = (1:3) / 12, years = audit_months[1],
                          facet_by = "none")
  expect_identical(p$labels$caption, "Filled circles show the model and open triangles show age readings.")
  shapes <- vapply(ggplot2::ggplot_build(p)$data, function(d) if (is.null(d$shape)) NA_real_ else d$shape[1], 1)
  expect_true(2 %in% shapes)
  expect_true(any(c(16, 19) %in% shapes))
  expect_identical(p$scales$get_scales("colour")$guide$params$override.aes, list(linetype = "blank"))
  expect_no_error(ggplot2::ggplotGrob(p))
  p <- plot_length_at_age(fit, observed = readings, ages = (1:3) / 12, years = audit_months[1])
  keys <- ggplot2::get_guide_data(p, "colour")
  expect_identical(as.character(keys$.label), c("Model", "Age readings"))
  expect_identical(p$guides$guides$colour$params$override.aes$linetype, c("blank", "blank"))
  expect_equal(p$guides$guides$colour$params$override.aes$shape, c(16, 16))
})

test_that("an undefined R squared is written as NA without a bar (item 9)", {
  withr::local_options(list(acl.theme = NULL))
  # Constant observations leave R squared undefined.
  m1 <- audit_fit("ALSCL"); m1$observations[] <- 20
  m2 <- m1; m2$F_structure <- "year"
  p <- plot_compare_metrics(m1, m2, audit_survey_table(m1), metrics = "R2")
  labels <- unlist(lapply(ggplot2::ggplot_build(p[[1]])$data, function(d) as.character(d$label)))
  # Values are written one space beyond the end of their bar, as is "NA".
  expect_identical(labels, c(" NA", " NA"))
  bars <- ggplot2::ggplot_build(p[[1]])$data[[1]]
  expect_true(all(!is.finite(bars$xmax) | bars$xmax == bars$xmin))
})

test_that("plot_compare_F_ts() needs the same time step for both bases (item 10)", {
  withr::local_options(list(acl.theme = NULL))
  annual <- audit_fit(years = 2000:2003, step = 1)
  quarterly <- audit_fit(years = seq(2000, 2003, .25), step = .25)
  message <- paste("plot_compare_F_ts() needs fits with the same time step, because F is a rate per",
                   "time step: Annual has a time step of 1 year and Quarterly a time step of 0.25 years.",
                   "Plot each fit with plot_fishing_mortality(), or fit both models with the same growth_step.")
  for (basis in c("native", "age"))
    expect_error(plot_compare_F_ts(annual, quarterly, basis = basis, model1_name = "Annual",
                                   model2_name = "Quarterly"), message, fixed = TRUE)
  expect_match(plot_compare_F_ts(quarterly, quarterly, model2_name = "Other")$labels$y, "per quarter")
  expect_s3_class(plot_compare_F_ts(annual, annual, basis = "age", model2_name = "Other"), "ggplot")
})

test_that("survey and residual facets keep all monthly periods at native precision", {
  withr::local_options(list(acl.theme = NULL))
  fit <- audit_fit(years = audit_months, step = 1 / 12)
  survey <- plot_CatL(fit, facet_by = "year", return_data = TRUE)
  residuals <- plot_residuals(fit, facet_by = "year", return_data = TRUE)
  expected <- sprintf("%.2f", audit_months)
  for (group in list(survey$data1$year, survey$data2$year, residuals$data$Year)) {
    expect_identical(levels(group), expected)
    expect_identical(as.character(group), rep(expected, nrow(fit$observations)))
  }
  for (plot in list(survey$plot, residuals$plot))
    expect_equal(nrow(ggplot2::ggplot_build(plot)$layout$layout), length(audit_months))
})

test_that("shared heat map rows distinguish open and interior bins with the same input label", {
  withr::local_options(list(acl.theme = NULL))
  a <- audit_fit("ALSCL")
  a$len_label <- c("5-15", "15-25", "25-35")
  a$len_border <- c(15, 25)
  b <- a
  b$len_mid <- a$len_mid + 10
  b$len_label <- c("15-25", "25-35", "35-45")
  b$len_border <- c(25, 35)
  rows <- function(p) {
    built <- ggplot2::ggplot_build(p)
    tiles <- built$data[[1L]]
    lapply(1:2, function(i) {
      ticks <- built$layout$panel_params[[i]]$y$get_labels()
      ticks[as.integer(tiles$y[tiles$PANEL == i & tiles$x == 2000])]
    })
  }
  expected <- list(c("<15", "15-25", ">25"), c("<25", "25-35", ">35"))
  for (scale in c("fixed", "free_x")) {
    acl_theme_set(compare_facet_scales = scale)
    expect_identical(rows(plot_compare_F(a, b)), expected)
    expect_identical(rows(plot_compare_F(b, a)), rev(expected))
  }
})

test_that("a model with only predictions keeps visible legend keys beside a fitted series", {
  withr::local_options(list(acl.theme = NULL))
  a <- audit_fit("ALSCL")
  a$observations[, -1L] <- NA
  b <- audit_fit("ACL")
  for (models in list(list(a, b), list(b, a))) {
    one <- models[[1L]]
    two <- models[[2L]]
    expected <- c(one$model_type, two$model_type)
    for (p in list(plot_compare_ts(one, two, quantities = "CN"), plot_compare_F_ts(one, two))) {
      expect_identical(audit_guide_labels(p), expected)
      g <- ggplot2::ggplotGrob(p)
      boxes <- g$grobs[grepl("guide-box", g$layout$name)]
      box <- Filter(function(x) !inherits(x, "zeroGrob"), boxes)[[1L]]
      guide <- box$grobs[[1L]]
      keys <- guide$grobs[startsWith(guide$layout$name, "key-")]
      expect_length(keys, 2L)
      # A model name can survive with a blank key. Check the actual symbols.
      predicted <- keys[[match("ALSCL", expected)]]$children
      expect_true(any(vapply(predicted, function(g)
        inherits(g, "segments") && identical(g$gp$lty, "dotted"), logical(1))))
      expect_true(any(vapply(predicted, function(g)
        inherits(g, "points") && isTRUE(g$pch == 21), logical(1))))
      estimated <- keys[[match("ACL", expected)]]$children
      expect_true(any(vapply(estimated, function(g)
        inherits(g, "segments") && !identical(g$gp$lty, "dotted"), logical(1))))
    }
  }
})
