# Keep the observed runs separate when plotting sparse survey indices or residuals.
# Returned data include only finite values; the complete table remains available
# to callers through return_data and preserves the missing-observation mask.
.acl_observed_plot_runs <- function(data, facet, x, y) {
  data <- data[order(data[[facet]], data[[x]]), , drop = FALSE]
  observed <- is.finite(data[[y]])
  data$survey_run <- cumsum(!duplicated(data[[facet]]) | !observed)
  data <- data[observed, , drop = FALSE]
  data$run_size <- tabulate(data$survey_run)[data$survey_run]
  data
}

utils::globalVariables("survey_run")

#' Plot fitted and observed survey indices over time or across lengths
#'
#' Plots the observed survey index of a fit together with the fitted index,
#' over time for each length bin or across lengths for each time step, to
#' show how well the model reproduces the data. The fitted index is the
#' predicted log survey index (report$Elog_index); with exp_transform = TRUE
#' both are shown on the original scale, where the fitted values are
#' lognormal medians.
#' With \code{facet_by = "length"} each panel is a length bin with time on the
#' x axis, the fitted index is a line and the observations are points. With
#' \code{facet_by = "year"} each panel is a time step with length on the x
#' axis, and the fitted and the observed index are both lines (an isolated
#' observation is a point).
#'
#' @param model_result A fit from \code{run_acl} or \code{run_alscl}, with
#'   report$Elog_index, the stored observations and the time steps and length
#'   bins.
#' @param line_size Numeric or NULL. Line width for facet_by = "length"; NULL
#'   inherits the global line_size setting.
#' @param line_color Character or NULL. NULL inherits the global line_color setting.
#' @param line_type Character. Line type for facet_by = "length" plot. Default is "solid".
#' @param line_size1 Numeric or NULL. Width of the fitted line for
#'   facet_by = "year"; NULL uses 1.2 times the global line_size (1.2 under
#'   the default style).
#'   While the global line_size keeps the value of the style, the NULL
#'   widths of line_size, line_size1 and line_size2 are thinner in plots of
#'   more than four panels, two thirds for 5 to 12 panels and half for more
#'   (0.6 and 0.33 with 20 panels).
#' @param line_color1 Character or NULL. NULL inherits the global line_color setting.
#' @param line_type1 Character. Line type of the fitted line. Default is "solid".
#' @param line_alpha1 Numeric. Transparency (alpha, between 0 and 1) of the
#'   fitted line. Default is 1.
#' @param line_size2 Numeric or NULL. Width of the observed line for
#'   facet_by = "year"; NULL uses two thirds of the global line_size (0.67
#'   under the default style).
#' @param line_color2 Character or NULL. NULL inherits the global observed_color setting.
#' @param line_type2 Character. Line type of the observed line. Default is "solid".
#' @param line_alpha2 Numeric. Transparency (alpha, between 0 and 1) of the
#'   observed line. Default is 0.6.
#' @param point_color Character or NULL. NULL inherits the global observed_color setting.
#' @param point_size Numeric or NULL. Point size for observations, including isolated points in year facets; NULL inherits the global point_size setting (default 2.5).
#' @param point_shape Numeric. Shape of the points. Default is 16, a filled
#'   circle; 1 is an open circle, 15 a square and 17 a triangle.
#' @param facet_ncol Integer or NULL. Number of columns of panels. NULL chooses
#'   it from the number of panels, for example 5 columns for 15 panels and 6
#'   for 23.
#' @param facet_scales Character. Facet scales: "fixed", "free_x", "free_y" or
#'   "free" (default). Letter case does not matter.
#' @param facet_by Character. "length" (default) draws one panel per length bin
#'   with time on the x axis; "year" draws one panel per time step with length
#'   on the x axis.
#'   Letter case does not matter.
#' @param exp_transform Logical. TRUE exponentiates the logged observations and
#'   fitted values to the original survey-index scale; fitted curves represent
#'   conditional medians. FALSE keeps the log scale.
#' @param return_data Logical. TRUE returns the plotted data with the plot.
#'   Default FALSE.
#' @param ... The deprecated argument name type, accepted with a warning.
#'
#' @param title Character, FALSE or NULL. NULL (default) draws the default
#'   title, FALSE (or NA or "") draws no title, and a character string is
#'   drawn as the title. The default titles and the show_title setting are
#'   described in \code{\link{acl_theme_set}()}.
#' @param xlab Character or NULL. Custom x-axis label; NULL uses the global
#'   setting.
#' @param ylab Character or NULL. Custom y-axis label, used verbatim. NULL uses
#'   Survey index on the original scale and Log survey index on the natural-log
#'   scale. A global survey label replaces Survey index and gains a Log prefix
#'   on the log scale; when the survey label is unset, a customized global
#'   abundance label is used. An explicit ylab takes priority.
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
#' @param x_breaks Numeric vector or NULL. Custom x-axis breaks, time steps with facet_by = "length", for example \code{seq(2000, 2020, by = 5)}, and lengths with facet_by = "year", for example \code{seq(10, 50, by = 10)}.
#'   NULL inherits the global x_breaks setting on the time axis when at least
#'   one of its values lies on the axis, and on the length axis when its
#'   values on the axis span at least half of it (see [acl_theme_set()]);
#'   otherwise the breaks are chosen automatically.
#'   The
#'   automatic number of breaks decreases as the number of facet columns
#'   increases, and tick labels that would overprint are omitted.
#' @param base_theme Character or NULL. Base ggplot2 theme name, for example
#'   "theme_bw"; NULL uses the global setting. Letter case does not matter.
#' @param title_hjust Numeric or NULL. Horizontal alignment of the title, 0
#'   for left, 0.5 for centered and 1 for right; NULL uses the global setting.
#' @return A ggplot object, or a list with plot, data1 (the fitted values)
#'   and data2 (the observations) when return_data = TRUE.
#' @details The predicted and observed matrices are matched by position to the
#'   time steps and length bins of the fit; their row and column names are
#'   not used. Missing
#'   and zero observations leave gaps. An isolated observation is drawn as a point.
#'   A legend below the panels names the observed and the fitted series, with
#'   the widths and transparencies of their lines. With \code{facet_by = "year"}
#'   its key for the observed series is a line when observations of adjacent
#'   bins are joined, a point when an observation is isolated, and both when
#'   the plot has both; the key keeps the observed series also when every
#'   observation is isolated. With \code{facet_by = "length"} the first length
#'   bin has no lower bound and the last has no upper bound, and their panel
#'   labels give the border they share with the next bin, for example "Length
#'   bin <17.5", read from \code{model_result$len_border} (a fit without it
#'   keeps the labels of its length bins). Dimensions and metadata must agree;
#'   predictions must be finite, including after an exponential transformation.
#'
#' @examples
#' \donttest{
#' fit <- run_acl(YTF_example, silent = TRUE)
#'
#' # Observed and fitted log survey index over time, one panel per length bin
#' plot_CatL(fit, facet_by = "length")
#'
#' # Observed and fitted survey index across lengths, one panel per year, on
#' # the original scale of the index
#' plot_CatL(fit, facet_by = "year", exp_transform = TRUE)
#' }
#' @export

