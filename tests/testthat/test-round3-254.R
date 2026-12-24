# Round 3 of the follow-up review of version 2.5.4: the optimizer note in
# summary() and diagnose_model(), the function named by the deprecation
# warning of len_lower and len_upper, workflow results in plot_compare_ts()
# and plot_compare_growth(), one message for time labels, the help of polish
# and of palette, the argument named by residuals() and nobs(), the legends
# of plot_retro(), plot_compare_residuals(), plot_compare_metrics() and
# plot_length_at_age(), vertical tick labels, the colour bar of plot_pla()
# and the caption of plot_length_at_age().

# The help pages of the package, parsed once for the whole file.
r3_db <- local({
  db <- NULL
  function() {
    if (is.null(db)) db <<- test_rd_database()
    db
  }
})
# The text of a help page, with the white space of the Rd source collapsed.
r3_rd <- function(name) gsub("\\s+", " ", paste(as.character(r3_db()[[name]]), collapse = ""))

# Two fits of the five-year fixture, with the survey table they were fitted
# to: `code0`, which nlminb() finishes with code 0, and `code1`, which
# nlminb() stops at its iteration limit (code 1) from half the value of
# mean_log_R that generated the survey index; the refinement then reaches
# its gradient tolerance, so that the fit passes the numerical checks.
r3_fits <- local({
  fits <- NULL
  function() {
    if (is.null(fits)) {
      f <- fit_fixture("ACL")
      args <- c(f$input, list(parameters = f$parameters, map = f$map, silent = TRUE,
                              control = list(iter.max = 1)))
      args$parameters$mean_log_R <- log(50)
      fits <<- list(code0 = f$result, code1 = do.call(run_acl, args), catl = f$input$data.CatL)
    }
    fits
  }
})

# Every warning of an expression and the message of its error, if any.
r3_conditions <- function(expr) {
  warnings <- character()
  error <- tryCatch(withCallingHandlers({
    force(expr)
    NULL
  }, warning = function(w) {
    warnings <<- c(warnings, conditionMessage(w))
    invokeRestart("muffleWarning")
  }), error = function(e) conditionMessage(e))
  list(warnings = warnings, error = error)
}

# The text of printed lines from line `from` to the line before `to`, with
# the white space of the wrapped lines collapsed.
r3_joined <- function(lines, from, to) trimws(gsub("\\s+", " ", paste(lines[from:(to - 1L)], collapse = " ")))

# Rows and columns of the keys of the first legend of a plot or a patchwork.
r3_key_grid <- function(p) {
  grDevices::pdf(NULL)
  on.exit(grDevices::dev.off(), add = TRUE)
  gt <- if (inherits(p, "patchwork")) patchwork::patchworkGrob(p) else ggplot2::ggplotGrob(p)
  for (i in grep("^guide-box", gt$layout$name)) {
    box <- gt$grobs[[i]]
    if (!inherits(box, "gtable")) next
    for (legend in box$grobs) {
      if (!inherits(legend, "gtable")) next
      keys <- grep("^key-[0-9]+-[0-9]+-bg$", legend$layout$name)
      if (length(keys))
        return(c(rows = length(unique(legend$layout$t[keys])), cols = length(unique(legend$layout$l[keys]))))
    }
  }
  NULL
}

# A retrospective result, as plot_retro() reads it, in which the peels
# `failed` failed the numerical checks (as in test-round2-workflows-254.R).
r3_retro <- function(times = 2000:2019, peels = 3L, failed = integer()) {
  Y <- length(times)
  d <- expand.grid(step = seq_len(Y), Peel = 0:peels, Variable = c("B", "Rec", "SSB", "N"),
                   stringsAsFactors = FALSE)
  d <- d[d$step <= Y - d$Peel, ]
  d$Year <- times[d$step]
  terminal <- times[Y - d$Peel]
  d$Value <- 1e5 + 1e3 * d$step + 100 * d$Peel
  d$NumericalOK <- !d$Peel %in% failed
  d$RetrospectiveYear <- factor(terminal, levels = rev(times[seq.int(Y - peels, Y)]))
  d$step <- NULL
  valid <- peels - length(failed)
  list(results = d, last_points = d[d$Year == terminal, ],
       rho_text = data.frame(Variable = c("B", "Rec", "SSB", "N"), Rho = if (valid == peels) .01 else NA_real_,
                             Year = times[2L], Valid = valid == peels, ValidPeels = valid, RequestedPeels = peels),
       model_type = "acl",
       fit_diagnostics = data.frame(Peel = 0:peels, RetrospectiveYear = times[Y - 0:peels], error = "",
                                    numerical_ok = !(0:peels) %in% failed))
}

