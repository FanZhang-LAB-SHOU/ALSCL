#' @title Plot spawning stock biomass against recruitment
#'
#' @description Draws a scatter plot of the spawning stock biomass (SSB) of a
#' fit against the recruitment it produced. Recruitment in a time step is the
#' number of fish
#' at the youngest fitted age, so each SSB value is paired with the
#' recruitment that many years later.
#'
#' @param model_result A list from \code{run_acl} or \code{run_alscl}, or any
#'   list whose report element holds SSB and Rec.
#' @param age_at_recruitment Numeric or NULL. Recruitment age in years, used to
#'   pair SSB with later recruitment. NULL (default) uses the youngest fitted
#'   age, \code{model_result$age[1]}: 1 year for an annual fit with
#'   \code{rec.age = 1}, and one quarter for a quarterly fit with
#'   \code{rec.age = 0.25}. Results saved without age metadata use 1 year. A
#'   supplied value must be nonnegative and an exact multiple of the model's
#'   \code{growth_step}; 0 pairs SSB and recruitment in the same time step. If
#'   the youngest fitted age is not a whole number of time steps, the default
#'   uses the nearest whole number and reports it with a message. For a fit
#'   without \code{growth_step}, the time step is taken from \code{year}, or
#'   is 1 year when the fit records no time steps.
#' @param point_color Character or NULL. NULL inherits the global point_color setting.
#' @param point_size Numeric or NULL. NULL inherits the global point_size setting (default 2.5).
#' @param point_shape Numeric. Shape of the points, as in graphics::points().
#'   Default is 16, a filled circle.
#' @param return_data Logical. TRUE returns the plotted data with the plot.
#'   Default FALSE.
#'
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
#' @param x_breaks Numeric vector or NULL. Custom breaks of the SSB axis, in the unit of SSB.
#'   NULL chooses the breaks automatically; the global x_breaks setting, which
#'   serves time, age and length axes, is not used on the SSB axis. The labels
#'   of both axes have thousands separators ("28,000"), and the SSB axis gets
#'   fewer automatic breaks when neighbouring labels would be closer than the
#'   width of one digit at the size that \code{\link{acl_figure_size}()}
#'   recommends.
#' @param base_theme Character or NULL. Base ggplot2 theme name, for example
#'   "theme_bw"; NULL uses the global setting. Letter case does not matter.
#' @param title_hjust Numeric or NULL. Horizontal alignment of the title, 0
#'   for left, 0.5 for centered and 1 for right; NULL uses the global setting.
#' @details Recruitment after the last time step with a survey observation is
#'   a prediction (see [extract_estimates()]): the plot draws the points of
#'   such recruitment as open points, a caption says so, and the data
#'   returned with return_data = TRUE mark them in the column extrapolated.
#' @return A ggplot object (the scatter plot of SSB against recruitment), or a
#'   list with plot and data (the plotted values) when return_data = TRUE.
#'
#' @examples
#' \donttest{
#' fit <- run_acl(YTF_example, silent = TRUE)
#' plot_SSB_Rec(fit)
#' }
#' @export
plot_SSB_Rec <- function(model_result, age_at_recruitment = NULL,
                         point_size = NULL, point_color = NULL, point_shape = 16, return_data = FALSE, title = NULL, xlab = NULL, ylab = NULL, font_family = NULL, title_size = NULL, axis_title_size = NULL, axis_text_size = NULL, strip_text_size = NULL, legend_text_size = NULL, x_breaks = NULL, base_theme = NULL, title_hjust = NULL) {
  .acl_stop_if_failed(model_result, "model_result")
  # NULL inherits the global palette.
  if (is.null(point_size)) point_size <- acl_theme("point_size")
  if (is.null(point_color)) point_color <- acl_theme("point_color")



  # Extract the necessary data
  SSB_data <- model_result[["report"]][["SSB"]]
  Rec_data <- model_result[["report"]][["Rec"]]

  # Recruitment in a time step is the number at the youngest fitted age, so
  # the default lag is that age. Results without age metadata keep 1 year.
  default_age <- is.null(age_at_recruitment)
  if (default_age) {
    fitted_age <- model_result$age
    age_at_recruitment <- if (is.numeric(fitted_age) && length(fitted_age) &&
                              is.finite(fitted_age[1L]) && fitted_age[1L] >= 0) fitted_age[1L] else 1
  }
  if (!is.numeric(age_at_recruitment) || length(age_at_recruitment) != 1L ||
      !is.finite(age_at_recruitment) || age_at_recruitment < 0)
    stop("age_at_recruitment must be one finite, nonnegative number of years.", call. = FALSE)
  if (!is.numeric(SSB_data) || !is.numeric(Rec_data) || !length(SSB_data) ||
      length(SSB_data) != length(Rec_data))
    stop("SSB and recruitment must be numeric vectors of equal, nonzero length.", call. = FALSE)
  years <- model_result$year
  if (!is.null(years) && (!is.numeric(years) || length(years) != length(SSB_data) ||
                        any(!is.finite(years)) || any(diff(years) <= 0)))
    stop("Time metadata must contain one increasing, finite year per model time step.", call. = FALSE)
  growth_step <- model_result$growth_step
  if (is.null(growth_step))
    growth_step <- if (length(years) > 1L) diff(years)[1L] else 1
  if (!is.numeric(growth_step) || length(growth_step) != 1L ||
      !is.finite(growth_step) || growth_step <= 0)
    stop("growth_step must be one finite, positive number of years.", call. = FALSE)
  if (length(years) > 1L && any(abs(diff(years) - growth_step) > 1e-8 * max(1, growth_step)))
    stop("Time column spacing must equal growth_step to align SSB and recruitment.", call. = FALSE)
  lag <- age_at_recruitment / growth_step
  if (!is.finite(lag) || abs(lag - round(lag)) > 1e-8 * max(1, abs(lag))) {
    if (!default_age || !is.finite(lag))
      stop("age_at_recruitment must be an exact multiple of growth_step.", call. = FALSE)
    message("The youngest fitted age (", age_at_recruitment, " years) is not a whole number of ",
            "time steps of ", growth_step, " years. SSB is paired with recruitment ",
            round(lag), " time step(s) later; set age_at_recruitment to choose another lag.")
  }
  lag <- round(lag)
  if (lag >= length(SSB_data))
    stop("age_at_recruitment is too large compared to the time span of the data.", call. = FALSE)

  # Align calendar ages with model periods before indexing the two time series.
  source_periods <- seq_len(length(SSB_data) - lag)
  SSB_adjusted <- SSB_data[source_periods]
  Rec_adjusted <- Rec_data[source_periods + lag]

  # Create a data frame for ggplot
  plot_data <- data.frame(SSB = SSB_adjusted, Rec = Rec_adjusted)
  # Recruitment after the last time step with a survey observation is a
  # prediction (extract_estimates() marks it as extrapolated). Results
  # without time metadata have no such time steps.
  plot_data$extrapolated <- if (is.null(years)) rep(FALSE, nrow(plot_data)) else
    .acl_predicted_state_times(model_result, years[source_periods + lag])

  # Create the plot
  p <-  ggplot2::ggplot(plot_data, ggplot2::aes(x = SSB, y = Rec)) +
    ggplot2::geom_point(size= point_size, color= point_color,shape=point_shape) +
    ggplot2:: labs(x = if (!is.null(xlab)) xlab else .acl_lab("x", "ssb"), y = if (!is.null(ylab)) ylab else .acl_lab("y", "rec"), title = .acl_plot_title(title, "SSB_Rec"))+
    # SSB is a value, not a time, so its labels take the thousands separator
    # of the recruitment axis ("28,000"); .acl_tidy_axes() leaves it out on
    # other x axes, which mostly show years. Wide labels get fewer breaks
    # (.acl_ssb_breaks()).
    .acl_scale_x(x_breaks, n_breaks = 8, values = plot_data$SSB,
                 auto_breaks = .acl_ssb_breaks(axis_text_size %||% acl_theme("axis_text_size")),
                 labels = .acl_number_labels) +
      .acl_base_theme(font_family, title_size, axis_title_size, axis_text_size, strip_text_size, legend_text_size, base_theme = base_theme, title_hjust = title_hjust) +
    # One quantity against another reads best in a square panel.
    ggplot2::theme(aspect.ratio = 1)

  data_out <-plot_data

  # Points with predicted recruitment are open. The scatter has no time
  # axis, so the recruitment column stands for the time column.
  p <- .acl_mark_predicted(p, "Rec")
  p <- .acl_tidy_axes(p)
  if (return_data) {
    return(list(plot = p, data = data_out))
  } else {
    return(p)
  }
}

