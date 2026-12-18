# Round 2 of the follow-up review of version 2.5.4: input checks, input
# bundles and simulation inputs. The top-level parameters entry of a bundle
# (refA-1), the function named by the deprecation warning of len_lower and
# len_upper (refA-11), the CSV directory of prepare_alscl_data() (refA-10),
# workbooks on non-ASCII paths in a session without UTF-8 (paths-9), time
# labels that are not numbers (paths-10), interval labels with an en dash or
# a minus sign (paths-11), the message of one finite number (refB-10), the
# checks of VB_func() (refB-11), the forms of M named for the simulation
# functions (refA-3, paths-2), the survey catchability lengths of the
# simulation (refA-4) and the burn-in message (refA-9).

# The text of a help page, with the white space of the Rd source collapsed.
round2_rd <- function(name) gsub("\\s+", " ", paste(as.character(test_rd_database()[[name]]), collapse = ""))

# Every warning of an expression and the message of its error, if any.
round2_conditions <- function(expr) {
  warnings <- character()
  error <- tryCatch(withCallingHandlers({ force(expr); NULL }, warning = function(w) {
    warnings <<- c(warnings, conditionMessage(w))
    invokeRestart("muffleWarning")
  }), error = function(e) conditionMessage(e))
  list(warnings = warnings, error = error)
}

# Text written with Unicode escapes, marked as UTF-8 as readxl marks it, so
# that the tests do not depend on the locale of the session.
round2_utf8 <- function(x) {
  Encoding(x) <- "UTF-8"
  x
}

# The three survey tables of the fixture with other length labels.
round2_tables <- function(labels = NULL) {
  tables <- fixture_frames()[c("data.CatL", "data.wgt", "data.mat")]
  if (!is.null(labels)) for (name in names(tables)) tables[[name]][[1L]] <- labels
  tables
}

test_that("a top-level parameters entry of starting values gives a warning (refA-1)", {
  expect_no_warning(ALSCL:::.acl_bundle_args(YTF_example, "acl"))
  expect_no_warning(ALSCL:::.acl_bundle_args(YTF_example, "alscl"))
  expect_no_warning(check_alscl_data(YTF_example, "acl"))
  x <- YTF_example
  x$parameters <- list(log_Linf = log(70))
  for (model in c("acl", "alscl")) {
    expect_warning(ALSCL:::.acl_bundle_args(x, model),
      paste0("x$parameters is not used in fitting; put starting values in x$fit_config$", model, "$parameters."),
      fixed = TRUE)
  }
  # The starting values are not used: the start of log_Linf stays log(60).
  checked <- round2_conditions(starts <- inspect_parameters(x, "acl"))
  expect_identical(checked$warnings,
    "x$parameters is not used in fitting; put starting values in x$fit_config$acl$parameters.")
  expect_equal(starts$start[starts$parameter == "log_Linf"], log(60))
  # Only when every name is a parameter of the model: log_t0 is a
  # parameter of ALSCL, and ACL has t0 instead.
  x$parameters <- list(log_Linf = log(70), log_t0 = 0)
  expect_no_warning(ALSCL:::.acl_bundle_args(x, "acl"))
  expect_warning(ALSCL:::.acl_bundle_args(x, "alscl"), "x$fit_config$alscl$parameters.", fixed = TRUE)
  # Simulation settings mixed with a parameter name are not reported.
  x$parameters <- list(log_Linf = log(70), nyear = 10)
  expect_no_warning(ALSCL:::.acl_bundle_args(x, "acl"))
  # In a flat list, parameters is a fitting argument and is used.
  flat <- c(fixture_frames(), list(parameters = list(log_Linf = log(70))))
  starts <- expect_no_warning(inspect_parameters(flat, "acl"))
  expect_equal(starts$start[starts$parameter == "log_Linf"], log(70))
  # Starting values in fit_config are used without a warning.
  x <- YTF_example
  x$fit_config$acl$parameters <- list(log_Linf = log(70))
  starts <- expect_no_warning(inspect_parameters(x, "acl"))
  expect_equal(starts$start[starts$parameter == "log_Linf"], log(70))
  expect_match(round2_rd("prepare_alscl_data.Rd"), paste(
    "A top-level \\code{parameters} entry is not used either. Fitting warns about it only when all its",
    "names are parameters of the model"), fixed = TRUE)
})

