# Refits of a fit keep the optimizer bounds of the source fit for every
# estimated parameter (audit of release 2.5.4, section 1.1). A fit derives
# some default bounds from its starts and data: the upper bound of
# log_init_Z from M when no start of log_init_Z is given, and in ACL the
# bounds of Linf from the length bins and the survey index. Refits from the
# estimates fell back to other bounds.

audit_refit_cache <- new.env()

# ACL data simulated with M = 1, as in the audit. The source fit raises the
# upper bound of log_init_Z to log(2.6) and estimates init_Z = 1.41.
audit_refit_case <- function(name = c("init_Z", "Linf")) {
  name <- match.arg(name)
  if (!is.null(audit_refit_cache[[name]])) return(audit_refit_cache[[name]])
  x <- YTF_example
  x$fit_config$acl$map[c("logit_log_F_a", "logit_log_F_y", "log_std_log_R")] <- list(factor(NA))
  if (name == "init_Z") {
    pa <- initialize_params(species = "flatfish", nyear = 10, burn_in = 0, M = 1, init_Z = 1.5,
                            std_logN0 = 0.1)
  } else {
    # Small fish in bins of 2 to 30 length units: the default start of Linf
    # (60) is at twice the largest midpoint, so the source fit keeps the
    # default bounds (10 to 100), but a refit that starts at the estimate
    # (about 20) took the bounds from the data (upper bound 60).
    pa <- initialize_params(species = "flatfish", nyear = 10, burn_in = 0, M = .2, Linf = 20,
                            len_mid = seq(2, 30, 2), len_border = c(-Inf, seq(3, 29, 2), Inf),
                            mat_L50 = 10, mat_L95 = 14, q_surv_L50 = 6, q_surv_L95 = 10,
                            std_logN0 = 0.1)
    x$fit_args[c("len_mid", "len_border", "sel_L50", "sel_L95")] <-
      list(pa$len_mid, seq(3, 29, 2), 6, 10)
    x$fit_config$acl$parameters$log_Linf <- NULL
    x$fit_config$acl$map$log_Linf <- NULL
  }
  utils::capture.output(sm <- sim_data(sim_cal(pa), pa, output_dir = tempdir(), iter_range = 1))
  x$fit_args$M <- pa$M
  x[c("data.CatL", "data.wgt", "data.mat")] <- simulation_to_tables(sm)
  fit <- run_acl(x, silent = TRUE)
  audit_refit_cache[[name]] <- list(x = x, fit = fit)
  audit_refit_cache[[name]]
}

# Largest absolute difference between the bounds of the refit and those of
# the source fit, over the parameters estimated in both.
bound_difference <- function(refit, source) {
  a <- refit$par_low_up; b <- source$par_low_up
  common <- intersect(rownames(a), rownames(b))
  expect_gt(length(common), 0L)
  max(abs(a[common, c("lower", "upper")] - b[common, c("lower", "upper")]))
}

test_that("the original fits of the audit cases derive bounds that a starting value would change", {
  skip_on_cran()
  z <- audit_refit_case("init_Z")$fit
  expect_true(z$diagnostics$numerical_ok)
  expect_equal(z$par_low_up["log_init_Z", "upper"], log(2.6))
  expect_equal(exp(z$opt$par[["log_init_Z"]]), 1.409493, tolerance = 1e-5)
  l <- audit_refit_case("Linf")$fit
  expect_true(l$diagnostics$numerical_ok)
  expect_equal(unname(l$par_low_up["log_Linf", c("lower", "upper")]), log(c(10, 100)))
  # Without explicit bounds, the setup of a refit from the estimates derives
  # other bounds: these are the bounds that the refits of 2.5.4 used.
  for (fit in list(z, l)) {
    args <- fit$recipe$args
    args$parameters[names(fit$opt$par)] <- as.list(fit$opt$par)
    setup <- ALSCL:::.acl_preflight(args, "acl")$setup
    upper <- unlist(setup$config$parameters.U[names(fit$opt$par)])
    expect_gt(max(abs(upper - fit$par_low_up[, "upper"])), .1)
    expect_equal(ALSCL:::.acl_with_bounds(args, ALSCL:::.acl_fit_bounds(fit))$parameters.U[names(fit$opt$par)],
                 as.list(fit$par_low_up[, "upper"]))
  }
})

