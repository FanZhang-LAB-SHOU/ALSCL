#' @title Plot observed and fitted survey length compositions over time
#'
#' @description Draws two ridgeline plots of the survey length compositions of
#' a fit over time, one of the observations and one of the fitted values, to
#' compare the position and spread of the length distributions.
#' Each time step is normalized to a length composition. Only positive observed
#' values contribute to the observed composition; missing and zero observations
#' stay missing, and a time step without observations has no observed ridge.
#' Missing bins break the observed outline and fill;
#' an isolated observed bin is shown as a point at its scaled composition height.
#' Both panels use the full model length range and the same vertical range,
#' including missing edge bins and time steps without observations. Predicted
#' compositions use all length bins. The normalization works for large and
#' small finite log predictions, and nonfinite predicted values are rejected.
#' The observations stored in the fit are used, so a fit saved with
#' [save_assessment()], which has no TMB object, can be plotted.
#'
#' The observed composition of a time step is taken over its observed bins and
#' the fitted composition over all bins, so the two panels compare the
#' position and spread of each distribution, not exact heights. A time step with
#' a single observed bin has an observed composition of 1 by construction.
#' Under the automatic height scale such a time step does not set the scale, and
#' its point is drawn at the height of the tallest ridge.
#'
#' The time axis shows whole years for annual fits ("2000") and quarters for
#' quarterly fits ("2000 Q2"). Other time steps keep their decimal labels.
#'
#' @param model_result A fit from [run_acl()] or [run_alscl()]. The plot uses
#'   the fitted log survey index
#'   (`report$Elog_index`), the stored observations (`observations`), the
#'   length-bin midpoints (`len_mid`) and the time steps (`year`).
#' @param ridges_alpha Numeric. Transparency of the ridges. Default is 0.8.
#' @param ridges_scale One finite positive number or NULL. Multiplier of the
#'   ridge height. NULL (default) scales the ridges so that the tallest peak
#'   fills about 80% of the space between years, using the fitted
#'   compositions and the observed compositions of time steps with at least
#'   two observed bins. A larger value gives taller ridges and a smaller one
#'   flatter ridges, which helps when many length bins make the proportions
#'   small, for example with 22 length bins.
#' @param palette Character, character vector or NULL. Fill colors of the
#'   ridges, ordered by year. NULL (default) follows the global palette, which gives a
#'   gradient from light blue to dark blue under the default palette, the
#'   same as \code{palette = "default"}, and \code{"viridis"} under any
#'   other global palette, including that of the "classic" style. The names "npg", "aaas", "nejm", "lancet" and
#'   "jama" give the colors of these palettes. Gradient palette names: \code{"viridis"}, \code{"plasma"},
#'   \code{"inferno"}, \code{"cividis"}, \code{"turbo"}, \code{"magma"},
#'   \code{"ocean"}, \code{"sunset"}, \code{"forest"}, \code{"fire"},
#'   \code{"spectral"}, \code{"RdYlBu"}, \code{"RdYlGn"}, \code{"PiYG"},
#'   \code{"PRGn"}, \code{"RdBu"}, \code{"BrBG"}, \code{"rainbow"},
#'   \code{"terrain"}, \code{"heat"}, \code{"topo"}. All names are matched
#'   without regard to case, so \code{"Default"} and \code{"rdbu"} work too.
#'   A character vector of two or more colors, for example
#'   \code{c("#0D1B2A", "#2E86AB", "#72EFDD")}, is interpolated to the
#'   number of years. Names are not abbreviated: any other single value,
#'   such as \code{"lan"} or one color, gives a message and the viridis
#'   palette.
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
#' @param x_breaks Numeric vector or NULL. Custom breaks of the length axis, for example \code{seq(10, 50, by = 10)}.
#'   NULL inherits the global x_breaks setting when its values on this length
#'   axis span at least half of it (see [acl_theme_set()]); otherwise the
#'   breaks are chosen automatically.
#' @param base_theme Character or NULL. Base ggplot2 theme name, for example
#'   "theme_bw"; NULL uses the global setting. Letter case does not matter.
#' @param title_hjust Numeric or NULL. Horizontal alignment of the title, 0
#'   for left, 0.5 for centered and 1 for right; NULL uses the global setting.
#' @return A patchwork object holding the observed panel and the fitted panel. Extract
#'   a panel with \code{p[[1]]} or \code{p[[2]]}.
#'
#' @examples
#' \donttest{
#' fit <- run_acl(YTF_example, silent = TRUE)
#' plot_ridges(fit)
#'
#' # A built-in palette
#' plot_ridges(fit, palette = "ocean")
#'
#' # Custom colors, interpolated over the years
#' plot_ridges(fit, palette = c("navy", "white", "firebrick"))
#' }
#' @details \code{title} is the title of the whole figure. The two panels keep
#'   their own titles, from the global \code{CatL_obs_length} and
#'   \code{CatL_est_length} keys, so that observed and fitted panels stay
#'   labelled when the figure title is removed.
#' @export
plot_ridges <- function(model_result, ridges_alpha = 0.8,
                        ridges_scale = NULL,
                        palette = NULL,
                        title = NULL, xlab = NULL, ylab = NULL,
                        font_family = NULL, title_size = NULL,
                        axis_title_size = NULL, axis_text_size = NULL,
                        strip_text_size = NULL, legend_text_size = NULL,
                        x_breaks = NULL, base_theme = NULL, title_hjust = NULL){

  if (!is.null(ridges_scale) && (!is.numeric(ridges_scale) ||
      is.complex(ridges_scale) || !is.null(dim(ridges_scale)) ||
      length(ridges_scale) != 1L || !is.finite(ridges_scale) || ridges_scale <= 0))
    stop("ridges_scale must be NULL or one finite positive number.", call. = FALSE)

  # Define the data
  Elog_index <- model_result[["report"]][["Elog_index"]]
  logN_at_len <- .acl_observed_log(model_result)
  len_mid <- model_result[["len_mid"]]
  year <- model_result[["year"]]
  if (!is.numeric(Elog_index) || length(dim(Elog_index)) != 2L ||
      !identical(dim(logN_at_len), dim(Elog_index)))
    stop("Observed and predicted log abundance must be numeric matrices with matching dimensions.", call. = FALSE)
  if (!length(Elog_index) || any(!is.finite(Elog_index)))
    stop("Predicted log abundance must contain finite values.", call. = FALSE)
  if (length(len_mid) != nrow(Elog_index) || length(year) != ncol(Elog_index))
    stop("Length and time metadata must match the abundance matrix dimensions.", call. = FALSE)
  # Share ordered time colors across panels.
  # Axis labels: whole years, or quarters for quarterly fits.
  year_levels <- .acl_time_labels(year, step = model_result[["growth_step"]], prefix = FALSE)
  if (anyDuplicated(year_levels)) year_levels <- as.character(year)
  time_factor <- function(x) factor(year_levels[match(x, as.character(year))], levels = year_levels)
  n_years <- length(year)

  # --- Build fill scale from palette ---
  fill_scale <- .acl_ridges_palette(palette, n_years)
  fill_scale$limits <- year_levels
  fill_scale$drop <- FALSE

  # Subtract each column maximum before exponentiating. A shared log offset
  # does not affect a composition and must not erase a ridge through overflow
  # or underflow. Entirely unobserved columns remain missing.
  composition <- function(z) {
    out <- matrix(NA_real_, nrow(z), ncol(z))
    for (j in seq_len(ncol(z))) {
      valid <- is.finite(z[, j])
      if (!any(valid)) next
      values <- exp(z[valid, j] - max(z[valid, j]))
      out[valid, j] <- values / sum(values)
    }
    out
  }
  observed_composition <- composition(logN_at_len)
  df_observed <- as.data.frame(observed_composition)
  colnames(df_observed) <- year
  df_observed$len_mid <- len_mid

  df_estimated <- as.data.frame(composition(Elog_index))
  colnames(df_estimated) <- year
  df_estimated$len_mid <- len_mid

  # Auto-scale: ridges_scale makes peak height ~1 unit on y-axis
  # When many length bins exist (e.g. tuna: 22 bins), proportions are small (~0.04)
  # and ridges become invisible without scaling
  # A period with one observed bin has composition 1 whatever was observed.
  # It must not set the automatic scale and flatten every other ridge.
  single_bin <- character()
  if (is.null(ridges_scale)) {
    single <- colSums(is.finite(observed_composition)) == 1L
    single_bin <- as.character(year)[single]
    proportions <- c(observed_composition[, !single, drop = FALSE],
                     as.matrix(df_estimated[, -ncol(df_estimated), drop = FALSE]))
    finite_proportions <- proportions[is.finite(proportions)]
    max_prop <- if (length(finite_proportions)) max(finite_proportions) else 0
    # Target: peak height = ~0.8 of inter-year spacing (1 unit)
    ridges_scale <- if (max_prop > 0) 0.8 / max_prop else 1
  }

  # Reshape the data from wide to long format
  df_observed_long <- tidyr::pivot_longer(df_observed, -len_mid, names_to = "year", values_to = "Abundance")
  single_rows <- df_observed_long$year %in% single_bin
  df_observed_long$year <- time_factor(df_observed_long$year)
  df_observed_long$Abundance <- df_observed_long$Abundance * ridges_scale
  # Draw the point of a single-bin period at the height of the tallest ridge.
  df_observed_long$Abundance[single_rows] <- pmin(df_observed_long$Abundance[single_rows], 0.8)

  df_estimated_long <- tidyr::pivot_longer(df_estimated, -len_mid, names_to = "year", values_to = "Abundance")
  df_estimated_long$year <- time_factor(df_estimated_long$year)
  df_estimated_long$Abundance <- df_estimated_long$Abundance * ridges_scale

  runs <- .acl_observed_plot_runs(df_observed_long, "year", "len_mid", "Abundance")
  # Include the heights from both panels in one range, with room above peaks.
  ridge_tops <- c(as.numeric(df_observed_long$year) + df_observed_long$Abundance,
                  as.numeric(df_estimated_long$year) + df_estimated_long$Abundance)
  y_limits <- c(0.4, max(n_years + 0.6, max(ridge_tops, na.rm = TRUE) + 0.1))

  # Plot the data using ggplot2 with ggridges
  p_observed <- ggplot2::ggplot(df_observed_long, ggplot2::aes(x = len_mid, y = as.factor(year), height = Abundance, fill = as.factor(year))) +
    ggridges::geom_ridgeline(data = runs[runs$run_size > 1L, , drop = FALSE],
      mapping = ggplot2::aes(group = survey_run), alpha = ridges_alpha, na.rm = TRUE) +
    ggplot2::scale_y_discrete(limits = year_levels, drop = FALSE,
      expand = ggplot2::expansion(add = 0)) +
    ggplot2::coord_cartesian(ylim = y_limits) +
    fill_scale +
    ggplot2::labs(x = if (!is.null(xlab)) xlab else .acl_lab("x", "length"), y = if (!is.null(ylab)) ylab else .acl_lab("y", "year"), title = .acl_wrap_text(.acl_title_text(.acl_title("CatL_obs_length")), 34)) +
    .acl_scale_x(x_breaks, n_breaks = 8, values = len_mid, axis = "length") +
    .acl_base_theme(font_family, title_size, axis_title_size, axis_text_size, strip_text_size, legend_text_size, base_theme = base_theme, title_hjust = title_hjust) +
    .acl_panel_title_theme(title_size)

  p_estimated <- ggplot2::ggplot(df_estimated_long, ggplot2::aes(x = len_mid, y = as.factor(year), height = Abundance, fill = as.factor(year))) +
    ggridges::geom_ridgeline(alpha = ridges_alpha, na.rm = TRUE) +
    ggplot2::scale_y_discrete(limits = year_levels, drop = FALSE,
      expand = ggplot2::expansion(add = 0)) +
    ggplot2::coord_cartesian(ylim = y_limits) +
    fill_scale +
    ggplot2::labs(x = if (!is.null(xlab)) xlab else .acl_lab("x", "length"), y = if (!is.null(ylab)) ylab else .acl_lab("y", "year"), title = .acl_wrap_text(.acl_title_text(.acl_title("CatL_est_length")), 34)) +
    .acl_scale_x(x_breaks, n_breaks = 8, values = len_mid, axis = "length") +
    .acl_base_theme(font_family, title_size, axis_title_size, axis_text_size, strip_text_size, legend_text_size, base_theme = base_theme, title_hjust = title_hjust) +
    .acl_panel_title_theme(title_size)

  if (any(runs$run_size == 1L)) {
    p_observed <- p_observed + ggplot2::geom_point(
      data = runs[runs$run_size == 1L, , drop = FALSE], inherit.aes = FALSE,
      mapping = ggplot2::aes(x = len_mid, y = as.numeric(year) + Abundance, fill = year),
      shape = 21, size = acl_theme("point_size"), alpha = ridges_alpha, show.legend = FALSE)
  }
  # Train both axes on the complete length grid even if edge bins, or all
  # observations, are missing. Blank layers retain the configured expansion.
  p_observed <- p_observed + ggplot2::expand_limits(x = range(len_mid))
  p_estimated <- p_estimated + ggplot2::expand_limits(x = range(len_mid))
  # One title for the figure; the panel titles tell observed from fitted.
  overall <- .acl_plot_title(title, "ridges")
  annotation_theme <- .acl_annotation_theme(NULL, font_family, title_size, title_hjust)
  p <- patchwork::wrap_plots(.acl_tidy_axes(p_observed, 2L), .acl_tidy_axes(p_estimated, 2L), ncol = 2) +
    patchwork::plot_annotation(title = overall, theme = annotation_theme)

  return(p)
}


