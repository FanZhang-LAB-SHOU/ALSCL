utils::globalVariables(c(
  "Model", "Year", "Value", "lower", "upper", "estimate",
  "Quantity", "Age", "Length", "Probability", "From", "To",
  "LenBin", "YearIdx", "F_value", "Label", "Residual",
  "Observed", "Predicted", "Metric_Name", "Metric_Value",
  "abs_resid", "year_fct", "MeanF", "Selectivity", "Source",
  "mean_r", "sd_r", "Width", "Height", "Text", "hjust", "Bottom", "Top", "Row", "Text_x"
))

# ---------------------------------------------------------------------------
# Internal: detect model name
# ---------------------------------------------------------------------------
.detect_model_name <- function(m, fallback) {
  if (!is.null(m$model_type)) return(m$model_type)
  if (!is.null(m$report$FL))  return("ALSCL")
  if (!is.null(m$report[["F"]]))   return("ACL")
  return(fallback)
}


# Keep two fits in separate groups even when their model types are identical.
.acl_plot_compare_names <- function(model1, model2, name1 = NULL, name2 = NULL) {
  supplied <- c(!is.null(name1), !is.null(name2))
  labels <- list(name1 %||% .detect_model_name(model1, "Model 1"),
                 name2 %||% .detect_model_name(model2, "Model 2"))
  valid <- vapply(labels, function(x)
    is.character(x) && length(x) == 1L && !is.na(x) && nzchar(trimws(x)), logical(1))
  if (!all(valid)) stop("Model names must be nonempty character strings.", call. = FALSE)
  labels <- unlist(labels, use.names = FALSE)
  if (labels[1L] == labels[2L]) {
    if (all(supplied))
      stop("model1_name and model2_name must be distinct.", call. = FALSE)
    structures <- c(model1$F_structure, model2$F_structure)
    distinct_structures <- length(structures) == 2L && !anyNA(structures) &&
      all(nzchar(structures)) && !anyDuplicated(structures)
    suffix <- if (!any(supplied) && distinct_structures) structures else c("1", "2")
    auto <- which(!supplied)
    labels[auto] <- paste0(labels[auto], " (", suffix[auto], ")")
  }
  labels
}

# Stop when either input is a failure record or the result of a workflow
# function, such as retro_model() or hindcast_model(), with the message of
# .acl_stop_if_failed(), before the plot reads fields that such a result
# lacks.
.acl_plot_compare_fits <- function(model1, model2) {
  .acl_stop_if_failed(model1, "Model 1")
  .acl_stop_if_failed(model2, "Model 2")
  invisible(NULL)
}

.acl_plot_year <- function(model, n = NULL, name = "Model") {
  .acl_stop_if_failed(model, if (identical(name, "Model")) "model_result" else name)
  years <- model$year
  if (!is.numeric(years) || !length(years) || any(!is.finite(years)) ||
      any(diff(years) <= 0))
    stop(name, " must contain finite, increasing year metadata.", call. = FALSE)
  if (!is.null(n) && length(years) != n)
    stop(name, " report dimensions do not match its year metadata.", call. = FALSE)
  years
}

# Validate native F before reshaping or summarizing it. A nonfinite value
# can otherwise appear as a missing tile or an extreme point on the axis.
.acl_native_F_years <- function(model, Fmat, name, by_length) {
  if (!is.matrix(Fmat) || !is.numeric(Fmat) || !nrow(Fmat) || !ncol(Fmat))
    stop(name, " must contain a numeric F or FL matrix.", call. = FALSE)
  years <- .acl_plot_year(model, ncol(Fmat), name)
  bad <- which(!is.finite(Fmat), arr.ind = TRUE)
  if (nrow(bad)) {
    i <- bad[1L, 1L]
    j <- bad[1L, 2L]
    groups <- if (by_length) model$len_label else model$age
    group <- if (length(groups) == nrow(Fmat)) as.character(groups[i]) else paste("row", i)
    stop(name, " must contain only finite values in report$", if (by_length) "FL" else "F",
         ". Check ", if (by_length) "length bin " else "age class ", group,
         " at time ", .acl_time_labels(years, step = model$growth_step, prefix = FALSE)[j], " (row ", i, ", column ", j, ").", call. = FALSE)
  }
  years
}

# Use the spacing within each fit, never the smallest gap between the two.
# A monthly fit whose first time was entered as 2000.083 can extend beyond
# the other fit at either end. Align those months too, without inventing
# observations between them. Assess prediction status on the original times.
.acl_compare_calendar <- function(model1, model2, model_names, F_plot = NULL) {
  steps <- c(.acl_grid_step(model1$year, model1$growth_step),
             .acl_grid_step(model2$year, model2$growth_step))
  different <- all(is.finite(steps)) && abs(diff(steps)) > 1e-6 * max(steps)
  if (!is.null(F_plot) && different) {
    step_text <- function(x) paste(.acl_sentence_number(x, 4L), if (abs(x - 1) < 1e-8) "year" else "years")
    stop(F_plot, "() needs fits with the same time step, because F is a rate per time step: ",
         model_names[1L], " has a time step of ", step_text(steps[1L]), " and ", model_names[2L],
         " a time step of ", step_text(steps[2L]), ". Plot each fit with plot_fishing_mortality(), ",
         "or fit both models with the same growth_step.", call. = FALSE)
  }
  years <- list(model1$year, model2$year)
  step <- if (any(is.finite(steps))) min(steps, na.rm = TRUE) else .acl_series_step(unlist(years))
  origin <- min(model1$year[1L], model2$year[1L])
  align <- function(times) {
    grid <- origin + round((times - origin) / step) * step
    near <- abs(times - grid) <= 0.01 * step
    times[near] <- grid[near]
    times
  }
  list(years = lapply(years, align), step = step, steps = steps, different = different)
}

# Catch and recruitment are totals for one model time step, unlike biomass
# and abundance at a point in time. Leave the estimates and intervals intact.
.acl_period_caption <- function(quantities, calendar, model_names) {
  codes <- intersect(c("CN", "CB", "Rec"), quantities)
  if (!length(codes)) return(NULL)
  terms <- .acl_quantity_name(codes)
  text <- .acl_word_list(tolower(terms))
  text <- paste0(toupper(substr(text, 1L, 1L)), substring(text, 2L))
  period <- function(step) {
    basis <- .acl_rate_basis(list(growth_step = step))
    if (is.finite(step) && basis == "per time step")
      paste("per", .acl_sentence_number(step, 4L), "years") else basis
  }
  bases <- vapply(calendar$steps, period, character(1))
  units <- if (calendar$different || bases[1L] != bases[2L])
    paste(bases[1L], "for", model_names[1L], "and", bases[2L], "for", model_names[2L]) else bases[1L]
  .acl_caption(paste0(text, if (length(codes) == 1L) " is a total " else " are totals ", units, "."))
}

# Plots sharing one observed table must use its order. Legacy metric-only
# results can lack metadata, but known mismatches must never be relabeled.
.acl_plot_comparison_grid <- function(models, data.CatL, midpoints = FALSE) {
  survey <- .acl_survey_data(data.CatL)
  observed <- survey$observed; labels <- survey$labels
  years <- .acl_time_label_values(colnames(data.CatL)[-1L], ncol(observed))
  for (i in seq_along(models)) {
    model <- models[[i]]
    # Share the in-sample checks used by diagnostic_metrics() and
    # compare_models(): matching dimensions alone cannot identify the data.
    .acl_validate_survey_fit(model, survey, paste("Model", i))
    if (midpoints && (!is.numeric(model$len_mid) ||
        length(model$len_mid) != nrow(observed) || any(!is.finite(model$len_mid)) ||
        any(diff(model$len_mid) <= 0)))
      stop("Model ", i, " does not match data.CatL: length midpoints.", call. = FALSE)
  }
  if (midpoints && !isTRUE(all.equal(as.numeric(models[[1L]]$len_mid),
                                     as.numeric(models[[2L]]$len_mid), tolerance = 1e-8)))
    stop("Models have different length midpoints; plot_compare_CatL() needs both fits on the same length bins.",
         call. = FALSE)
  # The time steps of the fits, which time labels such as 2000.083 stand for.
  # They increase unless the time step of the fits is below the precision of
  # the labels (15 significant digits), so that two time steps coincide; the
  # message is then the one for time labels that do not increase.
  year <- .acl_fit_times(years, models[[1L]]$growth_step)
  .acl_time_label_values(year, ncol(observed))
  list(observed = observed, year = year, len_label = labels)
}


# ==========================================================================
# plot_compare_ts: Time-series comparison
# ==========================================================================

