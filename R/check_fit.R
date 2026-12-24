#' Extract observation residuals from an assessment fit
#'
#' Returns the residuals of the survey index of a fit (observed minus fitted
#' log index, raw or divided by the fitted observation standard deviation)
#' with the time step and length bin of every observation, as residuals()
#' does for other model fits in R. [check_fit()] and [plot_residuals()] look
#' for patterns in them.
#'
#' @param object A fitted ACL or ALSCL result, including a fit saved with
#'   [save_assessment()] and read with [read_assessment()].
#' @param type `"log"` returns observed minus fitted log index; `"standardized"`
#'   divides this difference by the fitted observation standard deviation.
#'   Letter case does not matter.
#' @param ... Reserved for future extensions; unused arguments are rejected.
#' @return A data frame with year, length, length_label, observed, fitted_log,
#'   sd_log, included and residual. Zero and missing observations are excluded
#'   from the likelihood and have NA residuals. Rows are ordered by time, then
#'   length. The original observations are retained, including zeros.
#' @details These are conditional residuals, evaluated at the fitted random
#'   effects. Standardized residuals are not independent and are not a
#'   calibrated test of the model. The observation standard deviation is on
#'   the log scale. A saved fit that keeps its observations and report needs
#'   no TMB object.
#'
#'   Standardized conditional residuals do not have unit standard deviation
#'   when the model is correct. The fitted random effects absorb part of the
#'   observation error, so the residuals are smaller than the observation
#'   errors. In 48 refits to data simulated from fits of ACL and ALSCL to
#'   `YTF_example`, 47 passed the convergence diagnostics, and in each of these
#'   47 the standard deviation of the standardized conditional residuals was
#'   below one (0.94 to 0.98). A standard deviation close to one is therefore
#'   not evidence of a good fit, and a value below one is not evidence of
#'   overestimated observation error. [self_test()] simulated six data sets
#'   with each of the two simulation processes of [simulate_fit()] from each of
#'   four fits to the yellowtail flounder example ([YTF_example]), with the
#'   settings of the examples of the package, and refitted the model to each
#'   data set, starting at the estimates of the original fit. The four original
#'   fits were ACL and ALSCL fitted to all 20 time steps, ACL fitted to the
#'   last 10 time steps, and ALSCL with one fishing mortality rate per time
#'   step, shared by all length bins (`F_structure = "year"`), fitted to the
#'   same 10 time steps. The script
#'   \url{https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/scripts/residual_sd_refits.R}
#'   runs these refits, and
#'   \url{https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/results/residual-sd-refits.csv}
#'   records, for each refit, whether it passed the convergence diagnostics and
#'   the standard deviation of its standardized residuals.
#' @examples
#' \donttest{
#' fit <- run_acl(YTF_example, silent = TRUE)
#' head(residuals(fit, type = "standardized"))
#' }
#' @export
residuals.alscl_fit <- function(object, type = c("log", "standardized"), ...) {
  if (length(list(...))) stop("Unused residual arguments.", call. = FALSE)
  type <- .acl_match_choice(type, partial = TRUE)
  if (!is.list(object)) stop("object must be an assessment fit.", call. = FALSE)
  obs_log <- .acl_observed_log(object, "object")
  expected <- object$report$Elog_index
  if (!is.numeric(expected) || !is.matrix(expected) ||
      !identical(dim(expected), dim(obs_log)))
    stop("Fitted and observation matrix dimensions differ.", call. = FALSE)
  included <- is.finite(obs_log)
  if (any(!is.finite(expected[included])))
    stop("Fitted log index must be finite at observed cells.", call. = FALSE)
  coordinates <- .acl_check_coordinates(object, nrow(obs_log), ncol(obs_log))
  sigma <- object$report$std_index
  if (is.null(sigma)) sigma <- object$report$sigma_index
  valid_sigma <- is.numeric(sigma) && length(sigma) == 1L &&
    is.finite(sigma) && sigma > 0
  if (type == "standardized" && !valid_sigma)
    stop("A finite positive fitted observation SD is required for standardized residuals.", call. = FALSE)
  if (!valid_sigma) sigma <- NA_real_
  values <- obs_log - expected
  values[!included] <- NA_real_
  if (type == "standardized") values <- values / sigma
  observed <- object$observations
  if (is.null(observed)) observed <- exp(obs_log)
  data.frame(year = rep(coordinates$year, each = nrow(obs_log)),
    length = rep(coordinates$length, times = ncol(obs_log)),
    length_label = rep(coordinates$labels, times = ncol(obs_log)),
    observed = as.vector(observed), fitted_log = as.vector(expected),
    sd_log = sigma, included = as.vector(included), residual = as.vector(values),
    stringsAsFactors = FALSE)
}

