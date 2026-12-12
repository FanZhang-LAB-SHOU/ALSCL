.acl_map <- function(parameters, map, model) {
  defaults <- .acl_merge_map(map, model, names(parameters))
  for (nm in names(defaults)) {
    value <- defaults[[nm]]
    if (length(value) == 1L && is.na(value)) defaults[[nm]] <- value <- factor(NA)
    if (!is.factor(value)) stop("map entries must be factors (factor(NA) fixes a parameter), or NULL to unfix.", call. = FALSE)
    if (length(value) != length(parameters[[nm]])) stop("Map length does not match parameter ", nm, call. = FALSE)
    defaults[[nm]] <- .acl_drop_map_levels(value)
  }
  defaults
}

# The log standard deviation and the active correlations of each process,
# in the same order for both models. Used in fitting and model comparison.
.acl_process_scales <- function(model, F_structure) {
  sd_prefix <- if (model == "ACL") "log_std_log_" else "log_sigma_log_"
  group <- if (model == "ACL") "logit_log_F_a" else "logit_log_F_l"
  list(
    dev_log_R = c(paste0(sd_prefix, "R"), "logit_log_R"),
    dev_log_F = c(paste0(sd_prefix, "F"), "logit_log_F_y", if (F_structure != "year") group),
    dev_log_N0 = paste0(sd_prefix, "N0"))
}

# The process densities in the templates are evaluated on the complete arrays
# of deviations, whatever the map. When cells are tied to one value or fixed,
# that density is no longer the density of the remaining free values: it keeps
# factors that depend on the process standard deviation and correlations.
# Estimating those parameters with such a map gives a biased or degenerate fit
# (the standard deviation can run to its lower bound), so it is rejected.
# With the standard deviation and correlations fixed the extra factors are
# constants, and the map is allowed.
.acl_check_random_map <- function(mapping, model, F_structure = "group_year") {
  scale_names <- .acl_process_scales(model, F_structure)
  fixed <- function(nm) !is.null(mapping[[nm]]) && all(is.na(mapping[[nm]]))
  restricted <- character()
  for (block in names(scale_names)) {
    value <- mapping[[block]]
    if (is.null(value)) next
    codes <- as.integer(value)
    tied <- anyDuplicated(codes[!is.na(codes)]) > 0L
    if (!tied && !anyNA(codes)) next
    restricted <- c(restricted, block)
    free <- scale_names[[block]][!vapply(scale_names[[block]], fixed, logical(1))]
    if (length(free))
      stop("map$", block, if (tied) " ties deviations to shared values" else " fixes deviations",
           " while ", paste(free, collapse = ", "), if (length(free) > 1L) " are" else " is", " estimated. ",
           "The process density is evaluated on the complete array of deviations, so these estimates would be biased ",
           "(the standard deviation can run to its lower bound). ",
           "Fix ", paste(free, collapse = ", "), " with factor(NA) as well, or use separate free deviations. ",
           if (block == "dev_log_F") "For one F deviation per time step shared by all groups, use F_structure = \"year\"." else "",
           call. = FALSE)
  }
  restricted
}

