# Shared numerical screen for consumers of fitted results. A raw optimizer code
# alone is not a verdict: successful refinement can retain a nonzero raw code.
.acl_npar <- function(fit) {
  par <- fit$opt$par %||% fit$obj$par
  if (!is.numeric(par) || !length(par) || any(!is.finite(par))) return(NA_integer_)
  length(par)
}

# Issues and notes stored by ALSCL 2.5.8 and earlier, in the terms used now.
# The phrases are exact, so a text of this version is returned unchanged.
.acl_former_terms <- c(
  "optimizer refinement stopped before its gradient tolerance" =
    "additional Newton steps stopped before their gradient tolerance",
  "The optimizer refinement then reached its gradient tolerance" =
    "The additional Newton steps then reached their gradient tolerance",
  "starts converged to different optima" = "runs from different starting values reached different optima",
  "converged starts; the lowest is reported" = "converged runs; the lowest is reported",
  "optimizer-scale boundary" = "working-scale boundary",
  "numerical checks" = "convergence diagnostics")

.acl_current_terms <- function(x) {
  if (!is.character(x)) return(x)
  for (former in names(.acl_former_terms))
    x <- gsub(former, .acl_former_terms[[former]], x, fixed = TRUE)
  x
}

# Recheck only the screens missing in an older passing assessment. A
# recorded failure stays a failure, even if its cause cannot be reconstructed.
.acl_stored_diagnostics <- function(fit) {
  stored <- fit$diagnostics
  for (element in intersect(c("issues", "notes"), names(stored)))
    if (is.character(stored[[element]])) stored[[element]] <- .acl_current_terms(stored[[element]])
  if (!isTRUE(stored$numerical_ok)) return(stored)
  if (is.null(stored$wide_correlation_intervals) &&
      any(startsWith(names(fit$opt$par) %||% character(), "logit_"))) {
    fit$max_abs_gradient <- .acl_max_gradient(fit)
    current <- tryCatch(.acl_fit_diagnostics(fit), error = function(e) NULL)
    if (length(current$wide_correlation_intervals)) return(current)
  }
  if (is.null(stored$report_ok)) {
    issues <- .acl_report_issues(fit)
    stored$report_ok <- !length(issues)
    if (length(issues)) {
      stored$numerical_ok <- FALSE
      stored$issues <- unique(c(stored$issues, issues))
      # The old optimizer note can explicitly say the fit passes.
      stored$notes <- stored$notes[!grepl("the fit passes the convergence diagnostics", stored$notes, fixed = TRUE)]
    }
  }
  stored
}

.acl_fit_status <- function(fit, error = NULL) {
  scalar <- function(x, default = NA_real_) {
    if (length(x) == 1L && !is.na(x)) x else default
  }
  code <- scalar(fit$convergence_code %||% fit$opt$convergence, NA_integer_)
  gradient <- .acl_max_gradient(fit)
  hessian <- scalar(fit$pdHess, NA)
  boundary <- scalar(fit$bound_hit, NA)
  diagnostics <- .acl_stored_diagnostics(fit)
  if (is.null(diagnostics) && !is.null(fit)) {
    normalized <- fit
    normalized$convergence_code <- code
    normalized$max_abs_gradient <- gradient
    diagnostics <- tryCatch(.acl_fit_diagnostics(normalized), error = function(e) NULL)
  }
  natural <- scalar(diagnostics$natural_boundary, NA)
  objective <- scalar(fit$opt$objective)
  ok <- is.null(error) && isTRUE(diagnostics$numerical_ok) &&
    !is.na(.acl_npar(fit)) &&
    is.finite(objective) && is.finite(gradient) && gradient < 1e-3 &&
    isTRUE(hessian) && identical(boundary, FALSE) && identical(natural, FALSE)
  issues <- diagnostics$issues
  if (is.na(.acl_npar(fit))) issues <- c(issues, "free parameter count unavailable")
  if (!is.finite(objective)) issues <- c(issues, "nonfinite or unavailable objective")
  if (!is.finite(gradient) || gradient >= 1e-3)
    issues <- c(issues, "large or nonfinite gradient")
  # The stored diagnostics already name a Hessian or covariance failure.
  if (!isTRUE(hessian) && !any(grepl("^Hessian", issues)))
    issues <- c(issues, "Hessian unavailable or not positive definite")
  if (is.na(boundary)) issues <- c(issues, "optimizer boundary status unavailable")
  else if (boundary) issues <- c(issues, "working-scale boundary")
  if (is.na(natural)) issues <- c(issues, "natural boundary status unavailable")
  else if (natural) issues <- c(issues, "natural-scale boundary")
  if (is.null(diagnostics)) issues <- c(issues, "convergence diagnostics unavailable")
  if (!is.null(error)) issues <- c(issues, paste0("fit error: ", error))
  data.frame(convergence_code = code, max_abs_gradient = gradient,
    pdHess = hessian, bound_hit = boundary, natural_boundary = natural,
    numerical_ok = ok, issues = paste(unique(issues), collapse = "; "),
    stringsAsFactors = FALSE)
}

