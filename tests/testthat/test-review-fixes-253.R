# Fixes of version 2.5.3 found by three reviews of release 2.5.2: the model
# core and inputs (R1), the workflows and the changes of 2.5.2 (R2) and the
# accuracy of the help pages (M1). Each test fails on 2.5.2.

# One small ACL fit for the whole file (every parameter other than
# mean_log_R is fixed), and the inputs it was fitted to.
fixes253_fit <- local({
  fit <- NULL
  function() {
    if (is.null(fit)) fit <<- fit_fixture("ACL")
    fit
  }
})
# The text of a help page, with the white space of the Rd source collapsed.
fixes253_rd <- function(name) gsub("\\s+", " ", paste(as.character(test_rd_database()[[name]]), collapse = ""))
fixes253_tables <- function() YTF_example[c("data.CatL", "data.wgt", "data.mat")]

# R1: inputs, summary and help of the model core -----------------------------

test_that("an input list keeps settings of one model in fit_args and works for both models (R1 1)", {
  x <- prepare_alscl_data(fixes253_tables(), fit_args = c(YTF_example$fit_args, list(t0_lower = -1)))
  expect_message(check <- check_alscl_data(x, "acl"),
                 "ACL does not use t0_lower of x$fit_args, which is a setting of ALSCL only", fixed = TRUE)
  expect_true(check$valid)
  expect_true(check_alscl_data(x, "alscl")$valid)
  expect_identical(inspect_parameters(x, "alscl")$transform[inspect_parameters(x, "alscl")$parameter == "log_t0"],
                   "t0_lower+exp")
  y <- prepare_alscl_data(fixes253_tables(), fit_args = c(YTF_example$fit_args, list(bounds = "wide")))
  expect_message(check <- check_alscl_data(y, "alscl"), "ALSCL does not use bounds of x$fit_args", fixed = TRUE)
  expect_true(check$valid)
  # The ACL fit keeps the setting.
  expect_silent(args <- ALSCL:::.acl_bundle_args(y, "acl"))
  expect_identical(args$bounds, "wide")
  # No message with silent = TRUE, and names that neither model takes are errors.
  x$fit_args$silent <- TRUE
  expect_silent(ALSCL:::.acl_bundle_args(x, "acl"))
  expect_error(prepare_alscl_data(fixes253_tables(), fit_args = list(nonsense = 1)), "unknown arguments: nonsense")
})

test_that("interval labels with gaps are accepted when len_mid and len_border are given (R1 2)", {
  labels <- c("10-14", "15-19", "20-24", "25-29")
  bins <- ALSCL:::.acl_length_bins(labels, len_mid = c(12.5, 17.5, 22.5, 27.5), len_border = c(15, 20, 25))
  expect_identical(bins$border, c(15, 20, 25))
  expect_identical(bins$mid, c(12.5, 17.5, 22.5, 27.5))
  expect_error(ALSCL:::.acl_length_bins(labels), "supply len_mid and len_border", fixed = TRUE)
  expect_error(ALSCL:::.acl_length_bins(labels, len_border = c(15, 20, 25)), "contiguous")
})

test_that("summary() lists a parameter that the F structure does not use with the fixed ones (R1 3)", {
  f <- fixes253_fit()
  fit <- do.call(run_acl, c(f$input, list(parameters = f$parameters, map = f$map, F_structure = "year",
                                          silent = TRUE)))
  s <- summary(fit)
  expect_identical(s$parameters$status[s$parameters$parameter == "logit_log_F_a"], "inactive")
  printed <- capture.output(print(s))
  fixed_block <- which(printed == "Fixed parameters (natural scale):")
  estimated_block <- grep("^Estimated parameters", printed)
  expect_length(fixed_block, 1L)
  rows <- grep("logit_log_F_a", printed)
  expect_length(rows, 1L)
  expect_gt(rows, fixed_block)
  if (length(estimated_block)) expect_gt(fixed_block, estimated_block)
  expect_match(paste(printed[rows + 0:1], collapse = " "), "(not used with this F structure)", fixed = TRUE)
  expect_match(fixes253_rd("summary.alscl_fit.Rd"), "marked \"not used with this F structure\"", fixed = TRUE)
})

