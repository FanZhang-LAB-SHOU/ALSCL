# Round 2 of the follow-up review of version 2.5.4: projections, profiles,
# retrospectives, simulations, model comparisons and residual checks. Each
# test fails before these fixes.

# The text of a help page, with the white space of the Rd source collapsed.
round2w_rd <- function(name) gsub("\\s+", " ", paste(as.character(test_rd_database()[[name]]), collapse = ""))

# A hand-made fit with three age classes, two length bins and three fitted
# quarterly time steps, whose recipe holds the natural mortality rate `M`.
round2w_projection_fit <- function(model = "ACL", M = .2) {
  A <- 3L; L <- 2L; Y <- 3L
  report <- list(pla = matrix(rep(c(.25, .75), A), L, A))
  if (model == "ACL") {
    report[["NA"]] <- matrix(seq_len(A) * 10, A, Y)
    report$F <- matrix(seq_len(A) / 10, A, Y)
  } else {
    report$NLA <- array(seq_len(L * A) * 10, c(L, A, Y))
    report$G <- matrix(c(.5, .5, 0, 1), L, L)
    report$FL <- matrix(c(.1, .3), L, Y)
  }
  structure(list(report = report, model_type = model, len_mid = c(10, 20),
    len_label = c("5-15", "15-25"), age = seq_len(A) * .25, year = 2020 + (0:2) / 4,
    growth_step = .25, recipe = list(args = list(M = M))), class = c("alscl_fit", "list"))
}
round2w_project <- function(fit, M = NULL, F = c(.1, .3), recruitment = c(50, 70)) {
  h <- length(recruitment)
  project_model(fit, F = F, recruitment = recruitment, weight = matrix(1, 2, h),
                maturity = matrix(.5, 2, h), M = M)
}

