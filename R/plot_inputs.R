utils::globalVariables(c("Value", "AgeClass", "Curve", "Year", "Age", "Length"))

# Plots of the fixed inputs of a fit: the natural mortality rate and survey
# catchability. Both are assumptions supplied by the user, not estimates.

# Natural mortality rate of a fit in the form in which the model used it:
# "scalar" (one number), "age_time" (an A x Y matrix) or "length" (one value
# per length bin, ALSCL only). The stored recipe is read first; a fit without
# a recipe is read from its live TMB object.
.acl_fit_natural_mortality <- function(fit, info) {
  A <- length(info$ages); Y <- length(info$years); L <- length(fit$len_mid)
  M <- fit$recipe$args$M
  if (is.numeric(M) && length(M)) return(.acl_M_input(M, A, L, Y))
  data <- tryCatch(fit$obj$env$data, error = function(e) NULL)
  by_age <- data[["M_AY"]]
  if (is.matrix(by_age) && identical(dim(by_age), c(A, Y)) && all(is.finite(by_age)))
    return(list(form = "age_time", M = unname(by_age)))
  by_length_age <- data[["M_LAY"]]
  if (is.null(by_length_age)) by_length_age <- fit$report[["M_LAY"]]
  if (is.array(by_length_age) && length(dim(by_length_age)) == 3L &&
      identical(dim(by_length_age)[2:3], c(A, Y)) && all(is.finite(by_length_age))) {
    by_length <- by_length_age[, 1L, 1L]
    if (all(by_length_age == array(by_length, dim(by_length_age))))
      return(list(form = "length", M = as.numeric(by_length)))
    return(list(form = "age_time", M = unname(matrix(by_length_age[1L, , ], A, Y))))
  }
  single <- data[["M"]]
  if (is.null(single)) single <- fit[["M"]]
  if (is.numeric(single) && length(single) == 1L && is.finite(single))
    return(list(form = "scalar", M = as.numeric(single)))
  stop("The natural mortality rate of fit is unavailable: fit has neither a stored recipe nor a live TMB object.",
       call. = FALSE)
}

# Time steps written as ranges, for example "2000-2004, 2010". A range holds
# consecutive time steps of the fit, `spacing` years apart (the time step of
# the fit), so that time steps in alternate years are not read as a range;
# without a usable spacing it is the smallest spacing of `times`.
.acl_time_ranges <- function(times, step = NULL, spacing = step) {
  labels <- .acl_time_labels(times, step, prefix = FALSE)
  if (length(times) == 1L) return(labels)
  if (!is.numeric(spacing) || length(spacing) != 1L || !is.finite(spacing) || spacing <= 0)
    spacing <- min(diff(times))
  run <- cumsum(c(TRUE, abs(diff(times) - spacing) > 1e-8 * max(1, spacing)))
  paste(vapply(split(labels, run), function(x)
    if (length(x) == 1L) x else paste0(x[1L], "-", x[length(x)]), character(1)), collapse = ", ")
}

# A single curve can apply in alternate years. Measure its list of periods
# at the legend text size, keep ranges together, and allow for the title,
# keys and margins at the recommended width. Change only the printed labels.
.acl_curve_legend <- function(labels, size) {
  previous <- grDevices::dev.cur()
  grDevices::pdf(NULL)
  on.exit({
    grDevices::dev.off()
    if (previous > 1L) grDevices::dev.set(previous)
  }, add = TRUE)
  width <- function(text) {
    grob <- grid::textGrob(text, gp = grid::gpar(fontsize = size))
    grid::convertWidth(grid::grobWidth(grob), "in", valueOnly = TRUE)
  }
  side <- .acl_series_legend_position() %in% c("left", "right")
  available <- if (side) 4 else .acl_single_width - width("Time steps") - 1
  # Wrap an entry only when it would not fit even on a row of its own.
  wrap <- function(label) {
    if (width(label) + 0.6 <= available) return(label)
    periods <- strsplit(label, ", ", fixed = TRUE)[[1L]]
    lines <- periods[1L]
    for (period in periods[-1L]) {
      i <- length(lines)
      next_line <- paste(lines[i], period, sep = ", ")
      if (width(next_line) + 0.6 > available) lines <- c(lines, period) else lines[i] <- next_line
    }
    paste(lines, collapse = ",\n")
  }
  printed <- vapply(labels, wrap, character(1), USE.NAMES = FALSE)
  per_row <- max(1L, min(5L, floor(available / (max(vapply(printed, width, numeric(1))) + 0.6))))
  list(labels = printed, guide = .acl_legend_rows(length(labels), per_row))
}