.acl_check_coordinates <- function(fit, nlength, ntime) {
  years <- fit$year
  lens <- fit$len_mid
  valid <- function(x, n) is.numeric(x) && length(x) == n &&
    all(is.finite(x)) && !anyDuplicated(x) && all(diff(x) > 0)
  if (!valid(years, ntime)) stop("Fit years must be finite, increasing and match its matrices.", call. = FALSE)
  if (!valid(lens, nlength)) stop("Fit length coordinates must be finite, increasing and match its matrices.", call. = FALSE)
  labels <- fit$len_label
  if (is.null(labels)) labels <- as.character(lens)
  if (length(labels) != nlength || anyNA(labels) || anyDuplicated(labels))
    stop("Fit length labels must be unique and match its matrices.", call. = FALSE)
  list(year = years, length = lens, labels = as.character(labels))
}

.acl_check_time_step <- function(fit) {
  step <- fit$growth_step
  if (is.null(step)) step <- fit$recipe$args$growth_step
  if (is.null(step) && length(fit$year) > 1L) step <- min(diff(fit$year))
  .acl_scalar(step, "fit growth_step", 0, TRUE)
  positions <- (fit$year - fit$year[1L]) / step
  if (any(abs(positions - round(positions)) > 1e-7))
    stop("Fit years must fall on its model time-step grid.", call. = FALSE)
  step
}