# Verdict of the numerical screen of a source fit for project_model() and
# simulate_fit(): the stored diagnostics when the fit has them. An older fit
# without them is FALSE when one of its stored fields shows a failure
# (gradient of 0.001 or more, a gradient with an infinite value or NaN,
# Hessian not positive definite, a bound reached) and NA (unknown)
# otherwise. As in the numerical checks, the optimizer code is not used.
# The gradient is the field that .acl_max_gradient() reads: gradient, or
# else max_abs_gradient or final_outer_mgc. .acl_max_gradient() returns NA
# both for a gradient with an infinite value or NaN and for a fit without a
# gradient, so the infinite value or NaN is checked here. A fit without
# these fields, or with NA (not available) in them, stays unknown.
.acl_source_screen <- function(fit) {
  stored <- .acl_stored_diagnostics(fit)$numerical_ok
  if (is.logical(stored) && length(stored) == 1L && !is.na(stored)) return(stored)
  gradient <- fit$gradient
  if (is.null(gradient)) gradient <- fit$max_abs_gradient
  if (is.null(gradient)) gradient <- fit$final_outer_mgc
  if (is.numeric(gradient) && any(is.infinite(gradient) | is.nan(gradient))) return(FALSE)
  status <- tryCatch(.acl_fit_status(fit), error = function(e) NULL)
  if (is.null(status)) return(NA)
  failed <- (is.finite(status$max_abs_gradient) && status$max_abs_gradient >= 1e-3) ||
    identical(status$pdHess, FALSE) || isTRUE(status$bound_hit) ||
    isTRUE(status$natural_boundary)
  if (failed) FALSE else NA
}

# What a result of a workflow function is, for the message when it is passed
# where one fit is expected; NULL for a fit, a failure record and any other
# object. Names are matched exactly: `$` matches a partial name, so that
# `x$error` finds the element `errors` of a retrospective result.
.acl_result_kind <- function(x) {
  if (!is.list(x) || is.data.frame(x) || inherits(x, c("alscl_fit", "alscl_fit_error")) ||
      !is.null(x[["report"]])) return(NULL)
  if (inherits(x, "alscl_self_test")) return("the result of a self-test (self_test())")
  has <- function(...) all(c(...) %in% names(x))
  if (has("results", "rho_text"))
    return("the result of a retrospective analysis (retro_model(), retro_acl() or retro_alscl())")
  if (has("predictions", "scores")) return("the result of a hindcast cross-validation (hindcast_model())")
  if (has("comparison", "model1_name", "model2_name"))
    return("the result of a model comparison (compare_models())")
  if (has("fits", "status", "estimates")) return("the result of fit_scenarios()")
  if (has("grid", "reference_objective")) return("the result of a likelihood profile (profile_model())")
  if (has("simulations", "metadata")) return("a set of simulated data (simulate_fit())")
  if (has("replicates", "summary_converged"))
    return("a summary of simulation results (summarize_simulations())")
  if (has("trajectories", "fishing_mortality")) return("a projection (project_model())")
  fits <- length(x) > 0L && all(vapply(x, function(element) is.list(element) &&
    (inherits(element, c("alscl_fit", "alscl_fit_error")) || !is.null(element[["report"]])), logical(1)))
  if (fits) return(paste0("a list of ", if (length(x) == 1L) "one fit" else paste(length(x), "fits"),
                          " (for example from sim_model(), sim_acl() or sim_alscl())"))
  NULL
}

# Stop with the recorded error when a batch function returned a failure record
# (class alscl_fit_error, or a list with an error and no report) instead of a
# fitted result, and name the result of a workflow function that holds
# several fits or none.
.acl_stop_if_failed <- function(fit, name = "fit") {
  kind <- .acl_result_kind(fit)
  if (!is.null(kind)) stop(name, " is ", kind, ", not one fit, and cannot be used here.", call. = FALSE)
  if (is.list(fit) && is.null(fit[["report"]]) &&
      (inherits(fit, "alscl_fit_error") || !is.null(fit[["error"]]) || identical(fit[["converge"]], "FAILED"))) {
    error <- fit[["error"]]
    reason <- if (is.character(error) && length(error) == 1L && !is.na(error))
      paste0(" Fit error: ", error) else ""
    stop(name, " is a failed fit without estimates and cannot be used here.", reason, call. = FALSE)
  }
  invisible(fit)
}

