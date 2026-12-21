#' Profile one free scalar model parameter
#'
#' Computes a likelihood profile. One estimated scalar parameter is fixed at
#' each value of a grid, and the other estimated parameters and the random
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
#'   names. "internal" uses optimizer coordinates directly.
#'   Letter case does not matter.
#' @param ncores Integer. Maximum number of socket workers, each fitting one
#'   grid value. Each of these fits computes its standard errors with one
#'   worker and keeps the number of starts of the original fit.
#' @return A list with parameter, scale, grid (including objective, delta_nll,
#'   numerical diagnostics, warnings and errors), the named fits without
#'   their TMB objects,
#'   settings, reference_objective (the objective of the original fit),
#'   reference_numerical_ok (the numerical checks of the original fit),
#'   elapsed (seconds), model and workers.
#'   delta_nll is relative to the original fit; negative values are not clipped.
#'   workers is the number of socket workers that were used.
#' @details At least one other scalar parameter must be estimated. Grid
#'   values must lie within the optimizer bounds of the original fit. The
#'   other estimated parameters start from the fitted optimum, and fixed
#'   parameters and named NULL releases of the map are kept. Every grid fit
#'   uses the optimizer bounds of the original fit (`fit$par_low_up`) for the
#'   estimated parameters, also the bounds that the original fit derived from
#'   M or the data, such as the upper bound of log_init_Z for a large M (see
#'   [run_acl()]); `settings` holds them in parameters.L and parameters.U.
#'   A delta_nll below -1 x 10^-6 gives a warning to check the original fit; very small
#'   negative differences can come from roundoff. Check the numerical checks
#'   of each grid fit as well. The profile is conditional on the model and on
#'   the fixed parameters. It gives no confidence interval or chi-square
#'   cutoff, and grid fits that fail the numerical checks stay in grid.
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
    stop("parameter must name one free scalar in fit$opt$par; use fit_scenarios() for external inputs.", call. = FALSE)
  scalars <- names(create_parameters(recipe$model)$parameters)
  if (!parameter %in% scalars)
    stop("Only scalar fixed-effect parameters can be profiled.", call. = FALSE)
  if (length(free) < 2L)
    stop("Profiling requires at least one other free scalar parameter.", call. = FALSE)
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
  if (any(internal < bounds$lower[[parameter]] | internal > bounds$upper[[parameter]]))
    stop("Profile values must lie within the original optimizer bounds.", call. = FALSE)
  reference <- fit$opt$objective
  if (!is.numeric(reference) || length(reference) != 1L || !is.finite(reference))
    stop("The reference fit must have a finite objective.", call. = FALSE)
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
  settings <- lapply(internal, function(value) {
    candidate <- args
    candidate$parameters <- params
    candidate$parameters[parameter] <- list(unname(value))
    candidate$map <- mapping
    candidate$ncores <- 1L
    candidate$output <- FALSE
    candidate$silent <- TRUE
    candidate
  })
  names(settings) <- paste0("point_", seq_along(values))
  started <- proc.time()[["elapsed"]]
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