test_that("the deprecation warning of len_lower and len_upper names the function called (refA-11)", {
  ALSCL:::.acl_reset_deprecations()
  on.exit(ALSCL:::.acl_reset_deprecations(), add = TRUE)
  f <- fixture_frames()
  bins <- do.call(ALSCL:::.acl_prepare_data, f)$bins
  x <- suppressWarnings(prepare_alscl_data(f[c("data.CatL", "data.wgt", "data.mat")],
    fit_args = c(f[-(1:3)], list(len_lower = bins$lower, len_upper = bins$upper))))
  deprecated <- " arguments 'len_lower' and 'len_upper' are deprecated and will be removed."
  ALSCL:::.acl_reset_deprecations()
  expect_warning(checked <- check_alscl_data(x, "acl"), paste0("check_alscl_data():", deprecated), fixed = TRUE)
  expect_true(checked$valid)
  ALSCL:::.acl_reset_deprecations()
  expect_warning(inspect_parameters(x, "acl"), paste0("inspect_parameters():", deprecated), fixed = TRUE)
  # run_acl() warns before it fits; the fit itself is not needed here.
  ALSCL:::.acl_reset_deprecations()
  local_mocked_bindings(.acl_fit = function(...) stop("fit reached"), .package = "ALSCL")
  fitted <- round2_conditions(run_acl(x, silent = TRUE))
  expect_identical(fitted$error, "fit reached")
  expect_length(fitted$warnings, 1L)
  expect_match(fitted$warnings, paste0("^run_acl\\(\\):", deprecated))
  # Once per session: a later call of another function does not warn again.
  expect_no_warning(check_alscl_data(x, "acl"))
  # A caller that does not pass its name gives the warning without a name.
  ALSCL:::.acl_reset_deprecations()
  expect_warning(ALSCL:::.acl_bundle_args(x, "acl"),
    "^Arguments 'len_lower' and 'len_upper' are deprecated and will be removed\\.")
  # ALSCL takes the bounds, so its bundle gives no warning.
  ALSCL:::.acl_reset_deprecations()
  expect_no_warning(check_alscl_data(x, "alscl"))
})

test_that("prepare_alscl_data() names its argument file for a missing CSV directory (refA-10)", {
  message <- "With format = \"csv\", file must name an existing directory with data.CatL.csv, data.wgt.csv and data.mat.csv."
  expect_error(prepare_alscl_data(file = tempfile("absent"), format = "csv"), message, fixed = TRUE)
  expect_error(prepare_alscl_data(format = "csv"), message, fixed = TRUE)
  expect_error(prepare_alscl_data(file = c(tempdir(), tempdir()), format = "csv"), message, fixed = TRUE)
  expect_error(prepare_alscl_data(file = NA_character_, format = "csv"), message, fixed = TRUE)
  # read_survey_csv() keeps the name of its own argument.
  expect_error(read_survey_csv(tempfile("absent")), "folder must name an existing directory.", fixed = TRUE)
  # A directory with the three files is read as before.
  tables <- round2_tables()
  folder <- tempfile("survey")
  dir.create(folder)
  on.exit(unlink(folder, recursive = TRUE), add = TRUE)
  for (name in names(tables))
    utils::write.csv(tables[[name]], file.path(folder, paste0(name, ".csv")), row.names = FALSE)
  x <- prepare_alscl_data(file = folder, format = "csv", fit_args = fixture_frames()[-(1:3)])
  expect_identical(x[names(tables)], read_survey_csv(folder))
  expect_true(check_alscl_data(x, "acl")$valid)
})

