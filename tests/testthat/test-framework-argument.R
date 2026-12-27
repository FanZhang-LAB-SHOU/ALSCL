# The argument framework chooses the automatic-differentiation library of one
# fit. The setting of the session stays as it is.

# The library that the compiled model of a fit was built with, as the compiled
# model reports it.
framework_compiled <- function(fit)
  as.character(.Call(getNativeSymbolInfo("getFramework", PACKAGE = fit$obj$env$DLL)))

# The arguments of the small fits of fit_fixture(), as one flat input list.
framework_input <- function(model) {
  z <- fit_fixture(model)
  c(z$input, list(parameters = z$parameters, map = z$map, silent = TRUE))
}

test_that("one fit can use another library than the session", {
  skip_on_cran()
  withr::local_options(list(ALSCL.framework = NULL, ALSCL.sd_cores = 1L))
  for (model in c("ACL", "ALSCL")) {
    fun <- if (model == "ACL") run_acl else run_alscl
    args <- framework_input(model)
    fits <- lapply(c(CppAD = "CppAD", TMBad = "TMBad"), function(choice) fun(args, framework = choice))
    for (choice in names(fits)) {
      fit <- fits[[choice]]
      expect_identical(framework_compiled(fit), choice, label = paste(model, choice))
      expect_identical(fit$framework, choice)
      expect_identical(fit$recipe$settings$ALSCL.framework, choice)
      # The recipe names the library once, in settings.
      expect_false("framework" %in% names(fit$recipe$args))
    }
    expect_equal(fits$TMBad$opt$par, fits$CppAD$opt$par, tolerance = 1e-6)
    # Tables in place of an input list, and any letter case.
    expect_identical(do.call(fun, c(args, list(framework = "tmbad")))$framework, "TMBad")
    # Without the argument, and with NULL, the fit follows the session.
    automatic <- ALSCL:::.acl_framework(model)
    expect_identical(fun(args)$framework, automatic)
    expect_identical(fun(args, framework = NULL)$framework, automatic)
    expect_null(getOption("ALSCL.framework"))
    # The argument comes before the setting of the session, also when it is "auto".
    other <- setdiff(c("CppAD", "TMBad"), automatic)
    withr::with_options(list(ALSCL.framework = other), {
      expect_identical(fun(args)$framework, other)
      expect_identical(fun(args, framework = "auto")$framework, automatic)
      expect_identical(getOption("ALSCL.framework"), other)
    })
  }
})

test_that("a refit keeps the library of the fit unless the call names another", {
  skip_on_cran()
  withr::local_options(list(ALSCL.framework = "auto", ALSCL.sd_cores = 1L))
  for (model in c("ACL", "ALSCL")) {
    automatic <- ALSCL:::.acl_framework(model)
    other <- setdiff(c("CppAD", "TMBad"), automatic)
    fit <- (if (model == "ACL") run_acl else run_alscl)(framework_input(model), framework = other)
    path <- withr::local_tempfile(fileext = ".rds")
    save_assessment(fit, path)
    for (source in list(fit, read_assessment(path))) {
      again <- refit_model(source)
      expect_identical(framework_compiled(again), other, label = model)
      expect_identical(again$est_std, fit$est_std)
      expect_identical(refit_model(source, framework = NULL)$framework, other)
    }
    changed <- refit_model(fit, framework = automatic)
    expect_identical(framework_compiled(changed), automatic)
    expect_identical(refit_model(changed)$framework, automatic)
    expect_identical(getOption("ALSCL.framework"), "auto")
  }
})

