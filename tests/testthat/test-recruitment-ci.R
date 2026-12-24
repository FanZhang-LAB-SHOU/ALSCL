# Stored estimates suffice. No live TMB objective or recipe is needed.
recruitment_ci_fit <- function(model, n = 12L) {
  b <- c(mean_log_F = -1, mean_log_R = log(100), log_sigma_log_R = log(.2))
  if (model == "ACL") names(b)[3] <- "log_std_log_R"
  cov <- diag(c(.12, .08, .20)^2)
  dimnames(cov) <- list(names(b), names(b))
  fit <- list(opt = list(par = b, objective = 100), model_type = model, year = seq_len(n),
              observations = matrix(10, 2, n), vcov = cov[3:1, 3:1], F_structure = "year",
              pdHess = TRUE, max_abs_gradient = 1e-7, bound_hit = FALSE, convergence_code = 0L)
  fit$diagnostics <- ALSCL:::.acl_fit_diagnostics(fit)
  class(fit) <- c("alscl_fit", "list")
  fit
}

test_that("the t option changes only the limits of mean log recruitment", {
  for (model in c("ACL", "ALSCL")) for (n in c(8L, 12L, 20L)) {
    fit <- recruitment_ci_fit(model, n)
    fit$observations[2, 1] <- NA
    fit$observations[1, 2] <- 0
    a <- extract_parameters(fit, "internal", conf_level = .9)
    b <- extract_parameters(fit, "internal", conf_level = .9, mean_log_R_ci = "T")
    c <- extract_parameters(fit, conf_level = .9, mean_log_R_ci = "t")
    expect_identical(a, extract_parameters(fit, "internal", .9, "wald"))
    expect_identical(a[-2, ], b[-2, ])
    expect_identical(a$estimate, b$estimate)
    expect_identical(a$std_error, b$std_error)
    expect_equal(a$conf_high[2], log(100) + qnorm(.95) * .08)
    width <- qt(.95, n - 1) * sqrt(n / (n - 1)) * .08
    expected <- log(100) + c(-width, width)
    expect_equal(c(b$conf_low[2], b$conf_high[2]), expected)
    expect_equal(c(c$conf_low[2], c$conf_high[2]), exp(expected))
    expect_equal(c$std_error[2], 8)
    expect_equal(summary(fit)$parameters$conf_high[2], 100 * exp(qnorm(.975) * .08))
  }
})

test_that("ineligible fits do not silently return a Wald interval as a t interval", {
  fit <- recruitment_ci_fit("ALSCL")
  get_ci <- function(f) extract_parameters(f, mean_log_R_ci = "t")
  expect_error(extract_parameters(fit, mean_log_R_ci = "bad"), "mean_log_R_ci")
  x <- fit; x$opt$par <- x$opt$par[-2]
  expect_error(get_ci(x), "estimated mean_log_R")
  x <- fit; x$opt$par <- x$opt$par[-3]
  expect_error(get_ci(x), "estimated recruitment process SD")
  x <- fit; x$opt$par <- c(x$opt$par, logit_log_R = -1)
  expect_error(get_ci(x), "fixed recruitment correlation")
  x <- fit; x$restricted_random <- "dev_log_R"
  expect_error(get_ci(x), "unrestricted")
  x <- fit; x$diagnostics$numerical_ok <- FALSE
  expect_error(get_ci(x), "convergence diagnostics")
  x <- fit; x$observations[, 1] <- c(0, NA)
  expect_error(get_ci(x), "positive survey observation")
  x$observations <- NULL
  expect_error(get_ci(x), "positive survey observation")
  expect_error(get_ci(recruitment_ci_fit("ACL", 1L)), "two time steps")
})

test_that("resampled self-tests agree with the intervals from each stored refit", {
  skip_on_cran()
  args <- fit_fixture("ALSCL")$result$recipe$args
  args$parameters$log_sigma_log_R <- log(.4)
  source_fit <- do.call(run_alscl, args)
  x <- simulate_fit(source_fit, seed = 132, process = "resample")$simulations[[1]]$x
  mapping <- x$fit_config$alscl$map
  mapping$log_sigma_log_R <- NULL
  fit <- run_alscl(x, map = mapping, silent = TRUE)
  expect_true(fit$diagnostics$numerical_ok)
  expect_error(self_test(fit, mean_log_R_ci = "t"), "resample")
  st <- self_test(fit, nsim = 3, seed = 7, process = "resample", mean_log_R_ci = "t",
                  save_fits = TRUE)
  expect_identical(st$settings$mean_log_R_ci, "t")
  expect_output(print(st), "small-sample t")
  rows <- subset(st$parameters, parameter == "mean_log_R")
  expect_true(any(rows$numerical_ok))
  expect_true(all(is.na(rows$covered[!rows$numerical_ok])))
  for (id in rows$replicate[rows$numerical_ok]) {
    b <- extract_parameters(st$fits[[id]], mean_log_R_ci = "t")
    for (key in c("estimate", "std_error", "conf_low", "conf_high"))
      expect_equal(rows[[key]][rows$replicate == id], b[[key]][b$parameter == "mean_log_R"])
  }
  expect_equal(st$parameter_summary$coverage[st$parameter_summary$parameter == "mean_log_R"],
               mean(rows$covered[rows$numerical_ok]))
})