test_that("self_test refits keep the bounds of the original fit with either choice of start", {
  skip_on_cran()
  for (name in c("init_Z", "Linf")) {
    fit <- audit_refit_case(name)$fit
    for (start in c("estimates", "original")) {
      st <- self_test(fit, nsim = 1, seed = 1, start = start, save_fits = TRUE)
      refit <- st$fits[[1]]
      expect_identical(bound_difference(refit, fit), 0)
      expect_true(st$replicates$numerical_ok)
      expect_identical(st$replicates$warnings, "")
      expect_lt(refit$max_abs_gradient, 1e-4)
    }
    # The audit case: the estimate no longer sticks at an upper bound of 1.
    if (name == "init_Z") expect_gt(exp(refit$opt$par[["log_init_Z"]]), 1.2)
    # Simulated bundles hold the bounds, so a direct refit has them too.
    one <- simulate_fit(fit, nsim = 1, seed = 2)$simulations[[1]]
    config <- one$x$fit_config$acl
    free <- names(fit$opt$par)
    expect_identical(config$parameters.L[free], as.list(fit$par_low_up[free, "lower"]))
    expect_identical(config$parameters.U[free], as.list(fit$par_low_up[free, "upper"]))
  }
})

test_that("profile_model at the estimate reproduces the source optimum on both scales", {
  skip_on_cran()
  for (name in c("init_Z", "Linf")) {
    fit <- audit_refit_case(name)$fit
    mu <- fit$opt$par[["mean_log_F"]]
    for (scale in c("internal", "natural")) {
      p <- profile_model(fit, "mean_log_F", if (scale == "internal") mu else exp(mu), scale = scale)
      expect_identical(bound_difference(p$fits[[1]], fit), 0)
      expect_lt(abs(p$grid$delta_nll), 1e-6)
      expect_true(p$grid$numerical_ok)
      free <- names(fit$opt$par)
      expect_identical(p$settings[[1]]$parameters.U[free], as.list(fit$par_low_up[free, "upper"]))
    }
  }
  # The audit numbers: 2.5.4 gave delta_nll = 9.416399 and a maximum gradient of 47.3.
  fit <- audit_refit_case("init_Z")$fit
  p <- profile_model(fit, "mean_log_F", fit$opt$par[["mean_log_F"]], scale = "internal")
  expect_equal(exp(p$fits[[1]]$opt$par[["log_init_Z"]]), exp(fit$opt$par[["log_init_Z"]]), tolerance = 1e-6)
  expect_lt(p$fits[[1]]$max_abs_gradient, 1e-6)
})

test_that("the profile interval of mean_log_R refits with the bounds of the original fit", {
  skip_on_cran()
  fit <- audit_refit_case("init_Z")$fit
  original <- profile_model
  profiles <- list()
  local_mocked_bindings(profile_model = function(...) {
    p <- original(...)
    profiles[[length(profiles) + 1L]] <<- p
    p
  })
  z <- extract_parameters(fit, mean_log_R_ci = "profile")
  expect_gt(length(profiles), 0L)
  for (p in profiles) {
    expect_identical(p$scale, "internal")
    for (g in p$fits) expect_identical(bound_difference(g, fit), 0)
  }
  points <- attr(z, "profile")
  expect_true(all(points$at_bound == ""))
  expect_true(all(points$numerical_ok))
})

test_that("refit_model keeps the bounds when only the starting values change", {
  skip_on_cran()
  for (name in c("init_Z", "Linf")) {
    fit <- audit_refit_case(name)$fit
    starts <- fit$recipe$args$parameters
    starts[names(fit$opt$par)] <- as.list(fit$opt$par)
    refit <- refit_model(fit, parameters = starts, silent = TRUE)
    expect_identical(bound_difference(refit, fit), 0)
    expect_lt(abs(refit$opt$objective - fit$opt$objective), 1e-6)
    expect_true(refit$diagnostics$numerical_ok)
    # The recipe of the refit reproduces it.
    again <- refit_model(refit, silent = TRUE)
    expect_identical(bound_difference(again, fit), 0)
    expect_equal(again$opt$objective, refit$opt$objective, tolerance = 1e-10)
  }
  fit <- audit_refit_case("init_Z")$fit
  # Without new starts the recipe is used as it is.
  plain <- refit_model(fit, silent = TRUE)
  expect_identical(plain$recipe$args$parameters.U, fit$recipe$args$parameters.U)
  expect_identical(bound_difference(plain, fit), 0)
  # Bounds given in the call still apply.
  starts <- fit$recipe$args$parameters
  starts$log_init_Z <- fit$opt$par[["log_init_Z"]]
  given <- refit_model(fit, parameters = starts, parameters.U = list(log_init_Z = log(3)), silent = TRUE)
  expect_equal(given$par_low_up["log_init_Z", "upper"], log(3))
  # A refit with other inputs derives the bounds from them, as a new fit does.
  low_M <- suppressWarnings(refit_model(fit, M = .2, silent = TRUE))
  expect_equal(low_M$par_low_up["log_init_Z", "upper"], 0)
})

