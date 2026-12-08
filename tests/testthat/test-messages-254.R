# Messages that printed the internal call before their text, such as
# "Error in .acl_compile(model) :", or did not say what to give. They now
# name the argument, say what to give and print no call.

message_254 <- function(expr) {
  err <- tryCatch(expr, error = function(e) e)
  expect_s3_class(err, "error")
  expect_null(conditionCall(err))
  conditionMessage(err)
}

test_that("argument messages name the argument and say what to give", {
  expect_identical(message_254(diagnose_model(YTF_example$data.CatL, "fit")),
                   "model_result must be a fitted ACL or ALSCL result.")
  expect_identical(message_254(initialize_params(species = "tuna", t0 = 0.5)),
                   "t0 must be below the recruitment age rec.age; t0 is 0.5 and rec.age is 0.25.")
  expect_identical(message_254(initialize_params(t0 = NA)), "t0 must be one finite number.")
  for (age in list(NA_real_, c(0.25, 1), list(1)))
    expect_identical(message_254(initialize_params(rec.age = age)), "rec.age must be one finite number above 0.")
  for (years in list(c(2000, 2002), matrix(2000:2002, nrow = 1L)))
    expect_identical(message_254(simulate_example_data(years = years)),
                     paste("years must be two or more consecutive years in increasing order, such as 2000:2025.",
                           "For time steps shorter than a year, use sim_data()."))
  expect_identical(message_254(simulate_example_data(t0 = 1.2)), "t0 must be below the recruitment age of 1.")
  expect_identical(message_254(simulate_example_data(bin_breaks = c(10, 10, 20))),
                   "bin_breaks must contain at least three distinct finite boundaries.")
  for (f in list(0, 1.5, NA_real_, c(0.2, 0.4), "0.4", TRUE, 1i, list(0.4), matrix(0.4)))
    expect_identical(message_254(plot_residuals(list(model_type = "ACL"), f = f)),
                     "f, the span of the loess trend, must be one finite number above 0 and at most 1.")
  pa <- initialize_params(species = "flatfish", nyear = 4, burn_in = 0, nage = 4)
  biology <- sim_cal(pa)
  folder <- tempfile("messages-")
  expect_identical(message_254(sim_data(biology, pa, iter_range = c(1, 1), output_dir = folder)),
                   "iter_range must contain distinct nonnegative integer replicate IDs.")
  expect_identical(message_254(sim_data(biology, pa, iter_range = 1:2, return_iter = 5, output_dir = folder)),
                   "return_iter must be NULL or one of the replicate IDs in iter_range.")
  expect_false(dir.exists(folder))
})

test_that("missing model build dependencies give the remedy without an internal call", {
  compile <- ALSCL:::.acl_compile
  tools <- new.env(parent = environment(compile))
  environment(compile) <- tools
  tools$requireNamespace <- function(...) FALSE
  expect_identical(message_254(compile("ACL")), "Install RcppEigen to compile model templates.")
  tools$requireNamespace <- function(...) TRUE
  for (missing_file in c("ACL.cpp", "model_math.hpp")) {
    tools$system.file <- function(dir, file, package) if (file == missing_file) "" else file
    expect_identical(message_254(compile("ACL")), "Model sources are missing; reinstall the ALSCL package.")
  }
})

test_that("a figure that output = TRUE cannot save is named in a warning", {
  folder <- tempfile("output-")
  dir.create(folder)
  withr::defer(unlink(folder, recursive = TRUE))
  withr::local_dir(folder)
  local_mocked_bindings(diagnose_model = function(data.CatL, model_result) data.frame(Metric = "x", Value = 1),
                        .package = "ALSCL")
  caught <- list()
  withCallingHandlers(ALSCL:::.acl_save_output(list(model_type = "ACL"), YTF_example$data.CatL, silent = TRUE),
                      warning = function(w) {
                        caught[[length(caught) + 1L]] <<- w
                        invokeRestart("muffleWarning")
                      })
  # None of the nine figures can be drawn from this list; each is named.
  expect_length(caught, 9L)
  for (w in caught) expect_null(conditionCall(w))
  figures <- c("recruitment", "SSB", "biomass", "abundance", "catch", "CatL", "fishing_mortality",
               "residuals", "VB")
  for (i in seq_along(figures))
    expect_true(startsWith(conditionMessage(caught[[i]]), paste0(
      "Could not save the figure output/figures/result/plot_", figures[i], ".png: ")))
  expect_true(file.exists(file.path("output", "tables", "diagnostics.csv")))
})