test_that("check_alscl_data() reports an invalid start_spread (R1 4)", {
  x <- YTF_example
  x$fit_args$start_spread <- -1
  check <- check_alscl_data(x, "acl")
  expect_false(check$valid)
  expect_identical(check$errors, "start_spread must be one positive number.")
})

test_that("text cells \"NA\" and \"\" are missing values in every input path (R1 5)", {
  tables <- fixes253_tables()
  catl <- tables$data.CatL
  catl[[2L]] <- as.character(catl[[2L]])
  catl[[2L]][3:4] <- c("NA", " ")
  catl[[3L]] <- factor(ifelse(seq_len(nrow(catl)) == 5L, "", as.character(catl[[3L]])))
  prepared <- ALSCL:::.acl_prepare_data(catl, tables$data.wgt, tables$data.mat, rec.age = 1, nage = 15,
                                        M = 0.2, sel_L50 = 15, sel_L95 = 20)
  expect_true(all(is.na(prepared$observations[3:4, 1L])))
  expect_true(is.na(prepared$observations[5L, 2L]))
  expect_identical(sum(is.na(prepared$observations)), 3L)
  # The same cells are missing in prepare_alscl_data().
  bundle <- prepare_alscl_data(list(data.CatL = catl, data.wgt = tables$data.wgt, data.mat = tables$data.mat))
  expect_identical(sum(is.na(bundle$data.CatL[-1L])), 3L)
  # Other text is still an error.
  catl[[2L]][3L] <- "abc"
  expect_error(ALSCL:::.acl_prepare_data(catl, tables$data.wgt, tables$data.mat, 1, 15, 0.2, 15, 20),
               "Not a number in length bin")
})

test_that("input errors name a duplicated label, a missing label and an X before time names (R1 6)", {
  tables <- fixes253_tables()
  duplicated <- lapply(tables, function(x) { x[[1L]][2L] <- x[[1L]][1L]; x })
  expect_error(do.call(ALSCL:::.acl_prepare_data, c(duplicated, list(1, 15, 0.2, 15, 20))),
               "Length labels must be unique; \"6\" appears more than once.", fixed = TRUE)
  missing_label <- lapply(tables, function(x) { x[[1L]][2L] <- NA; x })
  expect_error(do.call(ALSCL:::.acl_prepare_data, c(missing_label, list(1, 15, 0.2, 15, 20))),
               "row 2 has none", fixed = TRUE)
  expect_error(ALSCL:::.acl_length_bins("10"), "At least two length bins are required.", fixed = TRUE)
  prefixed <- tables
  names(prefixed$data.wgt)[-1L] <- paste0("X", names(prefixed$data.wgt)[-1L])
  expect_error(do.call(ALSCL:::.acl_prepare_data, c(prefixed, list(1, 15, 0.2, 15, 20))),
               "differ only by a leading \"X\" (for example \"X2000\" and \"2000\")", fixed = TRUE)
  expect_error(prepare_alscl_data(prefixed), "differ only by a leading \"X\"", fixed = TRUE)
  # Other differences keep the general message.
  other <- tables
  names(other$data.wgt)[2L] <- "1999"
  expect_error(prepare_alscl_data(other), "must match data.CatL length labels and time columns, including order.$")
})

test_that("help of length_at_age(), ssb_at_age() and create_parameters() states what the code does (R1 7 to 9)", {
  expect_match(fixes253_rd("length_at_age.Rd"),
               "they change with time only when survey_q is given as a matrix by length and time step", fixed = TRUE)
  expect_false(grepl("so its values do not change with time.", fixes253_rd("length_at_age.Rd"), fixed = TRUE))
  ogive <- pmin(1, pmax(0, (seq_len(15) - 3) / 2))
  expect_identical(which(ogive == 1)[1L], 5L)
  expect_match(fixes253_rd("ssb_at_age.Rd"), "all fish from the fifth", fixed = TRUE)
  rd <- fixes253_rd("create_parameters.Rd")
  expect_false(grepl("wide bounds, suitable for exploration", rd, fixed = TRUE))
  expect_false(grepl("ready to use", rd, fixed = TRUE))
  expect_match(rd, "which are narrower # than those of ALSCL for five parameters", fixed = TRUE)
})

