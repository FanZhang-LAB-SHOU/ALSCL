utils::globalVariables(c("Model", "Metric", "lower", "upper"))

#' Compare two fits of the same survey data
#'
#' Compares two fits of the same survey data, for example ACL and ALSCL or
#' two settings of one model, by their convergence diagnostics (gradient,
#' Hessian and covariance matrices, bounds and parameters at their limit),
#' parameter estimates, fit statistics, the correlations of their time series
#' and their AIC. It states which fit AIC prefers when both pass the
#' convergence diagnostics and use comparable process densities, the same
#' natural mortality rate and the same survey catchability, and prints a
#' comparison report.
#'
#' @param model1 A fit from \code{run_acl} or \code{run_alscl}, the
#'   reference model.
#' @param model2 A fit from \code{run_acl} or \code{run_alscl}, the
#'   alternative model.
#' @param data.CatL The survey index table that both models were fitted to,
#'   used for the fit statistics.
#' @param model1_name Character. Label of model1; NULL (default) takes it
#'   from the model type.
#' @param model2_name Character. Label of model2; NULL (default) takes it
#'   from the model type.
#'
#' @return Prints a comparison report and returns, invisibly, a list with:
#' \describe{
#'   \item{summary}{Data frame of text with convergence, objective, AIC, BIC,
#'     number of parameters and the maximum absolute gradient, which is
#'     written as 5.606 x 10^-9 when it is small; fit_diagnostics holds the
#'     gradient as a number.}
#'   \item{growth}{Data frame with one block of rows per model: Model,
#'     Parameter (Linf, k, t0, cv_len, cv_grow for ALSCL, and sigma_index, the
#'     standard deviation of the observation error of the log survey index),
#'     Estimate and Meaning. The growth parameters of ACL and ALSCL are not
#'     placed side by side, because they are different quantities (see
#'     Details). `cmp$growth$ALSCL` and `cmp$growth[["ALSCL"]]` with a model
#'     name are an error; select the rows of one model with
#'     `subset(cmp$growth, Model == "ALSCL")`.}
#'   \item{length_at_age}{Data frame with Age, Basis and one column per model:
#'     mean length at age, averaged over the time steps. This is the
#'     comparison of growth between the two fits. Basis is "survey" (numbers
#'     at length multiplied by survey catchability at length) when the survey
#'     catchability of both fits is available and "population" otherwise.
#'     NULL when neither fit holds the quantities needed (see
#'     [length_at_age()]).}
#'   \item{fit_metrics}{Data frame with seven fit statistics for each model,
#'     at full precision (the printed table is rounded to four significant
#'     digits): MSE, RMSE, MAE, R2 (Rsquared of [diagnostic_metrics()]), MAPE
#'     and SMAPE, computed as in [diagnostic_metrics()], and SD_log_resid, the
#'     sample standard deviation of the log residuals (observed minus fitted
#'     log index) about their mean. SD_log_resid is not the estimated
#'     standard deviation of the observation error (sigma_index).}
#'   \item{correlation}{Data frame with Pearson correlations and Ratio_Mean,
#'     the ratio of means (model2/model1), for common population quantities.
#'     Catch in numbers and catch in weight are compared as catch divided by
#'     its mean (rows "CN (relative)" and "CB (relative)"), with the
#'     correlation only and Ratio_Mean NA (see Details). The correlation is NA
#'     when either series is constant.}
#'   \item{model1_name,model2_name}{Labels used in the comparison.}
#'   \item{fit_diagnostics}{Convergence diagnostics of each fit, including the
#'     raw code, gradient, Hessian and natural-scale boundaries.}
#'   \item{comparison}{Whether the two fits were shown to use the same data
#'     (data_verified), and whether both passed the convergence diagnostics and
#'     use comparable process densities, the same natural mortality rate and
#'     the same survey catchability (eligible); preferred is NULL when no
#'     preference is given. issues lists data that could not be checked, fits
#'     that failed the convergence diagnostics and which of these settings
#'     differ between the fits. delta_aic is the Akaike information criterion
#'     (AIC) of model2 minus that of model1, aic_threshold is the smallest
#'     absolute difference for which a preference is given (2), and reason
#'     states why a preference was withheld (NA when one is given).}
#' }
#' @details Both fits must use the same positive observations, missing-data mask,
#'   length labels and time steps as data.CatL, and a known mismatch is an
#'   error. Results without these records give the statistics but no
#'   preference, as do fits that fail the convergence diagnostics. Passing the
#'   checks does not show that a model is adequate, and AIC measures the
#'   relative support of the two fits, not their biological validity.
#'   When both fits are eligible, preferred names the model with the lower AIC
#'   only if the two AIC values differ by at least 2. With a smaller difference
#'   preferred is NULL, issues is empty and comparison$reason records that the
#'   AIC difference is below 2; such a difference does not establish that the
#'   models are equivalent.
#'
#'   No preference is given either when the two fits differ in assumptions
#'   that the objective cannot compare, which the recipes of the fits record:
#'   the maps of the random effects (dev_log_R, dev_log_F, dev_log_N0),
#'   the natural mortality rate (M), survey catchability at length (survey_q,
#'   or sel_L50 and sel_L95) and survey_q_age. The objective keeps the density
#'   of the complete arrays of random effects whatever the map, and the
#'   survey index does not inform M or survey catchability (see "Natural
#'   mortality and survey catchability" in [run_acl()]). AIC and BIC are still
#'   reported, eligible is FALSE, reason says why no preference is given and
#'   issues names the difference.
#'
#'   If the same map fixes or ties deviations in both fits, the standard
#'   deviation and active correlations of that process must also agree.
#'   Otherwise the density of the full array can change AIC even when the
#'   fitted survey indices are identical. With `F_structure = "year"` the
#'   correlation between groups is inactive and is ignored.
#'
#'   Two fits in which a process standard
#'   deviation or correlation is fixed in one and estimated in the other are
#'   compared by AIC, because the deviations are random effects, integrated
#'   out of the objective by the Laplace approximation, and the fits are
#'   nested models on the same marginal likelihood. A fit without a stored
#'   recipe gives no preference, because these assumptions cannot be read.
#'
#'   A failure record from a batch function, such as an element of
#'   fit_scenarios()$fits that holds an error, is rejected with its fit error.
#'   Growth is compared through mean length at age, not through Linf, k and t0.
#'   In ACL these are the parameters of a von Bertalanffy curve of mean length
#'   at age. In ALSCL, Linf and k set the mean growth increment in one time
#'   step as a function of length, and Linf, k and t0 set the mean length of
#'   recruits; the lengths of older fish follow from the growth increments and
#'   from mortality at length. The parameters are therefore listed in a
#'   separate block for each model, with their meaning, and length_at_age holds
#'   mean length at age of both fits as an unweighted mean over the time steps
#'   of the values that [length_at_age()] returns. A fit to survey data alone
#'   has no information on the absolute level of catch, which depends on the
#'   assumed natural mortality rate and the assumed survey catchability (see
#'   [relative_catch()]). The catch series of the two fits are therefore
#'   compared by their correlation only. ACL does not report catch in weight;
#'   it is calculated from catch in numbers at age and mean weight at age when
#'   the weights used in the fit are available. Goodness-of-fit measures use
#'   the same calculation as \code{diagnostic_metrics()}. Undefined R-squared
#'   for constant observations is NA; nonfinite response-scale predictions at
#'   observed cells are errors. Data frames, tibbles and matrices are converted
#'   as in fitting, so numbers stored as text or factors are read as their
#'   values, not as factor codes.
#'
#' @examples
#' \donttest{
#' # Fit both models to the last ten years of the example data. The shorter
#' # series and one fishing mortality rate (F) shared by all lengths in each
#' # year keep the ALSCL fit short.
#' x <- YTF_example
#' tables <- c("data.CatL", "data.wgt", "data.mat")
#' x[tables] <- lapply(x[tables], function(tab) tab[, c(1, 12:21)])
#' fit_acl <- run_acl(x, silent = TRUE)
#' fit_alscl <- run_alscl(x, F_structure = "year", silent = TRUE)
#' comparison <- compare_models(fit_acl, fit_alscl, x$data.CatL)
#' comparison$comparison$delta_aic
#' comparison$comparison$preferred
#' }
#' @export
compare_models <- function(model1, model2, data.CatL,
                           model1_name = NULL, model2_name = NULL) {

  # Auto-detect names
  detect_type <- function(m, fallback) {
    if (!is.null(m$model_type)) return(m$model_type)
    # Infer from report structure
    if (!is.null(m$report$FL)) return("ALSCL")
    if (!is.null(m$report[["F"]]))  return("ACL")
    return(fallback)
  }
  auto_names <- is.null(model1_name) && is.null(model2_name)
  if (is.null(model1_name)) model1_name <- detect_type(model1, "Model 1")
  if (is.null(model2_name)) model2_name <- detect_type(model2, "Model 2")
  if (identical(model1_name, model2_name)) {
    structures <- c(model1$F_structure, model2$F_structure)
    suffix <- if (auto_names && length(structures) == 2L && !anyDuplicated(structures))
      structures else c("1", "2")
    model1_name <- paste0(model1_name, " (", suffix[1L], ")")
    model2_name <- paste0(model2_name, " (", suffix[2L], ")")
  }
  data_check <- .acl_comparison_data(list(model1, model2), data.CatL)
  fit_diagnostics <- rbind(.acl_fit_status(model1), .acl_fit_status(model2))
  fit_diagnostics <- cbind(Model = c(model1_name, model2_name), fit_diagnostics)
  # Fits that differ in assumptions the objective cannot compare get no
  # preference: the maps of the process deviations, M and survey catchability.
  assumptions <- .acl_compare_assumptions(model1, model2, c(model1_name, model2_name))
  eligible <- data_check$verified && all(fit_diagnostics$numerical_ok) && assumptions$comparable
  reasons <- data_check$issues
  if (any(!fit_diagnostics$numerical_ok))
    reasons <- c(reasons, paste("convergence diagnostics failed:",
      paste(fit_diagnostics$Model[!fit_diagnostics$numerical_ok], collapse = ", ")))
  reasons <- c(reasons, assumptions$issues)
  if (!eligible) warning("Automatic model preference withheld: ",
    paste(reasons, collapse = "; "), ".",
    if (!data_check$verified || !all(fit_diagnostics$numerical_ok))
      " Inspect fit_diagnostics and raw statistics.", call. = FALSE)

  # ===== 1. Convergence & model summary =====
  n_obs <- data_check$n_obs

  obj1 <- as.numeric(model1$opt$objective)[1]
  obj2 <- as.numeric(model2$opt$objective)[1]
  npar1 <- .acl_npar(model1)
  npar2 <- .acl_npar(model2)

  aic1 <- 2 * npar1 + 2 * obj1
  aic2 <- 2 * npar2 + 2 * obj2
  bic1 <- npar1 * log(n_obs) + 2 * obj1
  bic2 <- npar2 * log(n_obs) + 2 * obj2
  valid_elapsed <- function(value) is.numeric(value) && length(value) == 1L &&
    is.finite(value) && value > 0
  # The optimizer code and its message in one cell, such as "code 0,
  # relative convergence"; the number that nlminb appends to its message is
  # left out, because it is not an error code. The message is looked up as
  # in .acl_optimizer_code_text(): `[[` matches names exactly, while `$`
  # would take convergence_code for a fit without converge.
  convergence <- function(status, model) {
    message <- model[["converge"]] %||% model[["opt"]][["message"]]
    message <- if (is.character(message) && length(message) == 1L && !is.na(message))
      trimws(sub("\\s*\\([0-9]+\\)\\s*$", "", message)) else ""
    paste0("code ", format(status$convergence_code), if (nzchar(message)) paste0(", ", message))
  }
  # The gradient as in the sentences of the package (5.606 x 10^-9).
  gradient <- function(model) {
    value <- .acl_max_gradient(model)
    if (length(value) == 1L && is.finite(value)) .acl_sentence_number(value, 4L) else NA_character_
  }
  elapsed_ratio <- if (valid_elapsed(model1$elapsed) && valid_elapsed(model2$elapsed))
    round(model2$elapsed / model1$elapsed, 4) else NA_real_
  # The row "Model Type" holds the model of each fit (ACL or ALSCL), not the
  # labels, which head the columns.
  model_type <- function(m) {
    type <- detect_type(m, NA_character_)
    if (is.character(type) && length(type) == 1L) toupper(type) else NA_character_
  }

  summary_df <- data.frame(
    Metric = c("Model Type", "Convergence", "Boundary Hit",
               "Objective (NLL)", "N Parameters", "N Observations",
               "AIC", "BIC", "Delta AIC", "Delta BIC",
               "Max |Gradient|", "Run Time Ratio"),
    Model1 = as.character(c(
      model_type(model1),
      convergence(fit_diagnostics[1L, ], model1),
      as.character(model1$bound_hit)[1],
      round(obj1[1], 2),
      npar1,
      n_obs,
      round(aic1, 2),
      round(bic1, 2),
      "0 (ref)",
      "0 (ref)",
      gradient(model1),
      if (valid_elapsed(model1$elapsed)) "1.0 (ref)" else NA_character_
    )),
    Model2 = as.character(c(
      model_type(model2),
      convergence(fit_diagnostics[2L, ], model2),
      as.character(model2$bound_hit)[1],
      round(obj2[1], 2),
      npar2,
      n_obs,
      round(aic2, 2),
      round(bic2, 2),
      round(aic2 - aic1, 2),
      round(bic2 - bic1, 2),
      gradient(model2),
      elapsed_ratio
    )),
    stringsAsFactors = FALSE
  )
  colnames(summary_df) <- c("Metric", model1_name, model2_name)

  # ===== 2. Growth parameters, by model, and mean length at age =====
  # Linf, k and t0 are different quantities in ACL and ALSCL, so each model
  # has its own block of rows. Growth is compared through mean length at age.
  growth_df <- .acl_growth_table(rbind(.acl_growth_block(model1, model1_name),
                                       .acl_growth_block(model2, model2_name)))
  length_df <- .acl_compare_length_at_age(model1, model2, model1_name, model2_name)

  # ===== 3. Goodness-of-fit metrics =====
  calc_fit <- function(model, data.CatL) {
    values <- .acl_survey_metrics(data.CatL, model)
    keys <- c("MSE", "RMSE", "MAE", "Rsquared", "MAPE", "SMAPE", "SD_log_resid")
    out <- values[keys]
    names(out)[names(out) == "Rsquared"] <- "R2"
    out
  }

  fit1 <- calc_fit(model1, data.CatL)
  fit2 <- calc_fit(model2, data.CatL)

  # Full precision in the returned table; the printed table is rounded.
  fit_df <- data.frame(
    Metric = names(fit1),
    Model1 = unname(fit1),
    Model2 = unname(fit2),
    stringsAsFactors = FALSE
  )
  colnames(fit_df) <- c("Metric", model1_name, model2_name)

  # ===== 4. Time-series correlations =====
  quantities <- c("SSB", "Rec", "B", "N", "CN", "CB")
  cors <- numeric(length(quantities))
  ratios <- numeric(length(quantities))

  # A fit to survey data alone does not estimate the level of catch, so the
  # catch series are compared as relative catch: correlation only.
  relative <- c("CN", "CB")
  catch <- lapply(list(model1, model2), function(m)
    tryCatch(.acl_catch_series(m), error = function(e) list()))
  series <- function(k, q) switch(q, CN = catch[[k]]$number, CB = catch[[k]]$weight,
                                  list(model1, model2)[[k]]$report[[q]])
  constant <- function(x) length(x) < 2L || isTRUE(all(x == x[1L]))
  for (i in seq_along(quantities)) {
    q <- quantities[i]
    v1 <- series(1L, q)
    v2 <- series(2L, q)
    if (!is.null(v1) && !is.null(v2) && length(v1) == length(v2)) {
      cors[i]   <- if (constant(v1) || constant(v2)) NA_real_ else round(stats::cor(v1, v2), 4)
      ratios[i] <- if (q %in% relative) NA else round(mean(v2) / mean(v1), 4)
    } else {
      cors[i]   <- NA
      ratios[i] <- NA
    }
  }

  corr_df <- data.frame(
    Quantity    = ifelse(quantities %in% relative, paste(quantities, "(relative)"), quantities),
    Correlation = cors,
    Ratio_Mean  = ratios,
    stringsAsFactors = FALSE
  )

  # ===== Print summary =====
  cat("\n", paste(rep("=", 60), collapse = ""), "\n")
  cat("  Model Comparison:", model1_name, "vs", model2_name, "\n")
  cat(paste(rep("=", 60), collapse = ""), "\n\n")

  cat("--- Convergence & Information Criteria ---\n")
  print(summary_df, row.names = FALSE)

  cat("\n--- Growth and observation error parameters, by model ---\n")
  for (name in c(model1_name, model2_name)) {
    cat(name, ":\n", sep = "")
    rows <- growth_df[growth_df$Model == name, c("Parameter", "Estimate", "Meaning")]
    rows$Estimate <- .acl_signif_text(rows$Estimate)
    .acl_cat_table(rows, wrap = 3L, right = 2L)
  }
  cat(.acl_growth_note(model1, model2), "\n", sep = "")

  cat("\n--- Mean length at age ---\n")
  if (is.null(length_df)) {
    cat("Not available: the fits do not hold numbers at length and age or an",
        "age-length transition matrix.\n")
  } else {
    print(data.frame(Age = length_df$Age, round(length_df[c(model1_name, model2_name)], 2),
                     check.names = FALSE), row.names = FALSE)
    .acl_cat_wrapped(paste0(if (identical(length_df$Basis[1L], "survey"))
      "As the survey sees it (numbers at length multiplied by survey catchability at length)" else
      "In the population (survey catchability is unavailable for at least one fit)",
      "; mean over the time steps. See ?length_at_age."), exdent = 0L)
  }

  cat("\n--- Goodness-of-Fit ---\n")
  shown <- fit_df
  shown[-1L] <- lapply(fit_df[-1L], .acl_signif_text, digits = 4L)
  print(shown, row.names = FALSE, right = TRUE)
  .acl_cat_wrapped(paste("SD_log_resid: sample standard deviation of the log residuals (observed minus",
                         "fitted log index) about their mean."), exdent = 0L)

  cat("\n--- Time-Series Agreement ---\n")
  print(corr_df, row.names = FALSE)
  .acl_cat_wrapped(paste("CN and CB (catch in numbers and in weight) are compared as catch divided by its mean:",
                         "a fit to survey data alone has no information on the absolute level of catch, so only",
                         "the correlation is given. See ?relative_catch."), exdent = 0L)

  cat("\n--- Convergence diagnostics ---\n")
  for (i in seq_len(nrow(fit_diagnostics))) {
    status <- fit_diagnostics[i, ]
    .acl_cat_wrapped(paste0(status$Model, ": ", .acl_checks_text(status), "; optimizer code ",
      format(status$convergence_code), ", maximum absolute gradient ",
      .acl_sentence_number(status$max_abs_gradient, 4L), ", positive-definite Hessian ", format(status$pdHess),
      ", parameter at an optimizer bound ", format(status$bound_hit), "."))
  }
  # Report raw information criteria even when a fit is unsuitable for inference,
  # but never present an automatic winner for unverified or failed fits.
  delta_aic <- aic2 - aic1
  aic_threshold <- 2
  preferred <- NULL
  reason <- NA_character_
  checks_failed <- !data_check$verified || !all(fit_diagnostics$numerical_ok)
  if (!eligible || !is.finite(delta_aic)) {
    reason <- if (!eligible) paste0(paste(c(
      if (checks_failed) "data not verified or a fit failed the convergence diagnostics",
      if (!assumptions$comparable) assumptions$reason), collapse = ", and "), "; see issues") else
      "AIC difference unavailable"
    verdict <- if (checks_failed || assumptions$comparable) "automatic preference withheld; inspect diagnostics" else
      paste0("no preference: ", assumptions$verdict, "; see comparison$issues")
  } else if (abs(delta_aic) < aic_threshold) {
    reason <- sprintf("absolute AIC difference below %g", aic_threshold)
    verdict <- "little separation in AIC; this does not establish model equivalence"
  } else if (delta_aic < 0) {
    preferred <- model2_name
    verdict <- sprintf("%s has lower AIC among these candidates", model2_name)
  } else {
    preferred <- model1_name
    verdict <- sprintf("%s has lower AIC among these candidates", model1_name)
  }
  .acl_cat_wrapped(sprintf("Delta AIC = %.2f (%s)", delta_aic, verdict), before = "\n", exdent = 0L)

  invisible(list(
    summary     = summary_df,
    growth      = growth_df,
    length_at_age = length_df,
    fit_metrics = fit_df,
    correlation = corr_df,
    fit_diagnostics = fit_diagnostics,
    comparison = list(data_verified = data_check$verified, eligible = eligible,
                      preferred = preferred, issues = reasons,
                      delta_aic = delta_aic, aic_threshold = aic_threshold,
                      reason = reason),
    model1_name = model1_name,
    model2_name = model2_name
  ))
}

