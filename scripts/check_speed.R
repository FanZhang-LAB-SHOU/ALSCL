# Check of the speed settings with the installed versions of R and its packages.
#
# .github/workflows/weekly-check.yaml runs this script once a week with the
# newest CRAN packages, so that a release of TMB, Matrix or RcppEigen that
# changes a result or makes the fits slow is noticed before users report it.
# The script fits YTF_example with ACL and ALSCL, and the survey index of North
# Sea whiting for 1983-2002 with ALSCL. It stops with an error when
#   - a fit does not pass the convergence diagnostics,
#   - parallel standard errors differ from those of one core, or were computed
#     sequentially although several cores were asked for,
#   - the objective differs from the value recorded below,
#   - the default ALSCL fit is not at least twice as fast as a fit with the
#     original algorithm on one core with CppAD,
#   - the default ALSCL fit takes more than 1.3 times as long as on one core,
#   - fits with the default library of a model (TMBad for ALSCL, CppAD for ACL)
#     take more than twice as long as with the other library,
#   - four ACL fits with two workers (ncores = 2) differ from the same fits one
#     after another or take longer.
# The times that are compared come from the same computer and the same run.
# Their ratios can be compared between computers, the times themselves cannot.
#
# Usage, from the repository root with ALSCL installed:
#   Rscript scripts/check_speed.R [output.csv]
out <- commandArgs(trailingOnly = TRUE)
out <- if (length(out)) out[1] else "speed-check.csv"
suppressPackageStartupMessages(library(ALSCL))
source("scripts/speed_cases.R")  # speed_case_args(), processor_name()

# Objectives of ALSCL 2.5.10 on macOS with TMB 1.9.25. Another platform or
# library gives the same value to rounding.
recorded <- c("ACL YTF" = -335.1356038139, "ALSCL YTF" = -28.5929886361, "ALSCL whiting" = 245.5589813964)
smallest_ratio <- 2
largest_ratio <- 1.3  # of the default fit to the same fit on one core
# Which library is faster depends on the processor. The default took up to 1.4
# times as long as the other library when 2.6.0 was prepared (docs/SPEED.md).
largest_library_ratio <- 2

x <- YTF_example
fit_with <- function(model, case = "YTF", sd_cores = "auto", framework = "auto", backend = NULL, algorithm = "auto") {
  alscl_speed(sd_cores = sd_cores, framework = framework)
  # 0 seconds: start socket workers for this small example as well.
  options(ALSCL.sd_backend = backend, ALSCL.sd_socket_min_seconds = if (identical(backend, "socket")) 0)
  call <- c(if (case == "YTF") list(x) else speed_case_args(case, model), list(silent = TRUE))
  if (model == "ALSCL") call$algorithm <- algorithm
  invisible(utils::capture.output(ALSCL:::.acl_compile(model)))  # compile outside the timing
  seconds <- system.time(fit <- do.call(if (model == "ACL") run_acl else run_alscl, call))[["elapsed"]]
  list(fit = fit, seconds = seconds)
}

# The gain from TMBad and from several cores depends on the processor and on the
# threads of the BLAS library, so they are recorded with the times.
processor <- processor_name()
blas <- extSoftVersion()[["BLAS"]]
if (!nzchar(blas)) blas <- "library that comes with R"
limits <- ALSCL:::.acl_blas_thread_limit(); limits <- limits[nzchar(limits)]
limits <- if (length(limits)) paste(names(limits), limits, sep = "=", collapse = ", ") else "none"
computer <- c(Processor = processor, `Logical cores` = parallel::detectCores(), BLAS = blas,
              `Thread limits` = limits)
message(paste0(names(computer), ": ", computer, collapse = "\n"))

