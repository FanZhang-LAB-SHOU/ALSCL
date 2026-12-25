# Paired ALSCL fits with the two automatic-differentiation libraries of TMB.
#
# Each case is fitted twice in one R process, first with CppAD and then with
# TMBad, with the default fit settings and standard errors on one core. The
# cases are the four simulated cases and the North Sea whiting survey index of
# scripts/speed_cases.R, and changes of them:
#   sim1-sim4     survey simulated from the fitted model with new random effects
#   peel1-peel5   without the last one to five years
#   other names   one model setting changed (see `change` below)
# The differences in the output are relative. docs/SPEED.md and the speed
# article report the results. TMBad became the default for ALSCL in 2.6.0
# because of them.
#
# Usage, from the repository root (needs pkgload):
#   Rscript scripts/benchmark_frameworks.R [output.csv] [jobs] [case ...]
# Defaults: output/speed-frameworks.csv, 1 case at a time, all cases. The
# record of docs/results/speed/frameworks_260.csv took about two hours with
# three cases at a time on a computer that ran other programs as well.
args <- commandArgs(trailingOnly = TRUE)
simulated <- paste0("sim", 1:4)
cases <- list(
  YTF = c("default", simulated, paste0("peel", 1:5), "von_bertalanffy", "symmetric", "independent", "bin",
          "F_by_year", "M_by_age", "q_by_age", "original", "free_map"),
  YTF10 = c("default", simulated, "von_bertalanffy", "symmetric", "F_by_year"),
  flatfish = c("default", simulated, "von_bertalanffy", "M_by_age"),
  tuna = c("default", simulated, "von_bertalanffy", "bin", "F_by_year"),
  whiting = c("default", simulated, "von_bertalanffy", "symmetric", "independent", "F_by_year", "q_by_age"),
  whiting1995 = "default",
  whiting2005 = c("default", paste0("peel", 1:5), "von_bertalanffy", "original"),
  whiting_all = "default")

