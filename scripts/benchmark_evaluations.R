# Time of one value and of one gradient of the marginal likelihood during the
# search of a fit to YTF_example, with each automatic-differentiation library.
#
# TMBad skips calculations whose inputs have not changed, so repeating an
# evaluation at the same parameter values makes it look too fast. This script
# times every evaluation that nlminb() asks for, from the starting values to
# the optimum. The model is evaluated once before, so that building the
# derivative tapes is not included.
#
# Usage, from the repository root (needs pkgload):
#   Rscript scripts/benchmark_evaluations.R [output.csv] [rounds] [jobs]
# Defaults: output/speed-evaluations.csv, 3 rounds, 1 R process at a time.
# docs/results/speed/evaluations_259.csv, evaluations_260.csv and
# evaluations_261.csv hold the records that docs/SPEED.md reports (3 rounds,
# 2 jobs): the median over the rounds of the mean time, without and with the
# compiler option of 2.6.0, and with the matrix product of 2.6.1.
args <- commandArgs(trailingOnly = TRUE)

# ---- One search, in a child process -----------------------------------------
if (length(args) && args[1] == "--child") {
  model <- args[2]; framework <- args[3]; out <- args[4]
  suppressMessages(pkgload::load_all(".", quiet = TRUE, export_all = FALSE))
  options(ALSCL.tmb.cache = args[5])
  alscl_speed(sd_cores = 1, framework = framework)
  invisible(utils::capture.output(ALSCL:::.acl_compile(model)))
  if (out == "-") quit(save = "no")
  options(ALSCL.se_level = "none")
  load("data/YTF_example.rda")
  fit <- (if (model == "ACL") run_acl else run_alscl)(YTF_example, silent = TRUE)
  obj <- fit$obj
  ALSCL:::.acl_reset_obj(obj)  # start again from the starting values
  # Each step of the inner optimization computes the random-effect Hessian
  # once. TMB reads the environment of this function, so only its body changes.
  steps <- 0L
  hessian <- obj$env$spHess
  body(hessian) <- bquote({ .GlobalEnv$steps <- .GlobalEnv$steps + 1L; .(body(hessian)) })
  obj$env$spHess <- hessian
  record <- list()
  timed <- function(type, f) function(p) {
    before <- steps; start <- proc.time()[["elapsed"]]
    value <- f(p)
    record[[length(record) + 1L]] <<- data.frame(type = type, steps = steps - before,
                                                 seconds = proc.time()[["elapsed"]] - start)
    value
  }
  bounds <- fit$par_low_up
  opt <- stats::nlminb(obj$par, timed("value", obj$fn), timed("gradient", obj$gr),
                       lower = bounds[, "lower"], upper = bounds[, "upper"],
                       control = list(iter.max = 2000L, eval.max = 10000L))
  stopifnot(opt$convergence == 0L, abs(opt$objective - fit$opt$objective) < 1e-6)
  saveRDS(do.call(rbind, record), out)
  quit(save = "no")
}

# ---- Driver ------------------------------------------------------------------
source("scripts/plot_helpers.R")  # write_decimal_csv()
out <- if (length(args)) args[1] else "output/speed-evaluations.csv"
rounds <- if (length(args) > 1) as.integer(args[2]) else 3L
jobs <- if (length(args) > 2) as.integer(args[3]) else 1L
if (.Platform$OS.type == "windows") jobs <- 1L
stopifnot(file.exists("R/speed.R"), rounds >= 1L, jobs >= 1L)
version <- unname(read.dcf("DESCRIPTION", "Version")[1, 1])
dir.create(dirname(out), recursive = TRUE, showWarnings = FALSE)
work <- tempfile("alscl-evaluations-"); dir.create(work)
child <- function(model, framework, file) {
  status <- system2(file.path(R.home("bin"), "Rscript"),
    shQuote(c("scripts/benchmark_evaluations.R", "--child", model, framework, file, file.path(work, "cache"))),
    stdout = FALSE, stderr = FALSE)
  if (status != 0L) stop("Search failed: ", model, " ", framework)
  if (file != "-") readRDS(file)
}
models <- c("ALSCL", "ACL"); frameworks <- c("CppAD", "TMBad")
for (model in models) for (framework in frameworks) child(model, framework, "-")
runs <- expand.grid(framework = frameworks, model = models, round = seq_len(rounds), stringsAsFactors = FALSE)
searches <- parallel::mclapply(seq_len(nrow(runs)), function(i) child(runs$model[i], runs$framework[i],
  file.path(work, sprintf("search-%d.rds", i))), mc.cores = jobs, mc.preschedule = FALSE)
failed <- vapply(searches, inherits, logical(1), "try-error")
if (any(failed)) stop(searches[failed][[1]])
rows <- expand.grid(type = c("value", "gradient"), framework = frameworks, model = models, stringsAsFactors = FALSE)
rows <- do.call(rbind, lapply(seq_len(nrow(rows)), function(i) {
  each <- searches[runs$model == rows$model[i] & runs$framework == rows$framework[i]]
  each <- lapply(each, function(z) z[z$type == rows$type[i], ])
  means <- vapply(each, function(z) mean(z$seconds), 0)
  data.frame(model = rows$model[i], framework = rows$framework[i], quantity = rows$type[i],
    evaluations = nrow(each[[1L]]), inner_steps_mean = mean(each[[1L]]$steps),
    seconds_median = stats::median(means), seconds_min = min(means), seconds_max = max(means),
    rounds = rounds, jobs = jobs, ALSCL = version, R = as.character(getRversion()),
    TMB = as.character(utils::packageVersion("TMB")), platform = R.version$platform)
}))
write_decimal_csv(rows, out, row.names = FALSE)
