#' Profile one estimated fixed-effect parameter
#'
#' Computes a likelihood profile. One estimated fixed-effect parameter is fixed
#' at each value of a grid, and the other estimated parameters and the random
#' effects are refitted; the change of the objective shows how well the data
#' determine that parameter. Inputs such as M or survey catchability are not
#' parameters; study them with [fit_scenarios()].
#' @param fit A fitted model that keeps its recipe and its final opt$par.
#' @param parameter One parameter name from names(fit$opt$par), as spelled in
#'   the code, for example "log_Linf". Fixed parameters and random-effect
#'   vectors cannot be profiled.
#'   Letter case does not matter.
#' @param values A nonempty vector of distinct finite grid values.
#' @param scale Scale of values. "natural" uses exp for `log_*` and `mean_log_*`,
#'   plogis for `logit_*` parameters and identity for t0. For a fit with
#'   `correlation_range = "symmetric"`, the natural value of a `logit_*`
#'   parameter is a correlation between -1 and 1 (2 * plogis - 1). For an
#'   ALSCL fit, the natural value of log_t0 is t0 = t0_lower + exp(log_t0),
#'   which must exceed `t0_lower`. Parameter names always remain the internal
#'   names. "internal" uses the working scale (log or logit) directly. Letter
#'   case does not matter.
#' @param ncores Integer. Maximum number of socket workers for the grid.
#'   A single point or a single worker runs in the current session and keeps
#'   its `sd_cores` setting (see [alscl_speed()]). When grid points run in
#'   parallel, each worker computes standard errors on one core. Every fit
#'   keeps the number of sets of starting values (nstarts) of the original fit.
#' @return A list with parameter, scale, grid (including objective, delta_nll,
#'   convergence diagnostics (gradient, Hessian and bounds), warnings and
#'   errors), the named fits without their TMB objects, settings,
#'   reference_objective (the objective of the original fit),
#'   reference_numerical_ok (the convergence diagnostics of the original fit),
#'   elapsed (seconds), model and workers. delta_nll is relative to the
#'   original fit; negative values are not clipped. `workers` is 1 for
#'   sequential fitting. For a parallel grid it gives the number of socket
#'   workers.
#' @details At least one other fixed-effect parameter must be estimated. Grid
#'   values must lie within the optimizer bounds of the original fit. A
#'   natural value obtained by transforming a bound uses that exact bound
#'   on the working scale, avoiding roundoff in the inverse transform. The
#'   other estimated parameters start from the fitted optimum, and fixed
#'   parameters and named NULL releases of the map are kept. Every grid fit
#'   uses the optimizer bounds of the original fit (`fit$par_low_up`) for the
#'   estimated parameters, also the bounds that the original fit derived from M
#'   or the data, such as the upper bound of log_init_Z for a large M (see
#'   [run_acl()]); `settings` holds them in parameters.L and parameters.U. If
#'   the original implementation is unknown or differs from the current one, an
#'   additional refit fixes the parameter at its original estimate. It must
#'   reproduce the original objective to within 1 x 10^-6 in absolute value. If
#'   the original fit passed the convergence diagnostics, this refit must pass
#'   them too. If this check fails, check the inputs and refit the model before
#'   profiling. A delta_nll below -1 x 10^-6 gives a warning to check the
#'   original fit; very small negative differences can come from roundoff.
#'   Check the convergence diagnostics of each grid fit as well. The profile is
#'   conditional on the model and on the fixed parameters. It gives no
#'   confidence interval or chi-square cutoff, and grid fits that fail the
#'   convergence diagnostics stay in grid.
#' @examples
#' \donttest{
#' fit <- run_acl(YTF_example, silent = TRUE)
#' grid <- exp(fit$opt$par[["mean_log_F"]]) * c(0.9, 1, 1.1)
#' p <- profile_model(fit, "mean_log_F", values = grid, scale = "natural")
#' p$grid[, c("value", "objective", "delta_nll", "numerical_ok")]
#' }
#' @export
profile_model <- function(fit, parameter, values, scale = c("natural", "internal"),
                          ncores = 1) {
  .acl_profile_model(fit, parameter, values, scale, ncores)
}

# An archived fit may have been given a recipe after fitting, or a different
# implementation may now be used to compute the profile. Check the objective
# at the fitted parameter before using it as the origin of likelihood ratios.
# A saved fit that already failed the numerical checks can still be profiled
# to find the cause, as a fit of the current version can.
.acl_profile_versions <- function()
  list(ALSCL = as.character(utils::packageVersion("ALSCL")),
       TMB = as.character(utils::packageVersion("TMB")),
       R = as.character(getRversion()))

