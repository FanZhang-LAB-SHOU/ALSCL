# Round 4 of the follow-up review of version 2.5.4: the order of the
# terminal time steps in the subtitle of plot_retro(), legend keys of dashed
# lines, the warnings of plot_VB() that draw no interval, the age-length
# probability matrix in help and messages, the help of diagnostic_metrics()
# on AIC, of plot_length_at_age() on constant panels and of polish, a vector
# M in sim_cal(), the time-label message for a table without column names
# and for time steps that coincide, and source files in ASCII.

# The text of a help page, with the white space of the Rd source collapsed.
r4_rd <- local({
  db <- NULL
  function(name) {
    if (is.null(db)) db <<- test_rd_database()
    gsub("\\s+", " ", paste(as.character(db[[name]]), collapse = ""))
  }
})

# A retrospective result, as plot_retro() reads it, in which the peels
# `failed` failed the numerical checks and the peels `absent` returned no
# estimates (as in test-round2-workflows-254.R).
r4_retro <- function(times = 2000:2019, peels = 3L, failed = integer(), absent = integer()) {
  Y <- length(times)
  d <- expand.grid(step = seq_len(Y), Peel = 0:peels, Variable = c("B", "Rec", "SSB", "N"),
                   stringsAsFactors = FALSE)
  d <- d[d$step <= Y - d$Peel, ]
  d$Year <- times[d$step]
  terminal <- times[Y - d$Peel]
  d$Value <- 1e5 + 1e3 * d$step + 100 * d$Peel
  d$NumericalOK <- !d$Peel %in% failed
  d$RetrospectiveYear <- factor(terminal, levels = rev(times[seq.int(Y - peels, Y)]))
  keep <- !d$Peel %in% absent
  d <- d[keep, ]
  terminal <- terminal[keep]
  d$step <- NULL
  valid <- peels - length(failed) - length(absent)
  list(results = d, last_points = d[d$Year == terminal, ],
       rho_text = data.frame(Variable = c("B", "Rec", "SSB", "N"), Rho = if (valid == peels) .01 else NA_real_,
                             Year = times[2L], Valid = valid == peels, ValidPeels = valid, RequestedPeels = peels),
       model_type = "acl",
       fit_diagnostics = data.frame(Peel = 0:peels, RetrospectiveYear = times[Y - 0:peels], error = "",
                                    numerical_ok = !(0:peels) %in% failed))
}

# Hand-made results of both models for the growth plots (see
# growth_plot_fixture()).
r4_growth_fits <- function(t0 = 0) {
  acl <- growth_plot_fixture(list(model_type = "ACL", age = 1:6, report = list(Linf = 60, vbk = 0.3, t0 = t0)))
  alscl <- acl
  alscl$model_type <- "ALSCL"
  list(acl = acl, alscl = growth_plot_fixture(alscl))
}

# Two hand-made results of the time series of plot_compare_ts().
r4_ts_fit <- function(model = "ACL") {
  list(model_type = model, year = 2000:2004, growth_step = 1,
       report = list(SSB = c(10, 12, 11, 13, 14), Rec = c(20, 22, 21, 24, 23), B = c(30, 31, 33, 32, 34),
                     N = c(40, 42, 41, 44, 43), CN = c(5, 6, 5, 7, 6)))
}

# The key width that .acl_dashed_key() sets for the legend of `aesthetic`,
# in inches: the width in the theme of the plot, which every legend of the
# plot takes; NA when none is set or the plot has no legend of `aesthetic`.
# r4_units() gives the length of a key line (80 percent of the key) in units
# of the dash pattern: 1/96 inch for each point of line width.
r4_key_width <- function(p, aesthetic) {
  width <- p$theme$legend.key.width
  if (is.null(width) || is.null(ggplot2::get_guide_data(p, aesthetic))) NA_real_ else
    as.numeric(grid::convertWidth(width, "in"))
}
r4_units <- function(width, linewidth) width * 0.8 / (linewidth * ggplot2::.pt / 96)

