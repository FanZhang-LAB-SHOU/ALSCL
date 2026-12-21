# Validate the output actually supplied by a fit instead of assuming every
# model reports every population quantity and its standard error.
.acl_plot_population_data <- function(model_result, type, choices, se) {
  .acl_stop_if_failed(model_result, "model_result")
  .acl_check_flag(se, "se")
  value <- model_result$report[[type]]
  if (is.null(value)) {
    available <- choices[vapply(choices, function(nm)
      !is.null(model_result$report[[nm]]), logical(1))]
    stop("Quantity '", type, "' is not available in this model output.",
         if (length(available)) paste0(" Available types: ",
           paste(available, collapse = ", "), ".") else " No supported quantity is available.",
         call. = FALSE)
  }
  years <- model_result$year
  if (!is.numeric(years) || !length(years) || any(!is.finite(years)) ||
      any(diff(years) <= 0))
    stop("model_result$year must contain finite increasing time labels.", call. = FALSE)
  if (is.data.frame(value)) value <- as.matrix(value)
  if (!is.numeric(value) || !length(value) || any(!is.finite(value)))
    stop("Quantity '", type, "' must contain finite numeric estimates.", call. = FALSE)
  if (type %in% c("B", "SSB", "CN", "N", "Rec")) {
    if (length(value) != length(years))
      stop("Quantity '", type, "' must have one estimate per time step.", call. = FALSE)
    value <- as.numeric(value)
  } else {
    if (!is.matrix(value) || ncol(value) != length(years))
      stop("Quantity '", type, "' must be a group-by-time matrix matching model_result$year.",
           call. = FALSE)
    if (type %in% c("BL", "SBL", "CNL", "NL")) {
      labels <- model_result$len_label
      if (length(labels) != nrow(value) || anyNA(labels) ||
          any(!nzchar(as.character(labels))) || anyDuplicated(labels))
        stop("model_result$len_label must give each of the ", nrow(value), " length bins its own label; ",
             "use the len_label that run_acl() or run_alscl() stored in the fit.", call. = FALSE)
    }
    # Matrix dimnames are optional display metadata, not row/column indices.
    # The model's year and length labels provide the coordinates.
    dimnames(value) <- NULL
  }
  standard_errors <- if (se) .acl_plot_estimates(model_result, type, length(value)) else NULL
  list(value = value, se = standard_errors)
}

# Exact quantity names and matrix-preserving selection prevent partial matches,
# silent recycling and dropped dimensions in single-period stored results.
.acl_plot_estimates <- function(model_result, type, n, require_se = TRUE) {
  estimates <- model_result$est_std
  missing_values <- function() stop(
    if (require_se) "Standard errors" else "Estimates", " for '", type,
    "' are unavailable or incomplete in this model output.",
    if (require_se) " Use se = FALSE to draw estimates only.", call. = FALSE)
  columns <- if (require_se) c("Estimate", "Std. Error") else "Estimate"
  if (length(dim(estimates)) != 2L || is.null(rownames(estimates)) ||
      anyNA(rownames(estimates)) || !all(columns %in% colnames(estimates))) missing_values()
  selected <- estimates[rownames(estimates) == type, columns, drop = FALSE]
  if (nrow(selected) != n) missing_values()
  selected <- as.matrix(selected)
  if (!is.numeric(selected) || any(!is.finite(selected)) ||
      (require_se && any(selected[, "Std. Error"] < 0)))
    stop(if (require_se) "Standard errors" else "Estimates", " for '", type,
      if (require_se) "' must be finite and nonnegative. Inspect fit diagnostics or use se = FALSE."
      else "' must be finite numeric values.", call. = FALSE)
  selected
}

.acl_singleton_rows <- function(data, groups) {
  if (!length(groups)) return(rep(nrow(data) == 1L, nrow(data)))
  group <- interaction(data[groups], drop = TRUE, lex.order = TRUE)
  tabulate(group)[as.integer(group)] == 1L
}

