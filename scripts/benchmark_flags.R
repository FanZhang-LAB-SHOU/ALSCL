# Fit times with and without the compiler options that ALSCL adds to -O2.
#
# TMB compiles a model with -O2. ALSCL adds options that change the machine code
# of models with TMBad (.acl_compile_flags() in R/compile_acl.R gives the
# reasons, docs/SPEED.md the sources):
#   - -fno-tree-slp-vectorize on every computer,
#   - with GCC on Linux (x86-64) also -fno-align-functions, -fno-align-loops,
#     -fno-align-jumps and -fno-align-labels.
# This script compiles both models with -O2 alone, with the first option added
# and with all options that ALSCL uses on this computer, for both
# automatic-differentiation libraries. It fits YTF_example and the first 20
# years of whiting_example (ALSCL only) on one core and fails when the estimates
# or standard errors of the settings are not identical.
#
# Usage, from the repository root with ALSCL installed:
#   Rscript scripts/benchmark_flags.R [output.csv] [rounds]
# Defaults: speed-flags.csv, 2 rounds. The rounds run the settings in opposite
# order; the table gives the smaller processor time and elapsed time.
# docs/results/speed/flags_260.csv holds the records that docs/SPEED.md reports.
args <- commandArgs(trailingOnly = TRUE)
suppressPackageStartupMessages(library(ALSCL))

# ---- One setting, in a child process ----------------------------------------
if (length(args) && args[1] == "--child") {
  source("scripts/speed_cases.R")
  flags <- args[3]
  utils::assignInNamespace(".acl_compile_flags", function(...) flags, "ALSCL")
  options(ALSCL.tmb.cache = args[4])
  alscl_speed(sd_cores = 1, framework = args[2])
  compile_model <- function(model)
    system.time(invisible(utils::capture.output(ALSCL:::.acl_compile(model))))[["elapsed"]]
  compile_seconds <- c(ACL = compile_model("ACL"), ALSCL = compile_model("ALSCL"))
  fit_case <- function(model, case) {
    call <- c(speed_case_args(case, model), list(silent = TRUE))
    time <- system.time(fit <- do.call(if (model == "ACL") run_acl else run_alscl, call))
    stopifnot(fit$diagnostics$numerical_ok)
    list(model = model, case = case, processor_seconds = time[["user.self"]], seconds = time[["elapsed"]],
         compile_seconds = compile_seconds[[model]], estimates = fit$est_std)
  }
  saveRDS(list(fit_case("ACL", "YTF"), fit_case("ALSCL", "YTF"), fit_case("ALSCL", "whiting")), args[5])
  quit(save = "no")
}

# ---- Driver ------------------------------------------------------------------
source("scripts/plot_helpers.R")  # write_decimal_csv()
source("scripts/speed_cases.R")   # processor_name()
out <- if (length(args)) args[1] else "speed-flags.csv"
rounds <- if (length(args) > 1) as.integer(args[2]) else 2L
stopifnot(file.exists("scripts/speed_cases.R"), rounds >= 1L)
script <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
work <- tempfile("alscl-flags-"); dir.create(work)
settings <- expand.grid(flags = unique(c("-O2", "-O2 -fno-tree-slp-vectorize", ALSCL:::.acl_compile_flags())),
                        library = c("CppAD", "TMBad"), stringsAsFactors = FALSE)
settings$folder <- file.path(work, paste0("cache", seq_len(nrow(settings))))
invisible(lapply(settings$folder, dir.create))
times <- list(); reference <- list()
for (round in seq_len(rounds)) for (i in if (round %% 2L) seq_len(nrow(settings)) else rev(seq_len(nrow(settings)))) {
  s <- settings[i, ]
  file <- tempfile(tmpdir = work, fileext = ".rds")
  status <- system2(file.path(R.home("bin"), "Rscript"),
                    shQuote(c(script, "--child", s$library, s$flags, s$folder, file)), stdout = FALSE)
  if (status != 0L) stop("The fits with ", s$library, " and ", s$flags, " failed.", call. = FALSE)
  for (run in readRDS(file)) {
    key <- paste(run$model, run$case, s$library)
    if (is.null(reference[[key]])) reference[[key]] <- run$estimates
    if (!identical(run$estimates, reference[[key]]))
      stop(key, ": the results with ", s$flags, " are not identical.", call. = FALSE)
    times[[length(times) + 1L]] <- data.frame(run[c("model", "case")], library = s$library, flags = s$flags,
      round = round, run[c("processor_seconds", "seconds", "compile_seconds")])
    message(sprintf("%-5s %-8s %-5s %-108s round %d  processor %6.1f s, elapsed %6.1f s, compilation %5.1f s", run$model,
                    run$case, s$library, s$flags, round, run$processor_seconds, run$seconds, run$compile_seconds))
  }
}
times <- do.call(rbind, times)
key <- paste(times$model, times$case, times$library, times$flags)
result <- do.call(rbind, lapply(split(times, factor(key, unique(key))), function(t) data.frame(
  t[1L, c("model", "case", "library", "flags")], processor_seconds = min(t$processor_seconds),
  processor_seconds_max = max(t$processor_seconds), seconds = min(t$seconds),
  compile_seconds = t$compile_seconds[t$round == 1L][1L])))
compiler <- system2(file.path(R.home("bin"), "R"), c("CMD", "config", "CXX17"), stdout = TRUE)
compiler <- tryCatch(system(paste(compiler, "--version"), intern = TRUE)[1L], error = function(e) compiler)
result <- data.frame(result, rounds = rounds, processor = processor_name(), compiler = compiler,
  ALSCL = as.character(utils::packageVersion("ALSCL")), R = as.character(getRversion()),
  TMB = as.character(utils::packageVersion("TMB")), platform = R.version$platform, date = format(Sys.Date()),
  row.names = NULL)
write_decimal_csv(result, out, row.names = FALSE)
print(result[c("model", "case", "library", "flags", "processor_seconds", "seconds", "compile_seconds")], right = FALSE)
unlink(work, recursive = TRUE)
