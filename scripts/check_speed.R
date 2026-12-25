# Check of the speed settings with the installed versions of R and its packages.
#
# .github/workflows/weekly-check.yaml runs this script once a week with the
# newest CRAN packages, so that a release of TMB, Matrix or RcppEigen that
# changes a result or makes the fits slow is noticed before users report it.
# The script fits YTF_example with ACL and ALSCL and stops with an error when
#   - a fit does not pass the convergence diagnostics,
#   - parallel standard errors differ from those of one core, or were computed
#     sequentially although several cores were asked for,
#   - the objective differs from the value recorded below,
#   - the default ALSCL fit is not at least twice as fast as a fit with the
#     original algorithm on one core with CppAD,
#   - the default ALSCL fit takes much longer than the same fit on one core,
#   - fits with the default library of a model (TMBad for ALSCL, CppAD for ACL)
#     take much longer than with the other library.
# The times that are compared come from the same computer and the same run.
# Their ratios can be compared between computers, the times themselves cannot.
#
# Usage, with ALSCL installed:
#   Rscript scripts/check_speed.R [output.csv]
out <- commandArgs(trailingOnly = TRUE)
out <- if (length(out)) out[1] else "speed-check.csv"
suppressPackageStartupMessages(library(ALSCL))

# Objectives of ALSCL 2.5.10 on macOS with TMB 1.9.25. Another platform or
# library gives the same value to rounding.
recorded <- c(ACL = -335.1356038139, ALSCL = -28.5929886361)
smallest_ratio <- 2
largest_ratio <- 1.3  # of a default to one core or to the other library

x <- YTF_example
fit_with <- function(model, sd_cores = "auto", framework = "auto", backend = NULL, algorithm = "auto") {
  alscl_speed(sd_cores = sd_cores, framework = framework)
  # 0 seconds: start socket workers for this small example as well.
  options(ALSCL.sd_backend = backend, ALSCL.sd_socket_min_seconds = if (identical(backend, "socket")) 0)
  call <- list(x, silent = TRUE)
  if (model == "ALSCL") call$algorithm <- algorithm
  invisible(utils::capture.output(ALSCL:::.acl_compile(model)))  # compile outside the timing
  seconds <- system.time(fit <- do.call(if (model == "ACL") run_acl else run_alscl, call))[["elapsed"]]
  list(fit = fit, seconds = seconds)
}

# The gain from TMBad and from several cores depends on the processor and on the
# threads of the BLAS library, so they are recorded with the times.
processor <- tryCatch(switch(Sys.info()[["sysname"]],
  Linux = sub("^[^:]*: *", "", grep("^model name", readLines("/proc/cpuinfo"), value = TRUE)[1L]),
  Darwin = system2("sysctl", c("-n", "machdep.cpu.brand_string"), stdout = TRUE),
  Sys.getenv("PROCESSOR_IDENTIFIER")), error = function(e) NA_character_)
blas <- extSoftVersion()[["BLAS"]]
if (!nzchar(blas)) blas <- "library that comes with R"
limits <- ALSCL:::.acl_blas_thread_limit(); limits <- limits[nzchar(limits)]
limits <- if (length(limits)) paste(names(limits), limits, sep = "=", collapse = ", ") else "none"
computer <- c(Processor = processor, `Logical cores` = parallel::detectCores(), BLAS = blas,
              `Thread limits` = limits)
message(paste0(names(computer), ": ", computer, collapse = "\n"))

# Forked processes are tested only where ALSCL would choose them. They crash with
# Apple's Accelerate BLAS, and they are slow when OpenBLAS runs several threads.
backends <- c(if (ALSCL:::.acl_fork_safe()) "fork", "socket")
if (!"fork" %in% backends) message("Forked processes are not tested. ", ALSCL:::.acl_fork_reason())
settings <- rbind(
  expand.grid(framework = c("CppAD", "TMBad"), backend = c("one core", backends),
              model = c("ACL", "ALSCL"), algorithm = "auto", stringsAsFactors = FALSE),
  data.frame(framework = c("auto", "CppAD", "TMBad"), backend = c("default", "one core", "one core"),
             model = "ALSCL", algorithm = c("auto", "original", "original")))
