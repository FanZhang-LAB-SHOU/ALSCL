# Reuse the checked Hessian implementation where forked processes are supported.
# Socket workers would rebuild the sparse derivative tape, so remain sequential.
.acl_refinement_hessian <- function(obj, par) {
  cores <- min(.acl_cores(), length(par))
  sequential <- function(note) list(value = .acl_sequential_hessian(obj, par),
    method = "sequential", cores = 1L, note = note)
  if (cores <= 1L) return(sequential("one Hessian column or one core"))
  if (.acl_sd_backend() != "fork") return(sequential("forked processes not selected"))
  comparison <- .acl_sdreport_comparison(obj$env$DLL, "fork")
  if (!comparison$ok) return(sequential(comparison$note))
  tryCatch(list(value = .acl_optimhess(obj, par, cores),
    method = "forked processes", cores = as.integer(cores), note = ""),
    acl_parallel_error = function(e) {
      warning("The parallel Hessian of the additional Newton steps failed (", conditionMessage(e),
        "); computing it sequentially.", call. = FALSE)
      sequential(paste("parallel calculation failed:", conditionMessage(e)))
    })
}

# Conservative finishing step; the original optimizer result is kept separately.
.acl_polish <- function(obj, par, lower, upper, enabled = TRUE) {
  history <- data.frame(iteration = integer(), objective = numeric(),
    max_gradient = numeric(), step_scale = numeric())
  hessians <- data.frame(iteration = integer(), method = character(),
    cores = integer(), note = character())
  status <- if (enabled) "not_started" else "disabled"
  # A malformed speed option is an input error. Report it as such here: inside
  # the loop below it would be caught with the numerical failures of the
  # Hessian step and reported as "hessian_unusable".
  if (enabled) .acl_check_speed_options()
  hessian_message <- ""
  evaluate <- function(x) tryCatch({
    value <- obj$fn(x); gradient <- as.numeric(obj$gr(x))
    if (length(value) != 1L || !is.finite(value) ||
        length(gradient) != length(x) || any(!is.finite(gradient))) return(NULL)
    list(value = value, gradient = gradient, mgc = max(abs(gradient)))
  }, error = function(e) NULL)
  initial <- evaluate(par); current <- initial
  if (enabled && is.null(current)) status <- "nonfinite_evaluation"
  # Newton steps with a finite-difference Hessian. A step is accepted when it
  # lowers the largest gradient component and does not raise the objective by
  # more than `tolerance`.
  newton <- function(iterations, tolerance) {
    for (i in iterations) {
      if (current$mgc < 1e-6) {status <<- "gradient_tolerance"; break}
      if (any(par - lower <= 1e-7 | upper - par <= 1e-7)) {
        status <<- "parameter_boundary"; break
      }
      step <- tryCatch({
        calculation <- .acl_refinement_hessian(obj, par)
        hessians <<- rbind(hessians, data.frame(iteration = i,
          method = calculation$method, cores = calculation$cores,
          note = calculation$note))
        h <- calculation$value
        h <- (h + t(h))/2
        if (any(!is.finite(h)))
          stop("The Hessian of the additional Newton steps contains nonfinite entries.", call. = FALSE)
        # chol both checks positive definiteness and avoids an unstable inverse.
        r <- chol(h)
        as.numeric(backsolve(r, forwardsolve(t(r), current$gradient)))
      }, error = function(e) {
        hessian_message <<- conditionMessage(e)
        NULL
      })
      if (is.null(step) || any(!is.finite(step))) {
        status <<- "hessian_unusable"; break
      }
      accepted <- FALSE
      for (scale in 2^-(0:15)) {
        trial <- par - scale * step
        if (any(!is.finite(trial)) || any(trial <= lower | trial >= upper)) next
        candidate <- evaluate(trial)
        if (!is.null(candidate) && candidate$value <= current$value + tolerance(current$value) &&
            candidate$mgc < current$mgc) {
          par <<- trial; current <<- candidate; accepted <- TRUE
          history <<- rbind(history, data.frame(iteration = i,
            objective = current$value, max_gradient = current$mgc, step_scale = scale))
          break
        }
      }
      if (!accepted) {status <<- "no_acceptable_step"; break}
      status <<- if (current$mgc < 1e-6) "gradient_tolerance" else "iteration_limit"
    }
  }
  if (enabled && !is.null(current)) newton(seq_len(5L), function(value) 1e-8)
  # Second pass, only for a fit that would otherwise fail the gradient check
  # (largest component 1e-3 or more). The Laplace objective is reproducible
  # to about 1e-7 because the random-effect mode is found numerically. Where
  # the likelihood is very sharp in one parameter, a gradient of this size
  # corresponds to an objective change far below that precision, and the
  # first pass rejects the full Newton step because the objective appears to
  # rise. The second pass allows a rise within the working precision of the
  # objective, sqrt(machine epsilon) times its size. Iterations 6 to 10 of
  # `history` belong to this pass.
  second_pass <- enabled && !is.null(current) && current$mgc >= 1e-3 &&
    status %in% c("no_acceptable_step", "iteration_limit")
  if (second_pass)
    newton(5L + seq_len(5L), function(value) sqrt(.Machine$double.eps) * max(1, abs(value)))
  # Restore the objective's random-effect mode after Hessian/trial evaluations.
  final <- evaluate(par)
  list(par = par, enabled = enabled, status = status, steps = nrow(history),
    initial_objective = if (is.null(initial)) NA_real_ else initial$value,
    final_objective = if (is.null(final)) NA_real_ else final$value,
    initial_max_gradient = if (is.null(initial)) NA_real_ else initial$mgc,
    final_max_gradient = if (is.null(final)) NA_real_ else final$mgc,
    history = history, hessian_calculations = hessians,
    hessian_message = hessian_message, second_pass = second_pass)
}

