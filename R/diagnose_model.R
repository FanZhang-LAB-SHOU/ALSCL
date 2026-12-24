#' Diagnose a fitted assessment model
#'
#' Prints the convergence diagnostics of a fit (the maximum absolute gradient,
#' the Hessian and covariance matrices, the bounds and the parameters at their
#' limit) and returns a table of statistics of the fit to the survey index
#' together with these diagnostics. Use it as the first look at a new fit,
#' before the estimates.
#'
#' @param data.CatL The survey index table that was fitted, with length
#'   labels followed by time columns.
#' @param model_result A fit from \code{run_acl} or \code{run_alscl}.
#' @param x A table returned by \code{diagnose_model()}.
#' @param digits Number of significant digits of the printed values.
#' @param ... Not used.
#' @return A data frame with the columns Metric and Value, holding the fit
#'   statistics of [diagnostic_metrics()] followed by the convergence
#'   diagnostics: Parameter boundary hit, Optimizer converged (TRUE when the
#'   code of \code{nlminb()} is 0), Maximum absolute gradient and
#'   Positive-definite Hessian, and, for fits that store diagnostics,
#'   Convergence diagnostics passed, Natural-scale boundary, Covariance
#'   condition number (the largest over the smallest eigenvalue of the
#'   covariance matrix of the estimated fixed-effect parameters, on the working
#'   scale, log or logit), Highly correlated parameter pairs (the number of
#'   pairs of estimated parameters with an absolute correlation of 0.95 or
#'   more), Parameters at their limit in practice and Plausibility notes. Value
#'   is numeric; a check that is TRUE or FALSE has the value 1 or 0 and is
#'   printed as TRUE or FALSE. The table prints with values to 4 significant
#'   digits, a small maximum absolute gradient written as 5.606 x 10^-9, and a
#'   legend of the fit statistics. Before it returns, diagnose_model() prints
#'   the optimizer convergence code, the maximum absolute gradient in the same
#'   form, the Hessian check and the bound check, and for fits that store
#'   diagnostics the verdict of the convergence diagnostics, the natural-scale
#'   boundary check, the status of the additional Newton steps and the numbers
#'   of parameters at their limit in practice and of plausibility notes. For a
#'   fit that passes the convergence diagnostics with a nonzero optimizer code,
#'   it then prints the note of \code{model_result$diagnostics$notes}, which
#'   gives the code and the message of \code{nlminb()} and says why the fit
#'   passes.
#' @details The fit statistics compare the observed and the fitted survey
#'   index at length over the positive observations: MSE and RMSE, the mean
#'   squared error and its square root; MAE, the mean absolute error; MAD, the
#'   mean absolute deviation of the observations from their mean; MASE, the
#'   MAE divided by the mean absolute change of the observations between
#'   adjacent time steps; Rsquared, the coefficient of determination; MAPE and
#'   SMAPE, the mean absolute percentage error and its symmetric form;
#'   Explained Variance Score, one minus the variance of the errors divided by
#'   the variance of the observations; Max Error, the largest absolute error;
#'   AIC and BIC, the Akaike and Bayesian information criteria. The errors
#'   are on the original scale, with the fitted index
#'   \code{exp(report$Elog_index)}, the median of the lognormal observation
#'   distribution; the model is fitted on the log scale, so these statistics
#'   weigh the largest observations most. [diagnostic_metrics()] gives the
#'   formulas of AIC and BIC and the fits that they cannot compare.
#'
#'   The table also reports whether the optimizer code is 0 ("Optimizer
#'   converged"; the code itself is printed, not stored in the table), the
#'   maximum absolute gradient, whether a parameter is at a bound of the
#'   optimizer and whether the Hessian is positive definite. The verdict
#'   "Convergence diagnostics passed"
#'   (\code{model_result$diagnostics$numerical_ok}) does not use the optimizer
#'   code. It requires a maximum absolute gradient below 0.001,
#'   positive-definite Hessian and covariance matrices, no parameter at an
#'   optimizer bound or at a natural-scale boundary and no parameter at its
#'   limit in practice, so a fit whose additional Newton steps
#'   (\code{polish = TRUE}) reach a small gradient passes with a nonzero code.
#'   An optimizer code of 0 alone does not show that the estimates and their
#'   standard errors can be used. For fits that store them, the numbers of
#'   parameters at their limit in practice and of plausibility notes are added;
#'   the Details of [run_acl()] and \code{model_result$diagnostics} describe
#'   each check. A fit also fails if a correlation's 95 percent Wald interval
#'   spans both practical limits on the logit scale, even for an interior
#'   estimate. Input observations are checked against available fitted time,
#'   length and observation metadata by \code{diagnostic_metrics()}; known
#'   mismatches are errors.
#' @examples
#' \donttest{
#' fit <- run_acl(YTF_example, silent = TRUE)
#' diagnose_model(YTF_example$data.CatL, fit)
#' }
#' @export
diagnose_model <- function(data.CatL, model_result) {
  .acl_check_survey_first(data.CatL, "diagnose_model")
  if (!is.list(model_result)) stop("model_result must be a fitted ACL or ALSCL result.", call. = FALSE)
  metrics <- diagnostic_metrics(data.CatL, model_result)
  code <- model_result$convergence_code
  if (is.null(code)) code <- model_result$opt$convergence
  if (is.null(code)) code <- NA_integer_
  hessian <- model_result$pdHess
  if (is.null(hessian)) hessian <- NA
  bound <- model_result$bound_hit
  if (is.null(bound)) bound <- NA
  gradient <- .acl_max_gradient(model_result)
  # The gradient has the form of the notes of the fit, with four significant
  # digits where the notes give three (5.606 x 10^-9 against 5.61 x 10^-9);
  # the table keeps the number.
  cat("Optimizer convergence code:",code,"\nMaximum absolute gradient:",.acl_sentence_number(gradient, 4L),
      "\nPositive-definite Hessian:",hessian,"\nParameter boundary hit:",bound,"\n")
  result <- rbind(metrics, data.frame(Metric = c("Parameter boundary hit", "Optimizer converged",
                                                  "Maximum absolute gradient", "Positive-definite Hessian"),
                            Value = c(bound, if (is.na(code)) NA else code == 0L, gradient, hessian)))
  if (!is.null(model_result$diagnostics)) {
    d <- .acl_stored_diagnostics(model_result)
    cat("Convergence diagnostics:", d$numerical_ok, "\nNatural-scale boundary:",
        d$natural_boundary, "\nAdditional Newton steps:", model_result$refinement$status, "\n")
    result <- rbind(result, data.frame(Metric = c("Convergence diagnostics passed",
      "Natural-scale boundary", "Covariance condition number", "Highly correlated parameter pairs"),
      Value = c(d$numerical_ok, d$natural_boundary, d$covariance_condition, nrow(d$high_correlations))))
    # Fits of earlier versions do not store these two elements.
    if (is.data.frame(d$limit_parameters) && is.data.frame(d$plausibility)) {
      cat("Parameters at their limit in practice:", nrow(d$limit_parameters),
          "\nPlausibility notes:", nrow(d$plausibility), "\n")
      result <- rbind(result, data.frame(Metric = c("Parameters at their limit in practice", "Plausibility notes"),
        Value = c(nrow(d$limit_parameters), nrow(d$plausibility))))
    }
    # A fit that passes the checks with a nonzero optimizer code: the note
    # says why the code printed above does not change the verdict.
    notes <- d$notes
    if (is.character(notes) && length(notes) && !anyNA(notes))
      .acl_cat_wrapped(paste0("Note: ", paste(notes, collapse = " ")))
  }
  structure(result, class = c("alscl_diagnosis", "data.frame"))
}

