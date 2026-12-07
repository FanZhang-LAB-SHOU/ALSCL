# Second round of the 2.5.4 follow-up review, comparison and self-test
# plots: the relative error of plot_self_test() (refC2-2) and the subtitle of
# a single part (refC2-3), the R-squared axis of plot_compare_metrics()
# (refC2-6), the legend example of plot_compare_ts() (refC2-14), argument
# checks and the quantity names of plot_compare_ts() (refC2-15), the palette
# help of plot_compare_F() (refC2-16), the age axes of plot_compare_growth()
# and the message for a workflow result in plot_compare_F(),
# plot_compare_F_ts(), plot_compare_annual_F() and plot_compare_selectivity().

round2_rd <- function(name) gsub("\\s+", " ", paste(as.character(test_rd_database()[[name]]), collapse = ""))

round2_build <- function(plot) {
  grDevices::pdf(NULL)
  on.exit(grDevices::dev.off(), add = TRUE)
  ggplot2::ggplot_build(plot)
}

# Labels of the x axis of every panel of every plot of a figure, one
# character vector per panel.
round2_x_labels <- function(plot) {
  plots <- if (inherits(plot, "patchwork")) ALSCL:::.acl_patches(plot)$plots else list(plot)
  out <- list()
  for (p in plots) {
    if (!inherits(p, "ggplot")) next
    for (params in round2_build(p)$layout$panel_params) {
      labels <- as.vector(params$x$get_labels())
      out[[length(out) + 1L]] <- labels[!is.na(labels) & nzchar(labels)]
    }
  }
  out
}

# A self-test result with the columns that plot_self_test() reads: five
# refits of an ALSCL fit to data simulated with new process deviations.
round2_self_test <- function() {
  set.seed(1)
  reps <- paste0("sim_", 1:5)
  series <- expand.grid(year = 2000:2009, quantity = c("SSB", "Rec", "F"), replicate = reps,
                        stringsAsFactors = FALSE)
  series$relative_error <- stats::rnorm(nrow(series), 0, 0.05)
  series$numerical_ok <- TRUE
  parameters <- expand.grid(parameter = c("log_init_Z", "mean_log_R", "log_sigma_log_R", "mean_log_F",
                                          "log_sigma_index"), replicate = reps, stringsAsFactors = FALSE)
  parameters$relative_error <- stats::rnorm(nrow(parameters), 0, 0.05)
  parameters$numerical_ok <- TRUE
  structure(list(replicates = data.frame(replicate = reps, numerical_ok = TRUE),
                 series = series, parameters = parameters,
                 settings = list(model = "ALSCL", nsim = 5L, process = "resample", start = "estimates",
                                 quantities = c("SSB", "Rec", "F"), F_summary = "mean", F_group = "length")),
            class = c("alscl_self_test", "list"))
}

# A fit with the time series that plot_compare_ts() draws.
round2_ts_fit <- function(model = "ACL") {
  list(model_type = model, year = 2000:2004, growth_step = 1,
       report = list(SSB = c(10, 12, 11, 13, 14), Rec = c(20, 22, 21, 24, 23), B = c(30, 31, 33, 32, 34),
                     N = c(40, 42, 41, 44, 43), CN = c(5, 6, 5, 7, 6)))
}

# Two fits of a survey index table for plot_compare_metrics(); the second
# predicts `factor` times the observations, so its R-squared is negative
# (-0.19 for 1.35, -37.8 for 3).
round2_metrics <- function(factor = 1.35) {
  observations <- matrix(c(11:19, 25:33), 3, 6)
  fit <- list(model_type = "ACL", year = 2000:2005, len_mid = c(10, 20, 30),
              len_label = c("10", "20", "30"), observations = observations,
              report = list(Elog_index = log(observations * 1.1)),
              opt = list(par = c(a = 1, b = 2), objective = 660.4))
  other <- fit
  other$model_type <- "ALSCL"
  other$report$Elog_index <- log(observations * factor)
  data <- data.frame(LengthBin = fit$len_label, observations, check.names = FALSE)
  names(data)[-1L] <- as.character(fit$year)
  list(fit = fit, other = other, data = data)
}

# The R-squared panel of a figure of plot_compare_metrics().
round2_r2_panel <- function(plot) {
  for (p in ALSCL:::.acl_patches(plot)$plots)
    if (inherits(p, "ggplot") && identical(p$labels$title, "R-squared")) return(p)
  NULL
}