# With only the Hessian, TMB still returns the estimates but deliberately
# omits the derived standard errors. With level "none" there is no table.
.acl_valid_est_std <- function(x, level) {
  if (level == "none") return(TRUE)
  if (!is.matrix(x) || !is.numeric(x) || !nrow(x) || ncol(x) < 2L ||
      any(!is.finite(x[, 1L]))) return(FALSE)
  level == "hessian" || (all(is.finite(x[, 2L])) && all(x[, 2L] >= 0))
}

# The optimum and its Hessian can be sound even when a derived quantity
# (for example biomass computed with an extreme weight) or its variance
# overflows. The same checks apply when reading older assessments.
.acl_report_issues <- function(fit) {
  issues <- character()
  if (!all(vapply(fit$report, function(x) !is.numeric(x) || all(is.finite(x)), logical(1))))
    issues <- "nonfinite values in the model report"
  if ((!is.null(fit$est_std) || !is.null(fit$sd_info)) &&
      !.acl_valid_est_std(fit$est_std, fit$sd_info$level %||% "full"))
    issues <- c(issues, "missing or invalid estimates or standard errors")
  issues
}

.acl_fit_diagnostics <- function(fit) {
  par <- fit$opt$par
  rho <- grepl("^logit_", names(par))
  # Standard deviations and coefficients of variation (cv_len, cv_grow):
  # both are zero at the natural-scale boundary.
  cv <- grepl("^log_cv_", names(par))
  sd <- grepl("^log_(std|sigma)", names(par)) | cv
  cov <- fit$vcov
  if (is.matrix(cov) && !is.null(rownames(cov)) && identical(rownames(cov), colnames(cov)) &&
      setequal(names(par), rownames(cov)))
    cov <- cov[names(par), names(par), drop = FALSE]
  has_cov <- is.matrix(cov) && is.numeric(cov) && identical(dim(cov), rep(length(par), 2L)) &&
    all(is.finite(cov)) && all(diag(cov) > 0)
  se <- if (has_cov) sqrt(diag(cov)) else rep(NA_real_, length(par))
  symmetric <- .acl_scale_settings(fit)$symmetric
  screened <- .acl_correlation_screen(par, se, symmetric)
  near <- .acl_check_thresholds$natural_boundary
  natural <- data.frame(parameter = names(par)[rho | sd],
    estimate = c(par)[rho | sd],
    scale = ifelse(rho[rho | sd], "correlation", ifelse(cv[rho | sd], "CV", "SD")),
    near_boundary = rep(FALSE, sum(rho | sd)), row.names = NULL)
  if (nrow(natural)) {
    irho <- natural$scale == "correlation"
    # With correlations between -1 and 1, zero is an interior value.
    natural$estimate[irho] <- if (symmetric) 2 * stats::plogis(natural$estimate[irho]) - 1 else
      stats::plogis(natural$estimate[irho])
    natural$estimate[!irho] <- exp(natural$estimate[!irho])
    natural$near_boundary <- ifelse(irho,
      natural$parameter %in% screened$boundary, natural$estimate <= near)
  }
  correlations <- data.frame(parameter1 = character(), parameter2 = character(), correlation = numeric())
  condition <- NA_real_; covariance_ok <- FALSE
  sd_near_zero <- character()
  if (has_cov) {
    # An SD whose likelihood is flat toward zero stops wherever the optimizer
    # tolerance leaves it, just above or below the natural-boundary threshold.
    # Report an SD estimate within a factor of ten of that threshold when one
    # standard error on the log scale reaches the threshold.
    if (nrow(natural)) {
      log_se <- se[rho | sd]
      sd_near_zero <- natural$parameter[natural$scale == "SD" & !natural$near_boundary &
        natural$estimate <= 1e-3 & natural$estimate * exp(-log_se) <= near]
    }
    eig <- eigen((cov + t(cov))/2, symmetric = TRUE, only.values = TRUE)$values
    covariance_ok <- all(eig > 0)
    if (covariance_ok) condition <- max(eig)/min(eig)
    cor <- stats::cov2cor(cov)
    pairs <- which(upper.tri(cor) & abs(cor) >= .95, arr.ind = TRUE)
    if (nrow(pairs)) correlations <- data.frame(parameter1 = names(par)[pairs[,1]],
      parameter2 = names(par)[pairs[,2]], correlation = cor[pairs])
  }
  issues <- character()
  stationary <- is.finite(fit$max_abs_gradient) && fit$max_abs_gradient < 1e-3
  if (!stationary) issues <- c(issues, "large or nonfinite gradient")
  if (!isTRUE(fit$pdHess) || !covariance_ok) issues <- c(issues, "Hessian or covariance unavailable or not positive definite")
  report_issues <- .acl_report_issues(fit)
  report_ok <- !length(report_issues)
  issues <- c(issues, report_issues)
  if (isTRUE(fit$bound_hit)) issues <- c(issues, "working-scale boundary")
  if (any(natural$near_boundary)) issues <- c(issues, "natural-scale boundary")
  wide_advice <- character()
  if (length(screened$wide)) {
    which_rho <- paste(screened$wide, collapse = ", ")
    issues <- c(issues, paste0("95% Wald interval spans both practical correlation limits (", which_rho, ")"))
    wide_advice <- paste0("The standard error and Wald interval for ", which_rho,
      " are unreliable.", if (length(par) > 1L)
        " Check the likelihood with profile_model() before interpreting the estimated correlation." else "")
  }
  if (nrow(correlations)) issues <- c(issues, "strong parameter correlation (review identifiability)")
  if (length(sd_near_zero)) issues <- c(issues, paste0(
    "SD estimate close to zero with a flat likelihood (", paste(sd_near_zero, collapse = ", "), ")"))
  # Refinement that stopped early leaves estimates that depend on where the
  # optimizer stopped. The 1e-6 tolerance is that of .acl_polish().
  refinement_status <- fit$refinement$status
  refinement_unfinished <- isTRUE(fit$refinement$enabled) &&
    is.character(refinement_status) && length(refinement_status) == 1L &&
    refinement_status %in% c("iteration_limit", "no_acceptable_step", "hessian_unusable",
                             "nonfinite_evaluation") &&
    !(is.finite(fit$max_abs_gradient) && fit$max_abs_gradient < 1e-6)
  if (refinement_unfinished) issues <- c(issues, paste0(
    "additional Newton steps stopped before their gradient tolerance (", refinement_status, ")"))
  # A parameter at its limit in practice is treated as a bound hit: the fit
  # fails the screen. Plausibility notes do not change the verdict. See
  # R/fit_checks.R.
  limits <- .acl_limit_parameters(fit, natural$parameter[natural$near_boundary])
  if (nrow(limits)) issues <- c(issues, paste0(
    if (nrow(limits) > 1L) "parameters at their limit in practice: " else "parameter at its limit in practice: ",
    paste(limits$description, collapse = ", ")))
  # This numerical screen is not a claim of model adequacy or identifiability.
  numerical_ok <- stationary && isTRUE(fit$pdHess) && covariance_ok && report_ok && !isTRUE(fit$bound_hit) &&
    !any(natural$near_boundary) && !nrow(limits) && !length(screened$wide)
  # The verdict does not use the code of nlminb(): the refinement can reach
  # its gradient tolerance after nlminb() stopped at its iteration limit. A
  # nonzero or unavailable code is the first issue of a fit that fails the
  # checks and a note of a fit that passes them, so that summary() does not
  # list it under Issues below "Convergence diagnostics: passed".
  notes <- character()
  optimizer <- .acl_optimizer_code_text(fit, numerical_ok)
  if (length(optimizer)) {
    if (numerical_ok) notes <- optimizer else issues <- c(optimizer, issues)
  }
  if (!is.null(fit$sd_info$t0_step))
    notes <- c(notes, paste("The Hessian used a smaller step for t0 near the recruitment age.",
                            "Wald intervals for t0 may be unreliable near this limit."))
  list(stationary = stationary, covariance_ok = covariance_ok, report_ok = report_ok, numerical_ok = numerical_ok,
    natural_parameters = natural, natural_boundary = any(natural$near_boundary),
    wide_correlation_intervals = screened$wide,
    covariance_condition = condition, high_correlations = correlations, issues = issues,
    notes = notes, sd_near_zero = sd_near_zero, refinement_unfinished = refinement_unfinished,
    thresholds = list(gradient = 1e-3, natural_boundary = near, correlation = .95,
                      sd_near_zero = 1e-3, refinement_gradient = 1e-6),
    limit_parameters = limits, at_limit = nrow(limits) > 0L,
    advice = c(limits$advice, wide_advice, .acl_bound_advice(fit)),
    plausibility = .acl_plausibility(fit), check_thresholds = .acl_check_thresholds)
}