# Breaks of the SSB axis of plot_SSB_Rec(). They are those of
# .acl_whole_breaks(8), or fewer when two neighbouring labels would come
# closer than the width of one digit, as labels of six or more digits with
# thousands separators ("350,000") can. The panel is taken to be as wide as
# in a plot of the width that acl_figure_size() recommends for square
# plots, 6.5 inches. Labels are measured in digits at the axis text size
# `size` in pt, a digit of the sans serif fonts being 0.556 of the font size
# wide; a separator or a decimal point counts as half a digit, and a power
# of ten as .acl_label_chars() counts it.
.acl_ssb_breaks <- function(size) {
  if (!is.numeric(size) || length(size) != 1L || !is.finite(size) || size <= 0) size <- 10
  digit <- 0.556 * size / 72
  panel <- .acl_panel_width(1, 6.5)
  apart <- function(breaks, limits) {
    breaks <- sort(breaks[is.finite(breaks) & breaks >= min(limits) & breaks <= max(limits)])
    if (length(breaks) < 2L) return(TRUE)
    labels <- .acl_number_labels(breaks)
    digits <- if (is.expression(labels)) vapply(labels, .acl_label_chars, numeric(1)) else
      nchar(labels) - 0.5 * nchar(gsub("[^,.]", "", labels))
    room <- diff(breaks) / diff(range(limits)) * panel
    all(room >= ((utils::head(digits, -1L) + utils::tail(digits, -1L)) / 2 + 1) * digit)
  }
  function(limits) {
    breaks <- .acl_whole_breaks(8L)(limits)
    if (length(limits) != 2L || !all(is.finite(limits)) || diff(range(limits)) <= 0) return(breaks)
    for (n in 7:2) {
      if (apart(breaks, limits)) break
      breaks <- .acl_whole_breaks(n)(limits)
    }
    breaks
  }
}
