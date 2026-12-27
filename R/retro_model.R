utils::globalVariables(c("Variable", "RetrospectiveYear", "Screen", "Label"))

# Time-dependent maps describe the complete input grid. Truncate their
# column-major entries with each peel, retaining ties and fixed (NA) entries.
.acl_retro_map <- function(fit_args, peel, model_type) {
  mapping <- fit_args$map
  if (is.null(mapping) || !is.list(mapping)) return(mapping)
  periods <- ncol(fit_args$data.CatL) - 1L
  kept <- periods - peel
  for (name in c("dev_log_R", "dev_log_F")) {
    value <- mapping[[name]]
    if (is.null(value)) next
    groups <- 1L
    if (name == "dev_log_F") {
      structure <- .acl_match_choice(fit_args$F_structure %||% "group_year",
                                     c("group_year", "year"), "F_structure", partial = TRUE)
      if (structure == "group_year")
        groups <- if (model_type == "acl")
          .acl_positive_integer(fit_args$nage, "nage", 2L) else nrow(fit_args$data.CatL)
    }
    if (length(value) != groups * periods)
      stop("Map length does not match parameter ", name,
           " on the complete input time grid.", call. = FALSE)
    if (!is.factor(value))
      stop("map entries must be factors (factor(NA) fixes a parameter), or NULL to unfix.",
           call. = FALSE)
    if (peel > 0L) {
      # Unused levels would create parameters with no retained observations
      # in TMB. Dropping them preserves all equality relationships that remain.
      mapping[[name]] <- .acl_drop_map_levels(value[seq_len(groups * kept)])
    }
  }
  mapping
}

# Retain the optimizer's explanation and finishing record without a live object.
# Unknown fields in legacy or failed fits stay missing, not invented successes.
.acl_retro_optimizer_details <- function(fit) {
  scalar <- function(x, missing) {
    if (length(x) == 1L && !is.na(x)) x else missing
  }
  history <- fit$optimizer_history %||% fit$raw_opt$optimizer_history
  codes <- messages <- NA_character_
  if (is.list(history) && length(history)) {
    codes <- paste(vapply(history, function(x)
      as.character(scalar(x$convergence, NA_integer_)), character(1)), collapse = "; ")
    messages <- paste(vapply(history, function(x)
      as.character(scalar(x$message, NA_character_)), character(1)), collapse = "; ")
  }
  data.frame(
    optimizer_message = scalar(fit[["converge"]] %||% fit$opt$message, NA_character_),
    selected_pass = scalar(fit$raw_opt$selected_pass %||% fit$opt$selected_pass, NA_integer_),
    optimizer_codes = codes, optimizer_messages = messages,
    refinement_status = scalar(fit$refinement$status, NA_character_),
    refinement_steps = scalar(fit$refinement$steps, NA_integer_),
    pre_refinement_max_gradient = scalar(fit$refinement$initial_max_gradient, NA_real_),
    stringsAsFactors = FALSE)
}

# Freeze only the fixed starts that can change as time steps are removed.
# The start of log_init_Z depends on M in the first time step, which every
# peel retains. ALSCL sets its default Linf from the length bins alone.
.acl_retro_fixed_scalars <- function(fit_args, model_type = "acl") {
  mapping <- fit_args$map
  if (!is.list(mapping) || is.data.frame(mapping)) return(fit_args)
  # A bundle may supply parameters.L or parameters.U without parameters.
  parameters <- fit_args[["parameters"]]
  fixed_default <- function(name) {
    entry <- mapping[[name]]
    length(entry) == 1L && is.na(entry) && is.null(parameters[[name]])
  }
  if (model_type == "acl" && fixed_default("log_Linf")) {
    # Use the same choice between the default and the survey-based start
    # as run_acl(). The fits themselves record input warnings and errors.
    setup <- tryCatch(suppressWarnings(.acl_preflight(fit_args, model_type)$setup),
                      error = function(e) NULL)
    if (!is.null(setup)) {
      parameters$log_Linf <- setup$parameters$log_Linf
      if (fixed_default("mean_log_R")) parameters$mean_log_R <- setup$parameters$mean_log_R
      fit_args["parameters"] <- list(parameters)
      return(fit_args)
    }
  }
  if (!fixed_default("mean_log_R")) return(fit_args)
  survey <- tryCatch(.acl_survey_data(fit_args$data.CatL), error = function(e) NULL)
  if (is.null(survey)) return(fit_args)
  # The same rule as the fitting setup, applied to all periods.
  totals <- colSums(survey$observed, na.rm = TRUE)
  value <- log(mean(totals[totals > 0]))
  q_age <- fit_args$survey_q_age
  if (is.numeric(q_age) && length(q_age) && is.finite(q_age[1L]) && q_age[1L] > 0)
    value <- value - log(q_age[1L])
  if (!is.finite(value)) return(fit_args)
  parameters$mean_log_R <- value
  fit_args["parameters"] <- list(parameters)
  fit_args
}

# Give every peel the optimizer bounds of the full fit for the estimated
# scalar parameters. In ACL the default bounds of Linf can come from the
# survey index (see run_acl()), which changes as time steps are removed. The
# other bounds that a fit derives use M in the first time step, the ages or
# the length bins, which every peel keeps, and the starts, which every peel
# shares. Settings that cannot be set up are left to the fits, which record
# the error.
.acl_retro_bounds <- function(fit_args, model_type) {
  setup <- tryCatch(suppressMessages(suppressWarnings(.acl_preflight(fit_args, model_type)$setup)),
                    error = function(e) NULL)
  if (is.null(setup)) return(fit_args)
  bounds <- .acl_fit_bounds(setup = setup)
  # ACL uses the upper bound of Linf to decide whether the default start
  # comes from the survey. Writing a derived upper bound back here can
  # switch that rule off even in the full fit. Its value depends on the
  # bin midpoints and starting values, which every peel keeps. Only the
  # lower bound needs to be fixed to the full-data survey.
  if (model_type == "acl" && is.null(fit_args$parameters.U$log_Linf))
    bounds$upper$log_Linf <- NULL
  .acl_with_bounds(fit_args, bounds)
}

# Apply the same truncation to the full fit and each peel. The process
# maps, M and survey_q refer to the untrimmed grid at entry.
.acl_retro_truncate <- function(fit_args, removed, model_type) {
  end_col <- ncol(fit_args$data.CatL) - removed
  if ("map" %in% names(fit_args))
    fit_args["map"] <- list(.acl_retro_map(fit_args, removed, model_type))
  # A natural mortality rate by age and time step and a survey catchability
  # by length and time step keep the same time steps as the data.
  for (name in intersect(c("M", "survey_q"), names(fit_args)))
    if (removed > 0L && !is.null(fit_args[[name]]))
      fit_args[[name]] <- .acl_truncate_time(fit_args[[name]], ncol(fit_args$data.CatL) - 1L, end_col - 1L)
  for (name in c("data.CatL", "data.wgt", "data.mat"))
    fit_args[[name]] <- fit_args[[name]][, seq_len(end_col), drop = FALSE]
  fit_args
}

# Retain compact results rather than serializing a live TMB objective between
# processes. A failed fit still contributes a diagnostic row and a missing rho.
# Peel k removes the last k * peel_step time steps. Warnings are recorded with
# the fit that raised them: a socket worker cannot pass them to the caller.
.acl_retro_fit <- function(peel, fit_args, model_type, silent, peel_step = 1L) {
  started <- proc.time()
  removed <- peel * peel_step
  end_col <- ncol(fit_args$data.CatL) - removed
  years <- suppressWarnings(as.numeric(sub("^X", "",
    colnames(fit_args$data.CatL)[seq.int(2L, end_col)])))
  error <- NULL
  warnings <- character()
  fit <- tryCatch(withCallingHandlers({
    fit_args <- .acl_retro_truncate(fit_args, removed, model_type)
    do.call(if (model_type == "acl") run_acl else run_alscl, fit_args)
  }, warning = function(w) {
    warnings <<- c(warnings, conditionMessage(w))
    invokeRestart("muffleWarning")
  }), error = function(e) {
    error <<- conditionMessage(e)
    NULL
  })
  if (!is.null(fit$year)) years <- fit$year
  elapsed <- (proc.time() - started)[["elapsed"]]
  diagnostics <- cbind(data.frame(Peel = peel,
    RetrospectiveYear = tail(years, 1L), elapsed = elapsed,
    error = if (is.null(error)) "" else error), .acl_fit_status(fit, error),
    .acl_retro_optimizer_details(fit),
    data.frame(warnings = paste(unique(warnings), collapse = "; "), stringsAsFactors = FALSE))
  if (!silent) message(.acl_retro_progress(peel, elapsed, error))
  list(peel = peel, year = years, diagnostics = diagnostics,
       variables = list(B = fit$report$B, Rec = fit$report$Rec,
                        SSB = fit$report$SSB, N = fit$report$N))
}