test_that("summary() names the N0 and observation-error standard deviations correctly (R1 10)", {
  expect_identical(ALSCL:::.acl_parameter_name(c("log_std_log_N0", "log_sigma_log_N0")),
                   rep("Standard deviation of the deviations of initial log numbers at age", 2L))
  expect_identical(ALSCL:::.acl_parameter_name(c("log_std_index", "log_sigma_index")),
                   rep("Standard deviation of the observation error (log scale)", 2L))
})

# R2: workflows and the changes of 2.5.2 -----------------------------------------

test_that("a quantity that no fit reports stops summarize_simulations() (R2 F4)", {
  fit <- function() list(model_type = "ACL", year = 2000:2002, report = list(SSB = c(1, 2, 3)))
  truth <- list(year = 2000:2002, SSB = c(1, 2, 3), CB = c(1, 2, 3))
  expect_error(summarize_simulations(list(a = fit(), b = fit()), list(a = truth, b = truth), quantities = "CB"),
               "CB is not reported by ACL fits; leave it out of quantities.", fixed = TRUE)
  expect_error(summarize_simulations(list(a = fit(), b = fit()), list(a = truth, b = truth),
                                     quantities = c("SSB", "CB")), "CB is not reported")
  # Fits that all failed report nothing, and the summary records the failures.
  failed <- list(a = list(converge = "FAILED", error = "x"), b = list(converge = "FAILED", error = "y"))
  out <- summarize_simulations(failed, list(a = truth, b = truth), quantities = "CB")
  expect_identical(out$summary$failure_rate, 1)
})

test_that("options(ALSCL.sd_backend = ) is accepted in any letter case by every check (R2 F1)", {
  withr::local_options(list(ALSCL.sd_backend = "Socket"))
  expect_true(ALSCL:::.acl_check_speed_options())
  expect_identical(ALSCL:::.acl_sd_backend(fork_safe = TRUE), "socket")
  withr::local_options(list(ALSCL.sd_backend = "FORK"))
  expect_true(ALSCL:::.acl_check_speed_options())
  withr::local_options(list(ALSCL.sd_backend = "forks"))
  expect_error(ALSCL:::.acl_check_speed_options(), "ALSCL.sd_backend")
})

test_that("acl_theme_set() accepts \"\", \"inside\" and NA where the plots accept them (R2 F2)", {
  withr::local_options(list(acl.theme = NULL))
  acl_theme_set(font_family = "", compare_legend_pos = "Inside", se_color = NA)
  expect_identical(acl_theme("font_family"), "")
  expect_identical(acl_theme("compare_legend_pos"), "inside")
  expect_true(is.na(acl_theme("se_color")))
  fit <- fixes253_fit()$result
  for (p in list(plot_SSB(fit, se = TRUE), plot_recruitment(fit, se = TRUE), plot_compare_ts(fit, fit, se = TRUE)))
    expect_no_error(ggplot2::ggplot_gtable(ggplot2::ggplot_build(p)))
  expect_identical(plot_compare_ts(fit, fit)$theme$legend.position, "inside")
  expect_error(acl_theme_set(se_color = "not a color"), "se_color must be one color name or code or NA")
  expect_error(acl_theme_set(font_family = NA), "font_family must be one font family name")
  expect_error(acl_theme_set(compare_legend_pos = "middle"), "compare_legend_pos must be one of")
})

test_that("model and model_type given to retro_acl() and retro_alscl() are checked (R2 F3)", {
  expect_error(retro_acl(YTF_example, nyear = 1, model_type = "alscl"),
               "retro_acl() fits ACL, but model_type = \"alscl\" names ALSCL. Use retro_alscl()", fixed = TRUE)
  expect_error(retro_alscl(YTF_example, nyear = 1, model = "ACL"),
               "retro_alscl() fits ALSCL, but model = \"ACL\" names ACL.", fixed = TRUE)
  # The same model is accepted: the call then stops at the invalid number of
  # peels, not at the model.
  expect_error(retro_acl(YTF_example, nyear = 0, model = "acl"), "nyear must be an integer")
  expect_error(retro_alscl(YTF_example, nyear = 0, model_type = "ALSCL"), "nyear must be an integer")
})