plot_CatL <- function(model_result, point_size = NULL, point_color = NULL, point_shape = 16,
                      line_size = NULL, line_color = NULL, line_type = "solid",
                      line_size1 = NULL, line_color1 = NULL, line_type1 = "solid", line_alpha1 = 1,
                      line_size2 = NULL, line_color2 = NULL, line_type2 = "solid", line_alpha2 = 0.6,
                      facet_ncol = NULL, facet_scales = "free", facet_by = c("length", "year"),
                      exp_transform = FALSE, return_data = FALSE,
                      title = NULL, xlab = NULL, ylab = NULL, font_family = NULL,
                      title_size = NULL, axis_title_size = NULL, axis_text_size = NULL,
                      strip_text_size = NULL, legend_text_size = NULL, x_breaks = NULL, base_theme = NULL, title_hjust = NULL, ...) {
  renamed <- .acl_renamed(list(...), "plot_CatL")
  if (missing(facet_by) && !is.null(renamed$facet_by)) facet_by <- renamed$facet_by
  facet_by <- .acl_match_choice(facet_by, partial = TRUE)
  # NULL inherits the global palette.
  if (is.null(point_size)) point_size <- acl_theme("point_size")
  if (is.null(line_size)) line_size <- .acl_auto_size()
  if (is.null(line_size1)) line_size1 <- 1.2 * .acl_auto_size()
  if (is.null(line_size2)) line_size2 <- (2 / 3) * .acl_auto_size()
  if (is.null(line_color)) line_color <- acl_theme("line_color")
  if (is.null(point_color)) point_color <- acl_theme("observed_color")
  if (is.null(line_color1)) line_color1 <- acl_theme("line_color")
  if (is.null(line_color2)) line_color2 <- acl_theme("observed_color")



  .acl_check_flag(exp_transform, "exp_transform")
  if (is.null(ylab)) ylab <- .acl_survey_label(log = !exp_transform)
  Elog_index <- model_result$report$Elog_index
  if (is.data.frame(Elog_index)) Elog_index <- as.matrix(Elog_index)
  logN_at_len <- .acl_observed_log(model_result)
  if (!is.matrix(Elog_index) || !is.numeric(Elog_index) || !length(Elog_index) ||
      !identical(dim(Elog_index), dim(logN_at_len)))
    stop("Observed and predicted log abundance must be numeric matrices with matching dimensions.", call. = FALSE)
  if (any(!is.finite(Elog_index)))
    stop("Predicted log abundance must contain finite values.", call. = FALSE)
  Year <- .acl_plot_year(model_result, ncol(Elog_index))
  # Optional row/column names are not indices or replacement coordinates.
  dimnames(Elog_index) <- dimnames(logN_at_len) <- NULL
  transform_fn <- if (exp_transform) exp else identity
  Elog_index <- transform_fn(Elog_index)
  logN_at_len <- transform_fn(logN_at_len)
  if (any(!is.finite(Elog_index)) || any(is.infinite(logN_at_len)))
    stop("Exponential transformation produced nonfinite abundance; use exp_transform = FALSE.", call. = FALSE)

  if (facet_by == "length") {
    len_label <- model_result$len_label
    if (length(len_label) != nrow(Elog_index) || anyNA(len_label) ||
        any(!nzchar(as.character(len_label))) || anyDuplicated(len_label))
      stop("model_result$len_label must give each of the ", nrow(Elog_index), " length bins its own label; ",
           "use the len_label that run_acl() or run_alscl() stored in the fit.", call. = FALSE)
    len_levels <- .acl_fix_len_labels(len_label, border = .acl_len_borders(model_result, length(len_label)))
    long_data <- function(value) data.frame(
      LengthGroup = factor(rep(len_levels, ncol(value)), levels = len_levels),
      Year = rep(Year, each = nrow(value)), Count = as.numeric(value))
    Elog_index_long <- long_data(Elog_index)
    logN_at_len_long <- long_data(logN_at_len)

    # Plot Elog_index over the years using ggplot2
    # A legend names the observed points and the fitted line.
    series <- c("Observed", "Fitted")
    p <- ggplot2::ggplot() +
      ggplot2::geom_point(logN_at_len_long, mapping = ggplot2::aes(x = Year, y = Count, color = series[1L]),
                          na.rm = TRUE, size = point_size, shape = point_shape) +
      ggplot2::geom_line(Elog_index_long, mapping = ggplot2::aes(x = Year, y = Count, color = series[2L]),
                         linewidth = line_size, linetype = line_type) +
      .acl_series_legend(series, c(point_color, line_color), c("blank", line_type), c(point_shape, NA)) +
      ggplot2::facet_wrap(~LengthGroup, ncol = facet_ncol, scales = .acl_facet_scales(facet_scales)) +
      ggplot2::labs(x = if (!is.null(xlab)) xlab else .acl_lab("x", "year"), y = ylab, title = .acl_plot_title(title, "CatL_by_length")) +
      .acl_scale_x(x_breaks, n_breaks = .acl_facet_n_breaks(nrow(Elog_index), facet_ncol),
                   values = Year, time = TRUE) +
      .acl_base_theme(font_family, title_size, axis_title_size, axis_text_size, strip_text_size, legend_text_size, base_theme = base_theme, title_hjust = title_hjust) +
      .acl_series_theme()

    p <- .acl_tidy_axes(p)
    # A key long enough for the line type of the fitted line.
    p <- .acl_dashed_key(p, line_type, guides = "colour")
    if (return_data) {
      return(list(plot = p, data1 = Elog_index_long,data2=logN_at_len_long))
    } else {
      return(p)
    }
  }

  if (facet_by == "year") {
    len_mid <- model_result$len_mid
    year <- Year
    if (!is.numeric(len_mid) || length(len_mid) != nrow(Elog_index) ||
        any(!is.finite(len_mid)) || any(diff(len_mid) <= 0))
      stop("Length midpoints must match matrix rows and be finite and increasing.", call. = FALSE)

    # Use the time labels directly. Parsing numeric column names back to
    # doubles can change the last digits of monthly times such as 2000 + 1/12.
    year_levels <- .acl_time_labels(year, step = model_result$growth_step)
    df1 <- as.data.frame(Elog_index)
    colnames(df1) <- year_levels
    df1$len_mid <- len_mid

    df2 <- as.data.frame(logN_at_len)
    colnames(df2) <- year_levels
    df2$len_mid <- len_mid

    # Reshape the data from wide to long format
    df_long1 <- tidyr::pivot_longer(df1, -len_mid, names_to = "year", values_to = "Abundance")

    df_long1$year <- factor(df_long1$year, levels = year_levels)

    df_long2 <- tidyr::pivot_longer(df2, -len_mid, names_to = "year", values_to = "Abundance")

    df_long2$year <- factor(df_long2$year, levels = year_levels)

    runs <- .acl_observed_plot_runs(df_long2, "year", "len_mid", "Abundance")
    # A legend names the observed and the fitted lines, with their widths
    # and transparencies. An observation isolated by missing values is a
    # point of the observed series, so the key of the observed series shows
    # a line when some observations are connected, a point when some are
    # isolated, or both.
    series <- c("Observed", "Fitted")
    connected <- any(runs$run_size > 1L)
    isolated <- any(runs$run_size == 1L)

    p <- ggplot2::ggplot() +
      ggplot2::geom_line(data = runs[runs$run_size > 1L, , drop = FALSE],
        mapping = ggplot2::aes(x = len_mid, y = Abundance, group = survey_run, color = series[1L]),
        linewidth = line_size2, linetype = line_type2, alpha = line_alpha2) +
      ggplot2::geom_line(data = df_long1, mapping = ggplot2::aes(x = len_mid, y = Abundance, color = series[2L]),
                         linewidth = line_size1, linetype = line_type1, alpha = line_alpha1) +
      .acl_series_legend(series, c(line_color2, line_color1),
                         c(if (connected) line_type2 else "blank", line_type1),
                         c(if (isolated) point_shape else NA, NA),
                         linewidths = list(line_size2, line_size1), alphas = c(line_alpha2, line_alpha1),
                         panels = length(year)) +
      ggplot2::facet_wrap(~year, scales = .acl_facet_scales(facet_scales), ncol = facet_ncol) +
      ggplot2::labs(x = if (!is.null(xlab)) xlab else .acl_lab("x", "length"), y = ylab, title = .acl_plot_title(title, "CatL_by_year")) +
      .acl_scale_x(x_breaks, n_breaks = .acl_facet_n_breaks(length(year), facet_ncol, budget = 20),
                   values = len_mid, check_overlap = TRUE, axis = "length") +
      .acl_base_theme(font_family, title_size, axis_title_size, axis_text_size, strip_text_size, legend_text_size, base_theme = base_theme, title_hjust = title_hjust) +
      .acl_series_theme()


    if (isolated) {
      p <- p + ggplot2::geom_point(data = runs[runs$run_size == 1L, , drop = FALSE],
        mapping = ggplot2::aes(x = len_mid, y = Abundance, color = series[1L]), size = point_size,
        shape = point_shape, fill = line_color2, alpha = line_alpha2)
    }
    p <- .acl_tidy_axes(p)
    # Keys long enough for the line types of the observed and the fitted
    # lines, with the widths of the legend.
    p <- .acl_dashed_key(p, c(line_type2, line_type1), guides = "colour")
    if (return_data) {
      return(list(plot = p, data1 = df_long1, data2=df_long2))
    } else {
      return(p)
    }
  }
}
