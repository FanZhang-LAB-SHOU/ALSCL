# Fixes of the fitting functions from the second round of the 2.5.4
# follow-up review: the help of polish, of map releases with a stored map and
# of the numerical checks; the optimizer code of a fit that passes the
# numerical checks; the order of the arguments of diagnostic_metrics() and
# diagnose_model(); the fitting settings that fit_scenarios() does not use;
# and the text of alscl_speed_info().

# The text of a help page, with the white space of the Rd source collapsed.
r2fit_rd <- function(name) gsub("\\s+", " ", paste(as.character(test_rd_database()[[name]]), collapse = ""))

# A fit of the five-year fixture that nlminb() stops at its iteration limit
# (code 1): the start of mean_log_R is half the value that generated the
# survey index, and nlminb() may take one iteration. The refinement then
# reaches its gradient tolerance.
r2fit_code1 <- local({
  fit <- NULL
  messages <- NULL
  function() {
    if (is.null(fit)) {
      f <- fit_fixture("ACL")
      args <- c(f$input, list(parameters = f$parameters, map = f$map, silent = FALSE,
                              control = list(iter.max = 1)))
      args$parameters$mean_log_R <- log(50)
      messages <<- testthat::capture_messages(fit <<- do.call(run_acl, args))
    }
    list(fit = fit, messages = messages)
  }
})

# A hand-made fit that passes the numerical checks; `...` replaces elements.
r2fit_synthetic <- function(...) {
  par <- c(mean_log_R = 5, log_std_index = log(.2))
  fit <- list(opt = list(par = par, objective = 100, convergence = 1L,
                         message = "iteration limit reached without convergence (10)"),
    converge = "iteration limit reached without convergence (10)",
    vcov = diag(.01, length(par)), convergence_code = 1L, max_abs_gradient = 2.967e-11,
    pdHess = TRUE, bound_hit = FALSE, model_type = "ACL",
    par_low_up = cbind(estimate = par, lower = par - 5, upper = par + 5),
    age = 1:4, len_border = seq(17.5, 52.5, 5), report = list(Linf = 60, vbk = .4, t0 = 1 / 60),
    refinement = list(enabled = TRUE, status = "gradient_tolerance", steps = 5L))
  extra <- list(...)
  fit[names(extra)] <- extra
  fit
}

test_that("the help of polish gives the second pass of the additional Newton steps (refA-2)", {
  polish <- paste("takes up to five additional Newton steps after \\code{nlminb()} in the selected fit, and up to",
                  "five more when the maximum absolute gradient is still 0.001 or more because a step could not be accepted",
                  "or the five were used.")
  for (page in c("run_acl.Rd", "run_alscl.Rd", "sim_model.Rd", "sim_acl.Rd", "retro_model.Rd")) {
    rd <- r2fit_rd(page)
    expect_match(rd, polish, fixed = TRUE)
    expect_false(grepl("Newton steps, each kept only when", rd, fixed = TRUE))
  }
  rd <- r2fit_rd("run_acl.Rd")
  expect_match(rd, "When this first pass ends at a step that cannot be accepted or after five steps", fixed = TRUE)
  expect_match(rd, "times the larger of 1 and the absolute objective", fixed = TRUE)
  expect_match(rd, "falls below 1 x 10^-6, the gradient tolerance of these steps", fixed = TRUE)
})

test_that("the additional Newton steps behave as its help says (refA-2)", {
  # The first pass rejects every step, because each trial step raises the
  # objective by more than 1e-8; the gradient is 0.002, so a second pass
  # runs. Its tolerance is sqrt(.Machine$double.eps) times the larger of 1
  # and the absolute objective (here near 0), which accepts the rise of
  # 1.2e-8; sqrt(.Machine$double.eps) times the objective alone would not.
  x0 <- 2e-7
  objective <- function(rise, x0) list(fn = function(x) 0.5 * 1e4 * x^2 + if (x != x0) rise else 0,
                                       gr = function(x) 1e4 * x)
  r <- ALSCL:::.acl_polish(objective(1.2e-8, x0), x0, -Inf, Inf)
  expect_true(r$second_pass)
  expect_identical(r$status, "gradient_tolerance")
  expect_identical(r$history$iteration, 6L)
  expect_gt(r$final_objective - r$initial_objective, 1e-8)
  # With a gradient below 0.001 after the rejected step, there is no second pass.
  r <- ALSCL:::.acl_polish(objective(1.2e-8, 2e-8), 2e-8, -Inf, Inf)
  expect_false(r$second_pass)
  expect_identical(r$status, "no_acceptable_step")
  expect_identical(r$steps, 0L)
})

