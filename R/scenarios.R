# Apply FUN over X on socket workers (or sequentially for one worker). Shared by
# the scenario, profile, hindcast, retrospective and simulation batches. The
# model is compiled in the parent so that workers never write the same cache,
# once with each automatic-differentiation library in `.frameworks` (NULL: the
# library of the session's setting).
# With one worker the fits run in this process and keep the session's setting
# for standard errors (ALSCL.sd_cores). Socket workers compute standard errors
# on one core each (.acl_worker_options()), so processes do not multiply. The
# results are identical in both cases. Workers also receive the caller's
# standard-error level (see .acl_se_level()), so that a workflow that scopes
# options(ALSCL.se_level = ) gets the same level in both modes.
.acl_cluster_lapply <- function(X, FUN, ncores, model, ..., .pool = NULL, .frameworks = NULL) {
  ncores <- .acl_workers(min(.acl_positive_integer(ncores, "ncores"), length(X)))
  if (ncores == 1L) {
    # The fits run in this process: notes about default behaviour are shown
    # once for the batch, not once per fit (see .acl_notes_begin()).
    .acl_notes_begin()
    on.exit(.acl_notes_end(), add = TRUE)
    return(lapply(X, FUN, ...))
  }
  # Only the successive batches of one profile can share workers. All
  # batches use the same model, framework and compiled template. Endpoint
  # verification can request full standard errors after a Hessian-only search.
  cl <- .pool$cl
  if (is.null(cl)) {
    for (framework in .frameworks %||% .acl_framework(model))
      info <- .acl_compile(toupper(model), framework)
    cl <- .acl_start_fit_workers(ncores, cache = dirname(dirname(info$cpp_path)),
      settings = c(.acl_worker_options(), list(ALSCL.se_level = .acl_se_level(),
                                               ALSCL.delta_method = .acl_delta_method(),
                                               ALSCL.hessian_memory = .acl_hessian_limit())))
    if (is.null(.pool)) {
      on.exit(parallel::stopCluster(cl), add = TRUE)
    } else {
      .pool$cl <- cl
      .pool$se_level <- .acl_se_level()
    }
  } else if (!identical(.pool$se_level, .acl_se_level())) {
    parallel::clusterCall(cl, base::options, ALSCL.se_level = .acl_se_level())
    .pool$se_level <- .acl_se_level()
  }
  parallel::parLapply(cl, X, FUN, ...)
}

# Run independent assessment tasks with one parallel layer. Results are portable
# in both modes: a TMB external pointer cannot be sent back from a socket worker.
.acl_batch_fit <- function(args, model) {
  started <- proc.time()[["elapsed"]]
  warnings <- character()
  result <- tryCatch(withCallingHandlers({
    value <- .acl_with_t0_sources(args, do.call(if (model == "acl") run_acl else run_alscl, args))
    value$obj <- NULL
    value
  }, warning = function(w) {
    warnings <<- c(warnings, conditionMessage(w))
    invokeRestart("muffleWarning")
  }), error = function(e) .acl_fit_error(conditionMessage(e)))
  list(fit = result, elapsed = unname(proc.time()[["elapsed"]] - started),
       pid = Sys.getpid(), warnings = unique(warnings))
}

.acl_batch_apply <- function(settings, model, ncores, .pool = NULL) {
  # Messages of fits on socket workers do not reach the user, so the notes on
  # single starts, on a part of the set "von_bertalanffy" and on the start of
  # mean_log_R with survey_q_age are given here, once, for fits that are not
  # silent.
  workers <- .acl_workers(min(.acl_positive_integer(ncores, "ncores"), length(settings)))
  if (workers > 1L && any(vapply(settings, function(args)
        !isTRUE(args$silent) && isTRUE(args$nstarts == 1L), logical(1))))
    .acl_single_start_note(1L, FALSE)
  if (workers > 1L)
    for (args in settings)
      if (!isTRUE(args$silent) && .acl_partial_set_note(args$structure, model, FALSE)) break
  if (workers > 1L)
    for (args in settings)
      if (!isTRUE(args$silent) &&
          .acl_q_age_start_note(.acl_q_age_start_shift(args), args$survey_q_age, FALSE)) break
  if (workers > 1L)
    for (args in settings)
      if (!isTRUE(args$silent) && .acl_symmetric_start_note(
          .acl_symmetric_supplied(args$structure, args$parameters, model), FALSE)) break
  if (workers > 1L)
    for (args in settings)
      if (!isTRUE(args$silent) && .acl_t0_lower_start_note(
          .acl_t0_lower_start(args$t0_lower, args$parameters, model, .acl_t0_sources(args)), FALSE)) break
  .acl_cluster_lapply(settings, .acl_batch_fit, ncores, model, model = model, .pool = .pool,
                      .frameworks = .acl_batch_frameworks(settings, model))
}

# The automatic-differentiation libraries that a batch of fits uses. The fit
# with an invalid framework argument stops and is recorded as an error, so its
# value is left out here.
.acl_batch_frameworks <- function(settings, model) {
  unique(unlist(lapply(settings, function(args)
    tryCatch(.acl_framework(model, framework = args$framework), error = function(e) NULL)),
    use.names = FALSE))
}

