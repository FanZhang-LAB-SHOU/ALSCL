# Time series of a fitted report used by self_test(). F is summarized over
# ages (ACL) or length bins (ALSCL) at each time step, as in fit_scenarios().
.acl_self_test_series <- function(report, quantity, F_summary, F_name = "F") {
  if (quantity != "F") {
    value <- report[[quantity]]
    if (!is.numeric(value)) return(NULL)
    return(as.numeric(value))
  }
  value <- report[[F_name]]
  if (!is.matrix(value) || !is.numeric(value)) return(NULL)
  if (F_summary == "mean") colMeans(value) else apply(value, 2L, max)
}

# Error relative to the size of the truth: positive for an overestimate
# whatever the sign of the truth (a negative t0 or correlation), NA for a
# truth of zero.
.acl_relative_error <- function(error, truth) ifelse(truth != 0, error / abs(truth), NA_real_)

.acl_self_test_quantile <- function(x, p) {
  x <- x[is.finite(x)]
  if (length(x)) unname(stats::quantile(x, p, names = FALSE)) else NA_real_
}

.acl_self_test_rows <- function(d, key) {
  mean_or_na <- function(x) if (length(x)) mean(x) else NA_real_
  groups <- split(d, d[key], drop = TRUE, lex.order = TRUE)
  rows <- lapply(groups, function(g) {
    valid <- g$numerical_ok & is.finite(g$relative_error)
    re <- g$relative_error[valid]
    covered <- g$covered[g$numerical_ok & !is.na(g$covered)]
    out <- g[1L, key, drop = FALSE]
    cbind(out, data.frame(n_values = length(re),
      median_relative_error = .acl_self_test_quantile(re, .5),
      q10_relative_error = .acl_self_test_quantile(re, .1),
      q90_relative_error = .acl_self_test_quantile(re, .9),
      median_absolute_relative_error = .acl_self_test_quantile(abs(re), .5),
      n_intervals = length(covered), coverage = mean_or_na(covered)))
  })
  out <- do.call(rbind, rows)
  rownames(out) <- NULL
  out
}

