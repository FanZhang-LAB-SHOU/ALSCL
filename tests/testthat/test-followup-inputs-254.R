# Follow-up fixes of version 2.5.4 to inputs, fitting, workflows and their
# help pages: the label of plot_retro() when Mohn's rho is withheld (R2), the
# hindcast fold without observations (R3), the separators of
# read_survey_csv() (R5), the optimizer warnings of nlminb() (R6), the
# message of save_assessment() for results that are not one fit (A3) and the
# help pages (T1, T4 to T7, L4, L5).

# The text of a help page, with the white space of the Rd source collapsed.
followup_rd <- function(name) gsub("\\s+", " ", paste(as.character(test_rd_database()[[name]]), collapse = ""))

# Every warning of an expression, and its value.
followup_warnings <- function(expr) {
  warnings <- character()
  value <- withCallingHandlers(expr, warning = function(w) {
    warnings <<- c(warnings, conditionMessage(w))
    invokeRestart("muffleWarning")
  })
  list(value = value, warnings = warnings)
}

# The small ACL fit of the test fixtures, and its inputs as a flat bundle.
followup_fixture <- local({
  fixture <- NULL
  function() {
    if (is.null(fixture)) fixture <<- fit_fixture("ACL")
    fixture
  }
})
followup_input <- function() {
  f <- followup_fixture()
  c(f$input, list(parameters = f$parameters, map = f$map))
}

# A retrospective analysis of the fixture data: a real result with the
# element `errors`, which `$error` matched before.
followup_retro <- local({
  result <- NULL
  function() {
    if (is.null(result)) result <<- suppressWarnings(retro_model(nyear = 1, data.CatL = followup_input(),
                                                                 model_type = "acl", silent = TRUE))
    result
  }
})

# YTF_example without survey data in its last time step (2019), and a
# hindcast validation with two folds of one time step.
followup_ytf_hindcast <- local({
  result <- NULL
  function() {
    if (is.null(result)) {
      x <- YTF_example
      x$data.CatL[["2019"]] <- NA_real_
      result <<- followup_warnings(hindcast_model(x, model = "acl", horizon = 1, nfolds = 2))
    }
    result
  }
})

# A hand-made retrospective result with four panels, as plot_retro() reads it.
followup_retro_fixture <- function(times = 2000:2004, peels = 3L) {
  Y <- length(times)
  d <- expand.grid(step = seq_len(Y), Peel = 0:peels, Variable = c("B", "Rec", "SSB", "N"),
                   stringsAsFactors = FALSE)
  d <- d[d$step <= Y - d$Peel, ]
  d$Year <- times[d$step]
  terminal <- times[Y - d$Peel]
  d$Value <- 100 + d$step + d$Peel
  d$NumericalOK <- TRUE
  d$RetrospectiveYear <- factor(terminal, levels = rev(times[seq.int(Y - peels, Y)]))
  d$step <- NULL
  diagnostics <- data.frame(Peel = 0:peels, RetrospectiveYear = times[Y - 0:peels],
                            error = "", numerical_ok = TRUE)
  list(results = d, last_points = d[d$Year == terminal, ],
       rho_text = data.frame(Variable = c("B", "Rec", "SSB", "N"), Rho = .01, Year = times[2L],
                             Valid = TRUE, ValidPeels = peels, RequestedPeels = peels),
       model_type = "acl", fit_diagnostics = diagnostics)
}
followup_grob <- function(plot) {
  grDevices::pdf(NULL)
  on.exit(grDevices::dev.off(), add = TRUE)
  ggplot2::ggplotGrob(plot)
}

# R2: plot_retro() -------------------------------------------------------------

