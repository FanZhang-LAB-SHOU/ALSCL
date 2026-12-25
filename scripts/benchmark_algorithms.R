# Speed benchmark of the current defaults: the two ALSCL algorithms, parallel
# standard errors with forked processes and with socket workers, and the two
# automatic-differentiation libraries.
#
# Every fit runs in a fresh R process with the default fit settings (one
# start, one nlminb() pass, additional Newton steps). Each result is compared
# with the reference of the same case and model, a fit on one core with CppAD
# and, for ALSCL, the original algorithm. ALSCL 2.0.0 had only these settings.
#
# Usage, from the repository root (needs pkgload):
#   Rscript scripts/benchmark_algorithms.R [output.csv] [rounds] [jobs]
# Defaults: output/speed-algorithms.csv, 2 rounds, 1 fit at a time. The second
# round runs the fits in reverse order. docs/results/speed/algorithms_260.csv
# holds the records that docs/SPEED.md reports (2 rounds, 2 jobs). The column
# compile_seconds gives the time to compile the model with the library used.
#
# The setting "socket" selects the method that ALSCL uses in RStudio and on
# Windows. Run from a terminal, it does not time those sessions themselves.
args <- commandArgs(trailingOnly = TRUE)
# Each setting after the reference changes one setting of the default. The
# default library is CppAD for ACL and TMBad for ALSCL, so "tmbad" applies to
# ACL and "cppad" to ALSCL.
settings <- list(
  reference = list(algorithm = "original", sd_cores = 1, framework = "CppAD"),
  original = list(algorithm = "original", sd_cores = "auto", framework = "auto"),
  cppad = list(algorithm = "auto", sd_cores = "auto", framework = "CppAD"),
  tmbad = list(algorithm = "auto", sd_cores = "auto", framework = "TMBad"),
  one_core = list(algorithm = "auto", sd_cores = 1, framework = "auto"),
  socket = list(algorithm = "auto", sd_cores = "auto", framework = "auto", sd_backend = "socket"),
  default = list(algorithm = "auto", sd_cores = "auto", framework = "auto"))

# ---- One fit, in a child process --------------------------------------------
if (length(args) && args[1] == "--child") {
  s <- settings[[args[2]]]; case <- args[3]; model <- args[4]; out <- args[5]
  suppressMessages(pkgload::load_all(".", quiet = TRUE, export_all = FALSE))
  source("scripts/speed_cases.R")
  options(ALSCL.tmb.cache = args[6], ALSCL.sd_backend = s$sd_backend)  # NULL leaves the automatic choice
  alscl_speed(sd_cores = s$sd_cores, framework = s$framework)
  # Compile outside the timing of the fits.
  compile <- system.time(invisible(utils::capture.output(ALSCL:::.acl_compile(model))))[["elapsed"]]
  if (case == "compile") { saveRDS(compile, out); quit(save = "no") }
  fit_args <- c(speed_case_args(case, model), list(silent = TRUE))
  if (model == "ALSCL") fit_args$algorithm <- s$algorithm
  elapsed <- system.time(fit <- do.call(if (model == "ACL") run_acl else run_alscl, fit_args))[["elapsed"]]
  saveRDS(list(elapsed = elapsed, par = fit$opt$par, objective = fit$opt$objective,
               value = fit$est_std[, 1], sd = fit$est_std[, 2], sd_seconds = fit$sd_info$seconds,
               method = fit$sd_info$method, algorithm = fit$algorithm, n_random = length(fit$obj$env$random),
               framework = ALSCL:::.acl_framework(model),
               numerical_ok = fit$diagnostics$numerical_ok, fallback = length(fit$algorithm_fallback) > 0L), out)
  quit(save = "no")
}