test_that("a workbook on a non-ASCII path in a session without UTF-8 gives a message on the locale (paths-9)", {
  skip_on_cran()
  skip_on_os("windows")
  skip_if_not_installed("readxl")
  skip_if_not_installed("withr")
  skip_if(!isTRUE(l10n_info()[["UTF-8"]]), "The test session must use UTF-8 to make a non-ASCII folder.")
  folder <- file.path(tempfile("round2"), round2_utf8("\u8c03\u67e5\u6570\u636e"))
  dir.create(folder, recursive = TRUE)
  on.exit(unlink(dirname(folder), recursive = TRUE), add = TRUE)
  book <- file.path(folder, round2_utf8("donn\u00e9es.xlsx"))
  # An example workbook of readxl, without the three survey sheets.
  expect_true(file.copy(readxl::readxl_example("datasets.xlsx"), book))
  missing_sheets <- "Missing workbook sheets: data.CatL, data.wgt, data.mat"
  # In this session, which uses UTF-8, readxl opens the workbook.
  expect_error(read_survey_excel(book), missing_sheets, fixed = TRUE)
  # In a session in the C locale, readxl cannot open it.
  code <- paste(sep = "\n",
    "suppressPackageStartupMessages(library(ALSCL))",
    "path <- Sys.getenv('ALSCL_ROUND2_BOOK')",
    "opens <- tryCatch({ readxl::excel_sheets(path); TRUE }, error = function(e) FALSE)",
    "read <- tryCatch({ read_survey_excel(path); 'read' }, error = function(e) conditionMessage(e))",
    "cat(isTRUE(l10n_info()[['UTF-8']]), opens, read, sep = '\\n')")
  withr::local_envvar(c(LC_ALL = "C", LANG = "C", R_TESTS = "", ALSCL_ROUND2_BOOK = book,
                        R_LIBS = paste(.libPaths(), collapse = .Platform$path.sep)))
  out <- suppressWarnings(system2(file.path(R.home("bin"), "Rscript"), c("--vanilla", "-e", shQuote(code)),
                                  stdout = TRUE, stderr = TRUE))
  out <- utils::tail(out, 3L)
  skip_if(identical(out[1L], "TRUE"), "The C locale is not available.")
  # The first line says that the session does not use UTF-8.
  expect_identical(out[1L], "FALSE", info = paste(out, collapse = "\n"))
  if (identical(out[2L], "FALSE")) {
    expect_identical(out[3L], paste(
      "readxl cannot open a workbook whose path has non-ASCII characters in an R session that does not use",
      "UTF-8. Start R with a UTF-8 locale, for example LC_ALL=en_US.UTF-8, or copy the workbook to a path of",
      "ASCII characters."))
  } else {
    expect_identical(out[3L], missing_sheets)
  }
})

test_that("a time label that is not a number is named in the message (paths-10)", {
  start <- "The time labels in the header row of data.CatL must be increasing numbers, for example 2000, 2001 for years or 2000, 2000.25, 2000.5, 2000.75 for quarters"
  quarters <- round2_tables()
  for (name in names(quarters)) names(quarters[[name]])[-1L] <- paste0("2000Q", 1:5)
  expect_error(prepare_alscl_data(quarters), paste0(start, "; \"2000Q1\" is not a number."), fixed = TRUE)
  later <- round2_tables()
  for (name in names(later)) names(later[[name]])[4L] <- "2002 Q3"
  expect_error(prepare_alscl_data(later), paste0(start, "; \"2002 Q3\" is not a number."), fixed = TRUE)
  reversed <- round2_tables()
  for (name in names(reversed)) names(reversed[[name]])[-1L] <- as.character(2004:2000)
  expect_error(prepare_alscl_data(reversed), paste0(start, "; they do not increase."), fixed = TRUE)
  # read_survey_csv() checks its tables in the same way.
  folder <- tempfile("survey")
  dir.create(folder)
  on.exit(unlink(folder, recursive = TRUE), add = TRUE)
  for (name in names(quarters))
    utils::write.csv(quarters[[name]], file.path(folder, paste0(name, ".csv")), row.names = FALSE)
  expect_error(read_survey_csv(folder), paste0(start, "; \"2000Q1\" is not a number."), fixed = TRUE)
})

test_that("interval labels may use an en dash or a minus sign (paths-11)", {
  hyphen <- c("10-15", "15-20", "20-25", "25-30")
  reference <- ALSCL:::.acl_length_bins(hyphen)
  expect_equal(reference$mid, c(12.5, 17.5, 22.5, 27.5))
  for (dash in c("\u2013", "\u2212")) {
    labels <- round2_utf8(gsub("-", dash, hyphen, fixed = TRUE))
    bins <- ALSCL:::.acl_length_bins(labels)
    expect_identical(bins[c("mid", "border", "lower", "upper")], reference[c("mid", "border", "lower", "upper")])
    expect_identical(bins$labels, labels)
    spaced <- round2_utf8(gsub("-", paste0(" ", dash, " "), hyphen, fixed = TRUE))
    expect_equal(ALSCL:::.acl_length_bins(spaced)$mid, reference$mid)
    # The open-ended first and last bins of the axis labels.
    expect_identical(ALSCL:::.acl_fix_len_labels(labels)[c(1L, 4L)], c("Length bin <15", "Length bin >25"))
  }
  # A whole bundle with en dashes gives the bins of the hyphens.
  labels <- c("0-20", "20-25", "25-30", "30-35", "35-40", "40-45", "45-50", "50-55", "55-60")
  args <- fixture_frames()[-(1:3)]
  expected <- check_alscl_data(prepare_alscl_data(round2_tables(labels), fit_args = args), "acl")
  checked <- check_alscl_data(prepare_alscl_data(round2_tables(round2_utf8(gsub("-", "\u2013", labels))),
                                                 fit_args = args), "acl")
  expect_true(checked$valid)
  expect_identical(checked$length_bins$mid, expected$length_bins$mid)
  expect_identical(checked$length_bins$border, expected$length_bins$border)
  # Other dashes, such as the em dash, are still not read.
  expect_error(ALSCL:::.acl_length_bins(round2_utf8(c("10\u201415", "15\u201420"))),
               "Cannot parse length bin", fixed = TRUE)
})