test_that("plot_retro() puts a short label in the panel and the peel count in the caption (R2)", {
  r <- followup_retro_fixture()
  complete <- plot_retro(r)
  expect_null(complete$labels$caption)
  expect_true(all(ggplot2::ggplot_build(complete)$data[[3L]]$label == "Mohn's rho = 0.0100"))

  # Every panel withheld, with the same count: one sentence without panel names.
  r$rho_text$Rho <- NA_real_
  r$rho_text$ValidPeels <- 2L
  p <- plot_retro(r)
  expect_true(all(ggplot2::ggplot_build(p)$data[[3L]]$label == "Mohn's rho not available"))
  expect_identical(p$labels$caption,
                   "Mohn's rho is not available (2 of 3 peels valid); see the fit diagnostics.")
  expect_no_warning(followup_grob(p))

  # Some panels withheld: the sentence names them as the panel strips do.
  r <- followup_retro_fixture()
  r$rho_text$Rho[1:2] <- NA_real_
  r$rho_text$ValidPeels[1:2] <- 2L
  p <- plot_retro(r)
  labels <- ggplot2::ggplot_build(p)$data[[3L]]
  expect_setequal(labels$label, c("Mohn's rho = 0.0100", "Mohn's rho not available"))
  # The caption is wrapped at 100 characters.
  unwrapped <- function(plot) gsub("\n", " ", plot$labels$caption, fixed = TRUE)
  expect_identical(unwrapped(p), paste("Mohn's rho is not available for total biomass and recruitment",
                                           "(2 of 3 peels valid); see the fit diagnostics."))
  r$rho_text$ValidPeels[1L] <- 1L
  expect_identical(unwrapped(plot_retro(r)), paste(
    "Mohn's rho is not available for total biomass (1 of 3 peels valid) and recruitment",
    "(2 of 3 peels valid); see the fit diagnostics."))
  r$rho_text$Rho[3L] <- NA_real_
  r$rho_text$ValidPeels[3L] <- 1L
  expect_identical(unwrapped(plot_retro(r)), paste(
    "Mohn's rho is not available for total biomass and spawning stock biomass (SSB)",
    "(1 of 3 peels valid) and recruitment (2 of 3 peels valid); see the fit diagnostics."))

  # A result without the peel counts of 2.5.3 and earlier.
  r <- followup_retro_fixture()
  r$rho_text <- r$rho_text[c("Variable", "Rho", "Year")]
  r$rho_text$Rho <- NA_real_
  p <- plot_retro(r)
  expect_true(all(ggplot2::ggplot_build(p)$data[[3L]]$label == "Mohn's rho not available"))
  expect_identical(p$labels$caption, "Mohn's rho is not available; see the fit diagnostics.")
  expect_match(followup_rd("plot_retro.Rd"), "A panel whose Mohn's rho is withheld reads \"Mohn's rho not available\"",
               fixed = TRUE)
})

# R3: hindcast fold without observations ---------------------------------------

test_that("hindcast_model() warns once about folds that add nothing to the scores (R3)", {
  # Two ACL fits of YTF_example.
  skip_on_cran()
  h <- followup_ytf_hindcast()
  expect_identical(h$warnings, paste0(
    "The fold with forecast origin 2018 adds nothing to the scores, because the time step it holds out ",
    "has no positive survey observation. The fold is kept in diagnostics, and its rows of predictions ",
    "have the status \"missing_observation\" or \"zero_observation\"."))
  out <- h$value
  expect_identical(out$diagnostics$origin, c(2017, 2018))
  # The prediction of the unscored fold succeeded and is kept as it is.
  expect_true(all(out$diagnostics$prediction_ok))
  last <- out$predictions[out$predictions$fold == 2L, ]
  expect_true(all(last$status == "missing_observation"))
  expect_true(all(is.finite(last$predicted_log)))
  expect_false(any(last$included))
  expect_equal(out$scores$n_positive, sum(YTF_example$data.CatL[["2018"]] > 0))

  # Two such folds give one warning; a fold with some positive held-out
  # observation gives none.
  x <- followup_input()
  x$data.CatL[[5L]] <- NA_real_
  x$data.CatL[[6L]] <- 0
  two <- followup_warnings(hindcast_model(x, nfolds = 2))
  expect_identical(two$warnings, paste0(
    "The folds with forecast origins 2002 and 2003 add nothing to the scores, because the time steps ",
    "they hold out have no positive survey observation. The folds are kept in diagnostics, and their ",
    "rows of predictions have the status \"missing_observation\" or \"zero_observation\"."))
  expect_identical(two$value$predictions$status, rep(c("missing_observation", "zero_observation"), each = 9L))
  expect_equal(nrow(two$value$diagnostics), 2L)
  x <- followup_input()
  x$data.CatL[[6L]] <- NA_real_
  expect_identical(followup_warnings(hindcast_model(x, horizon = 2, nfolds = 1))$warnings, character())
  expect_match(followup_rd("hindcast_model.Rd"), paste(
    "A fold whose held-out time steps have no positive survey observation, for example when the last time",
    "step has no survey data, is kept in diagnostics, with prediction_ok as for any other fold, but adds",
    "nothing to the scores"), fixed = TRUE)
})

