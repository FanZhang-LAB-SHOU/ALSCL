# Last follow-ups of the audit of version 2.5.4: monthly times written with
# three decimals in plot_VB() (P1) and in relative_catch() and the other
# callers of .acl_year_positions() (P3), the end labels of the length bins
# from the borders of the fit (P2), and the y axis that includes zero (P6).
# P4 and P5 change only the help.

# Twelve monthly time steps, as a fit holds them and as a spreadsheet writes
# them with three decimals (2000.083).
finish_months <- 2000 + (0:11) / 12
finish_months_3dp <- round(finish_months, 3)

# A hand-made monthly fit, as audit_fit() of test-audit-plots.R, with twelve
# monthly age classes, three length bins, catch in numbers and what the
# growth plots read (growth_plot_fixture()). `model` is "ACL" or "ALSCL".
finish_monthly_fit <- function(model = "ACL") {
  Y <- length(finish_months); ages <- (1:12) / 12
  fit <- list(model_type = model, F_structure = "group_year", year = finish_months, age = ages,
              growth_step = 1 / 12, len_mid = c(10, 20, 30), len_label = c("10", "20", "30"),
              observations = matrix(seq_len(3L * Y) + 5, 3L, Y),
              report = list(CN = seq_len(Y) * 1.5, Linf = 60, vbk = .2, t0 = -.5))
  fit <- growth_plot_fixture(fit)
  # Survey catchability of one at every length, for basis = "survey".
  fit$obj <- list(env = list(data = list(log_q = rep(0, 3))))
  fit
}

# Rows of the observed points (GeomPoint layers) that a plot draws.
finish_points <- function(p) {
  built <- ggplot2::ggplot_build(p)
  point <- vapply(p$layers, function(layer) inherits(layer$geom, "GeomPoint"), logical(1))
  sum(vapply(built$data[point], nrow, integer(1)))
}

test_that("plot_VB() keeps readings of a monthly time step written with three decimals (P1)", {
  withr::local_options(list(acl.theme = NULL))
  readings <- data.frame(year = finish_months_3dp, age = (1:12) / 12, mean_length = 10 + (1:12) / 4)
  exact <- transform(readings, year = finish_months)
  for (model in c("ACL", "ALSCL")) {
    fit <- finish_monthly_fit(model)
    for (basis in c("population", "survey")) {
      label <- paste(model, basis)
      # One selected time step: the reading of that month is drawn, whether
      # the reading or the selected time step is written with three decimals.
      expect_equal(finish_points(plot_VB(fit, observed = readings, years = finish_months[2], basis = basis)),
                   1L, label = label)
      expect_equal(finish_points(plot_VB(fit, observed = exact, years = finish_months_3dp[2], basis = basis)),
                   1L, label = label)
      # Exact times give the same as before.
      expect_equal(finish_points(plot_VB(fit, observed = exact, years = finish_months[2], basis = basis)),
                   1L, label = label)
      expect_equal(finish_points(plot_VB(fit, observed = readings, years = finish_months_3dp[2:4], basis = basis)),
                   3L, label = label)
      # A reading two hundredths of a time step away is not that time step.
      off <- transform(exact[2, ], year = finish_months[2] + 0.02 / 12)
      expect_equal(finish_points(plot_VB(fit, observed = rbind(off, exact[3, ]), years = finish_months[2],
                                         basis = basis)), 0L, label = label)
    }
  }
})

test_that("relative_catch() matches monthly times written with three decimals (P3)", {
  fit <- finish_monthly_fit()
  exact <- relative_catch(fit, years = finish_months[1:6])
  expect_equal(exact$catch_number, seq_len(12) / 3.5)
  expect_equal(relative_catch(fit, years = finish_months_3dp[1:6]), exact)
  # A time step given twice counts once, as before.
  expect_equal(relative_catch(fit, years = c(finish_months_3dp[1:6], finish_months[1])), exact)
  expect_equal(relative_catch(fit), relative_catch(fit, years = finish_months_3dp))
  # A time that matches no time step is still an error.
  expect_error(relative_catch(fit, years = c(finish_months_3dp[1], 2000.04)),
               "years must be time steps of fit (fit$year); not found: 2000.04.", fixed = TRUE)
  # The other callers of .acl_year_positions(): mean length at age over the
  # selected time steps, and the growth plots.
  expect_equal(ALSCL:::.acl_mean_length_at_age(fit, "population", years = finish_months_3dp[1:2]),
               ALSCL:::.acl_mean_length_at_age(fit, "population", years = finish_months[1:2]))
  expect_identical(ALSCL:::.acl_year_positions(finish_months_3dp[c(3, 1)], finish_months, 1 / 12), c(1L, 3L))
  expect_identical(ALSCL:::.acl_year_positions(NULL, finish_months), seq_len(12))
  # Without a time step the spacing of the time steps of the fit is used.
  expect_identical(ALSCL:::.acl_year_positions(finish_months_3dp[2], finish_months), 2L)
  # A single time step without a recorded time step matches exactly only.
  expect_identical(ALSCL:::.acl_year_positions(2000, 2000), 1L)
  expect_error(ALSCL:::.acl_year_positions(2000.001, 2000),
               "years must be time steps of fit (fit$year); not found: 2000.001.", fixed = TRUE)
  p <- plot_length_at_age(fit, ages = 1 / 12, years = finish_months_3dp[1:3])
  expect_equal(sort(unique(p$data$Year)), finish_months[1:3])
})