# The width of the first line layer of a plot that draws a legend, after the
# thinner lines of dense facets.
r4_line_width <- function(p) {
  for (layer in p$layers)
    if (inherits(layer$geom, "GeomPath") && !isFALSE(layer$show.legend)) return(layer$aes_params$linewidth)
  NA_real_
}

# TRUE when a line of `units` units ends inside a dash of `pattern` (dash and
# gap lengths, as in "44") or at the end of one.
r4_ends_in_dash <- function(units, pattern) {
  ends <- cumsum(pattern)
  position <- units %% sum(pattern)
  if (position < 1e-6) position <- sum(pattern)
  starts <- c(0, ends)[seq(1L, length(pattern), by = 2L)]
  any(position > starts + 1e-6 & position <= ends[seq(1L, length(pattern), by = 2L)] + 1e-6)
}

# Item 1: the subtitle of plot_retro() -----------------------------------------

test_that("the subtitle of plot_retro() lists the terminal time steps in increasing order (item 1)", {
  withr::local_options(list(acl.theme = NULL))
  subtitle <- function(x) gsub("\n", " ", plot_retro(x)$labels$subtitle, fixed = TRUE)
  expect_match(subtitle(r4_retro(failed = 1L)), "The fit with terminal year 2018 failed the convergence diagnostics.",
               fixed = TRUE)
  expect_match(subtitle(r4_retro(peels = 4L, failed = 1:3)),
               "The fits with terminal years 2016, 2017 and 2018 failed the convergence diagnostics.", fixed = TRUE)
  both <- subtitle(r4_retro(peels = 4L, failed = c(1L, 3L), absent = c(2L, 4L)))
  expect_match(both, "The fits with terminal years 2016 and 2018 failed the convergence diagnostics.", fixed = TRUE)
  expect_match(both, "The fits with terminal years 2015 and 2017 returned no estimates.", fixed = TRUE)
  expect_match(subtitle(r4_retro(peels = 3L, absent = 2L)), "The fit with terminal year 2017 returned no estimates.",
               fixed = TRUE)
  # Quarter labels keep their order and their plain spaces.
  quarters <- subtitle(r4_retro(2010 + (0:39) / 4, failed = 1:3))
  expect_match(quarters, "The fits with terminal periods 2019 Q1, 2019 Q2 and 2019 Q3 failed the convergence diagnostics.",
               fixed = TRUE)
  expect_false(grepl("\u00a0", quarters, fixed = TRUE))
})

# Item 2: legend keys of dashed lines ------------------------------------------

test_that("dash patterns are read from line type names, numbers and hex strings (item 2)", {
  pattern <- ALSCL:::.acl_dash_pattern
  expect_identical(pattern("dashed"), c(4L, 4L))
  expect_identical(pattern(2), c(4L, 4L))
  expect_identical(pattern("dotdash"), c(1L, 3L, 4L, 3L))
  expect_identical(pattern("longdash"), c(7L, 3L))
  expect_identical(pattern("22"), c(2L, 2L))
  for (none in list("solid", "blank", 1, 0, "zz", "123", NA, c("dashed", "dotted"), 2.5, 7))
    expect_null(pattern(none))
})

test_that("a dashed key line ends at the end of a dash and shows a dash, a gap and a dash (item 2)", {
  width <- ALSCL:::.acl_dash_key_width
  expect_null(width("solid", 1))
  expect_null(width(c("solid", "blank"), c(1, 1)))
  # A dash, a gap and a dash: 12 units of the line width.
  expect_equal(r4_units(width(c("solid", "dashed"), 1), 1), 12)
  expect_equal(r4_units(width("dashed", 0.6), 0.6), 12)
  # With points on the lines the key holds two periods and a dash.
  expect_equal(r4_units(width("dashed", 0.9, point = TRUE), 0.9), 20)
  # Several line types: one length at which every key line ends in a dash.
  for (types in list(c("dashed", "dotdash"), c("solid", "longdash"), c("dashed", "dotted"), c("twodash", "dashed"))) {
    w <- width(types, 0.9)
    for (type in types) {
      p <- ALSCL:::.acl_dash_pattern(type)
      if (is.null(p)) next
      expect_true(r4_ends_in_dash(r4_units(w, 0.9), p), info = paste(types, collapse = "/"))
      expect_gte(r4_units(w, 0.9), sum(p) + p[1L])
    }
  }
  # Lines of different widths: each key line ends in a dash.
  w <- width(c("solid", "dashed"), c(1, 0.6))
  expect_true(r4_ends_in_dash(r4_units(w, 0.6), c(4, 4)))
})