# R5: separators of read_survey_csv() ------------------------------------------

test_that("read_survey_csv() names the files separated by semicolons or tabs (R5)", {
  tables <- YTF_example[c("data.CatL", "data.wgt", "data.mat")]
  folder <- tempfile(); dir.create(folder)
  on.exit(unlink(folder, recursive = TRUE), add = TRUE)
  path <- function(name) file.path(folder, paste0(name, ".csv"))
  rest <- paste("read_survey_csv() reads comma-separated files.",
                "Save the tables as CSV with commas as separators and points as decimal marks.")
  for (name in names(tables)) utils::write.csv2(tables[[name]], path(name), row.names = FALSE)
  expect_error(read_survey_csv(folder), paste0(
    "data.CatL.csv, data.wgt.csv and data.mat.csv are separated by semicolons; ", rest), fixed = TRUE)
  expect_error(prepare_alscl_data(file = folder, format = "csv"), "are separated by semicolons", fixed = TRUE)
  for (name in names(tables)) utils::write.table(tables[[name]], path(name), sep = "\t", row.names = FALSE)
  expect_error(read_survey_csv(folder), paste0(
    "data.CatL.csv, data.wgt.csv and data.mat.csv are separated by tabs; ", rest), fixed = TRUE)
  utils::write.csv(tables$data.wgt, path("data.wgt"), row.names = FALSE)
  utils::write.csv2(tables$data.mat, path("data.mat"), row.names = FALSE)
  expect_error(read_survey_csv(folder), paste0(
    "data.mat.csv is separated by semicolons and data.CatL.csv is separated by tabs; ", rest), fixed = TRUE)
  # Comma-separated files are read as before.
  for (name in names(tables)) utils::write.csv(tables[[name]], path(name), row.names = FALSE)
  back <- read_survey_csv(folder)
  expect_identical(names(back$data.CatL), names(tables$data.CatL))
  expect_equal(unname(as.matrix(back$data.CatL[-1L])), unname(as.matrix(tables$data.CatL[-1L])))
  expect_match(followup_rd("read_survey_csv.Rd"), "a file separated by semicolons or tabs", fixed = TRUE)
})

# R6: optimizer warnings -------------------------------------------------------