# An age-length probability matrix of `A` age classes over 30 length bins of
# 2 cm, normal with standard deviation `sd` around 10 + 6 times the age, for
# plot_pla().
r3_pla <- function(sd, A = 8L) {
  mid <- seq(5, by = 2, length.out = 30L)
  key <- vapply(seq_len(A), function(a) {
    d <- stats::dnorm(mid, 10 + 6 * a, sd)
    d / sum(d)
  }, mid)
  list(report = list(pla = key), len_label = as.character(mid), age = seq_len(A), year = 2001:2005)
}

# Item 1: the optimizer note ----------------------------------------------------

test_that("summary() prints the optimizer note of a fit that passes the checks below the checks (item 1)", {
  skip_on_cran()
  fits <- r3_fits()
  fit <- fits$code1
  expect_identical(fit$convergence_code, 1L)
  expect_true(fit$diagnostics$numerical_ok)
  note <- fit$diagnostics$notes
  expect_length(note, 1L)
  expect_match(note, paste0("^nlminb\\(\\) stopped with code 1 \\(iteration limit reached without convergence\\)\\. ",
                            ".*the fit passes the convergence diagnostics, which do not use the optimizer code\\.$"))
  s <- summary(fit)
  expect_identical(s$notes, note)
  printed <- utils::capture.output(print(s))
  first <- grep("^Note: ", printed)
  expect_length(first, 1L)
  # Below the table of the numerical checks, above the parameters, and once.
  expect_gt(first, grep("Parameter at a natural-scale boundary", printed, fixed = TRUE))
  parameters <- grep("^Estimated parameters", printed)
  expect_lt(first, parameters)
  expect_identical(r3_joined(printed, first, parameters), paste0("Note: ", note))
  expect_false(any(grepl("^Issues", printed)))
  # A fit stored without diagnostics gets the same note from the checks
  # that summary() computes.
  old <- fit
  old$diagnostics <- NULL
  expect_true(summary(old)$diagnostics$numerical_ok)
  expect_identical(summary(old)$notes, note)
  # A fit with code 0 has no note, and print() of a fit names no code.
  expect_identical(fits$code0$convergence_code, 0L)
  expect_null(summary(fits$code0)$notes)
  expect_false(any(grepl("^Note:", utils::capture.output(print(summary(fits$code0))))))
  expect_false(any(grepl("nlminb|optimizer code", utils::capture.output(print(fit)))))
})

test_that("diagnose_model() prints the optimizer note after the stored checks (item 1)", {
  skip_on_cran()
  fits <- r3_fits()
  fit <- fits$code1
  printed <- utils::capture.output(table <- diagnose_model(fits$catl, fit))
  expect_s3_class(table, "alscl_diagnosis")
  first <- grep("^Note: ", printed)
  expect_length(first, 1L)
  expect_identical(first, max(grep("^Plausibility notes:", printed)) + 1L)
  expect_identical(r3_joined(c(printed, ""), first, length(printed) + 1L), paste0("Note: ", fit$diagnostics$notes))
  expect_false(any(grepl("^Note:", utils::capture.output(diagnose_model(fits$catl, fits$code0)))))
})

test_that("the help of summary() and diagnose_model() describes the optimizer note (item 1)", {
  rd <- r3_rd("summary.alscl_fit.Rd")
  expect_match(rd, paste("For a fit without stored diagnostics it is computed from the stored estimates, gradient,",
                         "Hessian status, covariance matrix and boundary status. The verdict does not use the",
                         "optimizer code: for a fit that passes the convergence diagnostics with a nonzero code, notes",
                         "gives the code and the message of"), fixed = TRUE)
  expect_match(rd, "print shows the notes below the table of the convergence diagnostics.", fixed = TRUE)
  expect_false(grepl("computed from the stored optimizer code", rd, fixed = TRUE))
  expect_match(r3_rd("diagnose_model.Rd"), paste(
    "For a fit that passes the convergence diagnostics with a nonzero optimizer code, it then prints the note of"),
    fixed = TRUE)
})