test_that("the help releases a parameter in a copy of a stored map (paths-1)", {
  rd <- r2fit_rd("run_acl.Rd")
  expect_match(rd, "In a stored map, write the release as", fixed = TRUE)
  expect_match(rd, "A map given in the call replaces the stored map as a whole", fixed = TRUE)
  expect_match(rd, 'cfg <- x$fit_config$acl; cfg$map["log_std_log_F"] <- list(NULL); run_acl(x, map = cfg$map)',
               fixed = TRUE)
  rd <- r2fit_rd("run_alscl.Rd")
  expect_match(rd, "A map given in the call replaces the stored map as a whole", fixed = TRUE)
  expect_match(rd, paste0('cfg <- x$fit_config$alscl; cfg$map["log_sigma_log_F"] <- list(NULL); ',
                          'run_alscl(x, map = cfg$map)'), fixed = TRUE)
  # The copy releases the standard deviation of log F and keeps the other
  # stored fixes; a map of the release alone also frees the stored fixes
  # that are not default fixes, such as log_Linf. inspect_parameters() reads
  # the stored map, which a map given in the call replaces.
  x <- YTF_example
  for (model in c("acl", "alscl")) {
    name <- if (model == "acl") "log_std_log_F" else "log_sigma_log_F"
    free <- function(map) {
      y <- x; y$fit_config[[model]]$map <- map
      table <- inspect_parameters(y, model)
      table$parameter[table$status == "free" & !grepl("^dev_", table$parameter)]
    }
    stored <- x$fit_config[[model]]$map
    cfg <- x$fit_config[[model]]; cfg$map[name] <- list(NULL)
    expect_false(name %in% free(stored))
    expect_setequal(free(cfg$map), c(free(stored), name))
    alone <- free(stats::setNames(list(NULL), name))
    expect_true(all(c(name, "log_Linf", "log_vbk") %in% alone))
    expect_false(any(c("log_Linf", "log_vbk") %in% free(cfg$map)))
  }
})

test_that("the two help pages agree on how the optimizer code enters the verdict (paths-3)", {
  verdict <- paste("requires a maximum absolute gradient below 0.001, positive-definite Hessian and",
                   "covariance matrices, no parameter at an optimizer bound or at a natural-scale",
                   "boundary and no parameter at its limit in practice, so a fit whose")
  diagnose <- r2fit_rd("diagnose_model.Rd")
  acl <- r2fit_rd("run_acl.Rd")
  expect_match(diagnose, verdict, fixed = TRUE)
  expect_match(acl, verdict, fixed = TRUE)
  expect_match(diagnose, "does not use the optimizer code", fixed = TRUE)
  expect_match(acl, "not the raw optimizer code, which is reported separately", fixed = TRUE)
  expect_false(grepl("The convergence diagnostics are the optimizer convergence code", diagnose, fixed = TRUE))
  expect_match(diagnose, "followed by the convergence diagnostics: Parameter boundary hit, Optimizer converged",
               fixed = TRUE)
})