test_that("nlminb() warnings of an NA or NaN objective are counted, not shown (R6)", {
  # The objective is NaN beyond 1, where nlminb() steps first.
  nan_values <- 0L
  obj <- list(fn = function(p) if (p[1L] > 1) {nan_values <<- nan_values + 1L; NaN} else (p[1L] - 3)^2,
              gr = function(p) 2 * (p[1L] - 3))
  result <- expect_no_warning(ALSCL:::.acl_optimize(obj, c(a = 0), -10, 10, 2L, list()))
  expect_gt(nan_values, 0L)
  expect_identical(result$nan_evaluations, nan_values)
  # The records of the two passes stay as nlminb() returned them.
  expect_identical(names(result$optimizer_history[[1L]]),
                   names(stats::nlminb(0, function(p) p^2, function(p) 2 * p)))
  # Other warnings pass unchanged.
  warned <- FALSE
  other <- list(fn = function(p) {
    if (!warned) {warned <<- TRUE; warning("another warning of the objective")}
    sum((p - 3)^2)
  }, gr = function(p) 2 * (p - 3))
  expect_warning(result <- ALSCL:::.acl_optimize(other, c(a = 0), -10, 10, 1L, list()),
                 "another warning of the objective", fixed = TRUE)
  expect_identical(result$nan_evaluations, 0L)
  expect_null(ALSCL:::.acl_nan_note(0L))
  expect_identical(ALSCL:::.acl_nan_note(12L), paste(
    "The objective function was NA or NaN at 12 points tried by nlminb(); its warnings",
    "\"NA/NaN function evaluation\" are not shown, and the fit stores the number in nan_evaluations."))
  expect_identical(ALSCL:::.acl_nan_note(1L), paste(
    "The objective function was NA or NaN at 1 point tried by nlminb(); its warning",
    "\"NA/NaN function evaluation\" is not shown, and the fit stores the number in nan_evaluations."))
  # An objective that is NaN at every point gives no finite start; the error
  # of a fit whose starts all fail gives the number of these warnings.
  always <- list(fn = function(p) NaN, gr = function(p) 2 * p)
  failed <- expect_no_warning(ALSCL:::.acl_optimize(always, c(a = 1), -10, 10, 2L, list()))
  expect_false(is.finite(failed$objective))
  expect_gte(failed$nan_evaluations, 1L)
  starts <- list(list(message = "false convergence (8)", nan_evaluations = 3L),
                 list(message = "false convergence (8)", nan_evaluations = 2L))
  expect_identical(ALSCL:::.acl_starts_failed_message(starts, abi = NULL), paste(
    "The optimization failed from every set of starting values: false convergence (8); false convergence (8). The objective function",
    "was NA or NaN at 5 points tried by nlminb(); its warnings \"NA/NaN function evaluation\" are not shown."))
  expect_identical(ALSCL:::.acl_starts_failed_message(starts[1L], abi = NULL), paste(
    "The optimization failed from every set of starting values: false convergence (8). The objective function was NA or NaN at",
    "3 points tried by nlminb(); its warnings \"NA/NaN function evaluation\" are not shown."))
  expect_identical(ALSCL:::.acl_starts_failed_message(list(list(message = "false convergence (8)")), abi = NULL),
                   "The optimization failed from every set of starting values: false convergence (8)")
})

test_that("a failed fit reports the muffled warnings once, a passing fit not at all (R6)", {
  # The five-bin data of the review, whose fit with the symmetric correlation
  # range fails the numerical checks after NaN evaluations of the objective.
  q <- suppressMessages(simulate_example_data(years = 2000:2011, bin_breaks = c(0, 25, 32, 39, 46, 60), seed = 3))
  x <- prepare_alscl_data(q[c("data.CatL", "data.wgt", "data.mat")],
    fit_args = list(rec.age = 1, nage = 7, M = 0.8, sel_L50 = 28, sel_L95 = 36, growth_step = 1))
  quiet <- followup_warnings(run_alscl(x, structure = list(correlation_range = "symmetric"), silent = TRUE))
  expect_false(any(grepl("NA/NaN function evaluation", quiet$warnings, fixed = TRUE)))
  fit <- quiet$value
  expect_gt(fit$nan_evaluations, 0L)
  expect_identical(fit$nan_evaluations, sum(vapply(fit$starts, `[[`, integer(1), "nan_evaluations")))
  expect_false(fit$diagnostics$numerical_ok)
  messages <- character()
  loud <- followup_warnings(withCallingHandlers(run_alscl(x, structure = list(correlation_range = "symmetric")),
    message = function(m) {messages <<- c(messages, conditionMessage(m)); invokeRestart("muffleMessage")}))
  expect_false(any(grepl("NA/NaN function evaluation", loud$warnings, fixed = TRUE)))
  note <- grep("NA or NaN", messages, fixed = TRUE, value = TRUE)
  expect_length(note, 1L)
  expect_match(note, paste0("^Fit diagnostics: .*", "The objective function was NA or NaN at ",
                            loud$value$nan_evaluations, " points tried by nlminb\\(\\)"))
  # A fit that passes its checks gives no such message.
  messages <- character()
  passing <- withCallingHandlers(do.call(run_acl, c(followup_fixture()$input,
      list(parameters = followup_fixture()$parameters, map = followup_fixture()$map))),
    message = function(m) {messages <<- c(messages, conditionMessage(m)); invokeRestart("muffleMessage")})
  expect_true(passing$diagnostics$numerical_ok)
  expect_false(any(grepl("NA or NaN", messages, fixed = TRUE)))
  expect_true(is.integer(passing$nan_evaluations) && length(passing$nan_evaluations) == 1L)
  expect_match(followup_rd("run_acl.Rd"), "nan_evaluations is the number of points, over all runs", fixed = TRUE)
})