# Item 2: the function named by the deprecation warning -------------------------

test_that("the deprecation warning of len_lower and len_upper names the workflow function called (item 2)", {
  ALSCL:::.acl_reset_deprecations()
  on.exit(ALSCL:::.acl_reset_deprecations(), add = TRUE)
  x <- YTF_example
  x$fit_args$len_lower <- c(-Inf, x$fit_args$len_border)
  x$fit_args$len_upper <- c(x$fit_args$len_border, Inf)
  file <- tempfile(fileext = ".rds")
  on.exit(unlink(file), add = TRUE)
  # Each call stops after the warning, before any fit.
  calls <- list(
    hindcast_model = function() hindcast_model(x, nfolds = 100),
    fit_scenarios = function() fit_scenarios(x, list(a = list(data.CatL = 1))),
    save_assessment = function() save_assessment(list(model_type = "ACL"), file, x = x),
    retro_model = function() retro_model(nyear = 100, data.CatL = x, model_type = "acl", silent = TRUE))
  for (name in names(calls)) {
    ALSCL:::.acl_reset_deprecations()
    out <- r3_conditions(calls[[name]]())
    expect_false(is.null(out$error))
    expect_length(out$warnings, 1L)
    expect_true(startsWith(out$warnings[1L], paste0(
      name, "(): arguments 'len_lower' and 'len_upper' are deprecated and will be removed.")))
  }
  expect_false(file.exists(file))
})

# Item 3: workflow results in plot_compare_ts() and plot_compare_growth() ------

test_that("plot_compare_ts() and plot_compare_growth() name a workflow result and a failed fit (item 3)", {
  fit <- growth_plot_fixture(list(model_type = "ACL", age = 1:4, report = list(Linf = 60, vbk = 0.2, t0 = 0)))
  retro <- list(results = data.frame(), rho_text = data.frame())
  failed <- structure(list(error = "boom", model_type = "ACL"), class = c("alscl_fit_error", "list"))
  first <- paste("Model 1 is the result of a retrospective analysis (retro_model(), retro_acl() or",
                 "retro_alscl()), not one fit, and cannot be used here.")
  second <- "Model 2 is a failed fit without estimates and cannot be used here. Fit error: boom"
  expect_error(plot_compare_ts(retro, fit), first, fixed = TRUE)
  expect_error(plot_compare_ts(fit, failed), second, fixed = TRUE)
  expect_error(plot_compare_growth(retro, fit), first, fixed = TRUE)
  expect_error(plot_compare_growth(fit, failed), second, fixed = TRUE)
})

# Item 4: one message for time labels -------------------------------------------

test_that("the readers, the fits, retrospectives and comparison plots give one time-label message (item 4)", {
  start <- paste("The time labels in the header row of data.CatL must be increasing numbers, for example",
                 "2000, 2001 for years or 2000, 2000.25, 2000.5, 2000.75 for quarters")
  tables <- c("data.CatL", "data.wgt", "data.mat")
  relabel <- function(labels) {
    x <- fixture_frames()
    for (name in tables) names(x[[name]])[-1L] <- labels
    x
  }
  unnamed <- fixture_frames()
  for (name in tables) {
    m <- as.matrix(unnamed[[name]])
    colnames(m) <- NULL
    unnamed[[name]] <- m
  }
  cases <- list(list(relabel(paste0("2000Q", 1:5)), "; \"2000Q1\" is not a number."),
                list(relabel(as.character(2004:2000)), "; they do not increase."),
                list(unnamed, "; data.CatL has no column names."))
  for (case in cases) {
    x <- case[[1L]]
    message <- paste0(start, case[[2L]])
    expect_error(do.call(ALSCL:::.acl_prepare_data, x), message, fixed = TRUE)
    expect_error(run_acl(x, silent = TRUE), message, fixed = TRUE)
    expect_error(retro_acl(x, nyear = 2, silent = TRUE), message, fixed = TRUE)
    expect_error(prepare_alscl_data(x[tables]), message, fixed = TRUE)
    expect_identical(check_alscl_data(x, "acl")$errors, message)
    expect_error(ALSCL:::.acl_plot_comparison_grid(list(), x$data.CatL), message, fixed = TRUE)
  }
  skip_on_cran()
  fit <- r3_fits()$code0
  for (case in cases) {
    message <- paste0(start, case[[2L]])
    expect_error(plot_compare_CatL(fit, fit, case[[1L]]$data.CatL), message, fixed = TRUE)
    expect_error(plot_compare_residuals(fit, fit, case[[1L]]$data.CatL), message, fixed = TRUE)
    expect_error(plot_compare_metrics(fit, fit, case[[1L]]$data.CatL), message, fixed = TRUE)
  }
})