#' Compare the time series of two models
#'
#' Plots the spawning stock biomass (SSB), recruitment, total biomass, total
#' abundance and catch of two fits of the same survey data on the same axes,
#' one panel per quantity, to compare the population trends that they
#' estimate. The plot uses the global theme and can be extended with
#' \code{+ ggplot2::theme()} or any ggplot2 layer.
#'
#' @param model1 The first fit, from \code{run_acl} or \code{run_alscl} (the
#'   reference).
#' @param model2 The second fit (the alternative).
#' @param quantities Character vector. Quantities to compare: "SSB"
#'   (spawning stock biomass), "R" or "Rec" (recruitment), "B" or "biomass"
#'   (total biomass), "N" or "abundance" (total abundance), "CN" or "catch"
#'   (catch in numbers) and "CB" (catch in weight). Default
#'   c("SSB","R","B","N","CN"), the quantities reported with uncertainty by
#'   both ACL and ALSCL. CB can be requested explicitly when both supplied
#'   results contain it. For F, use \code{plot_compare_F_ts()} and choose the
#'   mean or the maximum over ages or length bins, because the fits report F by
#'   age or length, not as one series. Letter case does not matter, so
#'   \code{"ssb"} gives the same as \code{"SSB"} and \code{"rec"} the same as
#'   \code{"Rec"}.
#' @param se Logical. Show 95% confidence intervals. Default FALSE.
#' @param interval Character or NULL. The interval drawn when \code{se = TRUE}.
#'   \code{"lognormal"} is \code{exp(log(estimate) +/- 1.96 * SE / estimate)} and
#'   stays above zero (an estimate of exactly zero keeps the Wald upper bound
#'   with the lower bound at zero). \code{"wald"} is \code{estimate +/- 1.96 * SE} and can
#'   fall below zero. NULL inherits the global \code{interval} setting (default
#'   "lognormal"). Point estimates are the same for both.
#'   Letter case does not matter.
#' @param model1_name,model2_name Character. Labels of the two fits; NULL
#'   takes them from the model types.
#' @param colors Character vector of two colors, named by model or in model
#'   order. NULL uses the global compare_colors setting. A vector with fewer
#'   than two colors gives a warning, and the global setting is used.
#' @param linetypes Character vector of two line types, with the same rules
#'   as \code{colors}. NULL uses the global compare_linetypes setting.
#' @param line_size Numeric or NULL. Line width; NULL uses the global
#'   compare_line_size setting.
#' @param facet_ncol Integer or NULL. Number of columns of panels. NULL uses
#'   the global compare_facet_ncol setting, which by default chooses it from
#'   the number of panels. With five quantities the legend fills the empty
#'   cell.
#' @param facet_scales Character or NULL. Facet scales; NULL uses the global
#'   compare_facet_scales setting.
#'   Letter case does not matter.
#' @param return_data Logical. TRUE returns the plotted data with the plot.
#'   Default FALSE.
#' @param title Character, FALSE or NULL. NULL (default) draws the default
#'   title, FALSE (or NA or "") draws no title, and a character string is
#'   drawn as the title. The default titles and the show_title setting are
#'   described in \code{\link{acl_theme_set}()}.
#' @param ... The deprecated argument names linewidth (for line_size), ncol
#'   (for facet_ncol) and scales (for facet_scales), accepted with a warning.
#'
#' @return A ggplot object, which can be modified with + theme(), + labs() and so
#'   on, or a list with plot and data (the plotted values) when
#'   return_data = TRUE.
#' @details Every requested quantity must be a finite series matching its model's
#'   time steps. An unknown or unavailable quantity is an error. With
#'   se = TRUE, both models must have complete,
#'   finite estimates and finite nonnegative standard errors for every requested
#'   quantity. Use se = FALSE when uncertainty is unavailable.
#'   A model with one estimate in a panel is drawn as a point, with an error
#'   bar when se = TRUE. Models with multiple estimates retain lines and ribbons.
#'   With the global y_zero setting (TRUE under the default style) the y axis
#'   of every panel includes zero; it starts at zero unless the panel holds
#'   negative values.
#'
#'   No survey observation informs F in the last time step, so catch (CN and
#'   CB) in that time step, and in every time step from the last one with a
#'   survey observation on, is a prediction (see [extract_estimates()]), and
#'   so are SSB, recruitment, biomass and numbers in every time step after
#'   the last one with a survey observation.
#'   These time steps are drawn as dotted lines with open points, because the
#'   two models already differ by line type, and a caption says so. With
#'   return_data = TRUE the data mark them in the column extrapolated. When
#'   every value drawn is a prediction, the legend keys are dotted lines with
#'   open points.
#'
#'   One legend names the models in the order of the arguments, model1 first,
#'   with the color, line type and interval of each. Times within one
#'   hundredth of a step of the same time on the shared axis are aligned,
#'   including rounded monthly labels at either end of a series.
#'   Catch and recruitment are totals for each model's time step. A caption
#'   gives the periods. Annual and quarterly totals are on different time
#'   scales. The plot does not convert them to a common period.
#' @export
#'
#' @examples
#' \donttest{
#' # Fit both models to the last ten years of the example data. The shorter
#' # series and one fishing mortality rate (F) shared by all lengths in each
#' # year keep the ALSCL fit short.
#' x <- YTF_example
#' tables <- c("data.CatL", "data.wgt", "data.mat")
#' x[tables] <- lapply(x[tables], function(tab) tab[, c(1, 12:21)])
#' fit_acl <- run_acl(x, silent = TRUE)
#' fit_alscl <- run_alscl(x, F_structure = "year", silent = TRUE)
#' plot_compare_ts(fit_acl, fit_alscl)
#'
#' # With 95% confidence intervals
#' plot_compare_ts(fit_acl, fit_alscl, quantities = c("SSB", "R"), se = TRUE)
#'
#' # Colors for one call, followed by ggplot2 layers
#' plot_compare_ts(fit_acl, fit_alscl,
#'   colors = c(ACL = "darkgreen", ALSCL = "orange")) +
#'   ggplot2::theme(legend.position = "top", legend.direction = "horizontal") +
#'   ggplot2::labs(title = "My Title")
#'
#' # Or set the style of all comparison plots, then restore the previous
#' # settings
#' old <- acl_theme_set(
#'   compare_colors = c(ACL = "steelblue", ALSCL = "tomato"),
#'   compare_linetypes = c(ACL = "solid", ALSCL = "longdash"),
#'   base_theme = "theme_classic"
#' )
#' plot_compare_ts(fit_acl, fit_alscl)
#' do.call(acl_theme_set, old)
#' }
plot_compare_ts <- function(model1, model2,
                            quantities = c("SSB", "R", "B", "N", "CN"),
                            se = FALSE,
                            model1_name = NULL, model2_name = NULL,
                            colors = NULL, linetypes = NULL, line_size = NULL,
                            facet_ncol = NULL, facet_scales = NULL,
                            return_data = FALSE, ..., interval = NULL, title = NULL) {

  renamed <- .acl_renamed(list(...), "plot_compare_ts")
  interval <- .acl_interval_type(interval)
  if (is.null(line_size)) line_size <- renamed$line_size
  if (is.null(facet_ncol)) facet_ncol <- renamed$facet_ncol
  if (is.null(facet_scales)) facet_scales <- renamed$facet_scales
  .acl_plot_compare_fits(model1, model2)
  model_names <- .acl_plot_compare_names(model1, model2, model1_name, model2_name)
  model1_name <- model_names[1L]; model2_name <- model_names[2L]

  cfg <- .acl_compare_defaults(colors = colors, linetypes = linetypes,
                               line_size = line_size, facet_ncol = facet_ncol,
                               facet_scales = facet_scales,
                               m1 = model1_name, m2 = model2_name)
  year1 <- .acl_plot_year(model1, name = model1_name)
  year2 <- .acl_plot_year(model2, name = model2_name)
  .acl_check_flag(se, "se")
  .acl_check_flag(return_data, "return_data")
  if (!is.character(quantities) || !length(quantities) || anyNA(quantities) ||
      any(!nzchar(quantities)))
    stop("quantities must be a nonempty character vector of supported quantities.", call. = FALSE)
  if (any(quantities %in% c("F", "f")))
    stop("F is a group-by-time quantity. Use plot_compare_F_ts() with method = 'mean' ",
         "or 'apical' to choose its time-series summary.", call. = FALSE)

  # Aliases: user-friendly names -> report field names, in any letter case.
  qty_aliases <- c(SSB = "SSB", R = "Rec", Rec = "Rec",
                   B = "B", biomass = "B",
                   N = "N", abundance = "N",
                   CN = "CN", catch = "CN",
                   CB = "CB")
  quantities <- .acl_canonical(quantities, names(qty_aliases))
  unknown <- setdiff(quantities, names(qty_aliases))
  if (length(unknown))
    stop("Unknown quantities: ", paste(unknown, collapse = ", "),
         ". Available, in any letter case: SSB, R or Rec, B or biomass, N or abundance, ",
         "CN or catch, and CB.", call. = FALSE)
  resolved <- unique(unname(qty_aliases[quantities]))
  calendar <- .acl_compare_calendar(model1, model2, model_names)

  df_list <- list()
  for (q in resolved) {
    series <- function(model, years, name) {
      value <- model$report[[q]]
      if (is.null(value))
        stop("Quantity '", q, "' is unavailable in ", name, ".", call. = FALSE)
      if (!is.numeric(value) || length(value) != length(years) ||
          any(!is.finite(value)))
        stop("Quantity '", q, "' in ", name,
             " must have one finite numeric estimate per time step.", call. = FALSE)
      as.numeric(value)
    }
    v1 <- series(model1, year1, model1_name)
    v2 <- series(model2, year2, model2_name)
    label <- .acl_quantity_name(q)
    # Catch from the last time step with a survey observation on is predicted,
    # and SSB, recruitment, biomass and numbers after it.
    catch <- q %in% c("CN", "CB")
    predicted <- if (catch) .acl_predicted_F_times else .acl_predicted_state_times
    df_list[[length(df_list) + 1]] <- data.frame(
      Year = c(calendar$years[[1L]], calendar$years[[2L]]), Value = c(as.numeric(v1), as.numeric(v2)),
      Model = rep(c(model1_name, model2_name), c(length(year1), length(year2))),
      Quantity = label,
      extrapolated = c(predicted(model1, year1), predicted(model2, year2)),
      stringsAsFactors = FALSE)
  }
  df <- do.call(rbind, df_list)
  df$Quantity <- factor(df$Quantity, levels = unique(df$Quantity))
  # One order of the models, the order of the arguments, for the colours,
  # the line types and the interval fills, so that they share one legend.
  model_order <- c(model1_name, model2_name)

  p <- ggplot2::ggplot(df, ggplot2::aes(x = Year, y = Value,
                                         color = Model, linetype = Model)) +
    ggplot2::geom_line(linewidth = cfg$line_size) +
    ggplot2::scale_color_manual(values = cfg$colors, limits = model_order) +
    ggplot2::scale_linetype_manual(values = cfg$linetypes, limits = model_order) +
    ggplot2::facet_wrap(~Quantity, ncol = cfg$facet_ncol, scales = cfg$facet_scales) +
    ggplot2::labs(title = .acl_plot_title(title, "compare_ts", model1_name, model2_name),
                  x = .acl_lab("x", "year"), y = "Estimate",
                  caption = .acl_period_caption(resolved, calendar, model_names),
                  color = "Model", linetype = "Model") +
    .acl_base_theme() +
    .acl_scale_x(values = df$Year, time = TRUE, time_step = calendar$step) + .acl_y_zero() +
    ggplot2::theme(legend.position = cfg$legend_pos,
                   strip.text = ggplot2::element_text(face = "bold"))

  if (se) {
    ribbon_list <- list()
    for (q in resolved) {
      for (info in list(list(m = model1, name = model1_name),
                        list(m = model2, name = model2_name))) {
        years <- info$m$year
        ss <- .acl_plot_estimates(info$m, q, length(years))
        label <- .acl_quantity_name(q)
        bounds <- .acl_interval(ss[, "Estimate"], ss[, "Std. Error"], interval)
        ribbon_list[[length(ribbon_list) + 1]] <- data.frame(
          Year = calendar$years[[match(info$name, model_names)]], estimate = ss[, "Estimate"],
          lower = bounds$lower, upper = bounds$upper,
          Model = info$name, Quantity = label, stringsAsFactors = FALSE)
      }
    }
    if (length(ribbon_list) > 0) {
      ribbon_df <- do.call(rbind, ribbon_list)
      ribbon_df$Quantity <- factor(ribbon_df$Quantity, levels = levels(df$Quantity))
      p <- p + ggplot2::geom_ribbon(
        data = ribbon_df,
        ggplot2::aes(x = Year, ymin = lower, ymax = upper, fill = Model),
        alpha = cfg$se_alpha, inherit.aes = FALSE
      ) + ggplot2::scale_fill_manual(values = cfg$colors, limits = model_order)
    }
  }

  p <- .acl_show_singletons(p, c("Model", "Quantity"), cfg$point_size)
  # The models differ by line type, so predicted values are dotted and
  # marked with open points.
  p <- .acl_mark_predicted(p, "Year", c("Model", "Quantity"), linetype = "dotted", mark_points = "line",
                           point_size = cfg$point_size)
  p <- .acl_tidy_axes(p, legend_hole = identical(cfg$legend_pos, "bottom"))
  # Keys long enough for the line type of each model (a dash, a gap and a
  # dash for "dashed").
  p <- .acl_dashed_key(p, cfg$linetypes, guides = c("colour", "linetype", "fill"))
  if (return_data) return(list(plot = p, data = df)) else return(p)
}


# ==========================================================================
# plot_compare_F: Fishing mortality heatmap
# ==========================================================================

#' Compare the fishing mortality heat maps of two models
#'
#' Draws the fishing mortality rate of two fits as two heat maps side by
#' side, by age (ACL) or length bin (ALSCL) and time step.
#'
#' @inheritParams plot_compare_ts
#' @param palette Character or NULL. Fill colors of the heat maps. NULL uses
#'   the global low_col and high_col settings (white to dark blue under the
#'   default style). A palette name ("default", "npg", "aaas", "nejm",
#'   "lancet" or "jama") gives a gradient to the primary color of that
#'   palette; a viridis option ("magma", "inferno", "plasma", "viridis",
#'   "cividis", "rocket", "mako" or "turbo", or a letter from "A" to "H", in
#'   this order) gives that viridis scale. A unique abbreviation is
#'   accepted, such as "lan" for "lancet"; a single letter from "A" to "H" is
#'   a viridis option, so "d" is "D", not "default". Any other value is an
#'   error. Letter case does not matter.
#' @details ACL rows use the ages stored in each fit. The oldest age class is a
#'   plus group and is marked with a plus sign, for example "Age 15+". Fits
#'   saved without the ages show the numbers of the age classes. ALSCL rows
#'   follow the
#'   fitted length bins. An ACL fit and an ALSCL fit have different rows, so
#'   their heatmaps cannot be compared row by row. For a summary of both fits
#'   over the same ages, use \code{plot_compare_F_ts(basis = "age")}.
#'
#'   F is a rate per model time step. The fits must have the same time step
#'   to share a color scale. A dashed border encloses predicted F in each
#'   panel, from the last time step with a survey observation onward. These
#'   cells have \code{extrapolated = TRUE} in the plot data. Rounded time
#'   labels are aligned as in [plot_compare_ts()].
#'
#'   Each panel shows the rows of its own fit in the order of that fit, the
#'   youngest age or the shortest length bin at the top, also when the two
#'   fits have different length bins. When the panels share one y axis (the
#'   compare_facet_scales setting "fixed" or "free_x" of
#'   \code{\link{acl_theme_set}()}), rows of one kind are ordered by age or
#'   by length-bin midpoint. The first length bin has no lower bound and the
#'   last has no upper bound, and their labels give the border they share with
#'   the next bin, for example "<17.5", read from \code{len_border} of the fit.
#' @return A ggplot object.
#' @examples
#' \donttest{
#' # Fit both models to the last ten years of the example data. The shorter
#' # series and one fishing mortality rate (F) shared by all lengths in each
#' # year keep the ALSCL fit short.
#' x <- YTF_example
#' tables <- c("data.CatL", "data.wgt", "data.mat")
#' x[tables] <- lapply(x[tables], function(tab) tab[, c(1, 12:21)])
#' fit_acl <- run_acl(x, silent = TRUE)
#' fit_alscl <- run_alscl(x, F_structure = "year", silent = TRUE)
#' plot_compare_F(fit_acl, fit_alscl)
#' }
#' @export
plot_compare_F <- function(model1, model2,
                           model1_name = NULL, model2_name = NULL,
                           palette = NULL, title = NULL) {

  .acl_plot_compare_fits(model1, model2)
  model_names <- .acl_plot_compare_names(model1, model2, model1_name, model2_name)
  model1_name <- model_names[1L]; model2_name <- model_names[2L]
  cfg <- .acl_compare_defaults(m1 = model1_name, m2 = model2_name)

  extract_F <- function(model, mname) {
    is_alscl <- is.null(model$report[["F"]]) && !is.null(model$report$FL)
    Fmat <- if (is_alscl) model$report$FL else model$report[["F"]]
    years <- .acl_native_F_years(model, Fmat, mname, is_alscl)
    if (is_alscl) {
      labels <- if (!is.null(model$len_label)) model$len_label else paste0("L", seq_len(nrow(Fmat)))
      dim_type <- "length"
    } else {
      age <- model$age
      if (is.null(age)) {
        age <- seq_len(nrow(Fmat))
        labels <- paste("Age bin", age)
      } else {
        if (!is.numeric(age) || !is.null(dim(age)) || length(age) != nrow(Fmat) ||
            any(!is.finite(age)) || any(diff(age) <= 0))
          stop(mname, " ages must be finite, increasing and match the F matrix rows.", call. = FALSE)
        # The oldest age class of an ACL fit is a plus group.
        labels <- paste("Age", .acl_age_text(age))
        labels[length(labels)] <- paste0(labels[length(labels)], "+")
      }
      dim_type <- "age"
    }
    if (length(labels) != nrow(Fmat) || anyNA(labels) || anyDuplicated(labels))
      stop("The len_label of ", mname, " must give each of the ", nrow(Fmat), " length bins its own label; ",
           "use the len_label that run_acl() or run_alscl() stored in the fit.", call. = FALSE)
    df <- data.frame(Year = rep(years, each = nrow(Fmat)),
                     extrapolated = rep(.acl_predicted_F_times(model, years), each = nrow(Fmat)),
                     F_value = as.numeric(Fmat),
                     Label = factor(rep(labels, ncol(Fmat)), levels = rev(labels)),
                     RowIndex = rep(seq_len(nrow(Fmat)), ncol(Fmat)))
    df$Model <- mname
    # The position of each row on a shared axis: the age of an ACL row, the
    # length-bin midpoint of an ALSCL row, NA when the fit does not record it.
    mids <- model$len_mid
    attr(df, "position") <- stats::setNames(if (!is_alscl) as.numeric(age) else
      if (is.numeric(mids) && length(mids) == nrow(Fmat) && all(is.finite(mids))) as.numeric(mids) else
        rep(NA_real_, nrow(Fmat)), labels)
    if (!is_alscl) attr(df, "ages") <- stats::setNames(age, labels)
    # Tick labels of the rows: "Age 15+" and "Length bin 6", or the age and
    # the bin alone when the axis title names them.
    attr(df, "display") <- stats::setNames(
      if (is_alscl) .acl_fix_len_labels(labels, border = .acl_len_borders(model, nrow(Fmat))) else labels, labels)
    attr(df, "dim_type") <- dim_type
    return(df)
  }

  df1 <- extract_F(model1, model1_name)
  df2 <- extract_F(model2, model2_name)
  calendar <- .acl_compare_calendar(model1, model2, model_names, "plot_compare_F")
  df1$Year <- calendar$years[[1L]][match(df1$Year, model1$year)]
  df2$Year <- calendar$years[[2L]][match(df2$Year, model2$year)]

  # Warn if comparing different dimensions
  if (attr(df1, "dim_type") != attr(df2, "dim_type")) {
    message("Note: ", model1_name, " reports F at ", attr(df1, "dim_type"),
            " and ", model2_name, " reports F at ", attr(df2, "dim_type"),
            ". The heatmap rows are not directly comparable.\n",
            "  plot_compare_F_ts(basis = \"age\") summarizes F at age over the ages ",
            "and time steps that both fits share.")
  }
  dim_types <- unique(c(attr(df1, "dim_type"), attr(df2, "dim_type")))
  # Rows of one kind take the axis title of that kind and short tick labels;
  # rows of an age-based and a length-based fit keep "Age" and "Length bin"
  # in their tick labels and need no axis title.
  row_label <- if (length(dim_types) > 1L) NULL else
    if (dim_types == "age") .acl_lab("x", "age") else "Length bin"
  shorten <- function(out) {
    if (length(dim_types) > 1L) return(out)
    sub(if (dim_types == "age") "^Age (?=[0-9])" else "^Length bin ", "", out, perl = TRUE)
  }
  bases <- unique(c(.acl_rate_basis(model1), .acl_rate_basis(model2)))
  fill_label <- .acl_F_label(if (length(bases) == 1L) bases else "per time step")

  parts <- list(df1, df2)
  df <- rbind(df1, df2)
  df$Model <- factor(df$Model, levels = c(model1_name, model2_name))
  if (cfg$facet_scales %in% c("free", "free_y")) {
    # Each panel has its own rows, in the order of its fit: a row is keyed
    # by the model and its row number, so that a label that both fits use
    # does not take its place from the other fit, and the tick labels are
    # the labels of the rows.
    key_of <- function(k, rows) paste0(k, ":", rows)
    keys <- unlist(lapply(1:2, function(k) key_of(k, rev(seq_along(attr(parts[[k]], "display"))))))
    df$Row <- factor(key_of(as.integer(df$Model), df$RowIndex), levels = keys)
    tick_text <- unlist(lapply(1:2, function(k) rev(unname(attr(parts[[k]], "display")))))
    names(tick_text) <- keys
  } else {
    # On a shared axis the same input interval can mean an open bin in
    # one fit and an interior bin in the other. Give each displayed bin
    # its own row, keeping the original labels in df$Label.
    display <- unlist(lapply(parts, attr, "display"), use.names = FALSE)
    position <- unlist(lapply(parts, attr, "position"), use.names = FALSE)
    labels <- unique(display)
    if (length(dim_types) == 1L && all(is.finite(position)))
      labels <- labels[order(position[match(labels, display)], labels)]
    row_values <- unlist(lapply(parts, function(d) attr(d, "display")[d$RowIndex]), use.names = FALSE)
    df$Row <- factor(row_values, levels = rev(labels))
    tick_text <- stats::setNames(labels, labels)
  }
  row_ticks <- function(x) {
    out <- unname(tick_text[x])
    out[is.na(out)] <- x[is.na(out)]
    shorten(out)
  }
  df$RowIndex <- NULL

  # Keep the fill scale unchanged. The white underlay makes the dashed
  # outline visible even against the darkest cells.
  bounds <- do.call(rbind, lapply(split(df, df$Model), function(d) {
    times <- d$Year[d$extrapolated]
    rows <- if (cfg$facet_scales %in% c("free", "free_y")) droplevels(d$Row) else d$Row
    data.frame(Model = d$Model[1L],
               From = min(times) - calendar$step / 2, To = max(times) + calendar$step / 2,
               Bottom = min(as.integer(rows)) - 0.5, Top = max(as.integer(rows)) + 0.5)
  }))
  border <- function(colour, linetype) ggplot2::geom_rect(
    data = bounds, ggplot2::aes(xmin = From, xmax = To, ymin = Bottom, ymax = Top),
    inherit.aes = FALSE, fill = NA, colour = colour, linetype = linetype,
    linewidth = 0.6, show.legend = FALSE)

  p <- ggplot2::ggplot(df, ggplot2::aes(x = Year, y = Row, fill = F_value)) +
    ggplot2::geom_tile(width = calendar$step) +
    border("white", "solid") + border("grey15", "dashed") +
    ggplot2::scale_y_discrete(labels = row_ticks) +
    .acl_fill_continuous(palette, name = fill_label, horizontal = cfg$legend_pos %in% c("bottom", "top")) +
    ggplot2::facet_wrap(~Model, ncol = cfg$facet_ncol, scales = cfg$facet_scales) +
    ggplot2::labs(title = .acl_plot_title(title, "compare_F", model1_name, model2_name),
                  x = .acl_lab("x", "year"), y = row_label,
                  caption = "Dashed borders enclose predicted fishing mortality rates.") +
    .acl_base_theme() + .acl_scale_x(values = df$Year, time = TRUE, time_step = calendar$step) + .acl_no_grid() +
    ggplot2::theme(strip.text = ggplot2::element_text(face = "bold"),
                   legend.position = cfg$legend_pos)

  return(.acl_tidy_axes(p))
}