#' Plot the natural mortality rate used in a fit
#'
#' Plots the natural mortality rate (M) that a fitted ACL or ALSCL model
#' used. M is an input supplied by the user and is not estimated. The figure
#' follows the form of the input: a single value, a rate by age class (and
#' time step), or, for ALSCL, a rate by length.
#'
#' @param fit A fitted ACL or ALSCL result, including a fit saved with
#'   [save_assessment()] and read with [read_assessment()].
#' @param line_size Numeric or NULL. NULL inherits the global line_size setting.
#' @param line_color Character or NULL. NULL inherits the global line_color setting.
#' @param line_type Character. Line type. Default is "solid".
#' @param point_size Numeric or NULL. Size of the points at the age classes or
#'   length bins; NULL inherits the global point_size setting.
#' @param facet_ncol Integer or NULL. Number of columns of panels of M by age
#'   class and time step. NULL chooses it from the number of panels.
#' @param facet_scales Character. Facet scales of the panels of M by age class
#'   and time step: "fixed", "free_x", "free_y" or "free" (default). Letter
#'   case does not matter.
#' @param return_data Logical. TRUE returns the plotted data with the plot.
#'   Default FALSE.
#' @inheritParams plot_SSB
#' @return A ggplot object, or a list with `plot` and `data` when
#'   `return_data = TRUE`.
#' @details The figure depends on the form of M (see `M` in [run_alscl()]):
#'   \describe{
#'   \item{A single value}{A horizontal line against the time step.}
#'   \item{By age class, the same in every time step}{M against age, with a
#'     point at each age class.}
#'   \item{By age class and time step}{M against the time step, one panel per
#'     age class.}
#'   \item{By length (ALSCL)}{M against the midpoints of the length bins, with
#'     a point at each length bin.}
#'   }
#'   The subtitle names the form. M is an instantaneous rate per model time
#'   step, and the default y-axis label states this time basis, for example
#'   "Natural mortality rate (per year)". The oldest age class is a plus
#'   group and is marked with a plus sign.
#'
#'   The rate is read from the recipe of the fit (the fitting inputs and
#'   settings stored with it), or from the live TMB object of a fit without a
#'   recipe. The survey index does not inform the
#'   split of total mortality into fishing and natural mortality, so the
#'   level of the estimated fishing mortality rate and of the model catch
#'   depends on this input.
#'
#'   The title uses the theme key `natural_mortality`; the axis labels use
#'   `xlab$year`, `xlab$age` or `xlab$length`, and `ylab$M`.
#' @seealso [plot_survey_catchability()], [lorenzen_M()], [run_alscl()].
#' @examples
#' \donttest{
#' # A natural mortality rate that is higher for the two youngest age classes,
#' # fitted to the last ten years of the example data
#' x <- YTF_example
#' tables <- c("data.CatL", "data.wgt", "data.mat")
#' x[tables] <- lapply(x[tables], function(tab) tab[, c(1, 12:21)])
#' M_at_age <- c(0.5, 0.3, rep(0.2, 13))
#' fit <- run_acl(x, M = matrix(M_at_age, ncol = 1), silent = TRUE)
#' plot_natural_mortality(fit)
#' }
#' @export
plot_natural_mortality <- function(fit, line_size = NULL, line_color = NULL, line_type = "solid",
                                   point_size = NULL, facet_ncol = NULL, facet_scales = "free",
                                   return_data = FALSE, title = NULL, xlab = NULL, ylab = NULL,
                                   font_family = NULL, title_size = NULL, axis_title_size = NULL,
                                   axis_text_size = NULL, strip_text_size = NULL, legend_text_size = NULL,
                                   x_breaks = NULL, base_theme = NULL, title_hjust = NULL) {
  .acl_check_flag(return_data, "return_data")
  # Checked for every form of M, although only M by age class and time step
  # has panels.
  facet_scales <- .acl_facet_scales(facet_scales)
  if (is.null(line_size)) line_size <- .acl_auto_size()
  if (is.null(line_color)) line_color <- acl_theme("line_color")
  if (is.null(point_size)) point_size <- acl_theme("point_size")
  info <- .acl_derived_fit(fit)
  input <- .acl_fit_natural_mortality(fit, info)
  ages <- info$ages; times <- info$years
  constant <- input$form == "age_time" && all(input$M == input$M[, 1L])
  line <- ggplot2::geom_line(linewidth = line_size, color = line_color, linetype = line_type)
  points <- ggplot2::geom_point(size = point_size, color = line_color)
  scale_x <- NULL
  if (input$form == "scalar") {
    data <- data.frame(Year = times, Value = input$M)
    p <- ggplot2::ggplot(data, ggplot2::aes(x = Year, y = Value)) + line
    x_key <- "year"; form <- "One value for all age classes and time steps"
    scale_x <- .acl_scale_x(x_breaks, n_breaks = 10, values = times, time = TRUE)
  } else if (input$form == "length") {
    mid <- fit$len_mid
    if (!is.numeric(mid) || length(mid) != length(input$M) || any(!is.finite(mid)))
      stop("fit must contain finite length-bin midpoints that match its natural mortality rate by length.",
           call. = FALSE)
    data <- data.frame(Length = mid, Value = input$M)
    p <- ggplot2::ggplot(data, ggplot2::aes(x = Length, y = Value)) + line + points
    x_key <- "length"; form <- "By length, the same in every time step"
    scale_x <- .acl_scale_x(x_breaks, n_breaks = 10, values = mid, axis = "length")
  } else if (constant) {
    data <- data.frame(Age = ages, Value = input$M[, 1L])
    p <- ggplot2::ggplot(data, ggplot2::aes(x = Age, y = Value)) + line + points
    x_key <- "age"; form <- "By age class, the same in every time step"
    scale_x <- .acl_scale_x(x_breaks, n_breaks = 10, values = ages, auto_breaks = .acl_age_breaks(ages),
                            labels = .acl_age_axis_labels(ages[length(ages)], ages), check_overlap = TRUE,
                            axis = "age")
  } else {
    labels <- .acl_age_labels(fit, length(ages))
    data <- data.frame(Year = rep(times, each = length(ages)), Age = rep(ages, times = length(times)),
                       AgeClass = factor(rep(labels, times = length(times)), levels = labels),
                       Value = as.numeric(input$M))
    p <- ggplot2::ggplot(data, ggplot2::aes(x = Year, y = Value)) + line +
      ggplot2::facet_wrap(~AgeClass, ncol = facet_ncol, scales = facet_scales)
    x_key <- "year"; form <- "By age class and time step"
    scale_x <- .acl_scale_x(x_breaks, n_breaks = .acl_facet_n_breaks(length(ages), facet_ncol, 5),
                            values = times, time = TRUE)
  }
  p <- p +
    ggplot2::labs(x = if (!is.null(xlab)) xlab else .acl_lab("x", x_key),
                  y = if (!is.null(ylab)) ylab else .acl_M_label(.acl_rate_basis(fit)),
                  title = .acl_plot_title(title, "natural_mortality"),
                  subtitle = form) +
    scale_x +
    .acl_base_theme(font_family, title_size, axis_title_size, axis_text_size, strip_text_size,
                    legend_text_size, base_theme = base_theme, title_hjust = title_hjust)
  p <- .acl_show_singletons(p, intersect("AgeClass", names(data)), point_size = point_size)
  p <- .acl_tidy_axes(p)
  if (return_data) list(plot = p, data = data) else p
}