# Item 5: the help of polish ---------------------------------------------------

test_that("the help of polish gives the three conditions of a Newton step (item 5)", {
  # Since round 4 the help also names the bounds (test-round4-254.R, item 7).
  polish <- paste("or the five were used. A step is kept only when the Hessian is positive definite, the",
                  "parameters stay within their bounds, the maximum absolute gradient decreases and the",
                  "objective does not rise by more than 1 x 10^-8, or, in the further five steps, by more",
                  "than its working precision. FALSE skips them.")
  for (page in c("run_acl.Rd", "run_alscl.Rd", "sim_model.Rd", "sim_acl.Rd", "retro_model.Rd"))
    expect_match(r3_rd(page), polish, fixed = TRUE)
  details <- r3_rd("run_acl.Rd")
  expect_match(details, paste("A Newton step that fails one of the last three conditions is halved, up to 15",
                              "times, until it meets them; when none of the halved steps meets them, the step",
                              "cannot be accepted. The steps stop at a step that cannot be accepted, when the",
                              "Hessian is not positive definite, when a parameter lies within 1 x 10^-7 of a",
                              "bound, or when the maximum absolute gradient falls below 1 x 10^-6"), fixed = TRUE)
  expect_match(details, paste("a second pass of up to five steps keeps the other conditions and allows the",
                              "objective to rise by at most its working precision"), fixed = TRUE)
})

test_that("the additional Newton steps halve a step that raises the objective (item 5)", {
  # f(x) = sqrt(1 + x^2) from x = 2: the Newton step x (1 + x^2) = 10 and
  # its half overshoot to -8 and -3, where the objective is higher; a
  # quarter of it reaches -0.5, where the objective and the gradient are
  # lower.
  objective <- list(fn = function(x) sqrt(1 + x^2), gr = function(x) x / sqrt(1 + x^2))
  r <- ALSCL:::.acl_polish(objective, 2, -Inf, Inf)
  expect_identical(r$history$step_scale[1L], 0.25)
  expect_identical(r$status, "gradient_tolerance")
  # A step that would leave the bounds is halved in the same way.
  r <- ALSCL:::.acl_polish(objective, 2, -1, Inf)
  expect_identical(r$history$step_scale[1L], 0.25)
})

# Items 6 and 13: palette matching and its help ---------------------------------