.acl_retro_progress <- function(peel, elapsed, error = NULL) {
  failed <- !is.null(error) && nzchar(error)
  sprintf("  %s: %.1f sec%s", if (peel == 0L) "Full model" else paste("Peel", peel),
          elapsed, if (failed) paste0(" (failed: ", error, ")") else "")
}

.acl_retro_wrapper <- function(call, frame, model) {
  explicit <- setdiff(names(as.list(call)[-1L]), "...")
  args <- mget(explicit, envir = frame, inherits = FALSE)
  extra <- eval(quote(list(...)), envir = frame)
  extra_names <- names(extra) %||% rep("", length(extra))
  named <- nzchar(extra_names)
  if (anyNA(extra_names) || anyDuplicated(extra_names[named]))
    stop("Named additional retrospective arguments must be unique.", call. = FALSE)
  args[extra_names[named]] <- extra[named]
  # The wrapper names the model. A model or model_type that names the same
  # model is left out; one that names the other model is an error.
  for (nm in intersect(c("model", "model_type"), names(args))) {
    value <- args[[nm]]
    if (!is.null(value)) {
      given <- .acl_match_choice(value, c("acl", "alscl"), nm, partial = TRUE)
      if (given != model)
        stop("retro_", model, "() fits ", toupper(model), ", but ", nm, " = \"", value, "\" names ",
             toupper(given), ". Use retro_", given, "(), or retro_model(model_type = \"", given, "\").",
             call. = FALSE)
    }
    args[[nm]] <- NULL
  }
  args$model_type <- model
  do.call(retro_model, c(args, unname(extra[!named])))
}

