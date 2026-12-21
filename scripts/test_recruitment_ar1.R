# Rscript scripts/test_recruitment_ar1.R
# Check scoring and denominators with controlled outcomes, without fitting.
source("scripts/summarize-recruitment-ar1.R")

local({
  survey <- list(task = ar_plan(1L)[1L, ], warning = "",
    fit = list(algorithm = "length", diagnostics = list(numerical_ok = FALSE)))
  failed <- ar_compare(survey, NULL, profile = TRUE)
  empty <- ar_summary(failed)
  stopifnot(empty$attempts == 1, empty$passed == 0, empty$failed == 1,
            empty$profile_n == 0, empty$lr_n == 0, empty$open_endpoints == 0,
            is.na(empty$wald), is.na(empty$profile_coverage), is.na(empty$lr_coverage),
            !"profile_hit" %in% names(ar_compare(survey, NULL)))

  # Exercise the scoring code with an independently controlled truth fit
  # and endpoint pair. Only the two expensive fitting calls are replaced.
  score <- ar_profile
  environment(score) <- environment()
  profile_model <- function(...) list(grid = data.frame(delta_nll = delta, numerical_ok = ok))
  extract_parameters <- function(...) {
    if (status[1L] == "error") stop("refit unavailable")
    if (any(status != "verified")) warning("inspect endpoints")
    x <- data.frame(parameter = "mean_log_R", conf_low = lower, conf_high = upper)
    attr(x, "profile_n") <- 12L
    attr(x, "profile_endpoints") <- data.frame(side = c("lower", "upper"),
      status = status, numerical_ok = status == "verified")
    x
  }
  passed <- list(diagnostics = list(numerical_ok = TRUE))
  evaluate <- function() score(passed, 12L, 0)
  status <- c("verified", "verified")
  lower <- -1
  upper <- 1
  delta <- 0
  ok <- TRUE
  a <- evaluate()
  upper <- -.1
  delta <- 20
  b <- evaluate()
  status <- c("search_limit", "parameter_bound")
  lower <- -Inf
  upper <- Inf
  delta <- 0
  ok <- FALSE
  open <- evaluate()
  status <- c("nuisance_bound", "refit_failed")
  lower <- -1
  upper <- NA_real_
  delta <- NA_real_
  unresolved <- evaluate()
  status <- c("error", "error")
  failed_interval <- evaluate()
  stopifnot(is.na(open$profile_hit), open$profile_note == "inspect endpoints",
            is.na(unresolved$profile_hit), failed_interval$profile_note == "refit unavailable")
  s <- ar_profile_summary(rbind(a, b, open, unresolved, failed_interval))
  stopifnot(s$profile_n == 2, s$profile_excluded == 3, s$profile_coverage == .5,
            s$open_endpoints == 2, s$unresolved_endpoints == 1,
            s$nuisance_bound_endpoints == 1, s$profile_errors == 1,
            s$lr_n == 2, s$lr_failed == 3, s$lr_coverage == .5,
            s$lr_finite_n == 3, s$lr_finite_coverage == 2 / 3,
            s$paired_n == 2, s$disagreements == 0)
})