.acl_fit_control <- function(control) {
  .acl_input_list(control, "control")
  # nlminb accepts unambiguous prefixes and maxiter as an alias for iter.max.
  supported <- c("eval.max", "iter.max", "trace", "maxiter", "abs.tol", "rel.tol",
                 "x.tol", "xf.tol", "step.min", "step.max", "sing.tol", "scale.init", "diff.g")
  keys <- supported[pmatch(names(control), supported, duplicates.ok = TRUE)]
  if (anyNA(keys))
    stop("Unknown or ambiguous nlminb control: ", paste(names(control)[is.na(keys)], collapse = ", "), call. = FALSE)
  keys[keys == "maxiter"] <- "iter.max"
  if (anyDuplicated(keys))
    stop("Each nlminb control may be supplied only once, including aliases.", call. = FALSE)
  names(control) <- keys
  for (key in keys) {
    value <- control[[key]]
    if (is.null(value)) next  # Restore the nlminb default for this setting.
    if (!(is.numeric(value) || (key == "trace" && is.logical(value))) ||
        !is.null(dim(value)) || length(value) != 1L || !is.finite(value))
      stop("control$", key, " must be a finite numeric scalar.", call. = FALSE)
    if (key %in% c("eval.max", "iter.max", "trace") &&
        (value != trunc(value) || abs(value) > .Machine$integer.max ||
         (key != "trace" && value < 0)))
      stop("Invalid integer for control$", key, ".", call. = FALSE)
  }
  utils::modifyList(list(iter.max = 2000L, eval.max = 10000L), control)
}
.acl_bounds <- function(par, config) {
  lower <- upper <- par
  for (nm in names(par)) {
    lo <- config$parameters.L[[nm]]; hi <- config$parameters.U[[nm]]
    if (is.null(lo)) lo <- -Inf
    if (is.null(hi)) hi <- Inf
    if (length(lo) != 1L || length(hi) != 1L || is.na(lo) || is.na(hi) || lo >= hi) stop("Invalid bounds for ", nm, call. = FALSE)
    lower[nm] <- lo; upper[nm] <- hi
  }
  if (any(!is.finite(par))) stop("Initial free parameters must be finite.", call. = FALSE)
  list(lower = lower, upper = upper, start = pmax(lower, pmin(upper, par)))
}
.acl_optimize <- function(obj, start, lower, upper, train_times, control) {
  history <- vector("list", train_times)
  best <- NULL; selected <- NA_integer_
  # nlminb() warns "NA/NaN function evaluation" each time the objective is NA
  # or NaN at a point that it tries, and then tries a shorter step. Only this
  # warning is muffled. Its count over the passes is returned as
  # nan_evaluations, and .acl_fit() reports the total of all starts for a fit
  # that fails the numerical checks. The pass records stay as nlminb()
  # returned them.
  nan_warning <- unique(c("NA/NaN function evaluation",
    gettext("NA/NaN function evaluation", domain = "stats"),
    gettext("NA/NaN function evaluation", domain = "R-stats")))
  nan_count <- 0L
  for (i in seq_len(train_times)) {
    candidate <- tryCatch(withCallingHandlers(stats::nlminb(start, obj$fn, obj$gr,
      lower = lower, upper = upper, control = control),
      warning = function(w) if (conditionMessage(w) %in% nan_warning) {
        nan_count <<- nan_count + 1L
        invokeRestart("muffleWarning")
      }),
      error = function(e) list(par = start, objective = Inf,
        convergence = 1L, message = conditionMessage(e)))
    history[[i]] <- candidate
    if (is.finite(candidate$objective)) {
      # Restarts can differ by numerical roundoff without leaving the same
      # solution. Prefer an actual successful pass only when both its objective
      # and every parameter agree within these tolerances. Otherwise, including
      # when both passes have the same success status, retain the lower value.
      equivalent <- !is.null(best) &&
        abs(candidate$objective - best$objective) <= 1e-8 &&
        length(candidate$par) == length(best$par) &&
        identical(names(candidate$par), names(best$par)) &&
        all(is.finite(candidate$par)) && all(is.finite(best$par)) &&
        all(abs(candidate$par - best$par) <=
              1e-6 * pmax(1, abs(candidate$par), abs(best$par)))
      candidate_ok <- isTRUE(candidate$convergence == 0L)
      best_ok <- !is.null(best) && isTRUE(best$convergence == 0L)
      prefer <- if (equivalent && candidate_ok != best_ok) candidate_ok else
        is.null(best) || candidate$objective < best$objective
      if (prefer) {
        best <- candidate; selected <- i
      }
      start <- candidate$par
    }
  }
  if (is.null(best)) best <- history[[1L]]
  best$optimizer_history <- history
  best$selected_pass <- selected
  best$nan_evaluations <- nan_count
  best
}

# The sentence on the muffled nlminb() warnings in the message on a fit that
# fails the numerical checks, and (stored = FALSE) in the error when every
# start fails; NULL without such warnings.
.acl_nan_note <- function(count, stored = TRUE) {
  if (!is.numeric(count) || length(count) != 1L || !is.finite(count) || count < 1) return(NULL)
  paste0("The objective function was NA or NaN at ", count, if (count == 1) " point" else " points",
         " tried by nlminb(); ", if (count == 1) "its warning" else "its warnings",
         " \"NA/NaN function evaluation\" ", if (count == 1) "is" else "are", " not shown",
         if (stored) ", and the fit stores the number in nan_evaluations." else ".")
}