alscl_speed(framework = "auto")
default_library <- c(ACL = ALSCL:::.acl_framework("ACL"), ALSCL = ALSCL:::.acl_framework("ALSCL"))
problems <- character()
note <- function(...) problems <<- c(problems, paste0(...))
rows <- list(); one_core <- list()
for (i in seq_len(nrow(settings))) {
  s <- settings[i, ]
  label <- paste(s$model, s$framework, s$backend, if (s$algorithm == "original") "original algorithm" else "")
  run <- fit_with(s$model, sd_cores = switch(s$backend, "one core" = 1, default = "auto", 2),
                  framework = s$framework, algorithm = s$algorithm,
                  backend = if (s$backend %in% backends) s$backend)
  fit <- run$fit
  if (!isTRUE(fit$diagnostics$numerical_ok)) note(label, ": the fit did not pass the convergence diagnostics.")
  if (abs(fit$opt$objective - recorded[[s$model]]) > 1e-6)
    note(label, ": the objective is ", format(fit$opt$objective, digits = 12), ", recorded ", recorded[[s$model]], ".")
  key <- paste(s$model, s$framework)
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
seconds_with <- function(model, framework, backend = "one core", algorithm = "auto")
  result$seconds[result$model == model & result$framework == framework & result$backend == backend &
                 result$algorithm == algorithm]
default_seconds <- seconds_with("ALSCL", "auto", "default")
ratio <- seconds_with("ALSCL", "CppAD", algorithm = "original") / default_seconds
if (ratio < smallest_ratio)
  note("The default ALSCL fit was only ", sprintf("%.2f", ratio), " times faster than the original algorithm on one core.")
to_one_core <- default_seconds / seconds_with("ALSCL", default_library[["ALSCL"]])
if (to_one_core > largest_ratio)
  note("The default ALSCL fit took ", sprintf("%.2f", to_one_core), " times as long as the same fit on one core.")
for (case in list(c("ACL", "auto"), c("ALSCL", "auto"), c("ALSCL", "original"))) {
  library_name <- default_library[[case[1L]]]
  other <- setdiff(c("CppAD", "TMBad"), library_name)
  to_other <- seconds_with(case[1L], library_name, algorithm = case[2L]) /
    seconds_with(case[1L], other, algorithm = case[2L])
  if (to_other > largest_ratio)
    note(case[1L], if (case[2L] == "original") " with the original algorithm", ": a fit with ", library_name,
         ", the default library, took ", sprintf("%.2f", to_other), " times as long as with ", other, ".")
}
versions <- vapply(c("ALSCL", "TMB", "Matrix", "RcppEigen"), function(p) as.character(utils::packageVersion(p)), "")
result <- cbind(result, ratio = round(ratio, 2), R = as.character(getRversion()), t(versions),
                platform = R.version$platform, processor = processor, logical_cores = parallel::detectCores(),
                BLAS = blas, thread_limits = limits, date = format(Sys.Date()))
utils::write.csv(result, out, row.names = FALSE)

# The summary page of the workflow run, when GitHub provides one.
summary_file <- Sys.getenv("GITHUB_STEP_SUMMARY")
if (nzchar(summary_file)) {
  lines <- c(paste0("### ", R.version$platform, ", R ", getRversion()), "",
    paste(names(versions), versions, collapse = ", "), "", paste0("- ", names(computer), ": ", computer), "",
    paste0("Default ALSCL fit: ", sprintf("%.1f", ratio), " times faster than the original algorithm on one core with CppAD."), "",
    "| Model | Library | Standard errors | Cores | Algorithm | Fit (s) | Standard errors (s) |",
    "|---|---|---|---:|---|---:|---:|",
    sprintf("| %s | %s | %s | %d | %s | %.1f | %.1f |", result$model, result$framework, result$standard_errors,
            as.integer(result$sd_cores), result$algorithm, result$seconds, result$sd_seconds), "",
    if (length(problems)) c("**Problems**", "", paste("-", problems)) else "No problems.", "")
  cat(lines, file = summary_file, sep = "\n", append = TRUE)
}
print(result[c("model", "framework", "backend", "algorithm", "seconds", "sd_seconds", "sd_cores",
               "standard_errors", "note")], right = FALSE)
cat(sprintf("Default ALSCL fit: %.2f times faster than the original algorithm on one core.\n", ratio))
if (length(problems)) stop("The speed settings need attention:\n", paste("-", problems, collapse = "\n"), call. = FALSE)
