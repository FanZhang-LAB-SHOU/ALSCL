# Draw the separable stationary Gaussian field used by the fitted TMB models.
# The scale is a marginal SD, not the SD of innovations in either direction.
.acl_simulate_ar1_field <- function(nrow, ntime, phi_group, phi_time, sd) {
  if (any(!is.finite(c(phi_group, phi_time, sd))) ||
      abs(phi_group) >= 1 || abs(phi_time) >= 1 || sd <= 0)
    stop("Process correlations must be strictly between -1 and 1, and marginal SDs must be positive and finite.",
      call. = FALSE)
  z <- matrix(stats::rnorm(nrow * ntime), nrow, ntime)
  if (nrow > 1L) for (g in seq.int(2L, nrow))
    z[g, ] <- phi_group * z[g - 1L, ] + sqrt(1 - phi_group^2) * z[g, ]
  if (ntime > 1L) for (t in seq.int(2L, ntime))
    z[, t] <- phi_time * z[, t - 1L] + sqrt(1 - phi_time^2) * z[, t]
  sd * z
}

# An ACL simulation may need to write the survey-based start explicitly
# when it inherits the original bounds. Honour the marker on a subsequent
# simulation or calibration only if the start still matches this survey.
.acl_survey_linf_rule <- function(args, setup, observations, mid) {
  start <- args$parameters$log_Linf
  isTRUE(setup$linf_from_survey) ||
    (isTRUE(attr(start, "acl_linf_from_survey")) &&
       isTRUE(start == log(1.1 * .acl_survey_length99(observations, mid))))
}

.acl_fit_simulation_setup <- function(fit, process) {
  if (!is.list(fit) || !is.list(fit$report))
    stop("fit must contain a fitted population report and a complete recipe.", call. = FALSE)
  recipe <- .acl_recipe(fit)
  model <- toupper(recipe$model)
  if (!identical(fit$model_type, model))
    stop("fit$model_type must match the saved recipe.", call. = FALSE)
  preflight <- .acl_preflight(recipe$args, recipe$model)
  setup <- preflight$setup
  .acl_validate_survey_fit(fit, .acl_survey_data(recipe$args$data.CatL))
  if (!isTRUE(all.equal(as.numeric(fit$age), as.numeric(setup$data$age))) ||
      !isTRUE(all.equal(as.numeric(fit$len_mid), as.numeric(preflight$prepared$bins$mid))))
    stop("Fitted age and length coordinates must match the saved recipe.", call. = FALSE)
  estimated <- extract_parameters(fit, scale = "internal")
  scalar_names <- names(setup$config$parameters)
  if (!all(scalar_names %in% estimated$parameter))
    stop("The fit must retain all fixed-effect parameter estimates and fixed values.", call. = FALSE)
  parameters <- setup$parameters
  scalars <- stats::setNames(as.list(estimated$estimate[match(scalar_names, estimated$parameter)]), scalar_names)
  if (any(!is.finite(unlist(scalars))))
    stop("Fitted fixed-effect parameters must be finite.", call. = FALSE)
  parameters[scalar_names] <- scalars
  if (process == "resample") {
    restricted <- setup$random[vapply(setup$random, function(nm) {
      mapping <- setup$map[[nm]]
      !is.null(mapping) && (anyNA(mapping) || anyDuplicated(mapping) > 0L)
    }, logical(1))]
    if (length(restricted))
      stop("process = 'resample' does not support fixed or tied random-effect maps: ",
        paste(restricted, collapse = ", "), ". Use process = 'conditional' or fit unrestricted random effects.",
        call. = FALSE)
  }
  list(recipe = recipe, model = model, preflight = preflight,
    parameters = parameters, scalar_parameters = scalars)
}

