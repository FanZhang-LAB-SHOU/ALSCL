#' @title Plot log residuals of the survey index from an ACL or ALSCL fit
#'
#' @description Plots the residuals of the survey index of a fit, the
#' observed log survey index minus the fitted log index (report$Elog_index),
#' with a smoother, to show patterns over time or length that the model does
#' not reproduce. The facet_by argument selects the layout of the same
#' residuals:
#' 1) "length" plots them over time, with one facet per length bin;
#' 2) "year" plots them over length, with one facet per time step.
#'
#' Missing and zero observations are left out, using the observations stored in
#' the fit, so a fit saved with [save_assessment()], which has no TMB object,
#' can be plotted.
#'
#' @param model_result A fit from \code{run_acl} or \code{run_alscl}, with
#'   report$resid_index, the stored observations and the time steps and
#'   length bins.
#' @param f Numeric greater than 0 and at most 1. Span of the loess trend, the
#'   proportion of the observations that influence the trend at each value;
#'   larger values smooth more. The span covers at least five observations.
#'   Default is 0.4.
#' @param line_color Character or NULL. NULL inherits the global line_color setting.
#' @param smooth_color Character or NULL. NULL inherits the global smooth_color setting.
#' @param hline_color Character or NULL. NULL inherits the global hline_color setting.
#' @param line_size Numeric or NULL. NULL inherits the global line_size setting
#'   (1 under the default style, 1.5 under classic). While that setting keeps
#'   the value of the style, facets of more than
#'   four panels draw thinner lines.
#' @param facet_ncol Integer or NULL. Number of columns of panels. NULL chooses
#'   it from the number of panels, for example 5 columns for 15 panels and 6
#'   for 23.
#' @param facet_scales Character. Facet scales: "fixed", "free_x", "free_y" or
#'   "free" (default). Letter case does not matter.
#' @param facet_by Character. "length" (default) draws one panel per length bin
#'   with time on the x axis; "year" draws one panel per time step with length
#'   on the x axis. This changes the layout, not the residual definition.
#'   Letter case does not matter.
#' @param resid_cap One finite positive number or NULL. Residuals beyond
#'   +/- this value are drawn at the cap; NULL (default) draws them as they
#'   are. The cap changes only the points and lines drawn: the trend lines
#'   are fitted to the residuals as they are, and with
#'   \code{return_data = TRUE} the column residual holds the residuals and
#'   residual_drawn the values drawn. Report the threshold and the points it
#'   affects when you use it.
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
#' @return A ggplot object, or a list with plot and data (the plotted values) when
#'   return_data = TRUE. The data hold the residuals in residual and the
#'   values drawn, capped at resid_cap, in residual_drawn.
#' @details Within each facet, missing observations break the residual line
#'   and trend. An isolated observation is drawn as a point. Consecutive runs
#'   of two to five observations use a linear trend; longer runs use loess
#'   with at least five neighbors.
#' @details A panel of a length bin or time step without observations has
#'   the x range of the panels with observations.
#'
#' @examples
#' \donttest{
#' fit <- run_acl(YTF_example, silent = TRUE)
#'
#' # Residuals over time, one panel per length bin
#' plot_residuals(fit, facet_by = "length")
#'
#' # Residuals across lengths, one panel per year
#' plot_residuals(fit, facet_by = "year")
#' }
#' @export
plot_residuals <- function(model_result, f = 0.4, line_color = NULL, smooth_color = NULL, hline_color = NULL, line_size = NULL, facet_scales = "free", facet_ncol = NULL, facet_by = c("length", "year"), resid_cap = NULL, return_data = FALSE, title = NULL, xlab = NULL, ylab = NULL, font_family = NULL, title_size = NULL, axis_title_size = NULL, axis_text_size = NULL, strip_text_size = NULL, legend_text_size = NULL, x_breaks = NULL, base_theme = NULL, title_hjust = NULL, ...) {
  renamed <- .acl_renamed(list(...), "plot_residuals")
  if (missing(facet_by) && !is.null(renamed$facet_by)) facet_by <- renamed$facet_by
  facet_by <- .acl_match_choice(facet_by, partial = TRUE)
  # NULL inherits the global palette.
  if (is.null(line_size)) line_size <- .acl_auto_size()
  if (is.null(line_color)) line_color <- acl_theme("line_color")
  if (is.null(smooth_color)) smooth_color <- acl_theme("smooth_color")
  if (is.null(hline_color)) hline_color <- acl_theme("hline_color")


  if (!is.null(resid_cap)) .acl_scalar(resid_cap, "resid_cap", 0, TRUE)
  if (!is.numeric(f) || length(f) != 1L || !is.null(dim(f)) || !is.finite(f) || f <= 0 || f > 1)
    stop("f, the span of the loess trend, must be one finite number above 0 and at most 1.", call. = FALSE)
  # Trends are fitted to the residuals as they are; resid_cap changes only
  # the points and lines drawn (residual_drawn).
  trend_layers <- function(runs) {
    lapply(sort(unique(runs$run_size[runs$run_size >= 2L])), function(n) {
      short <- n < 6L
      ggplot2::geom_smooth(data = runs[runs$run_size == n, , drop = FALSE],
        mapping = ggplot2::aes(group = survey_run, y = residual),
        method = if (short) "lm" else "loess", formula = y ~ x,
        method.args = if (short) list() else list(degree = 1),
        span = max(f, 5 / n), se = FALSE, na.rm = TRUE,
        color = smooth_color, linetype = 2, linewidth = line_size)
    })
  }
  observed_log <- .acl_observed_log(model_result)
  residuals <- model_result$report$resid_index
  if (!is.numeric(residuals) || !identical(dim(residuals), dim(observed_log)))
    stop("Residual and observation matrix dimensions differ.", call. = FALSE)
  model_result$report$resid_index[!is.finite(observed_log)] <- NA_real_
  len_label=model_result[["len_label"]]
  # A panel without observations gets the x range of the panels with
  # observations; without it, a free x scale has no data to train on.
  empty_panels <- function(data, facet, x) {
    observed <- is.finite(data$residual)
    has <- vapply(levels(data[[facet]]), function(level) any(observed & data[[facet]] == level), logical(1))
    if (all(has) || !any(has)) return(NULL)
    empty <- names(has)[!has]
    limits <- range(data[[x]][observed])
    blank <- data.frame(factor(rep(empty, each = 2L), levels = levels(data[[facet]])),
                        rep(limits, length(empty)), 0)
    names(blank) <- c(facet, x, "residual_drawn")
    ggplot2::geom_blank(data = blank)
  }

  if (facet_by == "length") {

    fixed_len_labels <- .acl_fix_len_labels(len_label, border = .acl_len_borders(model_result, length(len_label)))
    num_indices <- dim(model_result[["report"]][["resid_index"]])[1]
    plot_data <- data.frame()
    for(i in seq_len(num_indices)){
      temp_data <- as.data.frame(model_result[["report"]][["resid_index"]][i,])

      temp_data$LengthGroup <- fixed_len_labels[i]

      temp_data$year <- model_result[["year"]]
      plot_data <- rbind(plot_data, temp_data)
    }
    colnames(plot_data) <- c("residual", "LengthGroup","year")

    # Cap extreme residuals for display only.
    plot_data$residual_drawn <- .acl_cap_residuals(plot_data$residual, resid_cap,
                                                   rep(len_label, each = ncol(model_result[["report"]][["resid_index"]])))

    plot_data$LengthGroup <- factor(plot_data$LengthGroup,
                                    levels = fixed_len_labels)
    runs <- .acl_observed_plot_runs(plot_data, "LengthGroup", "year", "residual")
    p <- ggplot2::ggplot(plot_data, ggplot2::aes(x=year, y=residual_drawn)) +
      ggplot2::geom_line(data = runs[runs$run_size > 1L, , drop = FALSE],
        mapping = ggplot2::aes(group = survey_run), color = line_color, linewidth = line_size) +
      trend_layers(runs) +
      ggplot2::geom_hline(yintercept = 0, color = hline_color, linewidth = .acl_reference_linewidth) +
      empty_panels(plot_data, "LengthGroup", "year") +
      ggplot2::facet_wrap(~LengthGroup, scales = .acl_facet_scales(facet_scales), ncol = facet_ncol)+
      .acl_scale_x(x_breaks, n_breaks = .acl_facet_n_breaks(num_indices, facet_ncol, 8),
                   values = plot_data$year, time = TRUE) +
      .acl_base_theme(font_family, title_size, axis_title_size, axis_text_size, strip_text_size, legend_text_size, base_theme = base_theme, title_hjust = title_hjust)+
      ggplot2::labs(x = if (is.null(xlab)) .acl_lab("x", "year") else xlab,
        y = if (is.null(ylab)) .acl_lab("y", "residual") else ylab,
        title = .acl_plot_title(title, "resid_length"))

    data_out <-plot_data

  }
  if (facet_by == "year")
  {
    # Define the data
    resid_index <- model_result[["report"]][["resid_index"]]
    year <- model_result[["year"]]
    len_mid <- model_result[["len_mid"]]
    # Use the time labels directly. Parsing numeric column names back to
    # doubles can change the last digits of monthly times such as 2000 + 1/12.
    year_levels <- .acl_time_labels(year, step = model_result$growth_step)
    df <- as.data.frame(resid_index)
    colnames(df) <- year_levels
    df$len_mid <- len_mid
    # Reshape the data from wide to long format
    df_long <- tidyr::pivot_longer(df, -len_mid, names_to = "year", values_to = "residuals")
    colnames(df_long) <- c("length", "Year","residual")

    # Cap extreme residuals for display only.
    df_long$residual_drawn <- .acl_cap_residuals(df_long$residual, resid_cap,
                                                 len_label[match(df_long$length, len_mid)])

    df_long$Year <- factor(df_long$Year, levels = year_levels)
    runs <- .acl_observed_plot_runs(df_long, "Year", "length", "residual")
    p <- ggplot2::ggplot(df_long, ggplot2::aes(x=length, y=residual_drawn)) +
      ggplot2::geom_line(data = runs[runs$run_size > 1L, , drop = FALSE],
        mapping = ggplot2::aes(group = survey_run), color = line_color, linewidth = line_size) +
      trend_layers(runs) +
      ggplot2::geom_hline(yintercept = 0, color = hline_color, linewidth = .acl_reference_linewidth) +
      empty_panels(df_long, "Year", "length") +
      ggplot2::facet_wrap(~Year, scales = .acl_facet_scales(facet_scales), ncol = facet_ncol)+
      .acl_scale_x(x_breaks, n_breaks = .acl_facet_n_breaks(length(year), facet_ncol, 8, budget = 20),
                   values = df_long$length, check_overlap = TRUE, axis = "length") +
      .acl_base_theme(font_family, title_size, axis_title_size, axis_text_size, strip_text_size, legend_text_size, base_theme = base_theme, title_hjust = title_hjust)+
      ggplot2::labs(x = if (is.null(xlab)) .acl_lab("x", "length") else xlab,
        y = if (is.null(ylab)) .acl_lab("y", "residual") else ylab,
        title = .acl_plot_title(title, "resid_year"))

    data_out <-df_long

  }
  if (any(runs$run_size == 1L)) {
    p <- p + ggplot2::geom_point(data = runs[runs$run_size == 1L, , drop = FALSE],
      color = line_color, size = acl_theme("point_size"))
  }
  p <- .acl_tidy_axes(p)
  if (return_data) {
    return(list(plot = p, data = data_out))
  } else {
    return(p)
  }
}

# Residuals capped at +/- `cap` for display, with a message that gives the
# cap and the length bins of the capped residuals. NULL leaves them as they are.
.acl_cap_residuals <- function(values, cap, bins) {
  if (is.null(cap)) return(values)
  capped <- !is.na(values) & abs(values) > cap
  if (any(capped)) {
    where <- unique(as.character(bins[capped]))
    where <- where[!is.na(where)]
    in_bins <- if (length(where)) sprintf(", in length bin%s %s", if (length(where) == 1L) "" else "s",
                                          .acl_word_list(where)) else ""
    message(sprintf("plot_residuals: %d residual%s capped at +/-%s%s.", sum(capped),
                    if (sum(capped) == 1L) "" else "s", format(cap), in_bins))
  }
  pmax(pmin(values, cap), -cap)
}

utils::globalVariables("residual_drawn")
