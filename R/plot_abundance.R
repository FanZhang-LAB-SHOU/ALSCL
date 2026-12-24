utils::globalVariables(c("AgeGroup", "LengthGroup", "Count", "number.age"))
#' Plot abundance over time from an ACL or ALSCL model
#'
#' Plots the estimated abundance of a fit over time, in total numbers
#' (\code{type = "N"}), numbers at age (\code{type = "NA"}) or numbers at
#' length (\code{type = "NL"}), with optional confidence intervals.
#'
#' @param model_result A list from \code{run_acl} or \code{run_alscl}.
#' @param line_size Numeric or NULL. NULL inherits the global line_size setting
#'   (1 under the default style, 1.5 under classic). While that setting keeps
#'   the value of the style, facets of more than
#'   four panels draw thinner lines.
#' @param line_color Character or NULL. NULL inherits the global stock_color
#'   setting, or line_color when that is NULL.
#' @param line_type Character. Line type. Default is "solid".
#' @param se Logical. Draw 95% confidence intervals. Default FALSE.
#' @param se_color Character or NULL. Color of the interval. NULL takes the
#'   color of the line, or the global se_color when it was set to a color
#'   other than the band color of the palette.
#' @param se_alpha Numeric or NULL. Transparency of the interval ribbon. NULL
#'   inherits the global se_alpha setting (0.3 under the default style, 0.2
#'   under classic).
#' @param interval Character or NULL. The 95% interval drawn when \code{se = TRUE}.
#'   \code{"lognormal"} is \code{exp(log(estimate) +/- 1.96 * SE / estimate)} and
#'   stays above zero (an estimate of exactly zero keeps the Wald upper bound
#'   with the lower bound at zero). \code{"wald"} is \code{estimate +/- 1.96 * SE} and can
#'   fall below zero. NULL inherits the global \code{interval} setting (default
#'   "lognormal"). Point estimates are the same for both.
#'   Letter case does not matter.
#' @param type Character. "N" (total), "NA" (at age), or "NL" (at length). Default is "N".
#'   Letter case does not matter, so \code{"na"} gives the same as \code{"NA"} and \code{"n"} the same as \code{"N"}.
#' @param facet_ncol Integer or NULL. Number of columns of panels. NULL chooses
#'   it from the number of panels, for example 5 columns for 15 panels and 6
#'   for 23.
#' @param facet_scales Character. Facet scales: "fixed", "free_x", "free_y" or
#'   "free" (default). Letter case does not matter.
#' @param return_data Logical. TRUE returns the plotted data with the plot.
#'   Default FALSE.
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
#' @param x_breaks Numeric vector or NULL. Custom x-axis breaks, for example \code{seq(2000, 2020, by = 5)} on a time axis.
#'   NULL inherits the global x_breaks setting when at least one of its values
#'   lies on this axis; otherwise the breaks are chosen automatically.
#' @param base_theme Character or NULL. Base ggplot2 theme name, for example
#'   "theme_bw"; NULL uses the global setting. Letter case does not matter.
#' @param title_hjust Numeric or NULL. Horizontal alignment of the title, 0
#'   for left, 0.5 for centered and 1 for right; NULL uses the global setting.
#' @details Matrices by group and time step are read by position. Their row
#'   and column names are not used; model_result$year and
#'   model_result$len_label supply the plotted coordinates. With se = TRUE, the standard-error table
#'   must have one finite estimate and finite nonnegative standard error per
#'   plotted value. Missing or invalid uncertainty is an error; use
#'   se = FALSE to plot the estimates alone.
#' @details With \code{se = TRUE} the default interval is lognormal. The log of a
#'   positive estimate is treated as normal with standard error SE / estimate
#'   (delta method), where the estimate and its standard error (SE) are those
#'   stored in \code{model_result$est_std}. The bounds are
#'   \code{exp(log(estimate) +/- 1.96 * SE / estimate)}, so they cannot fall below
#'   zero. \code{interval = "wald"}, or \code{acl_theme_set(interval = "wald")},
#'   gives the symmetric interval
#'   \code{estimate +/- 1.96 * SE}. An estimate that is exactly zero keeps the Wald upper bound,
#'   and its lower bound is set to zero.
#'   Neither interval makes up for a poorly determined fit, so check the
#'   convergence diagnostics of the fit (gradient, Hessian and bounds; see
#'   [diagnose_model()]) before using the intervals.
#' @details Age panels are labelled with the fitted ages in \code{model_result$age}.
#'   The oldest age class is a plus group and is marked with a plus sign, for
#'   example "Age 15+". Results saved without age metadata keep the position
#'   labels "Age bin 1", "Age bin 2" and so on.
#' @details Titles, axis labels, time-axis breaks and expansion inherit
#'   \code{acl_theme_set()}. Title keys are N, NA_ and NL;
#'   append \code{_se} for interval plots (use \code{NA_se} for NA).
#'   Axis labels use \code{xlab$year} and \code{ylab$abundance}.
#'
#' @details A \code{title}, \code{xlab} or \code{ylab} given in the call replaces the
#'   theme label, and the typography arguments replace the corresponding theme settings.
#' @details A group or panel with only one estimate is drawn as a point.
#'   When intervals are requested, its ribbon is replaced by an error bar.
#'   The point uses the global point_size setting and the estimate's line color.
#' @details With the global y_zero setting (TRUE under the default style) the
#'   y axis of every panel includes zero; it starts at zero unless the panel
#'   holds negative values, such as the lower bound of a Wald interval
#'   (interval = "wald").
#' @details Every time step after the last one with a survey observation is a
#'   prediction (see [extract_estimates()]): the plot draws these time steps
#'   as a dashed line with an open point at each of them, a caption says so,
#'   and the data returned with return_data = TRUE mark them in the column
#'   extrapolated.
#' @return A ggplot object, or a list with plot and data (the plotted values)
#'   when return_data = TRUE.
#' @examples
#' \donttest{
#' fit <- run_acl(YTF_example, silent = TRUE)
#'
#' # Total abundance with 95% confidence intervals
#' plot_abundance(fit, se = TRUE)
#'
#' # Abundance at age, one panel per age
#' plot_abundance(fit, type = "NA")
#' }
#' @export
plot_abundance <- function(model_result, line_size = NULL, line_color = NULL, line_type = "solid",
                           se = FALSE, se_color = NULL, se_alpha = NULL,
                           type = c("N", "NA", "NL"), facet_ncol = NULL, facet_scales = "free",
                           return_data = FALSE, title = NULL, xlab = NULL, ylab = NULL,
                           font_family = NULL, title_size = NULL, axis_title_size = NULL, axis_text_size = NULL,
                           strip_text_size = NULL, legend_text_size = NULL, x_breaks = NULL, base_theme = NULL,
                           title_hjust = NULL, interval = NULL) {
  # NULL inherits the global palette.
  if (is.null(line_size)) line_size <- .acl_auto_size()
  colors <- .acl_quantity_colors("stock", line_color, se_color)
  line_color <- colors$line
  se_color <- colors$se
  if (is.null(se_alpha)) se_alpha <- acl_theme("se_alpha")


  type <- .acl_match_choice(type, partial = TRUE)
  interval <- .acl_interval_type(interval)
  quantity <- .acl_plot_population_data(model_result, type, c("N", "NA", "NL"), se)
  len_label <- model_result[["len_label"]]
  Year <- model_result[["year"]]
  current_theme <- .acl_base_theme(font_family, title_size, axis_title_size, axis_text_size,
                                   strip_text_size, legend_text_size, base_theme = base_theme,
                                   title_hjust = title_hjust, quantity = "stock")

  # ==========================
  # Type = "N": Total abundance
  # ==========================
  if (type == "N") {
    number <- quantity$value
    if (!is.data.frame(number)) number <- as.data.frame(number)
    number$Year <- Year

    if (!se) {
      p <- ggplot2::ggplot(number, ggplot2::aes(x = Year, y = number)) +
        ggplot2::geom_line(linewidth = line_size, color = line_color, linetype = line_type)
      data_out <- number
    } else {
      # Use exact match ^N$ to avoid matching NA, NL, NLA
      ss_n <- quantity$se
      bounds <- .acl_interval(ss_n[, "Estimate"], ss_n[, "Std. Error"], interval)
      ci <- data.frame(
        Year     = Year,
        estimate = ss_n[, "Estimate"],
        lower    = bounds$lower,
        upper    = bounds$upper
      )
      p <- ggplot2::ggplot(ci, ggplot2::aes(x = Year, y = estimate)) +
        ggplot2::geom_line(linewidth = line_size, color = line_color, linetype = line_type) +
        ggplot2::geom_ribbon(ggplot2::aes(ymin = lower, ymax = upper), fill = se_color, alpha = se_alpha)
      data_out <- ci
    }
  }

  # ==========================
  # Type = "NA": Abundance at age
  # ==========================
  if (type == "NA") {
    na <- quantity$value

    age_labels <- .acl_age_labels(model_result, nrow(na))
    AgeGroup <- factor(age_labels, levels = age_labels)

    na_long <- .acl_matrix_long(na, c("AgeGroup", "Year", "number.age"))
    na_long$Year <- Year[as.numeric(na_long$Year)]
    na_long$AgeGroup <- AgeGroup[as.numeric(na_long$AgeGroup)]

    if (!se) {
      p <- ggplot2::ggplot(na_long, ggplot2::aes(x = Year, y = number.age)) +
        ggplot2::geom_line(linewidth = line_size, color = line_color, linetype = line_type) +
        ggplot2::facet_wrap(~AgeGroup, ncol = facet_ncol, scales = .acl_facet_scales(facet_scales))
      data_out <- na_long
    } else {
      # Use exact match ^NA$ to avoid matching NLA
      ss_na <- quantity$se
      ss_na <- as.data.frame(ss_na)
      bounds <- .acl_interval(ss_na[, "Estimate"], ss_na[, "Std. Error"], interval)

      ci <- data.frame(
        AgeGroup = factor(rep(levels(AgeGroup), times = ncol(na)),
                          levels = levels(AgeGroup)),
        Year     = rep(Year, each = nrow(na)),
        estimate = ss_na[, "Estimate"],
        lower    = bounds$lower,
        upper    = bounds$upper
      )

      p <- ggplot2::ggplot(ci, ggplot2::aes(x = Year, y = estimate)) +
        ggplot2::geom_line(linewidth = line_size, color = line_color, linetype = line_type) +
        ggplot2::geom_ribbon(ggplot2::aes(ymin = lower, ymax = upper), fill = se_color, alpha = se_alpha) +
        ggplot2::facet_wrap(~AgeGroup, ncol = facet_ncol, scales = .acl_facet_scales(facet_scales))
      data_out <- ci
    }
  }

  # ==========================
  # Type = "NL": Abundance at length
  # ==========================
  if (type == "NL") {
    NL <- quantity$value
    if (!is.matrix(NL)) NL <- as.matrix(NL)

    LengthLabels <- .acl_fix_len_labels(len_label, border = .acl_len_borders(model_result, length(len_label)))

    NL_long <- .acl_matrix_long(NL, c("LengthGroup", "Year", "Count"))
    NL_long$Year <- Year[as.numeric(NL_long$Year)]
    NL_long$LengthGroup <- factor(LengthLabels[as.numeric(NL_long$LengthGroup)],
                                  levels = LengthLabels)

    if (!se) {
      p <- ggplot2::ggplot(NL_long, ggplot2::aes(x = Year, y = Count)) +
        ggplot2::geom_line(linewidth = line_size, color = line_color, linetype = line_type) +
        ggplot2::facet_wrap(~LengthGroup, ncol = facet_ncol, scales = .acl_facet_scales(facet_scales))
      data_out <- NL_long
    } else {
      # Use exact match ^NL$ to avoid matching NLA
      ss_NL <- quantity$se
      ss_NL <- as.data.frame(ss_NL)
      bounds <- .acl_interval(ss_NL[, "Estimate"], ss_NL[, "Std. Error"], interval)

      ci <- data.frame(
        LengthGroup = factor(rep(LengthLabels, times = ncol(NL)), levels = LengthLabels),
        Year        = rep(Year, each = nrow(NL)),
        estimate    = ss_NL[, "Estimate"],
        lower       = bounds$lower,
        upper       = bounds$upper
      )

      p <- ggplot2::ggplot(ci, ggplot2::aes(x = Year, y = estimate)) +
        ggplot2::geom_line(linewidth = line_size, color = line_color, linetype = line_type) +
        ggplot2::geom_ribbon(ggplot2::aes(ymin = lower, ymax = upper), fill = se_color, alpha = se_alpha) +
        ggplot2::facet_wrap(~LengthGroup, ncol = facet_ncol, scales = .acl_facet_scales(facet_scales))
      data_out <- ci
    }
  }

  # Every time step after the last one with a survey observation is a
  # prediction (extract_estimates() marks it as extrapolated).
  p$data$extrapolated <- .acl_predicted_state_times(model_result, p$data$Year)
  data_out$extrapolated <- .acl_predicted_state_times(model_result, data_out$Year)

  title_key <- if (se) paste0(type, "_se") else if (type == "NA") "NA_" else type
  p <- p + ggplot2::labs(x = if (!is.null(xlab)) xlab else .acl_lab("x", "year"),
                         y = if (!is.null(ylab)) ylab else .acl_lab("y", "abundance"),
                         title = .acl_plot_title(title, title_key)) +
    .acl_scale_x(x_breaks, n_breaks = 5, values = Year, time = TRUE) + .acl_y_zero() + current_theme

  p <- .acl_show_singletons(p, intersect(c("AgeGroup", "LengthGroup"), names(p$data)))
  p <- .acl_mark_predicted(p, "Year", intersect(c("AgeGroup", "LengthGroup"), names(p$data)),
                            mark_points = "top")

  p <- .acl_tidy_axes(p)
  if (return_data) {
    return(list(plot = p, data = data_out))
  } else {
    return(p)
  }
}