#' Build fill scale for ridgeline plots
#' @param palette Character palette name or character vector of colors.
#' @param n Integer. Number of colors needed.
#' @return A ggplot2 scale_fill layer.
#' @keywords internal
.acl_ridges_palette <- function(palette, n) {

  if (is.null(palette))
    palette <- if (identical(acl_theme("palette"), "default")) "default" else "viridis"
  # Palette names are matched without regard to case.
  palette <- .acl_former_default(palette, "palette")
  named <- length(palette) == 1L && is.character(palette) && !is.na(palette)
  if (named && tolower(palette) == "default")
    return(ggplot2::scale_fill_manual(values = grDevices::colorRampPalette(.acl_default_colors$ramp)(n),
                                      guide = "none"))
  if (named && tolower(palette) %in% c("npg", "aaas", "nejm", "lancet", "jama")) {
    return(ggplot2::scale_fill_manual(values = .acl_palette(tolower(palette), n), guide = "none"))
  }
  # viridis-family palettes
  viridis_opts <- c("viridis" = "D", "magma" = "A", "inferno" = "B",
                    "plasma" = "C", "cividis" = "E", "turbo" = "H")

  # RColorBrewer diverging palettes
  brewer_div <- c("spectral" = "Spectral", "brbg" = "BrBG",
                  "rdylbu" = "RdYlBu", "rdylgn" = "RdYlGn",
                  "piyg" = "PiYG", "prgn" = "PRGn", "rdbu" = "RdBu")

  if (length(palette) == 1 && is.character(palette)) {
    pal <- tolower(palette)

    # viridis family
    if (pal %in% names(viridis_opts)) {
      return(ggplot2::scale_fill_viridis_d(option = viridis_opts[[pal]], guide = "none"))
    }

    # brewer diverging
    if (pal %in% names(brewer_div)) {
      cols <- grDevices::colorRampPalette(
        RColorBrewer::brewer.pal(max(3L, min(n, 11L)), brewer_div[[pal]])
      )(n)
      return(ggplot2::scale_fill_manual(values = cols, guide = "none"))
    }

    # Custom hand-crafted palettes
    if (pal == "ocean") {
      cols <- grDevices::colorRampPalette(c("#0D1B2A", "#1B3A5C", "#2E86AB", "#48BFE3", "#72EFDD", "#B8F3E8"))(n)
      return(ggplot2::scale_fill_manual(values = cols, guide = "none"))
    }
    if (pal == "sunset") {
      cols <- grDevices::colorRampPalette(c("#1A1A2E", "#16213E", "#533483", "#E94560", "#F38181", "#FCE38A"))(n)
      return(ggplot2::scale_fill_manual(values = cols, guide = "none"))
    }
    if (pal == "forest") {
      cols <- grDevices::colorRampPalette(c("#1B4332", "#2D6A4F", "#40916C", "#52B788", "#95D5B2", "#D8F3DC"))(n)
      return(ggplot2::scale_fill_manual(values = cols, guide = "none"))
    }
    if (pal == "fire") {
      cols <- grDevices::colorRampPalette(c("#03071E", "#370617", "#6A040F", "#D00000", "#E85D04", "#FFBA08"))(n)
      return(ggplot2::scale_fill_manual(values = cols, guide = "none"))
    }
    if (pal == "rainbow") {
      cols <- grDevices::rainbow(n)
      return(ggplot2::scale_fill_manual(values = cols, guide = "none"))
    }
    if (pal == "terrain") {
      cols <- grDevices::terrain.colors(n)
      return(ggplot2::scale_fill_manual(values = cols, guide = "none"))
    }
    if (pal == "heat") {
      cols <- grDevices::heat.colors(n)
      return(ggplot2::scale_fill_manual(values = cols, guide = "none"))
    }
    if (pal == "topo") {
      cols <- grDevices::topo.colors(n)
      return(ggplot2::scale_fill_manual(values = cols, guide = "none"))
    }

    # Fallback: unrecognized name
    message("Unknown palette '", palette, "', using 'viridis'. Available: ",
            paste(c("default", "npg", "aaas", "nejm", "lancet", "jama",
                    names(viridis_opts), unname(brewer_div),
                    "ocean", "sunset", "forest", "fire",
                    "rainbow", "terrain", "heat", "topo"), collapse = ", "))
    return(ggplot2::scale_fill_viridis_d(option = "D", guide = "none"))
  }

  # Custom color vector -- interpolate to n colors
  if (length(palette) >= 2) {
    cols <- grDevices::colorRampPalette(palette)(n)
    return(ggplot2::scale_fill_manual(values = cols, guide = "none"))
  }

  # Default
  ggplot2::scale_fill_viridis_d(option = "D", guide = "none")
}
