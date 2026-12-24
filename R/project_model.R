#' Project conditional population scenarios from a fitted assessment
#'
#' Projects the population of a fit forward in time under the future fishing
#' mortality, recruitment, weights, maturity and natural mortality that the
#' user supplies. The projection is deterministic and conditional on these
#' inputs, so it shows the consequence of a scenario and is not a forecast.
#'
#' @param fit An ACL or ALSCL fit that keeps the report of its last time step.
#' @param F Future instantaneous fishing mortality rate per time step. A
#'   numeric vector with one value per future time step gives a rate shared
#'   by all ages or lengths; a matrix with one row per age class (ACL) or
#'   length bin (ALSCL) and one column per future time step gives it by age
#'   or length.
#' @param recruitment Numeric vector of recruitment numbers, one per future
#'   time step. Its length sets the number of future time steps; zero
#'   recruitment is allowed.
#' @param weight,maturity Complete numeric matrices with one row per length
#'   bin and one column per future time step. Weights must be nonnegative and
#'   maturity proportions between zero and one; no values are carried
#'   forward or recycled. Optional row names must match the fitted length
#'   labels or midpoints, and column names the future times. A column name
#'   matches a future time when it lies within one hundredth of a time step
#'   of it, so monthly times written with three or more decimals (for
#'   example 2001.083) match. The column names of a matrix F, and of a
#'   matrix M with one column per future time step, are checked in the same
#'   way.
#' @param M Future natural mortality rate per time step, a nonnegative number
#'   or one value per future time step. NULL uses the M stored in the recipe
#'   of the fit. A fit without a recipe needs M, and its first value then
#'   also sets the natural mortality of the last fitted time step. A matrix
#'   with one row per age class and one column per future time step, or one
#'   column that is used for every future time step, gives the future rate
#'   by age. Optional column names of the first form must match the future
#'   times, as for `weight`; remove the column names of a matrix whose names
#'   are not future times. The rows are read in order: row names that are
#'   numbers must be the fitted ages in their order (the last may end in
#'   "+"), and the error names the first row that differs. For a fit with a
#'   natural mortality rate by age and time step (see [run_acl()]), NULL
#'   uses the fitted rate by age when it is the same in every time step;
#'   when it varies over time the future rate must be supplied, because no
#'   value is carried forward. For an
#'   ALSCL fit with a natural mortality rate by length, NULL uses that rate
#'   by length; a different future rate by length cannot be supplied, and a
#'   number, one value per future time step or a matrix replaces it with a
#'   rate by age. The last fitted time step uses its fitted rate.
#' @param allow_failed_fit Logical; default FALSE. A fit that failed the
#'   convergence diagnostics is rejected unless this is TRUE: a fit with
#'   `diagnostics$numerical_ok = FALSE` or, for a fit without stored
#'   diagnostics, a maximum absolute gradient of 0.001 or more, a stored
#'   gradient with an infinite value or NaN, a Hessian that is not positive
#'   definite or a parameter at an optimizer bound or at a natural-scale
#'   boundary. A missing gradient, or NA in it, leaves the status of such a fit
#'   unknown. An explicit override gives a warning and is recorded in the
#'   result. Use it only to explore scenarios for a fit that failed the
#'   convergence diagnostics.
#' @return A list with `summary` (future time, N, B, SSB, Rec, CN, CB, F_mean,
#'   F_apical), long `trajectories`, `fishing_mortality`, future `F`, `states`
#'   (NA, NL and, for ALSCL, NLA), `catch` (CNA and CNL), supplied `biology`,
#'   time metadata, and explicit `assumptions`. CN is catch in numbers; CB is
#'   catch in weight, in the unit of the supplied weights.
#' @details The projection has no confidence intervals and no estimated
#'   stock-recruitment relationship, and it computes neither maximum
#'   sustainable yield nor a total allowable catch.
#'
#'   Population states, biomass and SSB refer to the start of each future
#'   time step. The first future state is the population of the last fitted
#'   time step, survived through its fitted F and M, plus the first supplied
#'   recruitment. The future F and M of time step t set the catch in that
#'   time step and the survival into t + 1; they do not replace the fitted F
#'   of the last time step. A future F given for one time step therefore changes the
#'   catch but not the SSB at the start of that time step; project at least
#'   two time steps to see its effect on the population.
#'
#'   ACL uses its fitted age-length transition matrix and age survival with a
#'   plus group; ALSCL uses its fitted numbers at length and age and its
#'   growth matrix, with survival before growth. Growth and the age-length
#'   probabilities stay fixed. ACL catch at length, and with it catch in
#'   weight, is derived from catch at age through the fitted age-length
#'   transition matrix. F_mean is the unweighted mean of F over ages (ACL) or
#'   length bins (ALSCL) and F_apical the maximum over the same groups, which
#'   is the apical F (the maximum F over ages) for ACL and the maximum F over
#'   length bins for ALSCL; neither converts a rate per quarter to an annual
#'   rate.
#'
#'   The projection needs only the saved report arrays and metadata, not the
#'   TMB object, and the result keeps every assumption and supplied input. A
#'   fit that does not record the verdict of the convergence diagnostics is
#'   accepted with the status "unknown" unless its gradient, Hessian or bound
#'   status shows a failure (see `allow_failed_fit`); check its diagnostics
#'   before using the projection. Passing the convergence diagnostics does not
#'   show that the model is adequate or its parameters identifiable. The
#'   assumptions record `source_fit_status` as "passed", "failed", or
#'   "unknown", along with `source_fit_numerical_ok` and whether a
#'   `failed_fit_override` was used.
#' @examples
#' \donttest{
#' fit <- run_acl(YTF_example, silent = TRUE)
#' h <- 4L
#' nlength <- length(fit$len_mid)
#' future_weight <- matrix(1, nlength, h) # replace with species-specific values
#' future_maturity <- matrix(.5, nlength, h)
#' scenario <- project_model(fit, F = rep(.15, h),
#'   recruitment = rep(tail(fit$report$Rec, 1), h),
#'   weight = future_weight, maturity = future_maturity)
#' scenario$summary
#' }
#' @export
project_model <- function(fit, F, recruitment, weight, maturity, M = NULL,
                          allow_failed_fit = FALSE) {
  .acl_stop_if_failed(fit)
  if (!is.list(fit) || !is.list(fit$report))
    stop("fit must contain a fitted population report.", call. = FALSE)
  model <- toupper(fit$model_type)
  if (length(model) != 1L || !model %in% c("ACL", "ALSCL"))
    stop("fit$model_type must be ACL or ALSCL.", call. = FALSE)
  .acl_check_flag(allow_failed_fit, "allow_failed_fit")
  screen <- .acl_source_screen(fit)
  failed_fit <- isFALSE(screen)
  if (failed_fit) {
    if (!allow_failed_fit)
      stop("The original fit failed the convergence diagnostics. ",
        "Review summary(fit); set allow_failed_fit = TRUE only for an exploratory projection.",
        call. = FALSE)
    warning("The original fit failed the convergence diagnostics; this exploratory projection uses that failed fit ",
      "because allow_failed_fit = TRUE.", call. = FALSE)
  }
  if (!is.numeric(recruitment) || !is.null(dim(recruitment)) || !length(recruitment) ||
      any(!is.finite(recruitment)) || any(recruitment < 0))
    stop("recruitment must contain finite nonnegative numbers for every future time step.", call. = FALSE)
  horizon <- length(recruitment)
  L <- length(fit$len_mid); A <- length(fit$age); Y <- length(fit$year)
  coordinates <- .acl_check_coordinates(fit, L, Y)
  if (L < 2L || A < 2L || !is.numeric(fit$age) || any(!is.finite(fit$age)) ||
      any(diff(fit$age) <= 0) || Y < 1L)
    stop("Fit age, length and time dimensions are invalid.", call. = FALSE)
  step <- .acl_check_time_step(fit)
  if (any(abs(diff(fit$age) - step) > 1e-8 * max(1, step)))
    stop("Fitted ages must advance by one model time step.", call. = FALSE)
  years <- tail(coordinates$year, 1L) + seq_len(horizon) * step
  if (any(!is.finite(years)) || any(diff(c(tail(fit$year, 1L), years)) <= 0))
    stop("Future time grid is not finite and increasing.", call. = FALSE)
  check_matrix <- function(x, nr, nc, name, upper = Inf) {
    if (!is.matrix(x) || !is.numeric(x) || !identical(dim(x), as.integer(c(nr, nc))) ||
        any(!is.finite(x)) || any(x < 0) || any(x > upper))
      stop(name, " must be a finite nonnegative ", nr, "-by-", nc,
        " matrix", if (is.finite(upper)) paste0(" with values at most ", upper) else "", ".", call. = FALSE)
    x
  }
  check_times <- function(x, name) {
    if (!is.null(colnames(x))) {
      supplied <- suppressWarnings(as.numeric(colnames(x)))
      # As .acl_time_grid() does for survey time labels, a name stands for a
      # future time when it lies within one hundredth of a time step of it,
      # so that monthly times written with three or more decimals match.
      # Annual and quarterly names equal the future times exactly. A name
      # that is not a number matches no time. The message prints the future
      # time with 15 significant digits, a name that matches.
      differs <- which(!is.finite(supplied) | abs(supplied - years) > 0.01 * step)
      if (length(differs))
        stop(name, " column names must match future times: column ", differs[1L], " is named ",
             colnames(x)[differs[1L]], " and the future time is ", format(years[differs[1L]], digits = 15),
             ". Name each column by its future time, to within one hundredth of a time step, or remove the",
             " column names.", call. = FALSE)
    }
    x
  }
  check_names <- function(x, row_values, row_labels, name) {
    if (!is.null(rownames(x)) && !identical(rownames(x), as.character(row_values)) &&
        !identical(rownames(x), as.character(row_labels)))
      stop(name, " row names must match the fitted group order.", call. = FALSE)
    check_times(x, name)
  }
  weight <- check_names(check_matrix(weight, L, horizon, "weight"),
    coordinates$length, coordinates$labels, "weight")
  maturity <- check_names(check_matrix(maturity, L, horizon, "maturity", 1),
    coordinates$length, coordinates$labels, "maturity")
  groups <- if (model == "ACL") A else L
  group_values <- if (model == "ACL") fit$age else coordinates$length
  group_labels <- if (model == "ACL") as.character(fit$age) else coordinates$labels
  if (is.numeric(F) && is.null(dim(F)) && length(F) == horizon)
    F <- matrix(rep(F, each = groups), groups, horizon)
  # One message names both accepted forms of F, whether its shape or its
  # values are wrong.
  if (!is.matrix(F) || !is.numeric(F) || !identical(dim(F), as.integer(c(groups, horizon))) ||
      any(!is.finite(F)) || any(F < 0))
    stop("F must be one finite nonnegative value per future time step (", horizon,
         ") or a finite nonnegative matrix with ", groups, " rows (one per ",
         if (model == "ACL") "age class" else "length bin", ") and ",
         if (horizon == 1L) "one column" else paste(horizon, "columns"), ".", call. = FALSE)
  F <- check_names(F, group_values, group_labels, "F")
  # Recipes retain the inputs as supplied, including a possible 1 x 1 matrix.
  original_M <- .acl_M_value(fit$recipe$args$M)
  M <- .acl_M_value(M)
  legacy_M <- is.null(original_M)
  # A natural mortality rate by age or by length, in the fit or in M, follows
  # a separate path; a single fitted rate with a single future rate or one
  # rate per future period is computed as in earlier versions.
  by_group <- (!legacy_M && !(is.atomic(original_M) && length(original_M) == 1L)) ||
    (is.numeric(M) && length(dim(M)) == 2L)
  rates <- if (by_group) .acl_projection_M(original_M, M, model, L, A, Y, horizon) else NULL
  # The column names of a matrix M with one column per future time step are
  # checked as those of F, weight and maturity (stricter than in a fit, where
  # a leading X is dropped and names that are not numbers are not checked);
  # one column that is used for every future time step stands for no single
  # time and is not checked.
  if (is.numeric(M) && length(dim(M)) == 2L && ncol(M) == horizon && horizon > 1L) check_times(M, "M")
  # The rows of a matrix M are applied by position, so row names that are
  # ages must be the fitted ages in their order, as in a fit.
  if (is.numeric(M) && length(dim(M)) == 2L) .acl_check_row_names(M, "M", ages = fit$age, step = step)
  if (!by_group) {
    if (!is.null(original_M)) .acl_scalar(original_M, "original fitted M", 0)
    if (is.null(M)) {
      if (legacy_M) stop("Original fitted M is unavailable; supply M explicitly for this legacy fit.", call. = FALSE)
      M <- original_M
    }
    if (is.numeric(M) && is.null(dim(M)) && !length(M) %in% c(1L, horizon))
      stop("M has ", length(M), " values. M must be ", .acl_projection_M_forms(A, horizon), ".", call. = FALSE)
    if (!is.numeric(M) || !is.null(dim(M)) || !length(M) %in% c(1L, horizon) ||
        any(!is.finite(M)) || any(M < 0))
      stop("M must be finite and nonnegative, with one value or one per future time step.", call. = FALSE)
    M <- rep(M, length.out = horizon)
    if (legacy_M) original_M <- M[1L]
  }
  pla <- check_matrix(fit$report$pla, L, A, "fitted pla")
  if (any(abs(colSums(pla) - 1) > 1e-8))
    stop("Each fitted pla column must sum to one.", call. = FALSE)
  terminal_F <- check_matrix(fit$report[[if (model == "ACL") "F" else "FL"]],
    groups, Y, "fitted F")[, Y]
  if (by_group) {
    if (!is.finite(max(terminal_F, F) + max(rates$terminal, rates$future)))
      stop("Total mortality overflowed; use finite representable F + M.", call. = FALSE)
  } else if (any(!is.finite(terminal_F + original_M)) || any(!is.finite(sweep(F, 2L, M, "+"))))
    stop("Total mortality overflowed; use finite representable F + M.", call. = FALSE)
  NA_state <- matrix(0, A, horizon)
  NL <- matrix(0, L, horizon)
  CNA <- matrix(0, A, horizon)
  CNL <- matrix(0, L, horizon)
  NLA <- if (model == "ALSCL") array(0, c(L, A, horizon)) else NULL
  G <- NULL
  if (model == "ACL") {
    previous <- check_matrix(fit$report[["NA"]], A, Y, "fitted NA")[, Y]
  } else {
    full <- fit$report$NLA
    if (!is.array(full) || !is.numeric(full) || !identical(dim(full), as.integer(c(L, A, Y))) ||
        any(!is.finite(full)) || any(full < 0))
      stop("fitted NLA must be a finite nonnegative length-by-age-by-time array.", call. = FALSE)
    previous <- matrix(full[, , Y], L, A)
    G <- check_matrix(fit$report$G, L, L, "fitted growth matrix")
    if (any(abs(colSums(G) - 1) > 1e-8))
      stop("Each fitted growth-matrix column must sum to one.", call. = FALSE)
  }
  for (t in seq_len(horizon)) {
    source_F <- if (t == 1L) terminal_F else F[, t - 1L]
    if (by_group) {
      # M by age (ACL) or by length and age (ALSCL: a length-by-age matrix).
      at <- function(period) if (model == "ACL") rates$future[, period] else rates$future[, , period]
      source_M <- if (t == 1L) rates$terminal else at(t - 1L)
      survival <- exp(-(source_F + source_M))
      catch_fraction <- if (model == "ACL") .acl_projection_catch_fraction(F[, t], at(t)) else
        matrix(.acl_projection_catch_fraction(rep(F[, t], A), as.vector(at(t))), L, A)
    } else {
      source_M <- if (t == 1L) original_M else M[t - 1L]
      survival <- exp(-(source_F + source_M))
      catch_fraction <- .acl_projection_catch_fraction(F[, t], M[t])
    }
    if (model == "ACL") {
      next_state <- numeric(A)
      next_state[1L] <- recruitment[t]
      if (A > 2L) next_state[2L:(A - 1L)] <- previous[seq_len(A - 2L)] * survival[seq_len(A - 2L)]
      next_state[A] <- previous[A - 1L] * survival[A - 1L] + previous[A] * survival[A]
      NA_state[, t] <- next_state
      NL[, t] <- as.vector(pla %*% next_state)
      CNA[, t] <- next_state * catch_fraction
      CNL[, t] <- as.vector(pla %*% CNA[, t])
    } else {
      survived <- if (by_group) previous * survival else sweep(previous, 1L, survival, "*")
      next_state <- matrix(0, L, A)
      next_state[, 1L] <- pla[, 1L] * recruitment[t]
      if (A > 2L) next_state[, 2L:(A - 1L)] <- G %*% survived[, seq_len(A - 2L), drop = FALSE]
      next_state[, A] <- as.vector(G %*% (survived[, A - 1L] + survived[, A]))
      NLA[, , t] <- next_state
      NA_state[, t] <- colSums(next_state)
      NL[, t] <- rowSums(next_state)
      catch_at_length_age <- if (by_group) next_state * catch_fraction else
        sweep(next_state, 1L, catch_fraction, "*")
      CNA[, t] <- colSums(catch_at_length_age)
      CNL[, t] <- rowSums(catch_at_length_age)
    }
    previous <- next_state
  }
  summary <- data.frame(year = years, N = colSums(NA_state), B = colSums(NL * weight),
    SSB = colSums(NL * weight * maturity), Rec = as.numeric(recruitment),
    CN = colSums(CNA), CB = colSums(CNL * weight), F_mean = colMeans(F),
    F_apical = apply(F, 2L, max), row.names = NULL)
  if (any(!is.finite(as.matrix(summary))))
    stop("Projection produced nonfinite population or biomass values.", call. = FALSE)
  dimnames(NA_state) <- dimnames(CNA) <- list(as.character(fit$age), as.character(years))
  dimnames(NL) <- dimnames(CNL) <- list(coordinates$labels, as.character(years))
  dimnames(F) <- list(group_labels, as.character(years))
  if (!is.null(NLA)) dimnames(NLA) <- list(coordinates$labels, as.character(fit$age), as.character(years))
  if (by_group) {
    M <- rates$supplied
    if (is.matrix(M)) dimnames(M) <- list(as.character(fit$age), as.character(years))
    original_M <- rates$terminal_supplied
  }
  quantities <- setdiff(names(summary), "year")
  trajectories <- data.frame(year = rep(years, times = length(quantities)),
    quantity = rep(quantities, each = horizon), value = unlist(summary[quantities], use.names = FALSE))
  fishing <- data.frame(year = rep(years, each = groups),
    group = rep(group_values, times = horizon),
    group_type = if (model == "ACL") "age" else "length", F = as.vector(F))
  list(summary = summary, trajectories = trajectories, fishing_mortality = fishing,
    F = F, states = list("NA" = NA_state, NL = NL, NLA = NLA), catch = list(CNA = CNA, CNL = CNL),
    biology = list(weight = weight, maturity = maturity, M = M), model_type = model,
    year = years, time_step = step, terminal_year = tail(fit$year, 1L),
    assumptions = list(deterministic = TRUE, uncertainty = "none",
      recruitment = "explicitly supplied numbers", growth = "fixed fitted pla and growth matrix",
      terminal_F = terminal_F, terminal_M = original_M,
      terminal_M_source = if (legacy_M) "explicit M[1] for legacy fit" else "original fit recipe",
      natural_mortality = if (by_group) rates$form else "single rate per period",
      state_timing = "start of each future period",
      mortality_timing = "terminal fitted F/M produce first future state; future F[t]/M[t] produce catch[t] and survival to t+1",
      mortality_units = "instantaneous per model time step; not annualized",
      source_fit_numerical_ok = if (failed_fit) FALSE else fit$diagnostics$numerical_ok,
      source_fit_status = if (failed_fit) "failed" else if (isTRUE(screen)) "passed" else "unknown",
      failed_fit_override = failed_fit && allow_failed_fit))
}