# Forked processes are tested only where ALSCL would choose them. They crash with
# Apple's Accelerate BLAS.
backends <- c(if (ALSCL:::.acl_fork_safe()) "fork", "socket")
if (!"fork" %in% backends) message("Forked processes are not tested. ", ALSCL:::.acl_fork_reason())
settings <- rbind(
  expand.grid(framework = c("CppAD", "TMBad"), backend = c("one core", backends), model = c("ACL", "ALSCL"),
              case = "YTF", algorithm = "auto", stringsAsFactors = FALSE),
  data.frame(framework = c("auto", "CppAD", "TMBad", "CppAD", "TMBad"),
             backend = c("default", rep("one core", 4L)), model = "ALSCL", case = rep(c("YTF", "whiting"), c(3L, 2L)),
             algorithm = c("auto", "original", "original", "auto", "auto")))
alscl_speed(framework = "auto")
default_library <- c(ACL = ALSCL:::.acl_framework("ACL"), ALSCL = ALSCL:::.acl_framework("ALSCL"))
problems <- character()
note <- function(...) problems <<- c(problems, paste0(...))
rows <- list(); one_core <- list()
for (i in seq_len(nrow(settings))) {
  s <- settings[i, ]
  label <- paste(c(s$model, if (s$case != "YTF") s$case, s$framework, s$backend,
                   if (s$algorithm == "original") "original algorithm"), collapse = " ")
  run <- fit_with(s$model, s$case, sd_cores = switch(s$backend, "one core" = 1, default = "auto", 2),
                  framework = s$framework, algorithm = s$algorithm,
                  backend = if (s$backend %in% backends) s$backend)
  fit <- run$fit
  if (!isTRUE(fit$diagnostics$numerical_ok)) note(label, ": the fit did not pass the convergence diagnostics.")
  expected <- recorded[[paste(s$model, s$case)]]
  if (abs(fit$opt$objective - expected) > 1e-6)
    note(label, ": the objective is ", format(fit$opt$objective, digits = 12), ", recorded ", expected, ".")
  key <- paste(s$model, s$case, s$framework)
  if (s$backend == "one core" && s$algorithm == "auto") one_core[[key]] <- fit$est_std
  if (s$backend %in% backends) {
    if (!identical(fit$est_std, one_core[[key]]))
      note(label, ": estimates or standard errors differ from those of one core.")
    if (identical(fit$sd_info$method, "sequential"))
      note(label, ": standard errors were sequential (", fit$sd_info$note, ").")
  }
  rows[[i]] <- data.frame(s, seconds = run$seconds, sd_seconds = fit$sd_info$seconds,
    sd_cores = fit$sd_info$cores, standard_errors = fit$sd_info$method,
    note = if (is.null(fit$sd_info$note)) "" else fit$sd_info$note,
    objective = sprintf("%.10f", fit$opt$objective), row.names = NULL)
  message(sprintf("%-40s %6.1f s, standard errors %5.1f s  %s", label, run$seconds, fit$sd_info$seconds,
                  fit$sd_info$method))
}
result <- do.call(rbind, rows)
seconds_with <- function(model, framework, backend = "one core", algorithm = "auto", case = "YTF")
  result$seconds[result$model == model & result$framework == framework & result$backend == backend &
                 result$algorithm == algorithm & result$case == case]
default_seconds <- seconds_with("ALSCL", "auto", "default")
ratio <- seconds_with("ALSCL", "CppAD", algorithm = "original") / default_seconds
if (ratio < smallest_ratio)
  note("The default ALSCL fit was only ", sprintf("%.2f", ratio), " times faster than the original algorithm on one core.")
to_one_core <- default_seconds / seconds_with("ALSCL", default_library[["ALSCL"]])
if (to_one_core > largest_ratio)
  note("The default ALSCL fit took ", sprintf("%.2f", to_one_core), " times as long as the same fit on one core.")
