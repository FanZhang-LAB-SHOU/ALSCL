# Follow-up fixes of the plots of version 2.5.4: predicted spawning stock
# biomass, biomass, numbers and recruitment (M1, R9), monthly and other
# sub-annual time steps (R1), the colour bars of plot_compare_F() and
# plot_compare_growth() (R4) and constant panels of plot_length_at_age() (R7).

# Survey tables of 12 monthly time steps whose time labels are written with
# six decimals ("2000.083333"), as a spreadsheet writes decimal years, and
# the arguments of a monthly ACL fit with 12 monthly age classes.
followup_monthly_frames <- function() {
  catl <- data.frame(LengthBin = as.character(seq(15, 55, 5)), matrix(seq_len(9 * 12) + 10, 9, 12),
                     check.names = FALSE)
  names(catl) <- c("LengthBin", sprintf("%.6f", 2000 + (0:11) / 12))
  w <- m <- catl; w[-1] <- 1; m[-1] <- 0.5
  list(data.CatL = catl, data.wgt = w, data.mat = m, rec.age = 1 / 12, nage = 12, M = 0.2,
       sel_L50 = 20, sel_L95 = 30, growth_step = 1 / 12)
}

# One monthly ACL fit for the whole file. The observations are the survey
# index of the model itself and only mean_log_R is estimated, so the fit is
# quick and passes the numerical checks. Returns the fit and its tables.
followup_monthly <- local({
  out <- NULL
  function() {
    if (is.null(out)) {
      f <- followup_monthly_frames()
      p <- create_parameters(model_type = "acl")$parameters
      p$log_Linf <- log(60); p$log_vbk <- log(2); p$mean_log_R <- log(100); p$log_init_Z <- log(0.5)
      p$log_std_index <- log(0.2); p$log_std_log_N0 <- log(0.1); p$log_std_log_R <- log(0.1)
      d <- do.call(ALSCL:::.acl_prepare_data, f)$data
      truth <- p
      truth$dev_log_R <- rep(0, d$Y); truth$dev_log_F <- array(0, c(d$A, d$Y))
      truth$dev_log_N0 <- rep(0, d$A - 1L)
      obj <- TMB::MakeADFun(d, truth, DLL = ALSCL:::.acl_compile("ACL")$dll_name, silent = TRUE)
      f$data.CatL[-1] <- exp(obj$report(obj$par)$Elog_index)
      mapping <- lapply(p, function(x) factor(NA)); mapping$mean_log_R <- NULL
      fit <- do.call(run_acl, c(f, list(parameters = p, map = mapping, silent = TRUE)))
      out <<- list(fit = fit, frames = f)
    }
    out
  }
})

# ACL fits of YTF_example, as it is ("full") and with the last two time
# steps without survey observations ("last_two_na"), for the whole file.
followup_ytf <- local({
  fits <- list()
  function(which = c("full", "last_two_na")) {
    which <- match.arg(which)
    if (is.null(fits[[which]])) {
      x <- YTF_example
      if (which == "last_two_na") x$data.CatL[, 20:21] <- NA
      fit <- run_acl(x, silent = TRUE)
      fit$obj <- NULL
      fits[[which]] <<- fit
    }
    fits[[which]]
  }
})

# Build a plot without leaving an Rplots.pdf file in the test directory.
followup_build <- function(p) {
  grDevices::pdf(NULL)
  on.exit(grDevices::dev.off(), add = TRUE)
  ggplot2::ggplot_build(p)
}

# Tick labels of the x axis of the first panel, without the unlabelled
# breaks, and the breaks that carry them.
followup_x_axis <- function(p, panel = 1L) {
  x <- followup_build(p)$layout$panel_params[[panel]]$x
  labels <- as.vector(x$get_labels())
  keep <- !is.na(labels) & nzchar(labels)
  list(labels = labels[keep], breaks = x$breaks[keep])
}