test_that("an input list can hold the library, and the call replaces it", {
  skip_on_cran()
  withr::local_options(list(ALSCL.framework = NULL, ALSCL.sd_cores = 1L))
  tables <- c("data.CatL", "data.wgt", "data.mat")
  args <- framework_input("ACL")
  x <- c(args[tables], list(fit_args = args[setdiff(names(args), tables)]))
  x$fit_args$framework <- "TMBad"
  expect_identical(run_acl(x)$framework, "TMBad")
  expect_identical(run_acl(x, framework = "CppAD")$framework, "CppAD")
  expect_identical(run_acl(x, framework = NULL)$framework, "CppAD")  # NULL: the session
  x$fit_config <- list(acl = list(framework = "CppAD"))
  expect_identical(run_acl(x)$framework, "CppAD")
  # A fit without a recipe came from CppAD unless its settings name a library.
  legacy <- run_acl(args)
  legacy$recipe <- NULL
  path <- withr::local_tempfile(fileext = ".rds")
  for (choice in list("TMBad", "auto", NULL)) {
    save_assessment(legacy, path, x = c(args, list(framework = choice)), overwrite = TRUE)
    expect_identical(read_assessment(path)$recipe$settings$ALSCL.framework,
                     if (identical(choice, "TMBad")) "TMBad" else "CppAD")
  }
})

test_that("an unknown library stops before the model is compiled", {
  local_mocked_bindings(.acl_compile = function(...) stop("must not compile"))
  f <- fixture_frames()
  message <- "framework must be one of \"auto\", \"CppAD\", \"TMBad\" in any letter case, not \"other\"."
  for (model in c("acl", "alscl")) {
    fun <- if (model == "acl") run_acl else run_alscl
    expect_error(fun(f, framework = "other"), message, fixed = TRUE)
    for (bad in list(NA_character_, 1, TRUE, c("CppAD", "TMBad"), character()))
      expect_error(fun(f, framework = bad), "framework must be one of", fixed = TRUE)
    expect_error(retro_model(f, nyear = 1, model_type = model, framework = "other"), message, fixed = TRUE)
    expect_error(sim_model(1, tempdir(), tempdir(), model = model, framework = "other"), message, fixed = TRUE)
    check <- check_alscl_data(c(f, list(framework = "other")), model)
    expect_false(check$valid)
    expect_identical(check$errors, message)
    expect_true(check_alscl_data(c(f, list(framework = "tmbad")), model)$valid)
  }
})

test_that("scenarios can compare the two libraries, also on several workers", {
  skip_on_cran()
  withr::local_options(list(ALSCL.framework = NULL, ALSCL.sd_cores = 1L))
  scenarios <- list(session = list(), CppAD = list(framework = "CppAD"),
                    TMBad = list(framework = "TMBad"), wrong = list(framework = "other"))
  args <- framework_input("ACL")
  # The main process compiles the model with each library before the workers start.
  original <- ALSCL:::.acl_compile
  compiled <- character()
  local_mocked_bindings(.acl_compile = function(model, framework, ...) {
    compiled <<- c(compiled, framework)
    original(model, framework, ...)
  })
  z <- fit_scenarios(args, scenarios, model = "acl", ncores = 2)
  expect_identical(compiled, c("CppAD", "TMBad"))
  expect_identical(z$workers, 2L)
  used <- vapply(z$fits[1:3], function(fit) fit$framework, character(1))
  expect_identical(used, c(session = "CppAD", CppAD = "CppAD", TMBad = "TMBad"))
  expect_match(z$fits$wrong$error, "framework must be one of", fixed = TRUE)
  # An argument for all scenarios.
  z <- fit_scenarios(args, list(reference = list()), model = "acl", framework = "TMBad")
  expect_identical(z$fits$reference$framework, "TMBad")
  expect_identical(z$settings$reference$framework, "TMBad")
})

test_that("the libraries of a batch are found from the settings of its fits", {
  withr::local_options(list(ALSCL.framework = NULL))
  libraries <- ALSCL:::.acl_batch_frameworks
  expect_identical(libraries(list(list(), list(framework = NULL)), "acl"), "CppAD")
  expect_identical(libraries(list(list(framework = "tmbad"), list(), list(framework = "TMBad")), "acl"),
                   c("TMBad", "CppAD"))
  expect_identical(libraries(list(list(framework = "auto")), "alscl"), ALSCL:::.acl_framework("ALSCL"))
  expect_null(libraries(list(list(framework = "other")), "acl"))
  options(ALSCL.framework = "TMBad")
  expect_identical(libraries(list(list(), list(framework = "auto")), "acl"), c("TMBad", "CppAD"))
})