# ---- Driver ------------------------------------------------------------------
source("scripts/plot_helpers.R")  # write_decimal_csv()
out <- if (length(args)) args[1] else "output/speed-algorithms.csv"
rounds <- if (length(args) > 1) as.integer(args[2]) else 2L
jobs <- if (length(args) > 2) as.integer(args[3]) else 1L
if (.Platform$OS.type == "windows") jobs <- 1L
stopifnot(file.exists("R/speed.R"), rounds >= 1L, jobs >= 1L)
version <- unname(read.dcf("DESCRIPTION", "Version")[1, 1])
dir.create(dirname(out), recursive = TRUE, showWarnings = FALSE)
work <- tempfile("alscl-algorithms-"); dir.create(work)
child <- function(setting, case, model, file) {
  status <- system2(file.path(R.home("bin"), "Rscript"),
    shQuote(c("scripts/benchmark_algorithms.R", "--child", setting, case, model, file, file.path(work, "cache"))),
    stdout = FALSE, stderr = FALSE)
  if (status != 0L) stop("Fit failed: ", setting, " ", case, " ", model)
  readRDS(file)
}
compile_seconds <- list()
for (model in c("ACL", "ALSCL")) for (framework in c("CppAD", "TMBad"))
  compile_seconds[[paste(model, framework)]] <-
    child(tolower(framework), "compile", model, file.path(work, "compile.rds"))
runs <- expand.grid(setting = names(settings), model = c("ACL", "ALSCL"),
                    case = c("YTF", "YTF10", "flatfish", "tuna", "whiting"), stringsAsFactors = FALSE)
# ACL has one algorithm, so "one_core" is its reference. Its fit to the whiting
# years ends with two parameters at their limits and does not pass the
# convergence diagnostics.
runs <- runs[!(runs$model == "ACL" & (runs$setting %in% c("reference", "original", "cppad") | runs$case == "whiting")) &
             !(runs$model == "ALSCL" & runs$setting == "tmbad"), c("case", "model", "setting")]
results <- list()
for (round in seq_len(rounds)) {
  order <- if (round %% 2L) seq_len(nrow(runs)) else rev(seq_len(nrow(runs)))
  fits <- parallel::mclapply(order, function(i) child(runs$setting[i], runs$case[i], runs$model[i],
    file.path(work, sprintf("fit-%d-%d.rds", round, i))), mc.cores = jobs, mc.preschedule = FALSE)
  failed <- vapply(fits, inherits, logical(1), "try-error")
  if (any(failed)) stop(fits[failed][[1]])
  results[[round]] <- fits[order(order)]
}
relative <- function(new, old) max(abs(new - old) / abs(old))
rows <- lapply(seq_len(nrow(runs)), function(i) {
  reference <- which(runs$case == runs$case[i] & runs$model == runs$model[i] &
                     runs$setting == if (runs$model[i] == "ACL") "one_core" else "reference")
  ref <- results[[1L]][[reference]]
  each <- lapply(results, `[[`, i); a <- each[[1L]]
  # The reported values are scaled by the largest absolute value of the same
  # quantity, so that random effects near zero do not inflate the difference.
  scale <- stats::ave(abs(ref$value), names(ref$value), FUN = max)
  positive <- ref$sd > 0
  pick <- function(name) vapply(each, `[[`, a[[name]], name)
  data.frame(runs[i, ], algorithm = if (is.null(a$algorithm)) "" else a$algorithm,
    standard_errors = a$method, n_fixed = length(a$par), n_random = a$n_random, n_report = length(a$value),
    seconds_min = min(pick("elapsed")), seconds_max = max(pick("elapsed")), sd_seconds_min = min(pick("sd_seconds")),
    parameter_difference = max(vapply(each, function(z) relative(z$par, ref$par), 0)),
    objective_difference = max(vapply(each, function(z) abs(z$objective - ref$objective), 0)),
    value_difference = max(vapply(each, function(z) max(abs(z$value - ref$value)[scale > 0] / scale[scale > 0]), 0)),
    sd_difference = max(vapply(each, function(z) relative(z$sd[positive], ref$sd[positive]), 0)),
    numerical_ok = all(pick("numerical_ok")), algorithm_fallback = any(pick("fallback")),
    framework = a$framework, compile_seconds = compile_seconds[[paste(runs$model[i], a$framework)]],
    rounds = rounds, jobs = jobs, ALSCL = version, R = as.character(getRversion()),
    TMB = as.character(utils::packageVersion("TMB")), platform = R.version$platform)
})
write_decimal_csv(do.call(rbind, rows), out, row.names = FALSE)
