# Rscript scripts/validate-recruitment-ci.R OUT [workers] [fraction]
# Independent surveys. Each survey is fitted once and both intervals are
# obtained from that same fit. A fraction < 1 runs a smaller smoke test.
source("scripts/validate-alscl-coverage.R")

recruitment_cases <- function(fraction) {
  design <- data.frame(case = c("base", "short", "long", "correlated", "noisy", "acl"),
    model = c(rep("ALSCL", 5), "ACL"), years = c(12, 8, 20, 12, 12, 12),
    rho = c(.25, .25, .25, .60, .25, .25), obs_sd = c(.18, .18, .18, .18, .30, .18),
    replicates = c(1000, rep(400, 5)), stringsAsFactors = FALSE)
  do.call(rbind, lapply(seq_len(nrow(design)), function(i) {
    k <- seq_len(ceiling(design$replicates[i] * fraction))
    data.frame(design[rep(i, length(k)), 1:5], seed = 600000L + (i - 1L) * 10000L + k,
               first = k == 1L, row.names = NULL)
  }))
}

recruitment_trial <- function(task) {
  x <- generate_case("growth", task$seed, Y = task$years, rho = task$rho,
                     obs_sd = task$obs_sd, model = task$model)
  warnings <- character()
  f <- tryCatch(withCallingHandlers(
    do.call(if (task$model == "ACL") run_acl else run_alscl, x$args),
    warning = function(w) {
      warnings <<- c(warnings, conditionMessage(w))
      invokeRestart("muffleWarning")
    }), error = identity)
  failed <- inherits(f, "error")
  res <- data.frame(task, ok = !failed && isTRUE(f$diagnostics$numerical_ok),
    algorithm = if (failed) NA_character_ else if (task$model == "ACL") "original" else f$algorithm,
    issue = if (failed) conditionMessage(f) else paste(f$diagnostics$issues, collapse = " / "),
    warning = paste(warnings, collapse = " / "), failed = failed,
    true_mean = x$p$mean_log_R, estimate = NA_real_, se = NA_real_, process_sd = NA_real_,
    wald_lower = NA_real_, wald_upper = NA_real_, t_lower = NA_real_, t_upper = NA_real_,
    wald = NA, t = NA)
  if (task$first && !failed) {
    data <- f$obj$env$data
    joint <- ref_tmb_joint(task$model, data, x$p)
    stopifnot(abs(joint$nll - ref_joint_nll(task$model, data, x$p, x$truth)$total) < 1e-8)
    for (q in c("Elog_index", "Rec", "SSB"))
      stopifnot(isTRUE(all.equal(joint$report[[q]], x$truth[[q]],
                                 check.attributes = FALSE, tolerance = 1e-9)))
  }
  if (!res$ok) return(res)
  a <- extract_parameters(f, "internal")
  b <- extract_parameters(f, "internal", mean_log_R_ci = "t")
  i <- which(a$parameter == "mean_log_R")
  sd_name <- if (task$model == "ACL") "log_std_log_R" else "log_sigma_log_R"
  res$process_sd <- exp(f$opt$par[[sd_name]])
  res$estimate <- a$estimate[i]
  res$se <- a$std_error[i]
  res$wald_lower <- a$conf_low[i]
  res$wald_upper <- a$conf_high[i]
  res$t_lower <- b$conf_low[i]
  res$t_upper <- b$conf_high[i]
  res$wald <- res$wald_lower <= res$true_mean & res$true_mean <= res$wald_upper
  res$t <- res$t_lower <= res$true_mean & res$true_mean <= res$t_upper
  n <- task$years
  half <- qt(.975, n - 1) * sqrt(n / (n - 1)) * res$se
  stopifnot(length(i) == 1L, is.finite(res$se), res$se > 0,
            identical(a[-i, ], b[-i, ]), identical(a$estimate, b$estimate),
            identical(a$std_error, b$std_error),
            abs(res$estimate - res$t_lower - half) < 1e-10,
            abs(res$t_upper - res$estimate - half) < 1e-10,
            !res$wald || res$t)
  res
}

summarize_recruitment <- function(results) {
  do.call(rbind, lapply(split(results, results$case), function(group) {
    b <- group[group$ok, ]
    n <- nrow(b)
    if (!n) stop("No valid fit in ", group$case[1])
    err <- b$estimate - b$true_mean
    mcse <- function(x) stats::sd(x) / sqrt(n)
    data.frame(group[1, 1:5], attempts = nrow(group), passed = n, failures = nrow(group) - n,
      bias = mean(err), rmse = sqrt(mean(err^2)), empirical_sd = sd(err), mean_se = mean(b$se),
      process_sd = mean(b$process_sd), wald_hits = sum(b$wald), t_hits = sum(b$t),
      wald = mean(b$wald), t = mean(b$t), wald_mcse = mcse(b$wald), t_mcse = mcse(b$t),
      gain = mean(b$t - b$wald), gain_mcse = mcse(b$t - b$wald),
      wald_width = mean(b$wald_upper - b$wald_lower), t_width = mean(b$t_upper - b$t_lower),
      t_misses_low = sum(b$t_upper < b$true_mean), t_misses_high = sum(b$t_lower > b$true_mean),
      row.names = NULL)
  }))
}

run_recruitment <- function(out, workers = 1L, fraction = 1) {
  stopifnot(workers >= 1L, fraction > 0, fraction <= 1)
  tasks <- recruitment_cases(fraction)
  stopifnot(!anyDuplicated(tasks$seed), dir.create(out, recursive = TRUE, showWarnings = FALSE))
  capture.output(sessionInfo(), file = file.path(out, "session.txt"))
  write.csv(tasks, file.path(out, "plan.csv"), row.names = FALSE)
  cache <- dirname(dirname(ALSCL:::.acl_compile("ALSCL")$dll_path))
  invisible(ALSCL:::.acl_compile("ACL"))
  if (workers > 1L) {
    cl <- parallel::makePSOCKcluster(workers)
    on.exit(parallel::stopCluster(cl))
    parallel::clusterCall(cl, function(path) {
      options(ALSCL.tmb.cache = path)
      source("scripts/validate-recruitment-ci.R")
      NULL
    }, cache)
  }
  ids <- seq_len(nrow(tasks))
  for (batch in split(ids, ceiling(ids / 50L))) {
    jobs <- lapply(batch, function(i) tasks[i, , drop = FALSE])
    rows <- if (workers > 1L) parallel::parLapplyLB(cl, jobs, recruitment_trial) else
      lapply(jobs, recruitment_trial)
    write.table(do.call(rbind, rows), file.path(out, "replicates.csv"), sep = ",",
                row.names = FALSE, col.names = min(batch) == 1, append = min(batch) != 1)
    message(Sys.time(), " ", max(batch), " of ", length(ids), " surveys")
  }
  results <- read.csv(file.path(out, "replicates.csv"),
                      colClasses = c(issue = "character", warning = "character"))
  stopifnot(all(results$seed == tasks$seed), nrow(results) == nrow(tasks))
  summary <- summarize_recruitment(results)
  write.csv(summary, file.path(out, "summary.csv"), row.names = FALSE)
  print(summary, row.names = FALSE)
  if (any(results$failed | nzchar(results$warning))) stop("Inspect errors and warnings in replicates.csv.")
}

if (sys.nframe() == 0L) {
  args <- commandArgs(TRUE)
  run_recruitment(args[1], if (length(args) >= 2L) as.integer(args[2]) else 1L,
                  if (length(args) >= 3L) as.numeric(args[3]) else 1)
}