.acl_simulation_truth <- function(report, parameters, random_effects, model, sigma, year) {
  f_name <- if (model == "ACL") "F" else "FL"
  required <- c("SSB", "Rec", "NL", "Elog_index", f_name)
  if (any(!vapply(required, function(nm) is.numeric(report[[nm]]) &&
      length(report[[nm]]) > 0L && all(is.finite(report[[nm]])), logical(1))))
    stop("Population reports must contain finite SSB, recruitment, abundance, F and expected log indices.",
      call. = FALSE)
  expected <- exp(report$Elog_index + sigma^2 / 2)
  if (any(!is.finite(expected) | expected <= 0))
    stop("The lognormal expected index overflows or underflows the numeric range; simulation is not truncated or floored.",
      call. = FALSE)
  quantities <- intersect(c("N", "B", "SSB", "Rec", "CN", "CB", "NL", "NA", "NLA"), names(report))
  truth <- report[quantities]
  truth$year <- year
  truth$F <- report[[f_name]]
  truth$F_group <- if (model == "ACL") "age" else "length"
  truth$Elog_index <- report$Elog_index
  truth$expected_index <- expected
  truth$observation_sd <- sigma
  truth$parameters <- parameters
  truth$random_effects <- random_effects
  truth
}

#' Simulate survey datasets from a fitted ACL or ALSCL model
#'
#' Simulates survey data sets from a fit under its lognormal observation
#' model, either for the fitted population or after drawing new random
#' effects. Each data set is an input list that can be fitted again, for
#' simulation-estimation experiments and the refits of [self_test()]. The
#' simulation uses the recruitment and fishing mortality processes of the
#' fitted model, not the stock-recruitment relationship of [sim_data()].
#' @param fit A fitted ACL or ALSCL result with its report and complete recipe.
#'   A fit saved with [save_assessment()], which has no TMB object, is
#'   accepted.
#' @param nsim Positive integer. Number of simulated data sets.
#' @param seed Optional nonnegative integer seed. A seed uses the
#'   Mersenne-Twister generator and the Inversion normal sampler and then
#'   restores the generator kind and `.Random.seed` of the session. With the
#'   default Inversion normal sampler of R, the random numbers of the session
#'   then continue as if the call had drawn none. With
#'   `RNGkind(normal.kind = "Box-Muller")`, R keeps the second deviate of
#'   each pair outside `.Random.seed`; after an odd number of normal draws
#'   that deviate is lost, so the next normal deviate of the session
#'   differs. NULL draws from the current random-number stream.
#' @param process "conditional" retains the fitted population and adds only
#'   observation error. "resample" draws new recruitment, fishing-mortality and
#'   initial-population deviations at the fitted fixed-effect parameter values.
#'   Letter case does not matter.
#' @param preserve_missing Logical. If TRUE, original NA observations remain NA
#'   and excluded zeros remain zero. If FALSE, all cells receive positive draws.
#' @param allow_failed_fit Logical. FALSE (default) rejects a fit that failed
#'   the convergence diagnostics, and TRUE accepts it with a warning. A fit that
#'   does not record the checks is accepted, with the status recorded as
#'   unknown, unless its gradient, Hessian or bound status shows a failure,
#'   as in [project_model()]. A stored gradient with an infinite value or
#'   NaN is a failure.
#' @param recruitment_rho Optional natural-scale AR(1) correlation for
#'   generating recruitment deviations with `process = "resample"`. The
#'   original fit must estimate `logit_log_R`. Supply a number strictly between
#'   0 and 1 (between -1 and 1 for a symmetric range). The default NULL uses
#'   the fitted correlation. Only the generating value changes. The original
#'   map, starting values and fishing mortality correlations are retained.
#' @details Both modes hold biology, survey catchability and the specified
#'   fixed-effect parameters fixed across simulations. Neither includes
#'   parameter-estimation uncertainty. In resample mode,
#'   recruitment follows a stationary AR(1), fishing mortality follows the
#'   fitted stationary separable group-by-time AR(1) (or one time series for
#'   F_structure = "year"), and the initial numbers at age have new
#'   independent normal deviations on the log scale in the form of the fit
#'   (`structure$initial_deviations`), accumulated over ages for
#'   `"cumulative"`, the default, or one per age for `"independent"`.
#'   The process scales are marginal SDs; AR(1) innovation SDs are the
#'   marginal SD multiplied by sqrt(1 - phi^2). Recruitment and F use
#'   exp(mean_log + deviation), without a lognormal mean correction.
#'
#'   Resampling evaluates the C++ population model of the package without
#'   optimization. Maps that fix or tie random effects are rejected in this
#'   mode, because the package does not draw from the conditional
#'   distribution of such processes; maps of fixed-effect parameters are
#'   accepted. Conditional simulation accepts both. Observations are
#'   exp(Elog_index + normal error), so exp(Elog_index) is their conditional
#'   median, and expected_index = exp(Elog_index + sigma^2 / 2) is their
#'   conditional arithmetic mean. Numeric overflow or underflow to zero gives
#'   an error, so the distribution and the mask of the observations are never
#'   changed.
#'
#'   Each returned x keeps the fitting settings of the same model. The values
#'   of the fixed-effect parameters that are not estimated are written into
#'   parameters, including values that were derived from the original data, so
#'   a refit to other observations keeps these assumptions. Estimated
#'   fixed-effect parameters keep their original starting values or the rule
#'   used to calculate them. For example, if ACL derived the starting value of
#'   `log_Linf` from the survey, it is recalculated for each simulated survey.
#'   The optimizer bounds (`fit$par_low_up`) are written into parameters.L and
#'   parameters.U, including bounds that the original fit derived from M or the
#'   data (see [run_acl()]), so a refit to other observations or from other
#'   starting values has the bounds of the original fit. The session settings
#'   output, ncores and silent are chosen when the input list is fitted with
#'   run_acl(x) or run_alscl(x). The function does not refit the model
#'   ([self_test()] does) and computes no bootstrap intervals.
#' @return A list with simulations and metadata. Each simulations element has
#'   replicate, x (a complete input list), observations (length by time) and
#'   truth (the true values: population quantities including year, SSB, Rec, NL
#'   and group-specific F; expected log and arithmetic-mean indices;
#'   fixed-effect parameters and random effects). In conditional mode truth
#'   keeps the fitted deviations, and dev_log_N0 is NULL when the report of the
#'   fit lacks it. In resample mode it keeps all three generated deviation
#'   arrays. Metadata records the model, process, seed, RNG kind, coordinates,
#'   original observation mask, original fit status and the explicit
#'   parameter_uncertainty = "none" assumption.
#' @examples
#' \donttest{
#' fit <- run_acl(YTF_example, silent = TRUE)
#' simulated <- simulate_fit(fit, nsim = 3, seed = 42, process = "resample")
#' simulated$simulations[[1]]$truth$SSB
#'
#' # Each simulated data set is an input list that can be fitted again
#' refit <- run_acl(simulated$simulations[[1]]$x, silent = TRUE)
#' refit$report$SSB
#' }
#' @export
simulate_fit <- function(fit, nsim = 1, seed = NULL,
                         process = c("conditional", "resample"),
                         preserve_missing = TRUE, allow_failed_fit = FALSE,
                         recruitment_rho = NULL) {
  .acl_stop_if_failed(fit)
  nsim <- .acl_positive_integer(nsim, "nsim")
  if (!is.null(seed)) seed <- .acl_positive_integer(seed, "seed", minimum = 0L)
  process <- .acl_match_choice(process, partial = TRUE)
  for (name in c("preserve_missing", "allow_failed_fit")) {
    value <- get(name)
    if (!is.logical(value) || length(value) != 1L || is.na(value))
      stop(name, " must be TRUE or FALSE.", call. = FALSE)
  }
  setup <- .acl_fit_simulation_setup(fit, process)
  screen <- .acl_source_screen(fit)
  failed <- isFALSE(screen)
  if (failed) {
    if (!allow_failed_fit)
      stop("The original fit failed the convergence diagnostics. Review summary(fit); ",
        "set allow_failed_fit = TRUE only for exploratory simulation.", call. = FALSE)
    warning("The original fit failed the convergence diagnostics; this exploratory simulation uses that failed fit ",
      "because allow_failed_fit = TRUE.", call. = FALSE)
  }
  if (!is.null(recruitment_rho)) {
    if (process != "resample" || !"logit_log_R" %in% names(fit$opt$par))
      stop("recruitment_rho requires process = \"resample\" and an estimated logit_log_R.",
           call. = FALSE)
    lower <- if (.acl_scale_settings(fit)$symmetric) -1 else 0
    if (!is.numeric(recruitment_rho) || length(recruitment_rho) != 1L ||
        !is.null(dim(recruitment_rho)) ||
        !is.finite(recruitment_rho) || recruitment_rho <= lower || recruitment_rho >= 1)
      stop("recruitment_rho must be one finite value strictly between ", lower, " and 1.",
           call. = FALSE)
    eta <- stats::qlogis((as.numeric(recruitment_rho) - lower) / (1 - lower))
    if (!is.finite(eta))
      stop("recruitment_rho is too close to the correlation limit.", call. = FALSE)
    # Change the joint density and the recorded truth together. The refit
    # still starts from the values in the unmodified source recipe.
    setup$parameters$logit_log_R <- setup$scalar_parameters$logit_log_R <- eta
  }
  parameters <- setup$parameters
  model <- setup$model
  sigma <- exp(parameters[[if (model == "ACL") "log_std_index" else "log_sigma_index"]])
  if (!is.finite(sigma) || sigma <= 0)
    stop("The observation SD must be positive and finite.", call. = FALSE)
  original <- setup$preflight$prepared$observations
  d <- setup$preflight$setup$data
  if (!is.matrix(fit$report$Elog_index) || !identical(dim(fit$report$Elog_index), dim(original)))
    stop("Expected log indices must match the saved observation dimensions.", call. = FALSE)
  if (process == "resample") {
    .acl_check_implementation(setup$recipe)
    # The library of the fit, which the refits of self_test() use as well, so
    # that only one library has to be compiled.
    info <- .acl_compile(model, setup$recipe$settings$ALSCL.framework %||% .acl_framework(model))
    # Simulation needs population reports only, so no derivative tape is needed.
    # A Fun-only object has no $par; use TMB's C++-ordered parameter list.
    evaluator <- TMB::MakeADFun(d, parameters, random = NULL, map = NULL,
      DLL = info$dll_name, type = "Fun", silent = TRUE)
    parameter_order <- names(evaluator$env$parameters)
    scale_prefix <- if (model == "ACL") "log_std_" else "log_sigma_"
    scales <- exp(unlist(parameters[paste0(scale_prefix, c("log_R", "log_F", "log_N0"))]))
    if (any(!is.finite(scales) | scales <= 0))
      stop("Process marginal SDs must be positive and finite.", call. = FALSE)
    settings <- .acl_scale_settings(fit)
    phi <- function(name) .acl_parameter_transform(name, parameters[[name]], settings = settings)
    phi_r <- phi("logit_log_R")
    phi_t <- phi("logit_log_F_y")
    phi_g <- if (nrow(parameters$dev_log_F) == 1L) 0 else
      phi(if (model == "ACL") "logit_log_F_a" else "logit_log_F_l")
  }
  if (!is.null(seed)) {
    restore_rng <- .acl_preserve_rng()
    on.exit(restore_rng(), add = TRUE)
    set.seed(seed, kind = "Mersenne-Twister", normal.kind = "Inversion", sample.kind = "Rejection")
  }
  rng_kind <- RNGkind()
  random_names <- c("dev_log_R", "dev_log_F", "dev_log_N0")
  table_names <- c("data.CatL", "data.wgt", "data.mat")
  # Freeze effective fixed values before replacing the observations. Free
  # parameters keep the source recipe's explicit or data-derived start rule.
  kept <- setdiff(names(setup$recipe$args), c(table_names, "output", "ncores", "silent"))
  refit_config <- setup$recipe$args[kept]
  fixed <- names(setup$scalar_parameters)[vapply(names(setup$scalar_parameters), function(nm) {
    mapping <- setup$preflight$setup$map[[nm]]
    !is.null(mapping) && all(is.na(mapping))
  }, logical(1))]
  if (length(fixed)) refit_config$parameters[fixed] <- setup$scalar_parameters[fixed]
  # Freeze the optimizer bounds of the estimated parameters as well. The
  # source fit derived some of them from its starts, M and observations, so
  # a refit from the estimates (self_test(start = "estimates")) or to other
  # observations would otherwise derive other bounds.
  refit_config <- .acl_with_bounds(refit_config, .acl_fit_bounds(fit, setup$preflight$setup))
  survey_linf <- model == "ACL" && !"log_Linf" %in% fixed &&
    .acl_survey_linf_rule(setup$recipe$args, setup$preflight$setup, original, fit$len_mid)
  simulations <- lapply(seq_len(nsim), function(i) {
    report <- fit$report
    random_effects <- stats::setNames(lapply(random_names, function(nm) report[[nm]]), random_names)
    if (process == "resample") {
      parameters$dev_log_R <- as.numeric(.acl_simulate_ar1_field(1L, d$Y, 0, phi_r, scales[1L]))
      parameters$dev_log_F <- .acl_simulate_ar1_field(nrow(parameters$dev_log_F), d$Y,
        phi_g, phi_t, scales[2L])
      parameters$dev_log_N0 <- stats::rnorm(length(parameters$dev_log_N0), 0, scales[3L])
      report <- evaluator$report(unlist(parameters[parameter_order], use.names = FALSE))
      random_effects <- parameters[random_names]
    }
    truth <- .acl_simulation_truth(report, setup$scalar_parameters,
      random_effects, model, sigma, fit$year)
    observations <- exp(report$Elog_index + matrix(stats::rnorm(d$L * d$Y, 0, sigma), d$L, d$Y))
    if (any(!is.finite(observations) | observations <= 0))
      stop("A simulated observation overflows or underflows to zero; simulation is not truncated or floored.",
        call. = FALSE)
    if (preserve_missing) {
      observations[is.na(original)] <- NA_real_
      observations[!is.na(original) & original == 0] <- 0
    }
    dimnames(observations) <- dimnames(original)
    tables <- setup$recipe$args[table_names]
    tables$data.CatL <- as.data.frame(tables$data.CatL, stringsAsFactors = FALSE, check.names = FALSE)
    tables$data.CatL[-1L] <- as.data.frame(observations, check.names = FALSE)
    # Session settings are not part of the model: output, ncores and silent
    # are chosen when the simulated bundle is fitted.
    tables$fit_config <- stats::setNames(list(refit_config), setup$recipe$model)
    # The upper bound written into the bundle can turn off ACL's survey
    # rule for the start of Linf. Apply that rule to each new survey.
    if (survey_linf) {
      start <- log(1.1 * .acl_survey_length99(observations, fit$len_mid))
      tables$fit_config$acl$parameters$log_Linf <- structure(start, acl_linf_from_survey = TRUE)
    }
    list(replicate = i, x = tables, observations = observations, truth = truth)
  })
  names(simulations) <- paste0("sim_", seq_len(nsim))
  list(simulations = simulations, metadata = list(model = model, nsim = nsim,
    process = process, seed = seed, RNGkind = rng_kind, preserve_missing = preserve_missing,
    parameter_uncertainty = "none", F_structure = setup$preflight$setup$F_structure,
    year = fit$year, age = fit$age, len_mid = fit$len_mid, len_label = fit$len_label,
    observation_mask = is.finite(original) & original > 0,
    recruitment_rho = if (process == "resample") phi_r else NULL,
    source_fit_status = if (failed) "failed" else if (isTRUE(screen)) "passed" else "unknown",
    source_fit_numerical_ok = screen,
    failed_fit_override = failed && allow_failed_fit,
    source_implementation = setup$recipe$implementation))
}