# A3: results that are not one fit ---------------------------------------------

test_that("save_assessment() names a result that is not one fit (A3)", {
  rb <- followup_retro()
  # The element that `$error` matched before 2.5.4 gave "a failed fit".
  expect_true("errors" %in% names(rb))
  path <- tempfile(fileext = ".rds")
  rest <- paste("not one fit. save_assessment() saves one fit with its refit recipe;",
                "save this result with saveRDS() and read it with readRDS().")
  expect_error(save_assessment(rb, path), paste(
    "fit is the result of a retrospective analysis (retro_model(), retro_acl() or retro_alscl()),", rest),
    fixed = TRUE)
  expect_false(file.exists(path))
  fit <- followup_fixture()$result
  results <- list(
    "the result of a hindcast cross-validation (hindcast_model())" =
      list(predictions = data.frame(), scores = data.frame(), recipes = list(fit$recipe)),
    "the result of a model comparison (compare_models())" =
      list(summary = data.frame(), comparison = list(), model1_name = "ACL", model2_name = "ALSCL"),
    "the result of fit_scenarios()" = list(fits = list(fit), status = data.frame(), estimates = data.frame()),
    "the result of a likelihood profile (profile_model())" = list(grid = data.frame(), reference_objective = 1),
    "a set of simulated data (simulate_fit())" = list(simulations = list(), metadata = list()),
    "a summary of simulation results (summarize_simulations())" =
      list(replicates = data.frame(), summary_converged = data.frame()),
    "a projection (project_model())" = list(trajectories = data.frame(), fishing_mortality = data.frame()),
    "the result of a self-test (self_test())" = structure(list(fits = list()), class = c("alscl_self_test", "list")),
    "a list of 2 fits (for example from sim_model(), sim_acl() or sim_alscl())" =
      list(result_rep_1 = fit, result_rep_2 = ALSCL:::.acl_fit_error("no data", iter = 2)))
  for (what in names(results))
    expect_error(save_assessment(results[[what]], path), paste0("fit is ", what, ", ", rest), fixed = TRUE)
  expect_match(followup_rd("save_assessment.Rd"), "save them with \\code{saveRDS()}", fixed = TRUE)

  # A failure record and a fit are treated as before.
  expect_error(save_assessment(ALSCL:::.acl_fit_error("no data"), path),
               "fit is a failed fit without estimates and cannot be used here. Fit error: no data", fixed = TRUE)
  expect_identical(save_assessment(fit, path), normalizePath(path, winslash = "/"))
  unlink(path)
})

test_that("functions that take one fit match names exactly and name other results (A3)", {
  rb <- followup_retro()
  retro <- "the result of a retrospective analysis (retro_model(), retro_acl() or retro_alscl()), not one fit"
  expect_error(extract_parameters(rb), paste0("fit is ", retro, ", and cannot be used here."), fixed = TRUE)
  expect_error(refit_model(rb), paste0("fit is ", retro, ", and cannot be used here."), fixed = TRUE)
  expect_error(plot_SSB(rb), paste0("model_result is ", retro), fixed = TRUE)
  expect_error(diagnose_model(followup_input()$data.CatL, rb), paste0("model_result is ", retro), fixed = TRUE)
  # Partial names are not taken for error, converge or report.
  expect_silent(ALSCL:::.acl_stop_if_failed(list(errors = data.frame(), converged = "FAILED", reports = list())))
  expect_null(ALSCL:::.acl_result_kind(followup_fixture()$result))
  expect_null(ALSCL:::.acl_result_kind(ALSCL:::.acl_fit_error("no data")))
  expect_error(ALSCL:::.acl_stop_if_failed(list(converge = "FAILED", error = "no data"), "model_result"),
               "model_result is a failed fit without estimates and cannot be used here. Fit error: no data",
               fixed = TRUE)
})