test_that("palettes of heat maps and of series match as their help says (items 6 and 13)", {
  withr::local_options(list(acl.theme = NULL))
  scale_colors <- function(scale) scale$palette(c(0, 0.5, 1))
  heat <- function(palette) scale_colors(ALSCL:::.acl_fill_continuous(palette))
  viridis <- function(option) scale_colors(ggplot2::scale_fill_viridis_c(option = option))
  expect_identical(heat("lan"), heat("lancet"))
  expect_identical(heat("c"), viridis("C"))
  expect_identical(heat("ci"), viridis("cividis"))
  expect_identical(heat("A"), viridis("magma"))
  expect_identical(heat("h"), viridis("turbo"))
  expect_identical(heat("Viridis"), viridis("viridis"))
  expect_error(heat("zzz"), "not \"zzz\"", fixed = TRUE)
  # Palettes of series take the six palette names only.
  expect_identical(acl_palette(3, palette = "lan"), acl_palette(3, palette = "lancet"))
  expect_identical(acl_palette(3, palette = "A"), acl_palette(3, palette = "aaas"))
  for (value in c("c", "ci", "h", "Viridis", "zzz"))
    expect_error(acl_palette(3, palette = value), paste0("not \"", value, "\""), fixed = TRUE)
  expect_error(acl_theme_set(palette = "zzz"), "not \"zzz\"", fixed = TRUE)
  expect_error(plot_retro(r3_retro(), palette = "zzz"), "not \"zzz\"", fixed = TRUE)
  expect_identical(ggplot2::ggplot_build(plot_retro(r3_retro(), palette = "lan"))$data[[1L]]$colour,
                   ggplot2::ggplot_build(plot_retro(r3_retro(), palette = "lancet"))$data[[1L]]$colour)
  # plot_ridges() takes full names only.
  expect_message(fill <- ALSCL:::.acl_ridges_palette("lan", 3L), "Unknown palette 'lan', using 'viridis'",
                 fixed = TRUE)
  expect_identical(fill$palette(3L), ggplot2::scale_fill_viridis_d(option = "D")$palette(3L))

  expect_match(r3_rd("plot_compare_F.Rd"), paste(
    'A palette name ("default", "npg", "aaas", "nejm", "lancet" or "jama") gives a gradient to the primary',
    'color of that palette; a viridis option ("magma", "inferno", "plasma", "viridis", "cividis", "rocket",',
    '"mako" or "turbo", or a letter from "A" to "H", in this order) gives that viridis scale. A unique',
    'abbreviation is accepted, such as "lan" for "lancet"; a single letter from "A" to "H" is a viridis',
    'option, so "d" is "D", not "default". Any other value is an error. Letter case does not matter.'),
    fixed = TRUE)
  categorical <- 'A unique abbreviation is accepted, such as "lan" for "lancet"; any other value is an error.'
  for (page in c("acl_palette.Rd", "acl_theme_set.Rd", "plot_retro.Rd"))
    expect_match(r3_rd(page), categorical, fixed = TRUE)
  expect_match(r3_rd("plot_ridges.Rd"), paste(
    "Names are not abbreviated: any other single value, such as \\code{\"lan\"} or one color, gives a",
    "message and the viridis palette."), fixed = TRUE)

  skip_on_cran()
  fit <- r3_fits()$code0
  expect_identical(scale_colors(plot_compare_F(fit, fit, palette = "c")$scales$get_scales("fill")), viridis("C"))
  expect_error(plot_compare_F(fit, fit, palette = "zzz"), "not \"zzz\"", fixed = TRUE)
})

# Item 11: the argument named by residuals() and nobs() -------------------------

test_that("residuals() and nobs() name their argument object (item 11)", {
  fit <- structure(list(model_type = "ACL", report = list(Elog_index = matrix(0, 2L, 2L))),
                   class = c("alscl_fit", "list"))
  unavailable <- "Observed data are unavailable; retain object$observations when saving a fit."
  expect_error(residuals(fit), unavailable, fixed = TRUE)
  expect_error(nobs(fit), unavailable, fixed = TRUE)
  failed <- structure(list(model_type = "ACL", error = "boom"), class = c("alscl_fit", "list"))
  expect_error(residuals(failed), "object is a failed fit without estimates and cannot be used here. Fit error: boom",
               fixed = TRUE)
  expect_error(nobs(failed), "object is a failed fit without estimates", fixed = TRUE)
  # The plots keep the name of their argument.
  expect_error(plot_residuals(fit), "retain model_result$observations", fixed = TRUE)
})

# Item 12: the key of the failed fits of plot_retro() ---------------------------