#' Retrospective analysis for ACL or ALSCL models
#'
#' Fits the model to all time steps, by default through the last positive
#' survey observation (the full model), and refits it with the last time steps
#' removed, one peel at a time. Mohn's rho measures how much the estimates of
#' SSB, recruitment, biomass and abundance at the end of each peel differ from
#' those of the full model. `model_type` selects ACL or ALSCL; [retro_acl()]
#' and [retro_alscl()] are shorter calls for one model.
#'
#' @param nyear Integer. Number of retrospective peels (default 5). Each
#'   peel removes `peel_step` more time steps; with the default
#'   `peel_step = 1`, one peel removes one time step (one quarter for
#'   quarterly data).
#' @param data.CatL An input list such as [YTF_example], as used by
#'   [run_acl()] and [run_alscl()], or the survey index table, for example
#'   `retro_acl(x, nyear = 3)`.
#' @param data.wgt,data.mat The weight and maturity tables, when `data.CatL`
#'   is a table.
#' @param rec.age Recruitment age in years.
#' @param nage Number of age classes including the plus group.
#' @param M Natural mortality rate per time step, in one of the forms that
#'   [run_acl()] or [run_alscl()] accepts. A matrix by age and time step has
#'   one column per time step of the complete data, and each peel uses the
#'   columns of the time steps that it keeps. The same holds for `survey_q`
#'   given as a matrix by length and time step.
#' @param sel_L50,sel_L95 Lengths at 50 and 95 percent survey catchability;
#'   NULL when `survey_q` is supplied.
#' @param survey_q,survey_q_age Survey catchability at length and survey
#'   selectivity at age, passed to the full model and every peel; see
#'   [run_acl()]. An input list's own settings are used unless these are given
#'   in the call.
#' @param model_type Character. Model to fit: `"acl"` (default) or `"alscl"`.
#'   Letter case does not matter.
#' @param model Same as `model_type`, accepted for consistency with the other
#'   workflow functions. Supply one of the two.
#' @param growth_step Time between consecutive ages in years. NULL uses
#'   rec.age when it is below 1, and 1 otherwise.
#' @param parameters,parameters.L,parameters.U Optional starting values and
#'   lower and upper bounds, as in [run_acl()].
#' @param map Optional TMB map for fixing or tying parameters. Maps for
#'   dev_log_R and dev_log_F must match the time steps of the complete data,
#'   and each peel keeps the entries of its earliest time steps, with their
#'   fixed entries and ties, and drops unused factor levels. F maps are in
#'   group-by-time column-major order (one group with
#'   `F_structure = "year"`). Other maps, including dev_log_N0 and named NULL
#'   releases, are used unchanged. Fixed entries or ties of dev_log_R or
#'   dev_log_F are accepted only when the standard deviation and the
#'   correlations of that process are fixed too, as in [run_acl()];
#'   otherwise the full model and every peel fail, and the call stops with the
#'   reason.
#' @param len_mid,len_border Optional length-bin midpoints and interior
#'   borders, as in [run_acl()].
#' @param len_lower,len_upper Deprecated, and will be removed (ALSCL only).
#'   The first lower bound must be -Inf, the last upper bound Inf and the
#'   other bounds must match len_border, so these arguments cannot change a
#'   fit.
#' @param train_times Positive integer. Number of optimizer passes from each
#'   set of starting values (default 1); `nstarts` sets the number of sets.
#' @param nstarts Positive integer. Number of sets of starting values for the
#'   full model and for every peel, run one after the other within the fit;
#'   default 1, or the nstarts of the input list.
#' @param ncores Integer. Number of socket workers for the full model and the
#'   peels (default 1). With more than one worker, the full model and the peels
#'   run in one batch, and the estimates are the same as with one worker.
#'   The ncores of an input list is not used, so give this argument in the call.
#'   Each fit runs its sets of starting values one after the other with one
#'   worker, so that workers do not start workers.
#' @param silent Logical. TRUE suppresses the progress messages; warnings of
#'   the convergence diagnostics (gradient, Hessian and covariance matrix,
#'   bounds and parameters at their limit) are still given. Default FALSE. As
#'   in [run_acl()], the output of the C++ compiler is not suppressed; it
#'   appears when a model is compiled.
#' @param peel_step Positive integer. Number of time steps that each further
#'   peel removes (default 1). For quarterly data, `peel_step = 4` gives
#'   annual peels, and peel k then ends k years before the end of the full
#'   model.
#' @param retro_end End of the full model. The default `"last_observed"`
#'   excludes time steps after the last positive survey index before fitting.
#'   `"last_step"` uses the last time step of the input tables, as in
#'   earlier versions, and retains peels that remove no additional positive
#'   observations in the calculation of Mohn's rho. Letter case does not matter.
#' @param structure,start_spread,t0_lower Passed to the full model and every
#'   peel; see [run_alscl()]. An input list's own settings are used unless
#'   these are given in the call. An ALSCL `structure` that changes only some
#'   of the four settings of the set `"von_bertalanffy"` gives the message
#'   described in [run_alscl()] once for the call, unless `silent = TRUE`.
#' @param bounds Passed to the full model and every peel of ACL; see
#'   [run_acl()]. An input list's own setting is used unless this is given in
#'   the call. ALSCL has no such argument.
#' @param framework Automatic-differentiation library for the full model and
#'   every peel; see [run_acl()]. An input list's own setting is used unless
#'   this is given in the call.
#' @param plot Logical. TRUE adds the plot to the result (default FALSE).
#'   When no fit has finite estimates, `plot` is NULL with a warning, and
#'   `fit_diagnostics` and `errors` are still returned.
#' @param line_size,point_size,point_shape,facet_scales,facet_ncol,facet_nrow,title,xlab,ylab,font_family,title_size,axis_title_size,axis_text_size,strip_text_size,legend_text_size,x_breaks,base_theme,title_hjust,rho_digits,rho_position,rho_size
#'   Settings of the plot returned with `plot = TRUE`, described in
#'   [plot_retro()], which draws the same plot again from the result.
#' @param ... The deprecated argument names facet_col and facet_row,
#'   accepted with a warning.
#' @inheritParams run_acl
#' @details Settings of an input list are taken in the order of [run_acl()]:
#'   fit_args, the fit_config of the model, then the arguments of the call. A
#'   `map`, `parameters` or `control` given in the call replaces the whole
#'   stored list, also when it is NULL. zero_action, control and nstarts are
#'   passed to the full model and every peel.
#'
#'   Mohn's rho is the mean over peels of the relative difference between the
#'   terminal estimate of a peel and the estimate of the full model for the same
#'   time step. With `peel_step = 1` on quarterly data it is a mean over
#'   quarterly peels; use `peel_step = 4` for a rho based on annual peels. A
#'   rho is reported for a quantity only when the full model and every
#'   requested peel pass the convergence diagnostics and have finite terminal
#'   estimates, with a reference estimate that is not zero. Fits that fail
#'   are kept in the result.
#'
#'   By default, the function warns when it excludes trailing time steps.
#'   The input tables, time-dependent maps, M and survey_q must still cover
#'   the original time grid. Zeros count as missing with `zero_action =
#'   "missing"` and cause an error with `zero_action = "error"`.
#'   Each peel must remove at least one additional positive survey value
#'   for the default rho. An interior gap can prevent this. The function
#'   then warns and withholds rho without skipping the gap or changing
#'   `peel_step`. The raw differences remain available. With
#'   `retro_end = "last_step"` a warning identifies any such peels,
#'   since averaging their differences can change the interpretation of rho.
#'
#'   A parameter that the map fixes has the same value in the full model and in
#'   every peel. When the map fixes mean_log_R and `parameters` gives no
#'   value for it, the value is derived once from the complete data (the log
#'   of the mean, over the time steps with a positive total, of the survey
#'   index summed over length bins, minus the log of the first value of
#'   `survey_q_age` when that is given) and used in every fit.
#'   In ACL, when the map fixes `log_Linf` without an explicit value, every
#'   peel uses the starting value of the full model. This keeps Linf fixed even
#'   when removing time steps changes the length bin at which the cumulative
#'   survey index reaches 99 percent of its total (see [run_acl()]). The
#'   default starting value of `log_init_Z` uses M in the first time step,
#'   which every peel keeps.
#'
#'   Every peel uses the optimizer bounds of the full model for the estimated
#'   parameters. In ACL the default bounds of Linf can come from the survey
#'   index (see [run_acl()]), and with the bounds of the full model they do not
#'   change as time steps are removed. The other bounds that a fit derives
#'   from its inputs depend on M in the first time step, the ages or the
#'   length bins, which every peel keeps.
#'
#'   Warnings raised while fitting are recorded in `fit_diagnostics$warnings`
#'   for the fit that raised them, also for fits on socket workers, and one
#'   summary warning names these fits.
#' @return A list. `results` holds the estimates of every fit that has them,
#'   with the flags NumericalOK and RawRho, and `last_points` the terminal
#'   estimates. `rho_text` holds Variable, Rho, Valid, ValidPeels and
#'   RequestedPeels, and in Year the position of the rho text on the x axis
#'   of the plot, not a time step of the data; its Rho is NA when a required
#'   fit or terminal estimate is invalid or a default peel removes no
#'   additional positive observation. `rho_by_peel` holds Rho (from valid
#'   comparisons), RawRho (from every fit, for diagnosis)
#'   and Valid for each quantity and peel, and `raw_rho_text` holds the mean
#'   of RawRho, NA when a terminal comparison is missing.
#'
#'   `fit_diagnostics` records the full model (Peel = 0) and every requested
#'   peel: errors, the convergence diagnostics, the selected optimizer message
#'   and pass, the codes and messages of all passes, the status and number of
#'   the additional Newton steps and the gradient before them, and the warnings
#'   of each fit. `last_observed` is the last retained time step with a
#'   positive survey index for each fit. `positive_removed` counts positive
#'   length-by-time cells removed since the previous fit and
#'   `positive_removed_total` counts them since the full model. Both are zero
#'   for the full model. The result also gives `retro_end`, the full model's
#'   `last_observed` and `trailing_steps_removed`, the number of time steps
#'   excluded before fitting. Records that a failed fit lacks are NA. The
#'   history can hold a failed pass next to a successful one, so read the
#'   selected pass together with the final convergence diagnostics. `errors`
#'   lists the fit errors. `model_type`, `peel_step`, `workers` (the number of
#'   workers used) and `nstarts` (the number of sets of starting values of each
#'   fit) record the settings, and `plot` holds the plot when `plot = TRUE`.
#' @seealso [plot_retro()];
#'   [Run a retrospective analysis](https://fanzhang-lab-shou.github.io/ALSCL/articles/retrospectives.html).
#' @export
#' @examples
#' \donttest{
#' # Two retrospective peels of the ACL model
#' retro <- retro_model(nyear = 2, data.CatL = YTF_example, model_type = "acl",
#'                      silent = TRUE)
#' retro$rho_text
#' retro$fit_diagnostics[, c("Peel", "RetrospectiveYear", "positive_removed", "numerical_ok")]
#' plot_retro(retro)
#' }
retro_model <- function(nyear = 5, data.CatL, data.wgt, data.mat,
                        rec.age, nage, M, sel_L50 = NULL, sel_L95 = NULL,
                        model_type = c("acl", "alscl"),
                        growth_step = NULL,
                        parameters = NULL, parameters.L = NULL, parameters.U = NULL,
                        map = NULL, len_mid = NULL, len_border = NULL,
                        len_lower = NULL, len_upper = NULL,
                        train_times = 1, ncores = 1, silent = FALSE,
                        plot = FALSE,
                        line_size = NULL, point_size = NULL, point_shape = 21,
                        facet_scales = "free", facet_ncol = NULL, facet_nrow = NULL,
                        title = NULL, xlab = NULL, ylab = NULL,
                        font_family = NULL, title_size = NULL,
                        axis_title_size = NULL, axis_text_size = NULL,
                        strip_text_size = NULL, legend_text_size = NULL,
                        x_breaks = NULL, base_theme = NULL, title_hjust = NULL,
                        rho_digits = 4, rho_position = "top_right", rho_size = 3.5,
                        F_structure = c("group_year", "year"), polish = TRUE,
                        zero_action = c("missing", "error"), control = list(), nstarts = 1,
                        model = NULL, peel_step = 1, structure = list(), start_spread = 0.15, t0_lower = 0,
                        survey_q = NULL, survey_q_age = NULL,
                        bounds = c("default", "wide"),
                        retro_end = c("last_observed", "last_step"), framework = NULL, ...) {
  .acl_check_flag(plot, "plot")
  .acl_check_flag(silent, "silent")
  # Checked before fitting, so that a wrong value does not stop the call
  # after every fit has run.
  if (plot) .acl_retro_rho_digits(rho_digits)
  renamed <- .acl_renamed(list(...), "retro_model")
  if (is.null(facet_ncol)) facet_ncol <- renamed$facet_ncol
  if (is.null(facet_nrow)) facet_nrow <- renamed$facet_nrow
  if (!is.null(model)) {
    if (!missing(model_type))
      stop("Supply either model or model_type, not both.", call. = FALSE)
    model_type <- model
  }
  model_type <- .acl_match_choice(model_type, partial = TRUE)
  supplied <- names(as.list(match.call())[-1L])
  if (is.list(nyear) && !is.data.frame(nyear)) {
    # A bundle in the first position. A number that follows it positionally
    # is the number of peels, as in retro_acl(x, 3).
    peels <- 5L
    if (!missing(data.CatL)) {
      if (!is.numeric(data.CatL) || length(data.CatL) != 1L)
        stop("The first argument is an input list, so data.CatL must not be supplied as well. ",
             "Give the number of peels by name, for example retro_model(x, nyear = 3).",
             call. = FALSE)
      peels <- data.CatL
    }
    data.CatL <- nyear
    nyear <- peels
    supplied <- union(setdiff(supplied, "nyear"), "data.CatL")
  }
  nyear <- .acl_positive_integer(nyear, "nyear")
  ncores <- .acl_positive_integer(ncores, "ncores")
  peel_step <- .acl_positive_integer(peel_step, "peel_step")
  retro_end <- .acl_match_choice(retro_end)
  if (!is.null(len_lower) || !is.null(len_upper)) .acl_deprecated_bin_bounds("retro_model")
  fit_fun <- if (model_type == "acl") run_acl else run_alscl
  fit_names <- intersect(names(formals(fit_fun)), names(formals(retro_model)))
  # Peel workers and within-fit starts are separate controls. Only explicit
  # settings override a bundle, and single-bracket assignment preserves NULL.
  fit_names <- setdiff(fit_names, c("ncores", "silent", "output"))
  if (is.list(data.CatL) && !is.data.frame(data.CatL)) {
    explicit <- intersect(setdiff(supplied, "data.CatL"), fit_names)
    overrides <- mget(explicit, envir = environment())
    fit_args <- .acl_bundle_args(data.CatL, model_type, overrides, quiet = silent,
                                 caller = "retro_model")
    stored <- .acl_stored_parameters(data.CatL, model_type)
    .acl_replaced_parameters_note(.acl_replaced_parameters(stored$parameters, overrides, fit_args$map),
                                  silent, stored$label)
  } else {
    fit_args <- mget(fit_names, envir = environment())
  }
  fit_args[c("ncores", "silent", "output")] <- list(1L, TRUE, FALSE)
  if (!"nstarts" %in% names(fit_args)) fit_args$nstarts <- 1L
  # Checked before any fit. The full model and all peels use the same library.
  fit_args$framework <- .acl_framework(model_type, framework = fit_args$framework)
  if (!is.data.frame(fit_args$data.CatL) && !is.matrix(fit_args$data.CatL))
    stop("data.CatL must be a data frame, matrix or input list.", call. = FALSE)
  # Checked before any fit, with the message of the fits.
  times <- .acl_time_label_values(colnames(fit_args$data.CatL)[-1L], ncol(fit_args$data.CatL) - 1L)
  # A suffix of prediction steps can yield near-zero differences without
  # removing any survey data. Preserve the existing fit diagnostics when a
  # malformed table prevents the survey mask from being read.
  survey <- tryCatch(.acl_survey_data(fit_args$data.CatL), error = function(e) NULL)
  positive <- if (is.null(survey)) rep(NA_real_, length(times)) else colSums(survey$mask)
  last <- if (is.null(survey)) NA_integer_ else max(which(positive > 0))
  trim <- if (retro_end == "last_observed" && !is.na(last)) length(times) - last else 0L
  periods <- length(times) - trim
  if (as.double(nyear) * peel_step > periods - 2L)
    stop("Every retrospective peel must retain at least two time steps. ",
         "nyear * peel_step is ", as.double(nyear) * peel_step, " and the data have ",
         periods, " time steps", if (trim) " through the last positive survey observation",
         ".", call. = FALSE)
  if (trim > 0L) {
    # Validate the entire input first. In particular, dropping trailing zeros
    # must not bypass zero_action = "error" or hide invalid M or survey_q.
    .acl_preflight(fit_args, model_type)
    fit_args <- .acl_retro_truncate(fit_args, trim, model_type)
    warning("The last positive survey observation is at ", times[last], ". Excluding ", trim,
            if (trim == 1L) " trailing time step" else " trailing time steps", " from the full model and all peels. ",
            "Use retro_end = \"last_step\" to retain them.", call. = FALSE)
  }
  # Count cells in the additional block removed by each peel, not only
  # the cumulative number removed since the full fit.
  retained <- periods - seq.int(0L, nyear) * peel_step
  totals <- cumsum(positive)[retained]
  removed <- c(0, -diff(totals))
  empty <- which(removed[-1L] == 0)
  if (retro_end == "last_step" && !is.na(last) && (last < periods || length(empty)))
    warning("The last positive survey observation is at ", times[last], ". ",
            if (length(empty)) paste0("No additional positive survey observations removed by ",
              if (length(empty) == 1L) "peel " else "peels ", paste(empty, collapse = ", "),
              ". Mohn's rho includes these comparisons. "),
            "See fit_diagnostics$positive_removed.", call. = FALSE)
  # Keep a missing parameters list distinct from parameters.L or parameters.U
  # when the notes below check for user-supplied starts.
  if (!"parameters" %in% names(fit_args)) fit_args["parameters"] <- list(NULL)
  q_age_shift <- .acl_q_age_start_shift(fit_args)
  symmetric_starts <- .acl_symmetric_supplied(fit_args$structure, fit_args$parameters, model_type)
  t0_start <- .acl_t0_lower_start(fit_args$t0_lower, fit_args$parameters, model_type,
                                  .acl_t0_sources(fit_args))
  fit_args <- .acl_retro_fixed_scalars(fit_args, model_type)
  fit_args <- .acl_retro_bounds(fit_args, model_type)
  # The full fit and the peels are silent fits, so the notes on a part of the
  # set "von_bertalanffy", on the start of mean_log_R with survey_q_age, on
  # correlation starts under the symmetric range and on the start of log_t0
  # under t0_lower are given here, once for the call.
  .acl_partial_set_note(fit_args$structure, model_type, silent)
  .acl_q_age_start_note(q_age_shift, fit_args$survey_q_age, silent)
  .acl_symmetric_start_note(symmetric_starts, silent)
  .acl_t0_lower_start_note(t0_start, silent)

  progress <- function(...) if (!silent) message(...)
  t_grand <- proc.time()
  # The full fit is one task of the batch, so no worker waits for it.
  ncores_use <- .acl_workers(min(ncores, nyear + 1L))
  # Retrospective results use point estimates and the numerical screen only,
  # so skip the delta-method standard errors of derived quantities.
  if (is.null(getOption("ALSCL.se_level"))) {
    old_se <- options(ALSCL.se_level = "hessian")
    on.exit(options(old_se), add = TRUE)
  }
  if (ncores_use == 1L) {
    progress(sprintf("Fitting full %s model...", toupper(model_type)))
    full <- .acl_retro_fit(0L, fit_args, model_type, silent, peel_step)
    progress(sprintf("Running %d retrospective peels sequentially...", nyear))
    peels <- lapply(seq_len(nyear), .acl_retro_fit, fit_args = fit_args,
                    model_type = model_type, silent = silent, peel_step = peel_step)
  } else {
    progress(sprintf("Fitting the full %s model and %d retrospective peels on %d socket workers...",
                     toupper(model_type), nyear, ncores_use))
    batch <- .acl_cluster_lapply(seq.int(0L, nyear), .acl_retro_fit, ncores_use, model_type,
                                 fit_args = fit_args, model_type = model_type,
                                 silent = TRUE, peel_step = peel_step,
                                 .frameworks = fit_args$framework)
    full <- batch[[1L]]
    peels <- batch[-1L]
    # Messages from socket workers do not reach this session.
    for (fit in batch)
      progress(.acl_retro_progress(fit$peel, fit$diagnostics$elapsed, fit$diagnostics$error))
  }
  fits <- c(list(full), peels)
  fit_diagnostics <- do.call(rbind, lapply(fits, `[[`, "diagnostics"))
  rownames(fit_diagnostics) <- NULL
  fit_diagnostics$positive_removed <- removed
  fit_diagnostics$positive_removed_total <- cumsum(removed)
  observed_index <- cummax(ifelse(positive > 0, seq_along(positive), 0L))[retained]
  observed_index[observed_index == 0L] <- NA_integer_
  fit_diagnostics$last_observed <- full$year[observed_index]
  # When the full fit and every peel stop with an error, nothing can be
  # compared: stop with the reason, as a single fit with these settings does.
  # A retrospective in which some fits succeed returns, with the failures
  # recorded in fit_diagnostics.
  if (all(nzchar(fit_diagnostics$error))) {
    reasons <- unique(fit_diagnostics$error)
    stop("The full model and every retrospective peel failed. ",
         if (length(reasons) == 1L) paste0("Each fit stopped with: ", reasons) else
           paste0("The full model stopped with: ", sub("\\s+$", "", fit_diagnostics$error[1L]),
                  " Some peels stopped with ", if (length(reasons) > 2L) "other messages." else
                    "another message."),
         call. = FALSE)
  }
  warned <- fit_diagnostics$Peel[nzchar(fit_diagnostics$warnings)]
  if (length(warned))
    warning("Warnings were raised while fitting ",
            paste(ifelse(warned == 0L, "the full model", paste("peel", warned)), collapse = ", "),
            ". See the warnings column of fit_diagnostics.", call. = FALSE)
  variables <- c("B", "Rec", "SSB", "N")
  rho_by_peel <- do.call(rbind, lapply(peels, function(peel) {
    do.call(rbind, lapply(variables, function(variable) {
      values <- peel$variables[[variable]]
      full_values <- full$variables[[variable]]
      full_index <- match(tail(peel$year, 1L), full$year)
      reference <- if (length(full_values) == length(full$year) &&
                       !is.na(full_index)) full_values[full_index] else NA_real_
      endpoint <- if (length(values) == length(peel$year)) tail(values, 1L) else NA_real_
      raw_rho <- if (length(endpoint) == 1L && is.finite(endpoint) &&
                    length(reference) == 1L && is.finite(reference) && reference != 0)
        (endpoint - reference) / reference else NA_real_
      valid <- (retro_end == "last_step" || !peel$peel %in% empty) &&
        isTRUE(full$diagnostics$numerical_ok) &&
        isTRUE(peel$diagnostics$numerical_ok) && is.finite(raw_rho)
      data.frame(Peel = peel$peel, RetrospectiveYear = tail(peel$year, 1L),
                 Variable = variable, RawRho = raw_rho,
                 Rho = if (valid) raw_rho else NA_real_, Valid = valid)
    }))
  }))
  results <- do.call(rbind, lapply(fits, function(fit) {
    do.call(rbind, lapply(variables, function(variable) {
      values <- fit$variables[[variable]]
      if (is.null(values) || length(values) != length(fit$year)) return(NULL)
      rho_row <- rho_by_peel[rho_by_peel$Peel == fit$peel &
                              rho_by_peel$Variable == variable, , drop = FALSE]
      data.frame(Year = fit$year, Variable = variable, Value = as.numeric(values),
                 RetrospectiveYear = tail(fit$year, 1L),
                 Rho = if (nrow(rho_row)) rho_row$Rho else NA_real_,
                 RawRho = if (nrow(rho_row)) rho_row$RawRho else NA_real_,
                 Peel = fit$peel, NumericalOK = isTRUE(fit$diagnostics$numerical_ok))
    }))
  }))
  if (is.null(results))
    results <- data.frame(Year = numeric(), Variable = character(), Value = numeric(),
      RetrospectiveYear = numeric(), Rho = numeric(), RawRho = numeric(),
      Peel = integer(), NumericalOK = logical())
  results$RetrospectiveYear <- factor(results$RetrospectiveYear,
    levels = sort(unique(results$RetrospectiveYear), decreasing = TRUE))
  xpos <- min(full$year) + diff(range(full$year)) / 5
  rho_text <- do.call(rbind, lapply(variables, function(variable) {
    rows <- rho_by_peel[rho_by_peel$Variable == variable, , drop = FALSE]
    valid <- nrow(rows) == nyear && all(rows$Valid)
    data.frame(Variable = variable, Rho = if (valid) mean(rows$Rho) else NA_real_,
               Year = xpos, Valid = valid, ValidPeels = sum(rows$Valid),
               RequestedPeels = nyear)
  }))
  raw_rho_text <- do.call(rbind, lapply(variables, function(variable) {
    rows <- rho_by_peel[rho_by_peel$Variable == variable, , drop = FALSE]
    # Retain the diagnostic raw mean, but never silently drop missing peels.
    data.frame(Variable = variable,
               Rho = if (all(is.finite(rows$RawRho))) mean(rows$RawRho) else NA_real_,
               Year = xpos)
  }))
  last_points <- if (nrow(results)) results %>%
    dplyr::group_by(Variable, RetrospectiveYear) %>%
    dplyr::filter(Year == max(Year)) %>%
    dplyr::ungroup() else results
  if (any(!rho_text$Valid))
    warning("Mohn's rho is unavailable for one or more quantities: ",
            if (retro_end == "last_observed" && length(empty))
              paste0("no additional positive survey observations removed by ",
                     if (length(empty) == 1L) "peel " else "peels ", paste(empty, collapse = ", "), ". ") else
              "the full model or a peel failed the convergence diagnostics or a terminal estimate is missing. ",
            "Inspect fit_diagnostics, errors and rho_by_peel; raw_rho_text is descriptive only.",
            call. = FALSE)
  progress(sprintf("Retrospective analysis complete: %.1f sec.",
                   (proc.time() - t_grand)[["elapsed"]]))
  output <- list(results = results, rho_text = rho_text, last_points = last_points,
                 model_type = model_type, fit_diagnostics = fit_diagnostics,
                 rho_by_peel = rho_by_peel, raw_rho_text = raw_rho_text,
                 errors = fit_diagnostics[nzchar(fit_diagnostics$error),
                                          c("Peel", "RetrospectiveYear", "error"), drop = FALSE],
                 workers = ncores_use, nstarts = fit_args$nstarts, peel_step = peel_step,
                 retro_end = retro_end, last_observed = fit_diagnostics$last_observed[1L],
                 trailing_steps_removed = trim)
  if (plot) {
    if (!nrow(results) || !any(is.finite(results$Value))) {
      output["plot"] <- list(NULL)
      warning("Retrospective plot skipped: no finite estimates are available. Inspect the returned fit_diagnostics and errors.",
              call. = FALSE)
    } else {
      p <- plot_retro(output,
                    rho_digits = rho_digits, rho_position = rho_position, rho_size = rho_size,
                    line_size = line_size, point_size = point_size,
                    point_shape = point_shape, facet_scales = facet_scales,
                    facet_ncol = facet_ncol, facet_nrow = facet_nrow,
                    title = title, xlab = xlab, ylab = ylab, font_family = font_family,
                    title_size = title_size, axis_title_size = axis_title_size,
                    axis_text_size = axis_text_size, strip_text_size = strip_text_size,
                    legend_text_size = legend_text_size, x_breaks = x_breaks,
                    base_theme = base_theme, title_hjust = title_hjust)
      output$plot <- p
    }
  }

  return(output)
}