test_that("TMB's \"NaNs produced\" warning of the standard errors is muffled (R2 F5)", {
  sdreport <- ALSCL:::.acl_sdreport
  testthat::local_mocked_bindings(.acl_sdreport = function(obj, par, ...) {
    warning("NaNs produced")
    sdreport(obj, par, ...)
  })
  f <- fixes253_fit()
  expect_no_warning(do.call(run_acl, c(f$input, list(parameters = f$parameters, map = f$map, silent = TRUE))))
})

test_that("acl_figure_size() and acl_save_plot() keep a width that the caller gives (R2 F6)", {
  p <- plot_SSB(fixes253_fit()$result)
  expect_identical(acl_figure_size(p, width = 20)[["width"]], 20)
  expect_identical(acl_figure_size(p, width = 2)[["width"]], 2)
  # The height is computed for the width given and stays between 3 and 14.
  height <- acl_figure_size(p, width = 20)[["height"]]
  expect_true(height >= 3 && height <= 14)
  file <- tempfile(fileext = ".png")
  on.exit(unlink(file), add = TRUE)
  acl_save_plot(p, file, width = 40, units = "cm", dpi = 50)
  header <- readBin(file, "raw", 24L)
  width_px <- sum(as.integer(header[17:20]) * 256^(3:0))
  expect_lte(abs(width_px - 40 / 2.54 * 50), 1)
  expect_match(fixes253_rd("acl_figure_size.Rd"), "a width given is returned unchanged", fixed = TRUE)
})

test_that("fit messages state small numbers as 4.7 x 10^-6, not in E notation (R2 F7)", {
  expect_identical(ALSCL:::.acl_sentence_number(c(4.7e-6, -1.234e-9, 0.5, 9.996e-5, 1e5, 0)),
                   c("4.7 x 10^-6", "-1.23 x 10^-9", "0.5", "1 x 10^-4", "1 x 10^5", "0"))
  limit <- ALSCL:::.acl_limit_parameters(list(model_type = "ACL",
                                             opt = list(par = c(log_std_log_R = -12, logit_log_R = 16))))
  expect_identical(limit$description, c("log_std_log_R = -12 (standard deviation 6.14 x 10^-6)",
                                        "logit_log_R = 16 (correlation 1 - 1.13 x 10^-7)"))
  expect_false(any(grepl("e-0", c(limit$description, limit$advice), fixed = TRUE)))
  # Numbers of returned tables are unchanged.
  expect_identical(limit$natural[1L], exp(-12))
})

test_that("a missing replicate file is named in the error record (R2 F8)", {
  folder <- tempfile("no-replicates")
  dir.create(folder)
  on.exit(unlink(folder, recursive = TRUE), add = TRUE)
  expect_error(ALSCL:::.acl_read_simulation(folder, 2),
               paste0("Simulation file sim_rep2 not found in ", folder, "."), fixed = TRUE)
})

# M1: accuracy of the help pages --------------------------------------------

test_that("a retrospective whose every fit fails stops with the reason (M1 4)", {
  f <- fixes253_fit()
  x <- c(f$input, list(parameters = f$parameters))
  mapping <- f$map
  mapping$log_std_log_R <- NULL
  mapping$dev_log_R <- factor(c(NA, 1:4))
  x$map <- mapping
  expect_error(retro_acl(x, nyear = 1, silent = TRUE),
               "The full model and every retrospective peel failed. Each fit stopped with: map$dev_log_R fixes deviations",
               fixed = TRUE)
  # Some failed fits: the retrospective returns and records the failures.
  y <- c(f$input, list(parameters = f$parameters, map = f$map))
  y$data.wgt[[ncol(y$data.wgt)]] <- -1
  retro <- suppressWarnings(retro_acl(y, nyear = 1, silent = TRUE))
  expect_match(retro$fit_diagnostics$error[1L], "Weights must be finite and nonnegative")
  expect_identical(retro$fit_diagnostics$error[2L], "")
  expect_match(fixes253_rd("retro_model.Rd"), "otherwise the full model and every peel fail, and the call stops with the reason",
               fixed = TRUE)
})