# Natural mortality rates of a projection when the fit or the future rate is
# by age or by length. Returns the rate of the terminal fitted interval and of
# every future period in the shape the population loop needs: by age for ACL
# (a vector and an age-by-period matrix) and by length and age for ALSCL (a
# matrix and a length-by-age-by-period array). `supplied` and
# `terminal_supplied` keep the rates in the shape of the inputs for the result.
.acl_projection_M <- function(original_M, M, model, L, A, Y, horizon) {
  legacy <- is.null(original_M)
  fitted <- if (legacy) NULL else tryCatch(.acl_M_input(original_M, A, L, Y), error = function(e)
    stop("The natural mortality rate stored in the fit recipe does not match the fit: ",
         conditionMessage(e), call. = FALSE))
  if (!legacy && fitted$form == "length" && model == "ACL")
    stop("The fit recipe holds a natural mortality rate by length, which ACL does not use.", call. = FALSE)
  describe <- .acl_projection_M_forms(A, horizon)
  by_length <- FALSE
  if (is.null(M)) {
    if (legacy) stop("Original fitted M is unavailable; supply M explicitly for this legacy fit.", call. = FALSE)
    if (fitted$form == "length") {
      by_length <- TRUE
    } else if (any(fitted$M != fitted$M[, 1L])) {
      # fitted$M is the age-by-time matrix of the fit, also when the recipe
      # holds one column or a full matrix whose columns are equal; a rate
      # that is the same in every time step is carried forward.
      stop("The fitted natural mortality rate varies over time, and no value is carried forward. ",
           "Supply M for the future time steps: ", describe, ".", call. = FALSE)
    } else future <- matrix(fitted$M[, 1L], A, horizon)
  } else {
    if (!is.numeric(M) || length(dim(M)) > 2L || any(!is.finite(M)) || any(M < 0))
      stop("M must be finite and nonnegative: ", describe, ".", call. = FALSE)
    if (length(dim(M)) == 2L) {
      if (nrow(M) != A || !ncol(M) %in% c(1L, horizon))
        stop("M is a matrix with ", nrow(M), " rows and ", ncol(M), " columns. M must be ", describe, ".",
             call. = FALSE)
      future <- matrix(as.numeric(M), A, horizon)
    } else {
      # A vector of the wrong length, such as one value per length bin.
      if (!length(M) %in% c(1L, horizon))
        stop("M has ", length(M), " values. M must be ", describe, ".",
             if (!legacy && fitted$form == "length")
               " To keep the fitted natural mortality rate by length, use M = NULL.", call. = FALSE)
      future <- matrix(rep(as.numeric(M), length.out = horizon), A, horizon, byrow = TRUE)
    }
  }
  # Rate of the terminal fitted interval, by age or by length.
  terminal_length <- !legacy && fitted$form == "length"
  terminal <- if (legacy) future[, 1L] else switch(fitted$form, scalar = rep(fitted$M, A),
    age_time = fitted$M[, Y], length = fitted$M)
  form <- if (by_length) "by length, as fitted" else "by age and future period"
  supplied <- if (by_length) fitted$M else future
  if (model == "ACL")
    return(list(terminal = terminal, future = future, supplied = supplied,
                terminal_supplied = terminal, form = form))
  expand <- function(by_age) matrix(by_age, L, A, byrow = TRUE)
  list(terminal = if (terminal_length) matrix(terminal, L, A) else expand(terminal),
       future = if (by_length) array(fitted$M, c(L, A, horizon)) else
         array(vapply(seq_len(horizon), function(t) expand(future[, t]), matrix(0, L, A)), c(L, A, horizon)),
       supplied = supplied, terminal_supplied = terminal, form = form)
}

# Accepted forms of the future natural mortality rate, for the messages of
# project_model(): `A` age classes and `horizon` future time steps.
.acl_projection_M_forms <- function(A, horizon)
  paste0("a single number, one value per future time step (", horizon, "), or a matrix with ", A,
         " rows (one per age class) and ", if (horizon == 1L) "one column" else
           paste0(horizon, " columns (one per future time step) or one column"))

.acl_projection_catch_fraction <- function(F, M) {
  total <- F + M
  fraction <- numeric(length(total))
  positive <- total > 0
  fraction[positive] <- F[positive] / total[positive] * (-expm1(-total[positive]))
  fraction
}
