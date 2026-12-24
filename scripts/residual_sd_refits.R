# Standard deviation of the standardized conditional residuals of the survey
# index in refits to data simulated from fitted models: the record behind the
# number of refits and the range of this standard deviation that the help of
# residuals() and check_fit() and the tutorials on diagnostics, model
# comparison and assessment workflows give.
#
# Four original fits to YTF_example, with the settings of the package examples:
# ACL and ALSCL on all 20 time steps (2000-2019), ACL on the last ten time
# steps (2010-2019), and ALSCL with one fishing mortality rate per time step,
# shared by all length bins (F_structure = "year"), on the same ten time
# steps. self_test() simulates six data sets from each original fit with each
# simulation process ("conditional" and "resample", seed 21) and refits the
# model to each data set, starting at the estimates of the original fit: 48
# refits in all. For each refit that passes the convergence diagnostics, the script
# computes the standard deviation of the standardized conditional residuals
# (residuals(fit, "standardized")) and the slope of the quantile-quantile plot
# of check_fit() (the sorted residuals against standard normal quantiles),
# fitted by least squares through the origin.
#
# Run from the repository root:
#   Rscript scripts/residual_sd_refits.R [output_file]
# Writes one row per refit to docs/results/residual-sd-refits.csv, or to
# output_file: setting, process, replicate, numerical_ok, sd and qq_slope,
# with sd and qq_slope rounded to four decimals and NA for refits that fail
# the convergence diagnostics. Prints, for each setting, the number of refits, how
# many pass the convergence diagnostics, the range of the standard deviation over
# these and whether all are below 1.
# The refits run on ALSCL_RESIDUAL_SD_CORES socket workers (default 2); the
# results are the same for any number of workers. About 12 minutes with two
# workers on an Apple M2 Pro, most of it in the refits of ALSCL to 20 time
# steps. The first run also compiles the two models, in under a minute;
# ALSCL_MANUAL_CACHE names a folder that keeps the compiled models.
# The record must come from the code of this checkout. The guard loads the
# checkout with pkgload, or stops when the installed package has different
# functions, templates or data.
source("scripts/checkout_guard.R")
use_checkout_alscl()
source("scripts/plot_helpers.R")  # write_decimal_csv()

# The four original fits, by name. The ten-year input list keeps the last ten
# time steps of the three tables, as the examples of compare_models() and
# plot_compare_ts() do. fit_args and fit_config of YTF_example hold no
# setting by time step, so they apply to both input lists.
residual_sd_settings <- function() {
  x <- YTF_example
  tables <- c("data.CatL", "data.wgt", "data.mat")
  x10 <- x
  x10[tables] <- lapply(x10[tables], function(tab) tab[, c(1, 12:21)])
  stopifnot(identical(names(x10$data.CatL)[-1L], as.character(2010:2019)))
  list(
    "ACL, 20 years" = function() run_acl(x, silent = TRUE),
    "ACL, 10 years" = function() run_acl(x10, silent = TRUE),
    "ALSCL, 20 years" = function() run_alscl(x, silent = TRUE),
    "ALSCL F_structure = year, 10 years" = function()
      run_alscl(x10, F_structure = "year", silent = TRUE))
}

# Standard deviation of the standardized conditional residuals of a fit, over
# the observations that enter the likelihood, and the least-squares slope
# through the origin of the points of the quantile-quantile plot of
# check_fit(): the sorted residuals against the standard normal quantiles of
# ppoints().
residual_sd_statistics <- function(fit) {
  r <- residuals(fit, "standardized")$residual
  r <- r[is.finite(r)]
  q <- sort(r)
  z <- stats::qnorm(stats::ppoints(length(q)))
  c(sd = stats::sd(r), qq_slope = sum(z * q) / sum(z^2))
}