# Number of muffled nlminb() warnings over the start records of a fit.
.acl_nan_total <- function(starts) {
  sum(vapply(starts, function(s) {
    count <- if (is.list(s)) s[["nan_evaluations"]]
    if (is.numeric(count) && length(count) == 1L && is.finite(count)) as.integer(count) else 0L
  }, integer(1)))
}

# Return a TMB object to the state of a newly built one, so that a start run
# on a reused object follows exactly the path it would follow on a new object.
.acl_reset_obj <- function(obj) {
  env <- obj$env
  env$last.par <- env$last.par1 <- env$last.par2 <- env$last.par.best <- env$par
  env$value.best <- Inf
  invisible(obj)
}

.acl_start_spread <- function(start_spread) {
  if (!is.numeric(start_spread) || length(start_spread) != 1L || !is.finite(start_spread) || start_spread <= 0)
    stop("start_spread must be one positive number.", call. = FALSE)
  start_spread
}

.acl_fit_start <- function(i, data, params, mapping, random, dll, bounds,
                           train_times, control, obj = NULL, start_spread = .15) {
  started_at <- as.numeric(Sys.time())
  clock <- proc.time()
  # Identical starting points regardless of worker count, without changing the
  # caller's random-number stream during sequential multistart fits.
  if (i > 1L) {
    restore_rng <- .acl_preserve_rng()
    on.exit(restore_rng(), add = TRUE)
  }
  start <- bounds$start
  if (i > 1L) {
    set.seed(137L * i, kind = "Mersenne-Twister", normal.kind = "Inversion")
    start <- start + stats::rnorm(length(start), 0, start_spread)
  }
  start <- pmax(bounds$lower, pmin(bounds$upper, start))
  opt <- tryCatch({
    if (is.null(obj)) obj <- TMB::MakeADFun(data, params, random = random,
      map = mapping, DLL = dll, inner.control = list(trace = FALSE, maxit = 500), silent = TRUE)
    else .acl_reset_obj(obj)
    .acl_optimize(obj, start, bounds$lower, bounds$upper, train_times, control)
  }, error = function(e) list(objective = Inf, message = conditionMessage(e), convergence = 1L))
  elapsed <- proc.time() - clock
  opt$start_id <- i
  opt$initial <- start
  opt$pid <- Sys.getpid()
  opt$started_at <- started_at
  opt$finished_at <- as.numeric(Sys.time())
  opt$elapsed <- unname(elapsed[["elapsed"]])
  opt$cpu_seconds <- unname(sum(elapsed[c("user.self", "sys.self")]))
  opt
}
# Build the exact data, starts, bounds and maps used by both preflight and fitting.
# This stage never compiles a template or creates a live TMB objective.
.acl_model_setup <- function(model, prepared, parameters = NULL,
                             parameters.L = NULL, parameters.U = NULL, map = NULL,
                             F_structure = c("group_year", "year")) {
  F_structure <- .acl_match_choice(F_structure, partial = TRUE)
  # The default call is that of earlier versions; bounds is passed only when it is used.
  config <- if (identical(prepared$bounds, "wide"))
    create_parameters(model_type = tolower(model), parameters = parameters,
                      parameters.L = parameters.L, parameters.U = parameters.U, bounds = "wide") else
    create_parameters(model_type = tolower(model), parameters = parameters,
                      parameters.L = parameters.L, parameters.U = parameters.U)
  p <- config$parameters; d <- prepared$data
  structure <- .acl_structure(prepared$structure, model)
  d[names(structure$data)] <- structure$data
  # ALSCL: t0 = t0_lower + exp(log_t0). Zero is the original positive t0.
  t0_lower <- if (is.null(prepared$t0_lower)) 0 else prepared$t0_lower
  if (!is.numeric(t0_lower) || length(t0_lower) != 1L || !is.finite(t0_lower) || t0_lower >= min(d$age))
    stop("t0_lower must be one finite number below the recruitment age.", call. = FALSE)
  if (model == "ACL" && t0_lower != 0)
    stop("t0_lower applies to ALSCL only; the ACL parameter t0 is on the natural scale and can be negative.", call. = FALSE)
  if (t0_lower != 0) d$t0_lower <- t0_lower
  # A default t0 start keeps its natural value under t0_lower, as default
  # correlation starts do under the symmetric range: without this, the
  # default (fixed) t0 of 1/60 year would become t0_lower + 1/60.
  if (model == "ALSCL" && t0_lower != 0 && is.null(parameters$log_t0) && exp(p$log_t0) > t0_lower)
    p$log_t0 <- log(exp(p$log_t0) - t0_lower)
  # Natural mortality rate by age and time step or by length (optional data).
  M_data <- .acl_M_data(prepared$natural_mortality, model, d$L, d$A, d$Y)
  d[names(M_data)] <- M_data
  # Default correlation starts keep their natural value under either range.
  if (identical(structure$choices$correlation_range, "symmetric"))
    for (nm in grep("^logit_", names(p), value = TRUE))
      if (is.null(parameters[[nm]])) p[[nm]] <- stats::qlogis((stats::plogis(p[[nm]]) + 1) / 2)
  max_len <- max(prepared$bins$mid)
  if (model == "ALSCL") {
    d$len_mid <- prepared$bins$mid; d$len_lower <- prepared$bins$lower
    d$len_upper <- prepared$bins$upper; d$growth_step <- prepared$growth_step
    if (is.null(parameters$log_Linf)) p$log_Linf <- log(1.1 * max_len)
    if (is.null(parameters.L$log_Linf)) config$parameters.L$log_Linf <- log(.7 * max_len)
    if (is.null(parameters.U$log_Linf)) config$parameters.U$log_Linf <- log(2 * max_len)
  } else if (exp(config$parameters.U$log_Linf) < 1.2 * max_len ||
             exp(p$log_Linf) < .7 * max_len || exp(p$log_Linf) > 2 * max_len) {
    # The ACL defaults (start 60, bounds 10 to 100 length units) suit the
    # yellowtail flounder example. When they do not suit the length bins of
    # the data, set the values the user did not supply from the data. Length
    # bins can extend well beyond the largest fish, so the start comes from
    # the length below which 99 percent of the summed survey index lies, and
    # the lower bound is never raised above the default.
    by_length <- rowSums(prepared$observations, na.rm = TRUE)
    large <- prepared$bins$mid[which(cumsum(by_length) >= .99 * sum(by_length))[1L]]
    if (is.null(parameters$log_Linf)) p$log_Linf <- log(1.1 * large)
    if (is.null(parameters.L$log_Linf))
      config$parameters.L$log_Linf <- min(config$parameters.L$log_Linf, log(.5 * large))
    if (is.null(parameters.U$log_Linf)) config$parameters.U$log_Linf <- log(2 * max_len)
  }
  mean_log_R_shift <- NULL
  if (is.null(parameters$mean_log_R)) {
    totals <- colSums(prepared$observations, na.rm = TRUE)
    p$mean_log_R <- log(mean(totals[totals > 0]))
    # With a survey catchability multiplier by age the survey sees only the
    # fraction q_age[1] of the recruits, so the default start is raised. The
    # fit reports the shift (.acl_q_age_start_note()).
    if (!is.null(d$q_age)) {
      mean_log_R_shift <- -log(d$q_age[1L])
      p$mean_log_R <- p$mean_log_R + mean_log_R_shift
    }
  }
  if (is.null(parameters$log_init_Z)) {
    p$log_init_Z <- log(d$M + .3)
    # Keep the default start inside the default upper bound for large M.
    if (is.null(parameters.U$log_init_Z) && p$log_init_Z >= config$parameters.U$log_init_Z)
      config$parameters.U$log_init_Z <- log(2 * (d$M + .3))
  }
  # Length-at-age standard deviations must stay positive during optimization.
  t0_name <- if (model == "ACL") "t0" else "log_t0"
  t0_upper <- if (model == "ACL") min(d$age)*(1-1e-6) else if (t0_lower == 0) log(min(d$age)*(1-1e-6)) else
    log(min(d$age) - t0_lower) + log1p(-1e-6)
  config$parameters.U[[t0_name]] <- min(config$parameters.U[[t0_name]], t0_upper)
  if ((if (model == "ACL") p$t0 else t0_lower + exp(p$log_t0)) >= min(d$age)) stop("t0 must be below the recruitment age.", call. = FALSE)
  p$dev_log_R <- rep(0, d$Y)
  p$dev_log_F <- array(0, c(if (F_structure == "year") 1L else if (model == "ACL") d$A else d$L, d$Y))
  p$dev_log_N0 <- rep(0, .acl_initial_deviation_count(structure$choices, d$A))
  mapping <- .acl_map(p, map, model)
  if (F_structure == "year") {
    group_parameter <- if (model == "ACL") "logit_log_F_a" else "logit_log_F_l"
    mapping[[group_parameter]] <- factor(NA)
  }
  restricted_random <- .acl_check_random_map(mapping, model, F_structure)
  random <- c("dev_log_R", "dev_log_F", "dev_log_N0")
  # Clamp all starting values to the valid named bounds before building the tape,
  # and record every start that was moved.
  clamped <- NULL
  for (nm in names(config$parameters)) {
    if (is.null(mapping[[nm]]) || any(!is.na(mapping[[nm]]))) {
      inside <- max(config$parameters.L[[nm]], min(config$parameters.U[[nm]], p[[nm]]))
      if (!isTRUE(inside == p[[nm]]))
        clamped <- rbind(clamped, data.frame(parameter = nm, start = p[[nm]], used = inside,
          lower = config$parameters.L[[nm]], upper = config$parameters.U[[nm]],
          supplied = !is.null(parameters[[nm]])))
      p[[nm]] <- inside
    }
  }
  list(data = d, parameters = p, config = config, map = mapping,
       random = random, F_structure = F_structure, structure = structure$choices,
       clamped_starts = clamped, restricted_random = restricted_random, t0_lower = t0_lower,
       mean_log_R_shift = mean_log_R_shift)
}

