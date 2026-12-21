# From the checkout root with this version installed, run
# Rscript scripts/benchmark-recruitment-profile.R [results.csv]
# The clock covers interval extraction after fitting and compilation.
# Compare the same search in all three modes, including every evaluated
# point, the root, its diagnostics and both endpoint records.
source("scripts/validate-recruitment-ar1.R")

benchmark_recruitment_profile <- function() {
  saved <- options("ALSCL.framework", "ALSCL.sd_cores")
  on.exit(options(saved))
  out <- list()
  for (framework in c("CppAD", "TMBad")) {
    alscl_speed(framework = framework, sd_cores = 1L)
    for (seed in c(832001L, 832018L)) {
      x <- ar_inputs(subset(ar_designs, id == "sym08"), seed, .25)
      fit <- ar_fit(x, "ALSCL", verify = TRUE)
      stopifnot(fit$diagnostics$numerical_ok)
      modes <- c("new", "reuse")
      if (seed == 832018L) modes <- rev(modes)
      for (mode in c("serial", modes)) {
        time <- system.time({
          if (mode == "new") {
            p <- ALSCL:::.acl_recruitment_profile(fit, .95, 2L, reuse = FALSE)
          } else {
            tab <- extract_parameters(fit, "internal", mean_log_R_ci = "profile",
                                      ncores = if (mode == "serial") 1L else 2L)
            row <- tab[tab$parameter == "mean_log_R", ]
            p <- list(interval = c(lower = row$conf_low, upper = row$conf_high),
                      cutoff = attr(tab, "cutoff"), n = attr(tab, "profile_n"),
                      points = attr(tab, "profile"), endpoints = attr(tab, "profile_endpoints"))
          }
        })
        if (mode == "serial") ref <- p
        stopifnot(identical(p, ref), all(p$endpoints$status == "verified"),
                  all(p$endpoints$cutoff_error <= 1e-3))
        result <- data.frame(framework, seed, mode, seconds = time[["elapsed"]],
          points = nrow(p$points), lower = p$interval[[1]], upper = p$interval[[2]],
          max_root_error = max(p$endpoints$cutoff_error), identical_to_serial = identical(p, ref))
        print(result, row.names = FALSE)
        out[[length(out) + 1L]] <- result
      }
    }
  }
  do.call(rbind, out)
}

if (sys.nframe() == 0L) {
  path <- commandArgs(TRUE)
  timings <- benchmark_recruitment_profile()
  if (length(path)) write.csv(timings, path[1L], row.names = FALSE)
}
