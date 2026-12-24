# Round 5 of the review of version 2.5.4, fitting, data and workflow code:
# column names of M and survey_q compared with the grid of time steps, also
# for the future M of project_model() (codeF-1), source fits without stored
# diagnostics in project_model() and simulate_fit() (codeF-2), the rule of
# the time grid in the help of growth_step and in its message (codeF-3), time
# labels in fit_scenarios() (codeF-4), the message of nlminb() in
# compare_models() (codeF-5), one form of the maximum absolute gradient in
# printed text (codeF-6), the help of diagnose_model() on the optimizer code
# (helpref-1), numbers at length and age in help and messages (helpref-2)
# and the help of create_parameters() on the other starts (helpref-3).

# The text of a help page, with the white space of the Rd source collapsed.
r5f_rd <- function(name) gsub("\\s+", " ", paste(as.character(test_rd_database()[[name]]), collapse = ""))

# Printed lines joined into one text, with the white space collapsed.
r5f_text <- function(lines) gsub("\\s+", " ", paste(lines, collapse = " "))

# The five-year fixture with monthly time labels written with three
# decimals (2000.000, 2000.083, ...), as a spreadsheet writes decimal years.
r5f_monthly <- function() {
  x <- fixture_frames()
  for (name in c("data.CatL", "data.wgt", "data.mat"))
    names(x[[name]])[-1L] <- sprintf("%.3f", 2000 + (0:4) / 12)
  x$growth_step <- 1 / 12
  x$M <- 0.2 / 12
  x
}