# Lines and ribbons have no visible extent for a single observation. Apply this
# only to the estimate layers assembled by our plot functions, keeping their
# data, facet coordinates and styles intact. Multi-point groups are unchanged.
.acl_show_singletons <- function(plot, groups = character(),
                                  point_size = acl_theme("point_size")) {
  points <- list()
  # Caps of the replacement error bars: a quarter of the spacing of the x
  # values of the plot, or short ones for a single x value.
  x_values <- .acl_finite_values(.acl_aes_value(plot, "x"))
  cap <- .acl_cap_width(x_values)
  replaced <- FALSE
  for (i in seq_along(plot$layers)) {
    layer <- plot$layers[[i]]
    line <- inherits(layer$geom, "GeomLine")
    ribbon <- inherits(layer$geom, "GeomRibbon")
    if (!line && !ribbon) next
    data <- if (inherits(layer$data, "waiver")) plot$data else layer$data
    if (!is.data.frame(data) || !nrow(data)) next
    single <- .acl_singleton_rows(data, groups)
    if (!any(single)) next
    # Clone the layer rather than modifying a potentially shared ggproto object.
    # ggproto resolves its parent lazily; bind the actual object, not the loop
    # variable, so earlier clones cannot inherit a subsequent ribbon layer.
    plot$layers[[i]] <- do.call(ggplot2::ggproto,
      list(NULL, layer, data = data[!single, , drop = FALSE]))
    mapping <- layer$mapping
    style <- layer$aes_params
    args <- list(data = data[single, , drop = FALSE], mapping = mapping,
      inherit.aes = layer$inherit.aes, show.legend = FALSE)
    if (line) {
      if (!is.null(mapping$linetype)) args$mapping$linetype <- NULL
      args$show.legend <- layer$show.legend
      args <- c(args, style[intersect(c("colour", "alpha"), names(style))],
        list(size = point_size))
      points[[length(points) + 1L]] <- do.call(ggplot2::geom_point, args)
    } else {
      # A mapped fill in a comparison ribbon becomes the interval's colour.
      if (!is.null(mapping$fill)) {
        if (is.null(mapping$colour)) mapping$colour <- mapping$fill
        mapping$fill <- NULL
      }
      args$mapping <- mapping
      colour <- style$colour %||% style$fill
      if (!is.null(colour)) args$colour <- colour
      # The ribbon's transparency suits a filled area, not a thin line: the
      # replacement bar is drawn opaque.
      args <- c(args, style[intersect("linewidth", names(style))], list(width = cap))
      plot <- plot + do.call(ggplot2::geom_errorbar, args)
      replaced <- TRUE
    }
  }
  # A plot of a single x value spans at least one unit of x, so that its
  # error bar keeps a short cap instead of filling the panel.
  if (replaced && length(unique(x_values)) == 1L)
    plot <- plot + ggplot2::expand_limits(x = x_values[1L] + c(-0.5, 0.5))
  # Keep estimate points above their uncertainty intervals.
  plot + points
}

# Time steps whose F and catch no survey observation informs: the last time
# step with a survey observation and every later one, the rows that
# extract_estimates() marks as extrapolated for F and catch. `times` are
# time steps of the fit.
.acl_predicted_F_times <- function(fit, times) {
  times >= .acl_last_informed(fit, .acl_plot_year(fit))
}

# Time steps whose spawning stock biomass, biomass, numbers and recruitment
# (also at age and at length) no survey observation informs: every time
# step after the last one with a survey observation, the rows that
# extract_estimates() marks as extrapolated for these quantities. `times`
# are time steps of the fit.
.acl_predicted_state_times <- function(fit, times) {
  times > .acl_last_informed(fit, .acl_plot_year(fit))
}