# T1: starts taken from the data ------------------------------------------------

test_that("the help describes the starting values taken from the data and how to change one (T1)", {
  x <- YTF_example
  starts <- inspect_parameters(x, "acl")
  start <- function(table, name) table$start[table$parameter == name]
  upper <- function(table, name) table$upper[table$parameter == name]
  totals <- colSums(as.matrix(x$data.CatL[-1L]), na.rm = TRUE)
  expect_equal(start(starts, "mean_log_R"), log(mean(totals[totals > 0])))
  expect_equal(start(starts, "log_init_Z"), log(x$fit_args$M + 0.3))
  x$fit_args$M <- 0.8
  large_M <- inspect_parameters(x, "acl")
  expect_equal(start(large_M, "log_init_Z"), log(1.1))
  expect_equal(upper(large_M, "log_init_Z"), log(2 * 1.1))
  # One entry changes one start; complete lists replace the starts from the data.
  x <- YTF_example
  x$fit_config$acl$parameters$log_Linf <- log(65)
  one <- inspect_parameters(x, "acl")
  expect_equal(start(one, "log_Linf"), log(65))
  expect_equal(start(one, "mean_log_R"), start(starts, "mean_log_R"))
  expect_equal(start(one, "log_vbk"), start(starts, "log_vbk"))
  x$fit_config$acl$parameters <- create_parameters("acl")$parameters
  complete <- inspect_parameters(x, "acl")
  expect_equal(start(complete, "mean_log_R"), create_parameters("acl")$parameters$mean_log_R)
  expect_equal(start(complete, "log_init_Z"), create_parameters("acl")$parameters$log_init_Z)

  acl <- followup_rd("run_acl.Rd")
  expect_match(acl, "The starting value of log_init_Z is \\code{log(M + 0.3)}", fixed = TRUE)
  expect_match(acl, "that bound is raised to \\code{log(2 * (M + 0.3))}", fixed = TRUE)
  expect_match(acl, "The starting value of mean_log_R is the log of the mean, over the time steps with a positive total",
               fixed = TRUE)
  expect_match(followup_rd("run_alscl.Rd"), "The default starting values of mean_log_R and log_init_Z", fixed = TRUE)
  cp <- followup_rd("create_parameters.Rd")
  expect_match(cp, "\\subsection{Passing values to a fit}", fixed = TRUE)
  expect_match(cp, "\\code{x$fit_config$acl$parameters$log_Linf <- log(65)}", fixed = TRUE)
  expect_match(cp, "replaces all of these: the values taken from the data and the starting values stored in the input list",
               fixed = TRUE)
})

# T4 to T7, L4, L5: help and messages -------------------------------------------

test_that("the help of YTF agrees with the data (T4)", {
  expect_identical(YTF$nyear, 20)
  expect_identical(c(YTF$nlen, length(YTF$len_mid), length(YTF$len_lower), length(YTF$len_upper)), rep(23L, 4L))
  expect_length(YTF$len_border, 24L)
  expect_identical(YTF$len_border[c(1L, 24L)], c(-Inf, Inf))
  expect_identical(YTF$len_lower[1L], -Inf)
  expect_identical(YTF$len_upper[23L], Inf)
  expect_equal(YTF$len_border[-c(1L, 24L)], YTF_example$fit_args$len_border)
  rd <- followup_rd("YTF.Rd")
  expect_match(rd, "\\item{nyear}{Number of annual time steps with survey data (20).}", fixed = TRUE)
  expect_match(rd, "all 24 borders of the length bins (cm), the first and last being -Inf and Inf", fixed = TRUE)
  expect_match(rd, "take the 22 interior borders.}", fixed = TRUE)
  expect_match(rd, "\\item{rec.age}{age at recruitment (years).}", fixed = TRUE)
  expect_false(grepl("at the beginning year", rd, fixed = TRUE))
})

