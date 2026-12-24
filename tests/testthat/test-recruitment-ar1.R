# Known log-scale studentized errors from 200 passing refits and one
# numerical failure. The failure would change the rank if counted.
ar1_calibration_fixture <- function(fit, rho, multiplier) {
  n <- 201L
  ids <- paste0("sim_", seq_len(n))
  ok <- seq_len(n) < n
  estimate <- exp(log(100) + seq_len(n) / 1000)
  se <- estimate / (10 * multiplier)
  x <- data.frame(replicate = ids, parameter = "mean_log_R", numerical_ok = ok,
                  estimate = estimate, truth = 100, std_error = se)
  x$std_error[n] <- NA_real_
  r <- x
  r$parameter <- "logit_log_R"
  r$truth <- rho
  structure(list(parameters = rbind(x, r),
    replicates = data.frame(replicate = ids, numerical_ok = ok),
    settings = list(nsim = n, process = "resample", start = "original", nstarts = 1L,
                    preserve_missing = TRUE, recruitment_rho = rho),
    simulation = list(recruitment_design = ALSCL:::.acl_recruitment_design(fit),
                      recruitment_rho = rho, source_implementation = fit$recipe$implementation)),
    class = c("alscl_self_test", "list"))
}

ar1_example <- function() {
  args <- fit_fixture("ALSCL")$result$recipe$args
  args$parameters$log_sigma_log_R <- log(.4)
  args$parameters$logit_log_R <- qlogis(.3)
  source_fit <- do.call(run_alscl, args)
  x <- simulate_fit(source_fit, seed = 132, process = "resample")$simulations[[1]]$x
  cfg <- x$fit_config$alscl
  cfg$map$log_sigma_log_R <- cfg$map$logit_log_R <- NULL
  for (nm in grep("^logit_", names(cfg$parameters), value = TRUE))
    cfg$parameters[[nm]] <- qlogis((1 + plogis(cfg$parameters[[nm]])) / 2)
  cfg$structure <- list(correlation_range = "symmetric")
  x$fit_config$alscl <- cfg
  fit <- run_alscl(x, silent = TRUE)
  fit$obj <- NULL
  fit
}

test_that("profile grids and recruitment intervals verify an archived objective in both directions", {
  skip_on_cran()
  fit <- ar1_example()
  args <- fit$recipe$args
  mu <- fit$opt$par[["mean_log_R"]]
  # Exclude the centre from the requested grid. A check of the returned
  # points alone would miss a shift that raises all profile objectives.
  grid <- function(x) profile_model(x, "mean_log_R", mu + .1, "internal")
  interval <- function(x) extract_parameters(x, mean_log_R_ci = "profile")
  archive <- function(M) {
    path <- tempfile(fileext = ".rds")
    on.exit(unlink(path))
    fit$recipe <- NULL
    args$M <- M
    save_assessment(fit, path, x = args)
    read_assessment(path)
  }
  expect_equal(grid(archive(.2))$grid$delta_nll, grid(fit)$grid$delta_nll, tolerance = 1e-8)
  for (M in c(.22, .4)) {
    old <- archive(M)
    expect_error(grid(old), "did not reproduce the objective of the original fit")
    expect_error(interval(old), "did not reproduce the objective of the original fit")
  }
  # A changed implementation requires the same check even without a
  # user-supplied recipe. A compatible refit can still be profiled.
  changed <- fit
  changed$recipe$implementation$model_sources[1] <- "old"
  expect_equal(grid(changed)$grid$delta_nll, grid(fit)$grid$delta_nll, tolerance = 1e-8)
  changed$opt$objective <- changed$opt$objective + .01
  expect_error(grid(changed), "did not reproduce the objective of the original fit")
  expect_error(interval(changed), "did not reproduce the objective of the original fit")

  # A preliminary grid can use just the Hessian. Verification of an
  # uncertain reference still needs the full diagnostics, even on error.
  observed <- character()
  batch <- ALSCL:::.acl_batch_fit
  local_mocked_bindings(.acl_batch_fit = function(args, model) {
    observed <<- c(observed, ALSCL:::.acl_se_level())
    batch(args, model)
  })
  withr::local_options(list(ALSCL.se_level = "hessian"))
  expect_error(grid(changed), "did not reproduce the objective of the original fit")
  expect_identical(observed, "full")
  expect_identical(ALSCL:::.acl_se_level(), "hessian")
})