# Assumptions in which two fits must agree for their objectives (and AIC) to
# be compared:
#  - the maps of the process deviations (dev_log_R, dev_log_F, dev_log_N0).
#    The objective keeps the density of the complete array of deviations
#    whatever the map, so with a map it is not the likelihood of a model with
#    fewer deviations (run_acl() warns about such maps);
#  - the natural mortality rate M, survey catchability at length (survey_q,
#    or the logistic curve of sel_L50 and sel_L95) and survey_q_age, which
#    the survey index cannot check (see run_acl(), "Natural mortality and
#    survey catchability"), so the objective is not a basis for choosing them.
# For a process whose deviations are all free, the Laplace approximation
# integrates them out. Only a restricted process retains factors in the
# objective that require its fixed SD and correlations to match as well.
# Returns `comparable`, `issues` (sentences
# for comparison$issues), and `reason` and `verdict` (phrases for
# comparison$reason and the printed verdict).
.acl_compare_assumptions <- function(model1, model2, names) {
  found <- lapply(list(model1, model2), function(fit)
    tryCatch(.acl_fit_assumptions(fit), error = function(e) NULL))
  unknown <- vapply(found, is.null, logical(1))
  if (any(unknown)) {
    issues <- paste0("the settings of ", .acl_word_list(names[unknown]),
      " could not be read from a stored recipe, so whether both fits make the same assumptions ",
      "(the maps of the random effects, M and survey catchability) is unknown")
    return(list(comparable = FALSE, issues = issues,
                reason = "the assumptions of the fits could not be checked",
                verdict = paste("the assumptions of", .acl_word_list(names[unknown]),
                                "could not be read from a stored recipe")))
  }
  a <- found[[1L]]; b <- found[[2L]]
  issues <- character(); differ <- character()
  same_values <- function(x, y) is.numeric(x) && is.numeric(y) && length(x) == length(y) &&
    identical(dim(x), dim(y)) && isTRUE(all.equal(as.numeric(x), as.numeric(y), tolerance = 1e-10))
  maps <- scales <- character()
  for (name in names(.acl_process_keys)) {
    if (!identical(a$maps[[name]], b$maps[[name]])) {
      maps <- c(maps, .acl_process_label(name, a$maps[[name]], b$maps[[name]]))
    } else if (!is.null(a$maps[[name]]) && !same_values(a$scales[[name]], b$scales[[name]])) {
      scales <- c(scales, paste0(.acl_process_keys[[name]], " (", name, ")"))
    }
  }
  if (length(maps)) {
    issues <- c(issues, paste0("the fits differ in ", .acl_word_list(maps),
      ". The objective keeps the density of the complete arrays of random effects whatever the map, ",
      "so the objectives (and AIC) are not comparable"))
    differ <- c(differ, "the maps of the random effects")
  }
  if (length(scales)) {
    issues <- c(issues, paste0("the fits use different fixed standard deviations or correlations for the ",
      .acl_word_list(scales), ". The map fixes or ties these deviations, so their full density can change ",
      "AIC even when the fitted survey indices are identical. Use the same settings for this comparison"))
    differ <- c(differ, "the fixed standard deviations or correlations of restricted processes")
  }
  constant <- function(x) x$form == "constant"
  M_same <- if (constant(a$M) || constant(b$M)) constant(a$M) && constant(b$M) &&
    isTRUE(all.equal(a$M$value, b$M$value, tolerance = 1e-10)) else
    identical(a$M$form, b$M$form) && same_values(a$M$value, b$M$value)
  if (!M_same) {
    issues <- c(issues, paste("the fits use different natural mortality rates (M), and the survey index does",
      "not inform the split of total mortality into fishing and natural mortality, so the objective is not a",
      "basis for choosing M"))
    differ <- c(differ, "M")
  }
  if (!same_values(a$survey_q, b$survey_q)) {
    issues <- c(issues, paste("the fits use different survey catchability at length (survey_q, or sel_L50",
      "and sel_L95), which the objective is not a basis for choosing"))
    differ <- c(differ, "survey catchability at length")
  }
  ones <- function(q) all(abs(q - 1) <= 1e-12)
  if (!(ones(a$survey_q_age) && ones(b$survey_q_age)) && !same_values(a$survey_q_age, b$survey_q_age)) {
    issues <- c(issues, paste("the fits use different survey selectivity at age",
      "(survey_q_age), which the objective is not a basis for choosing"))
    differ <- c(differ, "survey_q_age")
  }
  list(comparable = !length(issues), issues = issues,
       reason = "the fits differ in assumptions that the objective cannot compare",
       verdict = paste0("the fits differ in ", .acl_word_list(differ), ", which AIC cannot compare"))
}

