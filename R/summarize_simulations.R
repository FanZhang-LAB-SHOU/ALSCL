#' Summarize simulation bias, uncertainty coverage and fitting failures
#'
#' Compares the estimates of fits to simulated replicates with the true
#' values of the simulation, and returns the bias, the root mean square
#' error (RMSE) and the coverage of the confidence intervals of each
#' quantity, together with the number and the reasons of the fits that
#' failed. Use it to judge how well a model recovers a known population.
#'
#' @param fits Named list of fitted results or error records, such as the
#'   output of sim_model().
#' @param truth Named list of the true values, with exactly the same replicate
#'   names as fits. Each element supplies year and a finite vector for every
#'   requested quantity. The time coordinates must match the fitted time steps;
#'   values are never recycled. Time coordinates and quantity values must be
#'   numeric vectors, not matrices or arrays; grouped quantities must be
#'   aggregated explicitly before calling.
#' @param quantities Time-series quantities to assess, from SSB, Rec, B, N, CN, CB.
#'   Letter case does not matter, so \code{"rec"} gives the same as \code{"Rec"}.
#'   ACL fits do not report CB; a quantity that none of the fits reports is
#'   an error.
#' @param conf_level Nominal confidence level of the intervals based on
#'   reported standard errors, strictly between zero and one. The returned
#'   coverage is the observed fraction of usable intervals containing the true
#'   value.
#' @param interval Form of the interval whose coverage is reported.
#'   `"lognormal"` (default) is `exp(log(estimate) +/- z * SE / estimate)`, as
#'   in [extract_estimates()], the plots of the package and [self_test()].
#'   `"wald"` is `estimate +/- z * SE`.
#'   Letter case does not matter.
#' @return A list with summary (pooled over replicates and time by quantity),
#'   replicates (whether the fit passes the convergence diagnostics, elapsed
#'   seconds and errors), estimates (one row per replicate, quantity and time
#'   step, with the true value in the column truth and the estimate, including
#'   failed or invalid fits), conf_level (the confidence level used),
#'   summary_converged and failures. Summary denominators distinguish attempted
#'   replicates, valid fits, valid estimate pairs and usable intervals. In
#'   summary, bias is the mean of estimate minus true value, in the units of
#'   the quantity; relative_bias is the mean of (estimate - true value) / true
#'   value; rmse is the square root of the mean of (estimate - true value)^2;
#'   coverage is the fraction of usable intervals that contain the true value.
#'   Each is pooled over the replicates and the time steps. Bias and RMSE use
#'   valid estimate pairs; coverage uses only valid fits with available finite
#'   standard errors. These are not the statistics of [self_test()], which
#'   reports the median relative error, (estimate - true value) / |true value|,
#'   and its percentiles. summary_converged repeats the statistics of summary
#'   for all converged fits, whether or not they pass the convergence
#'   diagnostics. failures counts the replicates that fail the checks, by
#'   reason; n_replicates is the number of replicates with that reason and
#'   n_sole the number for which it is the only reason. In replicates,
#'   converged marks converged fits and failure_reasons lists the reasons of
#'   each replicate. In estimates, converged and covered_converged give the
#'   same information for each estimate pair.
#' @details Fits that fail the convergence diagnostics stay in the output but do
#'   not enter bias, RMSE or coverage, so read the summary together with the
#'   failure rate. Missing uncertainty does not count as a failed interval.
#'   A converged fit returned no error and has a finite objective and a
#'   maximum absolute gradient below 0.001, the gradient threshold of the
#'   convergence diagnostics. Such a fit can still fail the checks, for example
#'   because an estimated correlation or standard deviation lies at a
#'   natural-scale boundary or the Hessian is not positive definite. Compare
#'   summary with summary_converged to see whether the fits that fail the
#'   checks change bias, RMSE or coverage, and read failures before treating
#'   the failure rate as a convergence rate.
#'   Relative bias leaves out true values of zero. F and quantities by age or
#'   length are not summarized, because a summary over ages or lengths needs
#'   its own definition and uncertainty. Replicates simulated from an
#'   operating model are not a parametric bootstrap of a fit.
#' @examples
#' \donttest{
#' # Simulate two replicates of a ten-year survey and fit ACL to each
#' pa <- initialize_params(species = "flatfish", nyear = 12, burn_in = 2)
#' folder <- tempfile("simulation")
#' bio <- sim_cal(pa)
#' sims <- lapply(1:2, function(i)
#'   sim_data(bio, pa, iter_range = i, output_dir = folder))
#' cfg <- YTF_example$fit_config$acl
#' fits <- sim_acl(iter_range = 1:2, sim_data_path = folder, output_dir = folder,
#'   parameters = cfg$parameters, map = cfg$map)
#'
#' # Simulated spawning stock biomass (SSB) and recruitment of each replicate,
#' # named like the fits
#' truth <- lapply(sims, function(sm)
#'   list(year = sm$years, SSB = as.numeric(sm$SSB), Rec = as.numeric(sm$Rec)))
#' names(truth) <- names(fits)
#' performance <- summarize_simulations(fits, truth, quantities = c("SSB", "Rec"))
#' performance$summary
#' unlink(folder, recursive = TRUE)
#' }
#' @export
summarize_simulations <- function(fits, truth, quantities = c("SSB", "Rec"), conf_level = .95,
                                  interval = c("lognormal", "wald")) {
  z <- .acl_conf_level(conf_level)
  interval_form <- .acl_match_choice(interval, partial = TRUE)
  named <- function(x) is.list(x) && !is.data.frame(x) && length(x) &&
    !is.null(names(x)) && !anyNA(names(x)) && all(nzchar(names(x))) && !anyDuplicated(names(x))
  numeric_vector <- function(x) is.numeric(x) && !is.complex(x) && is.null(dim(x))
  if (!named(fits) || !named(truth) || !setequal(names(fits), names(truth)))
    stop("fits and truth must be nonempty lists with identical unique replicate names.", call. = FALSE)
  series <- c("SSB", "Rec", "B", "N", "CN", "CB")
  quantities <- .acl_canonical(quantities, series)
  if (!is.character(quantities) || !length(quantities) || anyNA(quantities) ||
      anyDuplicated(quantities) || any(!quantities %in% series))
    stop("quantities must contain distinct time-series names: SSB, Rec, B, N, CN or CB, in any letter case.",
         call. = FALSE)
  truth <- truth[names(fits)]
  # A quantity that no fit with a report holds (CB of ACL fits) would give
  # an empty summary that looks complete.
  reported <- Filter(function(fit) is.list(fit) && is.list(fit$report), fits)
  if (length(reported)) {
    absent <- quantities[vapply(quantities, function(q)
      all(vapply(reported, function(fit) is.null(fit$report[[q]]), logical(1))), logical(1))]
    if (length(absent)) {
      models <- unique(unlist(lapply(reported, function(fit) fit$model_type)))
      stop(.acl_word_list(absent), if (length(absent) > 1L) " are" else " is", " not reported by ",
           if (length(models)) paste(paste(models, collapse = " and "), "fits") else "these fits",
           "; leave ", if (length(absent) > 1L) "them" else "it", " out of quantities.", call. = FALSE)
    }
  }
  statuses <- rows <- vector("list", length(fits))
  for (i in seq_along(fits)) {
    fit <- fits[[i]]; target <- truth[[i]]; id <- names(fits)[i]
    if (!is.list(target)) stop("Each truth entry must be a list.", call. = FALSE)
    year <- target$year
    if (!numeric_vector(year) || !length(year) ||
        any(!is.finite(year)) || any(diff(year) <= 0))
      stop("Truth year must be a finite increasing numeric vector for ", id, call. = FALSE)
    for (q in quantities) if (!numeric_vector(target[[q]]) || length(target[[q]]) != length(year) ||
                             any(!is.finite(target[[q]])))
      stop("Truth quantity ", q, " must match the time coordinates as a finite numeric vector for ",
        id, call. = FALSE)
    if (!is.list(fit)) stop("Every fit must be a fitted result or error list.", call. = FALSE)
    # The result of a workflow function holds several fits or none. It would
    # otherwise count as a failed fit, for example through fit$error, which
    # partially matches the element errors of a retrospective result.
    kind <- .acl_result_kind(fit)
    if (!is.null(kind))
      stop("fits[[\"", id, "\"]] is ", kind, ", not one fit, and cannot be used here.", call. = FALSE)
    status <- .acl_fit_status(fit, error = fit$error)
    elapsed <- fit$elapsed
    if (!is.numeric(elapsed) || length(elapsed) != 1L || !is.finite(elapsed) || elapsed < 0) elapsed <- NA_real_
    objective <- fit$opt$objective
    stationary <- is.finite(status$max_abs_gradient) && status$max_abs_gradient < 1e-3
    converged <- is.null(fit$error) && stationary &&
      is.numeric(objective) && length(objective) == 1L && is.finite(objective)
    reasons <- if (isTRUE(status$numerical_ok)) character() else if (!is.null(fit$error)) "fit error" else c(
      if (!stationary) "large or nonfinite gradient",
      if (!isTRUE(status$pdHess)) "Hessian unavailable or not positive definite",
      if (isTRUE(status$bound_hit)) "working-scale boundary",
      if (isTRUE(status$natural_boundary)) "natural-scale boundary",
      if (grepl("limit in practice", status$issues, fixed = TRUE)) "parameter at its limit in practice")
    if (!isTRUE(status$numerical_ok) && !length(reasons)) reasons <- "other"
    statuses[[i]] <- cbind(data.frame(replicate = id, elapsed = elapsed,
      error = fit$error %||% "", stringsAsFactors = FALSE), status,
      data.frame(converged = converged, failure_reasons = paste(reasons, collapse = "; "),
                 stringsAsFactors = FALSE))
    if (!is.null(fit$report) && is.null(fit$year))
      stop("Fit time coordinates are unavailable for ", id, call. = FALSE)
    if (!is.null(fit$year) && (!numeric_vector(fit$year) || length(fit$year) != length(year) ||
        any(!is.finite(fit$year)) || any(abs(fit$year - year) > 1e-8)))
      stop("Fit and truth time coordinates differ for ", id,
        "; both must be numeric vectors.", call. = FALSE)
    rows[[i]] <- do.call(rbind, lapply(quantities, function(q) {
      value <- fit$report[[q]]
      if (is.null(value)) value <- rep(NA_real_, length(year))
      else if (!numeric_vector(value) || length(value) != length(year))
        stop("Fit quantity ", q, " does not match truth coordinates as a numeric vector for ",
          id, call. = FALSE)
      se <- rep(NA_real_, length(year)); tab <- fit$est_std
      if (length(dim(tab)) == 2L && !is.null(rownames(tab)) && "Std. Error" %in% colnames(tab)) {
        candidate <- tab[which(rownames(tab) == q), "Std. Error"]
        if (is.numeric(candidate) && length(candidate) == length(year))
          se[is.finite(candidate) & candidate >= 0] <- candidate[is.finite(candidate) & candidate >= 0]
      }
      bounds <- .acl_interval(value, se, interval_form, z)
      low <- bounds$lower; high <- bounds$upper
      valid <- isTRUE(status$numerical_ok) & is.finite(value)
      interval <- valid & is.finite(low) & is.finite(high)
      covered <- rep(NA, length(year))
      covered[interval] <- target[[q]][interval] >= low[interval] & target[[q]][interval] <= high[interval]
      interval_converged <- converged & is.finite(value) & is.finite(low) & is.finite(high)
      covered_converged <- rep(NA, length(year))
      covered_converged[interval_converged] <- target[[q]][interval_converged] >= low[interval_converged] &
        target[[q]][interval_converged] <= high[interval_converged]
      data.frame(replicate = id, quantity = q, year = year, truth = target[[q]],
        estimate = as.numeric(value), std_error = se, conf_low = low, conf_high = high,
        numerical_ok = isTRUE(status$numerical_ok), valid_pair = valid, covered = covered,
        converged = converged, covered_converged = covered_converged,
        stringsAsFactors = FALSE)
    }))
  }
  replicates <- do.call(rbind, statuses)
  estimates <- do.call(rbind, rows)
  summary <- do.call(rbind, lapply(quantities, function(q) {
    d <- estimates[estimates$quantity == q, , drop = FALSE]
    error <- d$estimate[d$valid_pair] - d$truth[d$valid_pair]
    relative <- d$valid_pair & d$truth != 0
    mean_or_na <- function(value) if (length(value)) mean(value) else NA_real_
    data.frame(quantity = q, n_replicates = length(fits), n_valid_fits = sum(replicates$numerical_ok),
      failure_rate = mean(!replicates$numerical_ok), n_points = nrow(d),
      n_valid_pairs = length(error), n_relative_pairs = sum(relative),
      n_intervals = sum(!is.na(d$covered)), bias = mean_or_na(error),
      relative_bias = mean_or_na((d$estimate[relative] - d$truth[relative]) / d$truth[relative]),
      rmse = sqrt(mean_or_na(error^2)), coverage = mean_or_na(d$covered[!is.na(d$covered)]),
      mean_elapsed = mean_or_na(replicates$elapsed[is.finite(replicates$elapsed)]))
  }))
  mean_or_na <- function(value) if (length(value)) mean(value) else NA_real_
  summary_converged <- do.call(rbind, lapply(quantities, function(q) {
    d <- estimates[estimates$quantity == q, , drop = FALSE]
    pair <- d$converged & is.finite(d$estimate)
    error <- d$estimate[pair] - d$truth[pair]
    relative <- pair & d$truth != 0
    data.frame(quantity = q, n_replicates = length(fits),
      n_converged_fits = sum(replicates$converged), n_valid_pairs = length(error),
      n_relative_pairs = sum(relative), n_intervals = sum(!is.na(d$covered_converged)),
      bias = mean_or_na(error),
      relative_bias = mean_or_na((d$estimate[relative] - d$truth[relative]) / d$truth[relative]),
      rmse = sqrt(mean_or_na(error^2)),
      coverage = mean_or_na(d$covered_converged[!is.na(d$covered_converged)]))
  }))
  reason_levels <- c("fit error", "large or nonfinite gradient",
    "Hessian unavailable or not positive definite", "working-scale boundary",
    "natural-scale boundary", "parameter at its limit in practice", "other")
  reason_list <- strsplit(replicates$failure_reasons, "; ", fixed = TRUE)
  failures <- data.frame(reason = reason_levels,
    n_replicates = vapply(reason_levels, function(reason)
      sum(vapply(reason_list, function(x) reason %in% x, logical(1))), integer(1)),
    n_sole = vapply(reason_levels, function(reason)
      sum(vapply(reason_list, function(x) identical(x, reason), logical(1))), integer(1)),
    stringsAsFactors = FALSE)
  rownames(replicates) <- rownames(estimates) <- rownames(summary) <- NULL
  rownames(summary_converged) <- rownames(failures) <- NULL
  list(summary = summary, replicates = replicates, estimates = estimates,
       conf_level = conf_level, summary_converged = summary_converged, failures = failures)
}
