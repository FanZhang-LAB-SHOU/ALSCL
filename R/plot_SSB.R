utils::globalVariables(c("LengthGroup", "Count", "SSB_at_age"))
#' @title Plot spawning stock biomass in total, at length or at age over time
#'
#' @description Plots the estimated spawning stock biomass of a fit over time,
#' in total (SSB, \code{type = "SSB"}), at length (\code{type = "SBL"}) or at
#' age (\code{type = "SBA"}), with optional confidence intervals. For a
#' comparison with an age-based assessment, the SSB from a maturity ogive by
#' age can be added.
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
#' @param type Character. "SSB" (total), "SBL" (at length), or "SBA" (at age). Default is "SSB".
#'   Letter case does not matter, so \code{"sbl"} gives the same as \code{"SBL"}.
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
#'   NULL inherits the global x_breaks setting on an axis of the kind its
#'   values fit: a time axis when at least one of them lies on the axis, an
#'   age or length axis when those on the axis span at least half of it
#'   (see [acl_theme_set()]); otherwise the breaks are chosen automatically.
#' @param base_theme Character or NULL. Base ggplot2 theme name, for example
#'   "theme_bw"; NULL uses the global setting. Letter case does not matter.
#' @param title_hjust Numeric or NULL. Horizontal alignment of the title, 0
#'   for left, 0.5 for centered and 1 for right; NULL uses the global setting.
#' @param maturity_at_age NULL (default) or the proportion mature at age, as
#'   `maturity` in [ssb_at_age()]: a vector with one value per age class or a
#'   matrix by age class and time step. With `type = "SSB"`, the SSB from this
#'   maturity ogive by age is added in a second color, normally as a dashed
#'   line. A legend names the two series. It is an error with the other types.
#' @param weight_at_age NULL or mean weight at age, as `weight` in
#'   [ssb_at_age()], used with `maturity_at_age`.
#'
#' @details ALSCL reports SSB, SBL and SBA with standard errors. ACL reports SSB
#'   with standard errors and SBL estimates only; SBA is unavailable. A quantity
#'   or standard error that the fit does not report is an error. With \code{se = TRUE}
#'   the default interval is lognormal:
#'   \code{exp(log(estimate) +/- 1.96 * SE / estimate)}, where the estimate and
#'   its standard error (SE) are those stored in \code{model_result$est_std}.
#'   It cannot fall below zero. \code{interval = "wald"}, or
#'   \code{acl_theme_set(interval = "wald")}, gives the symmetric interval
#'   \code{estimate +/- 1.96 * SE}. An estimate that is
#'   exactly zero, such as spawning stock biomass in a length bin with no
#'   mature fish, keeps the Wald upper bound, and its lower bound is set to
#'   zero. Check the convergence diagnostics of the fit (gradient, Hessian and
#'   bounds; see [diagnose_model()]) before using the intervals.
#'
#' @details The models calculate SSB from the proportion mature at length.
#'   With `maturity_at_age`, the figure adds the SSB calculated by
#'   [ssb_at_age()] as the sum over age classes of biomass at age multiplied
#'   by the proportion mature at age, for comparison with an age-based
#'   assessment that uses a maturity ogive by age. The confidence interval of
#'   `se = TRUE` belongs to the SSB of the model; the added series has no
#'   standard error. Both series are in the unit of model biomass, whose
#'   level depends on the assumed survey catchability.
#'
#' @details Age panels are labelled with the fitted ages in \code{model_result$age}.
#'   The oldest age class is a plus group and is marked with a plus sign, for
#'   example "Age 15+". Results saved without age metadata keep the position
#'   labels "Age bin 1", "Age bin 2" and so on.
#'
#' @details Titles, axis labels, time-axis breaks and expansion inherit
#'   \code{acl_theme_set()}. Title keys are SSB, SBL and SBA;
#'   append \code{_se} for interval plots.
#'   Axis labels use \code{xlab$year} and \code{ylab$ssb}.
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
#'   as a dashed line with an open point at each of them (a dotted line with
#'   `maturity_at_age`). Both series keep their colors through the predicted
#'   time steps. A single estimate before the predictions is drawn as a filled
#'   point. A caption identifies the predictions and the
#'   data returned with return_data = TRUE mark them in the column
#'   extrapolated.
#' @return A ggplot object, or a list with plot and data (the plotted values)
#'   when return_data = TRUE.
#' @examples
#' \donttest{
#' fit <- run_acl(YTF_example, silent = TRUE)
#'
#' # Spawning stock biomass (SSB) with 95% confidence intervals
#' plot_SSB(fit, se = TRUE)
#'
#' # Spawning stock biomass at length, one panel per length bin
#' plot_SSB(fit, type = "SBL")
#' }
#' @export
plot_SSB <- function(model_result, line_size = NULL, line_color = NULL, line_type = "solid",
                     se = FALSE, se_color = NULL, se_alpha = NULL,
                     type = c("SSB", "SBL", "SBA"), facet_ncol = NULL, facet_scales = "free",
                     return_data = FALSE, title = NULL, xlab = NULL, ylab = NULL,
                     font_family = NULL, title_size = NULL, axis_title_size = NULL, axis_text_size = NULL,
                     strip_text_size = NULL, legend_text_size = NULL, x_breaks = NULL, base_theme = NULL,
                     title_hjust = NULL, interval = NULL,
                     maturity_at_age = NULL, weight_at_age = NULL) {
  # NULL inherits the global palette.
  if (is.null(line_size)) line_size <- .acl_auto_size()
  colors <- .acl_quantity_colors("stock", line_color, se_color)
  line_color <- colors$line
  se_color <- colors$se
  if (is.null(se_alpha)) se_alpha <- acl_theme("se_alpha")


  type <- .acl_match_choice(type, partial = TRUE)
  interval <- .acl_interval_type(interval)
  if (type != "SSB" && (!is.null(maturity_at_age) || !is.null(weight_at_age)))
    stop("maturity_at_age and weight_at_age apply to type = \"SSB\" only.", call. = FALSE)
  if (is.null(maturity_at_age) && !is.null(weight_at_age))
    stop("weight_at_age is used with maturity_at_age; supply both.", call. = FALSE)
  quantity <- .acl_plot_population_data(model_result, type, c("SSB", "SBL", "SBA"), se)
  len_label <- model_result[["len_label"]]
  Year <- model_result[["year"]]
  current_theme <- .acl_base_theme(font_family, title_size, axis_title_size, axis_text_size,
                                   strip_text_size, legend_text_size, base_theme = base_theme,
                                   title_hjust = title_hjust, quantity = "stock")

  # ==========================
  # Type = "SSB": Total SSB
  # ==========================
  if (type == "SSB") {
    SSB <- quantity$value
    if (!is.data.frame(SSB)) SSB <- as.data.frame(SSB)
    SSB$Year <- Year

    if (!se) {
      p <- ggplot2::ggplot(SSB, ggplot2::aes(x = Year, y = SSB)) +
        ggplot2::geom_line(linewidth = line_size, color = line_color, linetype = line_type)
      data_out <- SSB
    } else {
      ss_ssb <- quantity$se
      ci <- data.frame(
        Year     = Year,
        estimate = ss_ssb[, "Estimate"],
        lower    = .acl_interval(ss_ssb[, "Estimate"], ss_ssb[, "Std. Error"], interval)$lower,
        upper    = .acl_interval(ss_ssb[, "Estimate"], ss_ssb[, "Std. Error"], interval)$upper
      )
      p <- ggplot2::ggplot(ci, ggplot2::aes(x = Year, y = estimate)) +
        ggplot2::geom_line(linewidth = line_size, color = line_color, linetype = line_type) +
        ggplot2::geom_ribbon(ggplot2::aes(ymin = lower, ymax = upper), fill = se_color, alpha = se_alpha)
      data_out <- ci
    }
    if (!is.null(maturity_at_age)) {
      # SSB from a maturity ogive by age, next to the SSB of the model.
      by_age <- ssb_at_age(model_result, maturity = maturity_at_age, weight = weight_at_age)
      series <- c("Maturity at length (model)", "Maturity at age")
      added <- data.frame(Year = by_age$year, SSB_at_age = by_age$SSB,
                          extrapolated = .acl_predicted_state_times(model_result, by_age$year))
      model_line <- which(vapply(p$layers, function(layer) inherits(layer$geom, "GeomLine"), logical(1)))[1L]
      # Predicted segments both use dotted lines. Map color independently
      # so that the legend still identifies each curve, even with just one
      # estimate followed by predictions.
      pair <- .acl_palette_roles(acl_theme("palette") %||% "default")$compare_colors
      accent <- if (all(grDevices::col2rgb(line_color) == grDevices::col2rgb(pair[2L]))) pair[1L] else pair[2L]
      p$layers[[model_line]] <- ggplot2::geom_line(
        ggplot2::aes(linetype = series[1L], colour = series[1L]), linewidth = line_size)
      series_types <- c(line_type, if (identical(line_type, "dashed")) "solid" else "dashed")
      p <- p + ggplot2::geom_line(data = added,
        ggplot2::aes(x = Year, y = SSB_at_age, linetype = series[2L], colour = series[2L]),
        linewidth = line_size, inherit.aes = FALSE) +
        ggplot2::scale_colour_manual(name = "SSB from", breaks = series,
          values = stats::setNames(c(line_color, accent), series)) +
        ggplot2::scale_linetype_manual(name = "SSB from", limits = series, breaks = series,
          values = stats::setNames(series_types, series))
      data_out$SSB_at_age <- by_age$SSB
    }
  }

  # ==========================
  # Type = "SBL": SSB at length
  # ==========================
  if (type == "SBL") {
    SBL <- quantity$value
    if (!is.matrix(SBL)) SBL <- as.matrix(SBL)

    LengthLabels <- .acl_fix_len_labels(len_label, border = .acl_len_borders(model_result, length(len_label)))

    SBL_long <- .acl_matrix_long(SBL, c("LengthGroup", "Year", "Count"))
    SBL_long$Year <- Year[as.numeric(SBL_long$Year)]
    SBL_long$LengthGroup <- factor(LengthLabels[as.numeric(SBL_long$LengthGroup)],
                                   levels = LengthLabels)

    if (!se) {
      p <- ggplot2::ggplot(SBL_long, ggplot2::aes(x = Year, y = Count)) +
        ggplot2::geom_line(linewidth = line_size, color = line_color, linetype = line_type)
      data_out <- SBL_long
    } else {
      ss_sbl <- quantity$se
      ci <- data.frame(
        LengthGroup = SBL_long$LengthGroup,
        Year = SBL_long$Year,
        estimate = ss_sbl[, "Estimate"],
        lower = .acl_interval(ss_sbl[, "Estimate"], ss_sbl[, "Std. Error"], interval)$lower,
        upper = .acl_interval(ss_sbl[, "Estimate"], ss_sbl[, "Std. Error"], interval)$upper
      )
      p <- ggplot2::ggplot(ci, ggplot2::aes(x = Year, y = estimate)) +
        ggplot2::geom_line(linewidth = line_size, color = line_color, linetype = line_type) +
        ggplot2::geom_ribbon(ggplot2::aes(ymin = lower, ymax = upper), fill = se_color, alpha = se_alpha)
      data_out <- ci
    }
    p <- p + ggplot2::facet_wrap(~LengthGroup, ncol = facet_ncol, scales = .acl_facet_scales(facet_scales))
  }

  # ==========================
  # Type = "SBA": SSB at age
  # ==========================
  if (type == "SBA") {
    SBA <- quantity$value
    if (!is.matrix(SBA)) SBA <- as.matrix(SBA)

    age_labels <- .acl_age_labels(model_result, nrow(SBA))
    AgeLabels <- factor(age_labels, levels = age_labels)

    SBA_long <- .acl_matrix_long(SBA, c("AgeGroup", "Year", "SBA"))
    SBA_long$Year <- Year[as.numeric(SBA_long$Year)]
    SBA_long$AgeGroup <- AgeLabels[as.numeric(SBA_long$AgeGroup)]

    if (!se) {
      p <- ggplot2::ggplot(SBA_long, ggplot2::aes(x = Year, y = SBA)) +
        ggplot2::geom_line(linewidth = line_size, color = line_color, linetype = line_type) +
        ggplot2::facet_wrap(~AgeGroup, ncol = facet_ncol, scales = .acl_facet_scales(facet_scales))
      data_out <- SBA_long
    } else {
      ss_sba <- quantity$se
      ss_sba <- as.data.frame(ss_sba)
      ci <- data.frame(
        AgeGroup = rep(AgeLabels, times = ncol(SBA)),
        Year     = rep(Year, each = nrow(SBA)),
        estimate = ss_sba[, "Estimate"],
        lower    = .acl_interval(ss_sba[, "Estimate"], ss_sba[, "Std. Error"], interval)$lower,
        upper    = .acl_interval(ss_sba[, "Estimate"], ss_sba[, "Std. Error"], interval)$upper
      )
      p <- ggplot2::ggplot(ci, ggplot2::aes(x = Year, y = estimate)) +
        ggplot2::geom_line(linewidth = line_size, color = line_color, linetype = line_type) +
        ggplot2::geom_ribbon(ggplot2::aes(ymin = lower, ymax = upper), fill = se_color, alpha = se_alpha) +
        ggplot2::facet_wrap(~AgeGroup, ncol = facet_ncol, scales = .acl_facet_scales(facet_scales))
      data_out <- ci
    }
  }

  # Every time step after the last one with a survey observation is a
  # prediction (extract_estimates() marks it as extrapolated).
  p$data$extrapolated <- .acl_predicted_state_times(model_result, p$data$Year)
  data_out$extrapolated <- .acl_predicted_state_times(model_result, data_out$Year)

  title_key <- if (se) paste0(type, "_se") else type
  p <- p + ggplot2::labs(x = if (!is.null(xlab)) xlab else .acl_lab("x", "year"),
                         y = if (!is.null(ylab)) ylab else .acl_lab("y", "ssb"),
                         title = .acl_plot_title(title, title_key)) +
    .acl_scale_x(x_breaks, n_breaks = 5, values = Year, time = TRUE) + .acl_y_zero() + current_theme

  p <- .acl_show_singletons(p, intersect(c("AgeGroup", "LengthGroup"), names(p$data)))
  # The SSB from maturity at age is a dashed line, so its predicted time
  # steps, and those of the SSB of the model, are dotted.
  p <- .acl_mark_predicted(p, "Year", intersect(c("AgeGroup", "LengthGroup"), names(p$data)),
                            linetype = if (is.null(maturity_at_age)) "22" else "dotted", mark_points = "top")
  if (!is.null(maturity_at_age)) p <- p + ggplot2::theme(legend.position = .acl_series_legend_position())

  p <- .acl_tidy_axes(p)
  # The keys of the two series are long enough for their line types (a
  # dash, a gap and a dash for "dashed").
  if (!is.null(maturity_at_age)) p <- .acl_dashed_key(p, series_types, guides = c("linetype", "colour"))
  if (return_data) {
    return(list(plot = p, data = data_out))
  } else {
    return(p)
  }
}