test_that("the key of the failed fits of plot_retro() shows two dashes of their line (item 12)", {
  withr::local_options(list(acl.theme = NULL))
  # The width is set in the theme of the plot, for every legend.
  key_width <- function(p) as.numeric(grid::convertWidth(p$theme$legend.key.width, "in"))
  line_width <- function(p) {
    layers <- Filter(function(layer) !is.null(layer$mapping$linetype) && !isFALSE(layer$show.legend), p$layers)
    layers[[1L]]$aes_params$linewidth
  }
  for (style in c("default", "classic")) {
    acl_theme_set(style = style)
    p <- plot_retro(r3_retro(failed = 2L))
    # Three dashes of four line widths (1/96 inch each) over the middle 80
    # percent of the key: a dash, a gap and a dash.
    expect_equal(key_width(p), 3 * 4 * line_width(p) * ggplot2::.pt / 96 / 0.8)
    expect_gt(key_width(p), 0.4)
    expect_identical(ggplot2::get_guide_data(p, "linetype")$.label, c("Passed", "Failed"))
  }
  acl_theme_set(style = "default")
  expect_equal(key_width(plot_retro(r3_retro(failed = 2L))), 3 * 4 * 1 * ggplot2::.pt / 96 / 0.8)
  # Without a failed fit there is no legend of line types and no widened key.
  expect_null(ggplot2::get_guide_data(plot_retro(r3_retro()), "linetype"))
  expect_null(plot_retro(r3_retro())$theme$legend.key.width)
})

# Item 14: vertical tick labels --------------------------------------------------

test_that("vertical tick labels are centered on their tick at 90 and -90 degrees (item 14)", {
  withr::local_options(list(acl.theme = NULL))
  fit <- list(year = 2001:2020, report = list(Rec = 100 + 30 * sin(1:20)))
  text <- function(p) ggplot2::calc_element("axis.text.x.bottom", ggplot2::complete_theme(p$theme))
  margin <- function(p) as.numeric(ggplot2::calc_element("plot.margin", ggplot2::complete_theme(p$theme)))[2L]
  for (angle in c(90, -90)) {
    expect_identical(ALSCL:::.acl_x_angle_theme(angle)$axis.text.x$vjust, 0.5)
    acl_theme_set(x_angle = angle)
    p <- plot_recruitment(fit)
    expect_identical(text(p)$vjust, 0.5)
    expect_identical(text(p)$hjust, if (angle > 0) 1 else 0)
    # The last label, centered on the last tick, reaches half a line (5
    # points at the text size 10) beyond it.
    expect_equal(margin(p), 6)
    expect_equal(ALSCL:::.acl_label_reach(4L, angle, 10), 5)
  }
  expect_identical(theme_acl(x_angle = 90)[[3L]]$axis.text.x$vjust, 0.5)
  # Slanted labels at another positive angle end at their tick.
  acl_theme_set(x_angle = 45)
  expect_equal(margin(plot_recruitment(fit)), 5.5)
  expect_match(r3_rd("theme_acl.Rd"), paste("slanted labels end at their tick mark for positive angles and start at",
                                            "it for negative angles, and vertical labels (90 or -90) are centered",
                                            "on it."), fixed = TRUE)
})

# Item 15: side legends of plot_compare_residuals() and plot_compare_metrics() --

test_that("a collected legend at the left or the right of the comparison figures is a column (item 15)", {
  expect_identical(ALSCL:::.acl_collected_legend_position("right"), "right")
  expect_identical(ALSCL:::.acl_collected_legend_position("left"), "left")
  expect_identical(ALSCL:::.acl_collected_legend_position("top"), "bottom")
  expect_identical(ALSCL:::.acl_collected_legend_position("bottom"), "bottom")
  skip_on_cran()
  skip_if_not_installed("patchwork")
  withr::local_options(list(acl.theme = NULL))
  fits <- r3_fits()
  cres <- function(pos) suppressMessages(plot_compare_residuals(fits$code0, fits$code0, fits$catl,
    model1_name = "first", model2_name = "second", legend_pos = pos))
  metrics <- function(pos) suppressMessages(plot_compare_metrics(fits$code0, fits$code0, fits$catl,
    model1_name = "first", model2_name = "second", legend_pos = pos))
  for (pos in c("right", "left")) {
    expect_identical(r3_key_grid(cres(pos)), c(rows = 2L, cols = 1L))
    expect_identical(r3_key_grid(metrics(pos)), c(rows = 2L, cols = 1L))
  }
  expect_identical(r3_key_grid(cres("bottom")), c(rows = 1L, cols = 2L))
  expect_identical(r3_key_grid(cres("top")), c(rows = 1L, cols = 2L))
  # The column of keys widens the recommended figure by less than a row of
  # keys did (11.68 inches for this figure), and the figure is no higher
  # than with the legend below the panels.
  right <- acl_figure_size(cres("right"))
  below <- acl_figure_size(cres("bottom"))
  expect_lt(right[["width"]] - below[["width"]], 1.4)
  expect_lte(right[["height"]], below[["height"]])
})

