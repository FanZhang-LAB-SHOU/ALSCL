# Rscript scripts/summarize-recruitment-ar1.R HOLDOUT CALIBRATION OUT [--profile]
# The same calibration pair is used for every survey with the same design.
# Generating values of held-out surveys are used only to score the intervals.
# --profile also computes both endpoints and an independent likelihood ratio
# at the true mean for each passing fit. This requires many additional refits.
# Use holdouts and calibrations generated with the current checkout.
source("scripts/validate-recruitment-ar1.R")

# Each survey contributes at most once to each proportion. Keep the cutoff
# test at the true mean separate from the two endpoint searches: one can
# succeed even when the other fails.
ar_profile <- function(fit, n, truth) {
  z <- data.frame(lr_delta_nll = NA_real_, lr_ok = FALSE, lr_hit = NA, lr_note = "",
    lower_status = "", upper_status = "", profile_lower = NA_real_, profile_upper = NA_real_,
    profile_hit = NA, profile_note = "")
  if (!isTRUE(fit$diagnostics$numerical_ok)) return(z)
  # Keep errors and warnings with the affected survey. An error during
  # bootstrap calibration is outside this handler and stops the analysis.
  evaluate <- function(expr) {
    notes <- character()
    value <- tryCatch(withCallingHandlers(expr, warning = function(w) {
      notes <<- c(notes, conditionMessage(w))
      invokeRestart("muffleWarning")
    }), error = function(e) {
      notes <<- c(notes, conditionMessage(e))
      NULL
    })
    list(value = value, notes = notes)
  }
  refit <- evaluate(profile_model(fit, "mean_log_R", truth, scale = "internal")$grid)
  g <- refit$value
  z$lr_note <- paste(Filter(nzchar, c(refit$notes, g$error, g$warnings, g$issues)), collapse = " / ")
  if (!is.null(g) && is.finite(g$delta_nll)) {
    z$lr_delta_nll <- g$delta_nll
    z$lr_ok <- isTRUE(g$numerical_ok) && g$delta_nll >= -1e-6
    cutoff <- ALSCL:::.acl_recruitment_profile_cutoff(n, .95)
    z$lr_hit <- sqrt(max(0, 2 * g$delta_nll)) <= cutoff
  }
  interval <- evaluate(extract_parameters(fit, "internal", mean_log_R_ci = "profile"))
  z$profile_note <- paste(interval$notes, collapse = " / ")
  if (is.null(interval$value)) {
    z$lower_status <- z$upper_status <- "error"
    return(z)
  }
  p <- interval$value
  ends <- attr(p, "profile_endpoints")
  stopifnot(attr(p, "profile_n") == n, identical(ends$side, c("lower", "upper")))
  z$lower_status <- ends$status[1L]
  z$upper_status <- ends$status[2L]
  z$profile_lower <- p$conf_low[p$parameter == "mean_log_R"]
  z$profile_upper <- p$conf_high[p$parameter == "mean_log_R"]
  if (all(ends$status == "verified")) {
    stopifnot(all(ends$numerical_ok), is.finite(z$profile_lower), is.finite(z$profile_upper),
              z$profile_lower <= z$profile_upper)
    z$profile_hit <- z$profile_lower <= truth && truth <= z$profile_upper
  }
  z
}