test_that("the preset message matches the help of create_parameters() (T5)", {
  expect_message(create_parameters("acl", species = "?"), paste(
    "Use species = NULL for the defaults without a preset; for ACL, bounds = \"wide\" gives the wider",
    "bounds of ALSCL for five parameters."), fixed = TRUE)
  default <- create_parameters("acl")
  wide <- create_parameters("acl", bounds = "wide")
  changed <- function(side) names(default[[side]])[!mapply(identical, default[[side]], wide[[side]][names(default[[side]])])]
  expect_length(union(changed("parameters.L"), changed("parameters.U")), 5L)
})

test_that("control, silent and the returned values are documented (T6, T7, L4, L5)", {
  for (page in c("run_acl.Rd", "sim_model.Rd")) {
    rd <- followup_rd(page)
    expect_match(rd, "\\code{iter.max = 2000} and \\code{eval.max = 10000}", fixed = TRUE)
    expect_match(rd, "a NULL entry", fixed = TRUE)
  }
  expect_identical(ALSCL:::.acl_fit_control(list()), list(iter.max = 2000L, eval.max = 10000L))
  expect_match(followup_rd("run_acl.Rd"), "It does not suppress the output of the C++ compiler", fixed = TRUE)
  for (page in c("retro_model.Rd", "hindcast_model.Rd"))
    expect_match(followup_rd(page), "the output of the C++ compiler is not suppressed", fixed = TRUE)
  value <- followup_rd("hindcast_model.Rd")
  expect_match(value, "model (\\code{\"acl\"} or \\code{\"alscl\"}), horizon, time_step (years per time step), workers (the number of workers used), elapsed (the elapsed seconds of the fits and predictions)",
               fixed = TRUE)
  simulated <- withVisible(suppressMessages(simulate_example_data(years = 2000:2003, seed = 1)))
  expect_false(simulated$visible)
  expect_match(followup_rd("simulate_example_data.Rd"), "A list, returned invisibly, with components", fixed = TRUE)
  expect_identical(followup_fixture()$result$t0_lower, 0)
  expect_match(followup_rd("run_alscl.Rd"), "hold it too, with the value 0.", fixed = TRUE)
})

test_that("hindcast_model() returns the model, horizon, time step, workers and elapsed time (L4)", {
  # The hindcast of the R3 test: two ACL fits of YTF_example.
  skip_on_cran()
  out <- followup_ytf_hindcast()$value
  expect_identical(out$model, "acl")
  expect_identical(out$horizon, 1L)
  expect_identical(out$time_step, 1)
  expect_identical(out$workers, 1L)
  expect_true(is.numeric(out$elapsed) && out$elapsed > 0)
})

# Second round, self_test() and profile_model() given a result that is not
# one fit (A3) and the names of future time steps in project_model() -----------

test_that("self_test() and profile_model() name a result that is not one fit (A3)", {
  rb <- followup_retro()
  retro <- paste("fit is the result of a retrospective analysis (retro_model(), retro_acl() or retro_alscl()),",
                 "not one fit, and cannot be used here.")
  # `fit$error` found the element `errors` here, and self_test() called the
  # result "a failed fit"; profile_model() asked for a fitting recipe.
  expect_true("errors" %in% names(rb))
  expect_error(self_test(rb, nsim = 1), retro, fixed = TRUE)
  expect_error(profile_model(rb, "log_Linf", 60), retro, fixed = TRUE)
  fit <- followup_fixture()$result
  # `fit$recipe` finds the element `recipes` of a hindcast result.
  hindcast <- list(predictions = data.frame(), scores = data.frame(), recipes = list(fit$recipe))
  hc <- "fit is the result of a hindcast cross-validation (hindcast_model()), not one fit, and cannot be used here."
  expect_error(self_test(hindcast, nsim = 1), hc, fixed = TRUE)
  expect_error(profile_model(hindcast, "log_Linf", 60), hc, fixed = TRUE)
  # A failure record keeps the message of self_test(), and profile_model()
  # gives its recorded error.
  expect_error(self_test(ALSCL:::.acl_fit_error("optimizer stopped"), nsim = 1),
               "fit is a failed fit (optimizer stopped); a self-test needs a fitted model.", fixed = TRUE)
  expect_error(profile_model(ALSCL:::.acl_fit_error("no data"), "log_Linf", 60),
               "fit is a failed fit without estimates and cannot be used here. Fit error: no data", fixed = TRUE)
  # A fit without a recipe is refused as before.
  old <- fit
  old$recipe <- NULL
  expect_error(self_test(old, nsim = 1), "but fit has no recipe.", fixed = TRUE)
  expect_error(profile_model(old, "log_Linf", 60),
               "fit must retain a supported fitting recipe; refit with the current package.", fixed = TRUE)
  expect_match(followup_rd("self_test.Rd"), "the output of the C++ compiler is not suppressed", fixed = TRUE)
})