# ==========================================================================
# plot_compare_residuals: 4-panel diagnostics
# ==========================================================================

#' Compare the residual diagnostics of two models
#'
#' Draws four panels of the log residuals of two fits (log observed survey
#' index minus log fitted index), a histogram, a normal quantile-quantile (QQ)
#' plot, the mean residual by time step and the absolute residual by length
#' bin, to compare how well the two fits reproduce the same data. One color
#' legend is shown, by default below the panels.
#'
#' @inheritParams plot_compare_ts
#' @param data.CatL Survey index table used for both fits, with a length-bin column
#'   followed by one column of survey indices per time step.
#' @param bins Integer. Histogram bins. Default 35.
#' @param point_size Numeric or NULL. Size of the QQ and mean-residual points.
#'   NULL inherits the comparison point-size override, if set, or the global
#'   point_size setting.
#' @param legend_pos Character or NULL. Position of the legend that the four
#'   panels share: "bottom", "top", "left", "right" or "none", in any letter
#'   case. "inside", which compare_legend_pos of acl_theme_set() also takes,
#'   places the legend below the panels, as "bottom" does, because a legend
#'   that several panels share cannot be placed inside one of them. NULL
#'   takes compare_legend_pos of acl_theme_set() (default "bottom").
#' @param qq_alpha Numeric. Transparency of the QQ points. Default 0.6.
#' @param errorbar_width Numeric or NULL. Error bar cap width in years. NULL
#'   (default) uses a quarter of the time step.
#' @param ... The deprecated argument name linewidth, accepted with a warning.
#' @return A patchwork object (a ggplot object that combines the four panels).
#' @details These are in-sample residuals. The time labels, length labels,
#'   positive observations and missing values that a fit records must match
#'   both fitted results. Zeros and NA are left out as in fitting. For a fit
#'   saved with \code{save_assessment()} that does not store its observations,
#'   the alignment with the data cannot be fully checked. Data frames, matrices
#'   and tibbles are converted to numbers as in fitting. The mean-residual axis
#'   keeps the full fitted time range, including time steps without
#'   observations at the start or the end, and the line breaks at time steps
#'   without observations. A time step observed alone stays visible as a point,
#'   and a standard deviation bar needs at least two observed length bins in
#'   that time step.
#' @examples
#' \donttest{
#' # Fit both models to the last ten years of the example data. The shorter
#' # series and one fishing mortality rate (F) shared by all lengths in each
#' # year keep the ALSCL fit short.
#' x <- YTF_example
#' tables <- c("data.CatL", "data.wgt", "data.mat")
#' x[tables] <- lapply(x[tables], function(tab) tab[, c(1, 12:21)])
#' fit_acl <- run_acl(x, silent = TRUE)
#' fit_alscl <- run_alscl(x, F_structure = "year", silent = TRUE)
#' plot_compare_residuals(fit_acl, fit_alscl, x$data.CatL)
#' }
#' @details \code{title} is the title of the whole figure. The titles of the
#'   panels stay when it is removed, because they name the panels.
#' @export
plot_compare_residuals <- function(model1, model2, data.CatL,
                                   model1_name = NULL, model2_name = NULL,
                                   colors = NULL, linetypes = NULL,
                                   line_size = NULL, point_size = NULL,
                                   legend_pos = NULL, bins = 35,
                                   qq_alpha = 0.6, errorbar_width = NULL, ..., title = NULL) {

  renamed <- .acl_renamed(list(...), "plot_compare_residuals")
  if (is.null(line_size)) line_size <- renamed$line_size
  model_names <- .acl_plot_compare_names(model1, model2, model1_name, model2_name)
  model1_name <- model_names[1L]; model2_name <- model_names[2L]
  cfg <- .acl_compare_defaults(colors = colors, linetypes = linetypes,
                               line_size = line_size, point_size = point_size,
                               legend_pos = legend_pos,
                               m1 = model1_name, m2 = model2_name)
  # The four panels share one legend, which cannot be placed inside one of
  # them: "inside" draws it below the panels, as "bottom" does.
  cfg$legend_pos <- .acl_shared_legend_position(cfg$legend_pos)

  grid <- .acl_plot_comparison_grid(list(model1, model2), data.CatL)
  observed <- grid$observed; len_label <- grid$len_label; year <- grid$year
  valid <- is.finite(observed) & observed > 0
  if (!any(valid)) stop("No positive finite observations are available.", call. = FALSE)

  make_resid_df <- function(model, mname) {
    residuals <- model$report$resid_index
    if (!identical(dim(residuals), dim(observed)))
      stop(mname, " residual dimensions do not match data.CatL.", call. = FALSE)
    if (any(!is.finite(residuals[valid])))
      stop(mname, " residuals are non-finite for observed cells.", call. = FALSE)
    df <- data.frame(Residual = as.numeric(residuals),
                     Year = rep(year, each = nrow(observed)),
                     LenBin = rep(len_label, ncol(observed)), Model = mname)
    df[as.vector(valid), , drop = FALSE]
  }

  df <- rbind(make_resid_df(model1, model1_name), make_resid_df(model2, model2_name))
  base_layers <- .acl_base_theme()
  no_legend <- ggplot2::theme(legend.position = "none")

  # P1: Histogram; the shared model legend comes from the time-series lines.
  p1 <- ggplot2::ggplot(df, ggplot2::aes(x = Residual, fill = Model)) +
    ggplot2::geom_histogram(alpha = 0.5, position = "identity", bins = bins) +
    ggplot2::scale_fill_manual(values = cfg$colors) +
    ggplot2::geom_vline(xintercept = 0, linetype = "dashed", color = "grey40",
                        linewidth = .acl_reference_linewidth) +
    ggplot2::labs(title = "Distribution of log residuals", x = .acl_lab("y", "residual"),
                  y = "Number of\nobservations") +
    base_layers + .acl_panel_title_theme(position = "panel") +
    no_legend

  # P2: QQ
  p2 <- ggplot2::ggplot(df, ggplot2::aes(sample = Residual, color = Model)) +
    ggplot2::stat_qq(size = cfg$point_size, alpha = qq_alpha) +
    ggplot2::stat_qq_line(ggplot2::aes(linetype = Model)) +
    ggplot2::scale_linetype_manual(values = cfg$linetypes) +
    ggplot2::scale_color_manual(values = cfg$colors) +
    ggplot2::labs(title = "Normal quantile-quantile plot", x = "Standard normal quantile",
                  y = "Log residual quantile") +
    base_layers + .acl_panel_title_theme(position = "panel") + no_legend

  # P3: Mean residual by year
  # Retain the complete time grid before splitting the observed runs.
  resid_by_year <- do.call(rbind, lapply(model_names, function(name) {
    do.call(rbind, lapply(year, function(time) {
      values <- df$Residual[df$Model == name & df$Year == time]
      data.frame(Year = time, Model = name,
        mean_r = if (length(values)) mean(values) else NA_real_,
        sd_r = stats::sd(values), stringsAsFactors = FALSE)
    }))
  }))
  runs <- .acl_observed_plot_runs(resid_by_year, "Model", "Year", "mean_r")

  p3 <- ggplot2::ggplot(resid_by_year, ggplot2::aes(x = Year, y = mean_r, color = Model)) +
    ggplot2::geom_hline(yintercept = 0, linetype = "dashed", color = "grey50",
                        linewidth = .acl_reference_linewidth) +
    ggplot2::geom_line(data = runs[runs$run_size > 1L, , drop = FALSE],
      ggplot2::aes(linetype = Model, group = survey_run), linewidth = cfg$line_size,
      show.legend = TRUE) +
    ggplot2::geom_point(data = runs, size = cfg$point_size, show.legend = FALSE) +
    ggplot2::geom_errorbar(data = runs[is.finite(runs$sd_r), , drop = FALSE],
      ggplot2::aes(ymin = mean_r - sd_r, ymax = mean_r + sd_r),
                           width = errorbar_width %||% .acl_cap_width(resid_by_year$Year),
                           alpha = 0.5, show.legend = FALSE) +
    ggplot2::scale_color_manual(values = cfg$colors, limits = model_names) +
    ggplot2::scale_linetype_manual(values = cfg$linetypes, limits = model_names) +
    ggplot2::labs(title = "Mean log residual by time step", x = .acl_lab("x", "year"),
                  y = "Mean log residual",
                  caption = "Error bars span one standard deviation of the log residuals on each side of the mean.",
                  color = NULL, linetype = NULL) +
    base_layers + .acl_panel_title_theme(position = "panel") + .acl_scale_x(values = year, time = TRUE) +
    # The legend that the figure collects is built in this panel.
    ggplot2::theme(legend.position = .acl_collected_legend_position(cfg$legend_pos),
                   plot.caption = ggplot2::element_text(hjust = 0)) +
    ggplot2::expand_limits(x = range(year))

  # P4: |Residual| by length bin
  borders <- lapply(list(model1, model2), .acl_len_borders, n = length(unique(len_label)))
  shared_borders <- if (is.null(borders[[2L]]) || isTRUE(all.equal(borders[[1L]], borders[[2L]])))
    borders[[1L]] else if (is.null(borders[[1L]])) borders[[2L]]
  df$abs_resid <- abs(df$Residual)
  df$LenBin <- factor(df$LenBin, levels = unique(len_label))

  p4 <- ggplot2::ggplot(df, ggplot2::aes(x = LenBin, y = abs_resid, fill = Model)) +
    ggplot2::geom_boxplot(alpha = 0.6, outlier.size = 0.5) +
    ggplot2::scale_fill_manual(values = cfg$colors) +
    # The open-ended first and last bins of interval labels read "<7" and
    # ">49", at the borders that both fits record.
    ggplot2::scale_x_discrete(labels = stats::setNames(
      trimws(.acl_fix_len_labels(unique(len_label), prefix = "", border = shared_borders)), unique(len_label))) +
    ggplot2::labs(title = "Absolute log residual by length bin", x = "Length bin",
                  y = "Absolute log residual") +
    base_layers + .acl_panel_title_theme(position = "panel") + no_legend +
    ggplot2::theme(axis.text.x = ggplot2::element_text(angle = 45, hjust = 1))

  if (requireNamespace("patchwork", quietly = TRUE)) {
    p1 <- .acl_tidy_axes(p1, 2L); p2 <- .acl_tidy_axes(p2, 2L)
    p3 <- .acl_tidy_axes(p3, 2L); p4 <- .acl_tidy_axes(p4, 2L)
    # The collected legend is that of the mean residuals, with keys long
    # enough for the line type of each model.
    p3 <- .acl_dashed_key(p3, cfg$linetypes, guides = c("colour", "linetype"))
    top    <- patchwork::wrap_plots(p1, p2, ncol = 2)
    bottom <- patchwork::wrap_plots(p3, p4, ncol = 2)
    p <- patchwork::wrap_plots(top, bottom, ncol = 1) +
      patchwork::plot_annotation(
        title = .acl_plot_title(title, "compare_resid", model1_name, model2_name),
        theme = .acl_annotation_theme(cfg$legend_pos)) +
      patchwork::plot_layout(guides = "collect")
  } else {
    p <- p4
  }
  return(p)
}