ar_compare <- function(record, runs, profile = FALSE) {
  f <- record$fit
  task <- record$task
  ok <- isTRUE(f$diagnostics$numerical_ok)
  row <- data.frame(task, ok = ok, algorithm = if (task$model == "ACL") "original" else f$algorithm,
    issue = paste(f$diagnostics$issues, collapse = " / "), warning = record$warning,
    rho_est = NA_real_, rho_lower = NA_real_, rho_upper = NA_real_, rho_hit = NA,
    sigma = NA_real_, error = NA_real_, estimate = NA_real_, se = NA_real_,
    wald = NA, bootstrap = NA, low_only = NA, lower = NA_real_, upper = NA_real_,
    wald_width = NA_real_, bootstrap_width = NA_real_, critical = NA_real_)
  truth <- log(300)
  if (!ok) return(if (profile) cbind(row, ar_profile(f, task$n, truth)) else row)
  tab <- extract_parameters(f, scale = "internal", mean_log_R_ci = "bootstrap", calibration = runs)
  crit <- attr(tab, "critical_value")
  low <- max(qnorm(.975), attr(tab, "calibration")$critical[1L])
  a <- tab[tab$parameter == "mean_log_R", ]
  q <- tab[tab$parameter == "logit_log_R", ]
  rho <- function(v) if (task$range == "symmetric") 2 * plogis(v) - 1 else plogis(v)
  row$rho_est <- rho(q$estimate)
  row$rho_lower <- rho(q$conf_low)
  row$rho_upper <- rho(q$conf_high)
  row$estimate <- a$estimate
  row$se <- a$std_error
  row$lower <- a$conf_low
  row$upper <- a$conf_high
  row$critical <- crit
  row$sigma <- exp(f$opt$par[[if (task$model == "ACL") "log_std_log_R" else "log_sigma_log_R"]])
  if (task$verify) {
    before <- extract_parameters(f, "internal")
    other <- tab$parameter != "mean_log_R"
    stopifnot(identical(before$estimate, tab$estimate), identical(before$std_error, tab$std_error),
              identical(before$conf_low[other], tab$conf_low[other]),
              identical(before$conf_high[other], tab$conf_high[other]))
  }
  stopifnot(is.finite(crit), is.finite(row$se), row$se > 0,
            abs(row$estimate - row$lower - crit * row$se) < 1e-10,
            abs(row$upper - row$estimate - crit * row$se) < 1e-10)
  row$error <- row$estimate - truth
  row$wald <- abs(row$error) <= qnorm(.975) * row$se
  row$low_only <- abs(row$error) <= low * row$se
  row$bootstrap <- row$lower <= truth && truth <= row$upper
  row$wald_width <- 2 * qnorm(.975) * row$se
  row$bootstrap_width <- row$upper - row$lower
  row$rho_hit <- row$rho_lower <= task$rho && row$rho_upper >= task$rho
  if (profile) cbind(row, ar_profile(f, task$n, truth)) else row
}

ar_profile_summary <- function(b) {
  status <- c(b$lower_status, b$upper_status)
  endpoints <- b$profile_hit[!is.na(b$profile_hit)]
  lr <- b$lr_hit[b$lr_ok]
  # The historical analysis scored all finite likelihood ratios, including
  # refits that failed the convergence diagnostics. Keep this comparison explicitly
  # labelled, alongside the estimate restricted to passing refits.
  finite <- b$lr_hit[!is.na(b$lr_hit)]
  both <- b$lr_ok & !is.na(b$profile_hit)
  rate <- function(x) if (length(x)) mean(x) else NA_real_
  data.frame(profile_n = length(endpoints), profile_excluded = nrow(b) - length(endpoints),
    profile_hits = sum(endpoints), profile_coverage = rate(endpoints),
    profile_mcse = sd(endpoints) / sqrt(length(endpoints)),
    open_endpoints = sum(status %in% c("parameter_bound", "search_limit")),
    nuisance_bound_endpoints = sum(status == "nuisance_bound"),
    unresolved_endpoints = sum(status %in% c("unverified", "refit_failed")),
    profile_errors = sum(b$lower_status == "error"),
    lr_n = length(lr), lr_failed = nrow(b) - length(lr),
    lr_hits = sum(lr), lr_coverage = rate(lr), lr_mcse = sd(lr) / sqrt(length(lr)),
    lr_finite_n = length(finite), lr_finite_hits = sum(finite), lr_finite_coverage = rate(finite),
    paired_n = sum(both), disagreements = sum(b$profile_hit[both] != b$lr_hit[both]))
}