#' Self-test a fitted model by refitting it to data simulated from the fit
#'
#' Simulate survey data sets from a fitted ACL or ALSCL model with
#' [simulate_fit()], refit the same model with the same settings to each data
#' set, and compare the estimates with the values used to simulate them. A
#' self-test shows whether the model can estimate its parameters and the
#' population from data like the observed ones when its assumptions hold.
#'
#' @param fit A fitted ACL or ALSCL result with its recipe, including a fit
#'   saved with [save_assessment()] and read with [read_assessment()]. It must
#'   pass the convergence diagnostics (`fit$diagnostics$numerical_ok`).
#' @param nsim Positive integer. Number of simulated data sets (default 20).
#' @param seed Optional nonnegative integer seed for the simulation; see
#'   [simulate_fit()]. The refits are deterministic, so a seed makes the whole
#'   self-test repeatable.
#' @param process `"conditional"` (default) or `"resample"`; see Details.
#'   Letter case does not matter.
#' @param start `"original"` (default) runs each refit from the starting values
#'   of the original fit, with the same number of sets. `"estimates"` runs it
#'   from the estimates of the original fit, the values used to simulate. See
#'   Details. Letter case does not matter.
#' @param nstarts Number of sets of starting values of every refit. NULL
#'   (default) uses the number of the original fit; otherwise a positive
#'   integer.
#' @param ncores Integer. Maximum number of socket workers. Each worker fits
#'   one simulated data set at a time, and the optimization runs of a refit
#'   follow one another.
#' @param quantities Time series to compare, from `"SSB"` (spawning stock
#'   biomass), `"Rec"` (recruitment), `"F"` (fishing mortality rate), `"B"`
#'   (total biomass) and `"N"` (total abundance). Default `c("SSB", "Rec", "F")`.
#'   Letter case does not matter, so `"rec"` gives the same as `"Rec"`.
#' @param F_summary Summary of F over ages (ACL) or length bins (ALSCL) at each
#'   time step: `"mean"` (default), the unweighted mean, or `"apical"`, the
#'   maximum (for ACL the apical F, the maximum F over ages), as in
#'   [fit_scenarios()]. Letter case does not matter.
#' @param conf_level Nominal confidence level of the intervals whose coverage
#'   is reported, strictly between zero and one. Default 0.95.
#' @param interval Form of the interval of a time series. `"lognormal"`
#'   (default) is `exp(log(estimate) +/- z * SE / estimate)`, as in the plots
#'   of the package and in [extract_estimates()]. `"wald"` is
#'   `estimate +/- z * SE`.
#'   Letter case does not matter.
#' @param preserve_missing Logical; passed to [simulate_fit()]. Default TRUE
#'   keeps missing and zero survey cells as they are in the observations.
#' @param silent Logical. Suppress the progress messages of the refits;
#'   default TRUE. As in [run_acl()], the output of the C++ compiler is not
#'   suppressed; it appears the first time a model template is compiled in a
#'   cache folder.
#' @param save_fits Logical; keep the refits (without the TMB object) in the
#'   result. Default FALSE.
#' @param mean_log_R_ci Interval for mean log recruitment, as in
#'   [extract_parameters()]. The default is `"wald"`. Use `"t"` with
#'   `process = "resample"` to check the small-sample approximation when
#'   the recruitment process SD is estimated and its correlation is fixed.
#'   Failed refits have no t interval. Annual recruitment is unchanged.
#' @param recruitment_rho Optional natural-scale recruitment correlation for
#'   generating data with `process = "resample"` as in [simulate_fit()].
#'   The refits still estimate the correlation. Use `start = "original"`, so
#'   that the refits do not start at the generating correlation.
#' @return An object of class `alscl_self_test`, a list with:
#'   \describe{
#'     \item{replicates}{One row per simulated data set: `replicate`,
#'       `elapsed` (seconds), `error`, the convergence diagnostics of the refit
#'       (`convergence_code`, `max_abs_gradient`, `pdHess`, `bound_hit`,
#'       `natural_boundary`, `numerical_ok`, `issues`), `converged`,
#'       `failure_reasons` and `warnings`, as in [summarize_simulations()].}
#'     \item{series}{One row per replicate, quantity and time step: `truth`
#'       (the true value), `estimate`, `std_error`, `conf_low`, `conf_high`,
#'       `error` (estimate minus true value), `relative_error` (error divided
#'       by the absolute value of the true value, so that a positive value is
#'       an overestimate also when the true value is negative), `covered` and
#'       `numerical_ok`.}
#'     \item{parameters}{One row per replicate and estimated fixed-effect
#'       parameter, on the natural scale of [extract_parameters()], with the
#'       same columns.}
#'     \item{by_year}{Summaries of `series` over the replicates that pass the
#'       convergence diagnostics, by quantity and time step: `n_values`,
#'       `median_relative_error`, `q10_relative_error`, `q90_relative_error`
#'       (10th and 90th percentiles), `median_absolute_relative_error`,
#'       `n_intervals` and `coverage`.}
#'     \item{series_summary, parameter_summary}{The same summaries pooled over
#'       the time steps of each quantity, and for each fixed-effect parameter
#'       (with its `truth`).}
#'     \item{screen}{`n_replicates`, `n_errors` (refits that stopped with an
#'       error), `n_converged`, `n_passed` and `pass_rate`, the share of
#'       replicates that pass the convergence diagnostics.}
#'     \item{failures}{Reasons of the replicates that fail the convergence
#'       diagnostics, as in [summarize_simulations()].}
#'     \item{settings}{The arguments used, the model, the number of workers
#'       and the elapsed time in seconds.}
#'     \item{simulation}{The `metadata` of [simulate_fit()].}
#'     \item{fits}{The refits when `save_fits = TRUE`, otherwise NULL.}
#'   }
#'   `summary()` returns the settings, `screen`, `series_summary`,
#'   `parameter_summary` and `failures`; `print()` prints that summary.
#'   [plot_self_test()] draws the relative errors.
#' @details
#'   ## What is simulated
#'
#'   With `process = "conditional"` every data set keeps the fitted
#'   population (the estimated recruitment, fishing mortality and initial
#'   deviations) and only the observation error is drawn again, so the true
#'   values are the estimates of the original fit, the same population in every
#'   replicate. This tests the observation model and the numerical behaviour of
#'   the estimation for that one population. With `process = "resample"` new
#'   recruitment, F and initial deviations are drawn from their estimated
#'   distribution (variances and correlations) before the observations are
#'   drawn, so each replicate has its own population, computed by the model,
#'   and the true values of a time series differ between replicates. This also
#'   tests whether the variances of the random effects can be estimated. Fixed
#'   parameters, the natural mortality rate, survey catchability, growth and
#'   maturity stay as in the original fit in both modes. Relative errors are
#'   computed against the true values of each replicate.
#'
#'   ## True values of the fixed-effect parameters
#'
#'   Except when `recruitment_rho` specifies the generating correlation,
#'   the true value of a fixed-effect parameter is its estimate in the original
#'   fit, in both modes. In conditional mode the deviations are the fitted
#'   values, not a draw from their distribution, and their arithmetic mean need
#'   not be zero. The true values of mean_log_F (log fishing mortality rate)
#'   and mean_log_R (log recruitment) are still the estimates of the original
#'   fit, because at the estimate the mean parameter of an AR(1) process is
#'   close to the weighted mean of the fitted process that the AR(1) density
#'   implies, in which the first and last time steps (and groups) weigh more,
#'   not its arithmetic mean, and a refit that recovers the process recovers
#'   this weighted mean. The level of F and recruitment is measured by the time
#'   series, whose true values are those of the realized process. Parameters
#'   that can trade off with the deviations, for example init_Z with the mean
#'   of the initial deviations, are also better judged by the time series.
#'
#'   ## Refits
#'
#'   For `process = "resample"` with both `mean_log_R` and `logit_log_R`
#'   estimated, `simulation$recruitment_design` records the survey design,
#'   effective fixed values and optimizer bounds. [extract_parameters()]
#'   checks this record before using the refits for a bootstrap interval.
#'
#'   Each refit uses the model, structure, map, fixed values and fixed
#'   inputs of the original fit, from its recipe, and the optimizer bounds of
#'   the original fit (`fit$par_low_up`) for every estimated parameter, also
#'   the bounds that the original fit derived from M or the data, such as the
#'   upper bound of log_init_Z for a large M (see [run_acl()]). Both choices
#'   of `start` therefore use the same bounds. With `start = "original"` it
#'   also uses the starting values of the original fit, with the same number of
#'   sets, so that the refits search for the optimum as the original fit did; a
#'   refit that stops at a local optimum then counts as an error of the
#'   estimates, as it would with real data. With `start = "estimates"` each
#'   refit starts at the values used to simulate. This is the usual setting of
#'   a self-test and is faster, but it can hide local optima and parameters
#'   that the data do not determine, because the optimizer starts near the
#'   answer. Comparing the two shows whether the starting values matter.
#'
#'   ## Summaries
#'
#'   Bias is measured by the median relative error over the replicates
#'   that pass the convergence diagnostics, as in Stock and Miller (2021), and
#'   the median absolute relative error measures the size of the errors. This
#'   differs from the column bias of [summarize_simulations()], which is the
#'   mean of estimate minus true value in the units of the quantity. Refits
#'   that fail the checks stay in `replicates`, `series` and `parameters` but
#'   not in the summaries; read `screen` and `failures` with them. Coverage is
#'   the share of the intervals that contain the true value, for the series
#'   with standard errors (SSB, recruitment, total biomass and abundance; not
#'   the summary of F) and for the fixed-effect parameters, whose interval is
#'   that of [extract_parameters()]. A relative error is not defined when the
#'   true value is zero and is large when the true value is near zero, as for
#'   t0 or a correlation near zero; `error` gives the absolute error.
#'
#'   ## Interpretation
#'
#'   A self-test in which the estimates recover the true values shows that the
#'   model can estimate its parameters from data like these when its
#'   assumptions hold (Deroba et al. 2015). It says nothing about the bias from
#'   a wrong natural mortality rate, survey catchability or growth form, which
#'   for fits to a survey index alone are the main sources of error; testing
#'   those needs simulations from an operating model with different assumptions
#'   ([sim_model()]).
#'
#'   Replicates run on socket workers when `ncores` is greater than 1, as in
#'   [fit_scenarios()]; the results are the same for any number of workers.
#'   Deroba et al. (2015) simulated 100 data sets for each fit to observed data.
#' @references Deroba, J.J., Butterworth, D.S., Methot, R.D., De Oliveira,
#'   J.A.A., Fernandez, C., Nielsen, A., Cadrin, S.X., Dickey-Collas, M.,
#'   Legault, C.M., Ianelli, J., Valero, J.L., Needle, C.L., O'Malley, J.M.,
#'   Chang, Y.-J., Thompson, G.G., Canales, C., Swain, D.P., Miller, D.C.M.,
#'   Hintzen, N.T., Bertignac, M., Ibaibarriaga, L., Silva, A., Murta, A.,
#'   Kell, L.T., de Moor, C.L., Parma, A.M., Dichmont, C.M., Restrepo, V.R.,
#'   Ye, Y., Jardim, E., Spencer, P.D., Hanselman, D.H., Blaylock, J., Mood,
#'   M., Hulson, P.-J.F. (2015).
#'   Simulation testing the robustness of stock assessment models to error:
#'   some results from the ICES strategic initiative on stock assessment
#'   methods. ICES Journal of Marine Science 72, 19-30.
#'   \doi{10.1093/icesjms/fst237}
#'
#'   Stock, B.C., Miller, T.J. (2021). The Woods Hole Assessment Model (WHAM):
#'   a general state-space assessment framework that incorporates time- and
#'   age-varying processes via random effects and links to environmental
#'   covariates. Fisheries Research 240, 105967.
#'   \doi{10.1016/j.fishres.2021.105967}
#' @seealso [simulate_fit()], [summarize_simulations()], [plot_self_test()].
#' @examples
#' \donttest{
#' fit <- run_acl(YTF_example, silent = TRUE)
#' st <- self_test(fit, nsim = 5, seed = 1)
#' st
#' head(st$by_year)
#' plot_self_test(st)
#' }
#' @export
self_test <- function(fit, nsim = 20, seed = NULL, process = c("conditional", "resample"),
                      start = c("original", "estimates"), nstarts = NULL, ncores = 1,
                      quantities = c("SSB", "Rec", "F"), F_summary = c("mean", "apical"),
                      conf_level = .95, interval = c("lognormal", "wald"),
                      preserve_missing = TRUE, silent = TRUE, save_fits = FALSE,
                      mean_log_R_ci = c("wald", "t"), recruitment_rho = NULL) {
  process <- .acl_match_choice(process, partial = TRUE)
  start <- .acl_match_choice(start, partial = TRUE)
  F_summary <- .acl_match_choice(F_summary, partial = TRUE)
  interval <- .acl_match_choice(interval, partial = TRUE)
  mean_log_R_ci <- .acl_match_choice(mean_log_R_ci)
  nsim <- .acl_positive_integer(nsim, "nsim")
  ncores <- .acl_positive_integer(ncores, "ncores")
  if (!is.null(nstarts)) nstarts <- .acl_positive_integer(nstarts, "nstarts")
  z <- .acl_conf_level(conf_level)
  for (nm in c("preserve_missing", "silent", "save_fits")) .acl_check_flag(get(nm), nm)
  allowed <- c("SSB", "Rec", "F", "B", "N")
  quantities <- .acl_canonical(quantities, allowed)
  if (!is.character(quantities) || !length(quantities) || anyNA(quantities) ||
      anyDuplicated(quantities) || any(!quantities %in% allowed))
    stop("quantities must contain distinct names from SSB, Rec, F, B and N, in any letter case.", call. = FALSE)
  # A failure record keeps the message of self_test(); .acl_stop_if_failed()
  # names a result that holds several fits or none (retro_model(),
  # hindcast_model() and the other workflow functions). Element names are
  # matched exactly, because `fit$error` would find the element `errors` of a
  # retrospective result and `fit$recipe` the element `recipes` of a hindcast
  # result.
  if (is.list(fit) && is.null(.acl_result_kind(fit)) &&
      (inherits(fit, "alscl_fit_error") || !is.null(fit[["error"]])))
    stop("fit is a failed fit (", .acl_error_text(fit), "); a self-test needs a fitted model.",
         call. = FALSE)
  .acl_stop_if_failed(fit)
  if (!is.list(fit) || is.null(fit[["recipe"]]))
    stop("self_test() refits the model with the settings of fit, but fit has no recipe. ",
         "Refit it with the current package, or attach its inputs with save_assessment(fit, file, x = ) ",
         "and read it with read_assessment().", call. = FALSE)
  recipe <- .acl_recipe(fit)
  model <- recipe$model
  if (!.acl_numerical_ok(fit))
    stop("The original fit fails the convergence diagnostics (fit$diagnostics$numerical_ok is not TRUE); ",
         "a self-test of that fit would not show what the model can estimate. ",
         "See fit$diagnostics$issues and refit first.", call. = FALSE)
  missing_q <- setdiff(quantities, "F")[!vapply(setdiff(quantities, "F"), function(q)
    is.numeric(fit$report[[q]]) && length(fit$report[[q]]) == length(fit$year), logical(1))]
  if (length(missing_q))
    stop("The report of fit has no time series ", paste(missing_q, collapse = ", "), ".", call. = FALSE)
  # Refits share the source time grid and parameter map. For the process
  # mean, coverage requires new process deviations in every replicate.
  critical <- if (mean_log_R_ci == "t") {
    if (process != "resample")
      stop("Use process = \"resample\" to check the t interval for mean_log_R.", call. = FALSE)
    .acl_recruitment_t(fit, conf_level)
  }
  .acl_check_implementation(recipe)
  if (!is.null(recruitment_rho) && start != "original")
    stop("Use start = \"original\" with recruitment_rho.", call. = FALSE)
  started <- proc.time()[["elapsed"]]
  simulated <- simulate_fit(fit, nsim = nsim, seed = seed, process = process,
                            preserve_missing = preserve_missing, recruitment_rho = recruitment_rho)
  # Natural-scale truth of the estimated scalar parameters: the estimates of
  # the source fit, with any explicit generating correlation substituted.
  settings <- .acl_scale_settings(fit)
  free <- names(fit$opt$par)
  natural <- function(values) vapply(free, function(nm)
    .acl_parameter_transform(nm, values[[nm]], settings = settings), numeric(1))
  overrides <- list(ncores = 1L, output = FALSE, silent = silent)
  if (!is.null(nstarts)) overrides$nstarts <- nstarts
  # The simulated bundles hold the bounds of the source fit (simulate_fit()),
  # so a refit from the estimates keeps a bound that the source fit derived
  # from its default starts. They are set here as well, for every refit.
  bounds <- .acl_fit_bounds(fit)
  fit_settings <- lapply(simulated$simulations, function(s) {
    x <- s$x
    if (start == "estimates") {
      config <- x$fit_config[[model]]
      starts <- config$parameters
      if (is.null(starts)) starts <- list()
      starts[free] <- s$truth$parameters[free]
      config["parameters"] <- list(starts)
      x$fit_config[[model]] <- config
    }
    .acl_with_bounds(.acl_resolved_args(x, model, overrides), bounds)
  })
  previous <- options(recipe$settings)
  on.exit(options(previous), add = TRUE)
  results <- .acl_batch_apply(fit_settings, model, ncores)
  names(results) <- names(simulated$simulations)
  fits <- lapply(results, `[[`, "fit")
  truth <- lapply(simulated$simulations, function(s)
    list(year = as.numeric(fit$year), SSB = as.numeric(s$truth$SSB)))
  status <- summarize_simulations(fits, truth, quantities = "SSB")
  replicates <- status$replicates
  replicates$warnings <- vapply(results, function(r) paste(r$warnings, collapse = "; "), character(1))
  replicates$elapsed <- vapply(results, function(r) r$elapsed, numeric(1))
  ok <- stats::setNames(replicates$numerical_ok, replicates$replicate)

  series <- do.call(rbind, lapply(names(fits), function(id) {
    refit <- fits[[id]]
    target <- simulated$simulations[[id]]$truth
    tab <- refit$est_std
    do.call(rbind, lapply(quantities, function(q) {
      true_value <- .acl_self_test_series(target, q, F_summary)
      estimate <- if (is.null(refit$report)) NULL else
        .acl_self_test_series(refit$report, q, F_summary, if (model == "acl") "F" else "FL")
      Y <- length(fit$year)
      if (is.null(estimate) || length(estimate) != Y) estimate <- rep(NA_real_, Y)
      se <- rep(NA_real_, Y)
      if (q != "F" && length(dim(tab)) == 2L && "Std. Error" %in% colnames(tab)) {
        candidate <- tab[which(rownames(tab) == q), "Std. Error"]
        if (is.numeric(candidate) && length(candidate) == Y) se <- as.numeric(candidate)
      }
      # The interval of the plots, extract_estimates() and
      # summarize_simulations(); a negative standard error has no interval.
      bounds <- .acl_interval(estimate, ifelse(se >= 0, se, NA_real_), interval, z)
      error <- estimate - true_value
      covered <- ifelse(is.finite(bounds$lower) & is.finite(bounds$upper),
                        true_value >= bounds$lower & true_value <= bounds$upper, NA)
      data.frame(replicate = id, quantity = q, year = as.numeric(fit$year), truth = true_value,
        estimate = estimate, std_error = se, conf_low = bounds$lower, conf_high = bounds$upper,
        error = error, relative_error = .acl_relative_error(error, true_value),
        covered = covered, numerical_ok = unname(ok[id]), stringsAsFactors = FALSE)
    }))
  }))
  parameters <- do.call(rbind, lapply(names(fits), function(id) {
    refit <- fits[[id]]
    true_value <- natural(simulated$simulations[[id]]$truth$parameters)
    multiplier <- if (!is.null(critical) && !isTRUE(ok[[id]])) NA_real_ else critical
    table <- if (is.null(refit$error)) tryCatch(
      .acl_extract_parameters(refit, "natural", z, multiplier), error = function(e) NULL) else NULL
    row <- if (is.null(table)) rep(NA_integer_, length(free)) else match(free, table$parameter)
    pick <- function(column) if (is.null(table)) rep(NA_real_, length(free)) else table[[column]][row]
    estimate <- pick("estimate"); low <- pick("conf_low"); high <- pick("conf_high")
    error <- estimate - true_value
    data.frame(replicate = id, parameter = free, truth = unname(true_value), estimate = estimate,
      std_error = pick("std_error"), conf_low = low, conf_high = high, error = error,
      relative_error = .acl_relative_error(error, true_value),
      covered = ifelse(is.finite(low) & is.finite(high),
                       true_value >= low & true_value <= high, NA),
      numerical_ok = unname(ok[id]), stringsAsFactors = FALSE)
  }))
  rownames(series) <- rownames(parameters) <- NULL
  by_year <- .acl_self_test_rows(series, c("quantity", "year"))
  by_year <- by_year[order(match(by_year$quantity, quantities), by_year$year), , drop = FALSE]
  series_summary <- .acl_self_test_rows(series, "quantity")
  series_summary <- series_summary[match(quantities, series_summary$quantity), , drop = FALSE]
  parameter_summary <- .acl_self_test_rows(parameters, "parameter")
  parameter_summary <- parameter_summary[match(free, parameter_summary$parameter), , drop = FALSE]
  parameter_summary <- cbind(parameter_summary["parameter"],
    truth = unname(natural(simulated$simulations[[1L]]$truth$parameters)), parameter_summary[-1L])
  rownames(by_year) <- rownames(series_summary) <- rownames(parameter_summary) <- NULL
  screen <- data.frame(n_replicates = nsim, n_errors = sum(nzchar(replicates$error)),
    n_converged = sum(replicates$converged), n_passed = sum(replicates$numerical_ok),
    pass_rate = mean(replicates$numerical_ok))
  if (process == "resample" && all(c("logit_log_R", "mean_log_R") %in% free))
    simulated$metadata$recruitment_design <- .acl_recruitment_design(fit)
  structure(list(replicates = replicates, series = series, parameters = parameters,
    by_year = by_year, series_summary = series_summary, parameter_summary = parameter_summary,
    screen = screen, failures = status$failures,
    settings = list(model = toupper(model), nsim = nsim, seed = seed, process = process,
      start = start, nstarts = as.integer(fit_settings[[1L]]$nstarts), quantities = quantities,
      F_summary = F_summary, F_group = if (model == "acl") "age" else "length",
      conf_level = conf_level, interval = interval, mean_log_R_ci = mean_log_R_ci,
      recruitment_rho = recruitment_rho,
      preserve_missing = preserve_missing,
      workers = .acl_workers(min(ncores, nsim)),
      elapsed = unname(proc.time()[["elapsed"]] - started), growth_step = fit$growth_step),
    simulation = simulated$metadata, fits = if (save_fits) fits else NULL),
    class = c("alscl_self_test", "list"))
}