# Results of workflow functions, with the names that identify them.
round2_workflow_results <- function() list(
  "the result of a retrospective analysis (retro_model(), retro_acl() or retro_alscl())" =
    list(results = list(), rho_text = data.frame(), model_type = "acl", errors = list()),
  "the result of a hindcast validation (hindcast_model())" =
    list(predictions = data.frame(), scores = data.frame(), fits = list()),
  "the result of fit_scenarios()" = list(fits = list(), status = data.frame(), estimates = data.frame()))

# refC2-2 and refC2-3 ----------------------------------------------------------

test_that("the help of plot_self_test() divides the error by the absolute truth (refC2-2)", {
  rd <- round2_rd("plot_self_test.Rd")
  expect_match(rd, "The relative error is (estimate - truth) / |truth|, shown in percent, so a positive value is an overestimate whatever the sign of the truth",
               fixed = TRUE)
  expect_false(grepl("(estimate - truth) / truth,", rd, fixed = TRUE))
})

test_that("one part of plot_self_test() shows its whole subtitle at the recommended size (refC2-3)", {
  old <- options(acl.theme = NULL); on.exit(options(old), add = TRUE)
  st <- round2_self_test()
  for (what in c("series", "parameters")) {
    p <- plot_self_test(st, what = what, probs = c(0.025, 0.975))
    expect_s3_class(p, "ggplot")
    expect_identical(p$theme$plot.title.position, "plot")
    size <- acl_figure_size(p)
    grDevices::pdf(NULL, width = size[1L], height = size[2L])
    g <- ggplot2::ggplotGrob(p)
    grDevices::dev.off()
    row <- which(g$layout$name == "subtitle")
    inches <- function(x) grid::convertWidth(x, "in", valueOnly = TRUE)
    grDevices::pdf(NULL, width = size[1L], height = size[2L])
    left <- sum(inches(g$widths[seq_len(g$layout$l[row] - 1L)]))
    width <- inches(grid::grobWidth(g$grobs[[row]]))
    grDevices::dev.off()
    # The subtitle starts at the left margin of the figure and ends inside it.
    expect_lt(left, 0.2, label = what)
    expect_lt(left + width, size[1L], label = what)
    expect_match(gsub("\\s+", " ", p$labels$subtitle), "2.5th to 97.5th percentiles", fixed = TRUE)
  }
  # The figure of both parts keeps its title in the annotation.
  both <- plot_self_test(st)
  expect_s3_class(both, "patchwork")
  expect_match(gsub("\\s+", " ", both$patches$annotation$subtitle), "ALSCL refits to data simulated", fixed = TRUE)
})

# refC2-6 ----------------------------------------------------------------------

test_that("the R-squared axis of plot_compare_metrics() is labelled only up to 1 (refC2-6)", {
  old <- options(acl.theme = NULL); on.exit(options(old), add = TRUE)
  m <- round2_metrics()
  good <- m$other; good$report$Elog_index <- log(m$fit$observations * 0.97)
  for (metrics in list(NULL, "R2")) {
    panel <- round2_r2_panel(plot_compare_metrics(m$fit, good, m$data, metrics = metrics))
    params <- round2_build(panel)$layout$panel_params[[1L]]
    breaks <- params$x$get_breaks()
    breaks <- breaks[!is.na(breaks)]
    expect_equal(breaks, seq(0, 1, by = 0.2))
    # The axis still leaves room beyond 1 for the values.
    expect_gt(params$x.range[2L], 1)
  }
  # A negative R-squared extends the axis below 0, with breaks there too;
  # no break lies above 1, also when the room for the values reaches 12.
  for (factor in c(1.35, 3)) {
    m <- round2_metrics(factor)
    r2 <- diagnostic_metrics(m$data, m$other)
    expect_lt(r2$Value[r2$Metric == "Rsquared"], 0)
    panel <- round2_r2_panel(plot_compare_metrics(m$fit, m$other, m$data))
    params <- round2_build(panel)$layout$panel_params[[1L]]
    breaks <- params$x$get_breaks()
    breaks <- breaks[!is.na(breaks)]
    expect_lt(min(breaks), 0)
    expect_lte(max(breaks), 1)
    expect_true(all(breaks >= params$x.range[1L]))
    if (factor == 1.35) expect_equal(breaks, c(-0.5, 0, 0.5, 1))
  }
  expect_match(round2_rd("plot_compare_metrics.Rd"),
               "The R-squared axis runs from 0 (or from below 0 for a negative R-squared) to 1 plus room for the values, and has no tick label above 1.",
               fixed = TRUE)
})