# ==========================================================================
# plot_compare_growth: mean length at age + length distribution at age
# ==========================================================================

# nls() can lose the derivative with respect to t0 when a finite-difference
# step is too small to change Age - t0. Supply the derivatives in start order.
.acl_vb_with_gradient <- function(Age, Linf, k, t0) {
  age_diff <- Age - t0
  e <- exp(-k * age_diff)
  fraction <- -expm1(-k * age_diff)
  value <- Linf * fraction
  attr(value, "gradient") <- cbind(Linf = fraction, k = Linf * age_diff * e, t0 = -Linf * k * e)
  value
}

# Starting values of the reference curve: NULL, or three finite numbers named
# Linf, k and t0 in any order, in a list or a named numeric vector. nls()
# pairs the columns of the gradient with the starting values by position, not
# by name, so they are returned as a list in the order Linf, k, t0.
.acl_vb_start <- function(nls_start) {
  if (is.null(nls_start)) return(NULL)
  parameters <- c("Linf", "k", "t0")
  number <- function(x) is.numeric(x) && is.null(dim(x)) && length(x) == 1L && is.finite(x)
  if (!(is.list(nls_start) || is.numeric(nls_start)) || !is.null(dim(nls_start)) ||
      length(nls_start) != 3L || !setequal(names(nls_start), parameters) ||
      !all(vapply(nls_start, number, logical(1)))) {
    stop("nls_start must be NULL, a named list or a named numeric vector. Give one finite number for each of Linf, k and t0, ",
         "such as list(Linf = 60, k = 0.2, t0 = 0).", call. = FALSE)
  }
  lapply(nls_start[parameters], as.numeric)
}

# At a given k the curve is linear in length at the youngest age and
# the remaining growth from that age to Linf. Use all measured fish.
.acl_vb_retry_start <- function(ref_data) {
  age <- as.double(ref_data$Age)
  length_scale <- max(abs(ref_data$Length))
  span <- diff(range(age))
  if (!is.finite(span) || span <= 0 || length_scale == 0) return(NULL)
  x <- (age - min(age)) / span
  y <- ref_data$Length / length_scale
  fraction <- function(log_rate) -expm1(-exp(log_rate) * x)
  linear_fit <- function(z) stats::lm.fit(cbind(1, z), y)
  rss <- function(z) sum(linear_fit(z)$residuals^2)
  # Below the lower rate the curve is nearly linear. At the upper rate,
  # all ages above the youngest have reached the asymptote to roundoff.
  upper <- log(-log(.Machine$double.eps)) - log(min(x[x > 0]))
  limits <- c(log(sqrt(.Machine$double.eps)), min(upper, log(.Machine$double.xmax)))
  best <- stats::optimize(function(rate) rss(fraction(rate)), limits)
  # A straight line or a jump to a plateau cannot identify a finite k.
  if (best$objective >= min(rss(x), rss(as.numeric(x > 0)))) return(NULL)
  coefs <- linear_fit(fraction(best$minimum))$coefficients
  asymptote <- sum(coefs)
  remaining <- coefs[[2L]]
  if (!is.finite(asymptote) || !is.finite(remaining) || asymptote <= 0 || remaining <= 0) return(NULL)
  k <- exp(best$minimum) / span
  start <- list(Linf = asymptote * length_scale, k = k,
                t0 = min(age) + log(remaining / asymptote) / k)
  if (k > 0 && all(is.finite(unlist(start)))) start else NULL
}

.acl_fit_growth_reference <- function(ref_data, nls_start) {
  n_ages <- length(unique(ref_data$Age))
  if (n_ages < 3L) {
    detail <- c("no complete age-length pairs", "complete pairs at only one age",
                "complete pairs at only two ages")[n_ages + 1L]
    warning("ref_data contains ", detail, ", so the figure has no reference curve. ",
            "Give both Age and Length at three or more distinct ages in ref_data.", call. = FALSE)
    return(NULL)
  }

  # Default starting values, in the order Linf, k, t0 of the columns of the
  # gradient of .acl_vb_with_gradient().
  default_start <- is.null(nls_start)
  if (default_start) {
    nls_start <- list(
      Linf = max(ref_data$Length) * 1.1,
      k    = 0.3,
      t0   = 0
    )
  }

  # The relative convergence test in nls() needs a length-scale offset
  # when residuals are all zero up to rounding. With three observations
  # and three parameters the residual degrees of freedom are zero, which
  # cancels this offset. PORT can then test convergence on the parameters.
  three_readings <- nrow(ref_data) == 3L
  control <- if (three_readings) list(maxiter = 200, abs.tol = 0) else
    stats::nls.control(maxiter = 200, scaleOffset = sqrt(.Machine$double.eps) * max(abs(ref_data$Length)))
  fit <- function(start) tryCatch(
    stats::nls(Length ~ .acl_vb_with_gradient(Age, Linf, k, t0),
               data = ref_data, start = start, control = control,
               algorithm = if (three_readings) "port" else "default"),
    error = identity)
  result <- fit(nls_start)
  if (default_start && inherits(result, "error")) {
    retry <- .acl_vb_retry_start(ref_data)
    if (!is.null(retry)) result <- fit(retry)
  }
  if (!inherits(result, "error")) return(result)
  warning("nls() could not fit the von Bertalanffy curve to ref_data (",
          sub("[.[:space:]]+$", "", conditionMessage(result)), "), so the figure has no reference curve. ",
          "Check the Age and Length values in ref_data, or try other starting values with nls_start.",
          call. = FALSE)
  NULL
}