# A fit as project_model() reads it, with three age classes of `step` years
# and its last time step at `last` (after science_projection_fixture() of
# test-scientific-workflows.R).
followup_projection_fit <- function(step, last) {
  A <- 3L
  report <- list(pla = matrix(rep(c(0.25, 0.75), A), 2, A), F = matrix(seq_len(A) / 10, A, 1))
  report[["NA"]] <- matrix(seq_len(A) * 10, A, 1)
  structure(list(report = report, model_type = "ACL", len_mid = c(10, 20), len_label = c("5-15", "15-25"),
                 age = seq_len(A) * step, year = last, growth_step = step,
                 recipe = list(args = list(M = 0.2))),
            class = c("alscl_fit", "list"))
}

test_that("project_model() matches future time names within a hundredth of a time step", {
  # A projection of two time steps; `names` are the column names of the
  # matrices named in `which`.
  project <- function(fit, names = NULL, which = c("weight", "maturity", "F")) {
    inputs <- list(weight = matrix(2, 2, 2), maturity = matrix(0.5, 2, 2), F = matrix(0.1, 3, 2))
    for (k in which) colnames(inputs[[k]]) <- names
    project_model(fit, F = inputs$F, recruitment = c(5, 7), weight = inputs$weight, maturity = inputs$maturity)
  }
  # The monthly future times 2001 and 2001 + 1/12, written with six and with
  # three decimals, as a spreadsheet or a person writes them.
  monthly <- followup_projection_fit(1 / 12, as.numeric(as.character(2000 + 11 / 12)))
  future <- 2001 + (0:1) / 12
  plain <- project(monthly)
  expect_equal(plain$year, future)
  for (format in c("%.6f", "%.3f"))
    expect_identical(project(monthly, sprintf(format, future))$summary, plain$summary)
  # Written with two decimals, 2001 + 1/12 reads 2001.08, 4 percent of a time
  # step away, and is refused. The message names the column and gives the
  # future time with 15 significant digits, a name that matches.
  refused <- function(name, column, supplied, time) paste0(
    name, " column names must match future times: column ", column, " is named ", supplied,
    " and the future time is ", time, ". Name each column by its future time, to within one hundredth of a",
    " time step, or remove the column names.")
  shown <- format(plain$year[2L], digits = 15)
  for (k in c("weight", "maturity", "F")) {
    expect_error(project(monthly, sprintf("%.2f", future), k), refused(k, 2, "2001.08", shown), fixed = TRUE)
    expect_identical(project(monthly, c("2001.00", shown), k)$summary, plain$summary)
  }
  # Annual and quarterly names equal the future times, and a name one time
  # step later is refused, as before.
  for (fit in list(followup_projection_fit(1, 2020), followup_projection_fit(0.25, 2020.75))) {
    times <- fit$year + (1:3) * fit$growth_step
    expect_identical(project(fit, as.character(times[1:2]))$summary, project(fit)$summary)
    expect_error(project(fit, as.character(times[2:3])), refused("weight", 1, times[2L], times[1L]), fixed = TRUE)
  }
  expect_match(followup_rd("project_model.Rd"),
               "A column name matches a future time when it lies within one hundredth of a time step of it",
               fixed = TRUE)
})