# Labels of the facet strips of a plot, in the order of the panels.
followup_strips <- function(p) {
  layout <- followup_build(p)$layout$layout
  facets <- setdiff(names(layout), c("PANEL", "ROW", "COL", "SCALE_X", "SCALE_Y", "AXIS_X", "AXIS_Y", "COORD"))
  as.character(layout[[facets[1L]]])
}

# R1: monthly and other sub-annual time steps --------------------------------

test_that("time labels within a hundredth of a time step of the grid stand for the exact grid (R1)", {
  grid <- ALSCL:::.acl_time_grid
  exact <- as.numeric(as.character(2000 + (0:11) / 12))
  expect_identical(grid(as.numeric(sprintf("%.6f", 2000 + (0:11) / 12)), 1 / 12), exact)
  expect_identical(grid(as.numeric(sprintf("%.3f", 2000 + (0:11) / 12)), 1 / 12), exact)
  # A time step written as a column name and read back is the same number.
  expect_identical(as.numeric(as.character(exact)), exact)
  # Annual and quarterly labels are their own grid.
  expect_identical(grid(as.numeric(2000:2019), 1), as.numeric(2000:2019))
  expect_identical(grid(seq(2000, 2004.75, 0.25), 0.25), seq(2000, 2004.75, 0.25))
  # Labels farther from the grid are refused: two decimals put monthly
  # labels up to 4 percent of a time step away.
  expect_null(grid(round(2000 + (0:11) / 12, 2), 1 / 12))
  off <- exact; off[4L] <- off[4L] + 0.02 / 12
  expect_null(grid(off, 1 / 12))
  frames <- followup_monthly_frames()[c("data.CatL", "data.wgt", "data.mat")]
  args <- followup_monthly_frames()[c("rec.age", "nage", "M", "sel_L50", "sel_L95", "growth_step")]
  expect_true(check_alscl_data(prepare_alscl_data(frames, fit_args = args), "acl")$valid)
  for (k in names(frames)) names(frames[[k]])[4L] <- sprintf("%.6f", exact[3L] + 0.02 / 12)
  check <- check_alscl_data(prepare_alscl_data(frames, fit_args = args), "acl")
  expect_false(check$valid)
  expect_match(check$errors, "Time column spacing must equal growth_step", fixed = TRUE)
})

test_that("time steps and ages shorter than a year have decimal labels with the same number of decimals (R1)", {
  labels <- ALSCL:::.acl_time_labels
  expect_identical(labels(2000:2002), paste("Year", 2000:2002))
  expect_identical(labels(c(2000, 2000.25, 2000.5)), c("2000 Q1", "2000 Q2", "2000 Q3"))
  monthly <- labels(2000 + (0:11) / 12, step = 1 / 12)
  expect_identical(monthly[c(1L, 2L, 3L, 12L)], c("2000.00", "2000.08", "2000.17", "2000.92"))
  expect_false(anyDuplicated(monthly) > 0L)
  expect_identical(labels(2000 + (0:11) / 12, step = 1 / 12, prefix = FALSE), monthly)
  expect_identical(labels(c(2000, 2000.5, 2001), step = 0.5), c("2000.0", "2000.5", "2001.0"))
  # Breaks rounded to 8 decimals are the same time steps as the series.
  expect_identical(labels(c(2000.08333333, 2000.66666667, 2001), step = 1 / 12),
                   c("2000.08", "2000.67", "2001.00"))
  fit <- list(age = (1:12) / 12)
  expect_identical(ALSCL:::.acl_age_labels(fit, 12)[c(1L, 6L, 12L)], c("Age 0.08", "Age 0.50", "Age 1.00+"))
  expect_identical(ALSCL:::.acl_age_labels(list(age = c(.25, .5, .75, 1)), 4),
                   c("Age 0.25", "Age 0.5", "Age 0.75", "Age 1+"))
})