test_that("natural correlations at either optimizer bound map back exactly", {
  skip_on_cran()
  args <- ar1_example()$recipe$args
  limits <- c(-3, 3)
  args$parameters.L$logit_log_R <- limits[1L]
  args$parameters.U$logit_log_R <- limits[2L]
  args$parameters.L$mean_log_R <- log(10)
  fit <- do.call(run_alscl, args)
  rho <- 2 * plogis(limits) - 1
  natural <- profile_model(fit, "logit_log_R", rho)
  internal <- profile_model(fit, "logit_log_R", limits, "internal")
  expect_identical(natural$grid$internal_value, limits)
  expect_true(all(is.finite(natural$grid$delta_nll)))
  expect_equal(natural$grid$delta_nll, internal$grid$delta_nll, tolerance = 1e-10)
  inside <- profile_model(fit, "logit_log_R", rho[2L] - .Machine$double.eps)
  expect_lte(inside$grid$internal_value, limits[2L])
  expect_identical(profile_model(fit, "mean_log_R", 10)$grid$internal_value, log(10))
  for (side in c(1, 2)) {
    outside <- sign(limits[side]) * .Machine$double.eps
    expect_error(profile_model(fit, "logit_log_R", rho[side] + outside), "optimizer bounds")
    expect_error(profile_model(fit, "logit_log_R", limits[side] + 4 * outside, "internal"),
                 "optimizer bounds")
  }
})

test_that("the bootstrap interval accepts equivalent settings but detects a changed starting value or model", {
  skip_on_cran()
  fit <- ar1_example()
  calibration <- ar1_calibration_fixture(fit, .3, 1)
  check <- function(f) extract_parameters(f, "internal", mean_log_R_ci = "bootstrap",
                                           calibration = calibration)
  args <- fit$recipe$args
  args$F_structure <- "group_year"
  args$structure$correlation_range <- "Symmetric"
  args$parameters <- rev(args$parameters)
  args$map <- rev(args$map)
  args$nstarts <- 1L
  same <- do.call(run_alscl, args)
  expect_identical(same$opt$par, fit$opt$par)
  expect_identical(same$vcov, fit$vcov)
  expect_identical(check(same), check(fit))
  # A calibration saved with the earlier raw settings is also reusable.
  raw <- calibration$simulation$recruitment_design$settings
  raw$F_structure <- c("group_year", "year")
  raw$map <- args$map
  raw$parameters <- rev(raw$parameters)
  raw$structure <- args$structure
  raw$nstarts <- 1L
  calibration$simulation$recruitment_design$settings <- raw
  expect_identical(check(same), check(fit))
  different <- same
  different$recipe$args$parameters$log_vbk <- log(.25)
  expect_error(check(different), "fixed values for log_vbk")
  for (key in c("parameters", "F_structure", "structure", "map")) {
    different <- same
    if (key == "parameters") different$recipe$args$parameters$mean_log_R <- 4
    if (key == "F_structure") different$recipe$args$F_structure <- "year"
    if (key == "structure") different$recipe$args$structure$correlation_range <- "positive"
    if (key == "map") different$recipe$args$map$logit_log_R <- factor(NA)
    expect_error(check(different), "survey design")
  }
})

