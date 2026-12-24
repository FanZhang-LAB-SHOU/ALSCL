test_that("a saved fit that failed the convergence diagnostics can still be profiled", {
  f <- fixture_frames()
  cfg <- create_parameters("acl")
  cfg$map["logit_log_R"] <- list(NULL)
  fit <- suppressWarnings(run_acl(c(f, list(parameters = cfg$parameters, map = cfg$map, silent = TRUE))))
  expect_false(fit$diagnostics$numerical_ok)
  grid <- fit$opt$par[["logit_log_R"]] + c(-0.5, 0.5)
  current <- suppressWarnings(profile_model(fit, "logit_log_R", grid, scale = "internal"))
  fit$recipe$versions$ALSCL <- "2.5.5"
  older <- suppressWarnings(profile_model(fit, "logit_log_R", grid, scale = "internal"))
  expect_identical(older$grid$objective, current$grid$objective)
  expect_false(older$reference_numerical_ok)
  fit$opt$objective <- fit$opt$objective + 0.01
  expect_error(profile_model(fit, "logit_log_R", grid, scale = "internal"), "did not reproduce")
})

test_that("one interval refits the original estimate of an older fit once", {
  x <- YTF_example
  tabs <- c("data.CatL", "data.wgt", "data.mat")
  x[tabs] <- lapply(x[tabs], function(t) t[, 1:9])
  fit <- run_acl(x, silent = TRUE)
  skip_if_not(isTRUE(fit$diagnostics$numerical_ok))
  current <- suppressWarnings(extract_parameters(fit, "internal", mean_log_R_ci = "profile"))
  checks <- 0L
  original <- .acl_profile_check_reference
  local_mocked_bindings(.acl_profile_check_reference = function(recipe, ...) {
    if (!identical(recipe$versions, .acl_profile_versions())) checks <<- checks + 1L
    original(recipe, ...)
  }, .package = "ALSCL")
  fit$recipe$versions$ALSCL <- "2.5.6"
  older <- suppressWarnings(extract_parameters(fit, "internal", mean_log_R_ci = "profile"))
  expect_identical(checks, 1L)
  expect_identical(attr(older, "profile"), attr(current, "profile"))
})

test_that("prediction captions use time labels and predicted error bars are dashed", {
  f <- fit_fixture("ACL")$result
  f$observations[, 4:5] <- NA_real_
  p <- plot_deviance(f, type = "F", se = TRUE)
  bars <- Filter(function(layer) inherits(layer$geom, "GeomErrorbar"), p$layers)
  expect_setequal(vapply(bars, function(b) b$aes_params$linetype, ""), c("solid", "22"))
  expect_equal(sum(vapply(bars, function(b) nrow(b$data), 1L)), nrow(p$data))
  f$year <- 2000 + (0:4) / 12
  f$growth_step <- 1 / 12
  p <- plot_deviance(f, type = "R", line_type = "blank")
  expect_identical(p$labels$caption, "Predictions start at 2000.25")
  p <- plot_deviance(f, type = "F", line_type = "blank")
  expect_identical(p$labels$caption, "Predictions start at 2000.17")
})

test_that("the profile search uses full standard errors at every point by default", {
  withr::local_options(list(ALSCL.profile_method = NULL, ALSCL.delta_method = "exact"))
  par <- c(mean_log_R = 5, logit_log_R = 0)
  cov <- diag(c(1, .04))
  dimnames(cov) <- list(names(par), names(par))
  fit <- list(opt = list(par = par, objective = 10), vcov = cov,
    year = 2000:2007, observations = matrix(1, 2L, 8L),
    convergence_code = 0L, max_abs_gradient = 0, pdHess = TRUE,
    bound_hit = FALSE, model_type = "ACL",
    par_low_up = cbind(lower = c(mean_log_R = -1000, logit_log_R = -20), upper = 1000))
  levels <- character()
  local_mocked_bindings(profile_model = function(fit, parameter, values, scale, ncores) {
    levels <<- c(levels, ALSCL:::.acl_se_level())
    list(grid = data.frame(internal_value = values, delta_nll = (values - 5)^2 / 2,
                           numerical_ok = TRUE, issues = "", error = NA))
  })
  z <- extract_parameters(fit, "internal", mean_log_R_ci = "profile")
  expect_identical(unique(levels), "full")
  expect_identical(attr(z, "profile_info")$method, "full")
})