test_that("a value that is not one finite number is named with its bound (refB-10)", {
  expect_error(ALSCL:::.acl_scalar(c(1, 2), "L50"), "L50 must be one finite number.", fixed = TRUE)
  expect_error(ALSCL:::.acl_scalar(-1, "M", 0), "M must be one finite number at least 0.", fixed = TRUE)
  expect_error(ALSCL:::.acl_scalar(0, "rec.age", 0, TRUE), "rec.age must be one finite number above 0.",
               fixed = TRUE)
  expect_identical(ALSCL:::.acl_scalar(0, "M", 0), 0)
  expect_error(mat_func(c(1, 2), 3, 1:3), "L50 must be one finite number.", fixed = TRUE)
  expect_error(mat_func(1, c(3, 4), 1:3), "L95 must be one finite number.", fixed = TRUE)
  expect_error(simulate_example_data(t0 = c(1, 2)), "t0 must be one finite number.", fixed = TRUE)
  expect_error(simulate_example_data(L50_sel = NA), "L50_sel must be one finite number.", fixed = TRUE)
  expect_error(simulate_example_data(wgt_b = "a"), "wgt_b must be one finite number.", fixed = TRUE)
  expect_error(simulate_example_data(M = -1), "M must be one finite number at least 0.", fixed = TRUE)
  expect_error(simulate_example_data(Linf = 0), "Linf must be one finite number above 0.", fixed = TRUE)
  expect_error(initialize_params(rec.age = 0), "rec.age must be one finite number above 0.", fixed = TRUE)
  expect_error(initialize_params(growth_step = 0), "growth_step must be one finite number above 0.", fixed = TRUE)
})

test_that("VB_func() checks its arguments element by element and stays vectorized (refB-11)", {
  expect_equal(VB_func(60, 0.2, 1 / 60, 1:15), 60 * (1 - exp(-0.2 * (1:15 - 1 / 60))))
  expect_equal(VB_func(c(50, 60), 0.2, 0, c(5, 5)), c(50, 60) * (1 - exp(-1)))
  expect_equal(VB_func(c(50, 60), c(0.2, 0.3), c(0, -0.5), 4), c(50, 60) * (1 - exp(-c(0.2, 0.3) * c(4, 4.5))))
  expect_equal(VB_func(60, 0.2, 0, matrix(1:6, 2)), matrix(60 * (1 - exp(-0.2 * (1:6))), 2))
  expect_equal(VB_func(60, 0.2, 0, 2L), 60 * (1 - exp(-0.4)))
  expect_equal(VB_func(YTF$Linf, YTF$vbk, YTF$t0, 1:15), YTF$Linf * (1 - exp(-YTF$vbk * (1:15 - YTF$t0))))
  expect_error(VB_func(-50, 0.2, 0, 1:3), "Linf must contain finite positive numbers.", fixed = TRUE)
  expect_error(VB_func(c(50, 0), 0.2, 0, 1:2), "Linf must contain finite positive numbers.", fixed = TRUE)
  expect_error(VB_func(50, 0, 0, 1:3), "k must contain finite positive numbers.", fixed = TRUE)
  expect_error(VB_func(50, -0.2, 0, 1:3), "k must contain finite positive numbers.", fixed = TRUE)
  expect_error(VB_func(50, 0.2, NA, 1:3), "t0 must contain finite numbers.", fixed = TRUE)
  expect_error(VB_func(50, 0.2, 0, "a"), "age must contain finite numbers.", fixed = TRUE)
  expect_error(VB_func(50, 0.2, 0, c(1, Inf)), "age must contain finite numbers.", fixed = TRUE)
  expect_error(VB_func(50, 0.2, 0, numeric()), "age must contain finite numbers.", fixed = TRUE)
  expect_error(VB_func(c(1, 2), 0.2, 0, 1:3),
    "Linf has 2 values and age has 3; each argument must have one value or as many values as the longest argument.",
    fixed = TRUE)
  expect_error(VB_func(50, 0.2, c(0, 0.1, 0.2), 1:2),
    "age has 2 values and t0 has 3; each argument must have one value or as many values as the longest argument.",
    fixed = TRUE)
  # sim_cal() names the growth parameters of the simulation, such as vbk.
  expect_error(sim_cal(initialize_params(vbk = 0)), "vbk must be one finite number above 0.", fixed = TRUE)
  expect_error(sim_cal(initialize_params(Linf = -60)), "Linf must be one finite number above 0.", fixed = TRUE)
  expect_match(round2_rd("VB_func.Rd"), "Each argument has one value or as many values as the longest argument",
               fixed = TRUE)
})