test_that("a nonzero optimizer code of a fit that passes the checks is a note (paths-6)", {
  passed <- ALSCL:::.acl_fit_diagnostics(r2fit_synthetic())
  expect_true(passed$numerical_ok)
  expect_length(passed$issues, 0L)
  expect_identical(passed$notes, paste(
    "nlminb() stopped with code 1 (iteration limit reached without convergence). The additional",
    "Newton steps then reached their gradient tolerance, with a maximum absolute gradient of 2.97 x 10^-11,",
    "and the fit passes the convergence diagnostics, which do not use the optimizer code."))
  # Without refinement steps the note gives the gradient only.
  for (refinement in list(list(enabled = FALSE, status = "disabled", steps = 0L),
                          list(enabled = TRUE, status = "gradient_tolerance", steps = 0L))) {
    note <- ALSCL:::.acl_fit_diagnostics(r2fit_synthetic(refinement = refinement))$notes
    expect_identical(note, paste(
      "nlminb() stopped with code 1 (iteration limit reached without convergence). The maximum",
      "absolute gradient is 2.97 x 10^-11, and the fit passes the convergence diagnostics, which do not use",
      "the optimizer code."))
  }
  # A fit that fails the checks has the code and the message as its first issue.
  failed <- ALSCL:::.acl_fit_diagnostics(r2fit_synthetic(pdHess = FALSE,
    converge = "false convergence (8)"))
  expect_false(failed$numerical_ok)
  expect_identical(failed$issues[1L], "nlminb() stopped with code 1 (false convergence)")
  expect_length(failed$notes, 0L)
  # Code 0 gives neither; an unavailable code is named.
  clean <- ALSCL:::.acl_fit_diagnostics(r2fit_synthetic(convergence_code = 0L))
  expect_length(clean$issues, 0L)
  expect_length(clean$notes, 0L)
  expect_identical(ALSCL:::.acl_fit_diagnostics(r2fit_synthetic(convergence_code = NA_integer_,
    pdHess = FALSE))$issues[1L], "optimizer code unavailable")
  expect_false(any(grepl("nonzero raw optimizer code", c(passed$issues, failed$issues, failed$notes))))
  # The fit_diagnostics tables of retrospectives, scenarios and comparisons
  # take their issues from .acl_fit_status().
  status <- ALSCL:::.acl_fit_status(r2fit_synthetic(diagnostics = passed))
  expect_true(status$numerical_ok)
  expect_identical(status$convergence_code, 1L)
  expect_identical(status$issues, "")
  status <- ALSCL:::.acl_fit_status(r2fit_synthetic(pdHess = FALSE, diagnostics = failed))
  expect_match(status$issues, "^nlminb\\(\\) stopped with code 1 \\(false convergence\\); ")
})

test_that("a fit stopped at the iteration limit of nlminb() reports the code as a note (paths-6)", {
  z <- r2fit_code1()
  fit <- z$fit
  expect_identical(fit$convergence_code, 1L)
  expect_identical(fit$refinement$status, "gradient_tolerance")
  expect_true(fit$diagnostics$numerical_ok)
  expect_false(any(grepl("nlminb\\(\\)|optimizer code", fit$diagnostics$issues)))
  pattern <- paste0("^nlminb\\(\\) stopped with code 1 \\(iteration limit reached without convergence\\)\\. ",
                    "The additional Newton steps then reached their gradient tolerance, with a maximum absolute ",
                    "gradient of [0-9.]+( x 10\\^-[0-9]+)?, and the fit passes the convergence diagnostics, which ",
                    "do not use the optimizer code\\.$")
  expect_match(fit$diagnostics$notes, pattern)
  note <- grep("^Fit note: ", z$messages, value = TRUE)
  expect_length(note, 1L)
  expect_identical(sub("\n$", "", note), paste0("Fit note: ", fit$diagnostics$notes))
  expect_false(any(grepl("^Fit diagnostics: ", z$messages)))
  printed <- utils::capture.output(print(summary(fit)))
  expect_true(any(grepl("^Convergence diagnostics: passed", printed)))
  expect_false(any(grepl("^Issues:", printed)))
  expect_false(any(grepl("nonzero raw optimizer code", printed, fixed = TRUE)))
  expect_identical(ALSCL:::.acl_fit_status(fit)$issues, "")
})

test_that("diagnostic_metrics() and diagnose_model() name the survey index table first (M1)", {
  f <- fixture_frames()
  fit <- list(model_type = "ACL", report = list(Elog_index = log(as.matrix(f$data.CatL[-1L]))),
              opt = list(par = c(mean_log_R = 1), objective = 10, convergence = 0L))
  bundle <- list(data.CatL = f$data.CatL, data.wgt = f$data.wgt, data.mat = f$data.mat)
  first <- "diagnostic_metrics() takes the survey index table first and the fit second: diagnostic_metrics(x$data.CatL, fit)."
  expect_error(diagnostic_metrics(fit), first, fixed = TRUE)
  expect_error(diagnostic_metrics(fit, f$data.CatL), first, fixed = TRUE)
  expect_error(diagnostic_metrics(structure(fit, class = "alscl_fit"), f$data.CatL), first, fixed = TRUE)
  expect_error(diagnostic_metrics(ALSCL:::.acl_fit_error("failed"), f$data.CatL), first, fixed = TRUE)
  expect_error(diagnostic_metrics(bundle, fit), paste(
    "diagnostic_metrics() takes the survey index table of the input list, not the input list:",
    "diagnostic_metrics(x$data.CatL, fit)."), fixed = TRUE)
  expect_error(diagnose_model(fit), paste(
    "diagnose_model() takes the survey index table first and the fit second:",
    "diagnose_model(x$data.CatL, fit)."), fixed = TRUE)
  expect_error(diagnose_model(fit, f$data.CatL), "diagnose_model() takes the survey index table first",
               fixed = TRUE)
  expect_error(diagnose_model(bundle, fit), "diagnose_model(x$data.CatL, fit).", fixed = TRUE)
  # The arguments are not swapped: the right order gives the table.
  expect_identical(diagnostic_metrics(f$data.CatL, fit)$Metric[1L], "MSE")
  expect_identical(diagnostic_metrics(as.matrix(f$data.CatL), fit), diagnostic_metrics(f$data.CatL, fit))
})