#' Check patterns in the conditional residuals of the survey index
#'
#' Computes the correlations between the standardized residuals of each
#' length bin at lags of one to `max_lag` time steps, and draws a heat map of
#' the residuals, the lag correlations and a normal quantile-quantile plot.
#' Use it to look for patterns over time and length that the model does not
#' reproduce.
#'
#' @param fit A fitted ACL or ALSCL result.
#' @param max_lag Positive integer. Maximum lag in model time steps.
#' @return A list containing standardized `residuals`, `lag_correlations`,
#'   pooled `qq_data`, `plots` (heatmap, lag, qq), `time_step` and interpretation
#'   notes. Each pair of length bin and lag reports the number of observed pairs,
#'   correlation and status. Fewer than three pairs or constant paired values
#'   yield NA, not an artificial zero correlation.
#' @details Time steps without observations are kept, so lag one is always
#'   one time step, also for quarterly data, and correlations use
#'   observations separated by the requested time lag. The checks are
#'   descriptive. They use the fitted random effects, so they are not
#'   independent residual tests, and they do not show that the model is
#'   adequate. The plots follow the settings of
#'   [acl_theme_set()]; the heat map never shows grid lines. Their titles are
#'   the title keys check_residuals, check_lag and check_qq, which
#'   `acl_theme_set(titles = )` changes or removes;
#'   `acl_theme_set(show_title = FALSE)` removes all three.
#'
#'   The quantile-quantile (QQ) plot shows the pooled conditional log
#'   residuals divided by the fitted observation standard deviation (SD)
#'   against standard normal quantiles, with the line of equality as the
#'   reference. This reference is not the distribution of the residuals under
#'   a correct model, because the fitted random effects absorb part of the
#'   observation error, so the points of a correctly specified model have a
#'   slope a little below one, close to the standard deviation of the
#'   residuals (0.94 to 0.98 in the 47 refits described in
#'   [residuals.alscl_fit()] that passed the convergence diagnostics), and lie
#'   inside the line at both tails. Read curvature and asymmetry of the
#'   points, not their distance from the line, as signs of skewness or heavy
#'   tails. No simulation envelope is drawn.
#' @examples
#' \donttest{
#' fit <- run_acl(YTF_example, silent = TRUE)
#' checks <- check_fit(fit, max_lag = 4)
#' head(checks$lag_correlations)
#' checks$plots$heatmap
#' }
#' @export
check_fit <- function(fit, max_lag = 5) {
  max_lag <- .acl_positive_integer(max_lag, "max_lag")
  # The helpers that residuals.alscl_fit() calls name their argument
  # model_result, so `fit` is checked here first: a failed fit, the result of
  # a workflow function and a fit without its observations.
  if (!is.list(fit)) stop("fit must be an assessment fit.", call. = FALSE)
  .acl_stop_if_failed(fit, "fit")
  if (is.null(fit$observations) && is.null(fit$obj$env$.data$logN_at_len))
    stop("Observed data are unavailable; retain fit$observations when saving a fit.", call. = FALSE)
  residual <- residuals.alscl_fit(fit, type = "standardized")
  step <- .acl_check_time_step(fit)
  coordinates <- .acl_check_coordinates(fit, length(fit$len_mid), length(fit$year))
  positions <- round((fit$year - fit$year[1L]) / step)
  lags <- lapply(seq_along(coordinates$length), function(i) {
    values <- residual$residual[residual$length == coordinates$length[i]]
    do.call(rbind, lapply(seq_len(max_lag), function(lag) {
      target <- match(positions + lag, positions)
      usable <- !is.na(target) & is.finite(values) & is.finite(values[target])
      x <- values[usable]; y <- values[target[usable]]
      status <- if (length(x) < 3L) "insufficient_pairs" else if (
        stats::sd(x) == 0 || stats::sd(y) == 0) "constant_pairs" else "ok"
      data.frame(length = coordinates$length[i], length_label = coordinates$labels[i],
        lag = lag, elapsed_time = lag * step, n_pairs = length(x),
        correlation = if (status == "ok") stats::cor(x, y) else NA_real_, status = status)
    }))
  })
  correlations <- do.call(rbind, lags)
  values <- sort(residual$residual[is.finite(residual$residual)])
  qq <- data.frame(theoretical = stats::qnorm(stats::ppoints(length(values))), residual = values)
  heat <- residual
  heat$length_label <- factor(heat$length_label, levels = coordinates$labels)
  lag_data <- correlations
  lag_data$length_label <- factor(lag_data$length_label, levels = coordinates$labels)
  # Panels named "Length bin 6" and so on, as in the other plots. The
  # open-ended first and last bins of interval labels are marked with the
  # borders of the fit, such as "<7.5" and ">48.5", or, for a fit without
  # borders, with the number of the label, such as "<7" and ">49"
  # (.acl_fix_len_labels()).
  border <- .acl_len_borders(fit, length(coordinates$labels))
  bins <- stats::setNames(.acl_fix_len_labels(coordinates$labels, border = border), coordinates$labels)
  edges <- stats::setNames(trimws(.acl_fix_len_labels(coordinates$labels, prefix = "", border = border)),
                           coordinates$labels)
  heatmap <- ggplot2::ggplot(heat, ggplot2::aes(x = year, y = length_label, fill = residual)) +
    ggplot2::geom_tile(width = step * .95) +
    ggplot2::scale_y_discrete(labels = edges) +
    ggplot2::scale_fill_gradient2(low = acl_theme("line_color"), mid = "white",
      high = acl_theme("observed_color"), midpoint = 0, na.value = "grey92") +
    ggplot2::labs(x = .acl_lab("x", "year"), y = .acl_lab("y", "length"), fill = "Standardized\nlog residual",
      title = .acl_plot_title(NULL, "check_residuals")) +
    .acl_scale_x(values = heat$year, time = TRUE) + .acl_plot_theme() + .acl_no_grid()
  lag_plot <- ggplot2::ggplot(lag_data,
      ggplot2::aes(x = lag, y = correlation, group = length_label)) +
    ggplot2::geom_hline(yintercept = 0, color = acl_theme("hline_color"), linewidth = .acl_reference_linewidth) +
    ggplot2::geom_point(na.rm = TRUE, color = acl_theme("point_color"),
                        size = acl_theme("point_size")) +
    ggplot2::facet_wrap(~length_label, labeller = ggplot2::as_labeller(bins)) +
    ggplot2::scale_y_continuous(limits = c(-1, 1)) +
    ggplot2::labs(x = "Lag (time steps)", y = "Correlation of paired residuals",
      title = .acl_plot_title(NULL, "check_lag")) + .acl_plot_theme()
  qq_plot <- ggplot2::ggplot(qq, ggplot2::aes(x = theoretical, y = residual)) +
    ggplot2::geom_abline(intercept = 0, slope = 1, color = acl_theme("hline_color"),
                         linewidth = .acl_reference_linewidth) +
    ggplot2::geom_point(color = acl_theme("point_color"), size = acl_theme("point_size")) +
    ggplot2::labs(x = "Standard normal quantile",
      y = "Standardized conditional log residual",
      title = .acl_plot_title(NULL, "check_qq"),
      subtitle = "The straight line is the line of equality; a correctly specified model gives a slope below 1.") +
    .acl_plot_theme()
  list(residuals = residual, lag_correlations = correlations, qq_data = qq,
    plots = list(heatmap = .acl_tidy_axes(heatmap), lag = .acl_tidy_axes(lag_plot),
                 qq = .acl_tidy_axes(qq_plot + ggplot2::theme(aspect.ratio = 1))), time_step = step,
    notes = c("Conditional residuals use fitted latent effects; no independence or calibrated-test claim.",
      "Lag correlations require at least three nonconstant pairs separated by the actual model-time lag.",
      "Standardized conditional residuals of a correctly specified model have a standard deviation below one, so their QQ points lie inside the line of equality at both tails."))
}

utils::globalVariables(c("year", "length_label", "lag", "correlation", "theoretical", "residual"))