# A retrospective result, as plot_retro() reads it, in which the peels
# `failed` failed the numerical checks. The estimates are of the size of
# the YTF_example estimates, so the axis labels are as wide as in a real
# figure (for example "120,000").
round2w_retro <- function(times = 2000:2019, peels = 3L, failed = integer()) {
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

# TRUE when the subtitle of `p` lies inside a figure of the size that
# acl_figure_size() recommends: the columns left of the panels, where the
# subtitle starts, and the widest subtitle line together are not wider than
# the figure.
round2w_subtitle_fits <- function(p) {
  size <- acl_figure_size(p)
  grDevices::pdf(NULL, width = size[["width"]], height = size[["height"]])
  on.exit(grDevices::dev.off(), add = TRUE)
  gt <- ggplot2::ggplotGrob(p)
  i <- which(gt$layout$name == "subtitle")
  left <- sum(grid::convertWidth(gt$widths[seq_len(gt$layout$l[i] - 1L)], "in", valueOnly = TRUE))
  width <- grid::convertWidth(grid::grobWidth(gt$grobs[[i]]), "in", valueOnly = TRUE)
  left + width <= size[["width"]]
}

# A hand-made result that passes the numerical checks, with the survey
# observations of fixture_frames() and a recipe, for compare_models(),
# summarize_simulations() and check_fit().
round2w_fit <- function(objective = 10, model = "ACL") {
  d <- fixture_frames()$data.CatL
  observed <- as.matrix(d[-1L])
  list(model_type = model, year = 2000:2004, age = 1:4, F_structure = "group_year",
    len_label = as.character(d[[1L]]), len_mid = c(10, 22.5, 27.5, 32.5, 37.5, 42.5, 47.5, 52.5, 57.5),
    observations = observed,
    report = list(Elog_index = log(observed * rep(c(.9, 1.1), length.out = length(observed))),
                  SSB = c(11, 18, 30, 40, 50), Rec = c(2, 4, 6, 8, 10)),
    opt = list(par = c(mean_log_R = 1), objective = objective, convergence = 0L),
    convergence_code = 0L, converge = "converged", pdHess = TRUE,
    bound_hit = FALSE, gradient = 1e-8, max_abs_gradient = 1e-8,
    diagnostics = list(numerical_ok = TRUE, natural_boundary = FALSE, issues = character()),
    recipe = list(schema_version = 1L, model = tolower(model),
                  args = list(M = 0.2, sel_L50 = 20, sel_L95 = 30, parameters = NULL, map = NULL,
                              F_structure = "group_year")))
}

test_that("project_model() carries forward a fitted M by age that is the same in every time step (refB-1)", {
  for (model in c("ACL", "ALSCL")) {
    single <- round2w_project(round2w_projection_fit(model, .2))
    # A full matrix by age and time step with equal columns gives the
    # projection of one column and of the single rate.
    for (M in list(matrix(.2, 3, 3), matrix(.2, 3, 1))) {
      p <- round2w_project(round2w_projection_fit(model, M))
      expect_equal(p$summary, single$summary, tolerance = 1e-13, info = model)
      expect_equal(p$assumptions$terminal_M, rep(.2, 3), info = model)
      expect_identical(p$assumptions$natural_mortality, "by age and future period")
    }
    by_age <- matrix(c(.3, .2, .1), 3, 3)
    p <- round2w_project(round2w_projection_fit(model, by_age))
    expect_equal(p$biology$M, matrix(c(.3, .2, .1), 3, 2), ignore_attr = TRUE)
    expect_equal(p$summary, round2w_project(round2w_projection_fit(model, by_age[, 1L, drop = FALSE]))$summary)
    # A rate that differs between time steps is still not carried forward.
    by_age[2L, 3L] <- .25
    expect_error(round2w_project(round2w_projection_fit(model, by_age)),
                 "The fitted natural mortality rate varies over time, and no value is carried forward.",
                 fixed = TRUE)
  }
  # A stored matrix with four age classes, five time steps and equal
  # columns gives its first column to the last fitted and every future
  # time step.
  rates <- ALSCL:::.acl_projection_M(matrix(.2, 4L, 5L), NULL, "ACL", 9L, 4L, 5L, 2L)
  expect_equal(rates$future, matrix(.2, 4L, 2L))
  expect_equal(rates$terminal, rep(.2, 4L))
})

test_that("project_model() names both accepted forms of F (refB-9)", {
  acl <- round2w_projection_fit("ACL")
  text <- paste("F must be one finite nonnegative value per future time step (2) or a finite nonnegative",
                "matrix with 3 rows (one per age class) and 2 columns.")
  expect_error(round2w_project(acl, F = .1), text, fixed = TRUE)
  expect_error(round2w_project(acl, F = c(.1, .2, .3)), text, fixed = TRUE)
  expect_error(round2w_project(acl, F = c(.1, -1)), text, fixed = TRUE)
  expect_error(round2w_project(acl, F = c(.1, NA)), text, fixed = TRUE)
  expect_error(round2w_project(acl, F = matrix(.1, 2, 2)), text, fixed = TRUE)
  expect_error(round2w_project(acl, F = "0.1"), text, fixed = TRUE)
  expect_error(round2w_project(round2w_projection_fit("ALSCL"), F = .1),
               paste("F must be one finite nonnegative value per future time step (2) or a finite nonnegative",
                     "matrix with 2 rows (one per length bin) and 2 columns."), fixed = TRUE)
  expect_error(round2w_project(acl, F = c(.1, .2), recruitment = 50),
               paste("F must be one finite nonnegative value per future time step (1) or a finite nonnegative",
                     "matrix with 3 rows (one per age class) and one column."), fixed = TRUE)
  # The accepted forms are unchanged.
  expect_equal(round2w_project(acl, F = matrix(c(.1, .3), 3, 2, byrow = TRUE))$summary,
               round2w_project(acl)$summary)
})

test_that("project_model() states how many M values were given and how to keep a rate by length (paths-7)", {
  forms <- paste("a single number, one value per future time step (3), or a matrix with 3 rows (one per age",
                 "class) and 3 columns (one per future time step) or one column.")
  rec <- c(50, 60, 70)
  by_length <- round2w_projection_fit("ALSCL", c(.3, .2))
  expect_error(round2w_project(by_length, M = c(.3, .2), F = rep(.1, 3), recruitment = rec),
               paste("M has 2 values. M must be", forms,
                     "To keep the fitted natural mortality rate by length, use M = NULL."), fixed = TRUE)
  kept <- round2w_project(by_length, F = rep(.1, 3), recruitment = rec)
  expect_identical(kept$assumptions$natural_mortality, "by length, as fitted")
  # A fit with M by age or with one rate gets the count and the forms.
  for (M in list(matrix(c(.3, .2, .1), 3, 1), .2)) {
    message <- tryCatch(round2w_project(round2w_projection_fit("ALSCL", M), M = c(.3, .2), F = rep(.1, 3),
                                        recruitment = rec), error = conditionMessage)
    expect_identical(message, paste("M has 2 values. M must be", forms))
  }
  # Values that are not finite and nonnegative keep their messages.
  expect_error(round2w_project(by_length, M = c(.2, NA, .2), F = rep(.1, 3), recruitment = rec),
               "M must be finite and nonnegative: a single number", fixed = TRUE)
  expect_error(round2w_project(round2w_projection_fit("ACL"), M = -.2),
               "M must be finite and nonnegative, with one value or one per future time step.", fixed = TRUE)
  expect_match(round2w_rd("project_model.Rd"),
               paste("NULL uses that rate by length; a different future rate by length cannot be supplied,",
                     "and a number, one value per future time step or a matrix replaces it with a rate by age."),
               fixed = TRUE)
})

test_that("the help of profile_model() gives the natural scale of symmetric correlations and of log_t0 (refB-2)", {
  rd <- round2w_rd("profile_model.Rd")
  expect_match(rd, "parameter is a correlation between -1 and 1 (2 * plogis - 1).", fixed = TRUE)
  expect_match(rd, "the natural value of log_t0 is t0 = t0_lower + exp(log_t0), which must exceed", fixed = TRUE)
  # The transforms that the help describes.
  symmetric <- list(symmetric = TRUE, t0_lower = 0)
  expect_equal(ALSCL:::.acl_parameter_transform("logit_log_R", c(-.2, .6), inverse = TRUE, settings = symmetric),
               stats::qlogis(c(.4, .8)))
  expect_equal(ALSCL:::.acl_parameter_transform("log_t0", .5, inverse = TRUE,
                                                settings = list(symmetric = FALSE, t0_lower = -1)), log(1.5))
})

test_that("the subtitle of plot_retro() fits the recommended size of the figure (refC2-4)", {
  r <- round2w_retro(failed = 2:3)
  one <- plot_retro(r, facet_ncol = 1)
  expect_equal(acl_figure_size(one)[["width"]], 8)
  expect_true(round2w_subtitle_fits(one))
  expect_identical(strsplit(one$labels$subtitle, "\n", fixed = TRUE)[[1L]],
                   c("The figure shows the available estimates; some fits failed the convergence diagnostics",
                     "or have no terminal estimates.", "The fits with terminal years 2016 and 2017 failed the convergence diagnostics."))
  # At 10 inches only the last word of the first sentence is wrapped.
  two <- plot_retro(r)
  expect_equal(acl_figure_size(two)[["width"]], 10)
  expect_true(round2w_subtitle_fits(two))
  expect_identical(strsplit(two$labels$subtitle, "\n", fixed = TRUE)[[1L]],
                   c("The figure shows the available estimates; some fits failed the convergence diagnostics or have no terminal",
                     "estimates.",
                     "The fits with terminal years 2016 and 2017 failed the convergence diagnostics."))
  # A long list of quarters is wrapped between labels, not within them,
  # and the label spaces are plain spaces.
  q <- round2w_retro(2010 + (0:39) / 4, peels = 8L, failed = 1:8)
  for (p in list(plot_retro(q, facet_ncol = 1), plot_retro(q))) {
    expect_true(round2w_subtitle_fits(p))
    expect_false(grepl("[0-9]{4}\n", p$labels$subtitle))
    expect_false(grepl("\u00a0", p$labels$subtitle, fixed = TRUE))
    expect_match(gsub("\n", " ", p$labels$subtitle, fixed = TRUE),
                 "The fits with terminal periods 2017 Q4, 2018 Q1, 2018 Q2, 2018 Q3, 2018 Q4, 2019 Q1, 2019 Q2 and 2019 Q3 failed the convergence diagnostics.",
                 fixed = TRUE)
  }
})

test_that("plot_retro() checks rho_digits and colors (refC2-15)", {
  r <- round2w_retro()
  for (bad in list(2.5, -1, 11, NA, "3", c(2, 3), TRUE)) {
    expect_error(plot_retro(r, rho_digits = bad),
                 "^rho_digits must be one whole number from 0 to 10, for example 3\\.$")
  }
  labels <- function(p) unique(unlist(lapply(ggplot2::ggplot_build(p)$data, function(x) x$label)))
  expect_identical(labels(plot_retro(r, rho_digits = 2)), "Mohn's rho = 0.01")
  expect_identical(labels(plot_retro(r, rho_digits = 0L)), "Mohn's rho = 0")
  expect_identical(labels(plot_retro(r)), "Mohn's rho = 0.0100")
  missing <- tryCatch(plot_retro(r, colors = c("red", NA, "blue", "green")), error = identity)
  expect_identical(conditionMessage(missing), "colors must not contain missing values.")
  expect_null(conditionCall(missing))
  wrong <- tryCatch(plot_retro(r, colors = c("red", "nocolor", "blue", "nope")), error = identity)
  expect_identical(conditionMessage(wrong), "colors must be color names or codes, not \"nocolor\", \"nope\".")
  expect_null(conditionCall(wrong))
  expect_error(plot_retro(r, colors = c("2019" = "black", "2018" = "red", "2017" = "", "2016" = "blue")),
               "colors must be color names or codes, not \"\".", fixed = TRUE)
  # Color names and codes, and palette numbers as in col2rgb(), still work.
  expect_s3_class(plot_retro(r, colors = c("red", "#123456", "transparent", "grey40")), "ggplot")
  expect_s3_class(plot_retro(r, colors = 1:4), "ggplot")
  # retro_model() checks rho_digits before any fit when it draws the plot:
  # the data are not read.
  expect_error(retro_model(nyear = 1, data.CatL = "not a table", plot = TRUE, rho_digits = 2.5),
               "rho_digits must be one whole number from 0 to 10", fixed = TRUE)
  expect_match(round2w_rd("plot_retro.Rd"), "Integer from 0 to 10. Decimal places of Mohn's rho", fixed = TRUE)
})

test_that("the help of retro_model() gives the starting value of a fixed mean_log_R as the code computes it", {
  expect_match(round2w_rd("retro_model.Rd"),
               paste("the log of the mean, over the time steps with a positive total, of the survey index",
                     "summed over length bins, minus the log of the first value of"), fixed = TRUE)
  # A time step without a positive total does not enter the mean.
  f <- fixture_frames()
  f$data.CatL[[3L]] <- 0
  args <- list(data.CatL = f$data.CatL, map = list(mean_log_R = factor(NA)))
  totals <- colSums(as.matrix(f$data.CatL[-1L]))
  expect_equal(ALSCL:::.acl_retro_fixed_scalars(args)$parameters$mean_log_R, log(mean(totals[totals > 0])))
})

test_that("the help of sim_model() says which results record simulation_M (refB-8)", {
  rd <- round2w_rd("sim_model.Rd")
  expect_false(grepl("Each result records the natural mortality rate", rd, fixed = TRUE))
  expect_match(rd, "Each result whose natural mortality rate was resolved, which includes every fit and every failed fit, records it in simulation_M", fixed = TRUE)
  expect_match(rd, "an error record for a replicate file that is missing, cannot be read, or whose tables or survey catchability cannot be built has none.", fixed = TRUE)
  skip_on_cran()
  # The error record of a missing replicate file has no simulation_M.
  folder <- tempfile("round2w")
  dir.create(folder)
  on.exit(unlink(folder, recursive = TRUE), add = TRUE)
  record <- sim_model(iter_range = 7, sim_data_path = folder, output_dir = folder)$result_rep_7
  expect_s3_class(record, "alscl_fit_error")
  expect_match(record$error, "Simulation file sim_rep7 not found", fixed = TRUE)
  expect_null(record$simulation_M)
})

test_that("the row 'Model Type' of compare_models() gives the model of each fit (paths-8)", {
  compare <- function(a, b, ...) {
    out <- NULL
    printed <- utils::capture.output(out <- suppressWarnings(compare_models(a, b, fixture_frames()$data.CatL, ...)))
    list(result = out, printed = printed)
  }
  type_row <- function(x) unlist(x$result$summary[x$result$summary$Metric == "Model Type", -1L], use.names = FALSE)
  labelled <- compare(round2w_fit(10), round2w_fit(20), model1_name = "sdF fixed", model2_name = "sdF estimated")
  expect_identical(names(labelled$result$summary), c("Metric", "sdF fixed", "sdF estimated"))
  expect_identical(type_row(labelled), c("ACL", "ACL"))
  expect_true(any(grepl("^ *Model Type +ACL +ACL *$", labelled$printed)))
  unlabelled <- compare(round2w_fit(10), round2w_fit(20))
  expect_identical(names(unlabelled$result$summary), c("Metric", "ACL (1)", "ACL (2)"))
  expect_identical(type_row(unlabelled), c("ACL", "ACL"))
  # The type is detected from the fit, also without model_type.
  b <- round2w_fit(20, "ALSCL")
  b$model_type <- NULL
  b$report$FL <- matrix(.1, 9, 5)
  expect_identical(type_row(compare(round2w_fit(10), b, model1_name = "first", model2_name = "second")),
                   c("ACL", "ALSCL"))
})

test_that("summarize_simulations() refuses a workflow result given as one fit (round 2, item 8)", {
  fit <- round2w_fit()
  truth <- list(year = 2000:2004, SSB = c(10, 20, 30, 40, 50), Rec = c(2, 4, 6, 8, 10))
  truths <- list(rep_1 = truth, rep_2 = truth)
  retro <- list(results = data.frame(), rho_text = data.frame(),
                errors = data.frame(Peel = integer(), RetrospectiveYear = numeric(), error = character()))
  expect_error(summarize_simulations(list(rep_1 = fit, rep_2 = retro), truths),
               paste0("fits[[\"rep_2\"]] is the result of a retrospective analysis (retro_model(), retro_acl() or ",
                      "retro_alscl()), not one fit, and cannot be used here."), fixed = TRUE)
  profile <- list(parameter = "log_Linf", grid = data.frame(value = 1), reference_objective = 1)
  expect_error(summarize_simulations(list(rep_1 = fit, rep_2 = profile), truths),
               "fits[[\"rep_2\"]] is the result of a likelihood profile (profile_model()), not one fit",
               fixed = TRUE)
  expect_error(summarize_simulations(list(rep_1 = fit, rep_2 = list(a = fit, b = fit)), truths),
               "fits[[\"rep_2\"]] is a list of 2 fits (for example from sim_model(), sim_acl() or sim_alscl())",
               fixed = TRUE)
  # A failure record is still counted as a failed fit.
  failed <- structure(list(converge = "FAILED", error = "Simulation file sim_rep2 not found.", iter = 2),
                      class = "alscl_fit_error")
  s <- summarize_simulations(list(rep_1 = fit, rep_2 = failed), truths)
  expect_identical(s$replicates$failure_reasons, c("", "fit error"))
  expect_identical(s$summary$n_valid_fits, c(1L, 1L))
})

test_that("check_fit() names its argument fit in the messages on unusable input (round 2, item 9)", {
  failed <- structure(list(converge = "FAILED", error = "no data", iter = 2), class = "alscl_fit_error")
  expect_error(check_fit(failed),
               "fit is a failed fit without estimates and cannot be used here. Fit error: no data", fixed = TRUE)
  retro <- list(results = data.frame(), rho_text = data.frame())
  expect_error(check_fit(retro), "fit is the result of a retrospective analysis", fixed = TRUE)
  bare <- round2w_fit()
  bare$observations <- NULL
  expect_error(check_fit(bare), "Observed data are unavailable; retain fit$observations when saving a fit.",
               fixed = TRUE)
  expect_error(check_fit(3), "fit must be an assessment fit.", fixed = TRUE)
  for (x in list(failed, retro, bare, 3)) {
    message <- tryCatch(check_fit(x), error = conditionMessage)
    expect_false(grepl("model_result|object", message))
  }
})

test_that("the help of residuals() states the refits of the residual standard deviation plainly (W1)", {
  rd <- round2w_rd("residuals.alscl_fit.Rd")
  expect_match(rd, "In 48 refits to data simulated from fits of ACL and ALSCL to", fixed = TRUE)
  expect_match(rd, paste("47 passed the convergence diagnostics, and in each of these 47 the standard deviation of the",
                         "standardized conditional residuals was below one (0.94 to 0.98)."), fixed = TRUE)
  expect_false(grepl("in the 47 of 48", rd, fixed = TRUE))
  expect_match(round2w_rd("check_fit.Rd"), "0.94 to 0.98 in the 47 refits described in", fixed = TRUE)
})