.acl_batch_status <- function(results) {
  do.call(rbind, lapply(seq_along(results), function(i) {
    x <- results[[i]]
    cbind(data.frame(scenario = names(results)[i], elapsed = x$elapsed,
      pid = x$pid, error = x$fit$error %||% "",
      warnings = paste(x$warnings, collapse = "; "), stringsAsFactors = FALSE),
      .acl_fit_status(x$fit, error = x$fit$error))
  }))
}

.acl_scenario_estimates <- function(fits, status, F_summary) {
  rows <- lapply(seq_along(fits), function(i) {
    fit <- fits[[i]]
    if (!is.null(fit$error)) return(NULL)
    series <- fit$report[intersect(c("SSB", "Rec"), names(fit$report))]
    F <- fit$report$FL %||% fit$report[["F"]]
    if (is.matrix(F) && ncol(F) == length(fit$year))
      series$F <- if (F_summary == "mean") colMeans(F) else apply(F, 2L, max)
    out <- lapply(names(series), function(quantity) {
      value <- as.numeric(series[[quantity]])
      if (length(value) != length(fit$year)) return(NULL)
      data.frame(scenario = names(fits)[i], quantity = quantity, year = fit$year,
        estimate = value, summary = if (quantity == "F") F_summary else "total",
        numerical_ok = status$numerical_ok[i], stringsAsFactors = FALSE)
    })
    do.call(rbind, out)
  })
  out <- do.call(rbind, rows)
  if (is.null(out)) out <- data.frame(scenario = character(), quantity = character(),
    year = numeric(), estimate = numeric(), summary = character(), numerical_ok = logical())
  rownames(out) <- NULL
  out
}

# fit_scenarios() fits every scenario with ncores = 1 (one worker per
# scenario; nested workers would multiply the processes) and output = FALSE
# (all fits would write to the same folder). Warn once for the settings of
# the common overrides and of the scenarios that differ from these values,
# naming where each was given. A named NULL is the default and is not
# reported. The formal argument ncores of fit_scenarios() takes any ncores
# of the call, so the common overrides can only hold output.
.acl_scenario_unused_warning <- function(overrides, scenarios, model) {
  same <- list(ncores = function(value) is.numeric(value) && length(value) == 1L && isTRUE(value == 1),
               output = function(value) isFALSE(value))
  unused <- function(settings) names(same)[vapply(names(same), function(name)
    name %in% names(settings) && !is.null(settings[[name]]) && !same[[name]](settings[[name]]),
    logical(1))]
  found <- c(list(unused(overrides)), lapply(scenarios, unused))
  where <- c("the common overrides", paste0("scenario \"", names(scenarios), "\""))
  given <- lengths(found) > 0L
  if (!any(given)) return(invisible(FALSE))
  settings <- unlist(found)
  parts <- paste(vapply(found[given], paste, character(1), collapse = " and "), "in", where[given])
  fun <- if (model == "acl") "run_acl()" else "run_alscl()"
  warning("fit_scenarios() fits every scenario with ncores = 1 and output = FALSE, so ",
          if (length(settings) == 1L) "this setting is" else "these settings are", " not used: ",
          paste(parts, collapse = "; "), ".",
          if ("ncores" %in% settings)
            " The ncores argument of fit_scenarios() sets the number of workers, each fitting one scenario.",
          if ("output" %in% settings)
            paste0(" To save the tables and plots of one scenario, fit it with ", fun, " and output = TRUE."),
          call. = FALSE)
  invisible(TRUE)
}

