# Fit times with several threads of the BLAS library and with one thread.
#
# R on Linux usually calls OpenBLAS, which starts one thread for each core in
# every R process. ALSCL limits it to one thread during a fit, unless
# OPENBLAS_NUM_THREADS sets a larger number before R starts. This script fits
# YTF_example with the limit of ALSCL ("default"), with one thread set before R
# starts and with one thread for each logical core. Each setting runs in a new R
# process that times
#   - one fit with the standard errors on one core,
#   - one fit with the default number of cores for the standard errors,
#   - several fits one after another (ncores = 1) and with two workers
#     (ncores = 2).
#
# Usage, from the repository root with ALSCL installed, on Linux with OpenBLAS:
#   Rscript scripts/benchmark_threads.R [output.csv] [acl|alscl] [fits] [rounds]
# Defaults: speed-threads.csv, acl, 4 fits, 2 rounds. The rounds run the
# settings in opposite order; the table gives the shorter time.
# docs/results/speed/threads_260.csv holds the records that docs/SPEED.md
# reports, from computers of GitHub Actions.
args <- commandArgs(trailingOnly = TRUE)
suppressPackageStartupMessages(library(ALSCL))

# ---- One setting, in a child process ----------------------------------------
if (length(args) && args[1] == "--child") {
  model <- args[2]; fits <- as.integer(args[3])
  fit_model <- if (model == "acl") run_acl else run_alscl
  invisible(utils::capture.output(ALSCL:::.acl_compile(toupper(model))))  # compile outside the timing
  one_fit <- function(task, cores) {
    alscl_speed(sd_cores = cores)
    seconds <- system.time(fit <- fit_model(YTF_example, silent = TRUE))[["elapsed"]]
    stopifnot(fit$diagnostics$numerical_ok)
    list(task = task, seconds = seconds, sd_seconds = fit$sd_info$seconds, standard_errors = fit$sd_info$method,
         estimates = list(fit$est_std))
  }
  several <- function(task, ncores) {
    alscl_speed(sd_cores = 1)
    same <- stats::setNames(rep(list(list()), fits), paste("Fit", seq_len(fits)))
    seconds <- system.time(z <- fit_scenarios(YTF_example, same, model = model, ncores = ncores,
                                              silent = TRUE))[["elapsed"]]
    stopifnot(length(z$fits) == fits)
    list(task = task, seconds = seconds, sd_seconds = NA_real_, standard_errors = "sequential",
         estimates = lapply(z$fits, `[[`, "est_std"))
  }
  saveRDS(list(one_fit("one fit, one core", 1), one_fit("one fit, default cores", "auto"),
               several(paste(fits, "fits, one after another"), 1L),
               several(paste(fits, "fits, two workers"), 2L)), args[4])
  quit(save = "no")
}

# ---- Driver ------------------------------------------------------------------
out <- if (length(args)) args[1] else "speed-threads.csv"
model <- if (length(args) > 1) match.arg(args[2], c("acl", "alscl")) else "acl"
fits <- if (length(args) > 2) as.integer(args[3]) else 4L
rounds <- if (length(args) > 3) as.integer(args[4]) else 2L
stopifnot(Sys.info()[["sysname"]] == "Linux", fits >= 2L, rounds >= 1L)
source("scripts/speed_cases.R")  # processor_name()
script <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
blas <- extSoftVersion()[["BLAS"]]
# OpenBLAS reads the first variable, and its OpenMP build the second.
variables <- c("OPENBLAS_NUM_THREADS", "OMP_NUM_THREADS")
cores <- parallel::detectCores()
settings <- c("default", "1", as.character(cores))
invisible(utils::capture.output(ALSCL:::.acl_compile(toupper(model))))
times <- list(); reference <- NULL
for (round in seq_len(rounds)) for (threads in if (round %% 2L) settings else rev(settings)) {
  file <- tempfile(fileext = ".rds")
  status <- system2(file.path(R.home("bin"), "Rscript"), c(shQuote(script), "--child", model, fits, shQuote(file)),
                    env = if (threads != "default") paste0(variables, "=", threads) else character())
  if (status != 0L) stop("The fits with the thread setting \"", threads, "\" failed.", call. = FALSE)
  for (run in readRDS(file)) {
    if (is.null(reference)) reference <- run$estimates[[1L]]
    difference <- max(vapply(run$estimates, function(e) {
      d <- abs(e[, 1:2] - reference[, 1:2]) / pmax(abs(reference[, 1:2]), .Machine$double.xmin)
      if (identical(e, reference)) 0 else max(d[is.finite(d)])
    }, 0))
    times[[length(times) + 1L]] <- data.frame(model = toupper(model), threads = threads, task = run$task,
      round = round, seconds = run$seconds, sd_seconds = run$sd_seconds, standard_errors = run$standard_errors,
      difference = difference)
    message(sprintf("%-5s threads %-8s round %d  %-28s %6.1f s  %-26s relative difference %s", toupper(model),
                    threads, round, run$task, run$seconds, run$standard_errors, format(difference, digits = 2)))
  }
}
times <- do.call(rbind, times)
key <- paste(times$threads, times$task)
result <- do.call(rbind, lapply(split(times, factor(key, unique(key))), function(t) {
  best <- t[which.min(t$seconds), ]
  best$seconds_max <- max(t$seconds); best$difference <- max(t$difference); best$round <- NULL
  best
}))
result <- data.frame(result[c("model", "threads", "task", "seconds", "seconds_max", "sd_seconds", "standard_errors")],
  difference = format(result$difference, scientific = FALSE, digits = 3, trim = TRUE), rounds = rounds,
  processor = processor_name(), logical_cores = cores, BLAS = blas, ALSCL = as.character(utils::packageVersion("ALSCL")),
  R = as.character(getRversion()), TMB = as.character(utils::packageVersion("TMB")), platform = R.version$platform,
  date = format(Sys.Date()), row.names = NULL)
utils::write.csv(result, out, row.names = FALSE)
print(result[c("model", "threads", "task", "seconds", "seconds_max", "standard_errors", "difference")], right = FALSE)