# Rows of the table of diagnose_model() whose value is TRUE or FALSE. A table
# stored by ALSCL 2.5.8 or earlier has the former name "Numerical checks passed".
.acl_diagnosis_flags <- c("Parameter boundary hit", "Optimizer converged", "Positive-definite Hessian",
                          "Convergence diagnostics passed", "Numerical checks passed", "Natural-scale boundary")

#' @rdname diagnose_model
#' @export
print.alscl_diagnosis <- function(x, digits = 4L, ...) {
  values <- as.numeric(x$Value)
  shown <- .acl_signif_text(values, digits)
  # The gradient in the form of the lines printed by diagnose_model().
  gradient <- x$Metric == "Maximum absolute gradient" & is.finite(values)
  shown[gradient] <- .acl_sentence_number(values[gradient], digits)
  flags <- x$Metric %in% .acl_diagnosis_flags
  shown[flags] <- ifelse(is.na(values[flags]), "NA", ifelse(values[flags] != 0, "TRUE", "FALSE"))
  shown[!flags & is.na(values)] <- "NA"
  table <- data.frame(Metric = x$Metric, Value = formatC(shown, width = max(nchar(c(shown, "Value")))))
  print(table, row.names = FALSE, right = FALSE)
  .acl_cat_wrapped(paste(
    "MSE, RMSE: mean squared error and its square root; MAE: mean absolute error; MAD: mean absolute",
    "deviation of the observations from their mean; MASE: MAE divided by the mean absolute change",
    "between adjacent time steps; Rsquared: coefficient of determination; MAPE, SMAPE: mean absolute",
    "percentage error and its symmetric form; Explained Variance Score: one minus the variance of the",
    "errors divided by the variance of the observations; Max Error: largest absolute error; AIC, BIC:",
    "Akaike and Bayesian information criteria.",
    "The errors compare observed and fitted survey indices; see ?diagnose_model."), before = "")
  invisible(x)
}