# The arrays of process deviations, the same in both models, and what they are.
.acl_process_keys <- c(dev_log_R = "recruitment deviations", dev_log_F = "F deviations",
                       dev_log_N0 = "initial deviations")

# One difference in words, for example "the map of the recruitment
# deviations (dev_log_R: free and restricted by the map)". x and y are the
# map patterns of the two fits (NULL for free deviations).
.acl_process_label <- function(name, x, y) {
  setting <- function(pattern) if (is.null(pattern)) "free" else "restricted by the map"
  detail <- if (!is.null(x) && !is.null(y)) "different maps" else paste(setting(x), "and", setting(y))
  paste0("the map of the ", .acl_process_keys[[name]], " (", name, ": ", detail, ")")
}

# The assumptions of one fit that compare_models() checks, read from its
# recipe. NULL without a recipe. `maps` holds for each array of
# .acl_process_keys NULL when the map leaves its deviations free, and
# otherwise the pattern of the map: for each deviation the number of its
# free value in order of first appearance, NA when it is fixed. M, survey_q
# (length bins by time steps) and survey_q_age (one value per age class) are
# the values the fit used.
.acl_fit_assumptions <- function(fit) {
  recipe <- fit$recipe
  if (!is.list(recipe) || !is.list(recipe$args) || !length(fit$year) || !length(fit$age)) return(NULL)
  args <- recipe$args
  map <- if (is.list(args[["map"]])) args[["map"]] else list()
  maps <- lapply(names(.acl_process_keys), function(name) {
    codes <- if (is.null(map[[name]])) integer() else as.integer(map[[name]])
    if (!anyNA(codes) && !anyDuplicated(codes)) return(NULL)
    match(codes, unique(codes[!is.na(codes)]))
  })
  names(maps) <- names(.acl_process_keys)
  # Compare the log SD and the natural correlations, in model-independent
  # order. The fitting setup preserves the natural default correlations
  # under either range, but transforms explicit logits using the chosen range.
  restricted <- names(maps)[!vapply(maps, is.null, logical(1))]
  scales <- list()
  if (length(restricted)) {
    model <- toupper(recipe$model)
    F_structure <- fit$F_structure %||% args[["F_structure"]] %||% "group_year"
    keys <- .acl_process_scales(model, F_structure)
    defaults <- create_parameters(model_type = recipe$model)$parameters
    settings <- .acl_scale_settings(fit)
    for (name in restricted) {
      if (any(keys[[name]] %in% names(fit$opt$par))) return(NULL)
      scales[[name]] <- vapply(keys[[name]], function(key) {
        value <- args[["parameters"]][[key]]
        if (!startsWith(key, "logit_")) return(value %||% defaults[[key]])
        if (is.null(value)) return(.acl_parameter_transform(key, defaults[[key]]))
        .acl_parameter_transform(key, value, settings = settings)
      }, numeric(1))
      if (any(!is.finite(scales[[name]]))) return(NULL)
    }
  }
  info <- list(ages = fit$age, years = fit$year)
  M <- .acl_fit_natural_mortality(fit, info)
  value <- as.numeric(M$M)
  M <- if (length(value) && all(is.finite(value)) && diff(range(value)) <= 1e-12 * max(1, abs(value)))
    list(form = "constant", value = value[1L]) else list(form = M$form, value = M$M)
  q <- .acl_plot_catchability(fit)
  curve <- attr(q, "curve")
  q <- if (is.null(curve)) matrix(as.numeric(q), length(q), length(fit$year)) else unname(q[, curve, drop = FALSE])
  q_age <- args[["survey_q_age"]]
  q_age <- if (is.null(q_age)) rep(1, length(fit$age)) else as.numeric(q_age)
  list(maps = maps, scales = scales, M = M, survey_q = q, survey_q_age = q_age)
}