# Tell the user about starting values that were moved into the bounds. A start
# the user supplied gives a warning; a default start gives a message.
.acl_report_clamped <- function(clamped, silent = FALSE) {
  if (is.null(clamped) || !nrow(clamped)) return(invisible(NULL))
  number <- function(v) .acl_sentence_number(v, 6L)
  describe <- function(x) paste(sprintf("%s (%s moved to %s; bounds %s to %s)",
    x$parameter, number(x$start), number(x$used), number(x$lower), number(x$upper)), collapse = "; ")
  user <- clamped[clamped$supplied, , drop = FALSE]
  if (nrow(user))
    warning("Supplied starting values outside their bounds were moved to the nearest bound: ",
            describe(user), ". Supply parameters.L and parameters.U that contain the start.", call. = FALSE)
  other <- clamped[!clamped$supplied, , drop = FALSE]
  if (nrow(other) && !silent)
    message("Default starting values outside the bounds were moved to the nearest bound: ", describe(other), ".")
  invisible(NULL)
}

# Compare the objectives of the starts that converged. Different values mean
# that the likelihood has several local optima for these data.
.acl_start_summary <- function(starts) {
  objective <- vapply(starts, function(x) if (is.finite(x$objective)) x$objective else NA_real_, numeric(1))
  converged <- vapply(starts, function(x) isTRUE(x$convergence == 0L), logical(1)) & is.finite(objective)
  best <- suppressWarnings(min(objective, na.rm = TRUE))
  usable <- objective[converged]
  list(nstarts = length(starts), converged = sum(converged), best_objective = best,
       objective_range = if (length(usable) > 1L) diff(range(usable)) else NA_real_,
       agree_with_best = sum(converged & objective - best <= 1e-3))
}