#' Compare mean length at age and the length distribution at age of two fits
#'
#' Compares the growth of two fits in two panels. The left panel shows mean
#' length at age of each model, calculated on the same basis for both
#' ([length_at_age()]) and averaged over the time steps. For an ACL fit the
#' values come from its age-length transition matrix, and for an ALSCL fit
#' from the fitted numbers at length and age. Observed mean length at age
#' from age readings can be added as points (`observed`), and a von
#' Bertalanffy curve fitted to observed age-length pairs with \code{nls()}
#' can be added as a reference (`ref_data`). The right panel shows heat maps
#' of the probability of length given age, side by side, on the same basis and
#' for the same time steps.
#'
#' The left panel does not draw curves from the growth parameters. In ACL,
#' Linf, k and t0 are the parameters of a von Bertalanffy curve of mean length
#' at age. In ALSCL they set the growth increment at length and the mean
#' length of recruits, so the parameters of the two models have different
#' meanings and are not compared (see [length_at_age()]).
#'
#' @inheritParams plot_compare_ts
#' @param age_range Numeric vector of length 2, or NULL. NULL draws all age
#'   classes of both fits. An explicit range must be finite and increasing
#'   and selects the age classes within it; each fit needs at least one.
#' @param ref_data Optional data.frame with columns \code{Age} and \code{Length}
#'   containing observed age-length measurements, for example from otolith
#'   readings. Give numeric ages and lengths in the units of the fits.
#'   Rows missing either measurement are omitted. The reference curve needs
#'   complete pairs at three or more distinct ages. A von Bertalanffy curve
#'   is fitted to the complete pairs with \code{nls()} and
#'   drawn as a reference, with the measurements as points. The reference curve is
#'   drawn only at ages at or above its fitted t0, within the plotted ages. A
#'   fit with invalid growth parameters or no positive age span in that range
#'   is omitted with a warning; model lines and observed points are retained.
#'   The subtitle gives Linf and k of this curve, which are the parameters
#'   of a von Bertalanffy curve of the observed lengths at age.
#' @param ref_name Character. Nonempty label for the reference curve, distinct
#'   from both model labels when ref_data is supplied. Default "Von
#'   Bertalanffy curve from age readings".
#' @param ref_color Character. Color for the reference curve and its points,
#'   and for the points of `observed`. Default "grey30".
#' @param ref_linetype Character. Line type of the reference curve. Default
#'   "dotdash".
#' @param show_points Logical. Draw the points of \code{ref_data}. Default TRUE.
#' @param point_size Numeric or NULL. Size of data points. NULL inherits the
#'   comparison point-size override (compare_point_size), if set, or the
#'   global point_size.
#' @param point_alpha Numeric. Transparency of the raw data points of
#'   \code{ref_data}. Default 0.4.
#' @param nls_start Starting values for the reference curve. Supply a named
#'   list or numeric vector with one finite number for each of `Linf`, `k`
#'   and `t0`, in any order. The default (`NULL`) starts `Linf` at 1.1 times
#'   the largest observed length in `ref_data`, `k` at 0.3 and `t0` at zero.
#'   If this fit fails, the function uses the observed ages and lengths to
#'   choose new starting values and retries once. Supplied values are used as given.
#' @param ... The deprecated argument name linewidth, accepted with a warning.
#' @param observed NULL or a data frame of observed mean length at age from
#'   age readings, drawn as points in the left panel. Required columns: `age`
#'   (years) and `mean_length`. Optional columns: `sd_length` (or `sd`), drawn
#'   as bars of one standard deviation on each side of the mean, or `lower`
#'   and `upper`, drawn as the bars of an interval; and `year` (the time
#'   step). Every row is drawn as one point. With `years`, only the rows of
#'   those time steps are drawn; rows without a time step are always drawn.
#' @param basis `"population"` (default): mean length at age and the length
#'   distribution at age in the population. `"survey"`: in the survey catch,
#'   that is, with numbers at length multiplied by the survey catchability at
#'   length used in each fit. Use `"survey"` to compare with age readings of
#'   fish caught in the survey.
#'   Letter case does not matter.
#' @param years NULL (all time steps of each fit) or the time steps over which
#'   the values are averaged. They must be time steps of both fits. The
#'   `year` of a row of `observed` matches one of them to within one
#'   hundredth of the shorter time step of the two fits.
#' @param observed_name Character. Name of the points of `observed` in the
#'   legend, distinct from both model labels and from `ref_name`. Default is
#'   "Age readings".
#' @return A patchwork object (a ggplot object that combines the two panels).
#' @details Both panels need the ages, the length-bin midpoints and the time
#'   steps of each fit, and an ALSCL fit needs its numbers at length and age
#'   in each time step. Results without them give an error. The heatmap
#'   cells sit at the ages in \code{model$age} and span the length bins:
#'   from border to border (\code{model$len_border}), so that bins of
#'   unequal width meet without gaps or overlaps. The first bin has no lower
#'   bound and the last has no upper bound; each is drawn as wide on the outer
#'   side of its midpoint as on the inner side. A fit without borders takes the
#'   points halfway between the midpoints in \code{model$len_mid}. For an ACL
#'   fit on the population basis, the heatmap is its age-length transition
#'   matrix (\code{report$pla}). For an ALSCL fit it is the proportion of each
#'   age class in each length bin from the fitted numbers, averaged over the
#'   time steps; \code{report$pla} of an ALSCL fit is the length distribution
#'   of recruits (and, with the original structure, of every age class in the
#'   first time step) and is shown by [plot_pla()]. The subtitle of the left
#'   panel states the basis and the time steps.
#' @seealso [length_at_age()], [plot_VB()], [plot_length_at_age()],
#'   [compare_models()].
#' @details \code{title} is the title of the whole figure. The titles of the
#'   panels stay when it is removed, because they name the panels.
#' @export
#'
#' @examples
#' \donttest{
#' # Fit both models to the last ten years of the example data. The shorter
#' # series and one fishing mortality rate (F) shared by all lengths in each
#' # year keep the ALSCL fit short.
#' x <- YTF_example
#' tables <- c("data.CatL", "data.wgt", "data.mat")
#' x[tables] <- lapply(x[tables], function(tab) tab[, c(1, 12:21)])
#' fit_acl <- run_acl(x, silent = TRUE)
#' fit_alscl <- run_alscl(x, F_structure = "year", silent = TRUE)
#'
#' # Mean length at age of both fits in the population
#' plot_compare_growth(fit_acl, fit_alscl)
#'
#' # With observed mean length at age from age readings, on the survey
#' # basis. These values are made up for the example.
#' readings <- data.frame(age = 1:8,
#'                        mean_length = c(12, 20, 27, 32, 37, 40, 43, 45),
#'                        sd_length = c(2, 2.5, 3, 3, 3.5, 3.5, 4, 4))
#' plot_compare_growth(fit_acl, fit_alscl, observed = readings, basis = "survey")
#'
#' # With observed age-length pairs and a von Bertalanffy curve fitted to them
#' obs <- data.frame(Age = c(1,1,2,2,3,3,4,5,6,7),
#'                   Length = c(20,22,30,28,38,35,42,48,50,52))
#' plot_compare_growth(fit_acl, fit_alscl, ref_data = obs)
#'
#' # Customize reference
#' plot_compare_growth(fit_acl, fit_alscl,
#'   ref_data = obs, ref_name = "Otolith data",
#'   ref_color = "forestgreen", show_points = TRUE)
#' }
plot_compare_growth <- function(model1, model2, age_range = NULL,
                                model1_name = NULL, model2_name = NULL,
                                colors = NULL, linetypes = NULL, line_size = NULL,
                                ref_data = NULL, ref_name = "Von Bertalanffy curve from age readings",
                                ref_color = "grey30", ref_linetype = "dotdash",
                                show_points = TRUE, point_size = NULL,
                                point_alpha = 0.4, nls_start = NULL, ...,
                                observed = NULL, basis = c("population", "survey"),
                                years = NULL, observed_name = "Age readings", title = NULL) {

  renamed <- .acl_renamed(list(...), "plot_compare_growth")
  if (is.null(line_size)) line_size <- renamed$line_size
  basis <- .acl_match_choice(basis, partial = TRUE)
  .acl_check_flag(show_points, "show_points")
  .acl_plot_compare_fits(model1, model2)
  model_names <- .acl_plot_compare_names(model1, model2, model1_name, model2_name)
  model1_name <- model_names[1L]; model2_name <- model_names[2L]
  if (!is.null(ref_data)) {
    if (!is.character(ref_name) || length(ref_name) != 1L || is.na(ref_name) ||
        !nzchar(trimws(ref_name)))
      stop("ref_name must be a nonempty character string.", call. = FALSE)
    if (ref_name %in% model_names)
      stop("ref_name must be distinct from both model names.", call. = FALSE)
    nls_start <- .acl_vb_start(nls_start)
  }
  obs <- .acl_observed_length(observed)
  if (!is.null(obs)) {
    .acl_check_series_name(observed_name, "observed_name")
    if (observed_name %in% c(model_names, if (!is.null(ref_data)) ref_name))
      stop("observed_name must be distinct from both model names and from ref_name.", call. = FALSE)
    # Readings match the selected time steps within one hundredth of the
    # shorter time step of the two fits (.acl_time_index()).
    obs <- .acl_observed_years(obs, years, suppressWarnings(min(
      .acl_grid_step(model1$year, model1$growth_step), .acl_grid_step(model2$year, model2$growth_step),
      na.rm = TRUE)))
  }
  cfg <- .acl_compare_defaults(colors = colors, linetypes = linetypes,
                               line_size = line_size, point_size = point_size,
                               m1 = model1_name, m2 = model2_name)

  # Mean length at age on the same basis for both fits: from the age-length
  # probability matrix of an ACL fit and from the fitted numbers of an ALSCL
  # fit.
  series <- list(.acl_growth_series(model1, basis, years, "model1"),
                 .acl_growth_series(model2, basis, years, "model2"))
  if (!is.null(age_range))
    .acl_check_age_range(age_range, "; it selects the age classes to draw.")
  # age_range selects the age classes of both panels.
  selected_ages <- !is.null(age_range)
  vb_df <- do.call(rbind, Map(function(x, name) {
    keep <- if (is.null(age_range)) seq_along(x$ages) else
      which(x$ages >= age_range[1L] & x$ages <= age_range[2L])
    if (!length(keep))
      stop("age_range contains no age class of ", name, ".", call. = FALSE)
    data.frame(Age = x$ages[keep], Length = x$mean[keep], Model = name)
  }, series, list(model1_name, model2_name)))
  # The fitted ages that the left panel shows.
  shown_ages <- vb_df$Age
  if (is.null(age_range)) age_range <- range(vb_df$Age)
  valid_scalar <- function(x) is.numeric(x) && length(x) == 1L && is.finite(x)
  ages <- seq(age_range[1], age_range[2], by = 0.5)
  if (tail(ages, 1L) < age_range[2L]) ages <- c(ages, age_range[2L])

  all_colors <- cfg$colors
  all_linetypes <- cfg$linetypes
  ref_text <- NULL

  # Add reference VB curve from observed data
  if (!is.null(ref_data)) {
    if (!is.data.frame(ref_data))
      stop("Give ref_data as a data frame with columns 'Age' and 'Length'.", call. = FALSE)
    if (!all(c("Age", "Length") %in% names(ref_data)))
      stop("ref_data must have columns 'Age' and 'Length'.", call. = FALSE)
    ref_data <- as.data.frame(ref_data)[c("Age", "Length")]
    measurement <- function(x) is.null(dim(x)) &&
      ((is.numeric(x) && !any(is.infinite(x))) || (is.logical(x) && all(is.na(x))))
    if (!all(vapply(ref_data, measurement, logical(1))))
      stop("Give finite numeric ages in ref_data$Age and lengths in ref_data$Length. Use NA for missing measurements.",
           call. = FALSE)
    ref_data <- ref_data[stats::complete.cases(ref_data), , drop = FALSE]

    nls_fit <- .acl_fit_growth_reference(ref_data, nls_start)

    if (!is.null(nls_fit)) {
      nls_coef <- stats::coef(nls_fit)
      number <- function(x) .acl_sentence_number(unname(x), 3L)
      # A reference curve needs a positive Linf and k and a finite t0. It is
      # drawn from age t0, or from the youngest plotted age if that is older,
      # to the oldest plotted age (age_range, or the range of the fitted
      # ages), so it needs plotted ages above t0 that span a range.
      if (!valid_scalar(nls_coef["Linf"]) || nls_coef["Linf"] <= 0 ||
          !valid_scalar(nls_coef["k"]) || nls_coef["k"] <= 0 ||
          !valid_scalar(nls_coef["t0"])) {
        warning("The von Bertalanffy curve fitted to ref_data has Linf = ", number(nls_coef["Linf"]),
                ", k = ", number(nls_coef["k"]), " and t0 = ", number(nls_coef["t0"]),
                ", but a reference curve needs a positive Linf and k and a finite t0, so the figure has ",
                "no reference curve. Check the Age and Length values in ref_data, or try other starting ",
                "values with nls_start.", call. = FALSE)
        nls_fit <- NULL
      } else if (nls_coef["t0"] >= age_range[2L]) {
        warning("The von Bertalanffy curve fitted to ref_data has t0 = ", number(nls_coef["t0"]), ", and ",
                if (selected_ages) "the oldest age in age_range" else "the oldest fitted age", " is ",
                number(age_range[2L]), ". The curve is drawn only from age t0 on, so the figure has no ",
                "reference curve. Set age_range to include ages above t0, or check the Age and Length ",
                "values in ref_data.", call. = FALSE)
        nls_fit <- NULL
      } else if (age_range[1L] >= age_range[2L]) {
        # Without age_range, when both fits have the same single age class.
        warning("Both fits have only age class ", number(age_range[1L]), ", so there is no range of ",
                "ages to draw the von Bertalanffy curve fitted to ref_data over, and the figure has no ",
                "reference curve. Set age_range to a range of ages that contains ", number(age_range[1L]),
                ".", call. = FALSE)
        nls_fit <- NULL
      }
    }
    if (!is.null(nls_fit)) {
      # The reference can have a later growth origin than the first plotted
      # age. Include that origin exactly without shortening the model lines.
      reference_ages <- sort(unique(c(max(age_range[1L], nls_coef["t0"]),
                                      ages[ages >= nls_coef["t0"]])))
      ref_curve <- data.frame(
        Age    = reference_ages,
        Length = as.numeric(stats::predict(nls_fit, newdata = data.frame(Age = reference_ages))),
        Model  = ref_name
      )
      vb_df <- rbind(vb_df, ref_curve)

      all_colors[ref_name]    <- ref_color
      all_linetypes[ref_name] <- ref_linetype
      ref_text <- sprintf("%s with asymptotic length (Linf) %.1f and growth rate parameter (k) %.3f per year",
                          ref_name, nls_coef["Linf"], nls_coef["k"])
    }
  }

  p_vb <- ggplot2::ggplot(vb_df, ggplot2::aes(x = Age, y = Length, color = Model, linetype = Model)) +
    ggplot2::geom_line(linewidth = cfg$line_size)
  # Raw age-length pairs of the reference data
  if (!is.null(ref_data) && show_points)
    p_vb <- p_vb +
      ggplot2::geom_point(
        data = ref_data,
        ggplot2::aes(x = Age, y = Length),
        color = ref_color, size = cfg$point_size,
        alpha = point_alpha, inherit.aes = FALSE
      )
  # Observed mean length at age: points named in a shape legend
  has_observed <- !is.null(obs) && nrow(obs) > 0L
  if (has_observed) {
    bars <- obs[is.finite(obs$lower) & is.finite(obs$upper), , drop = FALSE]
    if (nrow(bars)) p_vb <- p_vb + ggplot2::geom_errorbar(data = bars,
      ggplot2::aes(x = age, ymin = lower, ymax = upper), color = ref_color, width = 0, inherit.aes = FALSE)
    obs$Series <- observed_name
    p_vb <- p_vb +
      ggplot2::geom_point(data = obs, ggplot2::aes(x = age, y = mean_length, shape = Series),
                          color = ref_color, size = cfg$point_size, inherit.aes = FALSE) +
      ggplot2::scale_shape_manual(name = NULL, values = stats::setNames(16, observed_name))
  }

  same_years <- isTRUE(all.equal(series[[1L]]$years, series[[2L]]$years))
  sub_txt <- paste(c(
    if (same_years) .acl_growth_subtitle(basis, series[[1L]]$years, series[[1L]]$all_years,
                                         model1$growth_step) else
      paste0(.acl_growth_subtitle(basis, by_time = TRUE), ", mean of the time steps of each fit"),
    ref_text), collapse = "\n")
  # The age axis of each panel labels the first and the last age that the
  # panel shows, also when the two fits have different age classes or the
  # age readings extend beyond them, with unlabelled ticks at the fitted ages
  # of both fits (.acl_vb_axis_ages(), as in plot_VB()). The last age class
  # of a fit is its plus group, marked as in "15+" when no fit has that age
  # as a younger age class.
  fitted_ages <- unlist(lapply(series, function(x) x$ages), use.names = FALSE)
  is_plus <- function(age) all(vapply(series, function(x)
    !any(abs(x$ages - age) < 1e-8) || abs(max(x$ages) - age) < 1e-8, logical(1)))
  plus_ages <- Filter(is_plus, unique(round(vapply(series, function(x) max(x$ages), numeric(1)), 8)))
  age_axis <- function(fitted, drawn) {
    axis_ages <- .acl_vb_axis_ages(fitted, drawn)
    if (!length(axis_ages)) return(NULL)
    tick_text <- .acl_age_axis_labels(NULL, c(fitted_ages, axis_ages))
    .acl_scale_x(NULL, values = c(fitted, drawn), auto_breaks = .acl_age_breaks(axis_ages),
                 labels = function(breaks) {
                   labels <- tick_text(breaks)
                   plus <- vapply(breaks, function(age) !is.na(age) && any(abs(age - plus_ages) < 1e-8),
                                  logical(1))
                   labels[plus] <- paste0(labels[plus], "+")
                   labels
                 }, axis = "age")
  }
  # The left panel shows the fitted ages, the reference curve and the points
  # of ref_data and observed.
  p_vb <- p_vb + age_axis(shown_ages, c(vb_df$Age, if (!is.null(ref_data) && show_points) ref_data$Age,
                                        if (has_observed) obs$age)) +
    ggplot2::scale_color_manual(values = all_colors) +
    ggplot2::scale_linetype_manual(values = all_linetypes) +
    ggplot2::labs(title = .acl_plot_title(title, "compare_growth", model1_name, model2_name),
                  subtitle = sub_txt, caption = if (has_observed) .acl_caption(.acl_observed_caption(obs), 75),
                  x = .acl_lab("x", "age"), y = .acl_lab("y", "growth")) +
    .acl_base_theme() + ggplot2::theme(legend.position = cfg$legend_pos,
                                       plot.caption = ggplot2::element_text(hjust = 0))
  p_vb <- .acl_show_singletons(p_vb, "Model", point_size = cfg$point_size)
  # The legend of the models and of the reference curve comes before the key
  # of the age readings. A legend below or above the left panel lists its
  # keys in one row. With the reference curve, whose name is long, that row
  # can be wider than the panel at the size from acl_figure_size(), so the
  # keys are then listed in one column, with the key of the age readings
  # below them.
  if (has_observed)
    p_vb <- p_vb + ggplot2::guides(colour = ggplot2::guide_legend(order = 1L),
                                   linetype = ggplot2::guide_legend(order = 1L))
  if (cfg$legend_pos %in% c("bottom", "top") && length(all_linetypes) > 2L)
    p_vb <- p_vb + ggplot2::theme(legend.direction = "vertical", legend.box = "vertical",
                                  legend.box.just = "left")

  # Probability of length given age on the same basis and for the same time
  # steps. Heatmap cells sit at fitted ages and length-bin midpoints, on the
  # same axes as the left panel.
  pla_parts <- Map(function(model, x, name) {
    mids <- model$len_mid
    if (any(diff(mids) <= 0))
      stop(name, " must have increasing length-bin midpoints.", call. = FALSE)
    list(pla = .acl_length_given_age(model, basis, x), ages = x$ages, mids = mids)
  }, list(model1, model2), series, list("model1", "model2"))
  # Cell width from the spacing of the ages; edge cells mirror their inner
  # half-width.
  cell_size <- function(x) {
    if (length(x) < 2L) return(rep(1, length(x)))
    half <- diff(x) / 2
    c(half[1L], half) + c(half, half[length(half)])
  }
  # A cell spans its length bin, between the borders of the fit
  # (len_border), so that bins of unequal width meet without gaps or
  # overlaps. The open first and last bins are drawn to the inner border
  # mirrored about their midpoint, as from 0 to 20 for a first bin with
  # midpoint 10 and border 20. A fit without borders takes them halfway
  # between the midpoints.
  cell_bounds <- function(model, mids) {
    n <- length(mids)
    if (n < 2L) return(list(bottom = mids - 0.5, top = mids + 0.5))
    borders <- .acl_len_borders(model, n) %||% ((mids[-1L] + mids[-n]) / 2)
    list(bottom = c(2 * mids[1L] - borders[1L], borders),
         top = c(borders, 2 * mids[n] - borders[n - 1L]))
  }
  pla_df <- do.call(rbind, Map(function(part, model, name) {
    long <- .acl_matrix_long(part$pla, c("Length", "Age", "Probability"))
    bounds <- cell_bounds(model, part$mids)
    long$Width <- cell_size(part$ages)[long$Age]
    long$Bottom <- bounds$bottom[long$Length]
    long$Top <- bounds$top[long$Length]
    long$Height <- long$Top - long$Bottom
    long$Age <- part$ages[long$Age]
    long$Length <- part$mids[long$Length]
    long$Model <- rep(name, nrow(long))
    long
  }, pla_parts, list(model1, model2), list(model1_name, model2_name)))
  if (selected_ages)
    pla_df <- pla_df[pla_df$Age >= age_range[1L] - 1e-8 & pla_df$Age <= age_range[2L] + 1e-8, , drop = FALSE]
  pla_df$Model <- factor(pla_df$Model, levels = c(model1_name, model2_name))

  p_pla <- ggplot2::ggplot(pla_df, ggplot2::aes(x = Age, y = Length, fill = Probability)) +
    ggplot2::geom_tile(ggplot2::aes(y = (Bottom + Top) / 2, width = Width, height = Height)) +
    .acl_fill_continuous(horizontal = cfg$legend_pos %in% c("bottom", "top")) +
    age_axis(pla_df$Age, pla_df$Age) +
    ggplot2::facet_wrap(~Model, ncol = cfg$facet_ncol, scales = cfg$facet_scales) +
    ggplot2::labs(title = "Probability of length given age",
                  x = .acl_lab("x", "age"), y = .acl_lab("y", "length")) +
    .acl_base_theme() + .acl_no_grid() +
    ggplot2::theme(strip.text = ggplot2::element_text(face = "bold"), legend.position = cfg$legend_pos)

  if (requireNamespace("patchwork", quietly = TRUE)) {
    # Keys long enough for the line types of the models and of the
    # reference curve.
    p_vb <- .acl_dashed_key(.acl_tidy_axes(p_vb, 2L), all_linetypes, guides = c("colour", "linetype"))
    p <- patchwork::wrap_plots(p_vb + .acl_panel_title_theme(scale = 0.85),
                               .acl_tidy_axes(p_pla, 2L) + .acl_panel_title_theme(scale = 0.85), ncol = 2)
  } else { p <- p_pla }
  return(p)
}