test_that("the bootstrap interval uses separate ranks, original scale and a Wald floor", {
  skip_on_cran()
  f <- ar1_example()
  a <- ar1_calibration_fixture(f, .2, .8)
  b <- ar1_calibration_fixture(f, .6, 1.6)
  w <- extract_parameters(f, "internal")
  z <- extract_parameters(f, "internal", mean_log_R_ci = "Bootstrap", calibration = list(a, b))
  expect_equal(attr(z, "calibration")$passed, c(200L, 200L))
  expect_equal(attr(z, "calibration")$rank, c(191L, 191L))
  expect_equal(attr(z, "calibration")$critical, c(.8, 1.6) * 1.91)
  expect_equal(attr(z, "critical_value"), 1.6 * 1.91)
  id <- z$parameter == "mean_log_R"
  expect_identical(w$estimate, z$estimate)
  expect_identical(w$std_error, z$std_error)
  expect_identical(w$conf_low[!id], z$conf_low[!id])
  expect_identical(w$conf_high[!id], z$conf_high[!id])
  expect_equal(z$conf_high[id], z$estimate[id] + 1.6 * 1.91 * z$std_error[id])
  natural <- extract_parameters(f, mean_log_R_ci = "bootstrap", calibration = list(b, a))
  expect_equal(natural$conf_low[id], exp(z$conf_low[id]))
  expect_equal(natural$conf_high[id], exp(z$conf_high[id]))
  expect_equal(extract_parameters(f, "internal", .95, "bootstrap", a)$conf_low, w$conf_low)
  expect_equal(attr(extract_parameters(f, "internal", .9, "bootstrap", b), "critical_value"),
               1.6 * 1.81)
  expect_error(extract_parameters(f, "internal", .999, "bootstrap", b), "Too few passing")
  expect_error(extract_parameters(f, calibration = a), "bootstrap")
  expect_error(extract_parameters(f, mean_log_R_ci = "bootstrap"), "Supply calibration")
  expect_error(extract_parameters(f, mean_log_R_ci = "t"), "fixed recruitment")
  expect_error(self_test(f, process = "resample", start = "estimates", recruitment_rho = .4),
               "original")
})

test_that("self-test refits with incompatible inputs or invalid passing records is rejected", {
  skip_on_cran()
  f <- ar1_example()
  a <- ar1_calibration_fixture(f, .5, 1)
  check <- function(x) extract_parameters(f, mean_log_R_ci = "bootstrap", calibration = x)
  x <- a; x$settings$process <- "conditional"
  expect_error(check(x), "resample")
  x <- a; x$settings$nstarts <- 2L
  expect_error(check(x), "nstarts")
  x <- a; x$simulation$recruitment_design$mask[1, 2] <- FALSE
  expect_error(check(x), "survey design")
  x <- a; x$simulation$recruitment_design$settings$M <- 1
  expect_error(check(x), "survey design")
  x <- a; x$parameters$std_error[1] <- Inf
  expect_error(check(x), "standard errors")
  x <- a; x$simulation$recruitment_rho <- .6
  expect_error(check(x), "correlation")
  x <- a; x$replicates$numerical_ok[1] <- FALSE
  expect_error(check(x), "incomplete or inconsistent")
  x <- a; x$parameters$replicate[1] <- "sim_2"
  expect_error(check(x), "incomplete or inconsistent")
  f$diagnostics$numerical_ok <- FALSE
  expect_error(check(a), "convergence diagnostics")
})

test_that("generating rho affects the process and true values without leaking into the refits", {
  skip_on_cran()
  f <- ar1_example()
  simulate <- function(r) simulate_fit(f, seed = 5, process = "resample", recruitment_rho = r)
  for (r in list(NA_real_, NaN, Inf, -1, 1, c(.5, .7), "0.4", matrix(.2)))
    expect_error(simulate(r), "recruitment_rho")
  expect_error(simulate_fit(f, recruitment_rho = .2), "resample")
  expect_error(simulate_fit(fit_fixture("ACL")$result, process = "resample", recruitment_rho = .3),
               "estimated logit_log_R")
  low <- simulate(-.3)$simulations[[1]]
  high <- simulate(.55)$simulations[[1]]
  expect_equal(low$truth$parameters$logit_log_R, qlogis(.35))
  expect_equal(high$truth$parameters$logit_log_R, qlogis(.775))
  expect_identical(low$x$fit_config, high$x$fit_config)
  expect_identical(low$x$fit_config$alscl$parameters$logit_log_R, f$recipe$args$parameters$logit_log_R)
  expect_identical(low$truth$random_effects$dev_log_F, high$truth$random_effects$dev_log_F)
  expect_false(isTRUE(all.equal(low$truth$random_effects$dev_log_R, high$truth$random_effects$dev_log_R)))
  st <- self_test(f, nsim = 6, seed = 41, process = "resample", recruitment_rho = .55,
                  quantities = "Rec", save_fits = TRUE)
  expect_true(all(abs(st$parameters$truth[st$parameters$parameter == "logit_log_R"] - .55) < 1e-12))
  expect_true(st$screen$n_passed >= 3L)
  for (i in which(st$replicates$numerical_ok))
    expect_true("logit_log_R" %in% names(st$fits[[i]]$opt$par))
  expect_error(extract_parameters(f, "internal", .95, "bootstrap", st), "Too few passing")
  expect_warning(res <- extract_parameters(f, "internal", .5, "bootstrap", st), "tail stability")
  expect_equal(attr(res, "calibration")$passed, st$screen$n_passed)
})