# run_acl() or run_alscl() replaced by a function that records its
# arguments and returns a small fit that passes the numerical checks.
r2fit_mock <- function(model, seen) {
  original <- if (model == "acl") run_acl else run_alscl
  arg_names <- names(formals(original))
  body(original) <- quote({
    args <- mget(arg_names, envir = environment())
    seen$args[[length(seen$args) + 1L]] <- args
    n <- ncol(args$data.CatL) - 1L
    list(year = as.numeric(colnames(args$data.CatL)[-1L]),
         report = list(SSB = rep(100, n), Rec = rep(100, n)),
         opt = list(par = c(mean_log_R = 1), objective = 10, convergence = 0L),
         convergence_code = 0L, max_abs_gradient = 1e-8, pdHess = TRUE, bound_hit = FALSE,
         diagnostics = list(numerical_ok = TRUE, natural_boundary = FALSE, issues = character()))
  })
  environment(original) <- environment()
  original
}

test_that("fit_scenarios() warns about the ncores and output settings it does not use (refA-5)", {
  f <- fixture_frames()
  seen <- new.env()
  local_mocked_bindings(run_acl = r2fit_mock("acl", seen), run_alscl = r2fit_mock("alscl", seen),
                        .package = "ALSCL")
  seen$args <- list()
  expect_warning(z <- fit_scenarios(f, list(ref = list(), out = list(output = TRUE, ncores = 2)),
                                    output = TRUE),
    paste("fit_scenarios() fits every scenario with ncores = 1 and output = FALSE, so these settings",
          "are not used: output in the common overrides; ncores and output in scenario \"out\". The",
          "ncores argument of fit_scenarios() sets the number of workers, each fitting one scenario.",
          "To save the tables and plots of one scenario, fit it with run_acl() and output = TRUE."),
    fixed = TRUE)
  expect_length(seen$args, 2L)
  for (args in seen$args) {
    expect_identical(args$ncores, 1L)
    expect_false(args$output)
  }
  expect_identical(z$settings$out$ncores, 1L)
  expect_false(z$settings$out$output)
  # One setting, the model named in the advice.
  expect_warning(fit_scenarios(f, list(a = list(output = TRUE)), model = "alscl"), paste(
    "so this setting is not used: output in scenario \"a\". To save the tables and plots of one",
    "scenario, fit it with run_alscl() and output = TRUE."), fixed = TRUE)
  expect_warning(fit_scenarios(f, list(a = list(ncores = 3))),
                 "this setting is not used: ncores in scenario \"a\". The ncores argument", fixed = TRUE)
  # The values that are used, NULL (the default) and the ncores argument of
  # fit_scenarios() give no warning. One scenario runs on one worker, so
  # that the fits stay in this process, where run_acl() is replaced.
  expect_no_warning(fit_scenarios(f, list(a = list(ncores = 1, output = FALSE)), output = FALSE,
                                  ncores = 2))
  expect_no_warning(fit_scenarios(f, list(b = list(output = NULL, ncores = NULL))))
  expect_length(seen$args, 6L)
  rd <- r2fit_rd("fit_scenarios.Rd")
  expect_match(rd, "output = TRUE is not used; see Details.", fixed = TRUE)
  expect_match(rd, paste("An ncores or output setting of a scenario, or an output setting of the common",
                         "overrides, that differs from these values is not used and gives a warning"),
               fixed = TRUE)
})

test_that("alscl_speed_info() names the additional Newton steps (O2)", {
  info <- alscl_speed_info()
  value <- stats::setNames(info$value, info$item)
  expect_identical(value[["cross-version numerical identity"]], paste(
    "not guaranteed across package versions (the additional Newton steps can change estimates at",
    "numerical precision)"))
  expect_false(any(grepl("finishing step", info$value, fixed = TRUE)))
})