#' Retrospective analysis for the ACL model
#'
#' Runs a retrospective analysis of the ACL model, which refits the model
#' with the last time steps removed and measures with Mohn's rho how the
#' terminal estimates change. It calls [retro_model()] with
#' `model_type = "acl"`, whose help describes the arguments, the result and
#' the conditions for a valid Mohn's rho.
#'
#' @param nyear Integer. Number of retrospective peels (default 5).
#' @param data.CatL An input list such as [YTF_example], or the survey
#'   index table, as in [run_acl()].
#' @param data.wgt,data.mat,rec.age,nage,M,sel_L50,sel_L95 The weight and
#'   maturity tables and the settings of [run_acl()], needed only when
#'   `data.CatL` is a table.
#' @param
#'   parameters,parameters.L,parameters.U,map,len_mid,len_border,train_times,ncores
#'   Settings of the full model and the peels; see [retro_model()].
#' @param plot,line_size,point_size,point_shape,facet_scales,facet_ncol,facet_nrow,title,xlab,ylab,font_family,title_size,axis_title_size,axis_text_size,strip_text_size,legend_text_size,x_breaks,base_theme,title_hjust,rho_digits,rho_position,rho_size
#'   The plot returned with `plot = TRUE`; see [plot_retro()].
#' @param ... Other arguments of [retro_model()], for example `nstarts`,
#'   `F_structure`, `structure`, `bounds`, `framework`, `retro_end` or
#'   `silent`. A `model` or `model_type` that names ACL is ignored, and one
#'   that names ALSCL is an error.
#' @return The list that [retro_model()] returns.
#' @seealso [retro_model()], [retro_alscl()], [plot_retro()]
#' @examples
#' \donttest{
#' retro <- retro_acl(YTF_example, nyear = 2, silent = TRUE)
#' retro$rho_text
#' retro$rho_by_peel
#' }
#' @export
retro_acl <- function(nyear = 5, data.CatL, data.wgt, data.mat, rec.age, nage, M, sel_L50, sel_L95,
                      parameters = NULL, parameters.L = NULL, parameters.U = NULL,
                      map = NULL, len_mid = NULL, len_border = NULL, plot = FALSE,
                      line_size = NULL, point_size = NULL, point_shape = 21, facet_scales = "free", facet_ncol = NULL, facet_nrow = NULL, train_times = 1, title = NULL, xlab = NULL, ylab = NULL, font_family = NULL, title_size = NULL, axis_title_size = NULL, axis_text_size = NULL, strip_text_size = NULL, legend_text_size = NULL, x_breaks = NULL, base_theme = NULL, title_hjust = NULL, rho_digits = 4, rho_position = "top_right", rho_size = 3.5, ncores = 1, ...) {
  .acl_retro_wrapper(match.call(expand.dots = FALSE), environment(), "acl")
}


