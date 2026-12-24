utils::globalVariables(c("AgeGroup", "LengthGroup", "CNL", "CNA"))
#' Plot catch in numbers in total (CN), at age (CNA) or at length (CNL) over time
#'
#' Plots the expected fishery catch in numbers of a fit over time, in total
#' (\code{type = "CN"}), at age (\code{type = "CNA"}) or at length
#' (\code{type = "CNL"}), with optional confidence intervals. The Baranov
#' catch equation gives the catch from the abundance at the start of the time
#' step and the instantaneous rates of fishing and natural mortality during
#' the step.
#'
#' @param model_result A list from \code{run_acl} or \code{run_alscl}.
#' @param line_size Numeric or NULL. NULL inherits the global line_size setting
#'   (1 under the default style, 1.5 under classic). While that setting keeps
#'   the value of the style, facets of more than
#'   four panels draw thinner lines.
#' @param line_color Character or NULL. Line or bar color. NULL inherits the
#'   global catch_color setting, or line_color when that is NULL.
#' @param line_type Character. Line type. Default is "solid".
#' @param se Logical. Draw 95% confidence intervals. Default FALSE.
#' @param se_color Character or NULL. Color of the interval. NULL takes the
#'   color of the line, or the global se_color when it was set to a color
#'   other than the band color of the palette. Error bars on bars have a light
#'   outline and are dark grey unless se_color is given.
#' @param se_alpha Numeric or NULL. Transparency of the interval ribbon. NULL
#'   inherits the global se_alpha setting (0.3 under the default style, 0.2
#'   under classic). Error bars are opaque unless se_alpha is given.
#' @param interval Character or NULL. The 95% interval drawn when \code{se = TRUE}.
#'   \code{"lognormal"} is \code{exp(log(estimate) +/- 1.96 * SE / estimate)} and
#'   stays above zero (an estimate of exactly zero keeps the Wald upper bound
#'   with the lower bound at zero). \code{"wald"} is \code{estimate +/- 1.96 * SE} and can
#'   fall below zero. NULL inherits the global \code{interval} setting (default
#'   "lognormal"). Point estimates are the same for both.
#'   Letter case does not matter.
#' @param facet_ncol Integer or NULL. Number of columns of panels. NULL chooses
#'   it from the number of panels, for example 5 columns for 15 panels and 6
#'   for 23.
#' @param facet_scales Character. Facet scales: "fixed", "free_x", "free_y" or
#'   "free" (default). Letter case does not matter.
#' @param type Character. "CN" (total), "CNA" (at age), or "CNL" (at length). Default is "CN".
#'   Letter case does not matter, so \code{"cnl"} gives the same as \code{"CNL"}.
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
#' @param geom Character or NULL. Form of total catch (\code{type = "CN"}).
#'   "bar" draws bars 0.8 of a time step wide, with error bars when
#'   \code{se = TRUE}. "line" draws a line, with a ribbon when
#'   \code{se = TRUE}. NULL (default) follows the global bars setting, with bars
#'   under the default style and a line under "classic". Catch at age and
#'   at length are always lines.
#'   Letter case does not matter.
#'
#' @details ALSCL reports CN, CNA and CNL with standard errors. ACL reports CN
#'   with standard errors and CNA estimates only; CNL is unavailable. A quantity
#'   or standard error that the fit does not report is an error. With \code{se = TRUE}
#'   the default interval is lognormal:
#'   \code{exp(log(estimate) +/- 1.96 * SE / estimate)}, where the estimate and
#'   its standard error (SE) are those stored in \code{model_result$est_std}.
#'   It cannot fall below zero. \code{interval = "wald"}, or
#'   \code{acl_theme_set(interval = "wald")}, gives the symmetric interval
#'   \code{estimate +/- 1.96 * SE}. An estimate that is
#'   exactly zero keeps the Wald upper bound, and its lower bound is set to
#'   zero. Check the convergence diagnostics of the fit (gradient, Hessian and
#'   bounds; see [diagnose_model()]) before using the intervals.
#'
#' @details Age panels are labelled with the fitted ages in \code{model_result$age}.
#'   The oldest age class is a plus group and is marked with a plus sign, for
#'   example "Age 15+". Results saved without age metadata keep the position
#'   labels "Age bin 1", "Age bin 2" and so on.
#'
#' @details Titles, axis labels, time-axis breaks and expansion inherit
#'   \code{acl_theme_set()}. Title keys are CN, CNA and CNL;
#'   append \code{_se} for interval plots.
#'   Axis labels use \code{xlab$year} and \code{ylab$catch}.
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
#' @details No survey observation informs F in the last time step, so the
#'   catch of that time step, and of every time step from the last one with
#'   a survey observation on, is a prediction (see [extract_estimates()]).
#'   The plot draws these time steps as a dashed line with an open point at
#'   each of them, or as light bars with a dashed outline, and a caption says
#'   so. The data returned with return_data = TRUE mark them in the column
#'   extrapolated.
#' @return A ggplot object, or a list with plot and data (the plotted values)
#'   when return_data = TRUE.
#' @examples
#' \donttest{
#' fit <- run_acl(YTF_example, silent = TRUE)
#'
#' # Total catch in numbers with 95% confidence intervals
#' plot_catch(fit, se = TRUE)
#'
#' # The same as a line with a ribbon
#' plot_catch(fit, se = TRUE, geom = "line")
#'
#' # Catch in numbers at age, one panel per age
#' plot_catch(fit, type = "CNA")
#' }
#' @export
plot_catch <- function(model_result, line_size = NULL, line_color = NULL, line_type = "solid",
                       se = FALSE, se_color = NULL, se_alpha = NULL,
                       facet_ncol = NULL, facet_scales = "free",
                       type = c("CN", "CNA", "CNL"), return_data = FALSE, title = NULL, xlab = NULL, ylab = NULL,
                       font_family = NULL, title_size = NULL, axis_title_size = NULL, axis_text_size = NULL,
                       strip_text_size = NULL, legend_text_size = NULL, x_breaks = NULL, base_theme = NULL,
                       title_hjust = NULL, interval = NULL, geom = NULL) {
  # NULL inherits the global palette.
  if (is.null(line_size)) line_size <- .acl_auto_size()
  bar_se_color <- se_color
  errorbar_alpha <- if (is.null(se_alpha)) 1 else se_alpha
  colors <- .acl_quantity_colors("catch", line_color, se_color)
  line_color <- colors$line
  se_color <- colors$se
  if (is.null(se_alpha)) se_alpha <- acl_theme("se_alpha")


  type <- .acl_match_choice(type, partial = TRUE)
  interval <- .acl_interval_type(interval)
  form <- .acl_geom_form(geom)
  quantity <- .acl_plot_population_data(model_result, type, c("CN", "CNA", "CNL"), se)
  Year <- model_result[["year"]]
  len_label <- model_result[["len_label"]]
  current_theme <- .acl_base_theme(font_family, title_size, axis_title_size, axis_text_size,
                                   strip_text_size, legend_text_size, base_theme = base_theme,
                                   title_hjust = title_hjust, quantity = "catch")
  # Catch from the last time step with a survey observation on is predicted.
  predicted <- function(times) .acl_predicted_F_times(model_result, times)

  # ==========================
  # Type = "CN": Total catch
  # ==========================
  if (type == "CN") {
    CN <- quantity$value
    if (!is.data.frame(CN)) CN <- as.data.frame(CN)
    CN$Year <- Year
    CN$extrapolated <- predicted(Year)

    if (!se) {
      p <- ggplot2::ggplot(CN, ggplot2::aes(x = Year, y = CN)) +
        if (form == "bar") .acl_bar_layers("Year", "CN", line_color, Year) else
          ggplot2::geom_line(linewidth = line_size, color = line_color, linetype = line_type)
      data_out <- CN
    } else {
      # Use exact match ^CN$ to avoid matching CNA, CNL
      ss_CN <- quantity$se
      ci <- data.frame(
        Year     = Year,
        estimate = ss_CN[, "Estimate"],
        lower    = .acl_interval(ss_CN[, "Estimate"], ss_CN[, "Std. Error"], interval)$lower,
        upper    = .acl_interval(ss_CN[, "Estimate"], ss_CN[, "Std. Error"], interval)$upper,
        extrapolated = predicted(Year)
      )
      # Bars carry thin error bars; a line carries a ribbon.
      p <- ggplot2::ggplot(ci, ggplot2::aes(x = Year, y = estimate)) +
        if (form == "bar")
          .acl_bar_layers("Year", "estimate", line_color, Year, se = TRUE, se_color = bar_se_color,
                          se_alpha = errorbar_alpha) else
          list(ggplot2::geom_line(linewidth = line_size, color = line_color, linetype = line_type),
               ggplot2::geom_ribbon(ggplot2::aes(ymin = lower, ymax = upper), fill = se_color, alpha = se_alpha))
      data_out <- ci
    }
  }

  # ==========================
  # Type = "CNA": Catch at age
  # ==========================
  if (type == "CNA") {
    CNA <- quantity$value

    age_labels <- .acl_age_labels(model_result, nrow(CNA))
    AgeLabels <- factor(age_labels, levels = age_labels)

    CNA_long <- .acl_matrix_long(CNA, c("AgeGroup", "Year", "CNA"))
    CNA_long$Year <- Year[as.numeric(CNA_long$Year)]
    CNA_long$AgeGroup <- AgeLabels[as.numeric(CNA_long$AgeGroup)]
    CNA_long$extrapolated <- predicted(CNA_long$Year)

    if (!se) {
      p <- ggplot2::ggplot(CNA_long, ggplot2::aes(x = Year, y = CNA)) +
        ggplot2::geom_line(linewidth = line_size, color = line_color, linetype = line_type) +
        ggplot2::facet_wrap(~AgeGroup, ncol = facet_ncol, scales = .acl_facet_scales(facet_scales))
      data_out <- CNA_long
    } else {
      ss_cna <- quantity$se
      ss_cna <- as.data.frame(ss_cna)
      ci <- data.frame(
        AgeGroup = rep(AgeLabels, times = ncol(CNA)),
        Year     = rep(Year, each = nrow(CNA)),
        estimate = ss_cna[, "Estimate"],
        lower    = .acl_interval(ss_cna[, "Estimate"], ss_cna[, "Std. Error"], interval)$lower,
        upper    = .acl_interval(ss_cna[, "Estimate"], ss_cna[, "Std. Error"], interval)$upper
      )
      ci$extrapolated <- predicted(ci$Year)
      p <- ggplot2::ggplot(ci, ggplot2::aes(x = Year, y = estimate)) +
        ggplot2::geom_line(linewidth = line_size, color = line_color, linetype = line_type) +
        ggplot2::geom_ribbon(ggplot2::aes(ymin = lower, ymax = upper), fill = se_color, alpha = se_alpha) +
        ggplot2::facet_wrap(~AgeGroup, ncol = facet_ncol, scales = .acl_facet_scales(facet_scales))
      data_out <- ci
    }
  }

  # ==========================
  # Type = "CNL": Catch at length
  # ==========================
  if (type == "CNL") {
    CNL <- quantity$value
    if (!is.matrix(CNL)) CNL <- as.matrix(CNL)

    LengthLabels <- .acl_fix_len_labels(len_label, border = .acl_len_borders(model_result, length(len_label)))

    CNL_long <- .acl_matrix_long(CNL, c("LengthGroup", "Year", "CNL"))
    CNL_long$Year <- Year[as.numeric(CNL_long$Year)]
    CNL_long$LengthGroup <- factor(LengthLabels[as.numeric(CNL_long$LengthGroup)],
                                   levels = LengthLabels)
    CNL_long$extrapolated <- predicted(CNL_long$Year)

    if (!se) {
      p <- ggplot2::ggplot(CNL_long, ggplot2::aes(x = Year, y = CNL)) +
        ggplot2::geom_line(linewidth = line_size, color = line_color, linetype = line_type) +
        ggplot2::facet_wrap(~LengthGroup, ncol = facet_ncol, scales = .acl_facet_scales(facet_scales))
      data_out <- CNL_long
    } else {
      ss_cnl <- quantity$se
      ss_cnl <- as.data.frame(ss_cnl)
      ci <- data.frame(
        LengthGroup = factor(rep(LengthLabels, times = ncol(CNL)), levels = LengthLabels),
        Year        = rep(Year, each = nrow(CNL)),
        estimate    = ss_cnl[, "Estimate"],
        lower       = .acl_interval(ss_cnl[, "Estimate"], ss_cnl[, "Std. Error"], interval)$lower,
        upper       = .acl_interval(ss_cnl[, "Estimate"], ss_cnl[, "Std. Error"], interval)$upper
      )
      ci$extrapolated <- predicted(ci$Year)
      p <- ggplot2::ggplot(ci, ggplot2::aes(x = Year, y = estimate)) +
        ggplot2::geom_line(linewidth = line_size, color = line_color, linetype = line_type) +
        ggplot2::geom_ribbon(ggplot2::aes(ymin = lower, ymax = upper), fill = se_color, alpha = se_alpha) +
        ggplot2::facet_wrap(~LengthGroup, ncol = facet_ncol, scales = .acl_facet_scales(facet_scales))
      data_out <- ci
    }
  }

  title_key <- if (se) paste0(type, "_se") else type
  p <- p + ggplot2::labs(x = if (!is.null(xlab)) xlab else .acl_lab("x", "year"),
                         y = if (!is.null(ylab)) ylab else .acl_lab("y", "catch"),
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