#' @rdname self_test
#' @param object,x An `alscl_self_test` object, or its summary for `print()`.
#' @param digits Number of significant digits to print. Default 3.
#' @param ... Not used.
#' @export
summary.alscl_self_test <- function(object, ...) {
  failures <- object$failures
  if (is.data.frame(failures)) failures <- failures[failures$n_replicates > 0L, , drop = FALSE]
  structure(list(settings = object$settings, screen = object$screen,
    series_summary = object$series_summary, parameter_summary = object$parameter_summary,
    failures = failures), class = "summary.alscl_self_test")
}

#' @rdname self_test
#' @export
print.summary.alscl_self_test <- function(x, digits = 3, ...) {
  s <- x$settings
  cat("Self-test of ", s$model, ": ", s$nsim, " data sets simulated with process = \"", s$process,
      "\"; refits with start = \"", s$start, "\" and ", s$nstarts,
      if (isTRUE(s$nstarts == 1)) " set of starting values" else " sets of starting values", "\n", sep = "")
  cat("Refits that pass the convergence diagnostics: ", x$screen$n_passed, " of ", x$screen$n_replicates,
      " (", x$screen$n_errors, " stopped with an error)\n", sep = "")
  if (is.data.frame(x$failures) && nrow(x$failures)) {
    cat("\nReasons for failing the checks:\n")
    print(x$failures, row.names = FALSE)
  }
  cat("\nRelative error of the time series, refits that pass the checks:\n")
  print(x$series_summary, row.names = FALSE, digits = digits)
  if ("F" %in% x$series_summary$quantity)
    cat("F is the ", if (s$F_summary == "mean") "mean" else "maximum", " over ",
        if (s$F_group == "age") "ages" else "length bins", " at each time step.\n", sep = "")
  cat("\nRelative error of the estimated parameters (natural scale), refits that pass the checks:\n")
  print(x$parameter_summary, row.names = FALSE, digits = digits)
  if (identical(s$mean_log_R_ci, "t"))
    cat("The interval for exp(mean_log_R) uses the small-sample t approximation.\n")
  if (!is.null(s$recruitment_rho))
    cat("Recruitment AR(1) used to simulate the surveys:", s$recruitment_rho,
        "(estimated again in each refit).\n")
  cat("\nCoverage is the share of ", 100 * s$conf_level,
      "% intervals that contain the true value.\n", sep = "")
  invisible(x)
}

#' @rdname self_test
#' @export
print.alscl_self_test <- function(x, ...) {
  print(summary(x), ...)
  invisible(x)
}