test_that("the profile cutoff reproduces the t interval for independent normal values", {
  set.seed(7)
  for (n in c(5L, 12L, 30L)) {
    y <- rnorm(n, 2, .4)
    q <- qt(.975, n - 1)
    ends <- mean(y) + c(-1, 1) * q * sd(y) / sqrt(n)
    # Likelihood ratio of the mean with the SD profiled out.
    lr <- n * log(1 + n * (mean(y) - ends)^2 / sum((y - mean(y))^2))
    expect_equal(sqrt(lr), rep(ALSCL:::.acl_recruitment_profile_cutoff(n, .95), 2))
  }
  expect_equal(ALSCL:::.acl_recruitment_profile_cutoff(1e6, .95), qnorm(.975), tolerance = 1e-5)
})

test_that("the profile interval inverts the profile and reports open sides", {
  skip_on_cran()
  f <- ar1_example()
  mu <- f$opt$par[["mean_log_R"]]; se <- sqrt(f$vcov["mean_log_R", "mean_log_R"])
  shape <- "quadratic"
  local_mocked_bindings(profile_model = function(fit, parameter, values, scale, ncores) {
    d <- (values - mu)^2 / (2 * se^2)
    if (shape == "flat") d <- pmin(d, 1)
    if (shape == "skew") d <- ifelse(values > mu, d / 4, d)
    list(grid = data.frame(internal_value = values, delta_nll = d, numerical_ok = TRUE, error = NA))
  })
  n <- length(f$year); cut <- ALSCL:::.acl_recruitment_profile_cutoff(n, .95)
  z <- extract_parameters(f, "internal", mean_log_R_ci = "profile")
  id <- z$parameter == "mean_log_R"
  expect_equal(c(z$conf_low[id], z$conf_high[id]), mu + c(-1, 1) * cut * se, tolerance = 1e-6)
  expect_equal(attr(z, "cutoff"), cut)
  w <- extract_parameters(f, "internal")
  for (nm in names(w)) expect_identical(w[[nm]][!id], z[[nm]][!id])
  expect_identical(w$std_error, z$std_error)
  expect_identical(w$estimate, z$estimate)
  shape <- "skew"
  z <- extract_parameters(f, mean_log_R_ci = "profile")
  expect_equal(log(c(z$conf_low[id], z$conf_high[id])), mu + c(-1, 2) * cut * se, tolerance = 1e-6)
  shape <- "flat"
  expect_warning(z <- extract_parameters(f, mean_log_R_ci = "profile"), "lower and upper side")
  expect_identical(c(z$conf_low[id], z$conf_high[id]), c(0, Inf))
  expect_error(extract_parameters(f, mean_log_R_ci = "profile", calibration = list()),
               "calibration requires")
})

test_that("the profile interval of a fit with estimated correlation matches refits at its ends", {
  skip_on_cran()
  f <- ar1_example()
  z <- extract_parameters(f, "internal", mean_log_R_ci = "profile")
  id <- z$parameter == "mean_log_R"
  ends <- c(z$conf_low[id], z$conf_high[id])
  p <- profile_model(f, "mean_log_R", ends, scale = "internal")
  expect_equal(sqrt(2 * p$grid$delta_nll), rep(attr(z, "cutoff"), 2), tolerance = 1e-3)
  expect_true(all(p$grid$numerical_ok))
  expect_true(all(diff(attr(z, "profile")$r) < 0))
})