# Probability of length given age (L x A) of one fit on one basis: the share
# of each age class in each length bin, averaged over the time steps of
# `series` (the result of .acl_growth_series()). For an ACL fit on the
# population basis this is its age-length probability matrix.
.acl_length_given_age <- function(fit, basis, series) {
  info <- list(model = series$model, years = series$all_years, ages = series$ages)
  numbers <- .acl_basis_numbers(fit, basis, info)$numbers
  keep <- match(series$years, series$all_years)
  share <- vapply(keep, function(y) {
    at_age <- numbers[, , y, drop = TRUE]
    dim(at_age) <- dim(numbers)[1:2]
    sweep(at_age, 2L, colSums(at_age), "/")
  }, matrix(0, dim(numbers)[1L], dim(numbers)[2L]))
  dim(share) <- c(dim(numbers)[1:2], length(keep))
  out <- apply(share, c(1L, 2L), mean, na.rm = TRUE)
  out[!is.finite(out)] <- NA_real_
  out
}


# ==========================================================================
# plot_compare_CatL: Observed vs predicted
# ==========================================================================

#' Compare observed and fitted survey indices at length
#'
#' Plots the observed survey index at length together with the fitted index
#' of two fits, one panel per time step, to compare how well they reproduce
#' the length compositions of the survey.
#'
#' @inheritParams plot_compare_ts
#' @param data.CatL Survey index table used for both fits, with a length-bin column
#'   followed by one column of survey indices per time step.
#' @param years Numeric vector of the time steps to show; NULL (default) shows
#'   all of them.
#'   Use for example \code{years = seq(2000, 2018, by = 2)} to show every second
#'   year of YTF_example (2000 to 2019). A value matches a time step of model1 to
#'   within one hundredth of a time step, so monthly times written with three
#'   decimals (2000.083) match.
#' @param facet_ncol Integer or NULL. Number of columns of panels. NULL
#'   (default) uses the global compare_facet_ncol setting, which by default
#'   chooses it from the number of panels.
#' @param facet_scales Character or NULL. Facet scales. NULL (default) uses
#'   the global compare_facet_scales setting ("free_y" unless changed).
#'   Letter case does not matter.
#' @param obs_color Character. Color of the observed points. Default "grey40".
#' @param point_size Numeric or NULL. Size of observed points. NULL uses an
#'   explicit obs_size first, then the comparison point-size override, if set,
#'   or the global point_size setting.
#' @param obs_size Numeric or NULL. Another name for the size of the observed
#'   points; an explicit point_size takes priority when both are supplied.
#' @param obs_alpha Numeric. Transparency of observed points. Default 0.6.
#' @param obs_shape Integer. Shape of observed points. Default 16.
#' @param legend_pos Character or NULL. Position of the legend: "bottom",
#'   "top", "left", "right", "none" or "inside" (in the panel area, at its
#'   center unless theme(legend.position.inside = ) gives another place), in
#'   any letter case. NULL takes compare_legend_pos of acl_theme_set()
#'   (default "bottom").
#' @return A ggplot object.
#' @details The positive observations and missing values must match both
#'   fitted results when the fits store their observations, and the length
#'   bins and time steps that the fits record must match too. Zeros and NA are
#'   left out of the observed points as in fitting; the predicted curves keep
#'   every length of each selected time step and must be finite at every
#'   plotted cell. For a fit saved with \code{save_assessment()} that does not
#'   store its observations, the alignment with the data cannot be fully
#'   checked. Data frames, matrices and tibbles are converted to numbers as in
#'   fitting. The y-axis uses the global survey label, independently of the
#'   catch label. When the survey label is unset, a customized abundance label
#'   is used; otherwise the default is "Survey index". The plotted predictions
#'   are exp(Elog_index), the exponential of the predicted log survey index.
#' @export
#'
#' @examples
#' \donttest{
#' # Fit both models to the last ten years of the example data. The shorter
#' # series and one fishing mortality rate (F) shared by all lengths in each
#' # year keep the ALSCL fit short.
#' x <- YTF_example
#' tables <- c("data.CatL", "data.wgt", "data.mat")
#' x[tables] <- lapply(x[tables], function(tab) tab[, c(1, 12:21)])
#' fit_acl <- run_acl(x, silent = TRUE)
#' fit_alscl <- run_alscl(x, F_structure = "year", silent = TRUE)
#'
#' # All years (default)
#' plot_compare_CatL(fit_acl, fit_alscl, x$data.CatL)
#'
#' # Select specific years
#' plot_compare_CatL(fit_acl, fit_alscl, x$data.CatL,
#'   years = c(2010, 2015, 2019))
#'
#' # Customize layout
#' plot_compare_CatL(fit_acl, fit_alscl, x$data.CatL,
#'   facet_ncol = 5, obs_color = "black", point_size = 2)
#' }
plot_compare_CatL <- function(model1, model2, data.CatL, years = NULL,
                              model1_name = NULL, model2_name = NULL,
                              colors = NULL, linetypes = NULL, line_size = NULL,
                              facet_ncol = NULL, facet_scales = NULL,
                              obs_color = "grey40", obs_size = NULL,
                              obs_alpha = 0.6, obs_shape = 16,
                              legend_pos = NULL, ..., point_size = NULL, title = NULL) {

  renamed <- .acl_renamed(list(...), "plot_compare_CatL")
  if (is.null(line_size)) line_size <- renamed$line_size
  if (missing(facet_ncol) && !is.null(renamed$facet_ncol)) facet_ncol <- renamed$facet_ncol
  if (missing(facet_scales) && !is.null(renamed$facet_scales)) facet_scales <- renamed$facet_scales
  model_names <- .acl_plot_compare_names(model1, model2, model1_name, model2_name)
  model1_name <- model_names[1L]; model2_name <- model_names[2L]
  cfg <- .acl_compare_defaults(colors = colors, linetypes = linetypes,
                               line_size = line_size, point_size = point_size %||% obs_size,
                               legend_pos = legend_pos, facet_ncol = facet_ncol,
                               facet_scales = facet_scales, m1 = model1_name, m2 = model2_name)

  grid <- .acl_plot_comparison_grid(list(model1, model2), data.CatL, midpoints = TRUE)
  year <- grid$year; len_mid <- model1$len_mid; observed <- grid$observed
  if ("Observed" %in% model_names)
    stop("Model names must differ from the observed-series label 'Observed'.", call. = FALSE)
  if (is.null(years)) years <- year
  if (!is.numeric(years) || !length(years) || any(!is.finite(years)))
    stop("years must contain finite numeric values.", call. = FALSE)
  # Times given with three decimals (2000.083 for a monthly step) stand for
  # the time steps of the fits (.acl_time_index()).
  years <- .acl_select_available(.acl_snap_times(years, year, model1$growth_step), year, "years", "data.CatL")
  pred1 <- exp(model1$report$Elog_index); pred2 <- exp(model2$report$Elog_index)
  if (!identical(dim(pred1), dim(observed)) || !identical(dim(pred2), dim(observed)))
    stop("Prediction dimensions do not match data.CatL.", call. = FALSE)
  selected <- match(years, year)
  if (any(!is.finite(pred1[, selected, drop = FALSE])) ||
      any(!is.finite(pred2[, selected, drop = FALSE])))
    stop("Predictions must be finite at every plotted length and time step.", call. = FALSE)

  df_list <- list()
  for (y in years) {
    yi <- which(year == y); if (length(yi) == 0) next
    observed_df <- data.frame(Length = len_mid, Value = observed[, yi], Source = "Observed", Year = y)
    valid <- is.finite(observed_df$Value) & observed_df$Value > 0
    df_list[[length(df_list) + 1]] <- observed_df[valid, , drop = FALSE]
    df_list[[length(df_list) + 1]] <- data.frame(Length = len_mid, Value = pred1[, yi], Source = model1_name, Year = y)
    df_list[[length(df_list) + 1]] <- data.frame(Length = len_mid, Value = pred2[, yi], Source = model2_name, Year = y)
  }
  df <- do.call(rbind, df_list); df$year_fct <- .acl_period_factor(df$Year, year, model1$growth_step)
  color_vals <- c("Observed" = obs_color, cfg$colors)
  has_observed <- any(df$Source == "Observed")
  legend_order <- c(model1_name, model2_name, if (has_observed) "Observed")

  p <- ggplot2::ggplot(df, ggplot2::aes(x = Length, y = Value, color = Source)) +
    ggplot2::geom_point(data = df[df$Source == "Observed", ],
                        size = cfg$point_size, alpha = obs_alpha, shape = obs_shape) +
    ggplot2::geom_line(data = df[df$Source != "Observed", ],
                        ggplot2::aes(linetype = Source), linewidth = cfg$line_size) +
    ggplot2::scale_color_manual(values = color_vals, breaks = legend_order) +
    ggplot2::scale_linetype_manual(values = cfg$linetypes, guide = "none") +
    ggplot2::guides(color = ggplot2::guide_legend(override.aes = list(
      linetype = c(unname(cfg$linetypes), if (has_observed) "blank"),
      shape = c(NA, NA, if (has_observed) obs_shape)))) +
    ggplot2::facet_wrap(~year_fct, ncol = cfg$facet_ncol, scales = cfg$facet_scales) +
    ggplot2::labs(title = .acl_plot_title(title, "compare_CatL", model1_name, model2_name),
                  x = .acl_lab("x", "length"), y = .acl_survey_label(), color = NULL) +
    .acl_scale_x(NULL, n_breaks = .acl_facet_n_breaks(length(years), cfg$facet_ncol, budget = 20),
                 values = len_mid, check_overlap = TRUE, axis = "length") +
    .acl_base_theme() +
    ggplot2::theme(legend.position = cfg$legend_pos,
                   strip.text = ggplot2::element_text(face = "bold"))
  p <- .acl_tidy_axes(p)
  # The models are named in the colour legend, whose keys are long enough
  # for the line type of each model.
  p <- .acl_dashed_key(p, cfg$linetypes, guides = "colour")
  return(p)
}


# ==========================================================================
# plot_compare_metrics: Bar chart
# ==========================================================================