.acl_profile_check_reference <- function(recipe, center, reference, numerical_ok = TRUE) {
  current <- .acl_profile_versions()
  if (is.null(recipe$provenance) && identical(recipe$versions, current) &&
      is.list(recipe$implementation) &&
      !anyNA(recipe$implementation$model_sources) &&
      identical(recipe$implementation, .acl_implementation(recipe$model)))
    return(invisible(NULL))
  # The recruitment interval may defer report standard errors while
  # searching. The reference must always pass the complete checks.
  old <- options(ALSCL.se_level = "full")
  on.exit(options(old), add = TRUE)
  check <- .acl_batch_fit(center, recipe$model)$fit
  objective <- check$opt$objective
  if (!is.numeric(objective) || length(objective) != 1L || !is.finite(objective) ||
      abs(objective - reference) > 1e-6)
    stop("The profile refit at the original estimate did not reproduce the objective of the ",
         "original fit within 1 x 10^-6. Check the saved recipe and refit the model before profiling.", call. = FALSE)
  if (numerical_ok && !isTRUE(.acl_numerical_ok(check)))
    stop("The saved fit passed the convergence diagnostics, but the profile refit at the original ",
         "estimate failed them. Refit the model before profiling.", call. = FALSE)
  invisible(NULL)
}

.acl_profile_model <- function(fit, parameter, values, scale = c("natural", "internal"),
                               ncores = 1, .pool = NULL) {
  scale <- .acl_match_choice(scale, partial = TRUE)
  ncores <- .acl_positive_integer(ncores, "ncores")
  # Name a failure record or a result that holds several fits or none, and
  # match the element name exactly (`fit$recipe` would find the element
  # `recipes` of a hindcast result).
  .acl_stop_if_failed(fit)
  recipe <- if (is.list(fit)) fit[["recipe"]] else NULL
  if (!is.list(recipe) || !identical(recipe$schema_version, 1L) ||
      !is.list(recipe$args) || !is.character(recipe$model) || length(recipe$model) != 1L ||
      is.na(recipe$model) || !recipe$model %in% c("acl", "alscl"))
    stop("fit must retain a supported fitting recipe; refit with the current package.", call. = FALSE)
  free <- fit$opt$par
  # The name of the parameter in any letter case.
  if (length(parameter) == 1L && is.character(names(free)))
    parameter <- .acl_canonical(parameter, unique(names(free)[!is.na(names(free))]))
  if (!is.character(parameter) || length(parameter) != 1L || is.na(parameter) ||
      !is.numeric(free) || any(!is.finite(free)) ||
      anyNA(names(free)) || sum(names(free) == parameter) != 1L)
    stop("parameter must name one estimated fixed-effect parameter in fit$opt$par; use fit_scenarios() ",
         "for external inputs.", call. = FALSE)
  scalars <- names(create_parameters(recipe$model)$parameters)
  if (!parameter %in% scalars)
    stop("Only fixed-effect parameters can be profiled.", call. = FALSE)
  if (length(free) < 2L)
    stop("Profiling requires at least one other free fixed-effect parameter.", call. = FALSE)
  if (!is.numeric(values) || !is.null(dim(values)) || !length(values) || any(!is.finite(values)) || anyDuplicated(values))
    stop("values must be a nonempty vector of distinct finite numbers.", call. = FALSE)
  internal <- values
  if (scale == "natural") {
    settings <- .acl_scale_settings(fit)
    if (grepl("^logit_", parameter)) {
      low <- if (settings$symmetric) -1 else 0
      if (any(values <= low | values >= 1))
        stop("Natural correlation values must lie strictly between ", low, " and 1.", call. = FALSE)
      internal <- .acl_parameter_transform(parameter, values, inverse = TRUE, settings = settings)
      # For a correlation immediately below 1, (rho + 1) / 2 can round to 1.
      if (settings$symmetric && any(!is.finite(internal))) {
        i <- !is.finite(internal)
        internal[i] <- log1p(values[i]) - log1p(-values[i])
      }
    } else if (grepl("^(log_|mean_log_)", parameter)) {
      low <- if (parameter == "log_t0") settings$t0_lower else 0
      if (any(values <= low))
        stop(if (low == 0) "Natural values must be strictly positive for a log parameter." else
          paste0("Natural t0 values must be above t0_lower = ", low, "."), call. = FALSE)
      internal <- .acl_parameter_transform(parameter, values, inverse = TRUE, settings = settings)
    }
  }
  bounds <- .acl_fit_bounds(fit)
  if (is.null(bounds))
    stop("Original optimizer bounds are unavailable.", call. = FALSE)
  limits <- c(bounds$lower[[parameter]], bounds$upper[[parameter]])
  if (scale == "natural") {
    # Validate on the supplied scale. For a bound given as log(10), for
    # example, also keep accepting 10 even if exp(log(10)) exceeds 10.
    natural <- .acl_parameter_transform(parameter, limits, settings = settings)
    log_scale <- grepl("^(log_|mean_log_)", parameter)
    if (any((values < natural[1L] & !(log_scale & internal == limits[1L])) |
            (values > natural[2L] & !(log_scale & internal == limits[2L]))))
      stop("Profile values must lie within the original optimizer bounds.", call. = FALSE)
    # Even a point just inside the transformed bounds can round outside
    # after inversion. Only correct it after validating its natural value.
    internal[values == natural[1L] | internal < limits[1L]] <- limits[1L]
    internal[values == natural[2L] | internal > limits[2L]] <- limits[2L]
  }
  if (any(!is.finite(internal) | internal < limits[1L] | internal > limits[2L]))
    stop("Profile values must lie within the original optimizer bounds.", call. = FALSE)
  reference <- fit$opt$objective
  if (!is.numeric(reference) || length(reference) != 1L || !is.finite(reference))
    stop("The original fit must have a finite objective.", call. = FALSE)
  reference <- as.numeric(reference)
  if (!is.null(recipe$settings$ALSCL.framework)) {
    old <- options(ALSCL.framework = recipe$settings$ALSCL.framework)
    on.exit(options(old), add = TRUE)
  }
  # Drop map entries of an older archive that release parameters the model
  # does not have, as refit_model() does.
  args <- .acl_resolved_args(.acl_recipe_map_compat(recipe$args, recipe$model), recipe$model)
  # The grid fits start from the estimates. Without explicit bounds, a bound
  # that the fit derived from its default starts (the upper bound of
  # log_init_Z for a large M) would return to its default value, so every
  # grid fit uses the bounds of the fit.
  args <- .acl_with_bounds(args, bounds)
  params <- args$parameters %||% list()
  for (nm in intersect(names(free), scalars)) params[nm] <- list(unname(free[[nm]]))
  mapping <- args$map %||% list()
  mapping[parameter] <- list(factor(NA))
  point <- function(value) {
    candidate <- args
    candidate$parameters <- params
    candidate$parameters[parameter] <- list(unname(value))
    candidate$map <- mapping
    candidate$ncores <- 1L
    candidate$output <- FALSE
    candidate$silent <- TRUE
    candidate
  }
  settings <- lapply(internal, point)
  names(settings) <- paste0("point_", seq_along(values))
  started <- proc.time()[["elapsed"]]
  .acl_profile_check_reference(recipe, point(free[[parameter]]), reference,
                               numerical_ok = isTRUE(.acl_numerical_ok(fit)))
  results <- if (is.null(.pool)) .acl_batch_apply(settings, recipe$model, ncores) else
    .acl_batch_apply(settings, recipe$model, ncores, .pool = .pool)
  names(results) <- names(settings)
  fits <- lapply(results, `[[`, "fit")
  objective <- vapply(fits, function(x) {
    z <- x$opt$objective
    if (is.numeric(z) && length(z) == 1L && is.finite(z)) z else NA_real_
  }, numeric(1))
  grid <- cbind(data.frame(value = values, internal_value = internal,
    objective = unname(objective), delta_nll = unname(objective - reference)),
    .acl_batch_status(results))
  rownames(grid) <- NULL
  if (any(grid$delta_nll < -1e-6, na.rm = TRUE))
    warning("A profile grid fit has a lower objective than the original fit; recheck the original optimum before interpreting the profile.", call. = FALSE)
  list(parameter = parameter, scale = scale, grid = grid, fits = fits,
    settings = settings, reference_objective = reference,
    reference_numerical_ok = .acl_numerical_ok(fit),
    elapsed = unname(proc.time()[["elapsed"]] - started),
    model = recipe$model, workers = .acl_workers(min(ncores, length(settings))))
}