test_that("a monthly fit from labels with six decimals is printed and drawn with monthly labels (R1)", {
  skip_on_cran()
  withr::local_options(list(acl.theme = NULL))
  fit <- followup_monthly()$fit
  expect_true(fit$diagnostics$numerical_ok)
  expect_identical(fit$year, as.numeric(as.character(2000 + (0:11) / 12)))
  expect_output(print(fit), "Time steps 2000.00 to 2000.92 (monthly), 12 time steps", fixed = TRUE)
  steps <- formatC(2000 + (0:11) / 12, format = "f", digits = 2)
  expect_identical(followup_strips(plot_CatL(fit, facet_by = "year")), steps)
  expect_identical(followup_strips(plot_residuals(fit, facet_by = "year")), steps)
  expect_identical(followup_strips(plot_fishing_mortality(fit, type = "age")), steps)
  ages <- c(formatC((1:11) / 12, format = "f", digits = 2), "1.00+")
  expect_identical(followup_strips(plot_abundance(fit, type = "NA")), paste("Age", ages))
  # Time axes of a series shorter than two years label several time steps,
  # the first and the last among them, with the labels of the time steps.
  for (p in list(plot_SSB(fit), plot_catch(fit), plot_recruitment(fit),
                 plot_fishing_mortality(fit, type = "year"), plot_abundance(fit, type = "NA"))) {
    axis <- followup_x_axis(p)
    expect_gte(length(axis$labels), 4L)
    expect_identical(axis$labels[c(1L, length(axis$labels))], c("2000.00", "2000.92"))
    expect_identical(axis$labels, formatC(axis$breaks, format = "f", digits = 2))
    expect_true(all(axis$labels %in% steps))
  }
})

test_that("a monthly fit is saved, read back, refitted and matched with its survey table (R1)", {
  skip_on_cran()
  monthly <- followup_monthly()
  fit <- monthly$fit
  file <- withr::local_tempfile(fileext = ".rds")
  save_assessment(fit, file)
  back <- read_assessment(file)
  expect_identical(back$year, fit$year)
  expect_output(print(back), "Time steps 2000.00 to 2000.92 (monthly)", fixed = TRUE)
  again <- refit_model(fit)
  expect_identical(again$year, fit$year)
  expect_identical(again$opt$par, fit$opt$par)
  # The survey table, with its six-decimal time labels, matches the fit.
  expect_no_error(utils::capture.output(diagnose_model(monthly$frames$data.CatL, fit)))
})

test_that("a quarterly series shorter than two years is labelled at its quarters (R1)", {
  axis <- function(times) {
    d <- data.frame(Year = times, y = seq_along(times))
    p <- ggplot2::ggplot(d, ggplot2::aes(Year, y)) + ggplot2::geom_line() +
      ALSCL:::.acl_scale_x(values = d$Year, time = TRUE)
    followup_x_axis(ALSCL:::.acl_tidy_axes(p))$labels
  }
  expect_identical(axis(2000 + (0:5) / 4), c("2000 Q1", "2000 Q2", "2000 Q3", "2000 Q4", "2001 Q1", "2001 Q2"))
  # A monthly series that starts in February is labelled from that month.
  feb <- axis(2000 + (1:12) / 12)
  expect_identical(feb[c(1L, length(feb))], c("2000.08", "2001.00"))
  # Two years or more of quarters keep labels at year starts.
  expect_identical(axis(2000 + (0:8) / 4), c("2000", "2001", "2002"))
})

# M1, R9: predicted spawning stock biomass, biomass, numbers and recruitment