test_that("bounds explicitly supplied to the original fit stay in every refit", {
  skip_on_cran()
  case <- audit_refit_case("init_Z")
  fit <- run_acl(case$x, parameters.U = list(log_init_Z = log(4)), silent = TRUE)
  expect_equal(fit$par_low_up["log_init_Z", "upper"], log(4))
  st <- self_test(fit, nsim = 1, seed = 1, start = "estimates", save_fits = TRUE)
  expect_identical(bound_difference(st$fits[[1]], fit), 0)
  p <- profile_model(fit, "mean_log_F", fit$opt$par[["mean_log_F"]], scale = "internal")
  expect_identical(bound_difference(p$fits[[1]], fit), 0)
  expect_lt(abs(p$grid$delta_nll), 1e-6)
})

test_that("saved fits and fits without a bound record give the same refit bounds", {
  skip_on_cran()
  fit <- audit_refit_case("init_Z")$fit
  path <- tempfile(fileext = ".rds")
  on.exit(unlink(path), add = TRUE)
  save_assessment(fit, path)
  saved <- read_assessment(path)
  expect_identical(saved$par_low_up, fit$par_low_up)
  p <- profile_model(saved, "mean_log_F", saved$opt$par[["mean_log_F"]], scale = "internal")
  expect_identical(bound_difference(p$fits[[1]], fit), 0)
  expect_lt(abs(p$grid$delta_nll), 1e-6)
  # A fit without par_low_up: the bounds come from the setup of its recipe.
  legacy <- saved
  legacy$par_low_up <- NULL
  expect_equal(ALSCL:::.acl_fit_bounds(legacy), ALSCL:::.acl_fit_bounds(fit))
  # A missing bound table must not lead to an empty profile and a spurious
  # open interval. Use the bounds recovered from the source recipe.
  interval <- function(x) {
    z <- extract_parameters(x, mean_log_R_ci = "profile")
    expect_gt(nrow(attr(z, "profile")), 1L)
    j <- z$parameter == "mean_log_R"
    c(z$conf_low[j], z$conf_high[j])
  }
  expect_equal(interval(legacy), interval(fit), tolerance = 1e-6)
  one <- simulate_fit(legacy, nsim = 1, seed = 2)$simulations[[1]]
  free <- names(fit$opt$par)
  expect_equal(one$x$fit_config$acl$parameters.U[free], as.list(fit$par_low_up[free, "upper"]))
})

test_that("retrospective peels use the bounds of the full model", {
  skip_on_cran()
  # Small fish whose default Linf bounds come from the survey index. In the
  # last two years the largest fish are more frequent, so the length at
  # which the summed index reaches 99 percent of its total, and with it the
  # lower bound of Linf, is larger for the full data than for the peels.
  pa <- initialize_params(species = "flatfish", nyear = 10, burn_in = 0, M = .2, Linf = 12,
                          len_mid = 1:20, len_border = c(-Inf, seq(1.5, 19.5, 1), Inf),
                          mat_L50 = 6, mat_L95 = 8, q_surv_L50 = 3, q_surv_L95 = 5, std_logN0 = .1)
  utils::capture.output(sm <- sim_data(sim_cal(pa), pa, output_dir = tempdir(), iter_range = 1))
  x <- YTF_example
  x$fit_args[c("M", "len_mid", "len_border", "sel_L50", "sel_L95")] <-
    list(pa$M, pa$len_mid, seq(1.5, 19.5, 1), 3, 5)
  x[c("data.CatL", "data.wgt", "data.mat")] <- simulation_to_tables(sm)
  big <- 12:20; last <- ncol(x$data.CatL) - 0:1
  x$data.CatL[big, last] <- x$data.CatL[big, last] * 200
  x$fit_config$acl$parameters$log_Linf <- NULL
  x$fit_config$acl$map$log_Linf <- NULL
  x$fit_config$acl$map[c("logit_log_F_a", "logit_log_F_y", "log_std_log_R")] <- list(factor(NA))
  # Without the bounds of the full fit, the peels would derive other bounds.
  args <- ALSCL:::.acl_resolved_args(x, "acl")
  lower <- function(a) ALSCL:::.acl_preflight(a, "acl")$setup$config$parameters.L$log_Linf
  peel <- args
  for (nm in c("data.CatL", "data.wgt", "data.mat")) peel[[nm]] <- args[[nm]][, seq_len(ncol(args[[nm]]) - 2L)]
  expect_gt(lower(args) - lower(peel), .05)
  # Record the bounds of every fit as its recipe is attached.
  original <- ALSCL:::.acl_attach_recipe
  bounds <- list()
  local_mocked_bindings(.acl_attach_recipe = function(result, model, args) {
    bounds[[length(bounds) + 1L]] <<- result$par_low_up
    original(result, model, args)
  })
  r <- suppressWarnings(retro_acl(x, nyear = 2, silent = TRUE))
  expect_length(bounds, 3L)
  for (b in bounds[-1L]) expect_identical(b[, c("lower", "upper")], bounds[[1L]][, c("lower", "upper")])
  expect_equal(bounds[[1L]]["log_Linf", "lower"], lower(args))
  expect_length(r$errors$Peel, 0L)
})