test_that("the comparison plots widen the keys of all their merged legends (item 2)", {
  withr::local_options(list(acl.theme = NULL))
  for (style in c("default", "classic")) {
    acl_theme_set(style = style)
    p <- plot_compare_ts(r4_ts_fit("ACL"), r4_ts_fit("ALSCL"))
    # Five panels: lines of two thirds of compare_line_size.
    lw <- r4_line_width(p)
    expect_equal(lw, acl_theme("compare_line_size") * 2 / 3)
    widths <- vapply(c("colour", "linetype"), r4_key_width, numeric(1), p = p)
    expect_equal(widths[["colour"]], widths[["linetype"]])
    expect_true(r4_ends_in_dash(r4_units(widths[["colour"]], lw), c(4, 4)), info = style)
    expect_identical(ggplot2::get_guide_data(p, "colour")$.label, c("ACL", "ALSCL"))
  }
  acl_theme_set(style = "default")
})

test_that("plot_compare_growth() widens the keys and lists a long legend in one column (item 2)", {
  skip_if_not_installed("patchwork")
  withr::local_options(list(acl.theme = NULL))
  z <- r4_growth_fits()
  readings <- data.frame(Age = rep(1:6, each = 5),
                         Length = 50 * (1 - exp(-0.3 * (rep(1:6, each = 5) + 0.5))) + c(-2, -1, 0, 1, 2))
  means <- data.frame(age = 1:6, mean_length = 60 * (1 - exp(-0.3 * 1:6)))
  left <- plot_compare_growth(z$acl, z$alscl, ref_data = readings)[[1L]]
  expect_identical(ggplot2::get_guide_data(left, "colour")$.label,
                   c("ACL", "ALSCL", "Von Bertalanffy curve from age readings"))
  lw <- r4_line_width(left)
  expect_equal(lw, acl_theme("compare_line_size"))
  w <- r4_key_width(left, "colour")
  expect_equal(r4_key_width(left, "linetype"), w)
  for (p in list(c(4, 4), c(1, 3, 4, 3))) expect_true(r4_ends_in_dash(r4_units(w, lw), p))
  # The reference curve makes the row of keys wider than the panel: one
  # column, with the key of the age readings below the models.
  expect_identical(left$theme$legend.direction, "vertical")
  expect_identical(left$theme$legend.box, "vertical")
  both <- plot_compare_growth(z$acl, z$alscl, ref_data = readings, observed = means)[[1L]]
  expect_identical(both$theme$legend.direction, "vertical")
  expect_identical(both$guides$guides$colour$params$order, 1L)
  expect_identical(both$guides$guides$linetype$params$order, 1L)
  # Without the reference curve the keys stay in one row.
  for (p in list(plot_compare_growth(z$acl, z$alscl)[[1L]],
                 plot_compare_growth(z$acl, z$alscl, observed = means)[[1L]]))
    expect_null(p$theme$legend.direction)
})

test_that("plot_VB() widens the key of the curve from the growth parameters (item 2)", {
  withr::local_options(list(acl.theme = NULL))
  fit <- r4_growth_fits()$alscl
  p <- plot_VB(fit, parameter_curve = TRUE)
  w <- r4_key_width(p, "colour")
  lw <- p$layers[[which(vapply(p$layers, function(l) identical(l$aes_params$linetype, "dashed"), logical(1)))[1L]]]$aes_params$linewidth
  expect_equal(r4_units(w, lw), 12)
  # A solid model line alone keeps the default key.
  expect_true(is.na(r4_key_width(plot_VB(fit, observed = data.frame(age = 1:3, mean_length = c(10, 20, 30))),
                                 "colour")))
})

