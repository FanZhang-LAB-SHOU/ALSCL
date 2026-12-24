#' @title Plot the fishing mortality rate from an ACL or ALSCL model
#'
#' @description Plots the estimated fishing mortality rate (F) of a fit over
#' time steps, ages or length-bin midpoints, with optional confidence
#' intervals. F is an instantaneous rate per time step, per year for annual
#' fits and per quarter for quarterly fits, and the default y-axis label
#' states this time basis. ACL estimates F by age and time step. ALSCL
#' estimates F by length bin and time step (FL), and its F at age (FA) is the
#' negative log of the proportion of an age class that survives the time
#' step, minus natural mortality. If natural mortality varies with length,
#' use its mean weighted by the numbers of fish of that age at each length
#' at the start of the time step. FA is a summary; the model applies FL.
#' With natural mortality that varies with length, FA can be negative (see
#' [extract_estimates()]).
#' For ALSCL F at age (\code{type = "age"}), the plot without intervals shows
#' every age, including the plus group, and every time step; with
#' \code{se = TRUE} it shows the ages before the plus group and the time
#' steps before the last, for which the model reports standard errors. Other
#' plots of F, among them every plot of an ACL fit, show the same groups and
#' time steps with and without intervals. No later survey observation
#' informs F in the last time step, nor in any time step from the last one
#' with a survey observation on. With freely estimated F deviations (the
#' default map), F in these time steps is predicted by the F process; a map
#' that ties or fixes the deviations changes this (see
#' [extract_estimates()]). The plot draws these time steps with dashed
#' lines, with an open point at each of them when the x axis is time
#' (\code{type = "year"}), and says so in a caption, and the data returned
#' with return_data = TRUE mark them in the column extrapolated.
#'
#' @param model_result A list from \code{run_acl} or \code{run_alscl}.
#' @param line_size Numeric or NULL. NULL inherits the global line_size setting
#'   (1 under the default style, 1.5 under classic). While that setting keeps
#'   the value of the style, facets of more than
#'   four panels draw thinner lines.
#' @param line_color Character or NULL. NULL inherits the global F_color
#'   setting, or line_color when that is NULL.
#' @param line_type Character. Line type. Default is "solid".
#' @param se Logical. Draw 95% confidence intervals. Default FALSE.
#' @param se_color Character or NULL. Color of the interval. NULL takes the
#'   color of the line, or the global se_color when it was set to a color
#'   other than the band color of the palette.
#' @param se_alpha Numeric or NULL. Transparency of the interval ribbon. NULL
#'   inherits the global se_alpha setting (0.3 under the default style, 0.2
#'   under classic). Error bars are opaque unless se_alpha is given.
#' @param se_type Character. "ribbon" or "errorbar". Default is "ribbon".
#'   Letter case does not matter.
#' @param interval Character or NULL. The 95% interval drawn when \code{se = TRUE}.
#'   \code{"lognormal"} is \code{exp(log(estimate) +/- 1.96 * SE / estimate)} and
#'   stays above zero (an estimate of exactly zero keeps the Wald upper bound
#'   with the lower bound at zero). \code{"wald"} is \code{estimate +/- 1.96 * SE} and can
#'   fall below zero. NULL inherits the global \code{interval} setting (default
#'   "lognormal"). Point estimates are the same for both. A negative estimate,
#'   which can occur for ALSCL F at age because it is derived as total
#'   mortality minus natural mortality, keeps the Wald bounds.
#'   Letter case does not matter.
#' @param facet_ncol Integer or NULL. Number of columns of panels. NULL chooses
#'   it from the number of panels, for example 5 columns for 15 panels and 6
#'   for 23.
#' @param facet_scales Character. Facet scales: "fixed", "free_x", "free_y" or
#'   "free" (default). Letter case does not matter.
#' @param type Character. Which dimension of F runs along the x axis: "year"
#'   (one panel per age class or length bin), "age" (one panel per time step)
#'   or "length" (for ALSCL one panel per time step, with the length-bin
#'   midpoints of \code{model_result$len_mid} on the x axis; for ACL an old
#'   name of "age", accepted with a warning). Default is "year". Time-step panels are
#'   labelled "Year 2000", or "2000 Q2" for quarterly fits.
#'   Letter case does not matter.
#' @param return_data Logical. TRUE returns the plotted data with the plot.
#'   Default FALSE.
#' @param x_breaks Numeric vector or NULL. Custom x-axis breaks, for example
#'   \code{seq(2000, 2020, by = 5)} on a time axis. NULL inherits the global
#'   x_breaks setting on an axis of the kind its values fit: a time axis
#'   when at least one of them lies on the axis, an age or length axis when
#'   those on the axis span at least half of it (see [acl_theme_set()]);
#'   otherwise the breaks are chosen automatically. The expansion of the axis
#'   follows the global x_expand setting.
#' @param title Character, FALSE or NULL. NULL (default) draws the default
#'   title, FALSE (or NA or "") draws no title, and a character string is
#'   drawn as the title. The default titles and the show_title setting are
#'   described in \code{\link{acl_theme_set}()}.
#' @param xlab Character or NULL. Custom x-axis label; NULL inherits the global
#'   year, age or length label. Results saved without the ages are plotted
#'   against group positions, and their age axis is labelled "Age bin" unless
#'   a label is set.
#' @param ylab Character or NULL. Custom y-axis label; NULL inherits global ylab$F.
#'   The default label gains the time basis of the fit, for example
#'   "Fishing mortality rate (per year)".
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
#' @param title_hjust Numeric or NULL. Horizontal alignment of the title, 0
#'   for left, 0.5 for centered and 1 for right; NULL uses the global setting.
#' @param base_theme A ggplot2 theme object, a supported theme name such as
#'   "bw" or "theme_bw", or NULL to use the global theme. Non-grid layout
#'   settings in theme objects are retained; typography follows the global
#'   settings and the explicit typography arguments. Grid lines follow the
#'   global grid setting for every base theme. Letter case does not matter in
#'   theme names.
#'
#' @details A group or panel with only one estimate is drawn as a point.
#'   When intervals are requested, its ribbon is replaced by an error bar.
#'   The point uses the global point_size setting and the estimate's line color.
#' @details Age axes and age panels use the fitted ages in \code{model_result$age}.
#'   The oldest age class of an ACL fit is a plus group and is marked with a
#'   plus sign, for example "Age 15+" or the tick label "15+". ALSCL F at age
#'   includes the plus group when it is drawn without intervals. With \code{return_data = TRUE} and \code{type = "age"}, the
#'   data keep the group position in \code{AgeGroup} and add the fitted age in
#'   \code{Age}.
#' @details When F is shared across groups (\code{F_structure = "year"}), every
#'   group has the same series. \code{type = "year"} then draws one panel
#'   labelled "All age classes" (ACL) or "All length bins" (ALSCL) instead of
#'   one identical panel per group. The returned
#'   data still hold every group.
#' @details With the global y_zero setting (TRUE under the default style) the
#'   y axis of every panel includes zero; it starts at zero unless the panel
#'   holds negative values, such as negative ALSCL F at age.
#' @return A ggplot object, or a list with plot and data if return_data = TRUE.
#' @details Matrix positions are matched to the time steps and groups of the
#'   fit; row and column names of the matrices do not replace these
#'   coordinates. Intervals need one finite estimate and one finite
#'   nonnegative standard error per plotted cell, so use se = FALSE for a fit
#'   saved with [save_assessment()] without a complete table of standard
#'   errors.
#'
#' @examples
#' \donttest{
#' fit <- run_acl(YTF_example, silent = TRUE)
#'
#' # Fishing mortality rate over time, one panel per age
#' plot_fishing_mortality(fit)
#'
#' # Fishing mortality rate at age, one panel per year
#' plot_fishing_mortality(fit, type = "age")
#' }
#' @export
plot_fishing_mortality <- function(model_result, line_size = NULL, line_color = NULL, line_type = "solid", facet_ncol = NULL,
                                   facet_scales = "free", se = FALSE, se_color = NULL, se_alpha = NULL, se_type = "ribbon",
                                   type = c("year", "age", "length"), return_data = FALSE,
                                   x_breaks = NULL, title = NULL, xlab = NULL, ylab = NULL,
                                   font_family = NULL, title_size = NULL, base_theme = NULL,
                                   axis_title_size = NULL, axis_text_size = NULL,
                                   strip_text_size = NULL, legend_text_size = NULL,
                                   title_hjust = NULL, interval = NULL) {
  # NULL inherits the global palette.
  if (is.null(line_size)) line_size <- .acl_auto_size()
  colors <- .acl_quantity_colors("F", line_color, se_color)
  line_color <- colors$line
  se_color <- colors$se
  # Error bars are thin lines: draw them opaque unless the call sets se_alpha.
  errorbar_alpha <- if (is.null(se_alpha)) 1 else se_alpha
  if (is.null(se_alpha)) se_alpha <- acl_theme("se_alpha")


  type <- .acl_match_choice(type, partial = TRUE)
  se_type <- .acl_match_choice(se_type, c("ribbon", "errorbar"), "se_type", partial = TRUE)
  .acl_check_flag(se, "se")
  interval <- .acl_interval_type(interval)
  time_step <- model_result$growth_step

  # Detect model type: ACL has report$F, ALSCL has report$FL
  is_alscl <- is.null(model_result[["report"]][["F"]]) && !is.null(model_result[["report"]][["FL"]])
  if (!is_alscl && type == "length") {
    warning("ACL has no length-specific F; type = 'length' is a legacy alias for 'age'.",
            call. = FALSE)
    type <- "age"
  }

  Year <- .acl_plot_year(model_result)
  # Plot coordinates come from matrix positions, not optional row/column names.
  checked_matrix <- function(name, periods) {
    value <- model_result$report[[name]]
    if (!is.matrix(value) || !is.numeric(value) || !nrow(value) ||
        ncol(value) != periods || !length(value) || any(!is.finite(value)))
      stop("report$", name, " must be a finite numeric group-by-time matrix with ",
           periods, " time columns.", call. = FALSE)
    dimnames(value) <- NULL
    value
  }

  # Retain the existing theme-object interface and also accept the theme names
  # used by the other plot functions. Resolve typography through the shared layer.
  theme_object <- inherits(base_theme, "theme")
  if (!is.null(base_theme) && !theme_object &&
      (!is.character(base_theme) || length(base_theme) != 1L ||
       is.na(base_theme) || !nzchar(base_theme)))
    stop("base_theme must be a ggplot2 theme object, a theme name, or NULL.", call. = FALSE)
  # A theme object keeps its panel and legend: the panel colors of the style
  # belong to theme_bw, so the style layer is built on another base theme.
  common_theme <- .acl_base_theme(font_family = font_family, title_size = title_size,
    axis_title_size = axis_title_size, axis_text_size = axis_text_size,
    strip_text_size = strip_text_size, legend_text_size = legend_text_size,
    base_theme = if (theme_object) "minimal" else base_theme, title_hjust = title_hjust,
    quantity = "F")
  current_theme <- if (theme_object) list(base_theme, common_theme[[2L]]) else common_theme
  if (theme_object && !is.null(base_theme$legend.position))
    current_theme <- c(current_theme, list(ggplot2::theme(legend.position = base_theme$legend.position)))
  if (theme_object) {
    text_elements <- names(base_theme)[vapply(base_theme, inherits, logical(1), "element_text")]
    family <- if (is.null(font_family)) acl_theme("font_family") else font_family
    if (length(text_elements)) current_theme <- c(current_theme, list(do.call(ggplot2::theme,
      stats::setNames(lapply(text_elements, function(x) ggplot2::element_text(family = family)),
                      text_elements))))
  }
  # The grid of the style replaces the grid of a supplied theme object.
  grid <- .acl_grid_elements()
  for (nm in c("panel.grid.major.x", "panel.grid.major.y", "panel.grid.minor.x", "panel.grid.minor.y"))
    if (is.null(grid[[nm]])) grid[[nm]] <- grid[[sub("\\.[xy]$", "", nm)]]
  current_theme <- c(current_theme, list(do.call(ggplot2::theme,
    c(list(panel.grid.major = ggplot2::element_blank(), panel.grid.minor = ggplot2::element_blank()),
      grid[c("panel.grid.major.x", "panel.grid.major.y", "panel.grid.minor.x", "panel.grid.minor.y")]))))

  # One panel is enough when F is shared across groups (F_structure = "year"):
  # every row of the reported matrix then holds the same time series.
  shared_rows <- function(value) {
    identical(model_result$F_structure, "year") && nrow(value) > 1L &&
      isTRUE(all.equal(value, matrix(value[1L, ], nrow(value), ncol(value), byrow = TRUE),
                       tolerance = 1e-10))
  }
  one_shared_panel <- function(data, group) {
    data <- data[data[[group]] == levels(data[[group]])[1L], , drop = FALSE]
    data[[group]] <- factor(if (is_alscl) "All length bins" else "All age classes")
    data
  }
  # Estimate line, optional interval and facets. The returned data keep
  # every group; plot_data may hold the single shared series.
  draw <- function(plot_data, x, y, facet) {
    p <- ggplot2::ggplot(plot_data, ggplot2::aes(x = !!as.name(x), y = !!as.name(y))) +
      ggplot2::geom_line(linewidth = line_size, color = line_color, linetype = line_type)
    if (se) p <- p + if (se_type == "ribbon")
      ggplot2::geom_ribbon(ggplot2::aes(ymin = lower, ymax = upper), fill = se_color, alpha = se_alpha) else
      ggplot2::geom_errorbar(ggplot2::aes(ymin = lower, ymax = upper), color = se_color,
                             alpha = errorbar_alpha, width = .acl_cap_width(plot_data[[x]]))
    p + ggplot2::facet_wrap(facet, ncol = facet_ncol, scales = .acl_facet_scales(facet_scales))
  }
  interval_table <- function(name, n) {
    ss <- .acl_plot_estimates(model_result, name, n)
    bounds <- .acl_interval(ss[, "Estimate"], ss[, "Std. Error"], interval)
    list(estimate = ss[, "Estimate"], lower = bounds$lower, upper = bounds$upper)
  }
  # F from the last time step with a survey observation on is predicted.
  predicted <- function(times) .acl_predicted_F_times(model_result, times)
  ages <- NULL       # fitted ages on a numeric age axis
  plus_age <- NULL   # age of the plus group when the axis includes it

  # ===================================================================
  # ALSCL model: FL (L x Y) and FA ((A-1) x (Y-1) reported; completed to A x Y)
  # ===================================================================
  if (is_alscl) {

    if (type == "year" || type == "length") {
      # --- F at length, faceted by length bin or year ---
      FL <- checked_matrix("FL", length(Year))
      len_label <- model_result[["len_label"]]
      if (is.null(len_label)) len_label <- paste0("L", seq_len(nrow(FL)))
      if (length(len_label) != nrow(FL) || anyNA(len_label) ||
          any(!nzchar(as.character(len_label))) || anyDuplicated(len_label))
        stop("model_result$len_label must give each of the ", nrow(FL), " length bins its own label; ",
             "use the len_label that run_acl() or run_alscl() stored in the fit.", call. = FALSE)

      if (type == "length") {
        len_mid <- model_result[["len_mid"]]
        if (!is.numeric(len_mid) || !is.null(dim(len_mid)) || length(len_mid) != nrow(FL) || any(!is.finite(len_mid))) {
          stop("model_result$len_mid must give a finite midpoint for each of the ", nrow(FL), " length bins ",
               "to draw F against length (type = \"length\"); use the len_mid that run_alscl() stored in ",
               "the fit.", call. = FALSE)
        }
      }

      GroupLabels <- .acl_fix_len_labels(len_label, border = .acl_len_borders(model_result, length(len_label)))
      GroupLabels <- factor(GroupLabels, levels = GroupLabels)

      if (!se) {
        FL_long <- .acl_matrix_long(FL, c("Group", "YearIdx", "F"))
        FL_long$Year <- Year[FL_long$YearIdx]
        FL_long$Period <- .acl_period_factor(FL_long$Year, Year, time_step)
        if (type == "length") FL_long$Length <- len_mid[FL_long$Group]
        FL_long$Group <- GroupLabels[FL_long$Group]
        data_out <- FL_long
      } else {
        ss_fl <- interval_table("FL", length(FL))

        ci <- data.frame(
          Group    = rep(GroupLabels, times = ncol(FL)),
          Year     = rep(Year, each = nrow(FL)),
          estimate = ss_fl$estimate,
          lower    = ss_fl$lower,
          upper    = ss_fl$upper
        )
        if (type == "length") ci$Length <- rep(len_mid, times = ncol(FL))
        ci$Period <- .acl_period_factor(ci$Year, Year, time_step)
        data_out <- ci
      }
      data_out$extrapolated <- predicted(data_out$Year)
      plot_data <- if (type == "year" && shared_rows(FL)) one_shared_panel(data_out, "Group") else data_out
      x_name <- if (type == "length") "Length" else "Year"
      p <- draw(plot_data, x_name, if (se) "estimate" else "F",
                if (type == "length") ~Period else ~Group)

    } else if (type == "age") {
      # --- Emergent F at age (FA), faceted by year ---
      # Without intervals, show every age (with the plus group) and every
      # period. Standard errors exist only for the cells the model reports
      # (ages before the plus group, periods before the last), so the plot
      # with intervals covers those cells.
      completed <- if (se) NULL else .acl_F_at_age(model_result)
      fa_full <- isTRUE(completed$complete) && ncol(completed$FA) == length(Year)
      FA <- if (fa_full) completed$FA else checked_matrix("FA", length(Year) - 1L)
      fa_years <- if (fa_full) Year else head(Year, -1L)
      ages <- .acl_fitted_ages(model_result, nrow(FA), plus_group = fa_full)

      if (!se) {
        FA_long <- .acl_matrix_long(FA, c("AgeGroup", "YearIdx", "F"))
        FA_long$Year <- fa_years[FA_long$YearIdx]
        FA_long$Period <- .acl_period_factor(FA_long$Year, fa_years, time_step)
        data_out <- FA_long
      } else {
        ss_fa <- interval_table("FA", length(FA))

        ci <- data.frame(
          AgeGroup = rep(seq_len(nrow(FA)), times = ncol(FA)),
          Year     = rep(fa_years, each = nrow(FA)),
          estimate = ss_fa$estimate,
          lower    = ss_fa$lower,
          upper    = ss_fa$upper
        )
        ci$AgeGroup <- as.numeric(ci$AgeGroup)
        ci$Period <- .acl_period_factor(ci$Year, step = time_step)
        data_out <- ci
      }
      if (!is.null(ages)) data_out$Age <- ages[data_out$AgeGroup]
      data_out$extrapolated <- predicted(data_out$Year)
      if (fa_full && !is.null(ages)) plus_age <- ages[length(ages)]
      x_name <- if (is.null(ages)) "AgeGroup" else "Age"
      p <- draw(data_out, x_name, if (se) "estimate" else "F", ~Period)
    }

  # ===================================================================
  # ACL model: F (A x Y)
  # ===================================================================
  } else {

    Fmat <- checked_matrix("F", length(Year))

    if (type == "year") {
      age_labels <- .acl_age_labels(model_result, nrow(Fmat))
      AgeGroup <- factor(age_labels, levels = age_labels)

      if (!se) {
        F_long <- .acl_matrix_long(Fmat, c("AgeGroup", "Year", "F"))
        F_long$Year <- Year[as.numeric(F_long$Year)]
        F_long$Period <- .acl_period_factor(F_long$Year, Year, time_step)
        F_long$AgeGroup <- AgeGroup[as.numeric(F_long$AgeGroup)]
        data_out <- F_long
      } else {
        ss_f <- interval_table("F", length(Fmat))

        ci <- data.frame(
          AgeGroup = rep(AgeGroup, times = ncol(Fmat)),
          Year     = rep(Year, each = nrow(Fmat)),
          estimate = ss_f$estimate,
          lower    = ss_f$lower,
          upper    = ss_f$upper
        )
        data_out <- ci
      }
      data_out$extrapolated <- predicted(data_out$Year)
      plot_data <- if (shared_rows(Fmat)) one_shared_panel(data_out, "AgeGroup") else data_out
      x_name <- "Year"
      p <- draw(plot_data, x_name, if (se) "estimate" else "F", ~AgeGroup)

    } else {
      # type == "age" for ACL: faceted by year. The last age is the plus group.
      ages <- .acl_fitted_ages(model_result, nrow(Fmat))
      if (!is.null(ages)) plus_age <- ages[length(ages)]

      if (!se) {
        F_long <- .acl_matrix_long(Fmat, c("AgeGroup", "Year", "F"))
        F_long$Year <- Year[as.numeric(F_long$Year)]
        F_long$Period <- .acl_period_factor(F_long$Year, Year, time_step)
        data_out <- F_long
      } else {
        ss_f <- interval_table("F", length(Fmat))

        ci <- data.frame(
          AgeGroup = rep(seq_len(nrow(Fmat)), times = ncol(Fmat)),
          Year     = rep(Year, each = nrow(Fmat)),
          estimate = ss_f$estimate,
          lower    = ss_f$lower,
          upper    = ss_f$upper
        )
        ci$AgeGroup <- as.numeric(ci$AgeGroup)
        ci$Period <- .acl_period_factor(ci$Year, step = time_step)
        data_out <- ci
      }
      if (!is.null(ages)) data_out$Age <- ages[data_out$AgeGroup]
      data_out$extrapolated <- predicted(data_out$Year)
      x_name <- if (is.null(ages)) "AgeGroup" else "Age"
      p <- draw(data_out, x_name, if (se) "estimate" else "F", ~Period)
    }
  }

  # ===== Apply labels and theme =====
  title_key <- paste0("F_", type, if (se) "_se" else "")
  axis_label <- .acl_lab("x", type)
  # Without age metadata the coordinates are positions, not ages.
  if (type == "age" && is.null(ages) && identical(axis_label, .acl_defaults$xlab$age))
    axis_label <- "Age bin"
  p <- p +
    ggplot2::labs(
      title = .acl_plot_title(title, title_key),
      x     = if (!is.null(xlab)) xlab else axis_label,
      y     = if (!is.null(ylab)) ylab else .acl_F_label(.acl_rate_basis(model_result))
    ) +
    .acl_scale_x(x_breaks, n_breaks = 5, values = p$data[[x_name]],
      # One panel per time step: .acl_tidy_axes() spaces the age labels for
      # the width of the panels.
      auto_breaks = if (is.null(ages)) NULL else .acl_age_breaks(ages),
      labels = if (is.null(ages)) ggplot2::waiver() else .acl_age_axis_labels(plus_age, ages),
      check_overlap = !is.null(ages), time = x_name == "Year",
      axis = if (x_name == "Year") "time" else if (x_name == "Length") "length" else "age") +
    .acl_y_zero() + current_theme

  groups <- if (type == "year")
    if (is_alscl) "Group" else "AgeGroup" else "Period"
  p <- .acl_show_singletons(p, groups)
  p <- .acl_mark_predicted(p, "Year", if (type == "year") groups else character(), mark_points = "top")

  p <- .acl_tidy_axes(p)
  if (return_data) {
    return(list(plot = p, data = data_out))
  } else {
    return(p)
  }
}