# The growth table of compare_models() has had one block of rows per model
# since version 2.4.4; until 2.4.3 it had one column per model. Code written
# for the old table, cmp$growth$ALSCL, would silently get NULL from a data
# frame, so the table has a class whose `$` and `[[` give an error for a model
# name that is not a column. Everything else is that of a data frame.
.acl_growth_table <- function(x) {
  rownames(x) <- NULL
  class(x) <- c("alscl_growth_table", "data.frame")
  x
}

.acl_growth_column_check <- function(x, name) {
  if (is.character(name) && length(name) == 1L && !is.na(name) && !name %in% names(x)) {
    models <- unique(as.character(.subset2(x, "Model")))
    if (name %in% models)
      stop("compare_models()$growth has columns ", .acl_word_list(names(x)),
           " since version 2.4.4, with one block of rows per model, and no column ", name,
           ". Use subset(cmp$growth, Model == \"", name, "\").", call. = FALSE)
  }
  invisible(TRUE)
}

#' @export
`$.alscl_growth_table` <- function(x, name) {
  .acl_growth_column_check(x, name)
  NextMethod()
}

#' @export
`[[.alscl_growth_table` <- function(x, i, j, ...) {
  if (!missing(i) && missing(j)) .acl_growth_column_check(x, i)
  NextMethod()
}