test_that("the end labels of length bins give the borders of the fit in every plot (P2)", {
  skip_on_cran()
  withr::local_options(list(acl.theme = NULL))
  mids <- seq(15, 55, 5)
  labels <- paste(mids - 2, mids + 2, sep = "-")
  alscl <- fit_fixture("ALSCL")$result
  acl <- fit_fixture("ACL")$result
  alscl$len_label <- acl$len_label <- labels
  expect_equal(alscl$len_border, seq(17.5, 52.5, 5))
  levels_of <- function(x) if (is.factor(x)) levels(x) else unique(as.character(x))
  panels <- function(fit) list(
    SBL = levels_of(plot_SSB(fit, type = "SBL", return_data = TRUE)$data$LengthGroup),
    NL = levels_of(plot_abundance(fit, type = "NL", return_data = TRUE)$data$LengthGroup),
    BL = levels_of(plot_biomass(fit, type = "BL", return_data = TRUE)$data$LengthGroup),
    CNL = levels_of(plot_catch(fit, type = "CNL", return_data = TRUE)$data$LengthGroup),
    F_year = levels_of(plot_fishing_mortality(fit, type = "year", return_data = TRUE)$data$Group),
    F_length = levels_of(plot_fishing_mortality(fit, type = "length", return_data = TRUE)$data$Group),
    residuals = levels_of(plot_residuals(fit, facet_by = "length", return_data = TRUE)$data$LengthGroup),
    residuals_ACL = levels_of(plot_residuals(acl, facet_by = "length", return_data = TRUE)$data$LengthGroup),
    deviance = levels_of(plot_deviance(fit, type = "F")$data$Group),
    check_lag = unname(fit_checks(fit)$lag))
  fit_checks <- function(fit) {
    checks <- check_fit(fit, max_lag = 2)
    built <- ggplot2::ggplot_build(checks$plots$heatmap)
    strips <- checks$plots$lag$facet$params$labeller(
      data.frame(length_label = levels(checks$plots$lag$data$length_label)))[[1]]
    list(heat = built$layout$panel_params[[1]]$y$get_labels(), lag = strips)
  }
  ends <- function(x) x[c(1L, length(x))]
  shown <- panels(alscl)
  for (name in names(shown)) {
    expect_identical(ends(shown[[name]]), c("Length bin <17.5", "Length bin >52.5"), label = name)
    expect_identical(shown[[name]][2:8], paste("Length bin", labels[2:8]), label = name)
  }
  expect_identical(ends(fit_checks(alscl)$heat), c("<17.5", ">52.5"))
  # Without borders the labels are as before.
  alscl$len_border <- alscl$len_upper <- acl$len_border <- acl$len_upper <- NULL
  shown <- panels(alscl)
  for (name in names(shown))
    expect_identical(ends(shown[[name]]), c("Length bin <17", "Length bin >53"), label = name)
  expect_identical(ends(fit_checks(alscl)$heat), c("<17", ">53"))
})

test_that("the y axis includes zero and starts below it only for negative values (P6)", {
  skip_on_cran()
  # The default style, which sets y_zero = TRUE.
  withr::local_options(list(acl.theme = NULL))
  expect_true(acl_theme("y_zero"))
  lower <- function(p) vapply(ggplot2::ggplot_build(p)$layout$panel_params,
                              function(panel) panel$y.range[1L], numeric(1))
  acl <- fit_fixture("ACL")$result
  expect_equal(lower(plot_SSB(acl)), 0)
  expect_equal(lower(plot_compare_F_ts(acl, acl, model1_name = "A", model2_name = "B")), 0)
  # Negative F in the first time step of one fit: the axis of
  # plot_compare_F_ts() reaches it.
  negative <- acl
  negative$report$F[, 1L] <- -0.01
  expect_equal(lower(plot_compare_F_ts(acl, negative, model1_name = "A", model2_name = "B")), -0.01)
  # The lower bound of a Wald interval below zero.
  wide <- acl
  rows <- rownames(wide$est_std) == "SSB"
  wide$est_std[rows, "Std. Error"] <- wide$est_std[rows, "Estimate"]
  expect_lt(lower(plot_SSB(wide, se = TRUE, interval = "wald")), 0)
  expect_equal(lower(plot_SSB(wide, se = TRUE)), 0)
  wald <- lower(plot_compare_ts(wide, acl, quantities = c("SSB", "R"), se = TRUE, interval = "wald",
                                model1_name = "A", model2_name = "B"))
  expect_lt(wald[1L], 0)
  expect_equal(wald[2L], 0)
})