# refC2-14 and refC2-15 ----------------------------------------------------------

test_that("the help example of plot_compare_ts() puts a horizontal legend on top (refC2-14)", {
  rd <- round2_rd("plot_compare_ts.Rd")
  expect_match(rd, 'ggplot2::theme(legend.position = "top", legend.direction = "horizontal")', fixed = TRUE)
})

test_that("plot_compare_ts() and plot_compare_growth() check their flags and ref_data (refC2-15)", {
  old <- options(acl.theme = NULL); on.exit(options(old), add = TRUE)
  a <- round2_ts_fit("ACL"); b <- round2_ts_fit("ALSCL")
  for (bad in list("yes", NA, c(TRUE, FALSE), 1))
    expect_error(plot_compare_ts(a, b, return_data = bad), "return_data must be TRUE or FALSE.", fixed = TRUE)
  expect_s3_class(plot_compare_ts(a, b, return_data = FALSE), "ggplot")
  first <- growth_plot_fixture(list(model_type = "ACL", age = 1:6, report = list(Linf = 60, vbk = 0.3, t0 = 0)))
  second <- first; second$model_type <- "ALSCL"
  second <- growth_plot_fixture(second)
  readings <- data.frame(Age = c(1, 2, 3, 4, 5, 6), Length = c(15, 26, 35, 41, 46, 49))
  for (bad in list("yes", NA, c(TRUE, TRUE)))
    expect_error(plot_compare_growth(first, second, ref_data = readings, show_points = bad),
                 "show_points must be TRUE or FALSE.", fixed = TRUE)
  err <- tryCatch(plot_compare_growth(first, second, ref_data = data.frame(x = 1)), error = function(e) e)
  expect_identical(conditionMessage(err), "ref_data must have columns 'Age' and 'Length'.")
  expect_null(conditionCall(err))
})

test_that("plot_compare_ts() names the other names of its quantities (refC2-15)", {
  old <- options(acl.theme = NULL); on.exit(options(old), add = TRUE)
  a <- round2_ts_fit("ACL"); b <- round2_ts_fit("ALSCL")
  expect_error(plot_compare_ts(a, b, quantities = c("ssb", "Z")),
               "Unknown quantities: Z. Available, in any letter case: SSB, R or Rec, B or biomass, N or abundance, CN or catch, and CB.",
               fixed = TRUE)
  panels <- function(q) levels(plot_compare_ts(a, b, quantities = q, return_data = TRUE)$data$Quantity)
  expect_identical(panels(c("biomass", "abundance", "catch")), panels(c("B", "N", "CN")))
  expect_identical(panels("Biomass"), "Total biomass")
  rd <- round2_rd("plot_compare_ts.Rd")
  expect_match(rd, paste('Quantities to compare: "SSB" (spawning stock biomass), "R" or "Rec" (recruitment),',
                         '"B" or "biomass" (total biomass), "N" or "abundance" (total abundance), "CN" or',
                         '"catch" (catch in numbers) and "CB" (catch in weight).'), fixed = TRUE)
})

# refC2-16 ---------------------------------------------------------------------

test_that("the help of plot_compare_F() names the viridis options of palette (refC2-16)", {
  rd <- round2_rd("plot_compare_F.Rd")
  expect_match(rd, paste('a viridis option ("magma", "inferno", "plasma", "viridis", "cividis", "rocket", "mako"',
                         'or "turbo", or a letter from "A" to "H", in this order) gives that viridis scale.'),
               fixed = TRUE)
  expect_false(grepl("any other name is taken as a viridis option", rd, fixed = TRUE))
})

# Age axes of plot_compare_growth() ------------------------------------------------