# Growth and observation error parameters of one fit, with the meaning that
# each parameter has in that model. In ACL, Linf, k and t0 are the parameters
# of the von Bertalanffy curve of mean length at age. In ALSCL, Linf and k
# set the growth increment at length, and with t0 the length of recruits.
.acl_growth_block <- function(model, name) {
  type <- .detect_model_name(model, NA_character_)
  r <- model$report
  value <- function(x, digits = 4) {
    if (is.null(x) || length(x) == 0) return(NA_real_)
    round(as.numeric(x)[1], digits)
  }
  sigma <- if (is.null(r$sigma_index)) r$std_index else r$sigma_index
  observation <- "standard deviation of the observation error of the log survey index"
  if (identical(type, "ALSCL")) {
    parameter <- c("Linf", "k (vbk)", "t0", "cv_len", "cv_grow", "sigma_index")
    estimate <- c(value(r$Linf, 3), value(r$vbk), value(r$t0), value(r$cv_len), value(r$cv_grow), value(sigma))
    meaning <- c("sets the growth increment at length and the mean length of recruits (length unit)",
                 "sets the growth increment at length and the mean length of recruits (per year)",
                 "sets the mean length of recruits (years)",
                 "coefficient of variation of the length of recruits",
                 "coefficient of variation of the growth increment", observation)
  } else {
    parameter <- c("Linf", "k (vbk)", "t0", "cv_len", "sigma_index")
    estimate <- c(value(r$Linf, 3), value(r$vbk), value(r$t0), value(r$cv_len), value(sigma))
    meaning <- if (identical(type, "ACL"))
      c("asymptote of the von Bertalanffy curve of mean length at age (length unit)",
        "growth rate parameter of that curve (per year)",
        "age at which mean length on that curve is zero (years)",
        "coefficient of variation of length at age", observation) else
      c(rep("model type unknown", 4L), observation)
  }
  data.frame(Model = name, Parameter = parameter, Estimate = estimate, Meaning = meaning,
             stringsAsFactors = FALSE)
}