test_that("state quantities after the last survey observation are drawn and returned as predictions (M1, R9)", {
  skip_on_cran()
  withr::local_options(list(acl.theme = NULL))
  fit <- followup_ytf("last_two_na")
  caption <- "Dashed lines and open points: predicted values, which no survey observation informs."
  plots <- list(
    SSB = function(...) plot_SSB(fit, ...), SBL = function(...) plot_SSB(fit, type = "SBL", ...),
    B = function(...) plot_biomass(fit, ...), BL = function(...) plot_biomass(fit, type = "BL", ...),
    N = function(...) plot_abundance(fit, ...), NA_ = function(...) plot_abundance(fit, type = "NA", ...),
    Rec_line = function(...) plot_recruitment(fit, geom = "line", ...))
  for (name in names(plots)) {
    data <- plots[[name]](return_data = TRUE)$data
    expect_identical(sort(unique(data$Year[data$extrapolated])), c(2018, 2019), info = name)
    expect_false(any(data$extrapolated[data$Year <= 2017]), info = name)
    expect_identical(plots[[name]]()$labels$caption, caption, info = name)
  }
  p <- plot_SSB(fit)
  points <- ggplot2::layer_data(p, length(p$layers))
  expect_equal(points$x, c(2018, 2019))
  expect_true(all(points$shape == 21))
  bars <- plot_recruitment(fit)
  expect_identical(bars$labels$caption,
                   "Light bars with dashed outlines: predicted values, which no survey observation informs.")
  expect_identical(plot_recruitment(fit, return_data = TRUE)$data$extrapolated, fit$year > 2017)
  # In the plot of SSB against recruitment, the two points with recruitment
  # of 2018 and 2019 are predictions.
  pairs <- plot_SSB_Rec(fit, return_data = TRUE)$data
  expect_identical(sum(pairs$extrapolated), 2L)
  expect_identical(plot_SSB_Rec(fit)$labels$caption, "Open points: predicted values, which no survey observation informs.")
})

test_that("plot_compare_ts() marks state quantities after the last observation and catch from it (M1, R9)", {
  skip_on_cran()
  withr::local_options(list(acl.theme = NULL))
  data <- plot_compare_ts(followup_ytf("last_two_na"), followup_ytf("full"), model1_name = "Unobserved end",
                          model2_name = "Observed", return_data = TRUE)$data
  predicted <- function(model, quantity) sort(unique(data$Year[data$extrapolated & data$Model == model &
                                                              data$Quantity == quantity]))
  for (quantity in c("Spawning stock biomass (SSB)", "Recruitment", "Total biomass", "Total abundance")) {
    expect_identical(predicted("Unobserved end", quantity), c(2018, 2019), info = quantity)
    expect_length(predicted("Observed", quantity), 0L)
  }
  expect_identical(predicted("Unobserved end", "Catch in numbers"), c(2017, 2018, 2019))
  expect_identical(predicted("Observed", "Catch in numbers"), 2019)
})

test_that("a fit with survey observations in every time step draws no predicted state quantities (M1, R9)", {
  skip_on_cran()
  fit <- followup_ytf("full")
  for (p in list(plot_SSB(fit, return_data = TRUE), plot_biomass(fit, return_data = TRUE),
                 plot_abundance(fit, type = "NA", return_data = TRUE), plot_recruitment(fit, return_data = TRUE),
                 plot_SSB_Rec(fit, return_data = TRUE))) {
    expect_false(any(p$data$extrapolated))
    expect_null(p$plot$labels$caption)
  }
})

# R4: colour bars ------------------------------------------------------------

test_that("colour bars below the panels have at most five labels that do not touch (R4)", {
  breaks <- ALSCL:::.acl_bar_breaks(2.5, 10)
  # The fishing mortality rates of the five-bin data of the review, whose
  # six default labels 0.2 to 0.7 touched on a shorter bar.
  expect_equal(breaks(c(0.1154, 0.7282)), c(0.2, 0.4, 0.6))
  expect_equal(breaks(c(1e-6, 0.95)), c(0.25, 0.5, 0.75))
  for (limits in list(c(0.03, 0.7), c(0.001, 0.013), c(0.01, 0.57), c(0, 2.4), c(10, 12000),
                      c(0.0012341, 0.0012349))) {
    b <- breaks(limits)
    expect_true(length(b) >= 1L && length(b) <= 5L)
    expect_true(all(b >= limits[1L] & b <= limits[2L]))
    if (length(b) > 1L) {
      chars <- max(nchar(format(b, trim = TRUE, scientific = FALSE)))
      expect_gte(min(diff(b)) / diff(limits) * 2.5, (chars + 1) * 0.6 * 10 / 72)
    }
  }
  skip_on_cran()
  withr::local_options(list(acl.theme = NULL))
  a <- followup_ytf("full"); b <- followup_ytf("last_two_na")
  p <- plot_compare_F(a, b, model1_name = "First", model2_name = "Second")
  expect_lte(length(ggplot2::get_guide_data(p, "fill")$.label), 5L)
  expect_identical(as.numeric(p$scales$get_scales("fill")$guide$params$theme$legend.key.width), 2.5)
  growth <- plot_compare_growth(a, b, model1_name = "First", model2_name = "Second")
  heat <- Filter(function(q) inherits(q, "ggplot") && !is.null(q$scales$get_scales("fill")),
                 ALSCL:::.acl_patches(growth)$plots)
  expect_length(heat, 1L)
  expect_lte(length(ggplot2::get_guide_data(heat[[1L]], "fill")$.label), 5L)
})