ar_summary <- function(d) {
  b <- d[d$ok, ]
  stopifnot(length(unique(b$critical)) <= 1L, all(b$wald <= b$bootstrap),
            !anyNA(b$rho_hit), all(is.na(d$bootstrap[!d$ok])))
  z <- data.frame(d[1, c("id", "model", "n", "range", "rho")],
    attempts = nrow(d), passed = nrow(b), failed = sum(!d$ok), pass_rate = mean(d$ok),
    rho_mean = mean(b$rho_est), rho_wald = mean(b$rho_hit), process_sd = mean(b$sigma),
    bias = mean(b$error), empirical_sd = sd(b$error), mean_se = mean(b$se),
    wald_hits = sum(b$wald), calibrated_hits = sum(b$bootstrap), wald = mean(b$wald),
    low_only = mean(b$low_only), calibrated = mean(b$bootstrap),
    calibrated_mcse = sd(b$bootstrap) / sqrt(nrow(b)),
    gain = mean(b$bootstrap - b$wald), gain_mcse = sd(b$bootstrap - b$wald) / sqrt(nrow(b)),
    pass_and_cover = sum(b$bootstrap) / nrow(d), critical = b$critical[1],
    wald_width = mean(b$wald_width), calibrated_width = mean(b$bootstrap_width))
  if (!nrow(b)) z[is.na(z)] <- NA_real_
  if ("profile_hit" %in% names(b)) cbind(z, ar_profile_summary(b)) else z
}

ar_evaluate <- function(holdout, cal, out, profile = FALSE) {
  stopifnot(dir.create(out, recursive = TRUE))
  plan <- read.csv(file.path(holdout, "plan.csv"))
  stopifnot(nrow(plan) > 0L, all(plan$id %in% ar_designs$id))
  runs <- list()
  details <- lapply(unique(plan$id), function(id) {
    dir <- file.path(cal, id)
    ref <- readRDS(file.path(dir, "source.rds"))
    s <- lapply(file.path(dir, c("cal1.rds", "cal2.rds")), readRDS)
    runs[[id]] <<- s
    p <- extract_parameters(ref$fit, "internal", mean_log_R_ci = "bootstrap", calibration = s)
    data.frame(id = id, reference = ref$seed, attr(p, "calibration"),
               used = attr(p, "critical_value"))
  })
  write.csv(do.call(rbind, details), file.path(out, "calibration.csv"), row.names = FALSE)
  files <- list.files(holdout, pattern = "^holdout-.*[.]rds$", full.names = TRUE)
  result <- do.call(rbind, lapply(files, function(path) {
    batch <- readRDS(path)
    do.call(rbind, lapply(batch, function(rec) ar_compare(rec, runs[[rec$task$id]], profile)))
  }))
  stopifnot(nrow(result) == nrow(plan))
  for (key in c("id", "model", "n", "range", "rho", "seed"))
    stopifnot(all(result[[key]] == plan[[key]]))
  write.csv(result, file.path(out, "replicates.csv"), row.names = FALSE)
  group <- split(result, list(result$id, result$rho), drop = TRUE)
  z <- do.call(rbind, lapply(group, ar_summary))
  z <- z[order(match(z$id, ar_designs$id), z$rho), ]
  write.csv(z, file.path(out, "summary.csv"), row.names = FALSE)
  print(z, digits = 4, row.names = FALSE)
  if (any(nzchar(result$warning))) stop("Review the recorded warnings.")
  if (profile && any(nzchar(result$lr_note) | nzchar(result$profile_note)))
    message("Review lr_note and profile_note in replicates.csv for refit diagnostics.")
  invisible(z)
}
if (sys.nframe() == 0L) {
  argv <- commandArgs(TRUE)
  if (!length(argv) %in% 3:4 || (length(argv) == 4L && argv[4] != "--profile"))
    stop("Usage: Rscript scripts/summarize-recruitment-ar1.R HOLDOUT CALIBRATION OUT [--profile]")
  ar_evaluate(argv[1], argv[2], argv[3], profile = length(argv) == 4L)
}