# Draw predicted time steps so that a reader can tell them from estimates.
# Layers of `plot` whose data hold the logical column `extrapolated` (see
# .acl_predicted_F_times()) are split. When x is the time column `time`, a
# line keeps its form up to the last estimated time step and takes
# `linetype` from there through the predicted steps; when x is another
# variable (one panel per time step), the lines of predicted time steps take
# `linetype`. Points of predicted steps are open, and bars of predicted steps
# have a lighter fill and a dashed outline. `mark_points` adds open points
# (white fill, outlined in the colour of the line) at the predicted steps of
# lines along the time axis: "top" draws them above every other layer, so
# above a ribbon drawn after the line (plots of one fit, where one dashed
# time step is easy to miss), and "line" right after their line (comparison
# plots, whose model linetypes could be taken for `linetype`). Lines of
# predicted time steps along another variable get no points. Ribbons and
# error bars are unchanged. One caption sentence names the forms used; it is
# added, after any caption of the plot, only when predicted steps are drawn.
# The predicted part of a layer stays out of the legend, which shows the
# estimated part, unless the layer has no estimated time step: then its
# predicted part keeps the legend of the layer, so that a comparison of fits
# whose time steps are all predicted still names each fit in its colour.
# `series` names the columns that identify one line, as `groups` of
# .acl_show_singletons(), which has already turned single-step lines into
# points, so no time step gets two points. Apply it after
# .acl_show_singletons() and before .acl_tidy_axes().
.acl_mark_predicted <- function(plot, time = "Year", series = character(), linetype = "22",
                                mark_points = c("none", "top", "line"), point_size = acl_theme("point_size")) {
  mark_points <- match.arg(mark_points)
  forms <- character()
  out <- list()
  top <- list()
  keep <- function(...) out <<- c(out, list(...))
  clone <- function(layer, data, ...) do.call(ggplot2::ggproto, c(list(NULL, layer, data = data), list(...)))
  # ggplot2 draws each legend key only for layers containing that model.
  # A fit with no estimated values needs a key from the prediction layer,
  # even when the other fit has estimates. Split just those mixed layers
  # before assigning the line and point keys below.
  layers <- plot$layers
  if ("Model" %in% series) {
    split_models <- function(layer) {
      data <- if (inherits(layer$data, "waiver")) plot$data else layer$data
      if (!inherits(layer$geom, c("GeomLine", "GeomPath", "GeomPoint")) ||
          !is.data.frame(data) || !is.logical(data$extrapolated) || is.null(data$Model))
        return(list(layer))
      estimated <- data$Model[!data$extrapolated %in% TRUE]
      only_predicted <- !data$Model %in% estimated
      if (!any(only_predicted) || all(only_predicted)) return(list(layer))
      list(clone(layer, data[!only_predicted, , drop = FALSE]),
           clone(layer, data[only_predicted, , drop = FALSE]))
    }
    layers <- do.call(c, lapply(layers, split_models))
  }
  for (layer in layers) {
    data <- if (inherits(layer$data, "waiver")) plot$data else layer$data
    flagged <- is.data.frame(data) && nrow(data) && is.logical(data$extrapolated) &&
      time %in% names(data) && any(data$extrapolated %in% TRUE)
    line <- inherits(layer$geom, c("GeomLine", "GeomPath"))
    point <- inherits(layer$geom, "GeomPoint")
    bar <- inherits(layer$geom, "GeomRect")
    if (!flagged || !(line || point || bar)) {
      keep(layer)
      next
    }
    predicted <- data$extrapolated %in% TRUE
    style <- layer$aes_params
    # The legend of the predicted part: none beside an estimated part, that
    # of the layer when every time step is predicted.
    legend <- if (any(!predicted)) FALSE else layer$show.legend
    # Splitting a series may leave only one estimate. Keep its point at
    # the start of the predicted line, without asking geom_line to draw an
    # isolated value. plot_compare_F_ts already has a separate point layer.
    x <- layer$mapping$x %||% plot$mapping$x
    along <- line && !is.null(x) && identical(all.vars(x), time)
    estimated <- data[!predicted, , drop = FALSE]
    if (along && nrow(estimated)) {
      single <- .acl_singleton_rows(estimated, series)
      if (any(single) && mark_points != "none") {
        mapping <- layer$mapping
        if (!is.null(mapping$linetype)) mapping$linetype <- NULL
        args <- c(list(data = estimated[single, , drop = FALSE], mapping = mapping,
                       inherit.aes = layer$inherit.aes, show.legend = layer$show.legend,
                       size = point_size), style[intersect(c("colour", "alpha"), names(style))])
        top <- c(top, list(do.call(ggplot2::geom_point, args)))
      }
      estimated <- estimated[!single, , drop = FALSE]
    }
    if (nrow(estimated)) keep(clone(layer, estimated))
    if (point) {
      keep(clone(layer, data[predicted, , drop = FALSE], show.legend = legend,
        aes_params = utils::modifyList(style, list(shape = 21, fill = "white"))))
      forms <- c(forms, "open points")
      next
    }
    if (bar) {
      outline <- if (is.character(style$fill) && length(style$fill) == 1L) style$fill else "grey30"
      keep(clone(layer, data[predicted, , drop = FALSE], show.legend = legend,
        aes_params = utils::modifyList(style, list(alpha = 0.35, colour = outline, linetype = "dashed",
                                                   linewidth = 0.4))))
      forms <- c(forms, "light bars with dashed outlines")
      next
    }
    draw <- predicted
    if (along) {
      # The segment from the last estimated time step of each line into the
      # first predicted one belongs to the prediction.
      key <- if (length(series)) interaction(data[series], drop = TRUE, lex.order = TRUE) else
        factor(rep(1L, nrow(data)))
      last <- tapply(ifelse(predicted, -Inf, data[[time]]), key, max)
      ahead <- tapply(predicted, key, any)[as.integer(key)]
      draw <- predicted | (ahead & !predicted & data[[time]] == as.numeric(last[as.integer(key)]))
    }
    segment <- data[draw, , drop = FALSE]
    if (along) segment <- segment[!.acl_singleton_rows(segment, series), , drop = FALSE]
    if (nrow(segment)) {
      keep(clone(layer, segment, show.legend = legend,
        aes_params = utils::modifyList(style, list(linetype = linetype))))
      forms <- c(forms, paste(if (identical(linetype, "dotted")) "dotted" else "dashed", "lines"))
    }
    if (along && mark_points != "none") {
      # Points have no line type: a line type mapped by the line (the series
      # of plot_SSB() with maturity_at_age) is left out.
      mapping <- layer$mapping
      mapping$linetype <- NULL
      args <- c(list(data = data[predicted, , drop = FALSE], mapping = mapping,
                     inherit.aes = layer$inherit.aes, show.legend = legend, shape = 21, fill = "white",
                     size = point_size), style[intersect("colour", names(style))])
      if (mark_points == "line") keep(do.call(ggplot2::geom_point, args)) else
        top <- c(top, list(do.call(ggplot2::geom_point, args)))
      forms <- c(forms, "open points")
    }
  }
  if (!length(forms)) return(plot)
  plot$layers <- c(out, top)
  forms <- unique(forms)
  sentence <- paste0(.acl_word_list(forms), ": predicted values, which no survey observation informs.")
  sentence <- paste0(toupper(substring(sentence, 1L, 1L)), substring(sentence, 2L))
  caption <- plot$labels$caption
  caption <- if (is.character(caption) && length(caption) && nzchar(caption[1L]))
    paste(caption[1L], .acl_caption(sentence), sep = "\n") else .acl_caption(sentence)
  plot + ggplot2::labs(caption = caption) + ggplot2::theme(plot.caption = ggplot2::element_text(hjust = 0))
}

