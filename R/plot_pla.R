#' Plot the probability of length given age
#'
#' Draws a heat map of the probability of length given age that an ACL or
#' ALSCL fit reports. Each cell shows the probability that a fish of a given
#' age falls within a length bin; columns are ages and rows length bins.
#' ACL uses this static matrix to convert numbers at age to numbers at length
#' in every time step. In an ALSCL fit the matrix gives only starting
#' lengths, and later length distributions follow growth and survival; see
#' Details.
#'
#' @param model_result A fit from \code{run_acl} or \code{run_alscl}, with
#'   report$pla and the length bins.
#' @param low_col Character or NULL. NULL inherits the global low_col setting.
#' @param high_col Character or NULL. NULL inherits the global high_col setting.
#'
#' @param title Character, FALSE or NULL. NULL (default) draws the default
#'   title, FALSE (or NA or "") draws no title, and a character string is
#'   drawn as the title. The default titles and the show_title setting are
#'   described in \code{\link{acl_theme_set}()}.
#' @param xlab Character or NULL. Custom x-axis label; NULL uses the global
#'   setting.
#' @param ylab Character or NULL. Custom y-axis label. If NULL, uses the global ylab$length setting.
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
#' @param x_breaks Integer positions of the age classes to label (between 1
#'   and the number of age classes). This changes tick labels only, never the
#'   heatmap cells. NULL inherits the global x_breaks setting when all of its
#'   values are such positions; a global setting meant for another axis, for
#'   example calendar years, is ignored. Otherwise every age class is labelled
#'   when the labels fit at the recommended figure width; when they do not,
#'   one age class in every k is labelled, k being the smallest step at which
#'   the labels fit (2 for 24 monthly age classes, 3 for 36, 4 for 60), and
#'   the first and the last age class are always labelled.
#' @param base_theme Character or NULL. Base ggplot2 theme name, for example
#'   "theme_bw"; NULL uses the global setting. Letter case does not matter.
#' @param title_hjust Numeric or NULL. Horizontal alignment of the title, 0
#'   for left, 0.5 for centered and 1 for right; NULL uses the global setting.
#' @details In an ALSCL fit, recruits in every time step take the first
#'   column of the matrix. The first time step depends on the structure of
#'   the fit (\code{structure} of \code{\link{run_alscl}()}). With the
#'   original structure every age of the first time step has the length
#'   distribution of its own column. With
#'   \code{structure = list(initial_length = "growth")} (part of
#'   \code{structure = "von_bertalanffy"}) only the first column is used:
#'   each older age is the previous age after survival and one growth step,
#'   and the model uses no other column of the heat map.
#'
#'   The length distribution of age class \code{a} in time step \code{t} of
#'   an ALSCL fit is \code{model_result$report$NLA[, a, t]} divided by its
#'   sum; for every age class of the first time step,
#'   \code{nla <- model_result$report$NLA[, , 1]} and
#'   \code{sweep(nla, 2, colSums(nla), "/")}. It can differ from the heat
#'   map: in a fit with fixed parameters and \code{initial_length = "growth"},
#'   the mean length of the plus group in the first time step was 37.85 from
#'   the matrix and 45.38 from \code{report$NLA}.
#'
#'   Rows are labelled with the length bins. The first bin has no lower bound
#'   and the last has no upper bound, and their labels give the border they
#'   share with the next bin, for example "<17.5" and ">52.5", read from
#'   \code{model_result$len_border} (a fit without it keeps the labels of its
#'   length bins).
#'
#'   Columns are labelled with the fitted ages in \code{model_result$age}.
#'   The oldest age class is a plus group and is marked with a plus sign, for
#'   example "15+". Results saved without age metadata keep the position
#'   labels "Age bin 1", "Age bin 2" and so on.
#' @return A ggplot object, the heat map of the probability of length given
#'   age.
#'
#' @export
#'
#' @examples
#' \donttest{
#' fit <- run_acl(YTF_example, silent = TRUE)
#'
#' # Heatmap with the default color gradient
#' plot_pla(fit)
#'
#' # Heatmap with a color gradient from white to steelblue
#' plot_pla(fit, low_col = "white", high_col = "steelblue")
#' }
plot_pla <- function(model_result, low_col = NULL, high_col = NULL, title = NULL, xlab = NULL, ylab = NULL, font_family = NULL, title_size = NULL, axis_title_size = NULL, axis_text_size = NULL, strip_text_size = NULL, legend_text_size = NULL, x_breaks = NULL, base_theme = NULL, title_hjust = NULL) {
  .acl_stop_if_failed(model_result, "model_result")
  # NULL inherits the global palette.
  if (is.null(low_col)) low_col <- acl_theme("low_col")
  if (is.null(high_col)) high_col <- acl_theme("high_col")


  pla=model_result[["report"]][["pla"]]
  len_label=model_result[["len_label"]]

  df <- as.data.frame(pla)

  age_labels <- .acl_age_labels(model_result, ncol(df))
  colnames(df) <- age_labels
  valid_positions <- function(breaks) is.numeric(breaks) && all(is.finite(breaks)) &&
    all(breaks == trunc(breaks)) && all(breaks >= 1 & breaks <= length(age_labels)) &&
    !anyDuplicated(breaks)
  breaks <- x_breaks
  if (!is.null(breaks) && !valid_positions(breaks))
    stop("x_breaks must contain unique integer age-bin positions within the PLA matrix.", call. = FALSE)
  # The global setting also serves time and length axes. Use it here only
  # when it can be read as age-class positions.
  if (is.null(breaks)) {
    global <- acl_theme("x_breaks")
    if (!is.null(global) && valid_positions(global)) breaks <- global
  }
  n <- length(age_labels)
  size <- axis_text_size %||% acl_theme("axis_text_size") %||% 10
  # The tick labels as drawn: the fitted ages without "Age ", or the position
  # labels of results without age metadata.
  fitted <- !is.null(.acl_fitted_ages(model_result, n))
  shown <- if (fitted) sub("^Age ", "", age_labels) else age_labels
  if (is.null(breaks)) {
    # Every age class when the labels fit in their cells at the width that
    # acl_figure_size() recommends; otherwise one age class in every k, k
    # being the smallest step at which the labels fit (2 for 24 monthly age
    # classes, 3 for 36, 4 for 60), and always the first and the last.
    chars <- max(nchar(shown))
    stride <- max(1L, ceiling(chars * 0.6 * size / 72 / (.acl_panel_width(1, .acl_single_width) / n)))
    if (stride > 1L) {
      keep <- seq.int(1L, n, by = stride)
      breaks <- c(keep[n - keep >= stride], n)
    }
  }
  age_breaks <- if (is.null(breaks)) age_labels else age_labels[breaks]

  # The axis title names the length; the tick labels are the bins.
  # The open first and last bins read "<17.5" and ">52.5" at the borders of
  # the fit.
  len_levels <- trimws(.acl_fix_len_labels(len_label, prefix = "",
                                           border = .acl_len_borders(model_result, length(len_label))))
  df$LengthGroup <- factor(len_levels, levels = len_levels)

  # A colour bar below or above the panel, as under the default style, is
  # as long as the colour bars of the other heat maps, with fewer breaks
  # when their labels are long: small probabilities have labels such as
  # 0.025 (.acl_colour_bar()).
  bar <- .acl_colour_bar(isTRUE(acl_theme("legend_position") %in% c("bottom", "top")),
                         legend_text_size %||% acl_theme("legend_text_size") %||% 10)

  dfm <- data.frame(
    LengthGroup = rep(df$LengthGroup, times = length(age_labels)),
    variable = factor(rep(age_labels, each = nrow(df)), levels = age_labels),
    value = unlist(df[age_labels], use.names = FALSE))

  #
  p <- ggplot2::ggplot(dfm, ggplot2::aes(x=variable, y=LengthGroup, fill=value)) +
    ggplot2::geom_tile() +
    # The axis title names the unit, so fitted ages need no "Age" prefix on
    # every tick. Position labels of results without age metadata are kept.
    ggplot2::scale_x_discrete(breaks = age_breaks, drop = FALSE,
      labels = if (!fitted) ggplot2::waiver() else function(x) sub("^Age ", "", x)) +
    ggplot2::scale_fill_gradient(low = low_col, high = high_col, breaks = bar$breaks, guide = bar$guide) +
    .acl_base_theme(font_family, title_size, axis_title_size, axis_text_size, strip_text_size, legend_text_size, base_theme = base_theme, title_hjust = title_hjust) +
    .acl_no_grid() +
    ggplot2::labs(x = if (!is.null(xlab)) xlab else
      # Results without age metadata show positions, which have no unit.
      if (!fitted &&
          identical(.acl_lab("x", "age"), .acl_defaults$xlab$age)) "Age bin" else .acl_lab("x", "age"), y = if (!is.null(ylab)) ylab else .acl_lab("y", "length"), fill = "Probability", title = .acl_plot_title(title, "pla"))

  p <- .acl_tidy_axes(p)
  # The label of the last age class is centered on the last column, 0.6 of a
  # column from the right end of the panel. When the columns are narrow, as
  # with 60 monthly age classes, it reaches beyond the panel: the right plot
  # margin is widened to hold it, as for the last label of a continuous axis.
  if (is.null(breaks) || n %in% breaks) {
    chars <- nchar(shown[n])
    room <- 0.6 * .acl_panel_width(1, .acl_single_width) * 72 / (n + 0.2)
    if (chars / 2 * 0.6 * size > room) p <- p + .acl_time_edge_theme(p, 0, 1L, nchar = chars)
  }
  return(p)
}