# Item 16: the legend of the age classes of plot_length_at_age() ----------------

test_that("the legend of the age classes of plot_length_at_age() is a row below the panel (item 16)", {
  skip_on_cran()
  local_classic_style()
  fit <- r3_fits()$code0
  p <- plot_length_at_age(fit, facet_by = "none")
  expect_identical(p$theme$legend.position, "bottom")
  expect_identical(r3_key_grid(p), c(rows = 1L, cols = 4L))
  expect_identical(p$theme$plot.caption$hjust, 0)
  expect_equal(acl_figure_size(p)[["width"]], 8)
  # A legend that the theme puts at the right is a column.
  acl_theme_set(legend_position = "right")
  p <- plot_length_at_age(fit, facet_by = "none")
  expect_identical(p$theme$legend.position, "right")
  expect_identical(r3_key_grid(p), c(rows = 4L, cols = 1L))
})

# Item 17: the colour bar of plot_pla() -------------------------------------------

test_that("the colour bar of plot_pla() is 2.5 inches long with labels that do not overlap (item 17)", {
  withr::local_options(list(acl.theme = NULL))
  size <- 10
  for (sd in c(2, 4, 6, 10)) {
    p <- plot_pla(r3_pla(sd))
    guide <- p$scales$get_scales("fill")$guide
    expect_s3_class(guide, "GuideColourbar")
    expect_equal(as.numeric(grid::convertWidth(guide$params$theme$legend.key.width, "in")), 2.5)
    data <- ggplot2::get_guide_data(p, "fill")
    expect_gte(nrow(data), 2L)
    # Label centres along the bar, in points, at least a label width (0.6
    # of the text size per character) and one character apart.
    at <- data$.value * 2.5 * 72
    width <- nchar(data$.label) * 0.6 * size
    expect_true(all(diff(at) >= (utils::head(width, -1L) + utils::tail(width, -1L)) / 2 + 0.6 * size))
  }
  # The largest probability below 0.125: four labels, not five.
  expect_identical(ggplot2::get_guide_data(plot_pla(r3_pla(10)), "fill")$.label,
                   c("0.025", "0.050", "0.075", "0.100"))
  # A colour bar at the right, as under the classic style, keeps the breaks
  # and the guide of ggplot2.
  local_classic_style()
  p <- plot_pla(r3_pla(6))
  expect_identical(p$scales$get_scales("fill")$guide, "colourbar")
  expect_s3_class(p$scales$get_scales("fill")$breaks, "waiver")
})

# Item 18: the caption of plot_length_at_age() ------------------------------------

test_that("the caption of plot_length_at_age() names the default points in lower case (item 18)", {
  skip_on_cran()
  withr::local_options(list(acl.theme = NULL))
  fit <- r3_fits()$code0
  observed <- data.frame(age = c(2, 3), mean_length = c(30, 40), year = c(2001, 2002))
  p <- plot_length_at_age(fit, facet_by = "none", observed = observed)
  expect_match(p$labels$caption, "^Lines show the model and points show age readings\\.")
  p <- plot_length_at_age(fit, facet_by = "none", observed = observed, observed_name = "Otolith means")
  expect_match(p$labels$caption, "^Lines show the model and points show Otolith means\\.")
  # The legend of the age facets keeps the name as written.
  p <- plot_length_at_age(fit, facet_by = "age", observed = observed)
  expect_true("Age readings" %in% ggplot2::get_guide_data(p, "colour")$.label)
  expect_match(r3_rd("plot_length_at_age.Rd"), paste(
    'Default is "Age readings", which the caption writes in lower case ("points show age readings"); a name',
    'given is used as written.'), fixed = TRUE)
})