test_that("extract_estimates() help and errors name the quantities of each model (M1 1)", {
  rd <- fixes253_rd("extract_estimates.Rd")
  expect_match(rd, "Both models report SSB, Rec, B, N, CN, NA, NL, BL, SBL, CNA and F. ALSCL also reports CB, BA",
               fixed = TRUE)
  expect_error(extract_estimates(fixes253_fit()$result, "CB"), "Quantity 'CB' is not reported by ACL fits.",
               fixed = TRUE)
})

test_that("help pages describe what the functions return and print (M1 2, 5 to 9, 13, 14)", {
  expect_match(fixes253_rd("plot_self_test.Rd"), "The plot labels them in words", fixed = TRUE)
  expect_false(grepl("keep its names", fixes253_rd("plot_self_test.Rd"), fixed = TRUE))
  rd <- fixes253_rd("initialize_params.Rd")
  expect_match(rd, "the values in parentheses below are those of the flatfish preset", fixed = TRUE)
  expect_match(rd, "(default 80; 95 in the tuna preset)", fixed = TRUE)
  expect_match(fixes253_rd("compare_models.Rd"), "Prints a comparison report and returns, invisibly, a list", fixed = TRUE)
  expect_match(fixes253_rd("diagnose_model.Rd"), "Before it returns, diagnose_model() prints", fixed = TRUE)
  expect_match(fixes253_rd("run_alscl.Rd"), "Deprecated, and will be removed.", fixed = TRUE)
  expect_match(fixes253_rd("plot_CatL.Rd"), "a list with plot, data1 (the fitted values) and data2", fixed = TRUE)
  for (page in c("plot_SSB_Rec.Rd", "plot_recruitment.Rd", "plot_residuals.Rd", "plot_compare_ts.Rd"))
    expect_match(fixes253_rd(page), "list with plot and data (the plotted values) when return_data = TRUE",
                 fixed = TRUE, info = page)
  for (page in c("plot_compare_growth.Rd", "plot_compare_metrics.Rd"))
    expect_match(fixes253_rd(page), "A patchwork object", fixed = TRUE, info = page)
  expect_match(fixes253_rd("check_alscl_data.Rd"), "model (the model checked)", fixed = TRUE)
  expect_match(fixes253_rd("summarize_simulations.Rd"), "conf_level (the confidence level used)", fixed = TRUE)
  rd <- fixes253_rd("profile_model.Rd")
  for (element in c("reference_objective", "reference_numerical_ok", "elapsed (seconds), model and workers"))
    expect_match(rd, element, fixed = TRUE, info = element)
  expect_match(fixes253_rd("fit_scenarios.Rd"), "F_summary (the group summary of F used in estimates)", fixed = TRUE)
  rd <- fixes253_rd("retro_model.Rd")
  expect_match(rd, "the number of sets of starting values of each fit", fixed = TRUE)
  expect_match(rd, "the position of the rho text on the x axis of the plot", fixed = TRUE)
  expect_match(fixes253_rd("acl_theme_set.Rd"), "are not changed by a palette", fixed = TRUE)
})