# Item 3: plot_VB() without an interval ----------------------------------------

test_that("the warnings of plot_VB() say that no interval is drawn (item 3)", {
  withr::local_options(list(acl.theme = NULL))
  z <- r4_growth_fits()
  expect_warning(plot_VB(z$alscl, se = TRUE), paste(
    "The model reports no standard error for mean length at age from the fitted numbers; no interval is drawn.",
    "For the interval that plot_VB(se = TRUE) drew before version 2.4.4, add parameter_curve = TRUE:",
    "it draws the curve computed from Linf, k and t0 with its interval."), fixed = TRUE)
  late <- r4_growth_fits(t0 = 10)$alscl
  warnings <- character()
  withCallingHandlers(plot_VB(late, se = TRUE, parameter_curve = TRUE), warning = function(w) {
    warnings <<- c(warnings, conditionMessage(w))
    invokeRestart("muffleWarning")
  })
  expect_true(paste("The model reports no standard error for mean length at age from the fitted numbers, and the curve",
                    "computed from Linf, k and t0 is not drawn; no interval is drawn.") %in% warnings)
  expect_warning(plot_VB(list(report = list(Linf = 70, vbk = .2, t0 = -.1)), se = TRUE), paste(
    "A growth confidence interval needs at least one estimated growth parameter (Linf, k or t0)",
    "and a finite full parameter covariance matrix; no interval is drawn."), fixed = TRUE)
  rd <- r4_rd("plot_VB.Rd")
  expect_match(rd, "gives a warning and draws no interval, because the model reports no standard error", fixed = TRUE)
  expect_match(rd, "a request for confidence intervals warns and draws no interval, preserving all", fixed = TRUE)
  expect_false(grepl("estimate only", rd, fixed = TRUE))
})

# Item 4: the age-length probability matrix ------------------------------------

test_that("help and messages call pla the age-length transition matrix (item 4)", {
  fit <- r4_growth_fits()$acl
  bare <- fit
  bare$report$pla <- NULL
  expect_error(length_at_age(bare, basis = "population"),
               "The ACL report must contain the age-length transition matrix (pla) and numbers at age (NA).",
               fixed = TRUE)
  expect_error(ssb_at_age(fit, maturity = rep(1, 6)), paste(
    "Biomass at age of this ACL fit is unavailable: it needs numbers at age, the age-length transition matrix",
    "and the weight at length used in the fit (a live TMB object or a stored recipe). Supply weight at age in weight."),
    fixed = TRUE)
  pages <- c("length_at_age.Rd", "ssb_at_age.Rd", "relative_catch.Rd", "plot_VB.Rd", "plot_compare_growth.Rd",
             "plot_length_at_age.Rd", "project_model.Rd", "simulate_example_data.Rd")
  for (page in pages) {
    rd <- r4_rd(page)
    expect_false(grepl("age-length key", rd, fixed = TRUE), info = page)
    expect_match(rd, "age-length transition matrix", fixed = TRUE, info = page)
  }
  expect_match(r4_rd("plot_compare_growth.Rd"),
               "the heatmap is its age-length transition matrix (\\code{report$pla})", fixed = TRUE)
})

# Items 5 to 7: help of diagnostic_metrics(), plot_length_at_age() and polish --

test_that("the help of diagnostic_metrics() names the fits that AIC cannot compare as compare_models() does (item 5)", {
  rd <- r4_rd("diagnostic_metrics.Rd")
  expect_match(rd, paste("AIC and BIC cannot compare fits that differ in the maps of the random effects",
                         "(dev_log_R, dev_log_F, dev_log_N0), in the natural mortality rate (M), in survey",
                         "catchability at length (survey_q, or sel_L50 and sel_L95) or in survey_q_age;"), fixed = TRUE)
  expect_match(rd, paste("Fits that differ only in which process standard deviations and correlations are fixed,",
                         "and at what values, can be compared, because the deviations are random effects,",
                         "integrated out of the objective by the Laplace approximation."), fixed = TRUE)
  expect_false(grepl("in whether their standard deviations and correlations are fixed", rd, fixed = TRUE))
})