test_that("retrospective peels, hindcasts and simulations take the argument", {
  skip_on_cran()
  withr::local_options(list(ALSCL.framework = NULL, ALSCL.sd_cores = 1L))
  seen <- character()
  original <- ALSCL:::.acl_attach_recipe
  local_mocked_bindings(.acl_attach_recipe = function(result, model, args) {
    seen <<- c(seen, result$framework)
    original(result, model, args)
  })
  z <- fit_fixture("ACL")
  args <- c(z$input, list(parameters = z$parameters, map = z$map, silent = TRUE))
  seen <- character()
  retro <- suppressWarnings(retro_acl(args, nyear = 2, framework = "TMBad", silent = TRUE))
  expect_identical(seen, rep("TMBad", 3L))
  seen <- character()
  suppressWarnings(retro_model(args, nyear = 1, silent = TRUE))
  expect_identical(seen, rep("CppAD", 2L))
  seen <- character()
  suppressWarnings(retro_model(c(args, list(framework = "TMBad")), nyear = 1, silent = TRUE))
  expect_identical(seen, rep("TMBad", 2L))
  # Tables in place of an input list.
  seen <- character()
  suppressWarnings(do.call(retro_model, c(args, list(nyear = 1, model_type = "acl", framework = "tmbad"))))
  expect_identical(seen, rep("TMBad", 2L))
  seen <- character()
  folds <- suppressWarnings(hindcast_model(args, model = "acl", nfolds = 1, framework = "TMBad"))
  expect_identical(seen, "TMBad")
  # Simulated replicates, by each of the three functions.
  folder <- withr::local_tempdir()
  sim.data <- list(SN_at_len = t(as.matrix(z$input$data.CatL[-1])), years = z$result$year,
    nyear = length(z$result$year), nage = z$input$nage, ages = z$result$age, growth_step = 1,
    len_mid = z$result$len_mid, len_border = z$result$len_border,
    weight = as.matrix(z$input$data.wgt[-1]), mat = as.matrix(z$input$data.mat[-1]),
    q_surv_L50 = z$input$sel_L50, q_surv_L95 = z$input$sel_L95,
    M_at_age = matrix(z$input$M, length(z$result$year), z$input$nage))
  save(sim.data, file = file.path(folder, "sim_rep1"))
  fits <- sim_acl(1, folder, folder, parameters = z$parameters, map = z$map, framework = "TMBad")
  expect_identical(fits[[1L]]$framework, "TMBad")
  expect_identical(fits[[1L]]$recipe$settings$ALSCL.framework, "TMBad")
  fits <- sim_model(1, folder, folder, parameters = z$parameters, map = z$map)
  expect_identical(fits[[1L]]$framework, "CppAD")
  expect_null(getOption("ALSCL.framework"))
})

test_that("profiles and self-tests use the library of the fit", {
  skip_on_cran()
  withr::local_options(list(ALSCL.framework = NULL, ALSCL.sd_cores = 1L))
  args <- framework_input("ACL")
  args$map$log_vbk <- NULL  # a profile needs a second free parameter
  fit <- run_acl(args, framework = "TMBad")
  original <- ALSCL:::.acl_compile
  compiled <- character()
  local_mocked_bindings(.acl_compile = function(model, framework, ...) {
    compiled <<- c(compiled, framework)
    original(model, framework, ...)
  })
  profile_model(fit, "mean_log_R", values = fit$opt$par[["mean_log_R"]] + c(-.05, .05), scale = "internal")
  self_test(fit, nsim = 1, seed = 1, process = "resample")
  expect_gt(length(compiled), 0L)
  expect_identical(unique(compiled), "TMBad")
  expect_null(getOption("ALSCL.framework"))
})
