#' Compute survey-fit and information-criterion diagnostics
#'
#' Returns, as a table, statistics of the fit to the survey index at length
#' (mean squared and absolute errors, MASE, R squared, percentage errors and
#' the others that [diagnose_model()] lists) and the AIC and BIC of a fit.
#' Use them to compare fits to the same survey data.
#'
#' @param data.CatL The survey index table that was fitted, with length
#'   labels followed by time columns.
#' @param model_result A fit from \code{run_acl} or \code{run_alscl}.
#' @return A data frame with Metric and Value, with the rows MSE, MAE, MAD,
#'   MASE, RMSE, Rsquared, MAPE, SMAPE, Explained Variance Score, Max Error,
#'   AIC and BIC ([diagnose_model()] defines each). Undefined metrics are NA.
#' @details The statistics compare the observed survey index with the
#'   fitted index on the original scale, \code{exp(report$Elog_index)},
#'   which is the median of the lognormal observation distribution, not its
#'   mean. The model is fitted on the log scale, so the largest observations
#'   weigh most in these statistics, and they can rank two fits differently
#'   from the likelihood.
#'
#'   AIC is \code{2 * k + 2 * objective} and BIC is
#'   \code{k * log(n) + 2 * objective}, where the objective is the negative
#'   log likelihood of the fit with the random effects integrated out by the
#'   Laplace approximation, k is the number of free scalar parameters
#'   (process standard deviations and correlations included) and n is the
#'   number of positive observations. AIC and BIC cannot compare fits that
#'   differ in the maps of the process deviations, in whether their standard
#'   deviations and correlations are fixed and at what values, or in M or
#'   survey catchability; [compare_models()] gives no preference between
#'   such fits.
#'
#'   Only finite positive observations are included. MASE divides MAE by
#'   the pooled absolute one-step differences within each length-bin time series;
#'   pairs containing missing or zero observations are excluded. MAD is the mean
#'   absolute deviation of observations about their mean.
#'   These are in-sample diagnostics. The time labels, the order of the
#'   length bins, the positive observations and their values must match those
#'   that the fitted result records; for a result without these records the
#'   alignment cannot be fully checked. Nonfinite predictions at observed
#'   cells are rejected,
#'   including overflow when converting log predictions to the response scale.
#' @examples
#' \donttest{
#' fit <- run_acl(YTF_example, silent = TRUE)
#' diagnostic_metrics(YTF_example$data.CatL, fit)
#' }
#' @export
diagnostic_metrics <- function(data.CatL, model_result) {
  values <- .acl_survey_metrics(data.CatL, model_result)
  # Retain the public metric names and ordering; SD_log_resid is an additional
  # internal metric used by compare_models().
  values <- values[names(values) != "SD_log_resid"]
  data.frame(Metric=names(values),Value=unname(values),row.names=NULL)
}

.acl_survey_metrics <- function(data.CatL, model_result) {
  survey <- .acl_survey_data(data.CatL)
  .acl_validate_survey_fit(model_result, survey)
  observed <- survey$observed; idx <- survey$mask
  predicted <- exp(model_result$report$Elog_index)
  obs <- observed[idx]; pred <- predicted[idx]; errors <- obs - pred
  mse <- mean(errors^2); mae <- mean(abs(errors)); sst <- sum((obs-mean(obs))^2)
  scale <- NA_real_
  if (ncol(observed) > 1L) {
    pairs <- idx[, -1L, drop=FALSE] & idx[, -ncol(idx), drop=FALSE]
    differences <- abs(observed[, -1L, drop=FALSE] - observed[, -ncol(observed), drop=FALSE])
    if (any(pairs)) scale <- mean(differences[pairs])
  }
  npar <- .acl_npar(model_result)
  nll <- model_result$opt$objective
  if (!is.numeric(nll) || length(nll) != 1L || !is.finite(nll)) nll <- NA_real_
  values <- c(MSE=mse, MAE=mae, MAD=mean(abs(obs-mean(obs))),
    MASE=if(is.finite(scale) && scale>0) mae/scale else NA_real_, RMSE=sqrt(mse),
    Rsquared=if(sst>0) 1-sum(errors^2)/sst else NA_real_, MAPE=100*mean(abs(errors/obs)),
    SMAPE=100*mean(2*abs(errors)/(abs(obs)+abs(pred))),
    'Explained Variance Score'=if(length(obs)>1L && stats::var(obs)>0) 1-stats::var(errors)/stats::var(obs) else NA_real_,
    'Max Error'=max(abs(errors)), AIC=2*npar+2*nll, BIC=npar*log(length(obs))+2*nll,
    # Use the fitted log prediction directly to avoid taking log(0) after
    # response-scale underflow of a finite log prediction.
    SD_log_resid=stats::sd(log(obs)-model_result$report$Elog_index[idx]))
  values
}
.acl_max_gradient <- function(m) {
  x <- m$gradient
  if (is.null(x)) x <- m$max_abs_gradient
  if (is.null(x)) x <- m$final_outer_mgc
  if (is.null(x) || !length(x) || any(!is.finite(x))) return(NA_real_)
  max(abs(x))
}