test_that("the simulation functions name the forms of M that each fitting function accepts (refA-3, paths-2)", {
  forms <- paste("uses a single natural mortality rate. M must be one nonnegative number. run_acl() and",
                 "run_alscl() accept a rate by age and time step (a matrix); only run_alscl() accepts a rate by",
                 "length (a vector).")
  expect_error(initialize_params(M = c(0.2, 0.3)), paste("initialize_params()", forms), fixed = TRUE)
  expect_error(simulate_example_data(M = c(0.8, 0.7)), paste("simulate_example_data()", forms), fixed = TRUE)
  expect_error(sim_model(1, M = c(0.2, 0.3)), paste("sim_model()", forms), fixed = TRUE)
  expect_error(sim_model(1, M = matrix(0.2, 2, 2)), paste("sim_model()", forms), fixed = TRUE)
  p <- initialize_params(species = "flatfish", nyear = 5, burn_in = 1)
  bio <- sim_cal(p)
  p$M <- rep(0.2, 3)
  output <- tempfile("simulation")
  expect_error(sim_data(bio, p, iter_range = 1, output_dir = output), paste("sim_data()", forms), fixed = TRUE)
  expect_false(dir.exists(output))
})

test_that("the survey catchability of a simulation must increase with length (refA-4)", {
  message <- paste("q_surv_L95 must be greater than q_surv_L50; sim_model() cannot fit replicates with a",
                   "decreasing survey catchability curve.")
  expect_error(initialize_params(q_surv_L50 = 20, q_surv_L95 = 15), message, fixed = TRUE)
  expect_error(initialize_params(q_surv_L50 = 20, q_surv_L95 = 20), message, fixed = TRUE)
  # After the preset: the krill preset has q_surv_L50 = 40.
  expect_error(initialize_params(species = "krill", q_surv_L95 = 30), message, fixed = TRUE)
  expect_error(initialize_params(q_surv_L50 = NA), "q_surv_L50 must be one finite number.", fixed = TRUE)
  expect_error(initialize_params(q_surv_L95 = c(20, 25)), "q_surv_L95 must be one finite number.", fixed = TRUE)
  for (species in c("flatfish", "tuna", "krill"))
    expect_no_error(sim_cal(initialize_params(species = species)))
  # A parameter list edited by hand.
  p <- initialize_params(species = "flatfish", nyear = 5, burn_in = 1)
  bio <- sim_cal(p)
  p$q_surv_L95 <- 10
  expect_error(sim_cal(p), message, fixed = TRUE)
  output <- tempfile("simulation")
  expect_error(sim_data(bio, p, iter_range = 1, output_dir = output), message, fixed = TRUE)
  expect_false(dir.exists(output))
  # mat_func() keeps decreasing curves for the descending limb of a dome.
  expect_equal(mat_func(20, 15, 20), 0.5)
  expect_match(round2_rd("initialize_params.Rd"),
               "Length at 95 percent survey catchability (default 20); must be greater than q_surv_L50.", fixed = TRUE)
})

test_that("the burn-in message names the duration argument of the function called (refA-9)", {
  expect_error(initialize_params(burn_in = 100), "burn_in must be smaller than nyear.", fixed = TRUE)
  expect_error(initialize_params(nyear = 80), "burn_in must be smaller than nyear.", fixed = TRUE)
  p <- initialize_params(species = "flatfish", nyear = 12, burn_in = 2)
  bio <- sim_cal(p)
  output <- tempfile("simulation")
  expect_error(sim_data(bio, p, sim_year = 2, iter_range = 1, output_dir = output),
               "burn_in must be smaller than sim_year.", fixed = TRUE)
  expect_false(dir.exists(output))
})