# The code and the message of nlminb() for the diagnostics of a fit; NULL for
# code 0. `passed` is the verdict of the numerical checks: a fit that fails
# them gets the short form for its issues, and a fit that passes them a note
# that says why the code does not change the verdict. The number that
# nlminb() appends to its message is left out, as in compare_models(),
# because it is not an error code.
.acl_optimizer_code_text <- function(fit, passed) {
  code <- fit$convergence_code
  if (length(code) != 1L || is.na(code))
    return(if (passed) "The optimizer code is unavailable; the convergence diagnostics do not use it." else
      "optimizer code unavailable")
  if (isTRUE(code == 0L)) return(NULL)
  # `[[` matches names exactly: `$` would take convergence_code for converge.
  message <- fit[["converge"]] %||% fit[["opt"]][["message"]]
  message <- if (is.character(message) && length(message) == 1L && !is.na(message))
    trimws(sub("\\s*\\([0-9]+\\)\\s*$", "", message)) else ""
  stopped <- paste0("nlminb() stopped with code ", format(code),
                    if (nzchar(message)) paste0(" (", message, ")"))
  if (!passed) return(stopped)
  gradient <- .acl_sentence_number(fit$max_abs_gradient, 3L)
  refined <- isTRUE(fit$refinement$enabled) && identical(fit$refinement$status, "gradient_tolerance") &&
    isTRUE(fit$refinement$steps > 0)
  paste0(stopped, ". ", if (refined)
    paste0("The additional Newton steps then reached their gradient tolerance, with a maximum absolute gradient of ",
           gradient) else paste0("The maximum absolute gradient is ", gradient),
    ", and the fit passes the convergence diagnostics, which do not use the optimizer code.")
}