test_that("the help of plot_length_at_age() limits constant panels to panels with their own y axis (item 6)", {
  expect_match(r4_rd("plot_length_at_age.Rd"), paste(
    "When each panel has its own y axis, as with the default \\code{facet_scales = \"free\"} or with",
    "\\code{\"free_y\"}, a panel whose values do not change over time"), fixed = TRUE)
  expect_match(r4_rd("plot_length_at_age.Rd"),
               "with \\code{\"fixed\"} or \\code{\"free_x\"} the panels share one y axis, labelled as usual.", fixed = TRUE)
  expect_identical(formals(plot_length_at_age)$facet_scales, "free")
})

test_that("the help of polish lists the bounds among the conditions of a step (item 7)", {
  sentence <- paste("A step is kept only when the Hessian is positive definite, the parameters stay within their",
                    "bounds, the maximum absolute gradient decreases and the objective does not rise by more than")
  for (page in c("run_acl.Rd", "run_alscl.Rd")) expect_match(r4_rd(page), sentence, fixed = TRUE, info = page)
})

# Item 8: sim_cal() does not use M ---------------------------------------------

test_that("sim_cal() does not use M, and sim_data() stops for a vector M (item 8)", {
  pa <- initialize_params(species = "flatfish")
  vector_M <- pa
  vector_M$M <- rep(pa$M, pa$nage)
  expect_identical(sim_cal(vector_M), sim_cal(pa))
  bio <- sim_cal(pa)
  out <- withr::local_tempdir()
  expect_error(sim_data(bio, vector_M, output_dir = out),
               "sim_data() uses a single natural mortality rate. M must be one nonnegative number.", fixed = TRUE)
  expect_length(list.files(out), 0L)
})

# Item 9: time labels -----------------------------------------------------------

test_that("a table without column names and time steps that coincide give the time-label message (item 9)", {
  start <- paste("The time labels in the header row of data.CatL must be increasing numbers, for example",
                 "2000, 2001 for years or 2000, 2000.25, 2000.5, 2000.75 for quarters")
  x <- fixture_frames()
  tables <- x[c("data.CatL", "data.wgt", "data.mat")]
  for (name in names(tables)) {
    bare <- tables
    names(bare[[name]]) <- NULL
    expect_error(prepare_alscl_data(bare), paste0(
      "The time labels in the header row of ", name, " must be increasing numbers, for example ",
      "2000, 2001 for years or 2000, 2000.25, 2000.5, 2000.75 for quarters; ", name, " has no column names."),
      fixed = TRUE)
  }
  # A time step of the fits below the precision of the labels (15
  # significant digits) makes two time steps coincide.
  step <- 2^-37
  labels <- sprintf("%.17g", 2000 + (0:2) * step)
  observed <- matrix(c(11:19), 3, 3)
  fit <- list(model_type = "ACL", growth_step = step, report = list(Elog_index = log(observed)))
  data <- data.frame(LengthBin = c("10", "20", "30"), observed, check.names = FALSE)
  names(data)[-1L] <- labels
  expect_error(ALSCL:::.acl_plot_comparison_grid(list(fit, fit), data), paste0(start, "; they do not increase."),
               fixed = TRUE)
  # Labels on an ordinary grid pass.
  names(data)[-1L] <- c("2000", "2001", "2002")
  fit$growth_step <- 1
  expect_identical(ALSCL:::.acl_plot_comparison_grid(list(fit, fit), data)$year, c(2000, 2001, 2002))
})

# Item 10: source files in ASCII -------------------------------------------------

test_that("the R source files are ASCII (item 10)", {
  source_dir <- test_path("..", "..", "R")
  skip_if_not(dir.exists(source_dir))
  for (file in list.files(source_dir, pattern = "\\.[Rr]$", full.names = TRUE)) {
    bytes <- readBin(file, "raw", file.info(file)$size)
    expect_false(any(bytes > as.raw(127)), info = basename(file))
  }
})