test_that("bounds derived from M are the same in every peel and hindcast fold", {
  skip_on_cran()
  x <- audit_refit_case("init_Z")$x
  # Record the bounds of every fit as its recipe is attached.
  original <- ALSCL:::.acl_attach_recipe
  bounds <- list()
  local_mocked_bindings(.acl_attach_recipe = function(result, model, args) {
    bounds[[length(bounds) + 1L]] <<- result$par_low_up
    original(result, model, args)
  })
  suppressWarnings(retro_acl(x, nyear = 2, silent = TRUE))
  expect_length(bounds, 3L)
  for (b in bounds) expect_equal(b["log_init_Z", "upper"], log(2.6))
  # Hindcast folds are fitted to their training data alone, and their bounds
  # come from those data; the bound from M in the first time step is kept.
  h <- suppressWarnings(hindcast_model(x, model = "acl", nfolds = 2, save_fits = TRUE))
  for (i in seq_along(h$fits)) {
    g <- h$fits[[i]]
    setup <- ALSCL:::.acl_preflight(h$settings[[i]], "acl")$setup
    free <- rownames(g$par_low_up)
    expect_equal(unname(g$par_low_up[, "upper"]), unname(unlist(setup$config$parameters.U[free])))
    expect_equal(g$par_low_up["log_init_Z", "upper"], log(2.6))
  }
})

test_that("ALSCL refits keep the bounds of the original fit", {
  skip_on_cran()
  x <- audit_refit_case("init_Z")$x
  fit <- run_alscl(x, silent = TRUE)
  skip_if_not(isTRUE(fit$diagnostics$numerical_ok), "the ALSCL original fit fails the convergence diagnostics")
  mu <- fit$opt$par[["mean_log_F"]]
  p <- profile_model(fit, "mean_log_F", exp(mu))
  expect_identical(bound_difference(p$fits[[1]], fit), 0)
  expect_lt(abs(p$grid$delta_nll), 1e-6)
  st <- self_test(fit, nsim = 1, seed = 1, start = "estimates", save_fits = TRUE)
  expect_identical(bound_difference(st$fits[[1]], fit), 0)
})

test_that("retrospective bounds preserve the ACL rule for starting Linf", {
  x <- fixture_frames()
  x$len_mid <- seq(5, 85, 10)
  x$len_border <- seq(10, 80, 10)
  x$data.CatL[3:9, -1] <- 1e-5
  x$map <- list(log_Linf = NULL)
  full <- .acl_preflight(x, "acl")$setup
  expect_equal(exp(full$parameters$log_Linf), 16.5)
  expect_equal(exp(full$config$parameters.U$log_Linf), 170)
  repeat_args <- .acl_retro_bounds(x, "acl")
  repeated <- .acl_preflight(repeat_args, "acl")$setup
  expect_identical(repeated$parameters$log_Linf, full$parameters$log_Linf)
  expect_identical(repeated$config$parameters.U$log_Linf, full$config$parameters.U$log_Linf)
  expect_identical(repeated$config$parameters.L$log_Linf, full$config$parameters.L$log_Linf)
})