# ---- One case, in a child process --------------------------------------------
if (length(args) && args[1] == "--child") {
  part <- strsplit(args[2], ":", fixed = TRUE)[[1]]
  suppressMessages(pkgload::load_all(".", quiet = TRUE, export_all = FALSE))
  source("scripts/speed_cases.R")
  options(ALSCL.tmb.cache = args[4])
  a <- if (startsWith(part[1], "whiting")) {
    x <- whiting_example
    years <- switch(part[1], whiting = 1983:2002, whiting1995 = 1995:2014, whiting2005 = 2005:2024,
                    whiting_all = as.integer(names(x$data.CatL)[-1]))
    tables <- lapply(x[c("data.CatL", "data.wgt", "data.mat")], function(d) d[c("LengthBin", as.character(years))])
    c(tables, x$fit_args, x$fit_config$alscl)
  } else speed_case_args(part[1], "ALSCL")
  change <- part[2]
  if (startsWith(change, "sim")) {
    alscl_speed(sd_cores = 1, framework = "CppAD")
    fit <- do.call(run_alscl, c(a, list(silent = TRUE)))
    drawn <- simulate_fit(fit, nsim = 1, seed = as.integer(sub("sim", "", change)), process = "resample")
    a$data.CatL <- drawn$simulations[[1]]$x$data.CatL
  } else if (startsWith(change, "peel")) {
    years_out <- as.integer(sub("peel", "", change))
    for (name in c("data.CatL", "data.wgt", "data.mat")) a[[name]] <- a[[name]][seq_len(ncol(a[[name]]) - years_out)]
  } else switch(change,
    default = NULL,
    original = a$algorithm <- "original",
    von_bertalanffy = a$structure <- "von_bertalanffy",
    symmetric = a$structure <- list(correlation_range = "symmetric"),
    independent = a$structure <- list(initial_deviations = "independent"),
    bin = a$structure <- list(growth_transition = "bin"),
    F_by_year = a$F_structure <- "year",
    free_map = a$map <- NULL,
    M_by_age = a$M <- matrix(seq(1.5, 0.7, length.out = a$nage) * a$M[1], ncol = 1),
    q_by_age = a$survey_q_age <- seq(0.6, 1, length.out = a$nage),
    stop("Unknown case: ", args[2]))
  fit_with <- function(framework) {
    alscl_speed(sd_cores = 1, framework = framework)
    invisible(utils::capture.output(ALSCL:::.acl_compile("ALSCL")))  # compile outside the timing
    seconds <- system.time(fit <- do.call(run_alscl, c(a, list(silent = TRUE))))
    list(fit = fit, elapsed = seconds[["elapsed"]], cpu = sum(seconds[c("user.self", "sys.self")]))
  }
  old <- fit_with("CppAD"); new <- fit_with("TMBad")
  relative <- function(b, a) {
    if (!length(a)) return(NA_real_)  # a fit without standard errors
    d <- abs(b - a) / abs(a); d[a == b] <- 0; max(d)
  }
  # Reported values are scaled by the largest absolute value of the same
  # quantity, so that random effects near zero do not inflate the difference.
  value <- old$fit$est_std[, 1]; sd <- old$fit$est_std[, 2]
  scale <- stats::ave(abs(value), names(value), FUN = max); keep <- scale > 0
  positive <- is.finite(sd) & sd > 0 & is.finite(new$fit$est_std[, 2])
  passed <- c(old$fit$diagnostics$numerical_ok, new$fit$diagnostics$numerical_ok)
  # The issues found by the convergence diagnostics, without the numbers in their text.
  issues <- function(fit) gsub("[-+]?[0-9.]+(e[-+]?[0-9]+)?", "#", fit$diagnostics$issues)
  saveRDS(data.frame(case = part[1], change = change, n_fixed = length(old$fit$opt$par),
    n_random = length(old$fit$obj$env$random), algorithm = old$fit$algorithm,
    passed_CppAD = passed[1], passed_TMBad = passed[2],
    same_code = identical(old$fit$convergence_code, new$fit$convergence_code),
    same_issues = identical(issues(old$fit), issues(new$fit)),
    same_algorithm = identical(old$fit$algorithm, new$fit$algorithm),
    parameter_difference = relative(new$fit$opt$par, old$fit$opt$par),
    objective_difference = relative(new$fit$opt$objective, old$fit$opt$objective),
    value_difference = max(abs(new$fit$est_std[keep, 1] - value[keep]) / scale[keep]),
    sd_difference = relative(new$fit$est_std[positive, 2], sd[positive]),
    seconds_CppAD = old$elapsed, seconds_TMBad = new$elapsed, cpu_CppAD = old$cpu, cpu_TMBad = new$cpu,
    ALSCL = as.character(utils::packageVersion("ALSCL")), R = as.character(getRversion()),
    TMB = as.character(utils::packageVersion("TMB")), platform = R.version$platform), args[3])
  quit(save = "no")
}

# ---- Driver ------------------------------------------------------------------
source("scripts/plot_helpers.R")  # write_decimal_csv()
out <- if (length(args)) args[1] else "output/speed-frameworks.csv"
jobs <- if (length(args) > 1) as.integer(args[2]) else 1L
if (.Platform$OS.type == "windows") jobs <- 1L
wanted <- if (length(args) > 2) args[-(1:2)] else
  unlist(lapply(names(cases), function(case) paste0(case, ":", cases[[case]])))
stopifnot(file.exists("R/speed.R"), jobs >= 1L)
dir.create(dirname(out), recursive = TRUE, showWarnings = FALSE)
work <- tempfile("alscl-frameworks-"); dir.create(work)
fits <- parallel::mclapply(wanted, function(case) {
  file <- file.path(work, paste0(gsub(":", "-", case, fixed = TRUE), ".rds"))
  status <- system2(file.path(R.home("bin"), "Rscript"),
    shQuote(c("scripts/benchmark_frameworks.R", "--child", case, file, file.path(work, "cache"))),
    stdout = FALSE, stderr = FALSE)
  if (status != 0L) stop("Fit failed: ", case)
  readRDS(file)
}, mc.cores = jobs, mc.preschedule = FALSE)
failed <- vapply(fits, inherits, logical(1), "try-error")
if (any(failed)) stop(fits[failed][[1]])
write_decimal_csv(do.call(rbind, fits), out, row.names = FALSE)