#' Retrospective analysis for the ALSCL model
#'
#' Runs a retrospective analysis of the ALSCL model, which refits the model
#' with the last time steps removed and measures with Mohn's rho how the
#' terminal estimates change. It calls [retro_model()] with
#' `model_type = "alscl"`, whose help describes the arguments, the result
#' and the conditions for a valid Mohn's rho.
#'
#' @param nyear Integer. Number of retrospective peels (default 5).
#' @param data.CatL An input list such as [YTF_example], or the survey
#'   index table, as in [run_alscl()].
#' @param data.wgt,data.mat,rec.age,nage,M,sel_L50,sel_L95,growth_step The
#'   weight and maturity tables and the settings of [run_alscl()], needed
#'   only when `data.CatL` is a table.
#' @param ... Other arguments of [retro_model()], for example `nstarts`,
#'   `F_structure`, `structure`, `t0_lower`, `framework`, `retro_end`, `plot`
#'   or `silent`. A `model` or `model_type` that names ALSCL is ignored, and
#'   one that names ACL is an error.
#' @return The list that [retro_model()] returns.
#' @seealso [retro_model()], [retro_acl()], [plot_retro()]
#' @examples
#' \donttest{
#' # The last ten years of the example data and one fishing mortality rate
#' # shared by all lengths in each year keep the three ALSCL fits short.
#' x <- YTF_example
#' tables <- c("data.CatL", "data.wgt", "data.mat")
#' x[tables] <- lapply(x[tables], function(tab) tab[, c(1, 12:21)])
#' retro <- retro_alscl(x, nyear = 2, F_structure = "year", silent = TRUE)
#' retro$rho_text
#' retro$fit_diagnostics[, c("Peel", "RetrospectiveYear", "positive_removed", "numerical_ok")]
#' }
#' @export
retro_alscl <- function(nyear = 5, data.CatL, data.wgt, data.mat,
                        rec.age, nage, M, sel_L50, sel_L95,
                        growth_step = NULL, ...) {
  .acl_retro_wrapper(match.call(expand.dots = FALSE), environment(), "alscl")
}