# R7: constant panels of plot_length_at_age() ---------------------------------

test_that("a constant panel of plot_length_at_age() spans its value plus or minus 5 percent (R7)", {
  skip_on_cran()
  withr::local_options(list(acl.theme = NULL))
  fit <- followup_ytf("full")
  values <- plot_length_at_age(fit, return_data = TRUE)$data
  first <- values$mean_length[values$AgeClass == "Age 1"][1L]
  # Observed mean length that changes over time in the panel of age 3.
  observed <- data.frame(age = 3, mean_length = 27 + (0:4) / 2, year = 2000:2004)
  built <- followup_build(plot_length_at_age(fit, observed = observed))
  panel <- function(i) built$layout$panel_params[[i]]$y
  expect_equal(panel(1L)$limits, first * c(0.95, 1.05))
  expect_identical(as.vector(panel(1L)$get_labels()), format(signif(first, 4)))
  expect_equal(panel(1L)$breaks, first)
  # The panel with changing observations keeps the scale of its data.
  expect_gt(length(panel(3L)$get_labels()), 1L)
  expect_equal(panel(3L)$limits[2L], 29)
  # Panels that share one y axis keep it.
  fixed <- followup_build(plot_length_at_age(fit, facet_scales = "fixed"))$layout$panel_params[[1L]]$y
  expect_gt(length(fixed$get_labels()), 1L)
})

# Second round, the age axis of plot_VB() and the SSB axis of plot_SSB_Rec() --

test_that("plot_VB() labels the first and the last age of its age axis", {
  skip_on_cran()
  withr::local_options(list(acl.theme = NULL))
  fit <- followup_ytf("full")
  growth <- function(age) fit$report$Linf * (1 - exp(-fit$report$vbk * (age - fit$report$t0)))
  readings <- data.frame(age = 1:15, mean_length = growth(1:15))
  # The von Bertalanffy curve of ACL keeps its labels (2 to 14) and gains the
  # first and the last fitted age, with the plus group marked, also with age
  # readings and the parameter curve.
  ages <- c("1", as.character(seq(2, 14, 2)), "15+")
  for (p in list(plot_VB(fit), plot_VB(fit, observed = readings),
                 plot_VB(fit, observed = readings, parameter_curve = TRUE)))
    expect_identical(followup_x_axis(p)$labels, ages)
  # Mean length at age from numbers at length and age (the figure of ALSCL
  # fits and of the survey basis) keeps its labels.
  for (p in list(plot_VB(fit, basis = "survey"), plot_VB(fit, basis = "survey", parameter_curve = TRUE)))
    expect_identical(followup_x_axis(p)$labels, ages)
  # Age readings beyond the fitted ages and a wider age_range extend the age
  # axis, and its first and last ages are labelled.
  older <- data.frame(age = c(1:15, 18), mean_length = growth(c(1:15, 18)))
  for (p in list(plot_VB(fit, observed = older), plot_VB(fit, basis = "survey", observed = older),
                 plot_VB(fit, age_range = c(1, 18)))) {
    labels <- followup_x_axis(p)$labels
    expect_identical(labels[c(1L, length(labels))], c("1", "18"))
  }
  # The first monthly age (0.08) and the last (1+) are labelled, and minor
  # ticks mark the fitted ages.
  monthly <- followup_monthly()$fit
  p <- plot_VB(monthly)
  expect_identical(followup_x_axis(p)$labels, c("0.08", "1+"))
  expect_equal(followup_build(p)$layout$panel_params[[1L]]$x$minor_breaks, monthly$age)
})