# Self-tests of one original fit with both simulation processes: one row per
# refit, with the statistics of residual_sd_statistics() for the refits that
# pass the convergence diagnostics and NA for the others.
residual_sd_refits <- function(fit, setting, ncores = 1L, nsim = 6L, seed = 21L) {
  if (!isTRUE(fit$diagnostics$numerical_ok))
    stop("The original fit \"", setting, "\" fails the convergence diagnostics.", call. = FALSE)
  rows <- lapply(c("conditional", "resample"), function(process) {
    message(setting, ": ", nsim, " refits to data simulated with process = \"", process, "\"")
    st <- self_test(fit, nsim = nsim, seed = seed, process = process, start = "estimates",
                    ncores = ncores, quantities = "SSB", save_fits = TRUE)
    replicates <- st$replicates
    statistics <- vapply(seq_len(nrow(replicates)), function(i) {
      if (!isTRUE(replicates$numerical_ok[i])) return(c(sd = NA_real_, qq_slope = NA_real_))
      residual_sd_statistics(st$fits[[replicates$replicate[i]]])
    }, numeric(2))
    data.frame(setting = setting, process = process, replicate = replicates$replicate,
               numerical_ok = replicates$numerical_ok, sd = statistics["sd", ],
               qq_slope = statistics["qq_slope", ], failure_reasons = replicates$failure_reasons,
               stringsAsFactors = FALSE)
  })
  out <- do.call(rbind, rows)
  rownames(out) <- NULL
  out
}

# For each setting and for all settings together: the number of refits, how
# many pass the convergence diagnostics, the range of the standard deviation and of
# the slope over these refits, and whether every standard deviation is below 1.
residual_sd_summary <- function(record) {
  groups <- split(record, factor(record$setting, levels = unique(record$setting)))
  groups[["All settings"]] <- record
  limits <- function(v) if (length(v)) range(v) else c(NA_real_, NA_real_)
  rows <- lapply(names(groups), function(name) {
    passed <- groups[[name]][groups[[name]]$numerical_ok, , drop = FALSE]
    data.frame(setting = name, refits = nrow(groups[[name]]), passed = nrow(passed),
               sd_min = limits(passed$sd)[1L], sd_max = limits(passed$sd)[2L],
               qq_slope_min = limits(passed$qq_slope)[1L],
               qq_slope_max = limits(passed$qq_slope)[2L],
               all_sd_below_1 = nrow(passed) > 0L && all(passed$sd < 1),
               stringsAsFactors = FALSE)
  })
  do.call(rbind, rows)
}

if (sys.nframe() == 0L) {
  args <- commandArgs(TRUE)
  out <- if (length(args)) args[1L] else file.path("docs", "results", "residual-sd-refits.csv")
  ncores <- as.integer(Sys.getenv("ALSCL_RESIDUAL_SD_CORES", "2"))
  cache <- Sys.getenv("ALSCL_MANUAL_CACHE")
  if (nzchar(cache)) options(ALSCL.tmb.cache = cache)
  # Standard errors on one core in this process, so that no more than ncores
  # R processes fit at a time. Socket workers use one core each in any case,
  # and the estimates and standard errors do not depend on the number of cores.
  options(ALSCL.sd_cores = 1L)
  started <- proc.time()[["elapsed"]]
  settings <- residual_sd_settings()
  record <- do.call(rbind, lapply(names(settings), function(setting) {
    message(setting, ": original fit")
    residual_sd_refits(settings[[setting]](), setting, ncores)
  }))
  record$sd <- round(record$sd, 4)
  record$qq_slope <- round(record$qq_slope, 4)
  dir.create(dirname(out), recursive = TRUE, showWarnings = FALSE)
  write_decimal_csv(record[c("setting", "process", "replicate", "numerical_ok", "sd", "qq_slope")],
                    out, row.names = FALSE)
  cat("\nStandard deviation (sd) of the standardized conditional residuals and slope of the\n",
      "quantile-quantile plot (qq_slope) over the refits that pass the convergence diagnostics:\n", sep = "")
  print(residual_sd_summary(record), row.names = FALSE)
  failed <- record[!record$numerical_ok, c("setting", "process", "replicate", "failure_reasons")]
  if (nrow(failed)) {
    cat("\nRefits that fail the convergence diagnostics:\n")
    print(failed, row.names = FALSE)
  }
  cat(sprintf("\nWrote %s: %d refits in %.1f minutes with %d %s\n", out, nrow(record),
              (proc.time()[["elapsed"]] - started) / 60, ncores,
              if (ncores == 1L) "worker" else "workers"))
}