#' Plot the survey catchability used in a fit
#'
#' Plots the survey catchability that a fitted ACL or ALSCL model used:
#' catchability at length, by time step when it changes over time, or the
#' survey selectivity at age when it was supplied. Survey catchability is an
#' input and is not estimated.
#'
#' @param fit A fitted ACL or ALSCL result, including a fit saved with
#'   [save_assessment()] and read with [read_assessment()].
#' @param type `"length"` (default): survey catchability at length, against
#'   the midpoints of the length bins. `"age"`: the survey selectivity at age
#'   (`survey_q_age`), against age; an error for a fit without this input.
#'   Letter case does not matter.
#' @param line_size Numeric or NULL. NULL inherits the global line_size setting.
#' @param line_color Character or NULL. NULL inherits the global line_color
#'   setting. When catchability at length changes over time, the lines take
#'   the colors of the global palette.
#' @param line_type Character. Line type. Default is "solid".
#' @param point_size Numeric or NULL. Size of the points at the length bins
#'   or age classes; NULL inherits the global point_size setting.
#' @param return_data Logical. TRUE returns the plotted data with the plot.
#'   Default FALSE.
#' @inheritParams plot_SSB
#' @return A ggplot object, or a list with `plot` and `data` when
#'   `return_data = TRUE`.
#' @details Catchability at length is the logistic curve from `sel_L50` and
#'   `sel_L95`, or the values supplied as `survey_q` (see [run_alscl()]). The
#'   supplied values are connected directly. When `survey_q` was supplied by
#'   length and time step and differs among time steps, one line is drawn
#'   for each distinct curve, and the legend gives the time steps of each
#'   curve. The plot groups curves that agree to 15 significant digits
#'   and draws the values of the first time step in each group.
#'   Long lists of time steps wrap in the legend. The returned data
#'   retain each complete label on one line. A fit without a recipe
#'   is read from its live TMB object. It
#'   uses log_q_LY, by length and time step, when present and log_q
#'   otherwise, and every value from zero up is drawn, including values
#'   above one.
#'
#'   The survey index at length is survey catchability at length multiplied by
#'   the sum over age classes of the products of survey selectivity at age and
#'   numbers at length and age. The values of survey selectivity at age may be
#'   any positive number and are not rescaled to a maximum of one. Survey
#'   catchability at length is therefore one input for all age classes. Its
#'   level and its descending part are assumptions, because the survey index
#'   does not inform them, and the level of the estimated abundance depends on
#'   them.
#'
#'   [plot_compare_selectivity()] draws survey catchability at length of two
#'   fits in one panel. The titles use the theme keys `survey_q` and
#'   `survey_q_age`; the axis labels use `xlab$length` or `xlab$age`, and
#'   `ylab$survey_q` or `ylab$survey_q_age`.
#' @seealso [plot_natural_mortality()], [plot_compare_selectivity()],
#'   [survey_catchability()].
#' @examples
#' \donttest{
#' fit <- run_acl(YTF_example, silent = TRUE)
#' plot_survey_catchability(fit)
#' }
#' @export
plot_survey_catchability <- function(fit, type = c("length", "age"),
                                     line_size = NULL, line_color = NULL, line_type = "solid",
                                     point_size = NULL, return_data = FALSE,
                                     title = NULL, xlab = NULL, ylab = NULL,
                                     font_family = NULL, title_size = NULL, axis_title_size = NULL,
                                     axis_text_size = NULL, strip_text_size = NULL, legend_text_size = NULL,
                                     x_breaks = NULL, base_theme = NULL, title_hjust = NULL) {
  type <- .acl_match_choice(type, partial = TRUE)
  .acl_check_flag(return_data, "return_data")
  if (is.null(line_size)) line_size <- .acl_auto_size()
  if (is.null(line_color)) line_color <- acl_theme("line_color")
  if (is.null(point_size)) point_size <- acl_theme("point_size")
  if (!is.list(fit)) stop("fit must be a fitted ACL or ALSCL result.", call. = FALSE)
  .acl_stop_if_failed(fit)
  subtitle <- NULL
  if (type == "age") {
    info <- .acl_derived_fit(fit)
    multiplier <- fit$recipe$args$survey_q_age
    if (is.null(multiplier)) multiplier <- tryCatch(fit$obj$env$data$q_age, error = function(e) NULL)
    if (is.null(multiplier))
      stop("fit has no survey selectivity at age (survey_q_age). Use type = \"length\".",
           call. = FALSE)
    if (!is.numeric(multiplier) || length(multiplier) != length(info$ages) || any(!is.finite(multiplier)))
      stop("The survey selectivity at age of fit must have one finite value per age class.",
           call. = FALSE)
    data <- data.frame(Age = info$ages, Value = as.numeric(multiplier))
    p <- ggplot2::ggplot(data, ggplot2::aes(x = Age, y = Value)) +
      ggplot2::geom_line(linewidth = line_size, color = line_color, linetype = line_type) +
      ggplot2::geom_point(size = point_size, color = line_color)
    scale_x <- .acl_scale_x(x_breaks, n_breaks = 10, values = info$ages,
                            auto_breaks = .acl_age_breaks(info$ages),
                            labels = .acl_age_axis_labels(info$ages[length(info$ages)], info$ages), check_overlap = TRUE,
                            axis = "age")
    x_key <- "age"; y_key <- "survey_q_age"; title_key <- "survey_q_age"
  } else {
    q <- .acl_plot_catchability(fit)
    mid <- fit$len_mid
    x_key <- "length"; y_key <- "survey_q"; title_key <- "survey_q"
    scale_x <- .acl_scale_x(x_breaks, n_breaks = 10, values = mid, axis = "length")
    if (!is.matrix(q)) {
      data <- data.frame(Length = mid, Value = q)
      p <- ggplot2::ggplot(data, ggplot2::aes(x = Length, y = Value)) +
        ggplot2::geom_line(linewidth = line_size, color = line_color, linetype = line_type) +
        ggplot2::geom_point(size = point_size, color = line_color)
    } else {
      # One line for each distinct curve, named by the time steps it applies to.
      times <- .acl_plot_year(fit, name = "fit")
      curve <- attr(q, "curve")
      if (length(curve) != length(times))
        stop("Survey catchability by time step does not match the time steps of fit.", call. = FALSE)
      # Runs of consecutive time steps of the fit, not of each curve.
      spacing <- if (is.numeric(fit$growth_step)) fit$growth_step else .acl_series_step(times)
      labels <- vapply(seq_len(ncol(q)), function(i)
        .acl_time_ranges(times[curve == i], fit$growth_step, spacing), character(1))
      data <- data.frame(Length = rep(mid, ncol(q)), Value = as.vector(q),
                         Curve = factor(rep(labels, each = nrow(q)), levels = labels))
      palette <- stats::setNames(.acl_palette(acl_theme("palette") %||% "npg", ncol(q)), labels)
      legend <- .acl_curve_legend(labels, legend_text_size %||% acl_theme("legend_text_size") %||% 10)
      p <- ggplot2::ggplot(data, ggplot2::aes(x = Length, y = Value, color = Curve)) +
        ggplot2::geom_line(linewidth = line_size, linetype = line_type) +
        ggplot2::geom_point(size = point_size) +
        ggplot2::scale_color_manual(name = "Time steps", values = palette,
                                    labels = legend$labels, guide = legend$guide)
      subtitle <- "By length and time step, with one line for each distinct curve"
    }
  }
  p <- p +
    ggplot2::labs(x = if (!is.null(xlab)) xlab else .acl_lab("x", x_key),
                  y = if (!is.null(ylab)) ylab else .acl_lab("y", y_key),
                  title = .acl_plot_title(title, title_key),
                  subtitle = subtitle) +
    scale_x +
    .acl_base_theme(font_family, title_size, axis_title_size, axis_text_size, strip_text_size,
                    legend_text_size, base_theme = base_theme, title_hjust = title_hjust)
  if (!is.null(subtitle)) p <- p + ggplot2::theme(legend.position = .acl_series_legend_position())
  p <- .acl_tidy_axes(p)
  if (return_data) list(plot = p, data = data) else p
}