test_that("both axes of plot_SSB_Rec() write thousands with a separator", {
  withr::local_options(list(acl.theme = NULL))
  x <- list(report = list(SSB = c(12000, 18000, 25000, 31000, 28000), Rec = c(9000, 11000, 12500, 10000, 8000)),
            year = 2000:2004, age = 1:3, growth_step = 1)
  built <- followup_build(plot_SSB_Rec(x))$layout$panel_params[[1L]]
  labels <- function(axis) {
    text <- as.vector(axis$get_labels())
    text[!is.na(text)]
  }
  expect_true(all(c("12,000", "28,000") %in% labels(built$x)))
  expect_true(all(c("8,000", "12,000") %in% labels(built$y)))
  for (axis in list(built$x, built$y))
    expect_false(any(grepl("^[0-9]{4,}$", labels(axis))))
})

test_that("the SSB axis of plot_SSB_Rec() has fewer breaks when its labels would come close", {
  withr::local_options(list(acl.theme = NULL))
  x <- list(report = list(SSB = c(12000, 18000, 25000, 31000, 28000), Rec = c(9000, 11000, 12500, 10000, 8000)),
            year = 2000:2004, age = 1:3, growth_step = 1)
  x_labels <- function(p) {
    text <- as.vector(followup_build(p)$layout$panel_params[[1L]]$x$get_labels())
    text[!is.na(text)]
  }
  every_2000 <- format(seq(12000, 30000, 2000), big.mark = ",", trim = TRUE)
  # Labels of five digits keep a break every 2,000.
  expect_identical(x_labels(plot_SSB_Rec(x)), every_2000)
  # At a larger axis text size they would come closer than the width of one
  # digit, and every 5,000 is labelled.
  expect_identical(x_labels(plot_SSB_Rec(x, axis_text_size = 16)), c("15,000", "20,000", "25,000", "30,000"))
  # So would labels of six digits at a break every 20,000, and every 50,000
  # is labelled.
  x$report$SSB <- x$report$SSB * 10
  expect_identical(x_labels(plot_SSB_Rec(x)), c("150,000", "200,000", "250,000", "300,000"))
  # Breaks given in the call are used as given.
  expect_identical(x_labels(plot_SSB_Rec(x, x_breaks = seq(120000, 300000, 20000))),
                   format(seq(120000, 300000, 20000), big.mark = ",", trim = TRUE))
  # Powers of ten are measured as well.
  x$report$SSB <- x$report$SSB * 1e4
  expect_length(x_labels(plot_SSB_Rec(x)), 4L)
  rd <- gsub("\\s+", " ", paste(as.character(test_rd_database()[["plot_SSB_Rec.Rd"]]), collapse = ""))
  expect_match(rd, "fewer automatic breaks when neighbouring labels would be closer than the width of one digit",
               fixed = TRUE)
})

test_that("a three-month subset retains the fitted monthly axis and rounded ages", {
  fit <- followup_monthly()$fit
  chosen <- fit$year[c(1, 4, 7, 10)]
  obs <- data.frame(year = chosen[1L], age = 0.083, mean_length = 12)
  p <- plot_length_at_age(fit, years = chosen, ages = .083, observed = obs)
  axis <- followup_x_axis(p)
  expect_false(any(grepl("Q[1-4]", axis$labels)))
  expect_true(any(grepl("2000[.]25", axis$labels)))
  expect_equal(p$data$Year, chosen)
  expect_equal(unique(p$data$Age), 1 / 12)
  points <- Filter(function(layer) inherits(layer$geom, "GeomPoint"), p$layers)
  expect_equal(points[[1L]]$data$mean_length, 12)
  expect_error(plot_length_at_age(fit, ages = .085), "age classes")
  expect_style_grid(p$theme)
})