#' Compare the fit statistics of two models
#'
#' Draws the fit statistics of two fits to the same survey data (errors, R
#' squared, percentage error, information criteria and the number of
#' estimated parameters) as bars, one panel per group of statistics, to
#' compare them side by side.
#'
#' @inheritParams plot_compare_ts
#' @param data.CatL Survey index table used for both fits, with a length-bin column
#'   followed by one column of survey indices per time step.
#' @param metrics Character vector selecting which panels to show. Options:
#'   \code{"error"} (root mean squared error, RMSE, and mean absolute error,
#'   MAE), \code{"R2"} (coefficient of determination), \code{"MAPE"} (mean
#'   absolute percentage error), \code{"IC"} (Akaike information criterion,
#'   AIC, Bayesian information criterion, BIC, and the negative
#'   log-likelihood), \code{"npar"} (number of estimated parameters).
#'   NULL (default) shows all five panels, and for example
#'   \code{metrics = c("error", "R2", "IC")} three of them.
#'   Letter case does not matter.
#' @param facet_ncol Integer or NULL. Number of columns of panels. NULL
#'   chooses it from the number of panels, and the legend fills an empty
#'   cell.
#' @param legend_pos Character or NULL. Position of the legend that the
#'   panels share: "bottom" (in the empty cell of the last row when there is
#'   one, otherwise below the panels), "top", "left", "right" or "none", in
#'   any letter case. "inside", which compare_legend_pos of acl_theme_set()
#'   also takes, places the legend as "bottom" does, because a legend that
#'   several panels share cannot be placed inside one of them. NULL takes
#'   compare_legend_pos of acl_theme_set() (default "bottom").
#' @param label_size Numeric. Size in mm (the unit of ggplot2 text sizes) of
#'   the values printed at the ends of the bars. A size below 2.81 mm (8 pt)
#'   is raised to 2.81 mm. Default 3.2 mm (about 9 pt).
#' @param bar_width Numeric. Height of the pair of bars of one statistic, as
#'   a share of its row. Default 0.6.
#' @param bar_alpha Numeric. Bar transparency. Default 0.85.
#' @param ... The deprecated argument name ncol, accepted with a warning.
#' @return A patchwork object (a ggplot object that combines the panels).
#' @details Each panel shows one row of horizontal bars per statistic, the
#'   first model above the second, with each value printed horizontally just
#'   beyond the end of its bar, with three significant digits. The R-squared
#'   axis runs from 0 (or from below 0 for a negative R-squared) to 1 plus
#'   room for the values, and has no tick label above 1. A statistic that
#'   [diagnostic_metrics()] cannot calculate, such as R-squared when the
#'   observed values do not vary, has no bar, and "NA" is printed at the
#'   start of its row.
#'
#'   \code{title} is the title of the whole figure. The titles of the
#'   panels stay when it is removed, because they name the panels.
#' @export
#'
#' @examples
#' \donttest{
#' # Fit both models to the last ten years of the example data. The shorter
#' # series and one fishing mortality rate (F) shared by all lengths in each
#' # year keep the ALSCL fit short.
#' x <- YTF_example
#' tables <- c("data.CatL", "data.wgt", "data.mat")
#' x[tables] <- lapply(x[tables], function(tab) tab[, c(1, 12:21)])
#' fit_acl <- run_acl(x, silent = TRUE)
#' fit_alscl <- run_alscl(x, F_structure = "year", silent = TRUE)
#'
#' # All panels (default)
#' plot_compare_metrics(fit_acl, fit_alscl, x$data.CatL)
#'
#' # Only error and information criteria
#' plot_compare_metrics(fit_acl, fit_alscl, x$data.CatL,
#'   metrics = c("error", "IC"))
#' }
plot_compare_metrics <- function(model1, model2, data.CatL,
                                 model1_name = NULL, model2_name = NULL,
                                 colors = NULL, metrics = NULL,
                                 facet_ncol = NULL, legend_pos = NULL,
                                 label_size = 3.2, bar_width = 0.6,
                                 bar_alpha = 0.85, ..., title = NULL) {

  renamed <- .acl_renamed(list(...), "plot_compare_metrics")
  if (is.null(facet_ncol)) facet_ncol <- renamed$facet_ncol
  model_names <- .acl_plot_compare_names(model1, model2, model1_name, model2_name)
  model1_name <- model_names[1L]; model2_name <- model_names[2L]
  cfg <- .acl_compare_defaults(colors = colors, legend_pos = legend_pos, facet_ncol = facet_ncol,
                               m1 = model1_name, m2 = model2_name)
  # The panels share one legend, which cannot be placed inside one of them:
  # "inside" places it as "bottom" does.
  cfg$legend_pos <- .acl_shared_legend_position(cfg$legend_pos)
  facet_ncol <- cfg$facet_ncol

  calc_fit <- function(model, d) {
    measured <- diagnostic_metrics(d, model)
    metric_names <- c("RMSE", "MAE", "Rsquared", "MAPE", "AIC", "BIC")
    values <- measured$Value[match(metric_names, measured$Metric)]
    names(values) <- c("RMSE", "MAE", "R2", "MAPE", "AIC", "BIC")
    n_par <- .acl_npar(model)
    nll <- as.numeric(model$opt$objective)[1]
    c(values, NLL = nll, npar = n_par)
  }
  .acl_plot_comparison_grid(list(model1, model2), data.CatL)
  f1 <- calc_fit(model1, data.CatL); f2 <- calc_fit(model2, data.CatL)
  df <- data.frame(Metric_Name = rep(names(f1), 2), Metric_Value = c(f1, f2),
                   Model = rep(c(model1_name, model2_name), each = length(f1)))
  base_layers <- .acl_base_theme()
  # patchwork draws a legend at the left in the outer columns of the plots of
  # the first column, where panel titles that start at the left edge of their
  # plot begin and would run under the legend; with such a legend the panel
  # titles start at the panel.
  title_position <- if (identical(cfg$legend_pos, "left")) "panel" else "plot"

  # Horizontal bars, one row per statistic: every value is printed
  # horizontally just beyond the end of its bar (right of a positive bar,
  # left of a negative one), in a row of its own, so that neighbouring values
  # cannot touch. The value axis leaves room for the labels in a panel of the
  # width that acl_figure_size() recommends.
  make_bar <- function(metric_names, title) {
    sub_df <- df[df$Metric_Name %in% metric_names, ]
    sub_df$Metric_Name <- factor(sub_df$Metric_Name, levels = metric_names)
    k <- length(metric_names)
    # The first statistic at the top, and the first model above the second.
    row <- k - as.integer(sub_df$Metric_Name) + 1L
    first <- sub_df$Model == model1_name
    sub_df$Position <- row + ifelse(first, 1, -1) * bar_width / 4
    sub_df$Model <- factor(sub_df$Model, levels = c(model1_name, model2_name))
    # Values with three significant digits, such as "-660" and "12.3".
    sub_df$Label <- .acl_decimal_labels(signif(sub_df$Metric_Value, 3), big.mark = "")
    values <- sub_df$Metric_Value
    known <- is.finite(values)
    negative <- known & values < 0
    positive <- known & values >= 0
    # Width of the panel at the recommended size, without the names of the
    # statistics on the y axis, and the share of it that the labels take.
    text_size <- max(label_size, 8 / ggplot2::.pt)
    char <- 0.6 * text_size * ggplot2::.pt / 72
    tick_names <- if (k > 1L) unlist(strsplit(scales::label_wrap(14)(metric_labels[metric_names]), "\n")) else character()
    tick_width <- if (length(tick_names))
      max(nchar(tick_names)) * 0.6 * (acl_theme("axis_text_size") %||% 10) / 72 + 0.1 else 0
    panel <- max(1, .acl_panel_width(layout_cols) - tick_width)
    share <- function(sel) if (any(sel)) (max(nchar(sub_df$Label[sel])) + 1) * char / panel else 0
    f_hi <- share(positive); f_lo <- share(negative)
    lo <- min(0, values[known]); hi <- max(0, values[known])
    # R-squared runs from 0 (or below 0 for a negative R-squared) to 1,
    # plus room for the labels; its axis has no tick label above 1.
    r_squared <- identical(metric_names, "R2")
    if (r_squared && hi <= 1) hi <- 1
    span <- if (hi > lo) hi - lo else 1
    total <- span / max(0.3, 1 - f_lo - f_hi - 0.04)
    upper <- if (any(positive)) max(hi, max(values[positive]) + f_hi * total) + 0.02 * total else hi
    lower <- if (any(negative)) min(lo, min(values[negative]) - f_lo * total) - 0.02 * total else lo
    if (upper <= lower) upper <- lower + 1
    sub_df$hjust <- ifelse(negative, 1, 0)
    # A statistic that is undefined, such as R-squared for constant
    # observations, has no bar and reads "NA" at zero, the start of the bars.
    sub_df$Text <- ifelse(!known | is.na(sub_df$Label), " NA",
                          ifelse(negative, paste0(sub_df$Label, " "), paste0(" ", sub_df$Label)))
    sub_df$Text_x <- ifelse(known, sub_df$Metric_Value, 0)
    ggplot2::ggplot(sub_df, ggplot2::aes(x = Metric_Value, y = Position, fill = Model)) +
      ggplot2::geom_col(orientation = "y", alpha = bar_alpha, width = bar_width / 2, na.rm = TRUE) +
      ggplot2::geom_text(ggplot2::aes(x = Text_x, label = Text, hjust = hjust), vjust = 0.5,
                         size = text_size, na.rm = TRUE, family = acl_theme("font_family")) +
      (if (any(negative) && any(positive))
        ggplot2::geom_vline(xintercept = 0, colour = acl_theme("hline_color") %||% "grey55",
                            linewidth = .acl_reference_linewidth)) +
      ggplot2::scale_fill_manual(values = cfg$colors) +
      ggplot2::scale_x_continuous(limits = c(lower, upper), expand = ggplot2::expansion(0),
        breaks = if (r_squared) function(limits) {
          breaks <- pretty(c(limits[1L], min(limits[2L], 1)))
          breaks[breaks >= limits[1L] & breaks <= 1]
        } else ggplot2::waiver()) +
      # Full names of the statistics; a panel of one statistic names it in
      # its title and needs no tick label.
      ggplot2::scale_y_continuous(breaks = if (k > 1L) seq_len(k) else NULL,
        labels = if (k > 1L) scales::label_wrap(14)(rev(unname(metric_labels[metric_names]))) else NULL,
        limits = c(0.5, k + 0.5), expand = ggplot2::expansion(0)) +
      ggplot2::labs(title = .acl_wrap_text(title, 28), x = NULL, y = NULL) +
      base_layers + .acl_panel_title_theme(scale = 0.7, position = title_position) +
      ggplot2::theme(legend.position = "none") +
      if (k == 1L) ggplot2::theme(axis.ticks.y = ggplot2::element_blank())
  }
  metric_labels <- c(RMSE = "Root mean squared error", MAE = "Mean absolute error", R2 = "R-squared",
                     MAPE = "Mean absolute percentage error", AIC = "Akaike information criterion",
                     BIC = "Bayesian information criterion", NLL = "Negative log-likelihood",
                     npar = "Number of estimated parameters")

  # Define available panels
  all_panels <- list(
    error = list(metrics = c("RMSE", "MAE"),        title = "Prediction error of the survey index"),
    R2    = list(metrics = "R2",                     title = "R-squared"),
    MAPE  = list(metrics = "MAPE",                   title = "Mean absolute percentage error (%)"),
    IC    = list(metrics = c("AIC", "BIC", "NLL"),   title = "Information criteria and negative log-likelihood"),
    npar  = list(metrics = "npar",                   title = "Number of estimated parameters")
  )

  # Select panels; names in any letter case.
  metrics <- if (is.null(metrics)) names(all_panels) else
    .acl_select_available(.acl_canonical(metrics, names(all_panels)), names(all_panels), "metrics",
                          "the panels error, R2, MAPE, IC and npar")
  # Columns of the figure, for the room of the value labels.
  layout_cols <- if (!is.null(facet_ncol)) facet_ncol else
    .acl_facet_columns(max(1L, length(intersect(metrics, names(all_panels)))))
  panels <- list()
  for (m in metrics) panels[[m]] <- make_bar(all_panels[[m]]$metrics, all_panels[[m]]$title)

  if (requireNamespace("patchwork", quietly = TRUE)) {
    n <- length(panels)
    nc <- if (!is.null(facet_ncol)) facet_ncol else .acl_facet_columns(n)
    # Add legend to last panel for collection
    panels[[length(panels)]] <- panels[[length(panels)]] +
      ggplot2::theme(legend.position = .acl_collected_legend_position(cfg$legend_pos)) +
      ggplot2::guides(fill = ggplot2::guide_legend(title = NULL))
    cells <- lapply(panels, .acl_tidy_axes, outer_cols = nc)
    # The legend fills the empty cell of the last row.
    if (n %% nc != 0L && identical(cfg$legend_pos, "bottom"))
      cells <- c(cells, list(patchwork::guide_area() + .acl_plot_theme()))
    p <- patchwork::wrap_plots(cells, ncol = nc) +
      patchwork::plot_annotation(
        title = .acl_plot_title(title, "compare_metrics", model1_name, model2_name),
        theme = .acl_annotation_theme(cfg$legend_pos)) +
      patchwork::plot_layout(guides = "collect")
  } else { p <- panels[[1]] }
  return(p)
}


# Survey catchability at length of one fit for the catchability plots
# (plot_compare_selectivity() and plot_survey_catchability()): a vector with
# one value per length bin, or, when catchability supplied by length and time
# step differs among time steps, a matrix with one column for each distinct
# curve in time order. The attribute "curve" then gives the column of each
# time step. The recipe gives survey_q or sel_L50 and sel_L95; a fit without
# them in a recipe is read from the data of its TMB object, or of its rebuilt
# recipe (.acl_fit_data()), as the survey catchability of derived outputs is
# (.acl_data_catchability()): by length and time step (log_q_LY) first, and
# every value from zero up, so that supplied catchability above one is kept.
.acl_plot_catchability <- function(model) {
  lengths <- model$len_mid
  if (!is.numeric(lengths) || !length(lengths) || any(!is.finite(lengths)))
    stop("Catchability plots require finite fitted length midpoints.", call. = FALSE)
  # Catchability by length and time step: one curve for each distinct column,
  # in time order.
  curves <- function(q) {
    # Comparison plots also accept older records with no time labels.
    if (!ncol(q) || (!is.null(model$year) && ncol(q) != length(model$year)))
      stop("Survey catchability by time step does not match the time steps of fit.", call. = FALSE)
    # Use the same 15 significant digits to identify curves and assign
    # periods. Binary round-off (e.g. 0.1 + 0.2 versus 0.3) must not leave
    # a curve with no period. Draw the original values of its first period.
    key <- apply(q, 2L, function(x) paste(sprintf("%.15g", x), collapse = " "))
    first <- !duplicated(key)
    distinct <- unname(q[, first, drop = FALSE])
    if (ncol(distinct) == 1L) return(as.numeric(distinct))
    attr(distinct, "curve") <- match(key, key[first])
    distinct
  }
  args <- model$recipe$args
  if (!is.null(args[["survey_q"]])) {
    # Survey catchability at length supplied directly; it can exceed one.
    q <- args[["survey_q"]]
    by_time <- length(dim(q)) == 2L && ncol(q) > 1L
    if (!is.numeric(q) || length(dim(q)) > 2L ||
        (if (by_time) nrow(q) else length(q)) != length(lengths) ||
        any(!is.finite(q)) || any(q <= 0))
      stop("The saved recipe must have one finite positive survey_q value per length midpoint.",
           call. = FALSE)
    if (!by_time) return(as.numeric(q))
    return(curves(q))
  }
  if (!is.null(args[["sel_L50"]]) && !is.null(args[["sel_L95"]])) {
    valid_scalar <- function(x) is.numeric(x) && length(x) == 1L && is.finite(x)
    if (!valid_scalar(args[["sel_L50"]]) || !valid_scalar(args[["sel_L95"]]) ||
        args[["sel_L95"]] <= args[["sel_L50"]])
      stop("The saved recipe must have finite sel_L50 and sel_L95 with sel_L95 greater than sel_L50.",
           call. = FALSE)
    return(exp(stats::plogis(log(19) * (lengths - args[["sel_L50"]]) /
                               (args[["sel_L95"]] - args[["sel_L50"]]), log.p = TRUE)))
  }
  q <- .acl_data_catchability(.acl_fit_data(model))
  if (is.null(q) || length(q$length) != length(lengths))
    stop("Catchability plots require a complete saved recipe or fitted log_q values matching the length midpoints.",
         call. = FALSE)
  if (!is.null(q$length_time)) return(curves(q$length_time))
  q$length
}

# ==========================================================================
# plot_compare_selectivity
# ==========================================================================

#' Compare supplied survey catchability at length
#'
#' Draws the survey catchability at length of two fits in one panel and
#' connects the supplied values directly, without rescaling them. Survey
#' catchability is a fixed input of the models, not an estimated fishery
#' selectivity.
#' @inheritParams plot_compare_ts
#' @param point_size Numeric or NULL. Point size. NULL inherits the comparison
#'   point-size override, if set, or the global point_size setting.
#' @param ... The deprecated argument name linewidth, accepted with a warning.
#' @return A ggplot object.
#' @details A fit saved with \code{save_assessment()} is drawn without
#'   refitting. Survey catchability is computed from sel_L50 and sel_L95 of its
#'   recipe at the fitted length midpoints, or taken from its survey_q when the
#'   fit used survey catchability at length supplied directly. A fit without a
#'   recipe uses the catchability in the data of its live TMB object: log_q_LY,
#'   by length and time step, when present, and log_q otherwise. Every value
#'   from zero up is drawn, including values above one. When survey
#'   catchability differs among time steps, one line is drawn for each distinct
#'   curve and a caption says so. For plotting, values that agree to 15
#'   significant digits share a curve. The survey selectivity at age
#'   (survey_q_age) is not shown.
#' @examples
#' \donttest{
#' # Fit both models to the last ten years of the example data. The shorter
#' # series and one fishing mortality rate (F) shared by all lengths in each
#' # year keep the ALSCL fit short.
#' x <- YTF_example
#' tables <- c("data.CatL", "data.wgt", "data.mat")
#' x[tables] <- lapply(x[tables], function(tab) tab[, c(1, 12:21)])
#' fit_acl <- run_acl(x, silent = TRUE)
#' fit_alscl <- run_alscl(x, F_structure = "year", silent = TRUE)
#' plot_compare_selectivity(fit_acl, fit_alscl)
#' }
#' @export
plot_compare_selectivity <- function(model1, model2,
                                     model1_name = NULL, model2_name = NULL,
                                     colors = NULL, linetypes = NULL, line_size = NULL, ...,
                                     point_size = NULL, title = NULL) {

  renamed <- .acl_renamed(list(...), "plot_compare_selectivity")
  if (is.null(line_size)) line_size <- renamed$line_size
  .acl_plot_compare_fits(model1, model2)
  model_names <- .acl_plot_compare_names(model1, model2, model1_name, model2_name)
  model1_name <- model_names[1L]; model2_name <- model_names[2L]
  cfg <- .acl_compare_defaults(colors = colors, linetypes = linetypes,
                               line_size = line_size, point_size = point_size,
                               m1 = model1_name, m2 = model2_name)

  q1 <- .acl_plot_catchability(model1); q2 <- .acl_plot_catchability(model2)
  varying <- is.matrix(q1) || is.matrix(q2)
  if (!varying) {
    df <- rbind(data.frame(Length = model1$len_mid, Selectivity = q1, Model = model1_name),
                data.frame(Length = model2$len_mid, Selectivity = q2, Model = model2_name))
  } else {
    # Survey catchability that changes over time: one line per distinct curve.
    curves <- function(model, q, name) {
      q <- as.matrix(q)
      data.frame(Length = rep(model$len_mid, ncol(q)), Selectivity = as.vector(q), Model = name,
                 Curve = paste(name, rep(seq_len(ncol(q)), each = nrow(q))))
    }
    df <- rbind(curves(model1, q1, model1_name), curves(model2, q2, model2_name))
  }

  p <- ggplot2::ggplot(df, ggplot2::aes(x = Length, y = Selectivity, color = Model, linetype = Model)) +
    (if (varying) ggplot2::geom_line(ggplot2::aes(group = Curve), linewidth = cfg$line_size) else
      ggplot2::geom_line(linewidth = cfg$line_size)) +
    ggplot2::geom_point(size = cfg$point_size) +
    ggplot2::scale_color_manual(values = cfg$colors) +
    ggplot2::scale_linetype_manual(values = cfg$linetypes) +
    ggplot2::labs(title = .acl_plot_title(title, "compare_sel", model1_name, model2_name),
                  x = .acl_lab("x", "length"), y = .acl_lab("y", "survey_q")) +
    .acl_scale_x(NULL, n_breaks = 10, values = df$Length, axis = "length") +
    .acl_base_theme() + ggplot2::theme(legend.position = cfg$legend_pos)
  if (varying) p <- p + ggplot2::labs(
    caption = "Survey catchability supplied by time step, with one line for each distinct curve of a fit.")
  p <- .acl_tidy_axes(p)
  # Keys long enough for the line type of each model on both sides of the
  # point.
  p <- .acl_dashed_key(p, cfg$linetypes, guides = c("colour", "linetype"), point = TRUE)
  return(p)
}