# Two fits of the five-year fixture, with the survey table they were fitted
# to: `code0`, which nlminb() finishes with code 0, and `code1`, which
# nlminb() stops at its iteration limit (code 1) when mean_log_R starts at
# log(50), half the median recruitment that generated the survey index; the
# refinement then reaches its gradient tolerance, so that the fit passes the
# numerical checks.
r5f_fits <- local({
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

# codeF-1: column names of M and survey_q ------------------------------------

test_that("column names of M and survey_q may be the time labels or the time steps of the fit (codeF-1)", {
  x <- r5f_monthly()
  check <- check_alscl_data(x, "acl")
  expect_true(check$valid)
  labels <- sprintf("%.3f", 2000 + (0:4) / 12)
  steps <- as.character(check$time)
  expect_identical(steps[2L], "2000.08333333333")
  inputs <- function(M = NULL, q = NULL) {
    y <- x
    if (!is.null(M)) y$M <- M
    if (!is.null(q)) {
      y$survey_q <- q
      y$sel_L50 <- NULL
      y$sel_L95 <- NULL
    }
    y
  }
  M <- matrix(0.2 / 12, 4, 5)
  q <- matrix(0.5, 9, 5)
  # Every parameter other than mean_log_R is fixed, so that each fit is fast.
  parameters <- create_parameters(model_type = "acl")$parameters
  map <- lapply(parameters, function(value) factor(NA))
  map$mean_log_R <- NULL
  fit <- function(y) do.call(run_acl, c(y, list(parameters = parameters, map = map, silent = TRUE)))
  for (names in list(labels, steps)) {
    colnames(M) <- colnames(q) <- names
    expect_true(check_alscl_data(inputs(M = M), "acl")$valid)
    expect_true(check_alscl_data(inputs(q = q), "acl")$valid)
    by_M <- fit(inputs(M = M))
    expect_s3_class(by_M, "alscl_fit")
    expect_equal(by_M$year, check$time)
    expect_s3_class(fit(inputs(q = q)), "alscl_fit")
  }
  # Names shifted by one time step stop; the message names the time step,
  # a name that matches.
  colnames(M) <- colnames(q) <- sprintf("%.3f", 2000 + (1:5) / 12)
  message <- function(name) paste0(
    "The column names of ", name, " do not match the time steps of data.CatL: column 1 is named 2000.083 ",
    "and the time step is 2000. Order the columns of ", name, " as the time columns of data.CatL and name ",
    "each column by its time step, to within one hundredth of a time step, or remove its column names.")
  expect_identical(check_alscl_data(inputs(M = M), "acl")$errors, message("M"))
  expect_identical(check_alscl_data(inputs(q = q), "acl")$errors, message("survey_q"))
  expect_error(fit(inputs(M = M)), message("M"), fixed = TRUE)
  expect_error(fit(inputs(q = q)), message("survey_q"), fixed = TRUE)
  # Names with two decimals lie more than one hundredth of a monthly time
  # step from it; the message gives the time step with its 15 significant
  # digits, which is the name that `steps` gives and that passes above.
  colnames(M) <- sprintf("%.2f", 2000 + (0:4) / 12)
  expect_match(check_alscl_data(inputs(M = M), "acl")$errors,
               paste0("column 2 is named 2000.08 and the time step is ", steps[2L], ". "), fixed = TRUE)
  # Names that are not numbers carry no time and are not checked.
  colnames(M) <- paste0("month", 1:5)
  expect_true(check_alscl_data(inputs(M = M), "acl")$valid)
})

test_that("the help of M and survey_q states how their columns can be named (codeF-1)", {
  rule <- paste("may have numeric column names; each must equal the time step of its column to within one",
                "hundredth of a time step")
  both <- paste("so names written as the time labels of \\code{data.CatL} (for example 2000.083) and as the",
                "time steps that the fit stores in \\code{year} (2000.08333333333) are both accepted.")
  for (page in c("run_acl.Rd", "run_alscl.Rd")) {
    rd <- r5f_rd(page)
    expect_match(rd, paste("A matrix with one column per time step", rule), fixed = TRUE, info = page)
    expect_match(rd, both, fixed = TRUE, info = page)
    expect_match(rd, paste0("A matrix by time step ", rule, ", as for \\code{M}."), fixed = TRUE, info = page)
  }
  expect_match(r5f_rd("prepare_alscl_data.Rd"),
               "for these forms and for the column names of the matrices by time step.", fixed = TRUE)
  expect_match(r5f_rd("project_model.Rd"),
               "The column names of a matrix F, and of a matrix M with one column per future time step, are checked",
               fixed = TRUE)
})

test_that("project_model() checks the column names of a future M matrix as those of F (codeF-1)", {
  fits <- r5f_fits()
  fit <- fits$code0
  L <- length(fit$len_mid)
  A <- length(fit$age)
  future <- tail(fit$year, 1L) + 1:2
  project <- function(M) project_model(fit, F = c(.1, .1), recruitment = c(100, 100),
    weight = matrix(1, L, 2), maturity = matrix(.5, L, 2), M = M)
  M <- matrix(.2, A, 2, dimnames = list(NULL, future))
  expect_equal(project(M)$summary, project(unname(M))$summary)
  # The message names the first column that does not match and its future
  # time.
  refused <- function(column, supplied, time) paste0(
    "M column names must match future times: column ", column, " is named ", supplied, " and the future time is ",
    time, ". Name each column by its future time, to within one hundredth of a time step, or remove the column",
    " names.")
  colnames(M) <- future + 1
  expect_error(project(M), refused(1, future[2L], future[1L]), fixed = TRUE)
  colnames(M) <- c("first", "second")
  expect_error(project(M), refused(1, "first", future[1L]), fixed = TRUE)
  colnames(M) <- c(future[1L], future[1L])
  expect_error(project(M), refused(2, future[1L], future[2L]), fixed = TRUE)
  # The last columns of an M by age and time step, carried forward from the
  # fit, keep the fitted times as names and stop; without the names they
  # are used.
  Y <- length(fit$year)
  carried <- matrix(.2, A, Y, dimnames = list(NULL, fit$year))[, Y - 1:0]
  expect_identical(colnames(carried), as.character(fit$year[Y - 1:0]))
  expect_error(project(carried), refused(1, fit$year[Y - 1L], future[1L]), fixed = TRUE)
  expect_equal(project(unname(carried))$summary, project(unname(M))$summary)
  # One column that is used for every future time step stands for no time,
  # also in a projection of one time step.
  expect_no_error(project(matrix(.2, A, 1, dimnames = list(NULL, "all"))))
  expect_no_error(project_model(fit, F = .1, recruitment = 100, weight = matrix(1, L, 1),
    maturity = matrix(.5, L, 1), M = matrix(.2, A, 1, dimnames = list(NULL, "all"))))
})

# codeF-2: source fits without stored diagnostics ---------------------------

test_that("the source screen of a fit without stored diagnostics does not use the optimizer code (codeF-2)", {
  fits <- r5f_fits()
  old <- fits$code1
  expect_identical(old$convergence_code, 1L)
  expect_true(old$diagnostics$numerical_ok)
  old$diagnostics <- NULL
  expect_true(summary(old)$diagnostics$numerical_ok)
  expect_true(is.na(ALSCL:::.acl_source_screen(old)))
  L <- length(old$len_mid)
  project <- function(fit, ...) project_model(fit, F = c(.1, .1), recruitment = c(100, 100),
    weight = matrix(1, L, 2), maturity = matrix(.5, L, 2), ...)
  expect_no_warning(projection <- project(old))
  expect_identical(projection$assumptions$source_fit_status, "unknown")
  expect_false(projection$assumptions$failed_fit_override)
  expect_no_warning(simulated <- simulate_fit(old, nsim = 1, seed = 1))
  expect_identical(simulated$metadata$source_fit_status, "unknown")
  # A failure that the stored fields show still stops both functions, with
  # a message that is true for a fit without diagnostics.
  old$pdHess <- FALSE
  expect_false(ALSCL:::.acl_source_screen(old))
  stop_message <- paste("The original fit failed the convergence diagnostics. Review summary(fit); set",
                        "allow_failed_fit = TRUE only for an exploratory projection.")
  expect_error(project(old), stop_message, fixed = TRUE)
  expect_error(simulate_fit(old, nsim = 1, seed = 1), "The original fit failed the convergence diagnostics.", fixed = TRUE)
  expect_warning(override <- project(old, allow_failed_fit = TRUE), "failed the convergence diagnostics", fixed = TRUE)
  expect_identical(override$assumptions$source_fit_status, "failed")
  # A fit whose stored verdict is FALSE gets the same message.
  failed <- fits$code0
  failed$diagnostics$numerical_ok <- FALSE
  expect_error(project(failed), stop_message, fixed = TRUE)
})

test_that("the help of allow_failed_fit names the failures that stop project_model() (codeF-2)", {
  rd <- r5f_rd("project_model.Rd")
  expect_match(rd, paste("A fit that failed the convergence diagnostics is rejected unless this is TRUE: a fit with",
                         "\\code{diagnostics$numerical_ok = FALSE} or, for a fit without stored diagnostics, a",
                         "maximum absolute gradient of 0.001 or more, a stored gradient with an infinite value or NaN,",
                         "a Hessian that is not positive definite or",
                         "a parameter at an optimizer bound or at a natural-scale boundary."), fixed = TRUE)
  expect_match(rd, paste("is accepted with the status \"unknown\" unless its gradient, Hessian or bound status",
                         "shows a failure"), fixed = TRUE)
  expect_match(r5f_rd("simulate_fit.Rd"),
               "unknown, unless its gradient, Hessian or bound status shows a failure", fixed = TRUE)
})

# codeF-3: the rule of the time grid ------------------------------------------

test_that("the message of growth_step states the rule of the time grid with a readable step (codeF-3)", {
  # The advice on monthly labels is given only for a monthly time step.
  rest <- paste(") to within one hundredth of a time step. Include every model time step; use NA survey",
                "observations for missing time steps, and provide weights and maturity for the complete time grid.")
  monthly <- paste(") to within one hundredth of a time step; write monthly labels with three or more decimals,",
                   "for example 2000.083. Include every model time step; use NA survey observations for missing",
                   "time steps, and provide weights and maturity for the complete time grid.")
  relabel <- function(step, shift) {
    x <- fixture_frames()
    labels <- 2000 + (0:4) * step
    labels[3L] <- labels[3L] + shift * step
    for (name in c("data.CatL", "data.wgt", "data.mat")) names(x[[name]])[-1L] <- as.character(labels)
    x$growth_step <- step
    x
  }
  for (case in list(list(1, "1 year", rest), list(0.5, "0.5 years", rest), list(0.25, "0.25 years", rest),
                    list(1 / 12, "0.08333 years", monthly))) {
    step <- case[[1L]]
    # A label more than one hundredth of a time step from the grid stops.
    expect_identical(check_alscl_data(relabel(step, 0.02), "acl")$errors,
                     paste0("Time column spacing must equal growth_step (", case[[2L]], case[[3L]]),
                     info = case[[2L]])
    # A label within one hundredth of a time step is read as the grid value.
    check <- check_alscl_data(relabel(step, 0.009), "acl")
    expect_true(check$valid, info = case[[2L]])
    expect_equal(check$time, 2000 + (0:4) * step, tolerance = 1e-12, info = case[[2L]])
  }
})

test_that("the help of growth_step states the rule of the time grid (codeF-3)", {
  rule <- paste("The time-column labels must lie on the regular grid that starts at the first label and has",
                "this spacing. A label within one hundredth of a time step of the grid is accepted and read as",
                "the grid value, so monthly labels (growth_step = 1/12) need three or more decimals, for",
                "example 2000.083; the fit stores the grid values in \\code{year}.")
  for (page in c("run_acl.Rd", "run_alscl.Rd")) {
    rd <- r5f_rd(page)
    expect_match(rd, rule, fixed = TRUE, info = page)
    expect_false(grepl("Numeric time-column labels must have this spacing", rd, fixed = TRUE), info = page)
  }
})

# codeF-4: time labels in fit_scenarios() ---------------------------------------

test_that("fit_scenarios() stops with the time-label message before fitting (codeF-4)", {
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
  for (case in cases)
    expect_error(fit_scenarios(case[[1L]], list(a = list(M = 0.3)), "acl", silent = TRUE),
                 paste0(start, case[[2L]]), fixed = TRUE)
})

# codeF-5: the message of nlminb() in compare_models() ------------------------

test_that("compare_models() reads the message of nlminb() by its exact name (codeF-5)", {
  fits <- r5f_fits()
  fit <- fits$code1
  fit$converge <- NULL
  # `$` matches a partial name: fit$converge is now the optimizer code.
  expect_identical(fit$converge, 1L)
  convergence <- function(fit) {
    invisible(utils::capture.output(cmp <- compare_models(fit, fits$code0, fits$catl)))
    cmp$summary[cmp$summary$Metric == "Convergence", 2L]
  }
  expect_identical(convergence(fit), "code 1, iteration limit reached without convergence")
  fit$opt$message <- NULL
  expect_identical(convergence(fit), "code 1")
  expect_identical(convergence(fits$code1), "code 1, iteration limit reached without convergence")
})

# codeF-6: the maximum absolute gradient in printed text ----------------------

test_that("the maximum absolute gradient is printed in one form (codeF-6)", {
  fits <- r5f_fits()
  fit <- fits$code1
  fit$gradient <- c(2.967226e-11, -1e-12)
  printed <- utils::capture.output(table <- diagnose_model(fits$catl, fit))
  expect_match(printed, "^Maximum absolute gradient: 2\\.967 x 10\\^-11 ?$", all = FALSE)
  # The table keeps the number and prints it in the same form.
  expect_identical(table$Value[table$Metric == "Maximum absolute gradient"], 2.967226e-11)
  shown <- utils::capture.output(print(table))
  expect_match(shown, "^ Maximum absolute gradient +2\\.967 x 10\\^-11$", all = FALSE)
  # The note of the fit, printed after the checks, gives its gradient in the
  # same form.
  expect_match(r5f_text(printed), "with a maximum absolute gradient of [0-9.]+ x 10\\^-[0-9]+, and the fit passes")
  gradient_lines <- grep("gradient", c(printed, shown), value = TRUE)
  expect_false(any(grepl("[0-9]e-[0-9]", gradient_lines)))
  # summary()
  summary_lines <- utils::capture.output(print(summary(fit)))
  expect_match(summary_lines, "^ Maximum absolute gradient +2\\.967 x 10\\^-11$", all = FALSE)
  # compare_models(): the row of its summary table and the sentence of its
  # numerical checks
  compared <- utils::capture.output(cmp <- compare_models(fit, fits$code0, fits$catl))
  expect_identical(cmp$summary[cmp$summary$Metric == "Max |Gradient|", 2L], "2.967 x 10^-11")
  expect_match(r5f_text(compared), "ACL (1): passed; optimizer code 1, maximum absolute gradient 2.967 x 10^-11,",
               fixed = TRUE)
  expect_false(any(grepl("[0-9]e-[0-9]", grep("radient", compared, value = TRUE))))
  expect_type(cmp$fit_diagnostics$max_abs_gradient, "double")
  # A gradient that R writes without an exponent keeps its decimal form.
  fit$gradient <- 0.01234567
  shown <- utils::capture.output(print(diagnose_model(fits$catl, fit)))
  expect_match(shown, "^ Maximum absolute gradient +0\\.01235$", all = FALSE)
  expect_match(utils::capture.output(print(summary(fit))), "^ Maximum absolute gradient +0\\.01235$", all = FALSE)
  invisible(utils::capture.output(cmp <- suppressWarnings(compare_models(fit, fits$code0, fits$catl))))
  expect_identical(cmp$summary[cmp$summary$Metric == "Max |Gradient|", 2L], "0.01235")
})

# helpref-1: the help of diagnose_model() on the optimizer code ---------------

test_that("the help of diagnose_model() says that the table holds whether the code is 0 (helpref-1)", {
  rd <- r5f_rd("diagnose_model.Rd")
  expect_match(rd, paste("followed by the convergence diagnostics: Parameter boundary hit, Optimizer converged (TRUE",
                         "when the code of \\code{nlminb()} is 0), Maximum absolute gradient and",
                         "Positive-definite Hessian"), fixed = TRUE)
  expect_match(rd, paste("The table also reports whether the optimizer code is 0 (\"Optimizer converged\"; the",
                         "code itself is printed, not stored in the table)"), fixed = TRUE)
  expect_false(grepl("followed by the optimizer code", rd, fixed = TRUE))
  expect_false(grepl("also reports the optimizer convergence code", rd, fixed = TRUE))
  fits <- r5f_fits()
  invisible(utils::capture.output(table <- diagnose_model(fits$catl, fits$code1)))
  expect_false(any(grepl("code", table$Metric, fixed = TRUE)))
  expect_identical(table$Value[table$Metric == "Optimizer converged"], 0)
})

# helpref-2 and helpref-3: help and messages -----------------------------------

test_that("help and messages call NLA the numbers at length and age (helpref-2)", {
  expect_error(ALSCL:::.acl_numbers_length_age(list(report = list()),
                                               info = list(model = "ALSCL", ages = 1:3, years = 1:2)),
               "The ALSCL report must contain numbers at length and age in each time step (NLA).", fixed = TRUE)
  for (page in c("length_at_age.Rd", "run_alscl.Rd", "project_model.Rd", "sim_data.Rd")) {
    rd <- r5f_rd(page)
    expect_false(grepl("numbers by length", rd, fixed = TRUE), info = page)
    expect_match(rd, "numbers at length and age", fixed = TRUE, info = page)
  }
  expect_match(r5f_rd("run_alscl.Rd"), "ALSCL follows the numbers at length and age in each time step.",
               fixed = TRUE)
})

test_that("the help of create_parameters() names the defaults among the other starting values (helpref-3)", {
  expect_match(r5f_rd("create_parameters.Rd"),
               "the other parameters keep the starting values stored in the input list, the defaults or the values taken from the data.",
               fixed = TRUE)
})
