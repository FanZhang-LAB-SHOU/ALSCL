# Rscript scripts/summarize-recruitment-ar1.R HOLDOUT CALIBRATION OUT
# The same calibration pair is used for every survey with the same design.
# Generating values of held-out surveys are used only to score the intervals.
source("scripts/validate-recruitment-ar1.R")

ar_compare <- function(record, runs) {
  f <- record$fit
  task <- record$task
  ok <- isTRUE(f$diagnostics$numerical_ok)
  row <- data.frame(task, ok = ok, algorithm = if (task$model == "ACL") "original" else f$algorithm,
    issue = paste(f$diagnostics$issues, collapse = " / "), warning = record$warning,
    rho_est = NA_real_, rho_lower = NA_real_, rho_upper = NA_real_, rho_hit = NA,
    sigma = NA_real_, error = NA_real_, estimate = NA_real_, se = NA_real_,
    wald = NA, bootstrap = NA, low_only = NA, lower = NA_real_, upper = NA_real_,
    wald_width = NA_real_, bootstrap_width = NA_real_, critical = NA_real_)
  if (!ok) return(row)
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
  truth <- log(300)
  row$error <- row$estimate - truth
  row$wald <- abs(row$error) <= qnorm(.975) * row$se
  row$low_only <- abs(row$error) <= low * row$se
  row$bootstrap <- row$lower <= truth && truth <= row$upper
  row$wald_width <- 2 * qnorm(.975) * row$se
  row$bootstrap_width <- row$upper - row$lower
  row$rho_hit <- row$rho_lower <= task$rho && row$rho_upper >= task$rho
  row
}

ar_summary <- function(d) {
  b <- d[d$ok, ]
  if (!nrow(b)) stop("No passing surveys for ", d$id[1], " at rho ", d$rho[1])
  stopifnot(length(unique(b$critical)) == 1L, all(b$wald <= b$bootstrap),
            !anyNA(b$rho_hit), all(is.na(d$bootstrap[!d$ok])))
  data.frame(d[1, c("id", "model", "n", "range", "rho")],
    attempts = nrow(d), passed = nrow(b), pass_rate = mean(d$ok),
    rho_mean = mean(b$rho_est), rho_wald = mean(b$rho_hit), process_sd = mean(b$sigma),
    bias = mean(b$error), empirical_sd = sd(b$error), mean_se = mean(b$se),
    wald_hits = sum(b$wald), calibrated_hits = sum(b$bootstrap), wald = mean(b$wald),
    low_only = mean(b$low_only), calibrated = mean(b$bootstrap),
    calibrated_mcse = sd(b$bootstrap) / sqrt(nrow(b)),
    gain = mean(b$bootstrap - b$wald), gain_mcse = sd(b$bootstrap - b$wald) / sqrt(nrow(b)),
    pass_and_cover = sum(b$bootstrap) / nrow(d), critical = b$critical[1],
    wald_width = mean(b$wald_width), calibrated_width = mean(b$bootstrap_width))
}

ar_evaluate <- function(holdout, cal, out) {
  stopifnot(dir.create(out, recursive = TRUE))
  plan <- read.csv(file.path(holdout, "plan.csv"))
  runs <- list()
  details <- lapply(ar_designs$id, function(id) {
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
    do.call(rbind, lapply(batch, function(rec) ar_compare(rec, runs[[rec$task$id]])))
  }))
  stopifnot(nrow(result) == nrow(plan), all(result$seed == plan$seed),
            all(result$rho == plan$rho), all(result$id == plan$id))
  write.csv(result, file.path(out, "replicates.csv"), row.names = FALSE)
  group <- split(result, list(result$id, result$rho), drop = TRUE)
  z <- do.call(rbind, lapply(group, ar_summary))
  z <- z[order(match(z$id, ar_designs$id), z$rho), ]
  write.csv(z, file.path(out, "summary.csv"), row.names = FALSE)
  print(z, digits = 4, row.names = FALSE)
  if (any(nzchar(result$warning))) stop("Review the recorded warnings.")
}
if (sys.nframe() == 0L) {
  argv <- commandArgs(TRUE)
  ar_evaluate(argv[1], argv[2], argv[3])
}