test_that("plot_compare_growth() labels the first and the last age of both panels", {
  skip_if_not_installed("patchwork")
  old <- options(acl.theme = NULL); on.exit(options(old), add = TRUE)
  fixture <- function(age, model = "ACL")
    growth_plot_fixture(list(model_type = model, age = age, report = list(Linf = 60, vbk = 0.2, t0 = 0)))
  ends <- function(labels) c(labels[1L], labels[length(labels)])
  fit15 <- fixture(1:15); fit12 <- fixture(1:12, "ALSCL")

  # The same age classes: the plus group is marked in both panels.
  labels <- round2_x_labels(plot_compare_growth(fit15, fixture(1:15, "ALSCL")))
  expect_length(labels, 3L)
  for (panel in labels) expect_identical(ends(panel), c("1", "15+"))

  # Fits of 15 and 12 age classes: both panels label the first age and the
  # last age, 15, the plus group of the first fit. Age 12 is a younger age
  # class of that fit, so it has no plus sign.
  for (pair in list(list(fit15, fit12), list(fit12, fit15))) {
    labels <- round2_x_labels(plot_compare_growth(pair[[1L]], pair[[2L]]))
    for (panel in labels) {
      expect_identical(ends(panel), c("1", "15+"))
      expect_false("12+" %in% panel)
      # Fitted ages, not pretty breaks such as 0, 5, 10, 15.
      expect_false("0" %in% panel)
    }
  }
  # The last age classes of two fits are both plus groups when no fit has
  # them as a younger age class.
  labels <- round2_x_labels(plot_compare_growth(fixture(2:16), fixture(1:12, "ALSCL")))
  expect_identical(ends(labels[[1L]]), c("1", "16+"))

  # Age readings beyond the fitted ages extend the left panel; its last
  # label is the oldest reading. The heat maps keep the fitted ages.
  # The readings follow a curve with t0 = -0.5, not 0: as the estimate of t0
  # approaches 0, the numerical derivative of nls() with respect to t0 takes
  # a step of about 1 x 10^-16, and the fit can stop with "singular gradient"
  # on some platforms.
  readings <- data.frame(Age = rep(1:18, each = 2))
  readings$Length <- 60 * (1 - exp(-0.2 * (readings$Age + 0.5))) + rep(c(-1, 1), 18)
  labels <- round2_x_labels(plot_compare_growth(fit15, fit12, ref_data = readings))
  expect_identical(ends(labels[[1L]]), c("1", "18"))
  for (panel in labels[-1L]) expect_identical(ends(panel), c("1", "15+"))
  # Without the points of the readings the left panel ends at the fitted ages.
  labels <- round2_x_labels(plot_compare_growth(fit15, fit12, ref_data = readings, show_points = FALSE))
  expect_identical(ends(labels[[1L]]), c("1", "15+"))
  # Observed mean length at age beyond the fitted ages, also below them.
  observed <- data.frame(age = c(0.5, 2:17), mean_length = 60 * (1 - exp(-0.2 * c(0.5, 2:17))))
  labels <- round2_x_labels(plot_compare_growth(fit15, fit12, observed = observed))
  expect_identical(ends(labels[[1L]]), c("0.5", "17"))
  # age_range selects the age classes of both panels.
  labels <- round2_x_labels(plot_compare_growth(fit15, fit12, age_range = c(3, 10)))
  for (panel in labels) expect_identical(ends(panel), c("3", "10"))
})

# Workflow results ---------------------------------------------------------------

test_that("comparison plots of F and catchability name a result that is not one fit", {
  fit <- round2_ts_fit("ACL")
  calls <- list(
    plot_compare_F = function(x, y) plot_compare_F(x, y),
    plot_compare_F_ts = function(x, y) plot_compare_F_ts(x, y),
    plot_compare_F_ts_age = function(x, y) plot_compare_F_ts(x, y, basis = "age"),
    plot_compare_annual_F = function(x, y) suppressWarnings(plot_compare_annual_F(x, y)),
    plot_compare_selectivity = function(x, y) plot_compare_selectivity(x, y))
  results <- round2_workflow_results()
  for (name in names(calls)) {
    for (what in names(results)) {
      expect_error(calls[[name]](results[[what]], fit),
                   paste0("Model 1 is ", what, ", not one fit, and cannot be used here."), fixed = TRUE,
                   info = name)
      expect_error(calls[[name]](fit, results[[what]]),
                   paste0("Model 2 is ", what, ", not one fit, and cannot be used here."), fixed = TRUE,
                   info = name)
    }
    # A failure record gives the failed-fit message.
    expect_error(calls[[name]](fit, list(converge = "FAILED", error = "no data")),
                 "Model 2 is a failed fit without estimates and cannot be used here. Fit error: no data",
                 fixed = TRUE, info = name)
  }
})