for (z in list(c("ACL", "YTF", "auto"), c("ALSCL", "YTF", "auto"), c("ALSCL", "YTF", "original"),
               c("ALSCL", "whiting", "auto"))) {
  library_name <- default_library[[z[1L]]]
  other <- setdiff(c("CppAD", "TMBad"), library_name)
  to_other <- seconds_with(z[1L], library_name, case = z[2L], algorithm = z[3L]) /
    seconds_with(z[1L], other, case = z[2L], algorithm = z[3L])
  if (to_other > largest_library_ratio)
    note(z[1L], if (z[2L] != "YTF") paste0(" (", z[2L], ")"), if (z[3L] == "original") " with the original algorithm",
         ": a fit with ", library_name, ", the default library, took ", sprintf("%.2f", to_other),
         " times as long as with ", other, ".")
}

# Several fits at the same time. When every process runs one BLAS thread for
# each core, two workers take several times as long as one fit after another.
four_fits <- function(ncores) {
  alscl_speed(sd_cores = 1, framework = "auto")
  options(ALSCL.sd_backend = NULL, ALSCL.sd_socket_min_seconds = NULL)
  same <- stats::setNames(rep(list(list()), 4L), paste("Fit", 1:4))
  seconds <- system.time(z <- fit_scenarios(x, same, model = "acl", ncores = ncores, silent = TRUE))[["elapsed"]]
  message(sprintf("%-40s %6.1f s", paste("Four ACL fits, ncores =", ncores), seconds))
  list(estimates = lapply(z$fits, `[[`, "est_std"), seconds = seconds)
}
in_turn <- four_fits(1L); two_workers <- four_fits(2L)
if (length(in_turn$estimates) != 4L || !identical(two_workers$estimates, in_turn$estimates))
  note("Estimates or standard errors with two workers (ncores = 2) differ from those of fits one after another.")
to_in_turn <- two_workers$seconds / in_turn$seconds
if (to_in_turn > 1)
  note("Four ACL fits with two workers took ", sprintf("%.2f", to_in_turn), " times as long as one after another.")

versions <- vapply(c("ALSCL", "TMB", "Matrix", "RcppEigen"), function(p) as.character(utils::packageVersion(p)), "")
result <- cbind(result, ratio = round(ratio, 2), four_fits_in_turn = in_turn$seconds,
                four_fits_two_workers = two_workers$seconds, R = as.character(getRversion()), t(versions),
                platform = R.version$platform, processor = processor, logical_cores = parallel::detectCores(),
                BLAS = blas, thread_limits = limits, date = format(Sys.Date()))
utils::write.csv(result, out, row.names = FALSE)

# The summary page of the workflow run, when GitHub provides one.
summary_file <- Sys.getenv("GITHUB_STEP_SUMMARY")
if (nzchar(summary_file)) {
  lines <- c(paste0("### ", R.version$platform, ", R ", getRversion()), "",
    paste(names(versions), versions, collapse = ", "), "", paste0("- ", names(computer), ": ", computer), "",
    paste0("Default ALSCL fit: ", sprintf("%.1f", ratio), " times faster than the original algorithm on one core with CppAD."), "",
    sprintf("Four ACL fits: %.1f s one after another, %.1f s with two workers.", in_turn$seconds, two_workers$seconds), "",
    "| Model | Data | Library | Standard errors | Cores | Algorithm | Fit (s) | Standard errors (s) |",
    "|---|---|---|---|---:|---|---:|---:|",
    sprintf("| %s | %s | %s | %s | %d | %s | %.1f | %.1f |", result$model, result$case, result$framework,
            result$standard_errors, as.integer(result$sd_cores), result$algorithm, result$seconds,
            result$sd_seconds), "",
    if (length(problems)) c("**Problems**", "", paste("-", problems)) else "No problems.", "")
  cat(lines, file = summary_file, sep = "\n", append = TRUE)
}
print(result[c("model", "case", "framework", "backend", "algorithm", "seconds", "sd_seconds", "sd_cores",
               "standard_errors", "note")], right = FALSE)
cat(sprintf("Default ALSCL fit: %.2f times faster than the original algorithm on one core.\n", ratio))
if (length(problems)) stop("The speed settings need attention:\n", paste("-", problems, collapse = "\n"), call. = FALSE)