# One sentence on whether the growth parameters of the two fits can be compared.
.acl_growth_note <- function(model1, model2) {
  types <- c(.detect_model_name(model1, NA_character_), .detect_model_name(model2, NA_character_))
  if (!anyNA(types) && types[1L] == types[2L])
    return(paste0("Both fits are ", types[1L], ", so each parameter has the same meaning in both."))
  paste0("Linf, k and t0 are different quantities in ACL and ALSCL and are not compared.\n",
         "Compare growth through mean length at age.")
}

# Mean length at age of two fits, averaged over the time steps. The survey
# basis is used when the survey catchability of both fits is available, the
# population basis otherwise. A fit without the quantities needed has NA;
# NULL when neither fit has them.
.acl_compare_length_at_age <- function(model1, model2, name1, name2) {
  models <- list(model1, model2)
  tables <- function(basis) lapply(models, function(m)
    tryCatch(.acl_mean_length_at_age(m, basis), error = function(e) NULL))
  basis <- "survey"; found <- tables(basis)
  if (any(vapply(found, is.null, logical(1)))) {
    population <- tables("population")
    if (sum(!vapply(population, is.null, logical(1))) > sum(!vapply(found, is.null, logical(1)))) {
      basis <- "population"; found <- population
    }
  }
  if (all(vapply(found, is.null, logical(1)))) return(NULL)
  ages <- sort(unique(round(unlist(lapply(found, `[[`, "age")), 8)))
  column <- function(x) if (is.null(x)) rep(NA_real_, length(ages)) else
    x$mean_length[match(ages, round(x$age, 8))]
  out <- data.frame(Age = ages, Basis = basis, column(found[[1L]]), column(found[[2L]]),
                    stringsAsFactors = FALSE)
  names(out)[3:4] <- c(name1, name2)
  out
}
