#' Plot log recruitment and log fishing mortality deviations over time
#'
#' Plots the log recruitment deviations (\code{report$dev_log_R}) or the log
#' fishing mortality (F) deviations (\code{report$dev_log_F}) of a fit over
#' time, with optional 95% intervals, to show how recruitment and F vary
#' around the medians of their processes. The F deviations are by age and
#' time step for ACL and by length bin and time step for ALSCL.
#'
#' @param model_result A list from \code{run_acl} or \code{run_alscl}.
#' @param se Logical. Draw 95% confidence intervals from the standard errors.
#'   Default FALSE.
#' @param line_size Numeric or NULL. NULL inherits the global line_size setting
#'   (1 under the default style, 1.5 under classic). While that setting keeps
#'   the value of the style, facets of more than
#'   four panels draw thinner lines.
#' @param line_color Character or NULL. NULL inherits the global
#'   recruitment_color (type "R") or F_color (type "F") setting, or
#'   line_color when that is NULL.
#' @param line_type Character. Line type. With `"blank"` the caption
#'   identifies the start of the prediction period.
#' @param point_color Character. Fill color of the points, used by shapes 21
#'   to 25 (the outline is black). Default is "white".
#' @param point_size Numeric or NULL. NULL inherits the global point_size
#'   setting (default 2.5). While that setting keeps its default value,
#'   facets of more than four panels draw smaller points.
#' @param point_shape Numeric. Shape of the points. Default is 21.
#' @param se_color Character or NULL. Color of the error bars. NULL takes the
#'   color of the line, or the global se_color when it was set to a color
#'   other than the band color of the palette.
#' @param se_width Numeric or NULL. Width of the error-bar caps in years;
#'   does not change the standard errors or interval lengths. NULL (default)
#'   uses a quarter of the time step.
#' @param log Logical. TRUE plots the log deviations; FALSE plots their
#'   exponential, the ratio of recruitment or F to the median of its process.
#' @param facet_ncol Integer or NULL. Number of columns of panels. NULL chooses
#'   it from the number of panels, for example 5 columns for 15 panels and 6
#'   for 23.
#' @param facet_scales Character. Facet scales: "fixed", "free_x", "free_y" or
#'   "free" (default). Letter case does not matter.
#' @param type Character. "R" for the recruitment deviations, "F" for the
#'   fishing mortality deviations.
#'   Letter case does not matter, so \code{"f"} gives the same as \code{"F"}.
#' @param title Character, FALSE or NULL. NULL (default) draws the default
#'   title, FALSE (or NA or "") draws no title, and a character string is
#'   drawn as the title. The default titles and the show_title setting are
#'   described in \code{\link{acl_theme_set}()}.
#' @param xlab Character or NULL. Custom x-axis label; NULL uses the global
#'   setting.
#' @param ylab Character or NULL. Custom y-axis label; NULL uses the global
#'   setting.
#' @param font_family Character or NULL. Font family; NULL uses the global
#'   setting (default "sans").
#' @param title_size Numeric or NULL. Plot title size in pt; NULL uses the
#'   global setting (default 14).
#' @param axis_title_size Numeric or NULL. Axis title size in pt; NULL uses
#'   the global setting (default 12).
#' @param axis_text_size Numeric or NULL. Axis tick label size in pt; NULL
#'   uses the global setting (default 10).
#' @param strip_text_size Numeric or NULL. Facet label size in pt; NULL uses
#'   the global setting (default 10).
#' @param legend_text_size Numeric or NULL. Legend text size in pt; NULL uses
#'   the global setting (default 10).
#' @param x_breaks Numeric vector or NULL. Custom x-axis breaks, for example
#'   \code{seq(2000, 2020, by = 5)} on a time axis. NULL inherits the global
#'   x_breaks setting when at least one of its values lies on this axis;
#'   otherwise the breaks are chosen automatically.
#' @param base_theme Character or NULL. Base ggplot2 theme name, for example
#'   "theme_bw"; NULL uses the global setting. Letter case does not matter.
#' @param title_hjust Numeric or NULL. Horizontal alignment of the title, 0
#'   for left, 0.5 for centered and 1 for right; NULL uses the global setting.
#'
#' @details With se = FALSE, estimates come from report$dev_log_R or
#'   report$dev_log_F without a table of standard errors; a saved result
#'   without these reported quantities uses the finite Estimate column of
#'   est_std. With se = TRUE, a complete table of finite estimates and finite
#'   nonnegative standard errors is required. Groups and time steps
#'   must match the model metadata, including the single group for shared F.
#'   A dashed line marks predicted deviations from the last time step
#'   with a positive survey index for F, and after that step for recruitment.
#'   The line is dotted if the fitted line is already dashed.
#'   With se = TRUE the error bars of predicted deviations are dashed.
#'   The logical column \code{extrapolated} in the plot data marks these steps.
#'   ACL age panels are labelled with the fitted ages in \code{model_result$age};
#'   the oldest age class is a plus group and is marked with a plus sign, for
#'   example "Age 15+". Results saved without age metadata keep the position
#'   labels "Age bin 1", "Age bin 2" and so on.
#'   Titles and y-axis labels use the global dev_R/dev_F keys on the log
#'   scale, and dev_R_multiplier/dev_F_multiplier keys after exponentiation.
#'   A \code{title}, \code{xlab} or \code{ylab} given in the call replaces the
#'   theme label, and the typography arguments replace the corresponding theme settings.
#' @return A ggplot object.
#' @examples
#' \donttest{
#' fit <- run_acl(YTF_example, silent = TRUE)
#'
#' # Log recruitment deviations with 95% intervals
#' plot_deviance(fit, se = TRUE)
#'
#' # Log deviations of the fishing mortality rate, one panel per age
#' plot_deviance(fit, type = "F")
#' }
#' @export
plot_deviance <- function(model_result, se = FALSE, point_size = NULL, point_color = "white",
                          point_shape = 21, line_size = NULL, line_color = NULL,
                          line_type = "solid", se_color = NULL, se_width = NULL,
                          facet_ncol = NULL, facet_scales = "free", log = TRUE,
                          type = c("R", "F"), title = NULL, xlab = NULL, ylab = NULL,
                          font_family = NULL, title_size = NULL, axis_title_size = NULL, axis_text_size = NULL,
                          strip_text_size = NULL, legend_text_size = NULL, x_breaks = NULL, base_theme = NULL,
                          title_hjust = NULL) {
  .acl_stop_if_failed(model_result, "model_result")
  # Points of the default size are drawn smaller in dense facets, as lines
  # are (.acl_line_weights()).
  if (is.null(point_size)) point_size <- .acl_auto_size("point_size")
  if (is.null(line_size)) line_size <- .acl_auto_size()
  type <- .acl_match_choice(type, partial = TRUE)
  family <- if (type == "R") "recruitment" else "F"
  colors <- .acl_quantity_colors(family, line_color, se_color)
  line_color <- colors$line
  se_color <- colors$se
  .acl_check_flag(se, "se")
  .acl_check_flag(log, "log")
  years <- model_result$year
  if (!is.numeric(years) || !length(years) || any(!is.finite(years)) || any(diff(years) <= 0))
    stop("model_result$year must contain finite increasing time labels.", call. = FALSE)
  quantity <- paste0("dev_log_", type)
  values <- model_result$report[[quantity]]
  shared <- type == "F" && identical(model_result$F_structure, "year")
  is_alscl <- identical(model_result$model_type, "ALSCL") ||
    (is.null(model_result$report[["F"]]) && !is.null(model_result$report$FL))
  n_groups <- 1L
  if (type == "F" && !shared) {
    field <- model_result$report[[if (is_alscl) "FL" else "F"]]
    if (is.null(field)) field <- values
    if (!is.matrix(field) || nrow(field) < 1L || ncol(field) != length(years))
      stop("Fishing mortality must be a group-by-time matrix matching model_result$year.", call. = FALSE)
    n_groups <- nrow(field)
  }
  expected <- n_groups * length(years)
  if (!is.null(values)) {
    if (is.data.frame(values)) values <- as.matrix(values)
    if (!is.numeric(values) || length(values) != expected || any(!is.finite(values)) ||
        (type == "F" && (!is.matrix(values) ||
         !identical(dim(values), c(n_groups, length(years))))))
      stop("Quantity '", quantity, "' must contain finite estimates matching the model groups and time steps.",
           call. = FALSE)
    values <- as.numeric(values)
  }
  # An estimates-only plot uses reported random-effect modes even when sdreport
  # failed. Older portable objects may instead retain just the estimate table.
  estimates <- if (se || is.null(values))
    .acl_plot_estimates(model_result, quantity, expected, require_se = se) else NULL
  if (se || is.null(values)) values <- estimates[, "Estimate"]
  errors <- if (se) estimates[, "Std. Error"] else rep(NA_real_, expected)
  ci <- data.frame(Year = rep(years, each = n_groups), estimate = values,
                   lower = values - 1.96 * errors, upper = values + 1.96 * errors)
  if (type == "F") {
    if (shared) {
      ci$Group <- if (is_alscl) "All length bins" else "All age classes"
    } else if (is_alscl) {
      labels <- model_result$len_label
      if (is.null(labels)) labels <- paste0("L", seq_len(n_groups))
      if (length(labels) != n_groups || anyNA(labels) ||
          any(!nzchar(as.character(labels))) || anyDuplicated(labels))
        stop("model_result$len_label must give each of the ", n_groups, " length bins its own label; ",
             "use the len_label that run_acl() or run_alscl() stored in the fit.", call. = FALSE)
      labels <- .acl_fix_len_labels(labels, border = .acl_len_borders(model_result, length(labels)))
      ci$Group <- factor(rep(labels, times = length(years)), levels = labels)
    } else {
      labels <- .acl_age_labels(model_result, n_groups)
      ci$Group <- factor(rep(labels, times = length(years)), levels = labels)
    }
    ci <- ci[c("Group", "Year", "estimate", "lower", "upper")]
  }
  if (!log) {
    ci[, c("estimate", "lower", "upper")] <- exp(ci[, c("estimate", "lower", "upper")])
    if (any(!is.finite(ci$estimate)) || (se && any(!is.finite(as.matrix(ci[c("lower", "upper")])))))
      stop("Deviation estimates or intervals overflow on the response scale; use log = TRUE.", call. = FALSE)
  }
  ci$extrapolated <- if (type == "F") .acl_predicted_F_times(model_result, ci$Year) else
    .acl_predicted_state_times(model_result, ci$Year)
  label_key <- paste0("dev_", type, if (!log) "_multiplier" else "")
  plot <- ggplot2::ggplot(ci, ggplot2::aes(x = Year, y = estimate)) +
    ggplot2::geom_line(linewidth = line_size, color = line_color, linetype = line_type) +
    ggplot2::labs(y = if (!is.null(ylab)) ylab else .acl_wrapped_lab(label_key),
      x = if (!is.null(xlab)) xlab else .acl_lab("x", "year"),
      title = .acl_plot_title(title, label_key)) +
    .acl_scale_x(x_breaks, n_breaks = 5, values = years, time = TRUE,
                 time_step = model_result$growth_step) +
    .acl_base_theme(font_family, title_size, axis_title_size, axis_text_size, strip_text_size,
                    legend_text_size, base_theme = base_theme, title_hjust = title_hjust,
                    quantity = family)
  if (type == "F") plot <- plot + ggplot2::facet_wrap(~Group, ncol = facet_ncol, scales = .acl_facet_scales(facet_scales))
  # The point fill is white by default, so an open point cannot identify
  # a prediction here. Split only the lines and retain every requested point.
  if (line_type %in% c("blank", "0")) {
    if (any(ci$extrapolated))
      plot <- plot + ggplot2::labs(caption = paste("Predictions start at",
        .acl_time_labels(years, step = model_result$growth_step, prefix = FALSE)[
          match(min(ci$Year[ci$extrapolated]), years)]))
  } else {
    plot <- .acl_mark_predicted(plot, series = if (type == "F") "Group" else character(),
                                linetype = if (line_type %in% c("22", "dashed", "2")) "dotted" else "22")
  }
  # In a small facet the dashed segment to the prediction can be hidden by
  # the points, so its error bars are dashed as well.
  if (se) for (predicted in unique(ci$extrapolated)) plot <- plot +
    ggplot2::geom_errorbar(ggplot2::aes(ymin = lower, ymax = upper), color = se_color,
                           data = ci[ci$extrapolated == predicted, , drop = FALSE],
                           linetype = if (predicted && !line_type %in% c("blank", "0")) "22" else "solid",
                           width = se_width %||% .acl_cap_width(years))
  plot <- plot + ggplot2::geom_point(size = point_size, fill = point_color, shape = point_shape)
  plot <- .acl_tidy_axes(plot)
  plot
}