.acl_check_fit_flags <- function(polish, silent, output) {
  flags <- list(polish = polish, silent = silent, output = output)
  for (nm in names(flags)) {
    value <- flags[[nm]]
    if (!is.logical(value) || length(value) != 1L || is.na(value))
      stop(nm, " must be TRUE or FALSE.", call. = FALSE)
  }
  invisible(TRUE)
}

.acl_fit <- function(model, prepared, parameters, parameters.L, parameters.U, map,
                     train_times, ncores, silent, output, control, nstarts = ncores,
                     F_structure = c("group_year", "year"), polish = TRUE) {
  F_structure <- .acl_match_choice(F_structure, partial = TRUE)
  start_spread <- .acl_start_spread(if (is.null(prepared$start_spread)) .15 else prepared$start_spread)
  .acl_check_fit_flags(polish, silent, output)
  .acl_check_speed_options()
  control <- .acl_fit_control(control)
  train_times <- .acl_positive_integer(train_times, "train_times")
  ncores <- .acl_positive_integer(ncores, "ncores")
  nstarts <- .acl_positive_integer(nstarts, "nstarts")
  workers <- .acl_workers(min(ncores, nstarts))
  started <- proc.time()[["elapsed"]]
  setup <- .acl_model_setup(model, prepared, parameters, parameters.L,
                            parameters.U, map, F_structure)
  config <- setup$config; p <- setup$parameters; d <- setup$data
  mapping <- setup$map; random <- setup$random
  .acl_report_clamped(setup$clamped_starts, silent)
  .acl_partial_set_note(prepared$structure, model, silent)
  .acl_q_age_start_note(setup$mean_log_R_shift, d$q_age, silent)
  .acl_symmetric_start_note(.acl_symmetric_supplied(prepared$structure, parameters, model), silent)
  .acl_t0_lower_start_note(.acl_t0_lower_start(prepared$t0_lower, parameters, model,
                                                isTRUE(.acl_notes$t0_sources_differ)), silent)
  if (!silent && length(setup$restricted_random))
    message("The map ties or fixes entries of ", paste(setup$restricted_random, collapse = ", "),
            ". The objective keeps the density of the complete array, so it (and AIC) cannot be compared ",
            "with fits that use a different map for these deviations.")
  if (!silent && isTRUE(prepared$zero_observations > 0))
    message(prepared$zero_observations, " zero survey observation(s) are treated as missing (zero_action = \"missing\"). ",
            "Length bins with many zeros are then informed only by their positive values.")
  if (silent) {
    invisible(utils::capture.output(info <- .acl_compile(model)))
  } else info <- .acl_compile(model)
  make_obj <- function() TMB::MakeADFun(d, p, random = random, map = mapping,
    DLL = info$dll_name, inner.control = list(trace = FALSE, maxit = 500), silent = TRUE)
  obj <- make_obj(); bounds <- .acl_bounds(obj$par, config)
  if (!length(obj$par)) stop("At least one fixed-effect parameter must remain free.", call. = FALSE)
  if (!silent) message("Fitting ", model, " with ", nstarts, " start(s) on ", workers, " worker(s).")
  if (workers == 1L) {
    # One TMB object serves every sequential start; it is reset before each.
    starts <- lapply(seq_len(nstarts), function(i) .acl_fit_start(i, d, p,
      mapping, random, info$dll_name, bounds, train_times, control,
      obj = obj, start_spread = start_spread))
    if (nstarts > 1L) .acl_reset_obj(obj)
  } else {
    cl <- parallel::makeCluster(workers)
    on.exit(if (!is.null(cl)) parallel::stopCluster(cl), add = TRUE)
    .acl_initialize_workers(cl, dll_path = info$dll_path)
    starts <- parallel::parLapply(cl, seq_len(nstarts), .acl_fit_start,
       data = d, params = p, mapping = mapping, random = random, dll = info$dll_name,
       bounds = bounds, train_times = train_times, control = control,
       start_spread = start_spread)
    parallel::stopCluster(cl)
    cl <- NULL
  }
  values <- vapply(starts, function(x) if (is.finite(x$objective)) x$objective else Inf, numeric(1))
  if (all(!is.finite(values))) stop(.acl_starts_failed_message(starts), call. = FALSE)
  opt <- starts[[which.min(values)]]
  start_diagnostics <- do.call(rbind, lapply(starts, function(s) data.frame(
    start_id = s$start_id, pid = s$pid, started_at = s$started_at, finished_at = s$finished_at,
    elapsed = s$elapsed, cpu_seconds = s$cpu_seconds, objective = s$objective,
    convergence = s$convergence)))
  raw_opt <- opt
  refined <- .acl_polish(obj, opt$par, bounds$lower, bounds$upper, enabled = polish)
  opt$par <- refined$par
  # Re-evaluate in this process to synchronize random effects, reports and gradients.
  opt$objective <- obj$fn(opt$par)
  gradient <- as.numeric(obj$gr(opt$par)); names(gradient) <- names(opt$par)
  report <- obj$report()
  if (F_structure == "year")
    report[[if (model == "ACL") "phi_log_F_a" else "phi_log_F_l"]] <- NULL
  # A covariance matrix that is not positive definite can have negative
  # variances, and their square root gives the warning "NaNs produced", in
  # TMB::sdreport() and in summary() below. The standard errors keep NaN,
  # and the diagnostics report that matrix, so only this warning is muffled.
  muffle_nan <- function(w) if (grepl("NaNs produced", conditionMessage(w), fixed = TRUE))
    invokeRestart("muffleWarning")
  sdresult <- tryCatch(withCallingHandlers(.acl_sdreport(obj, opt$par), warning = muffle_nan),
    error = function(e) {
      warning("Standard errors could not be calculated (", sub("[.[:space:]]+$", "", conditionMessage(e)),
              "), so the fit has none and fails the numerical checks; see summary(fit).", call. = FALSE)
      NULL
    })
  # Numerical Hessian evaluations can leave the live TMB object at a perturbed
  # parameter, including after a failed standard-error calculation. Restore the
  # fitted joint mode before returning it for downstream report/evaluation use.
  # Keep this outside the uncertainty handler: failure to restore the fitted
  # objective must not be mistaken for merely unavailable standard errors.
  restored_objective <- obj$fn(opt$par)
  if (!is.finite(restored_objective))
    stop("Could not restore the fitted TMB objective after standard-error calculation.",
         call. = FALSE)
  sd_info <- if (is.null(sdresult)) NULL else attr(sdresult, "acl_sd_info")
  if (!silent && !is.null(sd_info)) message(.acl_sd_message(sd_info))
  est_std <- if (is.null(sdresult)) NULL else withCallingHandlers(summary(sdresult), warning = muffle_nan)
  covariance <- if (is.null(sdresult)) NULL else sdresult$cov.fixed
  if (!is.null(covariance)) dimnames(covariance) <- list(names(opt$par), names(opt$par))
  distances <- c(opt$par - bounds$lower, bounds$upper - opt$par)
  mgc <- max(abs(gradient))
  # Muffled nlminb() warnings "NA/NaN function evaluation" of all starts.
  nan_evaluations <- .acl_nan_total(starts)
  result <- list(obj = obj, opt = opt, report = report, est_std = est_std,
    vcov = covariance, pdHess = if (is.null(sdresult)) NA else isTRUE(sdresult$pdHess),
    sd_info = sd_info, gradient = gradient, max_abs_gradient = mgc, final_outer_mgc = mgc,
    bound_hit = any(distances <= 1e-7), bound_check = distances,
    converge = opt$message, convergence_code = opt$convergence,
    par_low_up = cbind(estimate = opt$par, lower = bounds$lower, upper = bounds$upper),
    model_type = model, year = prepared$year, age = d$age,
    len_mid = prepared$bins$mid, len_label = prepared$bins$labels,
    len_border = prepared$bins$border, len_lower = prepared$bins$lower, len_upper = prepared$bins$upper,
    growth_step = prepared$growth_step, elapsed = proc.time()[["elapsed"]]-started,
    starts = starts, start_diagnostics = start_diagnostics,
    nstarts = nstarts, workers = workers, observations = prepared$observations,
    F_structure = F_structure, optimizer_history = raw_opt$optimizer_history,
    nan_evaluations = nan_evaluations,
    raw_opt = raw_opt, refinement = refined[setdiff(names(refined), "par")],
    structure = setup$structure, t0_lower = setup$t0_lower, start_summary = .acl_start_summary(starts),
    start_spread = start_spread, clamped_starts = setup$clamped_starts,
    zero_observations = prepared$zero_observations,
    restricted_random = setup$restricted_random)
  result$diagnostics <- .acl_fit_diagnostics(result)
  if (isTRUE(result$start_summary$objective_range > 2))
    result$diagnostics$issues <- c(result$diagnostics$issues, sprintf(
      "starts converged to different optima (objective range %.3g over %d converged starts; the lowest is reported)",
      result$start_summary$objective_range, result$start_summary$converged))
  if (!silent && length(result$diagnostics$issues)) {
    text <- paste(result$diagnostics$issues, collapse = "; ")
    if (length(result$diagnostics$advice))
      text <- paste0(text, ". ", paste(result$diagnostics$advice, collapse = " "))
    # The muffled optimizer warnings are reported only for a fit that fails
    # the numerical checks.
    nan_note <- if (!isTRUE(result$diagnostics$numerical_ok)) .acl_nan_note(nan_evaluations)
    if (!is.null(nan_note)) text <- paste0(text, if (endsWith(text, ".")) " " else ". ", nan_note)
    message("Fit diagnostics: ", text)
  }
  # Notes do not change the verdict, for example the code of nlminb() of a
  # fit that passes the numerical checks after the refinement.
  if (!silent && length(result$diagnostics$notes))
    message("Fit note: ", paste(result$diagnostics$notes, collapse = " "))
  if (!silent && nrow(result$diagnostics$plausibility))
    message("Plausibility notes: ", paste(result$diagnostics$plausibility$note, collapse = " "))
  result$growth_check <- .acl_growth_check(result)
  if (!silent && isTRUE(result$growth_check$stalled)) message(result$growth_check$message)
  .acl_single_start_note(nstarts, silent)
  if (output) .acl_save_output(result, prepared$data.CatL, silent)
  result
}
# With growth_transition = "midpoint" every fish of a length bin grows from the
# bin midpoint, so a bin is not left when the growth increment in one time
# step is well below half the bin width. Growth then stops at that length
# whatever the value of Linf. The check finds the smallest length bin, with a
# midpoint below 90% of the estimated Linf, in which fish stay with a
# probability of at least 0.99 per time step. With starting lengths spread
# over the bin this probability is one minus the increment divided by the bin
# width, which is far below 0.99 at such lengths.
.acl_growth_check <- function(fit, threshold = 0.99, fraction = 0.9) {
  if (!identical(fit$model_type, "ALSCL")) return(NULL)
  G <- fit$report$G; Linf <- fit$report$Linf; mid <- fit$len_mid
  transition <- fit$structure$growth_transition
  if (is.null(transition)) transition <- "midpoint"
  out <- list(stalled = FALSE, growth_transition = transition, length = NA_real_,
              stay_probability = NA_real_, Linf = Linf, message = "")
  if (transition != "midpoint" || !is.matrix(G) || length(mid) != nrow(G) || nrow(G) < 2L ||
      length(Linf) != 1L || !is.finite(Linf) || any(!is.finite(diag(G)))) return(out)
  stay <- diag(G)[-nrow(G)]
  hit <- which(stay >= threshold & mid[-nrow(G)] < fraction * Linf)
  if (!length(hit)) return(out)
  j <- hit[1L]
  out$stalled <- TRUE; out$length <- mid[j]; out$stay_probability <- stay[j]
  out$message <- sprintf(paste0(
    "Growth stops near length %s in this fit: fish in the length bin with midpoint %s stay in it with ",
    "probability %.3f per time step, and the estimated Linf is %s. With growth_transition = \"midpoint\" ",
    "this happens when the growth increment in one time step is small relative to the width of the length bins. ",
    "Consider a refit with structure = \"von_bertalanffy\" and compare the objective values; see ?run_alscl."),
    format(mid[j]), format(mid[j]), stay[j], format(signif(Linf, 4)))
  out
}
# The figures and the diagnostics table of output = TRUE. With silent = TRUE
# the lines that diagnose_model() prints are not shown.
.acl_save_output <- function(result, data.CatL, silent = FALSE) {
  dir.create("output/figures/result", recursive = TRUE, showWarnings = FALSE)
  dir.create("output/tables", recursive = TRUE, showWarnings = FALSE)
  plots <- list(recruitment = function() plot_recruitment(result), SSB = function() plot_SSB(result),
                biomass = function() plot_biomass(result), abundance = function() plot_abundance(result),
                catch = function() plot_catch(result), CatL = function() plot_CatL(result),
                fishing_mortality = function() plot_fishing_mortality(result),
                residuals = function() plot_residuals(result), VB = function() plot_VB(result))
  for (nm in names(plots)) {
    file <- file.path("output/figures/result", paste0("plot_", nm, ".png"))
    tryCatch(acl_save_plot(plots[[nm]](), file), error = function(e)
      warning("Could not save the figure ", file, ": ", conditionMessage(e), call. = FALSE))
  }
  printed <- utils::capture.output(table <- diagnose_model(data.CatL, result))
  if (!isTRUE(silent) && length(printed)) cat(printed, sep = "\n")
  utils::write.csv(table, "output/tables/diagnostics.csv", row.names = FALSE)
  invisible(NULL)
}