test_that("adding a prediction period leaves the profile interval of a five-year survey intact", {
  skip_on_cran()
  observed <- ar1_example()
  args <- observed$recipe$args
  for (name in c("data.CatL", "data.wgt", "data.mat")) {
    d <- args[[name]]
    for (i in seq_len(5L))
      d[[as.character(max(observed$year) + i)]] <-
        if (name == "data.CatL") rep(NA_real_, nrow(d)) else d[[ncol(d)]]
    args[[name]] <- d
  }
  extended <- do.call(run_alscl, args)
  expect_equal(extended$opt$objective, observed$opt$objective, tolerance = 1e-6)
  interval <- function(fit) {
    z <- extract_parameters(fit, "internal", mean_log_R_ci = "profile")
    expect_identical(attr(z, "profile_n"), 5L)
    expect_identical(attr(z, "profile_endpoints")$status, c("verified", "verified"))
    i <- z$parameter == "mean_log_R"
    c(z$conf_low[i], z$conf_high[i])
  }
  expect_equal(interval(observed), interval(extended), tolerance = 1e-6)
})

test_that("a profile refit stuck at a local optimum does not shrink the interval", {
  skip_on_cran()
  f <- ar1_example()
  mu <- f$opt$par[["mean_log_R"]]; se <- sqrt(f$vcov["mean_log_R", "mean_log_R"])
  local_mocked_bindings(profile_model = function(fit, parameter, values, scale, ncores) {
    d <- (values - mu)^2 / (2 * se^2)
    # The refit 2 SE below the estimate reports a local optimum.
    d[abs(values - (mu - 2 * se)) < 1e-9] <- 5
    list(grid = data.frame(internal_value = values, delta_nll = d, numerical_ok = TRUE, error = NA))
  })
  cut <- ALSCL:::.acl_recruitment_profile_cutoff(length(f$year), .95)
  expect_warning(z <- extract_parameters(f, "internal", mean_log_R_ci = "profile"), "higher objective")
  id <- z$parameter == "mean_log_R"
  expect_equal(z$conf_low[id], mu - cut * se, tolerance = 1e-6)
})

test_that("the profile warning names a parameter at an optimizer bound at an endpoint", {
  skip_on_cran()
  f <- ar1_example()
  mu <- f$opt$par[["mean_log_R"]]; se <- sqrt(f$vcov["mean_log_R", "mean_log_R"])
  sd_name <- grep("^log_(std|sigma)_log_R$", names(f$opt$par), value = TRUE)
  local_mocked_bindings(profile_model = function(fit, parameter, values, scale, ncores) {
    d <- (values - mu)^2 / (2 * se^2)
    far <- abs(values - mu) > se
    fits <- lapply(far, function(x) {
      pl <- f$par_low_up
      if (x) pl[sd_name, "estimate"] <- pl[sd_name, "upper"]
      list(par_low_up = pl, pdHess = TRUE,
           diagnostics = list(stationary = TRUE, covariance_ok = TRUE, report_ok = TRUE,
                              natural_boundary = FALSE, at_limit = FALSE))
    })
    list(grid = data.frame(internal_value = values, delta_nll = d, numerical_ok = !far, error = NA),
         fits = fits)
  })
  expect_warning(z <- extract_parameters(f, "internal", mean_log_R_ci = "profile"),
                 paste0(sd_name, " at an optimizer bound"))
  p <- attr(z, "profile")
  expect_identical(attr(z, "profile_endpoints")$status, rep("nuisance_bound", 2L))
  expect_true(is.finite(z$conf_low[1]) && is.finite(z$conf_high[1]))
  expect_true(all(p$at_bound[abs(p$value - mu) > se] == sd_name))
  expect_true(all(p$at_bound[abs(p$value - mu) <= se] == ""))
})

test_that("small reversals and unverified profile endpoints are handled explicitly", {
  # An exact quadratic with a tiny reversal in the outer tail, then a
  # failed refit with an inflated objective just inside the true endpoint.
  par <- c(mean_log_R = 5, logit_log_R = 0)
  cov <- diag(c(1, .04))
  dimnames(cov) <- list(names(par), names(par))
  fit <- list(opt = list(par = par, objective = 10), vcov = cov,
    year = 2000:2011, convergence_code = 0L, max_abs_gradient = 0,
    pdHess = TRUE, bound_hit = FALSE, model_type = "ACL",
    par_low_up = cbind(lower = c(mean_log_R = -20, logit_log_R = -20), upper = 20))
  shape <- "jitter"
  local_mocked_bindings(profile_model = function(fit, parameter, values, scale, ncores) {
    v <- abs(values - 5)
    d <- v^2 / 2
    if (shape == "jitter") d[v == 4] <- 9 / 2 - 1e-7
    bad <- shape == "jump" & values - 5 >= 1.9
    d[bad] <- d[bad] + 100
    list(grid = data.frame(internal_value = values, delta_nll = d,
                           numerical_ok = !bad, error = NA))
  })
  ci <- function() extract_parameters(fit, "internal", mean_log_R_ci = "profile")
  expect_no_warning(z <- ci())
  expect_equal(c(z$conf_low[1L], z$conf_high[1L]), 5 + c(-1, 1) * attr(z, "cutoff"),
               tolerance = 1e-6)
  shape <- "jump"
  expect_warning(ci(), "did not confirm the cutoff at the upper endpoint")
  fit$par_low_up <- NULL
  expect_error(ci(), "Original optimizer bounds are unavailable")
})