# Long table of a matrix in column-major order with integer row and column
# positions, as reshape2::melt() returned for a matrix without dimnames.
.acl_matrix_long <- function(x, names = c("Var1", "Var2", "value")) {
  x <- as.matrix(x)
  out <- data.frame(rep(seq_len(nrow(x)), times = ncol(x)),
                    rep(seq_len(ncol(x)), each = nrow(x)), as.vector(x))
  names(out) <- names
  out
}

# Interval type requested in a plot call, or the global setting when NULL.
.acl_interval_type <- function(interval = NULL) {
  if (is.null(interval)) interval <- acl_theme("interval") %||% "lognormal"
  .acl_match_choice(interval, c("lognormal", "wald"), "interval")
}

# 95% interval from an estimate and its standard error on the reported scale.
# "wald" is estimate +/- 1.96 SE and can fall below zero. "lognormal" treats
# the log of a positive estimate as normal with standard error SE / estimate
# (delta method), which gives exp(log(estimate) +/- 1.96 SE / estimate) and
# stays positive. An estimate that is not positive, or whose lognormal upper
# bound overflows, keeps the Wald bounds. Estimates are never changed.
.acl_interval <- function(estimate, se, interval = "lognormal", z = 1.96) {
  estimate <- as.numeric(estimate); se <- as.numeric(se)
  lower <- estimate - z * se
  upper <- estimate + z * se
  if (identical(interval, "lognormal")) {
    positive <- which(is.finite(estimate) & estimate > 0 & is.finite(se))
    width <- z * se[positive] / estimate[positive]
    log_upper <- exp(log(estimate[positive]) + width)
    usable <- is.finite(log_upper)
    positive <- positive[usable]; width <- width[usable]
    lower[positive] <- exp(log(estimate[positive]) - width)
    upper[positive] <- log_upper[usable]
    # Where the lognormal bounds are not available (an estimate of exactly
    # zero, or an upper bound that overflows), the Wald bounds are kept but
    # the lower bound of a nonnegative estimate stops at zero. Negative
    # estimates keep the Wald bounds.
    nonnegative <- which(is.finite(estimate) & estimate >= 0 & is.finite(lower))
    lower[nonnegative] <- pmax(lower[nonnegative], 0)
  }
  list(lower = lower, upper = upper)
}