# Colors of the full fit and of n - 1 peels. With palette = NULL under the
# default global palette: orange for the full fit and greys for the peels,
# darkest first, interpolated for more than five peels. Otherwise the
# colors of the palette.
.acl_retro_colors <- function(n, palette = NULL) {
  if (is.null(palette) && identical(acl_theme("palette"), "default")) {
    greys <- .acl_default_colors$retro_peels
    peels <- n - 1L
    if (peels > length(greys)) greys <- grDevices::colorRampPalette(greys[c(1L, length(greys))])(peels)
    return(c(.acl_default_colors$F, greys[seq_len(peels)]))
  }
  .acl_palette(palette %||% acl_theme("palette"), n)
}

# Number of decimal places of Mohn's rho in plot_retro(), checked before it
# goes into the format of sprintf().
.acl_retro_rho_digits <- function(rho_digits) {
  if (!is.numeric(rho_digits) || length(rho_digits) != 1L || !is.finite(rho_digits) ||
      rho_digits != round(rho_digits) || rho_digits < 0 || rho_digits > 10)
    stop("rho_digits must be one whole number from 0 to 10, for example 3.", call. = FALSE)
  as.integer(rho_digits)
}

#' Plot the results of a retrospective analysis
#'
#' Draws the estimates of the full model and of every peel of a retrospective
#' analysis, one panel per quantity, with Mohn's rho in each panel. The plot
#' is drawn from the stored result, so display options can be changed
#' without fitting again.
#'
#' @param retro_result A list returned by [retro_model()], [retro_acl()] or
#'   [retro_alscl()].
#' @param rho_digits Integer from 0 to 10. Decimal places of Mohn's rho
#'   (default 4).
#' @param rho_position Character. Corner of the panel that holds the rho
#'   text: "top_right" (default), "top_left", "bottom_right" or "bottom_left".
#'   Letter case does not matter.
#' @param rho_size Numeric. Font size of the rho text (default 3.5).
#' @param line_size Numeric or NULL. NULL inherits the global line_size setting
#'   (1 under the default style, 1.5 under classic). While that setting keeps
#'   the value of the style, facets of more than four panels draw thinner
#'   lines.
#' @param point_size Numeric or NULL. Size of the terminal points; NULL
#'   inherits the global point_size setting (default 2.5).
#' @param point_shape Numeric. Shape of the terminal points (default 21).
#' @param facet_scales Character. Facet scales: "fixed", "free_x", "free_y" or
#'   "free" (default). Letter case does not matter.
#' @param facet_ncol Integer or NULL. Number of columns of panels. NULL chooses
#'   it from the number of panels, for example 5 columns for 15 panels and 6
#'   for 23.
#' @param facet_nrow Integer or NULL. Number of rows of panels.
#' @param title Character, FALSE or NULL. NULL (default) draws the default
#'   title, FALSE (or NA or "") draws no title, and a character string is
#'   drawn as the title. The default titles and the show_title setting are
#'   described in \code{\link{acl_theme_set}()}.
#' @param xlab,ylab Character or NULL. Custom axis labels.
#' @param font_family Character or NULL. Font family; NULL uses the global
#'   setting (default "sans").
#' @param title_size,axis_title_size,axis_text_size,strip_text_size,legend_text_size
#'   Numeric or NULL. Sizes in pt of the title, the axis titles, the axis
#'   tick labels, the facet labels and the legend text; NULL uses the global
#'   settings.
#' @param x_breaks Numeric vector or NULL. Custom x-axis breaks, for example
#'   \code{seq(2000, 2020, by = 5)} on a time axis. NULL inherits the global
#'   x_breaks setting when at least one of its values lies on this axis;
#'   otherwise the breaks are chosen automatically.
#' @param base_theme Character or NULL. Base ggplot2 theme name, for example
#'   "theme_bw"; NULL uses the global setting. Letter case does not matter.
#' @param title_hjust Numeric or NULL. Horizontal alignment of the title, 0
#'   for left, 0.5 for centered and 1 for right; NULL uses the global setting.
#' @return A ggplot object.
#' @param palette Character or NULL. Palette name ("default", "npg", "aaas",
#'   "nejm", "lancet", "jama"). NULL inherits the global palette. The colors
#'   of the palette are interpolated when there are more fits than colors.
#'   With NULL under the default global palette, the full model is orange and
#'   the earlier fits are greys, darkest for the first peel. A unique
#'   abbreviation is accepted, such as "lan" for "lancet"; any other value is
#'   an error. Letter case does not matter.
#' @param colors Character vector or NULL. Colors of the fits, ordered by
#'   descending terminal time step or named by the numeric terminal time
#'   step, for example "2019" or "2019.75". They override palette.
#' @details Each line is one fit and is identified by the last time step of
#'   its data. The legend is titled "Terminal year" for annual time steps and
#'   "Terminal period" for shorter steps, where quarters are labelled as in
#'   "2019 Q4". Default colors follow the retrospective peel, so the fit with
#'   a given terminal time step has the same color whether or not another
#'   fit returned estimates. A fit that failed the convergence diagnostics is
#'   drawn with a dashed line, and a "Convergence diagnostics" legend is added.
#'   A requested fit without estimates, for example after a fit error, stays in
#'   the legend and is marked "(no estimates)". The subtitle names both kinds
#'   of fit. A panel whose Mohn's rho is withheld reads "Mohn's rho not
#'   available", and the caption states how many requested peels are valid and
#'   refers to the fit diagnostics. The caption identifies time steps after the
#'   last positive survey index and peels that removed no additional positive
#'   survey observations.
#'
#'   Each panel leaves room for the rho text above the lines (below them for
#'   the bottom positions). With colors and palette NULL under the default
#'   global palette, the full model is drawn again on top of the earlier fits.
#' @param ... The deprecated argument names facet_col and facet_row,
#'   accepted with a warning.
#' @export
#' @examples
#' \donttest{
#' retro <- retro_acl(YTF_example, nyear = 2, silent = TRUE)
#' plot_retro(retro)
#'
#' # Change the display without fitting again
#' plot_retro(retro, rho_digits = 2, facet_ncol = 2)
#' }
plot_retro <- function(retro_result,
                       rho_digits = 4,
                       rho_position = "top_right",
                       rho_size = 3.5,
                       line_size = NULL, point_size = NULL, point_shape = 21,
                       facet_scales = "free", facet_ncol = NULL, facet_nrow = NULL,
                       title = NULL, xlab = NULL, ylab = NULL,
                       font_family = NULL, title_size = NULL,
                       axis_title_size = NULL, axis_text_size = NULL,
                       strip_text_size = NULL, legend_text_size = NULL,
                       x_breaks = NULL, base_theme = NULL, title_hjust = NULL, palette = NULL, colors = NULL, ...) {

  renamed <- .acl_renamed(list(...), "plot_retro")
  if (is.null(facet_ncol)) facet_ncol <- renamed$facet_ncol
  if (is.null(facet_nrow)) facet_nrow <- renamed$facet_nrow
  rho_digits <- .acl_retro_rho_digits(rho_digits)
  if (is.null(line_size)) line_size <- .acl_auto_size()
  if (is.null(point_size)) point_size <- acl_theme("point_size")
  if (is.null(font_family)) font_family <- acl_theme("font_family")
  results     <- retro_result$results
  rho_text    <- retro_result$rho_text
  last_points <- retro_result$last_points
  if (!nrow(results) || !any(is.finite(results$Year) & is.finite(results$Value)))
    stop("No retrospective estimates are available to plot; inspect fit_diagnostics and errors.",
         call. = FALSE)

  # Colors are keyed to the peel index when it is recorded, so a terminal
  # period keeps its color when another peel has no estimates. Periods of
  # requested fits without estimates stay in the legend.
  as_period <- function(x) as.character(x)
  periods <- unique(as_period(results$RetrospectiveYear))
  peel_of <- stats::setNames(rep(NA_integer_, length(periods)), periods)
  if (!is.null(results$Peel))
    peel_of[periods] <- as.integer(results$Peel[match(periods, as_period(results$RetrospectiveYear))])
  requested <- retro_result$fit_diagnostics
  if (is.data.frame(requested) && all(c("Peel", "RetrospectiveYear") %in% names(requested))) {
    listed <- as_period(requested$RetrospectiveYear)
    keep <- !is.na(listed) & !duplicated(listed)
    peel_of[listed[keep]] <- as.integer(requested$Peel[keep])
  }
  # One ordering, by decreasing terminal time step (numerically when every
  # period is a number, so that 10 comes before 9.75), for the periods, their
  # numbers, their labels, their colors and the lists of failed and absent
  # fits.
  periods <- names(peel_of)
  numeric_periods <- suppressWarnings(as.numeric(periods))
  ordering <- if (all(is.finite(numeric_periods))) order(numeric_periods, decreasing = TRUE) else
    order(periods, decreasing = TRUE)
  periods <- periods[ordering]
  numeric_periods <- numeric_periods[ordering]
  peel_of <- peel_of[ordering]
  present <- periods %in% as_period(results$RetrospectiveYear[is.finite(results$Value)])
  # With the colors of the default palette the full fit is drawn again
  # on top of the grey peels.
  full_on_top <- is.null(colors) && is.null(palette) && identical(acl_theme("palette"), "default")
  if (is.null(colors)) {
    index <- if (anyNA(peel_of) || anyDuplicated(peel_of)) seq_along(periods) else peel_of + 1L
    requested_peels <- suppressWarnings(max(rho_text$RequestedPeels, na.rm = TRUE))
    n_colors <- max(index, if (is.finite(requested_peels)) requested_peels + 1L else 1L)
    colors <- stats::setNames(.acl_retro_colors(n_colors, palette)[index], periods)
  } else {
    if (length(colors) < length(periods)) stop("colors must give one color for each fit of the retrospective analysis.", call. = FALSE)
    if (!is.null(names(colors))) {
      if (!all(periods %in% names(colors))) stop("Named colors must name each fit of the retrospective analysis by its terminal time step.", call. = FALSE)
      colors <- colors[periods]
    } else colors <- stats::setNames(colors[seq_along(periods)], periods)
    if (anyNA(colors)) stop("colors must not contain missing values.", call. = FALSE)
    # One color at a time, so that the message names every value that is
    # not a color. Numbers stay accepted as palette indices, as in col2rgb().
    bad <- !vapply(as.character(colors), .acl_is_color, logical(1), USE.NAMES = FALSE)
    if (any(bad))
      stop("colors must be color names or codes, not ",
           paste0("\"", as.character(colors)[bad], "\"", collapse = ", "), ".", call. = FALSE)
  }
  results$RetrospectiveYear <- factor(as_period(results$RetrospectiveYear), levels = periods)
  last_points$RetrospectiveYear <- factor(as_period(last_points$RetrospectiveYear), levels = periods)
  # Panels named by the full names of the quantities, in the order of the
  # results.
  variables <- unique(as.character(results$Variable))
  panel <- function(x) factor(.acl_quantity_name(x), levels = unique(.acl_quantity_name(variables)))
  results$Variable <- panel(results$Variable)
  last_points$Variable <- panel(last_points$Variable)
  rho_text$Variable <- panel(rho_text$Variable)

  # Legend text: quarter labels for quarterly steps, and a statement for a
  # requested fit that returned no estimates.
  all_times <- c(numeric_periods, results$Year)
  annual <- all(is.finite(numeric_periods)) &&
    all(abs(all_times - round(all_times)) < 1e-8, na.rm = TRUE)
  # The model time step comes from the fitted series, not from the spacing of
  # the terminal periods, which is peel_step times the model step.
  model_step <- suppressWarnings(min(diff(sort(unique(results$Year[is.finite(results$Year)])))))
  period_labels <- if (annual || !all(is.finite(numeric_periods))) periods else
    .acl_time_labels(numeric_periods, step = if (is.finite(model_step)) model_step else NULL)
  legend_title <- if (annual) "Terminal year" else "Terminal period"
  screen_ok <- if (is.null(results$NumericalOK)) rep(TRUE, nrow(results)) else
    results$NumericalOK %in% TRUE
  failed_periods <- period_labels[periods %in% as_period(results$RetrospectiveYear[!screen_ok])]
  absent_periods <- period_labels[!present]
  period_labels[!present] <- paste(period_labels[!present], "(no estimates)")
  mark_screen <- any(!screen_ok)
  results$Screen <- factor(ifelse(screen_ok, "Passed", "Failed"), levels = c("Passed", "Failed"))
  last_points$Screen <- factor("Passed", levels = c("Passed", "Failed"))

  x_min <- min(results$Year, na.rm = TRUE)
  x_max <- max(results$Year, na.rm = TRUE)
  x_range <- x_max - x_min

  pos <- .acl_match_choice(rho_position, c("top_right", "top_left", "bottom_right", "bottom_left"),
                           "rho_position", partial = TRUE)
  if (pos %in% c("top_right", "bottom_right")) {
    rho_text$Year <- x_max - x_range * 0.02
    rho_hjust <- 1
  } else {
    rho_text$Year <- x_min + x_range * 0.02
    rho_hjust <- 0
  }
  if (pos %in% c("top_right", "top_left")) {
    rho_y <- Inf
    rho_vjust <- 1.5
  } else {
    rho_y <- -Inf
    rho_vjust <- -0.5
  }
  # Each panel has room for the rho text above (or below) the lines, so that
  # the text does not cover the terminal estimates.
  rho_room <- ggplot2::scale_y_continuous(expand = ggplot2::expansion(
      mult = if (pos %in% c("top_right", "top_left")) c(0.05, 0.22) else c(0.22, 0.05)))

  # The model type is added to the default title in parentheses.
  auto_title <- .acl_title_text(.acl_title("retro"))
  if (!is.null(auto_title) && !is.null(retro_result$model_type))
    auto_title <- paste0(auto_title, " (", toupper(retro_result$model_type), ")")

  # A fit that failed the numerical screen is drawn with a dashed line.
  line_layer <- if (mark_screen)
    ggplot2::geom_line(ggplot2::aes(linetype = Screen), linewidth = line_size,
                       show.legend = TRUE) else
    ggplot2::geom_line(linewidth = line_size, show.legend = TRUE)
  p <- ggplot2::ggplot(results, ggplot2::aes(x = Year, y = Value,
                                              color = RetrospectiveYear,
                                              group = RetrospectiveYear)) +
    line_layer +
    # The legend of the terminal time steps comes first, above the legend
    # of the numerical checks of failed fits.
    ggplot2::scale_color_manual(values = colors, breaks = periods,
                                labels = period_labels, drop = FALSE,
                                guide = .acl_legend_rows(length(periods), 6L, order = 1L)) +
    ggplot2::geom_point(data = last_points, size = point_size, shape = point_shape) +
    ggplot2::facet_wrap(~Variable, scales = .acl_facet_scales(facet_scales), ncol = facet_ncol, nrow = facet_nrow) +
    .acl_scale_x(x_breaks, n_breaks = .acl_facet_n_breaks(length(unique(results$Variable)), facet_ncol, 10),
                 values = results$Year, time = TRUE) + rho_room +
    .acl_base_theme(font_family, title_size, axis_title_size, axis_text_size,
                    strip_text_size, legend_text_size,
                    base_theme = base_theme, title_hjust = title_hjust) +
    ggplot2::theme(legend.position = .acl_series_legend_position()) +
    ggplot2::labs(x = if (!is.null(xlab)) xlab else .acl_lab("x", "year"),
                  y = if (!is.null(ylab)) ylab else "Estimate", color = legend_title,
                  title = .acl_plot_title(title, default = auto_title %||% NA))
  if (mark_screen)
    p <- p + ggplot2::scale_linetype_manual(name = "Convergence diagnostics",
      values = c(Passed = "solid", Failed = "dashed"), drop = FALSE,
      guide = ggplot2::guide_legend(order = 2L)) +
      ggplot2::theme(legend.box = "vertical")

  # A panel whose Mohn's rho is withheld holds a short label that fits the
  # panel; the caption gives the number of valid peels.
  rho_text$Label <- ifelse(is.finite(rho_text$Rho),
    paste0("Mohn's rho = ", sprintf(paste0("%.", rho_digits, "f"), rho_text$Rho)),
    "Mohn's rho not available")
  p <- p + ggplot2::geom_text(
    data = rho_text,
    ggplot2::aes(x = Year, label = Label),
    y = rho_y, hjust = rho_hjust, vjust = rho_vjust,
    size = rho_size, family = font_family,
    inherit.aes = FALSE
  )
  if (full_on_top) {
    full <- names(peel_of)[which(peel_of == 0L)]
    if (!length(full)) full <- periods[1L]
    full_line <- results[as_period(results$RetrospectiveYear) == full[1L], , drop = FALSE]
    full_point <- last_points[as_period(last_points$RetrospectiveYear) == full[1L], , drop = FALSE]
    if (nrow(full_line)) p <- p + if (mark_screen)
      ggplot2::geom_line(data = full_line, ggplot2::aes(linetype = Screen), linewidth = line_size,
                         show.legend = FALSE) else
      ggplot2::geom_line(data = full_line, linewidth = line_size, show.legend = FALSE)
    if (nrow(full_point)) p <- p + ggplot2::geom_point(data = full_point, size = point_size,
                                                       shape = point_shape, show.legend = FALSE)
  }
  if (any(!is.finite(rho_text$Rho)) || mark_screen || length(absent_periods)) {
    unit <- if (annual) "terminal year" else "terminal period"
    # The terminal time steps are listed in increasing order ("2016 and
    # 2017", "2014, 2015 and 2016"); `periods`, and so the lists of failed
    # and absent fits, are in decreasing order. A no-break space keeps a
    # quarter label such as "2019 Q4" on one line while the subtitle is
    # wrapped; it is a plain space again afterwards.
    fits <- function(periods) paste0(if (length(periods) == 1L) "The fit with " else "The fits with ",
      unit, if (length(periods) > 1L) "s", " ", .acl_word_list(gsub(" ", "\u00a0", rev(periods), fixed = TRUE)))
    subtitle <- paste(c(
      "The figure shows the available estimates; some fits failed the convergence diagnostics or have no terminal estimates.",
      if (length(failed_periods)) paste0(fits(failed_periods), " failed the convergence diagnostics."),
      if (length(absent_periods)) paste0(fits(absent_periods), " returned no estimates.")), collapse = "\n")
    # Each line is wrapped to the width that acl_figure_size() recommends for
    # the layout of the panels (8 inches for one column and 10 for more), at
    # 11 characters per inch, so that no line is cut at that size.
    subtitle <- gsub("\u00a0", " ", .acl_wrap_text(subtitle, floor(11 * .acl_figure_width(p))), fixed = TRUE)
    p <- p + ggplot2::labs(subtitle = subtitle)
  }
  # Identify a prediction-only tail and any additional blocks that removed
  # no survey data. Older results do not have the survey counts.
  notes <- .acl_retro_rho_caption(retro_result$rho_text, variables)
  if (!is.null(requested$positive_removed)) {
    empty <- requested$Peel[which(requested$Peel > 0 & requested$positive_removed == 0)]
    last <- retro_result$last_observed
    if (length(last) == 1L && is.finite(last) &&
        (isTRUE(retro_result$trailing_steps_removed > 0) || isTRUE(last < requested$RetrospectiveYear[1L]))) {
      label <- .acl_time_labels(last, step = if (is.finite(model_step)) model_step else NULL,
                                prefix = FALSE)
      notes <- c(notes, paste0("Last positive survey index in ", label, ". Later time steps ",
                               if (isTRUE(retro_result$trailing_steps_removed > 0)) "excluded." else "retained."))
    }
    if (length(empty))
      notes <- c(notes, paste0("No additional positive survey observations removed by ",
                              if (length(empty) == 1L) "peel " else "peels ", paste(empty, collapse = ", "), "."))
  }
  if (length(notes)) {
    caption <- p$labels$caption
    caption <- paste(c(if (is.character(caption) && length(caption) && nzchar(caption[1L])) caption[1L],
                       vapply(notes, .acl_caption, character(1))), collapse = "\n")
    p <- p + ggplot2::labs(caption = caption) +
      ggplot2::theme(plot.caption = ggplot2::element_text(hjust = 0))
  }

  p <- .acl_tidy_axes(p)
  # The keys are wide enough for the key of the failed fits to show two
  # dashes of their dashed line; the keys of both legends get this width.
  if (mark_screen) p <- .acl_dashed_key(p)
  return(p)
}