test_that("confidence levels immediately below one keep finite critical values", {
  level <- 1 - .Machine$double.eps / 2
  expect_true(is.finite(ALSCL:::.acl_recruitment_profile_cutoff(12L, level)))
  expect_true(is.finite(ALSCL:::.acl_conf_level(level)))
})

profile_connection_open <- function(con) tryCatch(isOpen(con), error = function(e) FALSE)

test_that("one interval reuses a socket cluster and preserves every profile point", {
  skip_on_cran()
  withr::local_options(list(ALSCL.profile_method = "auto", ALSCL.delta_method = "exact"))
  fit <- ar1_example()
  start <- ALSCL:::.acl_start_fit_workers
  launches <- 0L
  pids <- list()
  levels <- list()
  cluster <- NULL
  apply_batch <- ALSCL:::.acl_batch_apply
  local_mocked_bindings(
    .acl_start_fit_workers = function(...) {
      launches <<- launches + 1L
      cluster <<- start(...)
    },
    .acl_batch_apply = function(settings, model, ncores, .pool = NULL) {
      ans <- apply_batch(settings, model, ncores, .pool = .pool)
      if (!is.null(.pool) && length(settings) > 1L) {
        levels[[length(levels) + 1L]] <<- vapply(ans, function(x)
          identical(x$fit$sd_info$level, "hessian"), logical(1))
        pids[[length(pids) + 1L]] <<- unique(vapply(ans, `[[`, integer(1), "pid"))
      }
      ans
    })
  serial <- extract_parameters(fit, "internal", mean_log_R_ci = "profile")
  expect_identical(launches, 0L)
  pooled <- extract_parameters(fit, "internal", mean_log_R_ci = "profile", ncores = 2)
  expect_identical(pooled, serial)
  expect_identical(launches, 1L)
  expect_true(all(levels[[1L]]))
  expect_false(any(levels[[length(levels)]]))
  expect_true(all(attr(pooled, "profile_endpoints")$internal_value %in%
                    attr(pooled, "profile_info")$full_values))
  expect_gt(length(pids), 1L)
  expect_length(unique(unlist(pids)), 2L)
  expect_false(Sys.getpid() %in% unlist(pids))
  expect_true(all(vapply(cluster, function(node) !profile_connection_open(node$con), logical(1))))
})

test_that("an error or interrupt closes the profile workers and restores the session", {
  skip_on_cran()
  fit <- ar1_example()
  framework <- getOption("ALSCL.framework")
  cluster <- NULL
  local_mocked_bindings(.acl_batch_apply = function(settings, model, ncores, .pool = NULL) {
    .pool$cl <- parallel::makePSOCKcluster(2L)
    cluster <<- .pool$cl
    if (interrupt) signalCondition(structure(list(message = "interrupted"),
                                              class = c("interrupt", "condition")))
    stop("profile worker failure")
  })
  call <- function() extract_parameters(fit, mean_log_R_ci = "profile", ncores = 2)
  for (interrupt in c(FALSE, TRUE)) {
    if (interrupt) {
      expect_true(tryCatch(call(), interrupt = function(e) TRUE))
    } else {
      expect_error(call(), "profile worker failure")
    }
    expect_length(cluster, 2L)
    expect_true(all(vapply(cluster, function(node) !profile_connection_open(node$con), logical(1))))
    expect_identical(getOption("ALSCL.framework"), framework)
  }
})