#' Fit sensitivity scenarios on a common set of observations
#'
#' Fits one model several times to the same input list, each time with the
#' changes that a named scenario lists, for example another M or another fixed
#' value, and collects the estimates of all scenarios in one table. Use it to
#' show how the results depend on assumptions; it ranks no scenario and
#' computes no likelihood profile ([profile_model()]).
#' @param x An input list accepted by run_acl() or run_alscl().
#' @param scenarios Nonempty named list of named argument lists. Each list
#'   replaces the common settings it names, including whole parameters and
#'   map lists, and a named NULL is kept. An empty list is the reference
#'   scenario. The data tables cannot be changed, so all scenarios use the
#'   same observations.
#' @param model Model to fit, "acl" (default) or "alscl".
#'   Letter case does not matter.
#' @param ncores Integer. Maximum number of socket workers, each fitting one
#'   scenario.
#' @param F_summary Summary of F over ages (ACL) or lengths (ALSCL) in each
#'   time step: "mean" is the unweighted mean and "apical" the maximum, which
#'   for ACL is the apical F, the maximum F over ages, and for ALSCL the
#'   maximum F over length bins. Neither is weighted by abundance, and F stays
#'   a rate per time step, also for quarterly data. Letter case does not
#'   matter.
#' @param ... Common overrides of the fitting arguments, applied before
#'   scenarios. output = TRUE is not used; see Details.
#' @return A list with the named fits, without their TMB objects (including
#'   error records of class "alscl_fit_error"), the resolved settings,
#'   status, the elapsed time of the batch, estimates, model, F_summary (the
#'   group summary of F used in estimates) and workers (the number of
#'   workers used). The estimates table keeps the scenarios that failed the
#'   convergence diagnostics, with their status.
#' @details Each scenario is fitted by one worker, with the fitting
#'   arguments ncores = 1, so that the optimization runs of the scenario follow
#'   one another, and output = FALSE, so that no tables or plots are saved. An
#'   ncores or output setting of a scenario, or an output setting of the common
#'   overrides, that differs from these values is not used and gives a warning;
#'   to save the output of one scenario, fit it with run_acl() or run_alscl()
#'   and output = TRUE. When scenarios run on parallel workers (the argument
#'   ncores of fit_scenarios() greater than 1), each worker computes standard
#'   errors on one core. With ncores = 1 the standard errors use the session
#'   setting of alscl_speed(); the results are identical. Each scenario uses
#'   the nstarts (the number of sets of starting values) of the input list or
#'   of the call; when neither sets it, one set is used, the rule of
#'   hindcast_model() and retro_model(). Warnings of the fits are recorded in
#'   status. The fits do not keep the TMB object of the session, also when they
#'   run one after the other; use refit_model() when the TMB object is needed.
#' @examples
#' \donttest{
#' z <- fit_scenarios(YTF_example,
#'   list(reference = list(), low_M = list(M = 0.15)),
#'   model = "acl", F_summary = "mean", silent = TRUE)
#' z$status[, c("scenario", "elapsed", "numerical_ok")]
#' head(z$estimates)
#' }
#' @export
fit_scenarios <- function(x, scenarios, model = c("acl", "alscl"), ncores = 1,
                          F_summary = c("mean", "apical"), ...) {
  model <- .acl_match_choice(model, partial = TRUE)
  F_summary <- .acl_match_choice(F_summary, partial = TRUE)
  ncores <- .acl_positive_integer(ncores, "ncores")
  if (!is.list(scenarios) || is.data.frame(scenarios) || !length(scenarios) ||
      is.null(names(scenarios)) || anyNA(names(scenarios)) ||
      any(!nzchar(trimws(names(scenarios)))) || anyDuplicated(names(scenarios)))
    stop("scenarios must be a nonempty list with unique, nonempty names.", call. = FALSE)
  # One fitting worker per scenario, so a bundle without nstarts uses one
  # start, as in hindcast_model() and retro_model(); explicit nstarts is kept.
  overrides <- .acl_input_list(list(...), "Fitting overrides")
  overrides[c("ncores", "output")] <- list(1L, FALSE)
  common <- .acl_resolved_args(x, model, overrides, caller = "fit_scenarios")
  # The time labels are checked before any fit, with the message of the fits,
  # as in retro_model(): every scenario keeps the common tables, so no
  # scenario can repair them. Other errors of the tables are recorded for
  # each scenario.
  if (length(dim(common$data.CatL)) == 2L)
    .acl_time_label_values(colnames(common$data.CatL)[-1L], ncol(common$data.CatL) - 1L)
  settings <- lapply(scenarios, function(changes) {
    if (any(c("data.CatL", "data.wgt", "data.mat") %in% names(changes)))
      stop("Scenarios must retain the common data tables.", call. = FALSE)
    args <- .acl_resolved_args(common, model, changes, caller = "fit_scenarios")
    args$ncores <- 1L
    args$output <- FALSE
    args
  })
  .acl_scenario_unused_warning(list(...), scenarios, model)
  # A parameters list of the common overrides or of a scenario replaces the
  # stored list: one note for the call, for the first such list.
  stored <- .acl_stored_parameters(x, model)
  noted <- !isTRUE(common$silent) && .acl_replaced_parameters_note(
    .acl_replaced_parameters(stored$parameters, overrides, common$map), FALSE, stored$label,
    "the common overrides")
  common_label <- if (!"parameters" %in% names(overrides)) stored$label
  for (i in seq_along(scenarios)) {
    if (noted) break
    noted <- !isTRUE(settings[[i]]$silent) && .acl_replaced_parameters_note(
      .acl_replaced_parameters(common$parameters, scenarios[[i]], settings[[i]]$map), FALSE,
      common_label, paste0("scenario \"", names(scenarios)[i], "\""))
  }
  started <- proc.time()[["elapsed"]]
  results <- .acl_batch_apply(settings, model, ncores)
  names(results) <- names(scenarios)
  fits <- lapply(results, `[[`, "fit")
  status <- .acl_batch_status(results)
  rownames(status) <- NULL
  list(fits = fits, settings = .acl_drop_t0_sources(settings, nested = TRUE), status = status,
    elapsed = unname(proc.time()[["elapsed"]] - started),
    estimates = .acl_scenario_estimates(fits, status, F_summary),
    model = model, F_summary = F_summary, workers = .acl_workers(min(ncores, length(settings))))
}