# Normalize survey observations once before validating or computing diagnostics.
.acl_survey_data <- function(data.CatL) {
  if (length(dim(data.CatL)) != 2L || ncol(data.CatL) < 2L)
    stop("data.CatL must contain length labels and time columns.", call. = FALSE)
  # Use the same table representation as fitting. In particular, tibble's
  # one-column `[` result is still a table, while factors must retain labels.
  data.CatL <- as.data.frame(data.CatL, stringsAsFactors = FALSE)
  observed <- unname(.acl_numeric_matrix(data.CatL[, -1L, drop = FALSE], "data.CatL", data.CatL[[1L]]))
  if (any(is.infinite(observed)) || any(observed < 0, na.rm = TRUE))
    stop("Survey observations must be numeric, nonnegative and finite, or NA.", call. = FALSE)
  mask <- is.finite(observed) & observed > 0
  if (!any(mask)) stop("No positive finite observations are available.", call. = FALSE)
  years <- suppressWarnings(as.numeric(sub("^X", "", colnames(data.CatL)[-1L])))
  labels <- trimws(as.character(data.CatL[[1L]]))
  list(observed = observed, mask = mask, years = years, labels = labels)
}

# Diagnostics describe the fitted observations. Reject known mismatches rather
# than treating a reordered or changed table as a worse fit. Legacy objects may
# omit metadata, so return the missing evidence separately from actual errors.
.acl_validate_survey_fit <- function(m, survey, label = "Model") {
  observed <- survey$observed; mask <- survey$mask
  fail <- function(part, detail = NULL) {
    if (!is.null(detail) && identical(label, "Model")) stop(detail, call. = FALSE)
    stop(label, " does not match data.CatL: ", part, ".", call. = FALSE)
  }
  name <- if (identical(label, "Model")) "model_result" else label
  kind <- .acl_result_kind(m)
  if (!is.null(kind)) stop(name, " is ", kind, ", not one fit, and cannot be used here.", call. = FALSE)
  log_predicted <- if (is.list(m)) m[["report"]][["Elog_index"]] else m$report$Elog_index
  # A failure record from a batch function has no report. Name the failed fit
  # and its error; the survey table is not the problem. Names are matched
  # exactly (see .acl_result_kind()).
  if (is.null(log_predicted) && is.list(m) && (!is.null(m[["error"]]) || identical(m[["converge"]], "FAILED"))) {
    error <- m[["error"]]
    reason <- if (is.character(error) && length(error) == 1L && !is.na(error))
      paste0(" Fit error: ", error) else ""
    stop(name, " is a failed fit without estimates and cannot be used here.", reason, call. = FALSE)
  }
  if (!identical(dim(log_predicted), dim(observed)))
    fail("prediction dimensions", "Observed and predicted dimensions differ.")
  if (!is.numeric(log_predicted) || any(!is.finite(log_predicted[mask])) ||
      any(!is.finite(exp(log_predicted[mask]))))
    fail("nonfinite predictions", "Predictions are non-finite at observed cells.")
  unknown <- character()
  missing <- function(part) paste(tolower(label), part, "unavailable")
  if (is.null(m$year)) unknown <- c(unknown, missing("time metadata"))
  else if (!is.numeric(m$year) || length(m$year) != length(survey$years) ||
           any(!is.finite(m$year)) || any(!is.finite(survey$years)) ||
           any(abs(m$year - .acl_fit_times(survey$years, m$growth_step)) > 1e-8)) fail("time columns")
  if (is.null(m$len_label)) unknown <- c(unknown, missing("length labels"))
  else if (!identical(trimws(as.character(m$len_label)), survey$labels))
    fail("length labels/order")
  if (is.null(m$observations)) {
    unknown <- c(unknown, missing("original observations"))
  } else {
    stored <- m$observations
    if (!identical(dim(stored), dim(observed))) fail("observation dimensions")
    if (!is.numeric(stored) || any(is.infinite(stored)) || any(stored < 0, na.rm = TRUE))
      fail("invalid stored observations")
    stored_mask <- is.finite(stored) & stored > 0
    if (!identical(unname(stored_mask), unname(mask))) fail("observation mask")
    # The likelihood uses each positive observation on the log scale. Compare
    # relative differences per cell, even for values much smaller than one.
    fitted_values <- stored[mask]
    supplied_values <- observed[mask]
    if (any(abs(fitted_values - supplied_values) >
            1e-12 * pmax(fitted_values, supplied_values))) fail("observation values")
  }
  unknown
}

# With old objects lacking metadata, retain raw statistics but withhold an
# automatic preference because comparability is unknown.
.acl_comparison_data <- function(models, data.CatL) {
  survey <- .acl_survey_data(data.CatL)
  unknown <- as.character(unlist(lapply(seq_along(models), function(i)
    .acl_validate_survey_fit(models[[i]], survey, paste("Model", i))), use.names = FALSE))
  list(verified = !length(unknown), issues = unknown, n_obs = sum(survey$mask))
}