test_that("help pages describe intervals, data and line widths as the code draws them (M1 3, 10 to 12, 15)", {
  rd <- fixes253_rd("plot_fishing_mortality.Rd")
  expect_match(rd, "For ALSCL F at age (\\code{type = \"age\"}), the plot without intervals", fixed = TRUE)
  expect_match(rd, "A negative estimate, which can occur for ALSCL F at age", fixed = TRUE)
  for (page in c("plot_SSB.Rd", "plot_biomass.Rd", "plot_catch.Rd", "plot_abundance.Rd"))
    expect_match(fixes253_rd(page), "keeps the Wald upper bound, and its lower bound is set to zero",
                 fixed = TRUE, info = page)
  for (page in c("plot_biomass.Rd", "plot_catch.Rd"))
    expect_false(grepl("spawning stock biomass in a length bin", fixes253_rd(page), fixed = TRUE), info = page)
  rd <- fixes253_rd("plot_ridges.Rd")
  expect_false(grepl("logN_at_len", rd, fixed = TRUE))
  expect_match(rd, "the stored observations", fixed = TRUE)
  rd <- fixes253_rd("plot_CatL.Rd")
  expect_match(rd, "the fitted index is a line and the observations are points", fixed = TRUE)
  expect_match(rd, "two thirds for 5 to 12 panels and half for more", fixed = TRUE)
  expect_false(grepl("calculates the log recruitment deviations", fixes253_rd("plot_deviance.Rd"), fixed = TRUE))
})

test_that("help pages render as intended and their examples fit the axes (M1 16 to 18)", {
  db <- test_rd_database()
  rendered <- function(name) paste(utils::capture.output(tools::Rd2txt(db[[name]])), collapse = "\n")
  # Code font, not emphasis, for the parameter name patterns.
  expect_match(fixes253_rd("profile_model.Rd"), "\\verb{log_*} and \\verb{mean_log_*}", fixed = TRUE)
  # Usage of create_parameters_alscl() shows its defaults.
  expect_match(fixes253_rd("create_parameters.Rd"), "create_parameters_alscl( species = NULL,", fixed = TRUE)
  # The source of whiting_example is not a numbered list.
  expect_false(grepl("\\enumerate", fixes253_rd("whiting_example.Rd"), fixed = TRUE))
  # The sentence after the numbered layouts of plot_residuals() and after the
  # map bullets of generate_map() is a paragraph of its own.
  expect_match(rendered("plot_residuals.Rd"), "time step\\.\\s*\n\\s*\n\\s*Missing and zero")
  expect_match(rendered("generate_map.Rd"), "t0\\s*\n\\s*\n\\s*Growth parameters log_vbk")
  # No x_breaks example removes every tick of a time axis.
  for (name in grep("^plot_", names(db), value = TRUE))
    expect_false(grepl("seq(1, 20, by = 2)", fixes253_rd(name), fixed = TRUE), info = name)
  expect_match(fixes253_rd("plot_SSB.Rd"), "seq(2000, 2020, by = 5)", fixed = TRUE)
  expect_false(grepl("1991", fixes253_rd("plot_compare_CatL.Rd"), fixed = TRUE))
  expect_match(fixes253_rd("inspect_parameters.Rd"), "which for log_t0 with the default t0_lower = 0 is exp", fixed = TRUE)
  expect_match(fixes253_rd("plot_retro.Rd"), "\"top_left\", \"bottom_right\" or \"bottom_left\"", fixed = TRUE)
  rd <- fixes253_rd("YTF.Rd")
  expect_false(grepl("coefficient of variance", rd, fixed = TRUE))
  expect_match(rd, "\\item{q_surv_L50}{length (cm) at which survey catchability", fixed = TRUE)
})

test_that("help pages flagged for accuracy in the review of clarity are corrected (M1 c)", {
  expect_match(fixes253_rd("acl_theme.Rd"), "result1 <- run_acl(YTF_example, silent = TRUE)", fixed = TRUE)
  expect_match(fixes253_rd("coef.alscl_fit.Rd"), "Parameters fixed by the map and random effects are excluded",
               fixed = TRUE)
  expect_match(fixes253_rd("plot_compare_metrics.Rd"), "A size below 2.81 mm (8 pt) is raised to 2.81 mm", fixed = TRUE)
  expect_match(fixes253_rd("sim_data.Rd"), "the defaults write 97 files (sim_rep4 to sim_rep100)", fixed = TRUE)
  expect_match(fixes253_rd("sim_model.Rd"), "the defaults write 97 files (result_rep_4 to result_rep_100)",
               fixed = TRUE)
})