# Caption sentence of plot_retro() for the panels whose Mohn's rho is
# withheld: the number of valid peels and a pointer to the fit diagnostics.
# The panels are named only when some panels have a rho or when the numbers
# differ between panels. `variables` are the codes of the drawn panels. NULL
# when every drawn panel has a rho.
.acl_retro_rho_caption <- function(rho_text, variables) {
  codes <- as.character(rho_text$Variable)
  drawn <- codes %in% variables
  withheld <- drawn & !is.finite(rho_text$Rho)
  if (!any(withheld)) return(NULL)
  # The names of the panel strips, with a lower-case first word in the sentence.
  panel <- sub("^([A-Z])(?=[a-z])", "\\L\\1", .acl_quantity_name(codes), perl = TRUE)
  counts <- if (all(c("ValidPeels", "RequestedPeels") %in% names(rho_text)))
    paste0(" (", rho_text$ValidPeels, " of ", rho_text$RequestedPeels, " peels valid)") else
    rep("", nrow(rho_text))
  groups <- unique(counts[withheld])
  where <- if (all(withheld[drawn]) && length(groups) == 1L) groups else
    paste0(" for ", .acl_word_list(vapply(groups, function(count)
      paste0(.acl_word_list(panel[withheld & counts == count]), count), character(1), USE.NAMES = FALSE)))
  paste0("Mohn's rho is not available", where, "; see the fit diagnostics.")
}
