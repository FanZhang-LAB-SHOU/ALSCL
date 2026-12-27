# Time and largest memory of one fit. The Hessian of the random effects needs
# most of the memory of a fit with TMBad (docs/SPEED.md, "Memory of a fit").
#
# Every fit runs alone in a new R process with the default fit settings. The
# program /usr/bin/time reports the largest memory of this process: the peak
# memory footprint on macOS (option -l) and the largest resident set with GNU
# time on Linux (option -v). Forked processes and socket workers for the
# standard errors are not included.
#
# A run is named case:model:setting:limit.
#   case     YTF, whiting (1983-2002) or whiting_all (1983-2026), the data sets
#            of scripts/speed_cases.R and the complete whiting series
#   setting  default, original (the original algorithm), M_by_age (natural
#            mortality by age, which needs that algorithm), CppAD or TMBad (the
#            library), or two of them with a plus sign, as in original+CppAD
#   limit    default, or the value of options(ALSCL.hessian_memory = ) in GB:
#            0 always uses the compressed Hessian of TMB, Inf never
#
# Usage, from the repository root (needs pkgload):
#   Rscript scripts/benchmark_memory.R [output.csv] [run ...]
# Defaults: output/speed-memory.csv and all runs, about 30 minutes on an Apple
# M2 Pro. docs/results/speed/memory_261.csv holds the records that
# docs/SPEED.md reports.
args <- commandArgs(trailingOnly = TRUE)
runs <- c("YTF:ALSCL:default:default", "YTF:ALSCL:original:default", "YTF:ALSCL:original:0",
          "whiting:ALSCL:default:default", "whiting:ALSCL:M_by_age:default", "whiting:ALSCL:M_by_age:0",
          "whiting_all:ALSCL:default:default", "whiting_all:ALSCL:M_by_age:Inf",
          "whiting_all:ALSCL:M_by_age:default", "YTF:ALSCL:CppAD:default", "YTF:ALSCL:original+CppAD:default",
          "whiting:ALSCL:M_by_age+CppAD:default", "YTF:ACL:default:default", "YTF:ACL:TMBad:default")

# ---- One fit, in a child process --------------------------------------------
if (length(args) && args[1] == "--child") {
  part <- strsplit(args[2], ":", fixed = TRUE)[[1]]
  suppressMessages(pkgload::load_all(".", quiet = TRUE, export_all = FALSE))
  source("scripts/speed_cases.R")
  options(ALSCL.tmb.cache = args[4], ALSCL.hessian_memory = if (part[4] != "default") as.numeric(part[4]))
  a <- if (part[1] == "whiting_all") {
    x <- whiting_example
    c(x[c("data.CatL", "data.wgt", "data.mat")], x$fit_args, x$fit_config[[tolower(part[2])]])
  } else speed_case_args(part[1], part[2])
  for (setting in strsplit(part[3], "+", fixed = TRUE)[[1]]) switch(setting, default = NULL,
    original = a$algorithm <- "original",
    M_by_age = a$M <- matrix(seq(1.5, 0.7, length.out = a$nage) * a$M[1], ncol = 1),
    CppAD = , TMBad = alscl_speed(framework = setting),
    stop("Unknown setting: ", setting))
  # Compile outside the timing.
  invisible(utils::capture.output(ALSCL:::.acl_compile(part[2])))
  seconds <- system.time(fit <- do.call(if (part[2] == "ACL") run_acl else run_alscl, c(a, list(silent = TRUE))))
  info <- fit$hessian_info
  saveRDS(data.frame(case = part[1], model = part[2], setting = part[3], limit = part[4],
    algorithm = if (is.null(fit$algorithm)) "" else fit$algorithm, framework = ALSCL:::.acl_framework(part[2]),
    n_random = length(fit$obj$env$random), seconds = seconds[["elapsed"]], memory_GB = NA_real_,
    expected_hessian_GB = if (is.null(info)) NA_real_ else info$memory,
    compressed = if (is.null(info)) NA else info$compressed,
    objective = fit$opt$objective, numerical_ok = fit$diagnostics$numerical_ok,
    ALSCL = as.character(utils::packageVersion("ALSCL")), R = as.character(getRversion()),
    TMB = as.character(utils::packageVersion("TMB")), platform = R.version$platform), args[3])
  quit(save = "no")
}

# ---- Driver ------------------------------------------------------------------
source("scripts/plot_helpers.R")  # write_decimal_csv()
out <- if (length(args)) args[1] else "output/speed-memory.csv"
if (length(args) > 1) runs <- args[-1]
mac <- Sys.info()[["sysname"]] == "Darwin"
stopifnot(file.exists("R/speed.R"), file.exists("/usr/bin/time"))
dir.create(dirname(out), recursive = TRUE, showWarnings = FALSE)
work <- tempfile("alscl-memory-"); dir.create(work)
rows <- lapply(runs, function(run) {
  file <- file.path(work, "fit.rds"); report <- file.path(work, "time.txt")
  status <- system2("/usr/bin/time", c(if (mac) "-l" else "-v",
    shQuote(c(file.path(R.home("bin"), "Rscript"), "scripts/benchmark_memory.R", "--child", run, file,
              file.path(work, "cache")))), stdout = FALSE, stderr = report)
  if (status != 0L) stop("Fit failed: ", run)
  text <- grep(if (mac) "peak memory footprint" else "Maximum resident set size", readLines(report), value = TRUE)
  row <- readRDS(file)
  row$memory_GB <- as.numeric(gsub("[^0-9]", "", text)) / (if (mac) 2^30 else 2^20)
  message(run, ": ", round(row$seconds, 1), " s, ", round(row$memory_GB, 2), " GB")
  row
})
write_decimal_csv(do.call(rbind, rows), out, row.names = FALSE)