# ==========================================================================
# plot_compare_F_ts
# ==========================================================================

#' Compare the fishing mortality rate by time step
#'
#' Plots one summary of the fishing mortality rate (F) per time step for each
#' of two fits, on the same axes. F stays a rate per time step, so quarterly
#' fits are not converted to annual rates. The y-axis label gives the time
#' basis of the rate, and the caption states the groups that each summary
#' covers.
#'
#' @inheritParams plot_compare_ts
#' @param method Character. How F is summarized over the groups of each time
#'   step: \code{"apical"} (default), the maximum over ages or length bins, or
#'   \code{"mean"}, the unweighted arithmetic mean. Apical F is the maximum F
#'   over ages, so the y axis of the default is labelled "Apical fishing
#'   mortality rate" when both maxima are over ages, "Maximum fishing mortality
#'   rate over length bins" when both are over length bins and "Maximum fishing
#'   mortality rate" otherwise. Letter case does not matter.
#' @param basis Character. The groups over which F is summarized.
#'   \code{"native"} (default) uses the F matrix that each model estimates: F at
#'   age for ACL and F at length for ALSCL. An ACL summary and an ALSCL summary
#'   then cover different groups. An unweighted mean depends on the number of
#'   low-F groups, and a maximum over ages need not equal a maximum over length
#'   bins, because F at age combines survival across lengths. Read the time
#'   pattern of such a pair, not the difference in level.
#'   \code{"age"} uses F at age for both fits: \code{report$F} for ACL and the
#'   derived \code{report$FA} for ALSCL. ALSCL F at age is a summary of
#'   survival by age, not the F that the model applies, which is F at length.
#'   When M varies with length, it can be lower than F at every length of the
#'   age class and can be negative (see \code{\link{extract_estimates}}); the
#'   y axis then extends below zero. Only the fitted ages and the time
#'   steps present in both fits are summarized. ALSCL F at age covers every age
#'   and time step when the report contains the inputs described in
#'   \code{\link{extract_estimates}}. If these inputs are missing, the
#'   comparison omits the plus group and last time step in both fits.
#'   Letter case does not matter.
#' @param point_size Numeric or NULL. Point size. NULL inherits the comparison
#'   point-size override, if set, or the global point_size setting.
#' @param ... The deprecated argument name linewidth, accepted with a warning.
#' @return A ggplot object. With the global y_zero setting (TRUE under the
#'   default style) the y axis includes zero; it starts at zero unless the
#'   plotted values are negative.
#' @details No survey observation informs F in the last time step, nor in
#'   any time step from the last one with a survey observation on, so F in
#'   these time steps is a prediction (see [extract_estimates()]). They are
#'   drawn as dotted lines with open points, because the two models already
#'   differ by line type, and a caption says so.
#'
#'   F is a rate per time step, so the two fits must have the same time step
#'   with either basis; fits with different time steps, such as an annual and
#'   a quarterly fit, give an error. Plot each of them with
#'   [plot_fishing_mortality()], or fit both with the same growth_step.
#'   The axis aligns rounded times as in [plot_compare_ts()]. With
#'   \code{basis = "age"}, times match to within one hundredth of a time
#'   step. Two times of model2 that match one time step of model1 are an error.
#' @examples
#' \donttest{
#' # Fit both models to the last ten years of the example data. The shorter
#' # series and one fishing mortality rate (F) shared by all lengths in each
#' # year keep the ALSCL fit short.
#' x <- YTF_example
#' tables <- c("data.CatL", "data.wgt", "data.mat")
#' x[tables] <- lapply(x[tables], function(tab) tab[, c(1, 12:21)])
#' fit_acl <- run_acl(x, silent = TRUE)
#' fit_alscl <- run_alscl(x, F_structure = "year", silent = TRUE)
#'
#' # Largest fishing mortality rate over ages (ACL) or lengths (ALSCL) in
#' # each year
#' plot_compare_F_ts(fit_acl, fit_alscl)
#'
#' # Mean fishing mortality rate at age over the ages that both fits share
#' plot_compare_F_ts(fit_acl, fit_alscl, method = "mean", basis = "age")
#' }
#' @export
plot_compare_F_ts <- function(model1, model2,
                              model1_name = NULL, model2_name = NULL,
                              method = c("apical", "mean"),
                              colors = NULL, linetypes = NULL, line_size = NULL, ..., point_size = NULL,
                              basis = c("native", "age"), title = NULL) {

  renamed <- .acl_renamed(list(...), "plot_compare_F_ts")
  if (is.null(line_size)) line_size <- renamed$line_size
  method <- .acl_match_choice(method, partial = TRUE)
  basis <- .acl_match_choice(basis, partial = TRUE)
  .acl_plot_compare_fits(model1, model2)
  model_names <- .acl_plot_compare_names(model1, model2, model1_name, model2_name)
  model1_name <- model_names[1L]; model2_name <- model_names[2L]
  cfg <- .acl_compare_defaults(colors = colors, linetypes = linetypes,
                               line_size = line_size, point_size = point_size,
                               m1 = model1_name, m2 = model2_name)
  summarize <- function(Fmat) if (method == "apical") apply(Fmat, 2, max) else colMeans(Fmat)
  summary_name <- if (method == "apical") "maximum" else "mean"

  get_F <- function(m, mname) {
    Fmat <- if (!is.null(m$report$FL)) m$report$FL else m$report[["F"]]
    years <- .acl_native_F_years(m, Fmat, mname, !is.null(m$report$FL))
    list(data = data.frame(Year = years, MeanF = summarize(Fmat), Model = mname),
         groups = paste(nrow(Fmat), if (!is.null(m$report$FL)) "length bins" else "ages"))
  }
  # F at age with its fitted ages and time steps. ALSCL F at age (FA) is
  # completed only when .acl_F_at_age() can reconstruct the missing cells.
  get_F_age <- function(m, mname) {
    alscl <- !is.null(m$report$FL)
    completed <- if (alscl) .acl_F_at_age(m)
    Fmat <- if (alscl) (if (is.null(completed)) m$report$FA else completed$FA) else m$report[["F"]]
    short <- alscl && !isTRUE(completed$complete)
    if (!is.matrix(Fmat) || !is.numeric(Fmat) || !nrow(Fmat) || !ncol(Fmat) ||
        any(!is.finite(Fmat)))
      stop(mname, " has no finite F-at-age matrix (", if (alscl) "report$FA" else "report$F",
           "), which basis = \"age\" needs. Use basis = \"native\".", call. = FALSE)
    years <- .acl_plot_year(m, ncol(Fmat) + short, mname)
    ages <- .acl_fitted_ages(m, nrow(Fmat), plus_group = !short)
    if (is.null(ages))
      stop(mname, " has no age metadata matching its F-at-age matrix, so basis = \"age\" ",
           "cannot match ages between the fits. Use basis = \"native\".", call. = FALSE)
    list(F = Fmat, years = years[seq_len(ncol(Fmat))], ages = ages,
         plus = if (short) rep(FALSE, length(ages)) else seq_along(ages) == length(ages))
  }

  # Read each matrix first so that malformed dimensions are reported
  # before comparing the time steps of the two fits.
  calendar_for_F <- function() .acl_compare_calendar(model1, model2, model_names, "plot_compare_F_ts")
  # F from the last time step with a survey observation on is predicted. It
  # is marked on the time steps of each fit before aligning the two axes.
  predicted <- function(model, years) .acl_predicted_F_times(model, years)

  if (basis == "native") {
    f1 <- get_F(model1, model1_name); f2 <- get_F(model2, model2_name)
    calendar <- calendar_for_F()
    f1$data$extrapolated <- predicted(model1, f1$data$Year)
    f2$data$extrapolated <- predicted(model2, f2$data$Year)
    f1$data$Year <- calendar$years[[1L]]
    f2$data$Year <- calendar$years[[2L]]
    df <- rbind(f1$data, f2$data)
    caption <- paste0(model1_name, " takes the ", summary_name, " across ", f1$groups, " and ",
                      model2_name, " the ", summary_name, " across ", f2$groups, ".")
  } else {
    a1 <- get_F_age(model1, model1_name); a2 <- get_F_age(model2, model2_name)
    calendar <- calendar_for_F()
    key <- function(x) round(x, 8)
    ages <- intersect(key(a1$ages), key(a2$ages))
    # An age that is a plus group in only one fit covers different fish.
    same_kind <- a1$plus[match(ages, key(a1$ages))] == a2$plus[match(ages, key(a2$ages))]
    ages <- ages[same_kind]
    # The time steps that both fits share: each time step of the second fit
    # matches at most one time step of the first, within one hundredth of a
    # time step (.acl_time_index()).
    match2 <- .acl_time_index(a2$years, a1$years, calendar$step, unique = TRUE,
                              what = paste("time steps of", model2_name), where = model1_name)
    columns2 <- which(!is.na(match2)); columns1 <- match2[columns2]
    if (!length(ages) || !length(columns1))
      stop("basis = \"age\" needs at least one fitted age and one time step present in both fits. ",
           "The fits share ", length(ages), " age(s) and ", length(columns1),
           " time step(s). Use basis = \"native\".", call. = FALSE)
    age_summary <- function(a, columns, model, mname) {
      Fmat <- a$F[match(ages, key(a$ages)), columns, drop = FALSE]
      data.frame(Year = calendar$years[[1L]][columns1], MeanF = summarize(Fmat), Model = mname,
                 extrapolated = predicted(model, a$years[columns]))
    }
    df <- rbind(age_summary(a1, columns1, model1, model1_name), age_summary(a2, columns2, model2, model2_name))
    plus <- any(a1$plus[match(ages, key(a1$ages))])
    caption <- paste0("Both fits take the ", summary_name, " across ", length(ages),
      if (length(ages) == 1L) " age (" else " ages (", min(ages),
      if (length(ages) > 1L) paste0(" to ", max(ages), if (plus) "+"), ") in the ",
      length(columns1), " time steps that they share.")
  }
  bases <- unique(c(.acl_rate_basis(model1), .acl_rate_basis(model2)))
  rate_basis <- if (length(bases) == 1L) bases else "per time step"
  # Apical F is a maximum over ages. A maximum over length bins is named as
  # such, and the caption names both groups when the two fits differ.
  by_length <- if (basis == "age") c(FALSE, FALSE) else
    c(!is.null(model1$report$FL), !is.null(model2$report$FL))
  F_name <- if (method == "mean") "Mean fishing mortality rate" else
    if (!any(by_length)) "Apical fishing mortality rate" else
      if (all(by_length)) "Maximum fishing mortality rate over length bins" else "Maximum fishing mortality rate"
  ylab <- .acl_wrap_ylab(paste0(F_name, " (", rate_basis, ")"))
  # With one shared time step the existing point layer is sufficient.
  lines <- df[!.acl_singleton_rows(df, "Model"), , drop = FALSE]
  p <- ggplot2::ggplot(df, ggplot2::aes(x = Year, y = MeanF, color = Model, linetype = Model)) +
    ggplot2::geom_line(data = lines, linewidth = cfg$line_size) +
    ggplot2::geom_point(size = cfg$point_size) +
    ggplot2::scale_color_manual(values = cfg$colors, limits = model_names) +
    ggplot2::scale_linetype_manual(values = cfg$linetypes, limits = model_names) +
    ggplot2::labs(title = .acl_plot_title(title, "compare_F_ts", model1_name, model2_name),
                  x = .acl_lab("x", "year"), y = ylab, caption = caption) +
    .acl_base_theme() + .acl_scale_x(values = df$Year, time = TRUE, time_step = calendar$step) + .acl_y_zero() +
    ggplot2::theme(legend.position = cfg$legend_pos)
  p <- .acl_mark_predicted(p, "Year", "Model", linetype = "dotted")
  p <- .acl_tidy_axes(p)
  # Keys long enough for the line type of each model on both sides of the
  # point.
  p <- .acl_dashed_key(p, cfg$linetypes, guides = c("colour", "linetype"), point = TRUE)
  return(p)
}


#' Deprecated name of plot_compare_F_ts()
#'
#' Deprecated alias of \code{\link{plot_compare_F_ts}()}, which summarizes F
#' per time step without converting quarterly rates to annual rates. The
#' alias warns once per session and will be removed.
#'
#' @param ... Arguments passed to \code{plot_compare_F_ts()}.
#' @return A ggplot object.
#' @export
plot_compare_annual_F <- function(...) {
  .acl_deprecated_function("plot_compare_annual_F")
  plot_compare_F_ts(...)
}
