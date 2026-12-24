#' Read the ALSCL plot theme settings
#'
#' Returns the global settings that all ALSCL plot functions read, including
#' the comparison plots, such as titles, axis labels, font family, colors,
#' line sizes and the style of comparison plots; \code{\link{acl_theme_set}()}
#' changes them in one place. The default style, \code{style = "default"},
#' draws stock size, fishing mortality, recruitment and catch each in its own
#' color, draws total recruitment and total catch as bars, starts the y axis
#' of these plots at zero, and uses bold left-aligned titles and facet labels
#' without boxes. \code{style = "classic"} uses the npg palette, centered
#' plain titles, lines for every series and grey boxed facet labels.
#' \code{\link{theme_acl}()} and \code{\link{acl_palette}()} give your own
#' ggplots the same look.
#'
#' @section Common settings:
#' \preformatted{
#' # View current settings
#' acl_theme()
#'
#' # The classic style, then back to the default style
#' acl_theme_set(style = "classic")
#' acl_theme_set(style = "default")
#'
#' # Change just one thing
#' acl_theme_set(font_family = "Times New Roman")
#' acl_theme_set(base_theme = "theme_classic")
#' acl_theme_set(compare_line_size = 2)
#'
#' # Colors and line types of the two fits in comparison plots
#' acl_theme_set(
#'   compare_colors = c("steelblue", "tomato"),
#'   compare_linetypes = c("solid", "dashed")
#' )
#'
#' # Two ACL fits of the same survey data, with M = 0.2 (the setting of
#' # YTF_example) and M = 0.3
#' result1 <- run_acl(YTF_example, silent = TRUE)
#' result2 <- run_acl(YTF_example, M = 0.3, silent = TRUE)
#' acl_theme_set(
#'   compare_colors = c("M=0.2" = "blue", "M=0.3" = "red")
#' )
#' plot_compare_ts(result1, result2,
#'   model1_name = "M=0.2", model2_name = "M=0.3")
#'
#' # Colors for one plot only, without changing the global settings
#' plot_compare_ts(result1, result2,
#'   model1_name = "Run A", model2_name = "Run B",
#'   colors = c("darkgreen", "purple"))
#'
#' # All plots return ggplot objects, so ggplot2 layers can be added
#' plot_compare_ts(result1, result2) +
#'   ggplot2::theme(legend.position = "top", legend.direction = "horizontal") +
#'   ggplot2::labs(title = "My Title")
#'
#' # Reset to defaults
#' acl_theme_reset()
#' }
#'
#' @name acl_theme
NULL

# ---------------------------------------------------------------------------
# Choice arguments: values out of a fixed set, in any letter case. Defined
# first, because the palette defaults below use them when the package loads.
# ---------------------------------------------------------------------------

# Positions in `choices` of the values `x`, 0 where a value matches none.
# Letter case does not matter, unless two choices differ only by case: such
# a set is matched with case. With `partial = TRUE` the start of a choice
# matches too when it is the start of no other choice, as in match.arg(); a
# complete match comes first.
.acl_choice_position <- function(x, choices, partial = FALSE) {
  if (!is.character(x)) return(integer(length(x)))
  if (!anyDuplicated(tolower(choices))) {
    x <- tolower(x)
    choices <- tolower(choices)
  }
  if (partial) pmatch(x, choices, nomatch = 0L, duplicates.ok = TRUE) else match(x, choices, nomatch = 0L)
}

# One value out of a fixed set of character strings, or with `several =
# TRUE` one or more values, matched by .acl_choice_position(): "sbl" gives
# "SBL". The result holds the values of `choices`, as the functions use and
# store them. As in match.arg(), `choices` can be left out to take the
# default of the argument `x` of the calling function; a value identical to
# the choices (an argument left at its default) gives the first choice, or
# all of them with several = TRUE, and NULL gives the first choice. Anything
# else is an error that lists the choices.
.acl_match_choice <- function(x, choices, arg = NULL, several = FALSE, partial = FALSE) {
  if (is.null(arg)) arg <- deparse1(substitute(x))
  if (missing(choices)) {
    caller <- sys.parent()
    choices <- eval(formals(sys.function(caller))[[as.character(substitute(x))]],
                    envir = sys.frame(caller))
  }
  if (is.null(x)) return(choices[1L])
  if (identical(x, choices)) return(if (several) choices else choices[1L])
  usable <- is.character(x) && length(x) >= 1L && (several || length(x) == 1L)
  position <- if (usable) .acl_choice_position(x, choices, partial) else 0L
  if (usable && all(position > 0L)) return(choices[position])
  unknown <- if (usable) unique(x[position == 0L & !is.na(x)]) else character()
  stop(arg, " must be ", if (several) "one or more of " else "one of ",
       paste0("\"", choices, "\"", collapse = ", "),
       if (!anyDuplicated(tolower(choices))) " in any letter case",
       if (length(unknown)) paste0(", not ", paste0("\"", unknown, "\"", collapse = ", ")), ".",
       call. = FALSE)
}

# The values of `x` that match a choice (.acl_choice_position()) replaced
# by that choice. Other values, and values that are not text, are returned
# unchanged, for arguments that also take other values or that the caller
# checks with a message of its own.
.acl_canonical <- function(x, choices, partial = FALSE) {
  if (!is.character(x) || !length(x)) return(x)
  position <- .acl_choice_position(x, choices, partial)
  x[position > 0L] <- choices[position[position > 0L]]
  x
}

# A legend position given as text, in any letter case. Other values, such as
# a position inside the panel given as two numbers, are left to ggplot2.
.acl_legend_positions <- c("bottom", "top", "left", "right", "none", "inside")
.acl_legend_position <- function(x) .acl_canonical(x, .acl_legend_positions)

# The entries of a selection (`requested`) that occur among the `available`
# values, as those values, in the order requested and without repeats;
# numbers match within rounding error. Entries that do not occur are named
# in a warning, and a selection of which none occurs is an error. `what`
# names the selection and `where` what it selects from.
.acl_select_available <- function(requested, available, what, where) {
  position <- if (is.numeric(requested) && is.numeric(available))
    vapply(requested, function(x) {
      hit <- which(abs(available - x) <= 1e-8 * max(1, abs(x)))
      if (length(hit)) hit[1L] else NA_integer_
    }, integer(1)) else match(requested, available)
  unused <- unique(requested[is.na(position)])
  shown <- paste(vapply(unused, function(x) format(x, digits = 15), character(1)), collapse = ", ")
  if (all(is.na(position)))
    stop("No requested ", what, " occur in ", where, " (", shown, ").", call. = FALSE)
  if (length(unused))
    warning("Left out ", what, " that do not occur in ", where, ": ", shown, ".", call. = FALSE)
  available[unique(position[!is.na(position)])]
}

# The scales argument of facet_wrap(), in any letter case.
.acl_facet_scale_names <- c("fixed", "free_x", "free_y", "free")
.acl_facet_scales <- function(x, arg = "facet_scales") .acl_match_choice(x, .acl_facet_scale_names, arg)

# ---------------------------------------------------------------------------
# Default configuration (internal)
# ---------------------------------------------------------------------------
# Categorical palettes: "default", the colors of the default style, and
# the ggsci palettes. Semantic roles follow from the palette.
.acl_palette_names <- c("default", "npg", "aaas", "nejm", "lancet", "jama")

# Colors of the default style: one per quantity family, a neutral primary
# color, an accent for observations, and the categorical palette.
.acl_default_colors <- list(
  stock = "#047c6c", F = "#ed5f26", recruitment = "#28b3e8", catch = "#002b5f",
  palette = c("#002b5f", "#eb5c24", "#00b29d", "#fda500", "#6eb5d2", "#6eb200",
              "#28b3e8", "#047c6c"),
  retro_peels = c("#252525", "#525252", "#737373", "#969696", "#bdbbbb"),
  ramp = c("#d6ecf5", "#002b5f"))

.acl_palette <- function(palette = "default", n = NULL) {
  palette <- .acl_palette_name(palette)
  cols <- switch(palette,
    default = .acl_default_colors$palette,
    npg = ggsci::pal_npg("nrc")(10),
    aaas = ggsci::pal_aaas("default")(10),
    nejm = ggsci::pal_nejm("default")(8),
    lancet = ggsci::pal_lancet("lanonc")(9),
    jama = ggsci::pal_jama("default")(7))
  if (is.null(n)) return(cols)
  # Interpolate beyond the native palette size instead of recycling.
  if (n <= length(cols)) cols[seq_len(n)] else grDevices::colorRampPalette(cols)(n)
}

# ALSCL 2.5.0 named the default style and its palette "standard". The former
# name is mapped to "default" with the once-per-session warning of
# deprecations.R; palette names are matched without regard to case.
.acl_former_default <- function(value, arg) {
  if (!is.character(value) || length(value) != 1L || is.na(value) || tolower(value) != "standard")
    return(value)
  .acl_deprecated_message(paste0("theme.", arg, "_standard"), sprintf(
    "%s = \"standard\" is the name used in ALSCL 2.5.0; use %s = \"default\".", arg, arg))
  "default"
}

# Name of a supported palette, in any letter case; partial names are
# accepted as before. NULL is not a palette name.
.acl_palette_name <- function(palette) {
  palette <- .acl_former_default(palette, "palette")
  if (is.null(palette)) palette <- NA_character_
  .acl_match_choice(palette, .acl_palette_names, "palette", partial = TRUE)
}

.acl_palette_roles <- function(palette) {
  cols <- .acl_palette(palette)
  primary <- if (palette == "npg") cols[4] else cols[1]
  accent <- if (palette == "npg") cols[1] else cols[2]
  list(palette = palette, line_color = primary, se_color = primary,
       compare_colors = c(primary, accent), point_color = primary,
       observed_color = accent, smooth_color = cols[3],
       hline_color = "grey55", low_col = if (palette == "default") "#ffffff" else "#F7F9FC",
       high_col = primary)
}

# Settings of the two styles: "default", and "classic", which is the look
# of ALSCL 2.4.5. A style sets these keys and
# the colors of its palette (.acl_palette_roles()).
.acl_style_presets <- list(
  default = c(list(style = "default", grid = "none", title_face = "bold", title_hjust = 0,
                title_color = "black",
                stock_color = .acl_default_colors$stock, F_color = .acl_default_colors$F,
                recruitment_color = .acl_default_colors$recruitment,
                catch_color = .acl_default_colors$catch,
                bars = TRUE, y_zero = TRUE, se_alpha = 0.3, compare_se_alpha = 0.25,
                strip = "plain", legend_position = "bottom", axis_color = "black",
                line_size = 1, compare_line_size = 0.9),
           .acl_palette_roles("default")),
  classic = c(list(style = "classic", grid = "none", title_face = "plain", title_hjust = 0.5,
                   title_color = "black",
                   stock_color = NULL, F_color = NULL, recruitment_color = NULL,
                   catch_color = NULL,
                   bars = FALSE, y_zero = FALSE, se_alpha = 0.2, compare_se_alpha = 0.15,
                   strip = "box", legend_position = NULL, axis_color = NULL,
                   line_size = 1.5, compare_line_size = 1.2),
              .acl_palette_roles("npg")))

# The options of the viridis palettes of ggplot2::scale_fill_viridis_c(): the
# names and their letters "A" to "H".
.acl_viridis_options <- c("magma", "inferno", "plasma", "viridis", "cividis", "rocket", "mako", "turbo",
                          LETTERS[1:8])

# Continuous values use a light-to-dark gradient. A colour bar below or
# above the plot (`horizontal = TRUE`) is .acl_bar_length inches long and
# has the breaks of .acl_bar_breaks(), so that its labels do not touch.
# `palette` is NULL (the low_col and high_col settings), a palette name (a
# gradient to its primary color) or a viridis option, in any letter case; a
# unique abbreviation of a name is accepted, as in acl_palette(), and any
# other value is an error that lists the accepted values.
.acl_fill_continuous <- function(palette = NULL, name = ggplot2::waiver(), horizontal = FALSE) {
  bar <- .acl_colour_bar(horizontal)
  breaks <- bar$breaks
  guide <- bar$guide
  if (is.null(palette)) return(ggplot2::scale_fill_gradient(
    low = acl_theme("low_col"), high = acl_theme("high_col"), name = name, breaks = breaks, guide = guide))
  palette <- .acl_match_choice(.acl_former_default(palette, "palette"),
                               c(.acl_palette_names, .acl_viridis_options), "palette", partial = TRUE)
  if (palette %in% .acl_palette_names) {
    roles <- .acl_palette_roles(palette)
    return(ggplot2::scale_fill_gradient(low = roles$low_col, high = roles$high_col, name = name,
                                        breaks = breaks, guide = guide))
  }
  ggplot2::scale_fill_viridis_c(option = palette, name = name, breaks = breaks, guide = guide)
}

# Length in inches of a horizontal colour bar of .acl_fill_continuous().
.acl_bar_length <- 2.5

# Breaks and guide of a colour bar: for a bar below or above the plot
# (`horizontal = TRUE`) the breaks of .acl_bar_breaks() for labels of the
# text size `size` and a bar .acl_bar_length inches long; a key width in the
# theme of the guide is the length of the whole bar (the key width of the
# plot theme would be taken five times). Other bars keep the breaks and the
# guide of ggplot2.
.acl_colour_bar <- function(horizontal, size = acl_theme("legend_text_size") %||% 10) {
  if (!isTRUE(horizontal)) return(list(breaks = ggplot2::waiver(), guide = "colourbar"))
  list(breaks = .acl_bar_breaks(.acl_bar_length, size),
       guide = ggplot2::guide_colourbar(
         theme = ggplot2::theme(legend.key.width = grid::unit(.acl_bar_length, "in"))))
}

# Breaks of a colour bar `length` inches long, inside its limits: the
# extended breaks of the scales package for five breaks (the default of
# ggplot2), every second one of them when they are more than five, or the
# extended breaks for four, three or two breaks when the labels would
# touch. A character of a label is taken as 0.6 of the text size, with one
# character between two labels. When no two labels fit, the break nearest
# the middle of the limits is the only one.
.acl_bar_breaks <- function(length, size = acl_theme("legend_text_size") %||% 10) {
  force(length); force(size)
  function(limits) {
    width <- diff(range(limits))
    if (!is.finite(width) || width <= 0) return(scales::breaks_extended(5)(limits))
    seen <- numeric()
    for (n in 5:2) {
      breaks <- scales::breaks_extended(n)(limits)
      breaks <- breaks[is.finite(breaks) & breaks >= min(limits) & breaks <= max(limits)]
      if (length(breaks) > 5L) {
        # Every second break, those at multiples of twice the step when
        # there are two or more of them.
        step <- 2 * min(diff(breaks))
        half <- breaks[abs(breaks / step - round(breaks / step)) < 1e-6]
        breaks <- if (length(half) >= 2L) half else breaks[c(TRUE, FALSE)]
      }
      seen <- c(seen, breaks)
      if (length(breaks) < 2L) next
      chars <- max(nchar(format(breaks, trim = TRUE, scientific = FALSE)))
      if (min(diff(breaks)) / width * length >= (chars + 1) * 0.6 * size / 72) return(breaks)
    }
    if (!length(seen)) return(scales::breaks_extended(5)(limits))
    seen[which.min(abs(seen - mean(range(limits))))]
  }
}

.acl_defaults <- list(

  # --- Style: "default" or "classic"; see acl_theme_set() ---------------------
  style = "default",
  palette = "default",
  point_color = .acl_palette_roles("default")$point_color,
  observed_color = .acl_palette_roles("default")$observed_color,
  smooth_color = .acl_palette_roles("default")$smooth_color,
  hline_color = "grey55",
  low_col = .acl_palette_roles("default")$low_col,
  high_col = .acl_palette_roles("default")$high_col,

  # --- Panel look set by the style ------------------------------------------
  grid = "none",
  title_face = "bold",
  title_color = "black",
  show_title = TRUE,
  strip = "plain",
  legend_position = "bottom",
  axis_color = "black",

  # --- Colours and forms of the quantity families ---------------------------
  stock_color = .acl_default_colors$stock,
  F_color = .acl_default_colors$F,
  recruitment_color = .acl_default_colors$recruitment,
  catch_color = .acl_default_colors$catch,
  bars = TRUE,
  y_zero = TRUE,

  # --- Base ggplot2 theme --------------------------------------------------
  base_theme = "theme_bw",

  # --- Font ----------------------------------------------------------------
  font_family = "sans",

  # --- Text sizes (in pt) -------------------------------------------------
  title_size      = 14,
  title_hjust     = 0,
  axis_title_size = 12,
  axis_text_size  = 10,
  strip_text_size = 10,
  legend_text_size = 10,

  # --- Axis settings -------------------------------------------------------
  x_breaks = NULL,
  x_expand = c(0.01, 0.01),
  # Angle of the year labels of multi-panel figures: NULL chooses 0 or 45
  # degrees from the width of the panels.
  x_angle = NULL,

  # --- Default colors and line sizes (single-model plots) ------------------
  line_color  = .acl_palette_roles("default")$line_color,
  line_size   = 1,
  point_size  = 2.5,
  se_color    = .acl_palette_roles("default")$se_color,
  se_alpha    = 0.3,

  # --- Interval for positive quantities: "lognormal" or "wald" -------------
  interval    = "lognormal",

  # --- Comparison plot settings (plot_compare_* functions) ------------------
  # Colors/linetypes: positional (1st = model1, 2nd = model2).
  # Names are optional; if provided they override positional matching.
  # Examples:
  #   c("#2166AC", "#B2182B")                       positional
  #   c(ACL = "#2166AC", ALSCL = "#B2182B")         named
  #   c("M=0" = "steelblue", "M=0.5" = "tomato")   custom names
  compare_colors     = .acl_palette_roles("default")$compare_colors,
  compare_linetypes  = c("solid", "dashed"),
  compare_line_size  = 0.9,
  compare_point_size = NULL,
  compare_se_alpha   = 0.25,
  compare_legend_pos = "bottom",
  compare_facet_ncol = NULL,
  compare_facet_scales = "free_y",

  # --- Titles --------------------------------------------------------------
  titles = list(
    # Every title names the quantity drawn, in sentence case and with the
    # names of the axis labels; "with 95% confidence intervals" marks the
    # plots that draw intervals.
    # plot_abundance
    N       = "Total abundance",
    N_se    = "Total abundance with 95% confidence intervals",
    NA_     = "Abundance at age",
    NA_se   = "Abundance at age with 95% confidence intervals",
    NL      = "Abundance at length",
    NL_se   = "Abundance at length with 95% confidence intervals",

    # plot_biomass
    B       = "Total biomass",
    B_se    = "Total biomass with 95% confidence intervals",
    BL      = "Biomass at length",
    BL_se   = "Biomass at length with 95% confidence intervals",
    BA      = "Biomass at age",
    BA_se   = "Biomass at age with 95% confidence intervals",

    # plot_SSB
    SSB     = "Spawning stock biomass",
    SSB_se  = "Spawning stock biomass with 95% confidence intervals",
    SBL     = "Spawning stock biomass at length",
    SBL_se  = "Spawning stock biomass at length with 95% confidence intervals",
    SBA     = "Spawning stock biomass at age",
    SBA_se  = "Spawning stock biomass at age with 95% confidence intervals",

    # plot_recruitment
    Rec     = "Recruitment",
    Rec_se  = "Recruitment with 95% confidence intervals",

    # plot_SSB_Rec
    SSB_Rec = "Spawning stock biomass and recruitment",

    # plot_catch
    CN      = "Catch in numbers",
    CN_se   = "Catch in numbers with 95% confidence intervals",
    CNA     = "Catch in numbers at age",
    CNA_se  = "Catch in numbers at age with 95% confidence intervals",
    CNL     = "Catch in numbers at length",
    CNL_se  = "Catch in numbers at length with 95% confidence intervals",

    # plot_fishing_mortality
    F_year     = "Fishing mortality rate over time",
    F_year_se  = "Fishing mortality rate over time with 95% confidence intervals",
    F_age      = "Fishing mortality rate at age",
    F_age_se   = "Fishing mortality rate at age with 95% confidence intervals",
    F_length   = "Fishing mortality rate at length",
    F_length_se = "Fishing mortality rate at length with 95% confidence intervals",

    # plot_deviance
    dev_R   = "Log recruitment deviations",
    dev_F   = "Log fishing mortality deviations",
    dev_R_multiplier = "Recruitment relative to its median",
    dev_F_multiplier = "Fishing mortality rate relative to its median",

    # plot_VB: the von Bertalanffy curve of an ACL fit, and mean length at
    # age from the fitted numbers of an ALSCL fit
    VB      = "Von Bertalanffy growth curve",
    length_at_age = "Mean length at age",

    # plot_length_at_age
    length_at_age_time = "Mean length at age by time step",

    # plot_relative_catch
    relative_catch = "Catch divided by its mean",

    # plot_self_test
    self_test = "Relative error of the estimates in a self-test",

    # plot_natural_mortality and plot_survey_catchability: inputs of a fit
    natural_mortality = "Natural mortality rate used in the fit",
    survey_q     = "Survey catchability at length used in the fit",
    survey_q_age = "Survey selectivity at age used in the fit",

    # plot_ridges: the titles of its two panels and of the figure
    CatL_obs_length = "Observed survey length composition over time",
    CatL_est_length = "Fitted survey length composition over time",
    ridges   = "Observed and fitted survey length compositions",

    # plot_CatL: one panel per length bin, or one panel per time step
    CatL_by_length = "Observed and fitted survey indices over time",
    CatL_by_year   = "Observed and fitted survey indices at length",

    # plot_residuals
    resid_length = "Log residuals of the survey index by length bin",
    resid_year   = "Log residuals of the survey index by time step",

    # plot_retro; the model type is appended in parentheses
    retro    = "Retrospective analysis",

    # plot_pla
    pla      = "Probability of length given age",

    # check_fit(): the plots of its result
    check_residuals = "Conditional residuals of the survey index",
    check_lag       = "Correlation of residuals between time steps",
    check_qq        = "Normal quantile-quantile plot of the conditional residuals",

    # Comparison plot titles; {m1} and {m2} are the model names
    compare_ts      = "Time series of {m1} and {m2}",
    compare_F       = "Fishing mortality rate of {m1} and {m2}",
    compare_resid   = "Residuals of {m1} and {m2}",
    compare_growth  = "Mean length at age of {m1} and {m2}",
    compare_CatL    = "Fits of {m1} and {m2} to the survey indices at length",
    compare_metrics = "Fit statistics of {m1} and {m2}",
    compare_sel     = "Survey catchability at length of {m1} and {m2}",
    compare_F_ts    = "Fishing mortality rate of {m1} and {m2} over time"
  ),

  # --- Axis labels ---------------------------------------------------------
  # Ages are in years because the fitted time step is in years. The package
  # holds no unit metadata for length, weight or the survey index, so those
  # labels carry no unit; set them with acl_theme_set(xlab = , ylab = ).
  xlab = list(
    year   = "Year",
    age    = "Age (years)",
    length = "Length",
    ssb    = "Spawning stock biomass (SSB)"
  ),

  ylab = list(
    year      = "Year",
    abundance = "Abundance",
    biomass   = "Biomass",
    ssb       = "Spawning stock biomass (SSB)",
    rec       = "Recruitment",
    catch     = "Catch in numbers",
    survey    = NULL, # NULL preserves legacy custom abundance labels for survey plots.
    # The time basis, such as "(per year)", is appended from the fit.
    F         = "Fishing mortality rate",
    dev_R     = "Log recruitment deviation",
    dev_F     = "Log fishing mortality deviation",
    dev_R_multiplier = "Recruitment relative to its median",
    dev_F_multiplier = "Fishing mortality rate relative to its median",
    residual  = "Log residual",
    growth    = "Mean length",
    length    = "Length",
    # The time basis, such as "(per year)", is appended from the fit.
    M         = "Natural mortality rate",
    survey_q  = "Survey catchability (q)",
    survey_q_age = "Survey selectivity",
    relative_catch_number = "Catch in numbers divided by its mean",
    relative_catch_weight = "Catch in weight divided by its mean",
    relative_error = "Relative error (%)"
  )
)


# ---------------------------------------------------------------------------
# Public API
# ---------------------------------------------------------------------------

#' Read the ALSCL plot theme settings
#'
#' @param what Character or NULL. Name of one setting to return, for example
#'   \code{"titles"}, \code{"font_family"} or \code{"compare_colors"}; NULL
#'   (default) returns all settings.
#'   Letter case does not matter.
#' @return A list of current settings, or a single element if \code{what}
#'   is specified.
#' @family acl_theme
#' @export
#' @examples
#' acl_theme()
#' acl_theme("font_family")
#' acl_theme("compare_colors")
#' acl_theme("style")
acl_theme <- function(what = NULL) {
  # Snapshots retain every setting, including nested nullable label defaults.
  current <- utils::modifyList(.acl_defaults, getOption("acl.theme", list()), keep.null = TRUE)
  if (is.null(what)) return(current)
  # Setting names in any letter case.
  if (is.character(what) && length(what) == 1L && !what %in% names(current))
    what <- .acl_canonical(what, names(current))
  if (identical(what, "compare_linewidth")) {
    .acl_deprecated_message("theme.compare_linewidth",
      "Theme setting 'compare_linewidth' is deprecated and will be removed; use 'compare_line_size' instead.")
    what <- "compare_line_size"
  }
  current[[what]]
}


#' Set ALSCL plot theme options
#'
#' Changes the global settings that every ALSCL plot function reads, such as
#' the style, colors, fonts, line widths, titles, axis labels and the layout of
#' comparison plots. Only the settings named in the call change; all others
#' keep their current values. The settings apply to the plots created
#' afterwards.
#'
#' @param base_theme Character. Base ggplot2 theme name: "bw", "minimal",
#'   "classic", "gray", "grey", "light", "linedraw", "dark" or "void", with or
#'   without the "theme_" prefix. Any other value is an error.
#'   Letter case does not matter.
#' @param font_family Character. Font family for all text; \code{""} uses
#'   the default font of the graphics device.
#' @param title_size Numeric. Plot title size in pt.
#' @param title_hjust Numeric. Title alignment, 0 for left, 0.5 for centered
#'   and 1 for right; 0 under the default style and 0.5 under "classic".
#' @param axis_title_size,axis_text_size,strip_text_size,legend_text_size
#'   Numeric. Sizes in pt of the axis titles, the axis tick labels, the
#'   facet labels and the legend text.
#' @param x_breaks Numeric vector or NULL. Breaks of the x axis. One setting
#'   serves time, age and length axes, so a plot uses it only on an axis of
#'   the kind its values fit: a time axis when at least one break lies
#'   within the range of the axis, an age or length axis when the breaks
#'   within its range span at least half of it. plot_pla() is the exception:
#'   it uses the setting whenever all values of the setting are positions of age
#'   classes. Calendar-year breaks therefore do not blank age or length axes,
#'   and age breaks such as 1, 3, 5 do not label a length axis from 5 to 49.
#'   The setting is never used on an axis of values, such as the SSB axis of
#'   plot_SSB_Rec(). Breaks given in a plot call are used as given. Pass NULL
#'   explicitly to restore automatic breaks; leaving the argument out keeps
#'   the current setting.
#' @param x_expand Numeric vector of length 2. Expansion of the x axis.
#' @param line_color Character. Default line color of single-model plots.
#' @param line_size Numeric. Line width of single-model plots: 1 under the
#'   default style, 1.5 under "classic". Plot arguments set to NULL take this
#'   value, and widths given in a plot call take priority. While it keeps
#'   the value of the style, facets of 5 to 12 panels draw their lines at two
#'   thirds of it and facets of more panels at half of it; another value set
#'   here is used as given. The same holds for compare_line_size.
#' @param point_size Numeric. Point size of all plots (default 2.5). Plot
#'   arguments set to NULL take this value unless compare_point_size is set
#'   for comparison plots; sizes given in a plot call take priority. While
#'   it keeps the default value, plot_deviance() draws its points, like its
#'   lines, at two thirds of it in facets of 5 to 12 panels and at half of it
#'   in facets of more panels; another value set here is used as given.
#' @param se_color Character. Default color of confidence intervals. NA draws
#'   intervals without a color, as \code{se_color = NA} does in a plot call.
#' @param se_alpha Numeric. Transparency of interval ribbons (0.3 under the
#'   default style, 0.2 under "classic"). Plot arguments set to NULL take this
#'   value. Error bars are drawn opaque unless a plot call gives se_alpha.
#' @param interval Character. Default 95% interval for positive quantities
#'   (abundance, biomass, spawning stock biomass, recruitment, catch and
#'   fishing mortality): \code{"lognormal"} (default) or \code{"wald"}. See
#'   \code{\link{plot_abundance}} for the formulas.
#'   Letter case does not matter.
#' @param compare_colors Character vector of two colors, unnamed (the first
#'   for model1, the second for model2) or named by model, for example
#'   \code{c("blue", "red")}, \code{c(ACL = "blue", ALSCL = "red")} or
#'   \code{c("M=0" = "steelblue", "M=0.5" = "tomato")}. A vector with fewer
#'   than two colors is an error.
#' @param compare_linetypes Character vector of two line types, with the same
#'   rules as compare_colors.
#' @param compare_line_size Numeric. Line width of comparison plots: 0.9
#'   under the default style, 1.2 under "classic".
#' @param compare_point_size Numeric or NULL. Point size of comparison plots.
#'   NULL (default) takes point_size, and a point_size given in a plot call
#'   takes priority. Pass NULL explicitly to clear a value set before.
#' @param compare_se_alpha Numeric. Transparency of interval ribbons in
#'   comparison plots (0.25 under the default style, 0.15 under "classic").
#' @param compare_legend_pos Character. Legend position of comparison plots:
#'   "bottom" (default), "top", "left", "right", "none" or "inside" (in the
#'   panel area, at its center unless theme(legend.position.inside = ) gives
#'   another place; plot_compare_residuals() and plot_compare_metrics(),
#'   whose panels share one legend, place it as for "bottom").
#'   Letter case does not matter.
#' @param compare_facet_ncol Integer or NULL. Number of columns of panels of
#'   comparison plots. NULL (default) chooses it from the number of panels,
#'   as the single-model plots do; pass NULL explicitly to restore it.
#' @param compare_facet_scales Character. Facet scales of comparison plots:
#'   "fixed", "free_x", "free_y" or "free".
#'   Letter case does not matter.
#' @param palette Character or NULL. Categorical palette: "default" or one
#'   of the ggsci palettes "npg", "aaas", "nejm", "lancet" and "jama". A new
#'   palette resets the colors derived from it (line, interval, point,
#'   observation, smoother, comparison and heat map colors), and color
#'   arguments of the same call take precedence. The four quantity colors
#'   (stock_color, F_color, recruitment_color and catch_color) are not
#'   changed by a palette, so after \code{palette = "npg"} under the default
#'   style stock size is still drawn in "#047c6c".
#'   A unique abbreviation is accepted, such as "lan" for "lancet"; any
#'   other value is an error. Letter case does not matter.
#' @param point_color,observed_color,smooth_color,hline_color Character or NULL.
#'   Default point, observation, smoother and reference-line colors.
#' @param low_col,high_col Character or NULL. Colors at the low and high ends
#'   of heat maps.
#' @param titles Named list. Override specific titles. The keys are listed in
#'   \code{acl_theme("titles")}; the deprecated keys CatL_year,
#'   CatL_year_dist and compare_annualF are accepted with a warning.
#' @param xlab Named list. Override specific x-axis labels.
#' @param ylab Named list. Override specific y-axis labels. The default
#'   fishing mortality label adds the time basis of the fit, for example
#'   "(per year)" or "(per quarter)"; a customized \code{F} label is used as
#'   given. The survey key labels survey indices; when it is unset, survey
#'   plots use a customized abundance label or else "Survey index". Set a
#'   named label to NULL to restore its default, for example
#'   \code{ylab = list(survey = NULL)}.
#' @param style Character or NULL. A preset of the colors and forms of all
#'   plots: \code{"default"}, used when no style is set, or
#'   \code{"classic"}. Other arguments of the same call are applied after
#'   the preset and win. "standard" is accepted, with a warning, as an old
#'   name for "default". See "Styles" in Details.
#'   Letter case does not matter.
#' @param grid Character or NULL. Grid lines: \code{"none"} (no grid lines,
#'   the default of both styles) or \code{"y"} (horizontal major lines only,
#'   in light grey). Heat maps never show grid lines.
#'   Letter case does not matter.
#' @param title_face Character or NULL. Face of plot titles: "bold" ("default"),
#'   "plain" ("classic"), "italic" or "bold.italic".
#'   Letter case does not matter.
#' @param title_color Character or NULL. Color of plot titles: "black" (both
#'   styles), any color name or code, or \code{"quantity"}. \code{"quantity"}
#'   gives the title of a plot of stock size, fishing mortality, recruitment
#'   or catch the default color of its line or bars: the global color of that
#'   quantity, or line_color when that color is NULL (as under "classic"),
#'   darkened where needed to a contrast ratio of at least 4.5 to 1 with
#'   white. A line_color given in a plot call does not change the title.
#'   Titles of other plots stay black.
#'   Letter case does not matter.
#' @param show_title Logical or NULL. Draw the default titles of the plots
#'   (TRUE, the default of both styles). FALSE removes them from every plot;
#'   a title given as a character string in a plot call is still drawn, and
#'   the titles of the panels of multi-panel figures stay because they name
#'   the panels. A key of \code{titles} set to \code{""} or \code{NA} removes
#'   the title of that plot only.
#' @param x_angle Numeric or NULL. Angle in degrees of the tick labels of
#'   time axes in multi-panel figures. NULL (default) slants them by 45
#'   degrees only when they would touch, 0 keeps them horizontal and labels
#'   fewer years, and another number fixes the angle. Single-panel figures
#'   keep horizontal labels unless a number other than 0 is set, and an
#'   \code{axis.text.x} element added with \code{+ ggplot2::theme()} takes
#'   precedence.
#' @param stock_color,F_color,recruitment_color,catch_color Character or NULL.
#'   Line or bar colors of stock size (plot_SSB(), plot_biomass(),
#'   plot_abundance()), fishing mortality (plot_fishing_mortality(), the F
#'   deviations of plot_deviance()), recruitment (plot_recruitment(), the
#'   recruitment deviations of plot_deviance()) and catch (plot_catch(), the
#'   fitted series of plot_relative_catch()). The default style uses
#'   "#047c6c", "#ed5f26", "#28b3e8" and "#002b5f", and NULL ("classic") uses
#'   line_color. Interval bands of these plots take the color of their line
#'   unless se_color is set to a color other than the band color of the
#'   palette. Pass NULL explicitly to clear a color.
#' @param bars Logical or NULL. Draw total recruitment and total catch as
#'   bars (TRUE, "default") or lines (FALSE, "classic"). The geom argument of
#'   plot_recruitment() and plot_catch() chooses per call.
#' @param y_zero Logical or NULL. Include zero on the y axis of stock size,
#'   recruitment, catch and fishing mortality plots, and of
#'   plot_compare_ts() and plot_compare_F_ts(): the axis starts at zero with
#'   no gap below it unless the plotted values are negative (TRUE,
#'   "default"), or follows the data (FALSE, "classic").
#' @param strip Character or NULL. Facet strips: \code{"plain"} (bold, left
#'   aligned black text without a box, "default") or \code{"box"} (the strips of
#'   the base theme, "classic").
#'   Letter case does not matter.
#' @param legend_position Character or NULL. Position of the legend of
#'   plots that have one: "bottom" ("default"), "top", "left", "right" or "none".
#'   NULL ("classic") keeps the position of each plot. Comparison plots use
#'   compare_legend_pos.
#'   Letter case does not matter.
#' @param axis_color Character or NULL. With the default base theme
#'   ("theme_bw"), the color of the panel border, axis text and ticks, on a
#'   white panel ("black" under "default"). NULL ("classic") keeps the base theme.
#' @param ... The deprecated argument name compare_linewidth, accepted with a
#'   warning.
#' @return The settings before the call, invisibly, as the full list that
#'   acl_theme() returns. Restore them with \code{do.call(acl_theme_set, old)}.
#' @details Calling acl_theme_set() without arguments changes nothing, and
#'   acl_theme_reset() restores the defaults.
#'
#'   ## Styles
#'
#'   \code{"default"} draws stock size, fishing mortality, recruitment and
#'   catch each in its own color, draws total recruitment and total catch as
#'   bars, includes zero on the y axis of these plots, puts the legend below
#'   the plot, and uses bold left-aligned titles, plain facet labels and a
#'   black panel border. \code{"classic"} uses the npg palette, centered
#'   plain titles, lines for every series, y axes that follow the data and
#'   grey boxed facet labels. Neither draws grid lines, and the default
#'   texts, the number of facet columns and the tick labels are the same
#'   under both. A style sets palette, grid, title_face, title_hjust,
#'   title_color, the four quantity colors, bars, y_zero, se_alpha,
#'   compare_se_alpha, strip, legend_position, axis_color, line_size,
#'   compare_line_size and the palette-derived colors, and setting a single
#'   key changes only that key, so styles can be mixed.
#'   [Colors and export](https://fanzhang-lab-shou.github.io/ALSCL/articles/plot-customization.html#theme)
#'   gives the values of both styles, the six palettes and the rule for the
#'   year labels of time axes.
#' @section Plots combined in a figure of your own:
#'   A single-panel plot such as \code{plot_SSB()} chooses its year labels for
#'   a figure of its own and cannot know the width it gets next to other
#'   plots, for example in a patchwork of three columns, where the labels
#'   may touch. Before making the plots, set
#'   \code{acl_theme_set(x_angle = 45)} to slant the labels, or set fewer
#'   labels with \code{x_breaks}, for example
#'   \code{acl_theme_set(x_breaks = seq(2000, 2020, by = 5))}.
#'   \code{x_breaks} is also an argument of the plot functions, and
#'   \code{x_angle} an argument of \code{theme_acl()}.
#' @family acl_theme
#' @export
#' @examples
#' # Set one thing. The first call returns the previous settings, which are
#' # restored at the end.
#' old <- acl_theme_set(base_theme = "theme_classic")
#' acl_theme_set(font_family = "Times New Roman")
#' acl_theme_set(compare_line_size = 2)
#'
#' # The classic style
#' acl_theme_set(style = "classic")
#' acl_theme("style")
#'
#' # The default style with another palette and horizontal grid lines
#' acl_theme_set(style = "default", palette = "npg")
#' acl_theme_set(grid = "y")
#'
#' # No default titles; a title given in a plot call is still drawn
#' acl_theme_set(show_title = FALSE)
#'
#' # Slanted year labels for plots placed side by side
#' acl_theme_set(x_angle = 45)
#'
#' # Colors and line types of the two fits in comparison plots
#' acl_theme_set(
#'   compare_colors = c("steelblue", "tomato"),
#'   compare_linetypes = c("solid", "longdash")
#' )
#'
#' # Colors and line types named by model, for two fits of the same model
#' acl_theme_set(
#'   compare_colors    = c("M=0" = "#2166AC", "M=0.3" = "#B2182B"),
#'   compare_linetypes = c("M=0" = "solid",   "M=0.3" = "dotted")
#' )
#' # Colors given in a plot call override the theme for that plot only, for
#' # example plot_compare_ts(fit1, fit2, colors = c("darkgreen", "purple")).
#'
#' # Restore the previous settings
#' do.call(acl_theme_set, old)
acl_theme_set <- function(base_theme = NULL, font_family = NULL, title_size = NULL,
                          title_hjust = NULL,
                          axis_title_size = NULL, axis_text_size = NULL,
                          strip_text_size = NULL, legend_text_size = NULL,
                          x_breaks = NULL, x_expand = NULL,
                          line_color = NULL, line_size = NULL, point_size = NULL,
                          se_color = NULL, se_alpha = NULL,
                          compare_colors = NULL, compare_linetypes = NULL,
                          compare_line_size = NULL, compare_point_size = NULL,
                          compare_se_alpha = NULL, compare_legend_pos = NULL,
                          compare_facet_ncol = NULL, compare_facet_scales = NULL,
                          titles = NULL, xlab = NULL, ylab = NULL,
                          palette = NULL, point_color = NULL, observed_color = NULL,
                          smooth_color = NULL, hline_color = NULL,
                          low_col = NULL, high_col = NULL,
                          style = NULL, grid = NULL, title_face = NULL, title_color = NULL,
                          stock_color = NULL, F_color = NULL, recruitment_color = NULL,
                          catch_color = NULL, bars = NULL, y_zero = NULL, strip = NULL,
                          legend_position = NULL, axis_color = NULL,
                          ..., interval = NULL, show_title = NULL, x_angle = NULL) {

  current <- acl_theme()
  old <- current
  renamed <- .acl_renamed(list(...), "acl_theme_set")
  if (is.null(compare_line_size)) compare_line_size <- renamed$compare_line_size
  if (!is.null(titles)) titles <- .acl_renamed_titles(titles)

  # Reject settings that no plot could use, before any of them is stored.
  # Choices are matched in any letter case and stored as the package
  # names them.
  if (!is.null(style))
    style <- .acl_match_choice(.acl_former_default(style, "style"), names(.acl_style_presets), "style")
  if (!is.null(palette)) palette <- .acl_palette_name(palette)
  if (!is.null(grid)) grid <- .acl_match_choice(grid, c("none", "y"), "grid")
  if (!is.null(title_face))
    title_face <- .acl_match_choice(title_face, c("plain", "bold", "italic", "bold.italic"), "title_face")
  if (!is.null(strip)) strip <- .acl_match_choice(strip, c("plain", "box"), "strip")
  if (!is.null(legend_position))
    legend_position <- .acl_match_choice(legend_position, .acl_legend_positions[1:5], "legend_position")
  # Comparison plots also draw the legend "inside" the panel, as the
  # legend_pos argument of these plots allows.
  if (!is.null(compare_legend_pos))
    compare_legend_pos <- .acl_match_choice(compare_legend_pos, .acl_legend_positions, "compare_legend_pos")
  if (!is.null(compare_facet_scales))
    compare_facet_scales <- .acl_facet_scales(compare_facet_scales, "compare_facet_scales")
  if (!is.null(base_theme)) {
    # Stored with or without the prefix, as given.
    full <- .acl_theme_name(base_theme, "base_theme")
    base_theme <- if (startsWith(tolower(base_theme), "theme_")) full else sub("^theme_", "", full)
  }
  title_color <- .acl_canonical(title_color, "quantity")
  if (!is.null(title_color) && !identical(title_color, "quantity"))
    .acl_check_color(title_color, "title_color", "or \"quantity\"")
  for (key in c("stock_color", "F_color", "recruitment_color", "catch_color", "axis_color"))
    if (!is.null(get(key))) .acl_check_color(get(key), key)
  if (!missing(x_angle)) .acl_check_x_angle(x_angle)
  if (!missing(compare_facet_ncol) && !is.null(compare_facet_ncol) &&
      (!is.numeric(compare_facet_ncol) || length(compare_facet_ncol) != 1L ||
       !is.finite(compare_facet_ncol) || compare_facet_ncol < 1 ||
       compare_facet_ncol != round(compare_facet_ncol)))
    stop("compare_facet_ncol must be NULL or one whole number of 1 or more, for example 2.", call. = FALSE)
  # Sizes, transparencies, axis settings, colors, line types and label lists.
  # "" is the default font of the graphics device, as in the plot functions.
  if (!is.null(font_family) && (!is.character(font_family) || length(font_family) != 1L ||
                                is.na(font_family)))
    stop("font_family must be one font family name, for example \"sans\" or \"serif\", ",
         "or \"\" for the default font of the graphics device.", call. = FALSE)
  for (key in c("title_size", "axis_title_size", "axis_text_size", "strip_text_size", "legend_text_size",
                "line_size", "point_size", "compare_line_size", "compare_point_size"))
    .acl_check_size(get(key), key)
  for (key in c("se_alpha", "compare_se_alpha")) {
    value <- get(key)
    if (!is.null(value) && (!is.numeric(value) || length(value) != 1L || !is.finite(value) || value < 0 || value > 1))
      stop(key, " must be one number from 0 (transparent) to 1 (opaque), for example 0.3.", call. = FALSE)
  }
  if (!is.null(title_hjust) && (!is.numeric(title_hjust) || length(title_hjust) != 1L ||
                                !is.finite(title_hjust) || title_hjust < 0 || title_hjust > 1))
    stop("title_hjust must be one number from 0 (left) to 1 (right), for example 0.5 for a centered title.",
         call. = FALSE)
  if (!is.null(x_expand) && (!is.numeric(x_expand) || length(x_expand) != 2L ||
                             any(!is.finite(x_expand)) || any(x_expand < 0)))
    stop("x_expand must be two numbers of zero or more, the share of the axis range added at each end, ",
         "for example c(0.01, 0.01).", call. = FALSE)
  if (!is.null(x_breaks) && (!is.numeric(x_breaks) || !length(x_breaks) || any(!is.finite(x_breaks))))
    stop("x_breaks must be NULL or a vector of finite numbers, for example seq(2000, 2020, by = 5).",
         call. = FALSE)
  for (key in c("line_color", "point_color", "observed_color", "smooth_color", "hline_color",
                "low_col", "high_col"))
    if (!is.null(get(key))) .acl_check_color(get(key), key)
  # NA draws intervals without a color, as se_color = NA does in a plot call.
  if (!is.null(se_color) && !(length(se_color) == 1L && is.atomic(se_color) && is.na(se_color)))
    .acl_check_color(se_color, "se_color", "or NA")
  if (!is.null(compare_colors)) {
    bad <- compare_colors[!vapply(compare_colors, .acl_is_color, logical(1))]
    if (length(bad))
      stop("compare_colors must hold color names or codes, for example c(\"steelblue\", \"tomato\"); ",
           "not colors: ", paste0("\"", bad, "\"", collapse = ", "), ".", call. = FALSE)
  }
  if (!is.null(compare_linetypes)) {
    bad <- compare_linetypes[!vapply(compare_linetypes, .acl_is_linetype, logical(1))]
    if (length(bad))
      stop("compare_linetypes must hold line types: \"solid\", \"dashed\", \"dotted\", \"dotdash\", ",
           "\"longdash\", \"twodash\", \"blank\" or a string of 2, 4, 6 or 8 hexadecimal digits such as ",
           "\"44\"; not line types: ", paste0("\"", bad, "\"", collapse = ", "), ".", call. = FALSE)
  }
  for (key in c("titles", "xlab", "ylab")) .acl_check_label_list(get(key), key)
  for (key in c("bars", "y_zero", "show_title")) {
    value <- get(key)
    if (!is.null(value) && (!is.logical(value) || length(value) != 1L || is.na(value)))
      stop(key, " must be TRUE or FALSE.", call. = FALSE)
  }
  if (!is.null(interval)) interval <- .acl_interval_type(interval)
  for (key in c("compare_colors", "compare_linetypes")) {
    value <- get(key)
    if (!is.null(value) && length(value) < 2L)
      stop(key, " must contain two values, one per model; it has ", length(value),
           ". Supply both, for example c(\"", if (key == "compare_colors")
             "steelblue\", \"tomato" else "solid\", \"dashed", "\").", call. = FALSE)
  }

  # A style first, then a palette, then the single keys of this call.
  if (!is.null(style))
    current <- utils::modifyList(current, .acl_style_presets[[style]], keep.null = TRUE)
  if (!is.null(palette))
    current <- utils::modifyList(current, .acl_palette_roles(palette))
  for (key in c("point_color", "observed_color", "smooth_color", "hline_color", "low_col", "high_col",
                "grid", "title_face", "title_color", "bars", "y_zero", "strip", "show_title")) {
    value <- get(key)
    if (!is.null(value)) current[[key]] <- value
  }
  # Keys whose NULL value means something: an explicit NULL clears them.
  for (key in c("stock_color", "F_color", "recruitment_color", "catch_color",
                "legend_position", "axis_color", "x_angle", "compare_facet_ncol"))
    if (!eval(call("missing", as.name(key)))) current[key] <- list(get(key))

  if (!is.null(base_theme))           current$base_theme           <- base_theme
  if (!is.null(interval))             current$interval             <- interval
  if (!is.null(font_family))          current$font_family          <- font_family
  if (!is.null(title_size))           current$title_size           <- title_size
  if (!is.null(title_hjust))          current$title_hjust          <- title_hjust
  if (!is.null(axis_title_size))      current$axis_title_size      <- axis_title_size
  if (!is.null(axis_text_size))       current$axis_text_size       <- axis_text_size
  if (!is.null(strip_text_size))      current$strip_text_size      <- strip_text_size
  if (!is.null(legend_text_size))     current$legend_text_size     <- legend_text_size
  if (!missing(x_breaks))            current["x_breaks"]           <- list(x_breaks)
  if (!is.null(x_expand))            current$x_expand             <- x_expand
  if (!is.null(line_color))           current$line_color           <- line_color
  if (!is.null(line_size))            current$line_size            <- line_size
  if (!is.null(point_size))           current$point_size           <- point_size
  if (!is.null(se_color))             current$se_color             <- se_color
  if (!is.null(se_alpha))             current$se_alpha             <- se_alpha
  if (!is.null(compare_colors))       current$compare_colors       <- compare_colors
  if (!is.null(compare_linetypes))    current$compare_linetypes    <- compare_linetypes
  if (!is.null(compare_line_size))    current$compare_line_size    <- compare_line_size
  if (!missing(compare_point_size))  current["compare_point_size"] <- list(compare_point_size)
  if (!is.null(compare_se_alpha))     current$compare_se_alpha     <- compare_se_alpha
  if (!is.null(compare_legend_pos))   current$compare_legend_pos   <- compare_legend_pos
  if (!is.null(compare_facet_scales)) current$compare_facet_scales <- compare_facet_scales
  if (!is.null(titles))               current$titles               <- modifyList(current$titles, titles)
  if (!is.null(xlab))                 current$xlab                 <- modifyList(current$xlab, xlab)
  if (!is.null(ylab))                 current$ylab                 <- modifyList(current$ylab, ylab)

  options(acl.theme = current)
  invisible(old)
}



#' Reset the ALSCL plot theme to its defaults
#'
#' Restores every theme setting to the package default, the default style
#' (\code{style = "default"}), and reports this with a message, which
#' \code{suppressMessages()} silences. Use
#' \code{acl_theme_set(style = "classic")} for the classic style.
#'
#' @return \code{NULL}, invisibly.
#' @family acl_theme
#' @export
#' @examples
#' old <- acl_theme_set(style = "classic")
#' acl_theme_reset()
#' acl_theme("style")
#'
#' # Restore the settings in use before this example
#' do.call(acl_theme_set, old)
acl_theme_reset <- function() {
  options(acl.theme = .acl_defaults)
  message("ALSCL plot theme reset to defaults.")
  invisible(NULL)
}


#' Theme of the ALSCL plots for your own ggplots
#'
#' Returns the theme layers that the ALSCL plot functions add, under the
#' current \code{\link{acl_theme_set}()} settings: the base theme, font and
#' text sizes, grid lines, title, facet strips and legend position of the
#' active style. Add it to any ggplot to give a figure of your own the look
#' of the package plots. It follows later calls to \code{acl_theme_set()}
#' when it is called again.
#'
#' @param font_family,title_size,axis_title_size,axis_text_size,strip_text_size,legend_text_size
#'   Character or numeric, or NULL for the global setting, as in the plot
#'   functions.
#' @param base_theme Character or NULL. Base ggplot2 theme name; NULL uses
#'   the global setting.
#'   Letter case does not matter.
#' @param title_hjust Numeric or NULL. Title alignment; NULL uses the global
#'   setting.
#' @param quantity Character or NULL. With \code{title_color = "quantity"}, the
#'   title takes the color of this quantity: "stock" (stock size), "F"
#'   (fishing mortality), "recruitment" or "catch", or line_color when the
#'   color of the quantity is NULL (as under "classic"). NULL gives a black
#'   title.
#'   Letter case does not matter, so \code{"f"} gives the same as \code{"F"}.
#' @param x_angle Numeric or NULL. Angle in degrees of the x tick labels,
#'   from -90 to 90; slanted labels end at their tick mark for positive
#'   angles and start at it for negative angles, and vertical labels (90 or
#'   -90) are centered on it. NULL uses the global x_angle setting and leaves
#'   the labels of the base theme when that is NULL too.
#' @return A list of ggplot2 theme layers, to be added to a ggplot with \code{+}.
#' @family acl_theme
#' @export
#' @examples
#' # The first and the last year are labelled and the y axis starts at zero,
#' # as in the package plots.
#' d <- data.frame(year = 2001:2010, value = c(3, 5, 4, 6, 8, 7, 9, 8, 10, 11))
#' ggplot2::ggplot(d, ggplot2::aes(year, value)) +
#'   ggplot2::geom_line(color = acl_palette(role = "primary")) +
#'   ggplot2::scale_x_continuous(breaks = c(2001, 2004, 2007, 2010)) +
#'   ggplot2::expand_limits(y = 0) +
#'   ggplot2::labs(title = "My series") +
#'   theme_acl()
theme_acl <- function(font_family = NULL, title_size = NULL, axis_title_size = NULL,
                      axis_text_size = NULL, strip_text_size = NULL, legend_text_size = NULL,
                      base_theme = NULL, title_hjust = NULL, quantity = NULL, x_angle = NULL) {
  if (!is.null(quantity)) quantity <- .acl_match_choice(quantity, names(.acl_role_keys)[1:4], "quantity")
  .acl_check_x_angle(x_angle)
  layers <- .acl_base_theme(font_family, title_size, axis_title_size, axis_text_size, strip_text_size,
                            legend_text_size, base_theme = base_theme, title_hjust = title_hjust,
                            quantity = quantity)
  angle <- x_angle %||% acl_theme("x_angle")
  if (!is.null(angle)) layers <- c(layers, list(.acl_x_angle_theme(angle)))
  layers
}

# Theme keys of the color roles of acl_palette().
.acl_role_keys <- c(stock = "stock_color", F = "F_color", recruitment = "recruitment_color",
                    catch = "catch_color", primary = "line_color", accent = "observed_color",
                    smooth = "smooth_color", reference = "hline_color")

#' Colors of the ALSCL plots
#'
#' Returns the categorical colors of the active palette, or of a named one,
#' or the colors that the plots use for each role, so that figures of your
#' own match the package plots.
#'
#' @param n Integer or NULL. Number of colors. NULL returns the native
#'   colors of the palette; more colors than the palette holds are
#'   interpolated between its colors.
#' @param palette Character or NULL. "default", "npg", "aaas", "nejm",
#'   "lancet" or "jama"; NULL uses the palette set with
#'   \code{\link{acl_theme_set}()}. A unique abbreviation is accepted, such
#'   as "lan" for "lancet"; any other value is an error. Letter case does
#'   not matter.
#' @param role Character vector or NULL. Names of color roles: "stock",
#'   "F", "recruitment", "catch" (stock size, fishing mortality,
#'   recruitment and catch), "primary" (lines
#'   and points), "accent" (observations), "smooth" (smoothers) and
#'   "reference" (reference lines). With \code{palette = NULL} the colors
#'   are those of the current settings; a quantity without its own color
#'   uses the primary color. With a palette name they are the defaults of
#'   that palette. \code{n} is ignored.
#'   Letter case does not matter, so \code{"f"} gives the same as \code{"F"}.
#' @return A character vector of colors, named by role when \code{role} is
#'   given.
#' @family acl_theme
#' @export
#' @examples
#' acl_palette()
#' acl_palette(3)
#' acl_palette(12, palette = "npg")
#' acl_palette(role = c("stock", "F", "recruitment", "catch", "primary", "accent"))
acl_palette <- function(n = NULL, palette = NULL, role = NULL) {
  if (!is.null(palette)) palette <- .acl_palette_name(palette)
  if (!is.null(role)) {
    role <- .acl_canonical(role, names(.acl_role_keys))
    if (!is.character(role) || !length(role) || anyNA(role) || !all(role %in% names(.acl_role_keys)))
      stop("role must name color roles out of ", paste0("\"", names(.acl_role_keys), "\"", collapse = ", "),
           ", in any letter case.", call. = FALSE)
    settings <- if (is.null(palette)) acl_theme() else {
      roles <- .acl_palette_roles(palette)
      quantities <- if (palette == "default") .acl_default_colors[c("stock", "F", "recruitment", "catch")] else
        list(NULL, NULL, NULL, NULL)
      c(roles, stats::setNames(quantities, .acl_role_keys[1:4]))
    }
    colors <- vapply(role, function(r)
      settings[[.acl_role_keys[[r]]]] %||% settings$line_color, character(1))
    return(stats::setNames(colors, role))
  }
  if (!is.null(n) && (!is.numeric(n) || length(n) != 1L || !is.finite(n) || n < 1 || n != round(n)))
    stop("n must be a positive whole number or NULL.", call. = FALSE)
  .acl_palette(palette %||% acl_theme("palette") %||% "default", n)
}


# ---------------------------------------------------------------------------
# Internal helpers (used by plot functions)
# ---------------------------------------------------------------------------

#' Get a title from the theme, with model name substitution
#' @param key Character. Title key.
#' @param m1 Optional model 1 name for substitution.
#' @param m2 Optional model 2 name for substitution.
#' @return Character string.
#' @keywords internal
.acl_title <- function(key, m1 = NULL, m2 = NULL) {
  result <- acl_theme("titles")[[key]]
  if (is.null(result)) return(key)
  if (!is.null(m1)) result <- gsub("\\{m1\\}", m1, result)
  if (!is.null(m2)) result <- gsub("\\{m2\\}", m2, result)
  result
}

# Title drawn by a plot. `title` is the argument of the call: NULL draws the
# default title, FALSE, NA or "" draws none, and a character string (or a
# plotmath expression) is drawn verbatim. The default title is `default`, or
# the `key` of the titles setting with the model names put in; it is not
# drawn when show_title is FALSE or when the key is set to "" or NA.
.acl_plot_title <- function(title = NULL, key = NULL, m1 = NULL, m2 = NULL, default = NULL) {
  if (!is.null(title) && !isTRUE(title)) {
    if (isFALSE(title) || (length(title) == 1L && !is.language(title) && is.na(title)) ||
        identical(title, "")) return(NULL)
    if ((is.character(title) && length(title) >= 1L) || is.language(title) || is.expression(title))
      return(title)
    stop("title must be NULL, FALSE, NA or a character string.", call. = FALSE)
  }
  if (!isTRUE(acl_theme("show_title") %||% TRUE)) return(NULL)
  text <- default %||% (if (!is.null(key)) .acl_title(key, m1, m2))
  .acl_title_text(text)
}

# A title text, or NULL when it is empty or missing.
.acl_title_text <- function(text) {
  if (is.null(text) || !length(text) || (length(text) == 1L && is.na(text)) || identical(text, ""))
    return(NULL)
  text
}

#' @keywords internal
.acl_lab <- function(axis = "x", key) {
  labs <- if (axis == "x") acl_theme("xlab") else acl_theme("ylab")
  result <- labs[[key]]
  if (!is.null(result)) result else key
}

# A y label of more than `width` characters on lines of similar length, so that
# it fits the height of one panel.
.acl_wrap_ylab <- function(label, width = 40) {
  n <- nchar(label)
  if (n > width) .acl_wrap_text(label, ceiling(n / ceiling(n / width)) + 5) else label
}

# Default y label `key`, wrapped when it is long; a customized label is drawn
# verbatim.
.acl_wrapped_lab <- function(key) {
  label <- .acl_lab("y", key)
  if (identical(label, .acl_defaults$ylab[[key]])) .acl_wrap_ylab(label) else label
}

# Survey indices are distinct from fishery catch. Keep older custom abundance
# labels as a fallback, while an explicit survey label takes priority.
.acl_survey_label <- function(log = FALSE) {
  labels <- acl_theme("ylab")
  label <- labels$survey
  if (is.null(label) && !identical(labels$abundance, .acl_defaults$ylab$abundance))
    label <- labels$abundance
  if (is.null(label)) return(if (log) "Log survey index" else "Survey index")
  if (log) paste("Log", label) else label
}

# Names of the assessment quantities in panel strips and legends of every
# plot: one name per quantity, the same as on the axes and in the titles.
# Codes without a name are drawn as they are.
.acl_quantity_names <- c(SSB = "Spawning stock biomass (SSB)", Rec = "Recruitment",
                         B = "Total biomass", N = "Total abundance",
                         CN = "Catch in numbers", CB = "Catch in weight",
                         F = "Fishing mortality rate")

.acl_quantity_name <- function(code) {
  code <- as.character(code)
  out <- unname(.acl_quantity_names[code])
  out[is.na(out)] <- code[is.na(out)]
  out
}

# Names of the scalar parameters of ACL and ALSCL on the natural scale, as
# extract_parameters(scale = "natural") reports them, for figures and printed
# tables that show them. Rates are per model time step. exp(mean_log_R) and
# exp(mean_log_F) are the medians (geometric means) of the processes, not
# their means; the correlations and standard deviations are those of the
# log-scale deviations.
.acl_parameter_names <- c(
  log_init_Z = "Initial total mortality rate",
  mean_log_R = "Median recruitment",
  mean_log_F = "Median fishing mortality rate",
  log_std_log_R = "Standard deviation of log recruitment",
  log_sigma_log_R = "Standard deviation of log recruitment",
  log_std_log_F = "Standard deviation of log fishing mortality rate",
  log_sigma_log_F = "Standard deviation of log fishing mortality rate",
  log_std_log_N0 = "Standard deviation of the deviations of initial log numbers at age",
  log_sigma_log_N0 = "Standard deviation of the deviations of initial log numbers at age",
  log_std_index = "Standard deviation of the observation error (log scale)",
  log_sigma_index = "Standard deviation of the observation error (log scale)",
  logit_log_R = "Correlation of log recruitment between time steps",
  logit_log_F_y = "Correlation of log fishing mortality rate between time steps",
  logit_log_F_a = "Correlation of log fishing mortality rate between ages",
  logit_log_F_l = "Correlation of log fishing mortality rate between length bins",
  log_Linf = "Asymptotic length (Linf)",
  log_vbk = "Growth rate parameter (k, per year)",
  t0 = "Age at length zero (t0)",
  log_t0 = "Age at length zero (t0)",
  log_cv_len = "Coefficient of variation of length at age",
  log_cv_grow = "Coefficient of variation of the growth increment")

# Display name of a scalar parameter; a name without one is drawn with
# spaces in place of underscores.
.acl_parameter_name <- function(name) {
  name <- as.character(name)
  out <- unname(.acl_parameter_names[name])
  out[is.na(out)] <- gsub("_", " ", name[is.na(out)], fixed = TRUE)
  out
}

#' Build the ALSCL ggplot theme layers
#'
#' `quantity` is the quantity of the plot ("stock", "F",
#' "recruitment" or "catch"), which gives the title its color under
#' `title_color = "quantity"`; NULL for other plots.
#' @keywords internal
.acl_base_theme <- function(font_family = NULL, title_size = NULL,
                            axis_title_size = NULL, axis_text_size = NULL,
                            strip_text_size = NULL, legend_text_size = NULL,
                            base_theme = NULL, title_hjust = NULL, quantity = NULL) {
  bt  <- if (!is.null(base_theme))        base_theme       else acl_theme("base_theme")
  ff  <- if (!is.null(font_family))       font_family      else acl_theme("font_family")
  ts  <- if (!is.null(title_size))        title_size       else acl_theme("title_size")
  th  <- if (!is.null(title_hjust))       title_hjust      else acl_theme("title_hjust")
  ats <- if (!is.null(axis_title_size))   axis_title_size  else acl_theme("axis_title_size")
  atx <- if (!is.null(axis_text_size))    axis_text_size   else acl_theme("axis_text_size")
  sts <- if (!is.null(strip_text_size))   strip_text_size  else acl_theme("strip_text_size")
  lts <- if (!is.null(legend_text_size))  legend_text_size else acl_theme("legend_text_size")

  # An unsupported name in the call falls back to the active global theme,
  # and an unsupported global value (set through options()) to theme_bw.
  # Both are reported instead of being replaced without notice.
  resolved <- .acl_theme_name(bt, "base_theme", error = FALSE)
  if (is.null(resolved)) {
    active <- if (is.null(base_theme)) NULL else
      .acl_theme_name(acl_theme("base_theme"), "base_theme", error = FALSE)
    fallback <- active %||% "theme_bw"
    warning("base_theme ", .acl_describe_value(bt), " is not a supported theme name; using \"",
            fallback, "\". Supported names: ",
            paste(sub("^theme_", "", .acl_theme_names), collapse = ", "), ".", call. = FALSE)
    resolved <- fallback
  }
  theme_fn <- getExportedValue("ggplot2", resolved)

  # The title, strip and panel rules of the style. Under the "classic"
  # style these add nothing, so the layers are those of ALSCL 2.4.5.
  title_args <- list(size = ts, hjust = th)
  face <- acl_theme("title_face") %||% "plain"
  if (!identical(face, "plain")) title_args$face <- face
  colour <- .acl_title_color(quantity)
  if (!is.null(colour)) title_args$colour <- colour
  plain_strip <- identical(acl_theme("strip"), "plain")
  strip_text <- if (plain_strip)
    ggplot2::element_text(size = sts, face = "bold", hjust = 0, colour = "black") else
    ggplot2::element_text(size = sts)
  axis_colour <- if (resolved == "theme_bw") acl_theme("axis_color")
  axis_text <- if (is.null(axis_colour)) ggplot2::element_text(size = atx) else
    ggplot2::element_text(size = atx, colour = axis_colour)

  style <- c(.acl_grid_elements(), list(
    text             = ggplot2::element_text(family = ff),
    plot.title       = do.call(ggplot2::element_text, title_args),
    axis.title       = ggplot2::element_text(size = ats),
    axis.text        = axis_text,
    strip.text       = strip_text,
    legend.text      = ggplot2::element_text(size = lts),
    legend.title     = ggplot2::element_text(size = lts)))
  # A plain strip label may run past its narrow panel into the free space
  # above the axis of the next panel instead of being cut.
  if (plain_strip) {
    style$strip.background <- ggplot2::element_blank()
    style$strip.clip <- "off"
  }
  if (!is.null(acl_theme("legend_position"))) style$legend.position <- acl_theme("legend_position")
  if (!is.null(axis_colour)) style <- c(style, list(
    panel.border = ggplot2::element_rect(fill = NA, colour = axis_colour, linewidth = 0.5),
    axis.ticks = ggplot2::element_line(colour = axis_colour),
    panel.background = ggplot2::element_rect(fill = "white", colour = NA),
    plot.background = ggplot2::element_rect(fill = "white", colour = NA)))

  list(theme_fn(), do.call(ggplot2::theme, style))
}

# Grid elements of the current style: horizontal major lines only, or none.
# All plot families share them, including helpers that call acl_get_theme().
# Later user-supplied theme layers can restore other grid lines.
.acl_grid_elements <- function() {
  if (identical(acl_theme("grid"), "y"))
    list(panel.grid.major.x = ggplot2::element_blank(),
         panel.grid.major.y = ggplot2::element_line(colour = "grey80", linewidth = 0.4),
         panel.grid.minor = ggplot2::element_blank()) else
    list(panel.grid.major = ggplot2::element_blank(),
         panel.grid.minor = ggplot2::element_blank())
}

# Theme layer that removes every grid line, for heat maps and tiles. The
# children are named because a child set in the base layer, such as
# panel.grid.major.y, is not removed by a blank parent.
.acl_no_grid <- function() {
  blank <- ggplot2::element_blank()
  ggplot2::theme(panel.grid = blank, panel.grid.major = blank, panel.grid.minor = blank,
                 panel.grid.major.x = blank, panel.grid.major.y = blank,
                 panel.grid.minor.x = blank, panel.grid.minor.y = blank)
}

# Titles of the panels of a figure made of several plots. Under a title face
# other than plain they are `scale` times the title size and start at the
# left edge of the plot (`position = "plot"`), so that they fit half or a
# third of the figure width; "panel" keeps them clear of long axis titles. NULL under a plain face, which keeps the look of ALSCL 2.4.5.
.acl_panel_title_theme <- function(title_size = NULL, scale = 0.8, position = "plot") {
  if (identical(acl_theme("title_face") %||% "plain", "plain")) return(NULL)
  ggplot2::theme(plot.title = ggplot2::element_text(size = scale * (title_size %||% acl_theme("title_size"))),
                 plot.title.position = position)
}

# Title color: under "quantity" the theme color of the quantity family, or
# line_color when that is NULL (as under the classic style), the color that
# the line or bars of the plot take (.acl_quantity_colors()); black for
# plots of no quantity family. Otherwise the color given. NULL means black,
# which the base themes already use.
.acl_title_color <- function(quantity = NULL) {
  setting <- acl_theme("title_color") %||% "black"
  colour <- if (identical(setting, "quantity"))
    (if (!is.null(quantity)) acl_theme(paste0(quantity, "_color")) %||% acl_theme("line_color")) else setting
  if (is.null(colour) || identical(colour, "black")) return(NULL)
  # A quantity color is darkened as far as needed to read on white.
  if (identical(setting, "quantity")) .acl_readable_color(colour) else colour
}

# Line and interval colors of a plot of one quantity family ("stock", "F",
# "recruitment", "catch"). A color in the call wins; otherwise the theme
# color of the quantity, then line_color. The interval takes the color of
# its line, unless the global se_color was set to a color other than the
# band color of the active palette (.acl_band_color_set()); a global
# line_color therefore does not recolor the bands.
.acl_quantity_colors <- function(quantity = NULL, line_color = NULL, se_color = NULL) {
  theme_colour <- if (!is.null(quantity)) acl_theme(paste0(quantity, "_color"))
  line <- line_color %||% theme_colour %||% acl_theme("line_color")
  if (is.null(se_color)) se_color <- if (.acl_band_color_set()) acl_theme("se_color") else line
  list(line = line, se = se_color)
}

# TRUE when the global se_color differs from the band color of the active
# palette, that is, when it was set on its own.
.acl_band_color_set <- function() {
  band <- acl_theme("se_color")
  palette <- tryCatch(.acl_palette_name(acl_theme("palette") %||% "default"), error = function(e) "default")
  !is.null(band) && !identical(band, .acl_palette_roles(palette)$se_color)
}

# A y axis that includes zero without a gap below it, when y_zero is TRUE.
# The limits are a function, so that each panel of a facet with free scales
# includes zero, and the plot keeps its layers.
.acl_y_zero <- function(enabled = isTRUE(acl_theme("y_zero"))) {
  if (!enabled) return(NULL)
  ggplot2::scale_y_continuous(
    limits = function(range) if (length(range) == 2L && all(is.finite(range)))
      c(min(0, range[1L]), max(0, range[2L])) else range,
    expand = ggplot2::expansion(mult = c(0, 0.1)))
}

# Form of a total recruitment or catch series: "bar" or "line". NULL takes
# the bars setting of the theme.
.acl_geom_form <- function(geom = NULL) {
  if (is.null(geom)) return(if (isTRUE(acl_theme("bars"))) "bar" else "line")
  .acl_match_choice(geom, c("bar", "line"), "geom")
}

# Bars of a time series: 0.8 of the time step wide, so quarterly series work.
# Interval bars on them are thin and dark, with caps a third of the bar
# width for any number of bars and any time step (.acl_errorbar_layers()).
# `x` and `y` name the columns; `times` are the time steps of the series.
.acl_bar_width <- 0.8
.acl_bar_layers <- function(x, y, fill, times, se = FALSE, se_color = NULL, se_alpha = 1) {
  times <- sort(unique(as.numeric(times)))
  step <- if (length(times) > 1L) min(diff(times)) else 1
  layers <- list(ggplot2::geom_col(ggplot2::aes(x = !!as.name(x), y = !!as.name(y)),
                                   fill = fill, width = .acl_bar_width * step))
  if (se) layers <- c(layers, .acl_errorbar_layers(
    ggplot2::aes(x = !!as.name(x), ymin = lower, ymax = upper),
    colour = se_color %||% "grey20", alpha = se_alpha, width = .acl_bar_width * step / 3))
  layers
}

# Error bars that can be seen on any fill: a white error bar with a wider
# line is drawn under the dark one, so that the part inside a dark bar has a
# light outline and the part on a white panel looks as before. `width` is
# the cap width in data units.
.acl_errorbar_layers <- function(mapping, colour = "grey20", alpha = 1, linewidth = 0.4,
                                 width = 0.3, ...) {
  list(ggplot2::geom_errorbar(mapping, colour = "white", alpha = alpha, linewidth = linewidth + 0.6,
                              width = width, ...),
       ggplot2::geom_errorbar(mapping, colour = colour, alpha = alpha, linewidth = linewidth,
                              width = width, ...))
}

# An angle of tick labels: NULL or one number of degrees from -90 to 90.
# acl_theme_set() and theme_acl() share this check.
.acl_check_x_angle <- function(x_angle) {
  if (!is.null(x_angle) &&
      (!is.numeric(x_angle) || length(x_angle) != 1L || !is.finite(x_angle) || abs(x_angle) > 90))
    stop("x_angle must be NULL or one number of degrees between -90 and 90.", call. = FALSE)
  invisible(x_angle)
}

# TRUE for one color name or code that R can draw.
.acl_is_color <- function(x) {
  is.character(x) && length(x) == 1L && !is.na(x) && nzchar(x) &&
    !inherits(try(grDevices::col2rgb(x), silent = TRUE), "try-error")
}

# TRUE for one line type that ggplot2 and grid can draw.
.acl_is_linetype <- function(x) {
  if (is.numeric(x)) return(length(x) == 1L && is.finite(x) && x == round(x) && x >= 0 && x <= 6)
  is.character(x) && length(x) == 1L && !is.na(x) &&
    (x %in% c("blank", "solid", "dashed", "dotted", "dotdash", "longdash", "twodash") ||
       (grepl("^[0-9A-Fa-f]+$", x) && nchar(x) %in% c(2L, 4L, 6L, 8L)))
}

# A size setting: NULL or one positive number.
.acl_check_size <- function(x, key) {
  if (!is.null(x) && (!is.numeric(x) || length(x) != 1L || !is.finite(x) || x <= 0))
    stop(key, " must be one positive number, for example ", format(.acl_defaults[[key]] %||% 2.5), ".",
         call. = FALSE)
  invisible(x)
}

# The lists titles, xlab and ylab of acl_theme_set(): the keys that the
# plots read, each with a text, "" or NA (no title), or NULL (the default).
.acl_check_label_list <- function(x, key) {
  if (is.null(x)) return(invisible(x))
  if (!is.list(x) || is.null(names(x)) || anyNA(names(x)) || any(!nzchar(names(x))))
    stop(key, " must be a named list, for example ", key, " = list(",
         c(titles = "SSB = \"My title\"", xlab = "year = \"Survey year\"", ylab = "ssb = \"SSB (t)\"")[[key]],
         ").", call. = FALSE)
  unknown <- setdiff(names(x), names(.acl_defaults[[key]]))
  if (length(unknown))
    stop(key, " has unknown keys: ", paste(unknown, collapse = ", "), ". The keys are the names of acl_theme(\"",
         key, "\").", call. = FALSE)
  for (nm in names(x)) {
    value <- x[[nm]]
    ok <- is.null(value) || is.expression(value) || is.language(value) ||
      (length(value) == 1L && (is.character(value) || is.na(value)))
    if (!ok) stop(key, "$", nm, " must be one text, \"\" or NA (none), or NULL (the default).", call. = FALSE)
  }
  invisible(x)
}

.acl_check_color <- function(x, arg, extra = NULL) {
  valid <- is.character(x) && length(x) == 1L && !is.na(x) &&
    !inherits(try(grDevices::col2rgb(x), silent = TRUE), "try-error")
  if (!valid) stop(arg, " must be one color name or code", if (!is.null(extra)) paste0(" ", extra),
                   ", for example \"#002b5f\".", call. = FALSE)
  invisible(x)
}

# Supported base themes. Names are accepted with or without the prefix.
.acl_theme_names <- paste0("theme_", c("bw", "minimal", "classic", "gray", "grey",
                                        "light", "linedraw", "dark", "void"))

.acl_describe_value <- function(x) {
  if (is.character(x) && length(x) == 1L && !is.na(x)) paste0("\"", x, "\"") else
    paste0("of class ", class(x)[1L])
}

# Full name of a supported ggplot2 theme; an error or NULL for anything else.
.acl_theme_name <- function(x, arg = "base_theme", error = TRUE) {
  if (is.character(x) && length(x) == 1L && !is.na(x) && nzchar(x)) {
    # In any letter case, with or without the prefix.
    name <- if (startsWith(tolower(x), "theme_")) x else paste0("theme_", x)
    position <- .acl_choice_position(name, .acl_theme_names)
    if (position > 0L) return(.acl_theme_names[position])
  }
  if (!error) return(NULL)
  stop(arg, " ", .acl_describe_value(x), " is not a supported theme name. Use one of: ",
       paste(sub("^theme_", "", .acl_theme_names), collapse = ", "),
       ". Add other themes to a plot with + ggplot2::theme().", call. = FALSE)
}

#' Build x-axis scale with breaks and expand
#'
#' Explicit breaks from the plot call are always used. The global x_breaks
#' setting is used only on an axis of the kind its values fit (see
#' \code{.acl_global_breaks()}): one global setting cannot fit time, age and
#' length axes at once, and it never labels an axis of values. Otherwise the
#' breaks are \code{auto_breaks}, or pretty breaks when that is NULL, or the
#' breaks of a time axis when \code{time = TRUE}.
#' @param x_breaks Breaks given in the plot call, or NULL.
#' @param n_breaks Target number of automatic breaks.
#' @param values Numeric x coordinates of the plot, or NULL when unknown.
#' @param auto_breaks Numeric vector or function of automatic breaks, or
#'   NULL. The breaks of \code{.acl_age_breaks()} also give the axis
#'   unlabelled minor tick marks at the fitted ages.
#' @param labels Labels or labelling function passed to the scale.
#' @param check_overlap Logical. Omit automatic tick labels that would
#'   overprint in narrow facets.
#' @param time Logical. The axis is a time axis in years: labels at whole
#'   years by the rule of \code{.acl_time_axis()}, the first and the last
#'   year always among them, and unlabelled minor tick marks between them.
#'   A series of time steps shorter than a year that spans less than two
#'   years is labelled at time steps instead, the first and the last among
#'   them, with the labels of \code{.acl_time_labels()} ("2000.08",
#'   "2000 Q2") unless \code{labels} is given.
#'   \code{.acl_tidy_axes()} adapts both to the layout.
#' @param axis Kind of axis for the global x_breaks setting: "time", "age",
#'   "length" or "value". The default is "time" for a time axis and "value"
#'   otherwise.
#' @param time_step The time step in years for comparisons of two fits.
#'   With NULL, infer the step from a single series.
#' @keywords internal
.acl_scale_x <- function(x_breaks = NULL, n_breaks = 10, values = NULL,
                         auto_breaks = NULL, labels = ggplot2::waiver(),
                         check_overlap = FALSE, time = FALSE,
                         axis = if (time) "time" else "value", time_step = NULL) {
  brks <- if (!is.null(x_breaks)) x_breaks else
    .acl_global_breaks(values, axis)
  expd <- acl_theme("x_expand")
  if (is.null(expd)) expd <- c(0.01, 0.01)
  automatic <- is.null(brks)
  minor <- ggplot2::waiver()
  guide <- ggplot2::waiver()
  times <- if (time) .acl_finite_values(values) else numeric()
  if (automatic && length(times)) {
    info <- list(range = range(times), step = time_step %||% .acl_series_step(times))
    axis <- .acl_time_axis(info$range, info$step)
    brks <- .acl_time_breaks(axis$step, info, axis$gap)
    minor <- .acl_time_minor(axis$minor, info$range)
    guide <- ggplot2::guide_axis(minor.ticks = TRUE)
    # A short series of sub-annual time steps is labelled at time steps.
    if (axis$at_steps && inherits(labels, "waiver")) labels <- .acl_time_step_labels(info$step)
  } else if (automatic) {
    brks <- if (is.null(auto_breaks)) .acl_whole_breaks(n_breaks) else auto_breaks
    if (check_overlap) guide <- ggplot2::guide_axis(check.overlap = TRUE)
    # An age axis (.acl_age_breaks()) has unlabelled minor ticks.
    age <- .acl_breaks_attr(brks, "acl_age")
    if (!is.null(age)) {
      minor <- .acl_age_minor(age$ages, age$minor)
      guide <- ggplot2::guide_axis(minor.ticks = TRUE, check.overlap = check_overlap)
    }
  }
  scale <- ggplot2::scale_x_continuous(
    breaks = brks, minor_breaks = minor, labels = labels,
    expand = ggplot2::expansion(mult = expd),
    guide = guide
  )
  # A time axis with breaks given in the call or the theme: .acl_tidy_axes()
  # gives its labels the angle of the theme key x_angle.
  if (time && !automatic) scale$acl_time_axis <- TRUE
  scale
}

.acl_finite_values <- function(values) {
  values <- suppressWarnings(as.numeric(values))
  values[is.finite(values)]
}

# ---------------------------------------------------------------------------
# Time axes: one rule for every plot with years on the x axis
# ---------------------------------------------------------------------------

# Width in inches at which the automatic layouts and year labels are chosen.
# acl_figure_size() recommends this width for multi-panel figures.
.acl_reference_width <- 10

# Width in inches that acl_figure_size() recommends for a plot with one
# column of panels, such as a single time series.
.acl_single_width <- 8

# Spacing of the time steps of a series in years: 1 for annual series, 0.25
# for quarterly ones.
.acl_series_step <- function(times) {
  spacing <- diff(sort(unique(times)))
  spacing <- spacing[spacing > 1e-8]
  if (!length(spacing)) 1 else min(1, min(spacing))
}

# TRUE for a time axis labelled at time steps instead of year starts: a
# series with time steps shorter than a year (`series_step`) that spans
# less than two years (`range`), whose year starts would give one or two
# labels.
.acl_step_axis <- function(range, series_step) {
  span <- diff(range)
  length(span) == 1L && is.finite(span) && span > 0 && is.finite(series_step) &&
    series_step < 1 - 1e-8 && span < 2 - 1e-8
}

# Label steps in years of a time axis labelled at time steps of
# `series_step` years: one time step, and the multiples of 2 to 24 time
# steps that divide a year or are whole years, so that the labels fall on
# the same time steps in every year (every 2nd, 3rd, 4th or 6th month,
# every half year). The last step, at least two years, labels only the
# first and the last time step.
.acl_step_label_steps <- function(series_step) {
  strides <- c(1, 2, 3, 4, 5, 6, 8, 10, 12, 24)
  steps <- strides * series_step
  aligned <- abs(1 / steps - round(1 / steps)) < 1e-6 | abs(steps - round(steps)) < 1e-6
  unique(c(steps[strides == 1 | aligned], ceiling(2 / series_step - 1e-8) * series_step))
}

# Origin of the labels of a time axis labelled at time steps: the start of
# the year of the first time step `first` when the time steps of
# `series_step` years fall on it, otherwise the time step of the series
# nearest to it. Label positions are counted from this origin, within two
# years of the axis, so that the rounding of a time step of 1/12 year does
# not add up over the 24000 time steps since the year 0.
.acl_time_origin <- function(first, series_step) {
  year <- floor(first + 1e-8)
  offset <- first - year
  shift <- offset - round(offset / series_step) * series_step
  year + if (abs(shift) < 1e-8) 0 else shift
}

# Tick labels of a time axis labelled at time steps of `series_step` years:
# the labels of .acl_time_labels() without "Year" ("2000 Q2" for quarterly
# steps, "2000.08" for monthly ones).
.acl_time_step_labels <- function(series_step) {
  force(series_step)
  function(x) {
    out <- rep(NA_character_, length(x))
    ok <- is.finite(x)
    if (any(ok)) out[ok] <- .acl_time_labels(x[ok], step = series_step, prefix = FALSE)
    out
  }
}

# Years between labels when the axis spans the figure: every year up to 12
# years, every 2nd up to 30, every 5th up to 60 and every 10th beyond.
.acl_time_label_step <- function(n_years) {
  if (n_years <= 12) 1 else if (n_years <= 30) 2 else if (n_years <= 60) 5 else 10
}

# Steps that labelled years may take, in increasing order.
.acl_label_steps <- c(1, 2, 5, 10, 20, 50, 100, 200, 500, 1000)

# Width in inches of one panel in a figure of `width` inches with `cols`
# columns of panels: the room of the axis title and margins is taken from
# the figure and the room of the y tick labels from each panel.
.acl_panel_width <- function(cols = 1, width = .acl_reference_width) {
  max(0.4, (width - 0.6) / max(1, cols) - 0.45)
}

# Label step, minor tick step, label angle and label gap of a time axis that
# covers `range` (in years) with time steps of `series_step` years, in a
# panel of a figure with `cols` columns of panels in all. Labels of 4-digit
# years take about (4 + 1) characters at the axis text size, a gap of one
# character included; slanted labels at 45 degrees need about 1.7 text
# heights between them. Single-panel figures keep horizontal labels and take
# a larger step when the labels would touch. In multi-panel figures the
# labels keep the wanted density (the step of the single-panel rule with one
# or two columns, the next step with more) and are slanted when they would
# touch; a larger step comes only when slanted labels would touch too.
# `angle` (the theme key x_angle) fixes the angle: 0 keeps the labels
# horizontal.
#
# The first and the last year are always labelled (.acl_time_positions()),
# and a multiple of the step closer to them than `gap` years is not: `gap`
# is the distance at which two labels at the chosen angle do not touch, for
# a single panel at the width that acl_figure_size() recommends for it (8
# inches) and for multi-panel figures at the reference width. In
# multi-panel figures the labels are slanted when horizontal labels would
# lose such a multiple and slanted ones would keep it.
#
# A series with time steps shorter than a year that spans less than two
# years (.acl_step_axis()) is labelled at time steps instead: the first and
# the last time step and every time step at a multiple of the label step
# (.acl_step_label_steps()), with the labels of .acl_time_step_labels()
# ("2000.08", "2000 Q2") and their width in characters (`nchar` of the
# result). Minor ticks then mark the time steps.
.acl_time_axis <- function(range, series_step = 1, cols = 1, width = .acl_reference_width,
                           angle = acl_theme("x_angle"), size = acl_theme("axis_text_size"),
                           nchar = 4L) {
  size <- size %||% 10
  span <- diff(range)
  at_steps <- .acl_step_axis(range, series_step)
  if (at_steps) {
    steps <- .acl_step_label_steps(series_step)
    base <- steps[1L]
    grid <- range[1L] + seq.int(0L, round(span / series_step)) * series_step
    nchar <- max(base::nchar(.acl_time_labels(grid, step = series_step, prefix = FALSE)))
  } else {
    years <- floor(range[2L] + 1e-8) - ceiling(range[1L] - 1e-8) + 1
    base <- .acl_time_label_step(max(1, years))
    steps <- .acl_label_steps[.acl_label_steps >= base]
  }
  if (!is.finite(span) || span <= 0)
    return(list(step = base, minor = series_step, angle = if (is.null(angle) || cols <= 1) 0 else angle,
                gap = NULL, at_steps = FALSE, nchar = nchar))
  expansion <- acl_theme("x_expand") %||% c(0.01, 0.01)
  # Labels of time steps, longer than years, are spaced for the width of a
  # single panel at the size that acl_figure_size() recommends for it.
  per_year <- .acl_panel_width(cols, if (at_steps && cols <= 1) min(width, .acl_single_width) else width) /
    (span * (1 + sum(expansion)))
  char <- 0.6 * size / 72
  # Distance in inches between the centres of two labels that do not touch.
  room <- function(a) if (a == 0) (nchar + 1) * char else 1.2 * size / 72 / sin(abs(a) * pi / 180)
  flat <- function(step) per_year * step >= room(0)
  slanted <- function(step, a = 45) per_year * step >= room(a)
  first <- function(ok) { hit <- which(vapply(steps, ok, logical(1))); if (length(hit)) steps[hit[1L]] else NA }
  if (!is.null(angle) && angle != 0) {
    step <- first(function(s) slanted(s, angle)); chosen <- angle
  } else if (!is.null(angle) || cols <= 1) {
    step <- first(flat); chosen <- 0
  } else {
    wanted <- if (cols <= 2) base else steps[min(2L, length(steps))]
    step <- first(flat); chosen <- 0
    if (is.na(step) || step > wanted) {
      step <- NA
      for (s in steps[steps >= wanted]) {
        if (flat(s)) { step <- s; chosen <- 0; break }
        if (slanted(s)) { step <- s; chosen <- 45; break }
      }
    }
  }
  if (is.na(step)) step <- steps[length(steps)]
  # Years between the centres of two labels at angle `a` that do not touch,
  # at most the label step.
  saved <- .acl_panel_width(cols, if (cols <= 1) min(width, .acl_single_width) else width) /
    (span * (1 + sum(expansion)))
  gap <- function(a) min(step, room(a) / saved)
  positions <- function(a) .acl_time_positions(range, step, gap(a), unit = if (at_steps) series_step,
                                               origin = if (at_steps) .acl_time_origin(range[1L], series_step) else 0)
  if (is.null(angle) && cols > 1 && chosen == 0 && length(positions(45)) > length(positions(0)))
    chosen <- 45
  # Minor ticks at the time steps, or at whole years, or at a fifth or a half
  # of the label step, whichever is the first to leave 0.03 inch between them.
  # An axis labelled at time steps has minor ticks at the time steps only.
  candidates <- if (at_steps) c(series_step, step) else
    unique(c(if (series_step < 1) series_step, 1, step / 5, step / 2, step))
  candidates <- candidates[candidates <= step & abs(step / candidates - round(step / candidates)) < 1e-8]
  minor <- candidates[which(per_year * candidates >= 0.03)[1L]]
  if (is.na(minor)) minor <- step
  list(step = step, minor = minor, angle = chosen, gap = gap(chosen), at_steps = at_steps, nchar = nchar)
}

# Label positions of a time axis that shows the years `range` (from the
# first to the last time step in a panel): the year of the first and of the
# last time step, and the multiples of `step` between them. On an axis with
# several time steps per year the labels stay at year starts: the start of
# the first and of the last year, within `range`, that holds a time step. A
# multiple of the step closer than `gap` years to the first or the last
# label is left out; the first and the last label never are. A range within
# one year that holds no year start is labelled at its first time step.
#
# An axis labelled at time steps (.acl_step_axis()) gives `unit`, the time
# step of the series in years, and `origin`, a time step of the series near
# the axis (.acl_time_origin()): the first and the last label are then the
# first and the last time step within `range`, and the labels between them
# are the time steps at a multiple of `step` from the origin.
.acl_time_positions <- function(range, step, gap = step / 2, unit = NULL, origin = 0) {
  lower <- min(range); upper <- max(range)
  if (is.null(unit)) {
    first <- ceiling(lower - 1e-8); last <- floor(upper + 1e-8)
  } else {
    first <- origin + ceiling((lower - origin) / unit - 1e-8) * unit
    last <- origin + floor((upper - origin) / unit + 1e-8) * unit
  }
  if (last < first) return(lower)
  from <- ceiling((lower - origin) / step - 1e-8) * step + origin
  to <- floor((upper - origin) / step + 1e-8) * step + origin
  regular <- if (to >= from) seq(from, to, by = step) else numeric()
  near <- function(end) abs(regular - end) > 1e-8 & abs(regular - end) < gap - 1e-8
  regular <- regular[!near(first) & !near(last)]
  sort(unique(round(c(first, regular, last), 8)))
}

# Breaks of a time axis: the labels of .acl_time_positions() for the years
# of each panel, with `gap` from .acl_time_axis() (half a step when NULL).
# `info` (the range and time step of the series) lets .acl_tidy_axes()
# choose the step again for the layout of the figure. ggplot2 passes the
# scale of the panel as `self`, whose range is the range of the data in
# that panel when the facets have free x scales; without it the limits are
# those of the panel, within the series. A series that .acl_step_axis()
# labels at time steps is labelled at the time steps of the series.
.acl_time_breaks <- function(step, info = NULL, gap = NULL) {
  force(step); force(gap)
  at_steps <- !is.null(info$range) && .acl_step_axis(info$range, info$step)
  unit <- if (at_steps) info$step
  origin <- if (at_steps) .acl_time_origin(info$range[1L], info$step) else 0
  structure(function(limits, self = NULL) {
    if (length(limits) != 2L || !all(is.finite(limits))) return(numeric())
    shown <- range(limits)
    # No label beyond the first or the last time step of the series, or of
    # the data of the panel.
    if (!is.null(info$range)) {
      data <- .acl_scale_range(self)
      shown <- c(max(c(shown[1L], info$range[1L], data[1L])), min(c(shown[2L], info$range[2L], data[2L])))
      # A panel that shows none of the series (no data at all) has no labels.
      if (shown[1L] > shown[2L] + 1e-8) return(numeric())
    }
    .acl_time_positions(shown, step, gap %||% (step / 2), unit = unit, origin = origin)
  }, acl_time = info, acl_step = step)
}

# Range of the data on which a continuous scale was trained (for free
# facet scales, the data of one panel), or NULL.
.acl_scale_range <- function(scale) {
  if (!inherits(scale, "ScaleContinuous")) return(NULL)
  limits <- tryCatch(if (scale$is_empty()) NULL else scale$get_limits(), error = function(e) NULL)
  if (is.numeric(limits) && length(limits) == 2L && all(is.finite(limits))) sort(limits) else NULL
}

# Minor breaks of a time axis: every `minor` years within the time range of
# the series, `range`, plus its first and last time step, so that both ends
# are marked and no tick marks a year outside the data, however far the
# expansion of the axis reaches.
.acl_time_minor <- function(minor, range) {
  force(minor); force(range)
  function(limits) {
    if (length(limits) != 2L || !all(is.finite(limits)) ||
        max(limits) < range[1L] - 1e-8 || min(limits) > range[2L] + 1e-8) return(numeric())
    from <- ceiling(max(min(limits), range[1L]) / minor - 1e-8) * minor
    to <- floor(min(max(limits), range[2L]) / minor + 1e-8) * minor
    ticks <- if (to >= from) seq(from, to, by = minor) else numeric()
    ends <- range[range >= min(limits) - 1e-8 & range <= max(limits) + 1e-8]
    sort(unique(round(c(ticks, ends), 8)))
  }
}

# Theme layer of tick labels at `angle` degrees: slanted labels end at their
# tick mark for positive angles (right and top aligned) and start at it for
# negative angles (left and top aligned), so that they run down to the left
# or to the right of the tick. Vertical labels, at 90 and -90 degrees, are
# centered on their tick. .acl_label_reach() gives the room that the labels
# need at the right.
.acl_x_angle_theme <- function(angle) {
  if (is.null(angle)) return(NULL)
  ggplot2::theme(axis.text.x = if (angle == 0) ggplot2::element_text(angle = 0, hjust = 0.5, vjust = 1) else
    ggplot2::element_text(angle = angle, hjust = if (angle > 0) 1 else 0,
                          vjust = if (abs(angle) == 90) 0.5 else 1))
}

# Distance in points that a tick label of `nchar` characters at `angle`
# degrees (.acl_x_angle_theme()) reaches to the right of its tick mark, at
# the text size `size`: half its width when it is horizontal and centered on
# the tick; half a line when it is vertical (90 or -90 degrees) and centered
# on the tick; none at another positive angle, where it ends at the tick
# (the height of the text, at most one line, reaches beyond it, which the
# expansion of the axis and the plot margin hold); and the width of the
# slanted label at another negative angle, where it starts at the tick. A
# character is taken as 0.6 of the text size and a line of text as the text
# size.
.acl_label_reach <- function(nchar, angle, size) {
  char <- 0.6 * size
  if (angle == 0) return(nchar / 2 * char)
  if (abs(angle) == 90) return(0.5 * size)
  if (angle > 0) return(0)
  nchar * char * cos(abs(angle) * pi / 180)
}

# Distance in points that a tick label of `nchar` characters at `angle`
# degrees (.acl_x_angle_theme()) reaches to the left of its tick mark, at
# the text size `size`, the counterpart of .acl_label_reach(): half its
# width when it is horizontal; half a line when it is vertical; the width of
# the slanted label at another positive angle, where it ends at the tick;
# and the slanted height of one line at another negative angle, where it
# starts at the tick.
.acl_label_left <- function(nchar, angle, size) {
  char <- 0.6 * size
  if (angle == 0) return(nchar / 2 * char)
  if (abs(angle) == 90) return(0.5 * size)
  if (angle > 0) return(nchar * char * cos(angle * pi / 180))
  size * sin(abs(angle) * pi / 180)
}

# A grid unit in points (1/72.27 inch, the unit of ggplot2 text sizes): one
# value for each value of an absolute unit (points, big points, inches,
# centimeters, millimeters), NA for other units, such as lines or "null".
.acl_points <- function(x) {
  if (!inherits(x, "unit") || !length(x)) return(NA_real_)
  per <- c(points = 1, bigpts = 72.27 / 72, inches = 72.27, cm = 72.27 / 2.54, mm = 72.27 / 25.4)
  value <- tryCatch(as.numeric(x), error = function(e) rep(NA_real_, length(x)))
  value * unname(per[grid::unitType(x)])
}

# Pretty breaks that are whole numbers when the axis spans four units or
# more, so that a quarterly time axis is labelled by year ("2002", not
# "2002.5").
.acl_whole_breaks <- function(n) {
  force(n)
  structure(function(limits) {
    breaks <- scales::pretty_breaks(n = n)(limits)
    if (length(limits) == 2L && all(is.finite(limits)) && diff(range(limits)) >= 4) {
      whole <- breaks[abs(breaks - round(breaks)) < 1e-8]
      if (length(whole) >= 2L) breaks <- whole
    }
    # Narrow facet panels: no more than n labels, every k-th break.
    if (n <= 3L && length(limits) == 2L && all(is.finite(limits))) {
      breaks <- breaks[breaks >= min(limits) - 1e-8 & breaks <= max(limits) + 1e-8]
      if (length(breaks) > n)
        breaks <- breaks[seq.int(1L, length(breaks), by = ceiling((length(breaks) - 1L) / (n - 1L)))]
    }
    breaks
  }, acl_n_breaks = n)
}

# The global x_breaks setting for an axis of kind `axis`, or NULL when it
# does not suit that axis. One setting serves time, age and length axes, so
# it is used only on an axis of the kind its values fit: on a time axis when
# at least one break lies on it; on an age or length axis when the breaks
# that lie on it span at least half of its range, so that age breaks such as
# 1, 3, 5 do not label a length axis from 5 to 49; never on an axis of
# values such as the SSB axis of plot_SSB_Rec(). `values` are the x
# coordinates of the plot.
.acl_global_breaks <- function(values = NULL, axis = "time") {
  breaks <- acl_theme("x_breaks")
  if (is.null(breaks) || identical(axis, "value")) return(NULL)
  if (is.null(values)) return(breaks)
  values <- suppressWarnings(as.numeric(values))
  values <- values[is.finite(values)]
  if (!length(values) || !is.numeric(breaks)) return(breaks)
  limits <- range(values)
  tolerance <- 1e-8 * max(1, abs(limits))
  inside <- breaks[is.finite(breaks) & breaks >= limits[1L] - tolerance & breaks <= limits[2L] + tolerance]
  if (identical(axis, "time")) return(if (length(inside)) breaks else NULL)
  if (length(inside) >= 2L && diff(range(inside)) >= 0.5 * diff(limits) - tolerance) breaks else NULL
}

# Number of automatic axis breaks that fit one panel of a facet_wrap() layout
# with this many panels. `budget` is the number of tick labels that fit across
# the whole figure: about 12 four-digit years, or 20 shorter age or length labels.
.acl_facet_n_breaks <- function(n_panels, facet_ncol = NULL, max_breaks = 10, budget = 12) {
  columns <- if (is.null(facet_ncol)) .acl_facet_columns(n_panels) else facet_ncol
  if (!is.numeric(columns) || length(columns) != 1L || !is.finite(columns) || columns < 1)
    return(max_breaks)
  as.integer(max(2, min(max_breaks, floor(budget / columns))))
}


# Default number of columns for `n` facet panels: panels clearly wider than
# tall at a figure width of about 10 inches (at most 6 columns up to 36
# panels), never more rows than columns, as few empty cells as possible and
# no last row with a single panel where a better grid exists. 4 panels give
# 2 x 2, 15 give 5 x 3, 20 give 5 x 4, 21 give 6 x 4, 23 give 6 x 4 and 33
# give 6 x 6; more than 36 panels need more than 6 columns. A facet_ncol or
# facet_nrow given in the call wins. `chars` is the number of characters of
# the longest facet label: when the labels would wrap onto two lines in that
# layout (.acl_strip_wraps()), the layout takes the most columns that keep
# them on one line, avoiding a last row with a single panel where it can,
# so that 23 panels labelled "Length bin 122.5" give 5 x 5.
.acl_facet_columns <- function(n, chars = 0L) {
  n <- max(1L, as.integer(n))
  if (n <= 3L) return(n)
  options <- 2:max(6L, ceiling(sqrt(n)))
  options <- options[options <= n & ceiling(n / options) <= options]
  cost <- vapply(options, function(cols) {
    rows <- ceiling(n / cols)
    (cols * rows - n) + 3 * (rows > 1L && n %% cols == 1L) + 2 * abs(log(cols / rows / 1.4))
  }, numeric(1))
  best <- options[which.min(cost)]
  if (!.acl_strip_wraps(chars, best)) return(best)
  fewer <- options[options < best]
  fewer <- fewer[!vapply(fewer, function(cols) .acl_strip_wraps(chars, cols), logical(1))]
  if (!length(fewer)) return(best)
  whole <- fewer[n %% fewer != 1L]
  max(if (length(whole)) whole else fewer)
}

# Characters of a facet label that fit one line of a panel in a figure of
# the reference width with `cols` columns, at the strip text size.
.acl_strip_room <- function(cols) {
  size <- acl_theme("strip_text_size") %||% 10
  max(6L, floor(.acl_panel_width(cols) / (0.68 * size / 72)))
}

# TRUE when a facet label of `chars` characters is wrapped onto two lines
# by .acl_wrap_strips() in a layout of `cols` columns. Plain strips hold a
# third more in a smaller font on one line.
.acl_strip_wraps <- function(chars, cols) {
  if (cols < 2L || !length(chars) || chars <= 0) return(FALSE)
  width <- .acl_strip_room(cols)
  if (chars <= width) return(FALSE)
  !(identical(acl_theme("strip"), "plain") && chars <= floor(width * 4 / 3))
}

# Labels of the panels of a facet_wrap() plot with the default labeller, or
# an empty vector.
.acl_strip_labels <- function(p) {
  facet <- p$facet
  if (!inherits(facet, "FacetWrap") || !identical(facet$params$labeller, ggplot2::label_value))
    return(character())
  vars <- names(facet$params$facets)
  frames <- c(list(p$data), lapply(p$layers, function(layer) layer$data))
  unlist(lapply(frames, function(d)
    if (is.data.frame(d) && all(vars %in% names(d))) as.character(unlist(d[vars])) else NULL))
}

# Characters of the longest facet label of a plot, 0 without labels.
.acl_strip_chars <- function(p) {
  labels <- .acl_strip_labels(p)
  if (length(labels)) max(nchar(labels), na.rm = TRUE) else 0L
}

# Position of the legend in the panel whose legend a patchwork collects
# (plot_layout(guides = "collect")). The panel lays out the keys: in a column
# for a legend that the figure places at the left or the right, in a row
# for a legend below or above the panels.
.acl_collected_legend_position <- function(legend_pos)
  if (isTRUE(legend_pos %in% c("left", "right"))) legend_pos else "bottom"

# Position of a legend that the panels of a multi-panel figure share
# (patchwork, plot_layout(guides = "collect")). patchwork places such a
# legend only beside the panels, so "inside" gives the position of "bottom";
# the other positions are kept.
.acl_shared_legend_position <- function(legend_pos)
  if (identical(legend_pos, "inside")) "bottom" else legend_pos

# Apply the same typography to a patchwork's outer title and panel titles.
.acl_annotation_theme <- function(legend_pos, font_family = NULL, title_size = NULL,
                                  title_hjust = NULL) {
  title_args <- list(size = title_size %||% acl_theme("title_size"),
                     hjust = title_hjust %||% acl_theme("title_hjust"))
  face <- acl_theme("title_face") %||% "plain"
  if (!identical(face, "plain")) title_args$face <- face
  do.call(ggplot2::theme, c(list(
    text = ggplot2::element_text(family = font_family %||% acl_theme("font_family")),
    plot.title = do.call(ggplot2::element_text, title_args)),
    if (!is.null(legend_pos)) list(legend.position = legend_pos)))
}


#' Get comparison plot defaults, merging global settings with per-call overrides
#'
#' Resolves colors/linetypes with this priority:
#' \enumerate{
#'   \item Per-call argument (e.g. \code{colors = c("blue","red")})
#'   \item Global theme with matching names (e.g. \code{compare_colors = c(ACL = "blue", ...)})
#'   \item Global theme positional (first value -> model1, second -> model2)
#'   \item Hard-coded fallback
#' }
#'
#' @param colors Per-call override. Named or unnamed vector of 2.
#' @param linetypes Per-call override.
#' @param line_size Per-call override.
#' @param point_size Per-call override.
#' @param se_alpha Per-call override.
#' @param legend_pos Per-call override, checked as compare_legend_pos of
#'   acl_theme_set() is.
#' @param facet_ncol Per-call override.
#' @param facet_scales Per-call override.
#' @param m1 Model 1 name.
#' @param m2 Model 2 name.
#' @return A named list of resolved settings.
#' @keywords internal
.acl_compare_defaults <- function(colors = NULL, linetypes = NULL,
                                  line_size = NULL, point_size = NULL,
                                  se_alpha = NULL, legend_pos = NULL,
                                  facet_ncol = NULL, facet_scales = NULL,
                                  m1 = "Model 1", m2 = "Model 2") {

  # Helper: resolve a 2-element vector (color or linetype) to named c(m1=..., m2=...)
  resolve_pair <- function(user_val, theme_key, fallback) {
    argument <- sub("^compare_", "", theme_key)
    # Priority 1: per-call argument. A value that cannot describe two models
    # is reported and replaced by the active theme, not by package defaults.
    val <- user_val
    if (!is.null(val) && length(val) < 2L) {
      warning(argument, " must contain two values, one per model; it has ", length(val),
              ". Using the global ", theme_key, " setting.", call. = FALSE)
      val <- NULL
    }
    # Priority 2: global theme
    if (is.null(val)) {
      val <- acl_theme(theme_key)
      if (!is.null(val) && length(val) < 2L) {
        warning("The global ", theme_key, " setting must contain two values, one per model; it has ",
                length(val), ". Using the package defaults.", call. = FALSE)
        val <- NULL
      }
    }
    # Priority 3: fallback
    if (is.null(val)) val <- fallback

    # If named and both model names match, use by name
    if (!is.null(names(val)) && m1 %in% names(val) && m2 %in% names(val)) {
      return(stats::setNames(val[c(m1, m2)], c(m1, m2)))
    }
    # Otherwise use positionally: first = model1, second = model2
    stats::setNames(val[1:2], c(m1, m2))
  }
  # A legend position given in the call takes the values of the setting
  # compare_legend_pos, in any letter case; any other value is an error.
  if (!is.null(legend_pos))
    legend_pos <- .acl_match_choice(legend_pos, .acl_legend_positions, "legend_pos")

  list(
    colors     = resolve_pair(colors,    "compare_colors",    .acl_defaults$compare_colors),
    linetypes  = resolve_pair(linetypes, "compare_linetypes", c("solid", "dashed")),
    line_size  = line_size %||% .acl_auto_size("compare_line_size"),
    point_size = point_size %||% acl_theme("compare_point_size") %||% acl_theme("point_size") %||% 2.5,
    se_alpha   = if (!is.null(se_alpha))   se_alpha   else (acl_theme("compare_se_alpha")   %||% 0.25),
    legend_pos = .acl_legend_position(if (!is.null(legend_pos)) legend_pos else
      (acl_theme("compare_legend_pos") %||% "bottom")),
    facet_ncol = facet_ncol %||% acl_theme("compare_facet_ncol"),
    facet_scales = .acl_facet_scales(if (!is.null(facet_scales)) facet_scales else
      (acl_theme("compare_facet_scales") %||% "free_y"))
  )
}

# base R fallback for %||% (available in R >= 4.0 but define for safety)
`%||%` <- function(x, y) if (is.null(x)) y else x


# The first and the last length bin of a fit are open: they hold every
# length below the first border and above the last one. An end label written
# as an interval, such as "10-15", is therefore shown as "<15" or ">50". With
# `border` (the borders of the fit, as from .acl_len_borders()) the shown
# value is the border, so that bins labelled "13-17" and "53-57" with borders
# 17.5 and 52.5 read "<17.5" and ">52.5". Without `border` the value comes
# from the label itself, as in "<17" for "13-17". Labels that are not
# intervals are kept.
#' Fix length bin labels
#' @keywords internal
.acl_fix_len_labels <- function(len_label, prefix = "Length bin", border = NULL) {
  labels <- as.character(len_label)
  n <- length(labels)
  if (n >= 2L) {
    edges <- c(1L, n)
    text <- trimws(labels[edges])
    parts <- regmatches(text, regexec(.acl_length_interval_pattern, text, perl = TRUE))
    known <- is.numeric(border) && length(border) == n - 1L && all(is.finite(border))
    # The number of the label, as written, when it is the border; otherwise
    # the border.
    shown <- function(text, at) {
      if (!known || abs(as.numeric(text) - at) <= 1e-8 * max(1, abs(at))) return(text)
      format(signif(at, 10), trim = TRUE, scientific = FALSE)
    }
    if (length(parts[[1L]]) == 3L)
      labels[edges[1L]] <- paste0("<", shown(parts[[1L]][3L], border[1L]))
    if (length(parts[[2L]]) == 3L)
      labels[edges[2L]] <- paste0(">", shown(parts[[2L]][2L], border[n - 1L]))
    if (anyDuplicated(labels)) labels <- as.character(len_label)
  }
  paste(prefix, labels)
}

# Borders between the length bins of a fit (fit$len_border, or the upper
# bounds of its bins but the last), for the end labels of
# .acl_fix_len_labels(); NULL when the fit has no such borders for its `n`
# bins, as in results saved by early versions.
.acl_len_borders <- function(fit, n = length(fit$len_label)) {
  usable <- function(x) is.numeric(x) && length(x) == n - 1L && all(is.finite(x)) && all(diff(x) > 0)
  border <- if (is.list(fit)) fit$len_border
  if (usable(border)) return(as.numeric(border))
  upper <- if (is.list(fit)) fit$len_upper
  if (is.numeric(upper) && length(upper) == n && usable(upper[-n])) return(as.numeric(upper[-n]))
  NULL
}


# Labels for time steps: "Year 2000" for annual labels, "2000 Q2" for
# quarterly labels, otherwise decimal years with the same number of
# decimals (.acl_decimal_times()), such as "2000.08" for monthly steps.
# Quarter labels require a quarterly time step: `step` when the caller knows
# it (the fitted growth_step), otherwise the spacing of the labels.
# Semiannual or annual series recorded at .25 or .75 keep their decimal
# labels. `prefix = FALSE` drops "Year" for axes whose title already names
# the unit. Whole-number times are years unless `step` is shorter than a
# year: then they are the first time step of a year, so a quarterly
# retrospective that ends in a first quarter reads "2004 Q1" and a monthly
# one "2004.00".
.acl_time_labels <- function(times, step = NULL, prefix = TRUE) {
  times <- as.numeric(times)
  known <- is.numeric(step) && length(step) == 1L && is.finite(step) && step > 0
  if (!(known && step < 1 - 1e-6) && all(abs(times - round(times)) < 1e-8)) {
    years <- format(round(times), trim = TRUE)
    return(if (prefix) paste("Year", years) else years)
  }
  quarters <- (times - floor(times + 1e-8)) / 0.25
  on_grid <- all(abs(quarters - round(quarters)) < 1e-6)
  if (!known) {
    spacing <- diff(sort(unique(times)))
    step <- if (length(spacing)) min(spacing) else NA_real_
  }
  quarterly <- is.finite(step) && abs(step - 0.25) < 1e-6
  if (on_grid && quarterly)
    return(sprintf("%d Q%d", as.integer(floor(times + 1e-8)), as.integer(round(quarters)) + 1L))
  .acl_decimal_times(times, step)
}

# Decimal labels of time steps, with the same number of decimals, at most
# three, for every time step of the series that runs from the first of
# `times` in steps of `step` years over at least a year: the fewest
# decimals that write every time step exactly ("2000.0", "2000.5" for
# half-yearly steps; "2000.25", "2000.75" for steps recorded at .25 and
# .75), or, when no three decimals do (monthly steps), the fewest that keep
# the labels apart ("2000.08", "2000.17"). Without a step the series is
# `times`. Time steps that three decimals cannot keep apart keep their full
# value.
.acl_decimal_times <- function(times, step = NA_real_) {
  series <- times[is.finite(times)]
  if (!length(series)) return(as.character(times))
  if (is.finite(step) && step > 0) {
    steps <- min(2000L, ceiling(max(1, diff(range(series))) / step - 1e-8))
    series <- c(series, min(series) + seq.int(0L, steps) * step)
  }
  series <- .acl_distinct_times(series)
  text <- function(x, d) formatC(x, format = "f", digits = d)
  exact <- Filter(function(d) all(abs(series - round(series, d)) < 1e-8 * pmax(1, abs(series))), 1:3)
  apart <- Filter(function(d) !anyDuplicated(text(series, d)), 1:3)
  digits <- c(exact, apart)
  if (!length(digits)) return(as.character(times))
  out <- text(times, digits[1L])
  out[!is.finite(times)] <- as.character(times[!is.finite(times)])
  out
}

# Sorted values of `x` without the values within 1e-6 of the previous one:
# a time step or an age computed twice (an axis break rounded to 8 decimals
# and the same time step from the series) counts once.
.acl_distinct_times <- function(x) {
  x <- sort(x[is.finite(x)])
  x[c(TRUE, diff(x) > 1e-6)]
}

# Factor of time-step labels in time order, for facet_wrap().
.acl_period_factor <- function(values, times = sort(unique(values)), step = NULL) {
  labels <- .acl_time_labels(times, step = step)
  factor(labels[match(values, times)], levels = labels)
}

# Time step of a fit in years: `step` (the fitted growth_step) when it is a
# positive number, otherwise the smallest spacing of its time steps `grid`,
# or NA for a single time step without a recorded step.
.acl_grid_step <- function(grid, step = NULL) {
  if (is.numeric(step) && length(step) == 1L && is.finite(step) && step > 0) return(as.numeric(step))
  spacing <- diff(sort(unique(grid[is.finite(grid)])))
  spacing <- spacing[spacing > 0]
  if (length(spacing)) min(spacing) else NA_real_
}

# Positions in the time steps of a fit (`grid`, as fit$year) of the times
# `times`, which a user or another fit supplies, with NA for a time that
# matches no time step. Every plot that matches times to the time steps of
# a fit does it here. A time matches the time step within one hundredth of
# a time step of it, the tolerance with which the input reader takes the
# time labels of data.CatL (.acl_time_grid()), so that a monthly time
# written with three decimals (2000.083) matches the time step
# 2000.08333333. `step` is the time step of the fit (.acl_grid_step()); for
# a single time step without a recorded step the times match to within
# 1 x 10^-8 of their size. The tolerance is below half a time step, so a time matches
# at most one time step. With `unique = TRUE` two of `times` that match the
# same time step are an error that names them; `what` names the times and
# `where` the fit in that message.
.acl_time_index <- function(times, grid, step = NULL, unique = FALSE, what = "times",
                            where = "the fit") {
  step <- .acl_grid_step(grid, step)
  position <- vapply(as.numeric(times), function(time) {
    if (!is.finite(time) || !length(grid)) return(NA_integer_)
    tolerance <- if (is.finite(step)) 0.01 * step else 1e-8 * max(1, abs(time))
    nearest <- which.min(abs(grid - time))
    if (abs(grid[nearest] - time) <= tolerance) nearest else NA_integer_
  }, integer(1))
  if (unique) {
    matched <- which(!is.na(position))
    twice <- matched[duplicated(position[matched])]
    if (length(twice)) {
      first <- matched[position[matched] == position[twice[1L]]][1L]
      stop("Two of the ", what, " (", format(times[first], digits = 15), " and ",
           format(times[twice[1L]], digits = 15), ") stand for the same time step ",
           format(grid[position[twice[1L]]], digits = 15), " of ", where,
           ". Give each time step once.", call. = FALSE)
    }
  }
  position
}

# The times `times` with each one that matches a time step of `grid`
# (.acl_time_index()) replaced by that time step, so that values given with
# three decimals and the series of a fit share one time axis. Other times
# are kept.
.acl_snap_times <- function(times, grid, step = NULL) {
  position <- .acl_time_index(times, grid, step)
  out <- as.numeric(times)
  out[!is.na(position)] <- grid[position[!is.na(position)]]
  out
}

# Fitted ages of the first n age classes. `plus_group = FALSE` is for
# matrices without the last age class (ALSCL FA). NULL when the fit has no
# usable age metadata, as in results saved by older versions.
.acl_fitted_ages <- function(model_result, n, plus_group = TRUE) {
  age <- model_result$age
  if (!is.numeric(age) || !is.null(dim(age)) || n < 1L ||
      length(age) != n + !plus_group || any(!is.finite(age)) || any(diff(age) <= 0))
    return(NULL)
  as.numeric(age[seq_len(n)])
}

# Labels for age classes: "Age 1", ..., "Age 15+". The last age class of both
# models accumulates older fish, so it is marked as a plus group. Ages are
# written as in .acl_age_text(), so monthly ages read "Age 0.08". Fits
# without age metadata keep the position labels "Age bin 1", ...
.acl_age_labels <- function(model_result, n, plus_group = TRUE, prefix = "Age") {
  age <- .acl_fitted_ages(model_result, n, plus_group)
  if (is.null(age)) return(paste("Age bin", seq_len(n)))
  labels <- .acl_age_text(age)
  if (plus_group) labels[n] <- paste0(labels[n], "+")
  if (nzchar(prefix)) paste(prefix, labels) else labels
}

# Number of decimals of the text of ages that three decimals do not write
# exactly, such as monthly ages: the fewest, at most three, that keep the
# ages `series` apart (2 for monthly ages). NA when at most three decimals
# write every age of the series exactly (whole, half and quarter years),
# or when three decimals cannot keep the ages apart.
.acl_age_digits <- function(series) {
  series <- .acl_distinct_times(series)
  if (!length(series) || all(abs(series - round(series, 3)) < 1e-8)) return(NA_integer_)
  for (d in 1:3) if (!anyDuplicated(formatC(series, format = "f", digits = d))) return(d)
  NA_integer_
}

# Text of the ages `x` of an age series `series`: the ages themselves when
# at most three decimals write them exactly ("1", "0.25", "0.5"), otherwise
# every age with the decimals of .acl_age_digits() ("0.08", "0.17", "1.00").
.acl_age_text <- function(x, series = x) {
  digits <- .acl_age_digits(series)
  if (is.na(digits)) return(as.character(x))
  formatC(x, format = "f", digits = digits)
}

# Text of tick labels of an age axis of the ages `series`: a tick at an age
# that at most three decimals write exactly keeps that text ("1", "2.5"),
# and other ticks take the decimals of .acl_age_digits() ("0.08").
.acl_age_tick_text <- function(x, series = x) {
  text <- as.character(x)
  inexact <- is.finite(x) & abs(x - round(x, 3)) >= 1e-8
  if (any(inexact)) {
    digits <- .acl_age_digits(series)
    if (!is.na(digits)) text[inexact] <- formatC(x[inexact], format = "f", digits = digits)
  }
  text
}

# Age axes follow the rule of the time axes (.acl_time_axis()). The first
# and the last fitted age are always labelled; the last carries the
# plus-group mark of .acl_age_axis_labels(). Labels between them sit on the
# multiples of a step of .acl_label_steps, no smaller than the step that a
# time axis takes for as many years (.acl_time_label_step()), and the first
# at which their horizontal labels do not touch in a panel of a figure with
# `cols` columns. Minor tick marks, without labels, mark every fitted age,
# or the multiples of a fraction of the step when fitted ages are less than
# 0.03 inch apart. Returns the step, `char` (the width of one character of
# the tick labels in ages, at the width that acl_figure_size() recommends)
# and `minor` (NULL for minor ticks at the fitted ages).
.acl_age_axis <- function(ages, cols = 1, width = .acl_reference_width,
                          size = acl_theme("axis_text_size")) {
  size <- size %||% 10
  span <- diff(range(ages))
  spacing <- .acl_series_step(ages)
  whole <- floor(max(ages) + 1e-8) - ceiling(min(ages) - 1e-8) + 1
  base <- .acl_time_label_step(max(1, whole))
  if (!is.finite(span) || span <= 0) return(list(step = base, char = 0, minor = NULL))
  steps <- .acl_label_steps[.acl_label_steps >= base]
  expansion <- acl_theme("x_expand") %||% c(0.01, 0.01)
  char <- 0.6 * size / 72
  per_age <- .acl_panel_width(cols, width) / (span * (1 + sum(expansion)))
  # Two labels of the widest age, with one character between them.
  hit <- which(per_age * steps >= (max(.acl_age_chars(ages)) + 1) * char)
  step <- if (length(hit)) steps[hit[1L]] else steps[length(steps)]
  saved <- .acl_panel_width(cols, if (cols <= 1) min(width, .acl_single_width) else width) /
    (span * (1 + sum(expansion)))
  minor <- NULL
  if (per_age * spacing < 0.03) {
    candidates <- unique(c(1, step / 5, step / 2, step))
    candidates <- candidates[candidates <= step & abs(step / candidates - round(step / candidates)) < 1e-8]
    minor <- candidates[which(per_age * candidates >= 0.03)[1L]]
    if (is.na(minor)) minor <- step
  }
  list(step = step, char = char / saved, minor = minor)
}

# Number of characters of the tick label of each age `x` of an axis of the
# ages `series` (.acl_age_tick_text()), without the plus-group mark.
.acl_age_chars <- function(x, series = x) nchar(.acl_age_tick_text(round(x, 8), series))

# Label positions of an age axis that shows the fitted ages `ages`: the
# first and the last age, and the multiples of `step` between them whose
# label leaves at least one character, of width `char` ages, to the label
# of either end. The label of the last age is one character longer for the
# plus-group mark.
.acl_age_label_positions <- function(ages, step, char = 0) {
  first <- min(ages); last <- max(ages)
  if (last - first < 1e-8) return(first)
  from <- ceiling(first / step - 1e-8) * step
  to <- floor(last / step + 1e-8) * step
  regular <- if (to >= from) seq(from, to, by = step) else numeric()
  inner <- .acl_age_chars(regular, ages)
  room_first <- ((.acl_age_chars(first, ages) + inner) / 2 + 1) * char
  room_last <- ((.acl_age_chars(last, ages) + 1 + inner) / 2 + 1) * char
  regular <- regular[abs(regular - first) >= pmax(room_first, 1e-8) - 1e-8 &
                     abs(regular - last) >= pmax(room_last, 1e-8) - 1e-8]
  sort(unique(round(c(first, regular, last), 8)))
}

# Automatic breaks of a numeric age axis by the rule of .acl_age_axis(), for
# a panel of a figure with `cols` columns; .acl_tidy_axes() chooses them
# again for the layout of the figure. The breaks of a panel are those of
# the fitted ages within its limits.
.acl_age_breaks <- function(age, cols = 1) {
  ages <- sort(unique(round(as.numeric(age[is.finite(age)]), 8)))
  axis <- .acl_age_axis(ages, cols)
  structure(function(limits) {
    if (length(limits) != 2L || !all(is.finite(limits))) return(numeric())
    shown <- ages[ages >= min(limits) - 1e-8 & ages <= max(limits) + 1e-8]
    if (!length(shown)) return(numeric())
    .acl_age_label_positions(shown, axis$step, axis$char)
  }, acl_age = list(ages = ages, minor = axis$minor))
}

# Minor breaks of an age axis: the fitted ages, or every `minor` years
# with the first and the last fitted age.
.acl_age_minor <- function(ages, minor = NULL) {
  if (is.null(minor)) return(ages)
  force(ages); force(minor)
  function(limits) {
    if (length(limits) != 2L || !all(is.finite(limits))) return(numeric())
    from <- ceiling(min(limits) / minor - 1e-8) * minor
    to <- floor(max(limits) / minor + 1e-8) * minor
    ticks <- if (to >= from) seq(from, to, by = minor) else numeric()
    ticks <- ticks[ticks >= min(ages) - 1e-8 & ticks <= max(ages) + 1e-8]
    sort(unique(round(c(ticks, range(ages)), 8)))
  }
}

# Tick labels for a numeric age axis of the fitted ages `ages`
# (.acl_age_tick_text(), "0.08" for the first monthly age), marking the
# plus-group age.
.acl_age_axis_labels <- function(plus_age = NULL, ages = NULL) {
  force(plus_age); force(ages)
  function(breaks) {
    labels <- .acl_age_tick_text(breaks, if (is.null(ages)) breaks else ages)
    if (!is.null(plus_age)) {
      plus <- !is.na(breaks) & abs(breaks - plus_age) < 1e-8
      labels[plus] <- paste0(labels[plus], "+")
    }
    labels[is.na(breaks)] <- NA_character_
    labels
  }
}

# Time basis of the instantaneous rates, which the models define per time
# step. The step length in years comes from the fit.
.acl_rate_basis <- function(model_result) {
  step <- model_result$growth_step
  if (is.null(step)) {
    years <- model_result$year
    step <- if (is.numeric(years) && length(years) > 1L) diff(years)[1L] else NA_real_
  }
  if (!is.numeric(step) || length(step) != 1L || !is.finite(step)) return("per time step")
  if (abs(step - 1) < 1e-8) "per year" else if (abs(step - 0.5) < 1e-8) "per half year" else
    if (abs(step - 0.25) < 1e-8) "per quarter" else if (abs(step - 1 / 12) < 1e-6) "per month" else
      "per time step"
}

# Default fishing mortality label with its time basis. A customized label
# is used verbatim.
.acl_F_label <- function(basis, label = .acl_lab("y", "F")) {
  if (identical(label, .acl_defaults$ylab$F)) paste0(label, " (", basis, ")") else label
}

# Default natural mortality label with its time basis. A customized label is
# used verbatim.
.acl_M_label <- function(basis, label = .acl_lab("y", "M")) {
  if (identical(label, .acl_defaults$ylab$M)) paste0(label, " (", basis, ")") else label
}


#' Internal: Build ggplot2 theme object from acl_theme()
#'
#' This is the function called by plot functions via
#' \code{get("acl_get_theme", envir = asNamespace("ALSCL"))()}.
#'
#' @return A list of ggplot2 theme layers.
#' @keywords internal
acl_get_theme <- function() {
  .acl_base_theme()
}

# Keep error recovery consistent with the grid of the current style.
.acl_plot_theme <- function() {
  tryCatch(acl_get_theme(), error = function(e) {
    ggplot2::theme_bw() + do.call(ggplot2::theme, .acl_grid_elements())
  })
}


# ---------------------------------------------------------------------------
# Readable text in every plot, under both styles
# ---------------------------------------------------------------------------

# Tick labels of one axis, never in E notation. The labels of an axis whose
# values (other than zero) all lie from 0.0001 up to below 1,000,000,000 in
# absolute value are decimal numbers (.acl_decimal_labels()). Otherwise
# every label of the axis is a power of ten with a raised exponent, such as
# 1.5 x 10^-9, as a plotmath expression (the form of scales::label_math());
# zero reads "0". The x axes (often years) use no thousands separator.
.acl_number_labels <- function(x, big.mark = ",") {
  ok <- is.finite(x)
  values <- .acl_snap_zero(x[ok])
  size <- abs(values[values != 0])
  if (!length(size) || (min(size) >= 1e-4 && max(size) < 1e9)) return(.acl_decimal_labels(x, big.mark))
  text <- rep(NA_character_, length(x))
  text[ok] <- vapply(values, .acl_power_of_ten, character(1))
  as.expression(lapply(text, function(t) if (is.na(t)) NA else str2lang(t)))
}

# Decimal numbers without trailing zeros ("0", "2.5" and "0.1" rather than
# "0.0", "2.5" and "0.10"), with thousands separators ("25,000"). Values
# within rounding error of zero read "0"; NA stays NA.
.acl_decimal_labels <- function(x, big.mark = ",") {
  out <- rep(NA_character_, length(x))
  ok <- is.finite(x)
  if (!any(ok)) return(out)
  values <- .acl_snap_zero(x[ok])
  out[ok] <- format(values, trim = TRUE, drop0trailing = TRUE, scientific = FALSE, big.mark = big.mark)
  out
}

# Breaks within rounding error of zero set to zero: smaller than 1e-10 of
# the smallest distance between two breaks (of the largest break when there
# is one), so that 1e-17 on an axis of steps of 0.05 reads "0" while 1e-9 on
# a log axis up to 1000 keeps its value.
.acl_snap_zero <- function(values) {
  if (!length(values)) return(values)
  distinct <- sort(unique(values))
  scale <- if (length(distinct) > 1L) min(diff(distinct)) else max(abs(values))
  values[abs(values) < 1e-10 * scale] <- 0
  values
}

# A number as the text of a plotmath power of ten: "1.5 %*% 10^-9" for
# 1.5e-9, "0" for zero.
.acl_power_of_ten <- function(v) {
  if (v == 0) return("0")
  exponent <- floor(log10(abs(v)) + 1e-9)
  mantissa <- signif(v / 10^exponent, 6)
  if (abs(mantissa) >= 10) {
    mantissa <- mantissa / 10
    exponent <- exponent + 1
  }
  paste0(format(mantissa, trim = TRUE, drop0trailing = TRUE, scientific = FALSE), " %*% 10^", exponent)
}

# Width of a tick label in characters of the axis text: the characters of a
# text label; for a power of ten the mantissa, the multiplication sign with
# its spaces, "10", and the exponent in the smaller type of a superscript.
.acl_label_chars <- function(label) {
  if (is.character(label)) return(nchar(label))
  text <- paste(deparse(label), collapse = "")
  parts <- regmatches(text, regexec("^(.*) %\\*% 10\\^(.*)$", text))[[1L]]
  if (length(parts) == 3L) return(nchar(parts[2L]) + 5 + 0.7 * nchar(gsub("[()]", "", parts[3L])))
  nchar(text)
}

# Breaks of the y axis of a facet panel (applied to each panel with free
# scales): evenly spaced multiples of a round step (1, 2, 2.5 or 5 times a
# power of ten, or 3 or 4 when those fail), at least `min_n` and at most
# `n` of them inside the limits.
# The labels bracket the data: the lowest at or below the lower quarter of
# the range and the highest at or above the upper quarter. A range that
# reaches clearly both sides of zero has zero labelled and a label on each
# side. The densest step that meets these rules is used; when none does,
# one label more is allowed, then the brackets are dropped. Labels need at
# most 4 significant digits: a very narrow range gets fewer, rounder breaks
# instead of labels such as "13.9225".
.acl_breaks <- function(n, min_n = min(3L, n)) {
  force(n); force(min_n)
  function(limits) {
    if (length(limits) != 2L || !all(is.finite(limits))) return(numeric())
    lo <- min(limits); hi <- max(limits); span <- hi - lo
    if (span <= 0) return(lo)
    # Rounding error relative to the values, for very small values too.
    tolerance <- 1e-10 * max(abs(limits))
    exponent <- floor(log10(span))
    multiples <- function(mantissa) lapply(sort(as.vector(outer(mantissa, 10^(exponent + (-3:2))))),
      function(step) {
        b <- seq(ceiling(lo / step - 1e-9), floor(hi / step + 1e-9)) * step
        b[abs(b) < tolerance] <- 0
        b[b >= lo - tolerance & b <= hi + tolerance]
      })
    two_sided <- lo < 0 && hi > 0 && min(-lo, hi) >= 0.15 * span
    choose <- function(digits) {
      short <- function(b) length(b) > 0L && all(.acl_short_number(b, digits))
      nice <- Filter(short, multiples(c(1, 2, 2.5, 5)))
      candidates <- c(nice, Filter(short, multiples(c(3, 4))))
      good <- function(b, n) length(b) >= min_n && length(b) <= n &&
        min(b) <= lo + 0.25 * span + tolerance && max(b) >= hi - 0.25 * span - tolerance &&
        (!two_sided || (any(b == 0) && min(b) < 0 && max(b) > 0))
      # Steps of 1, 2, 2.5 and 5 first, with one label more if needed; steps
      # of 3 and 4 only when those fail, then two labels more; then the rule
      # without the brackets; last, fewer labels, down to one.
      for (b in nice) if (good(b, n)) return(b)
      for (b in nice) if (good(b, n + 1L)) return(b)
      for (b in candidates) if (good(b, n + 1L)) return(b)
      for (b in candidates) if (good(b, n + 2L)) return(b)
      for (b in candidates) if (length(b) >= min_n && length(b) <= n + 1L) return(b)
      for (b in candidates) if (length(b) >= 2L && length(b) <= n + 1L) return(b)
      for (b in candidates) if (length(b) == 1L) return(b)
      NULL
    }
    # Labels of at most 4 significant digits; more only for a range that
    # holds no such value.
    for (digits in 4:15) {
      b <- choose(digits)
      if (!is.null(b)) return(b)
    }
    scales::breaks_extended(n = n)(limits)
  }
}

# Number of y labels for a facet panel in a layout with `rows` rows of
# panels, for a figure saved at about the size of acl_figure_size() (1.5 to
# 1.9 inches per row): 5 with one or two rows, 4 with three, 3 with more.
.acl_y_n_breaks <- function(rows) if (rows <= 2L) 5L else if (rows == 3L) 4L else 3L

# Rows, columns and number of panels of a plot: facet_wrap() layouts are
# computed from the facet values in the plot and layer data, with the default
# columns of .acl_facet_columns(); facet_grid() layouts have one row for
# each value of the row variables and one column for each value of the
# column variables; other plots have one panel.
.acl_facet_dims <- function(p) {
  facet <- p$facet
  if (inherits(facet, "FacetGrid")) {
    rows <- .acl_facet_count(p, names(facet$params$rows))
    cols <- .acl_facet_count(p, names(facet$params$cols))
    return(c(rows = rows, cols = cols, panels = rows * cols))
  }
  if (!inherits(facet, "FacetWrap")) return(c(rows = 1L, cols = 1L, panels = 1L))
  params <- facet$params
  n <- .acl_facet_count(p)
  ncol <- params$ncol
  if (is.null(ncol) && is.null(params$nrow)) ncol <- .acl_facet_columns(n, .acl_strip_chars(p))
  dims <- ggplot2::wrap_dims(max(1L, n), params$nrow, ncol)
  c(rows = as.integer(dims[1L]), cols = as.integer(dims[2L]), panels = as.integer(n))
}

# Number of panels of a facet_wrap() plot, or of combinations of the facet
# variables `vars` (the rows or the columns of a facet_grid() plot).
.acl_facet_count <- function(p, vars = names(p$facet$params$facets)) {
  if (!length(vars)) return(1L)
  frames <- c(list(p$data), lapply(p$layers, function(layer) layer$data))
  values <- lapply(frames, function(d)
    if (is.data.frame(d) && all(vars %in% names(d))) unique(d[vars]) else NULL)
  values <- do.call(rbind, values[!vapply(values, is.null, logical(1))])
  if (is.null(values)) 1L else as.integer(nrow(unique(values)))
}

# A facet_wrap() plot with the default columns of .acl_facet_columns() when
# the call gave neither facet_ncol nor facet_nrow.
.acl_default_columns <- function(p) {
  facet <- p$facet
  if (!inherits(facet, "FacetWrap") || !is.null(facet$params$ncol) || !is.null(facet$params$nrow))
    return(p)
  chosen <- ggplot2::ggproto(NULL, facet)
  params <- facet$params
  params$ncol <- .acl_facet_columns(.acl_facet_count(p), .acl_strip_chars(p))
  chosen$params <- params
  p$facet <- chosen
  p
}

# TRUE when an aesthetic of the plot is a factor or character in its data.
.acl_discrete_aes <- function(p, aes) {
  value <- .acl_aes_value(p, aes)
  is.factor(value) || is.character(value)
}

# TRUE when the y aesthetic of the plot is numeric in its data.
.acl_numeric_aes <- function(p, aes = "y") is.numeric(.acl_aes_value(p, aes))

# Values of an aesthetic in the plot data or the data of the first layer
# that maps it; NULL when they cannot be found.
.acl_aes_value <- function(p, aes) {
  mapping <- p$mapping[[aes]]
  data <- p$data
  if (is.null(mapping) || !is.data.frame(data) || !nrow(data)) {
    for (layer in p$layers) {
      if (!is.null(layer$mapping[[aes]])) {
        mapping <- layer$mapping[[aes]]
        if (is.data.frame(layer$data) && nrow(layer$data)) data <- layer$data
        break
      }
    }
  }
  if (is.null(mapping) || !is.data.frame(data) || !nrow(data)) return(NULL)
  # A mapping is a quosure: a one-sided formula with its environment.
  # unclass() reads it without the quosure methods of rlang.
  tryCatch(eval(unclass(mapping)[[2L]], data, attr(mapping, ".Environment")),
           error = function(e) NULL)
}

# Tick labels of every package plot: short numbers on continuous axes, a
# number of y breaks that suits the number of panel rows, and x labels as
# dense as the width of a panel allows. A time axis follows .acl_time_axis()
# for the columns of the figure: `outer_cols` is the number of columns of a
# multi-panel figure (patchwork) that holds the plot. The default columns of
# a facet come from .acl_facet_columns(), line widths that come from the
# theme default are thinner in dense facets (.acl_line_weights()), and
# reference lines are drawn under the data. Breaks, labels and guides that a
# plot or the user set are kept. `legend_hole` moves a bottom legend into the
# empty cells of the last row of a facet.
.acl_tidy_axes <- function(p, outer_cols = 1L, legend_hole = FALSE) {
  if (!inherits(p, "ggplot") || inherits(p, "patchwork")) return(p)
  p <- .acl_default_columns(p)
  dims <- .acl_facet_dims(p)
  cols <- dims[["cols"]] * max(1L, as.integer(outer_cols))
  # Facet panels get the y rule of .acl_breaks(); a single panel keeps the
  # usual breaks of ggplot2.
  n_y <- if (dims[["panels"]] > 1L) .acl_y_n_breaks(dims[["rows"]]) else NULL
  scales <- p$scales$clone()
  find <- function(aes) which(vapply(scales$scales, function(s) aes %in% s$aesthetics, logical(1)))
  tidy <- function(s, n = NULL, overlap = FALSE, labels = .acl_number_labels) {
    if (s$is_discrete()) {
      # Long lists of categories (length bins, ages, time steps on a heat map
      # axis): every second or third label, so that labels do not touch.
      if (inherits(s$breaks, "waiver")) {
        s <- s$clone()
        s$breaks <- .acl_discrete_breaks(max_labels)
      }
      return(s)
    }
    s <- s$clone()
    # Breaks of a transformed scale (log, square root) are left to its
    # transformation, and so are its labels, except on a log scale, whose
    # labels are those of the package: decimals or powers of ten, not the
    # E notation of the transformation.
    transformation <- .acl_scale_transformation(s)
    identity <- identical(transformation, "identity")
    if (identity && inherits(s$breaks, "waiver")) s$breaks <- if (!is.null(n)) .acl_breaks(n) else .acl_short_breaks()
    if ((identity || startsWith(transformation, "log")) && inherits(s$labels, "waiver")) s$labels <- labels
    if (overlap && inherits(s$guide, "waiver")) s$guide <- ggplot2::guide_axis(check.overlap = TRUE)
    s
  }
  added <- NULL
  iy <- find("y")
  if (!length(iy) && .acl_discrete_aes(p, "y")) {
    scales$add(ggplot2::scale_y_discrete())
    iy <- find("y")
  }
  max_labels <- max(6L, floor(16 / dims[["rows"]]))
  if (length(iy)) {
    scales$scales[[iy[1L]]] <- tidy(scales$scales[[iy[1L]]], n_y, dims[["rows"]] > 1L)
    scales$scales[[iy[1L]]] <- .acl_point_room(p, scales$scales[[iy[1L]]], axis = "y", rows = dims[["rows"]])
  } else if (.acl_numeric_aes(p, "y"))
    added <- .acl_point_room(p, ggplot2::scale_y_continuous(
      breaks = if (is.null(n_y)) .acl_short_breaks() else .acl_breaks(n_y),
      labels = .acl_number_labels,
      guide = if (dims[["rows"]] > 1L) ggplot2::guide_axis(check.overlap = TRUE) else ggplot2::waiver()),
      axis = "y", rows = dims[["rows"]])
  ix <- find("x")
  # A discrete x axis without a scale of its own gets one for its breaks.
  if (!length(ix) && .acl_discrete_aes(p, "x")) {
    scales$add(ggplot2::scale_x_discrete())
    ix <- find("x")
  }
  # A continuous x axis without a scale of its own (lags, quantiles) gets
  # one when the plot draws points, so that .acl_point_room() can widen it.
  if (!length(ix) && .acl_numeric_aes(p, "x") &&
      any(vapply(p$layers, function(layer) inherits(layer$geom, "GeomPoint"), logical(1)))) {
    scales$add(ggplot2::scale_x_continuous())
    ix <- find("x")
  }
  angle_layer <- edge_layer <- NULL
  # Slanted labels at a positive angle end at their tick mark and need no
  # room at the right; horizontal and vertical labels, which are centered on
  # their tick mark, and labels at a negative angle, which start at it, get
  # the room of .acl_label_reach().
  own_room <- FALSE
  end_angle <- 0
  if (length(ix)) {
    breaks <- scales$scales[[ix[1L]]]$breaks
    time_info <- .acl_breaks_attr(breaks, "acl_time")
    if (!is.null(time_info)) {
      own_room <- TRUE
      # A time axis: label step, minor ticks and angle for this layout.
      axis <- .acl_time_axis(time_info$range, time_info$step, cols = cols)
      s <- scales$scales[[ix[1L]]]$clone()
      s$breaks <- .acl_time_breaks(axis$step, time_info, axis$gap)
      s$minor_breaks <- .acl_time_minor(axis$minor, time_info$range)
      s$guide <- ggplot2::guide_axis(minor.ticks = TRUE, check.overlap = cols > 1L)
      scales$scales[[ix[1L]]] <- s
      if (axis$angle != 0) angle_layer <- .acl_x_angle_theme(axis$angle)
      edge_layer <- .acl_time_edge_theme(p, axis$angle, dims[["cols"]], nchar = axis$nchar)
    } else if (!is.null(age_info <- .acl_breaks_attr(breaks, "acl_age"))) {
      # An age axis: label step and minor ticks for this layout.
      s <- scales$scales[[ix[1L]]]$clone()
      s$breaks <- .acl_age_breaks(age_info$ages, cols)
      s$minor_breaks <- .acl_age_minor(age_info$ages, .acl_breaks_attr(s$breaks, "acl_age")$minor)
      scales$scales[[ix[1L]]] <- s
    } else if (isTRUE(scales$scales[[ix[1L]]]$acl_time_axis) && !is.null(acl_theme("x_angle"))) {
      # Breaks given for a time axis keep the angle of the theme key x_angle.
      angle_layer <- .acl_x_angle_theme(acl_theme("x_angle"))
      end_angle <- acl_theme("x_angle")
      own_room <- end_angle > 0 && end_angle < 90
    } else if (cols > 1L) {
      # Other automatic x breaks of a facet: as many 3-character labels as
      # the width of a panel holds with a gap of one character.
      automatic <- .acl_breaks_attr(breaks, "acl_n_breaks")
      if (!is.null(automatic)) {
        size <- acl_theme("axis_text_size") %||% 10
        fit <- floor(.acl_panel_width(cols) / (4 * 0.6 * size / 72))
        s <- scales$scales[[ix[1L]]]$clone()
        s$breaks <- .acl_whole_breaks(min(automatic, max(2L, fit)))
        scales$scales[[ix[1L]]] <- s
      }
    }
  }
  max_labels <- max(4L, floor(20 / cols))
  if (length(ix)) {
    scales$scales[[ix[1L]]] <- tidy(scales$scales[[ix[1L]]], NULL, cols > 1L,
                                    function(x) .acl_number_labels(x, big.mark = ""))
    scales$scales[[ix[1L]]] <- .acl_point_room(p, scales$scales[[ix[1L]]], cols)
    # Room at the right for the last label of other x axes (ages, lengths,
    # time axes with breaks given in the call or the theme); the room of the
    # automatic time axes comes from .acl_time_axis().
    if (!own_room) {
      chars <- .acl_end_label_chars(p, scales$scales[[ix[1L]]], cols, end_angle)
      if (chars > 0L) edge_layer <- .acl_time_edge_theme(p, end_angle, 1L, nchar = chars)
    }
  }
  p$scales <- scales
  if (!is.null(added)) p <- p + added
  if (!is.null(angle_layer)) p <- p + angle_layer
  if (!is.null(edge_layer)) p <- p + edge_layer
  p <- .acl_wrap_strips(p, cols)
  p <- .acl_line_weights(p, dims[["panels"]])
  p <- .acl_reference_first(p)
  p <- .acl_empty_cell_room(p, dims)
  if (legend_hole) p <- .acl_legend_in_hole(p, dims)
  p
}

# Room for the x axis that ggplot2 draws below a panel above an empty cell
# of a facet_wrap() layout whose panels share the x axis (fixed or free_y
# scales). The axis hangs over the empty cell, outside the height of its
# row, and a tick label near the left end of the panel can reach past the
# left edge of the panel (.acl_label_left()), across the y axis of the panel
# and the space between the columns, into the column before it. When the
# last row holds a panel in that column, the label would cross its border
# and its data, so the space before the column of the axis (panel.spacing.x,
# one value for each space between two columns) is widened to hold the reach
# of the labels beyond the y axis, with half a character to spare. The
# labels and the positions of their ticks are those of the built plot, with
# a character of an x label taken as 0.6 of the text size and the panel as
# wide as at the width for which the layouts are chosen (.acl_panel_width()).
# The y axis of a column is taken as wide as its longest label, its tick and
# its margin, with a character of a y label taken as 0.5 of the text size, a
# little less than the width of a digit, so that the y axis is not taken as
# wider than it is drawn. `dims` is the layout of .acl_facet_dims(). Other
# layouts are returned unchanged without being built, and figures whose
# labels fit are returned unchanged.
.acl_empty_cell_room <- function(p, dims = .acl_facet_dims(p)) {
  facet <- p$facet
  if (!inherits(facet, "FacetWrap")) return(p)
  params <- facet$params
  if (isTRUE(params$free$x) || isTRUE(params$draw_axes$x) ||
      dims[["rows"]] < 2L || dims[["panels"]] >= dims[["rows"]] * dims[["cols"]]) return(p)
  built <- tryCatch(suppressWarnings(suppressMessages(ggplot2::ggplot_build(p))), error = function(e) NULL)
  layout <- built$layout$layout
  if (!is.data.frame(layout) || !nrow(layout)) return(p)
  rows <- max(layout$ROW)
  cols <- max(layout$COL)
  occupied <- matrix(FALSE, rows, cols)
  occupied[cbind(layout$ROW, layout$COL)] <- TRUE
  # Panels above an empty cell with a panel at the lower left.
  above <- which(layout$ROW < rows & layout$COL > 1L)
  above <- above[!occupied[cbind(layout$ROW[above] + 1L, layout$COL[above])] &
                   occupied[cbind(layout$ROW[above] + 1L, layout$COL[above] - 1L)]]
  if (!length(above)) return(p)
  theme <- tryCatch(ggplot2::complete_theme(p$theme), error = function(e) NULL)
  element <- function(name) tryCatch(ggplot2::calc_element(name, theme), error = function(e) NULL)
  x_text <- element("axis.text.x.bottom")
  if (!inherits(x_text, "element_text")) return(p)
  y_text <- element("axis.text.y.left")
  number <- function(x, default) if (is.numeric(x) && length(x) && is.finite(x[1L])) x[1L] else default
  x_size <- number(x_text$size, acl_theme("axis_text_size") %||% 10)
  angle <- number(x_text$angle, 0)
  spacing <- .acl_points(element("panel.spacing.x"))
  if (!length(spacing) || anyNA(spacing)) return(p)
  spacing <- rep_len(spacing, cols - 1L)
  panel <- .acl_panel_width(cols) * 72.27
  # Width in points of the y axis of a column of panels.
  y_axis <- function(col) {
    drawn <- isTRUE(params$free$y) || isTRUE(params$draw_axes$y)
    if (!drawn || !inherits(y_text, "element_text")) return(0)
    chars <- unlist(lapply(which(layout$COL == col), function(i) {
      labels <- .acl_view_ticks(built$layout$panel_params[[i]]$y)$labels
      vapply(labels, .acl_label_chars, numeric(1))
    }))
    if (!length(chars)) return(0)
    tick <- number(.acl_points(element("axis.ticks.length.y.left")), 0)
    margin <- .acl_points(y_text$margin)
    max(chars) * 0.5 * number(y_text$size, x_size) + max(0, tick) +
      number(if (length(margin) == 4L) margin[2L], 0)
  }
  changed <- FALSE
  for (i in above) {
    ticks <- .acl_view_ticks(built$layout$panel_params[[i]]$x)
    if (!length(ticks$labels)) next
    # Reach of each label beyond the left edge of the panel: its reach to
    # the left of its tick less the distance of the tick from that edge (none
    # where the position is not known).
    reach <- vapply(ticks$labels, function(x) .acl_label_left(.acl_label_chars(x), angle, x_size), numeric(1)) -
      ifelse(is.finite(ticks$at), pmax(0, ticks$at), 0) * panel
    needed <- max(reach) + 0.3 * x_size - y_axis(layout$COL[i])
    gap <- layout$COL[i] - 1L
    if (needed > spacing[gap] + 1e-6) {
      spacing[gap] <- needed
      changed <- TRUE
    }
  }
  if (changed) p + ggplot2::theme(panel.spacing.x = grid::unit(spacing, "pt")) else p
}

# Tick labels of an axis of a built panel (a view scale of
# ggplot_build()$layout$panel_params), from left to right or bottom to top:
# `labels`, the labels of the breaks within the range of the axis, and `at`,
# the positions of their ticks as shares of the length of the axis, from 0 at
# its left or bottom end to 1 at the other end (NA where the view scale does
# not give them).
.acl_view_ticks <- function(view) {
  none <- list(labels = list(), at = numeric(0))
  breaks <- tryCatch(view$get_breaks(), error = function(e) NULL)
  labels <- tryCatch(view$get_labels(breaks), error = function(e) NULL)
  if (!length(breaks) || length(labels) != length(breaks)) return(none)
  keep <- !is.na(breaks)
  if (is.numeric(breaks)) {
    range <- tryCatch(view$continuous_range, error = function(e) NULL)
    if (is.numeric(range) && length(range) == 2L && all(is.finite(range)))
      keep <- keep & breaks >= min(range) - 1e-9 * diff(range) & breaks <= max(range) + 1e-9 * diff(range)
  }
  at <- tryCatch(suppressWarnings(as.numeric(view$rescale(view$map(breaks)))), error = function(e) NULL)
  if (length(at) != length(breaks)) at <- rep(NA_real_, length(breaks))
  labels <- if (is.expression(labels)) as.list(labels)[keep] else as.list(labels[keep])
  at <- at[keep]
  position <- if (is.numeric(breaks)) breaks[keep] else seq_along(labels)
  ordered <- order(position)
  labels <- labels[ordered]
  at <- at[ordered]
  empty <- vapply(labels, function(x)
    is.null(x) || (is.atomic(x) && (length(x) != 1L || is.na(x))), logical(1))
  list(labels = labels[!empty], at = at[!empty])
}

# Room for the first and the last label of a time axis, which sit at the
# ends of the panels (.acl_time_positions()), in points, with the width
# estimate of .acl_time_axis() at the size of the tick labels of the plot. A
# horizontal label of `nchar` characters is centered on its tick, so the last
# one reaches half a label beyond the last panel, a vertical label (90 or
# -90 degrees) is centered on its tick and reaches half a line beyond it, and
# a label at another negative angle starts at its tick and reaches its
# slanted width beyond it (.acl_label_reach()): the right plot margin is
# widened to hold it. The same room is given to the last label of any other
# x axis that ends at the right end of the panels, such as "15+" on an age
# axis (.acl_end_label_chars()). Labels at another positive angle end at
# their tick mark and need no such room. In facet_wrap() and facet_grid() layouts the
# last label of a column and the first label of the next column are
# neighbours, parallel when they are slanted. Without a y axis between
# the panels (fixed or free_x scales of facet_wrap(), and facet_grid(),
# whose rows share one y axis at the left) the panels are spaced by the room
# of two neighbouring labels; a y axis between them holds at least about
# two characters, and horizontal labels get the rest of the room as spacing.
.acl_time_edge_theme <- function(p, angle, facet_cols, nchar = 4L) {
  theme <- tryCatch(ggplot2::complete_theme(p$theme), error = function(e) NULL)
  text <- tryCatch(ggplot2::calc_element("axis.text.x", theme), error = function(e) NULL)
  size <- if (is.numeric(text$size) && length(text$size) == 1L) text$size else
    acl_theme("axis_text_size") %||% 10
  char <- 0.6 * size
  elements <- list()
  if (angle <= 0 || angle == 90) {
    margin <- tryCatch(ggplot2::calc_element("plot.margin", theme), error = function(e) NULL)
    if (inherits(margin, "unit") && length(margin) == 4L && all(grid::unitType(margin) == "points")) {
      values <- as.numeric(margin)
      needed <- .acl_label_reach(nchar, angle, size) + 1
      if (values[2L] < needed) elements$plot.margin <- ggplot2::margin(values[1L], needed, values[3L], values[4L])
    }
  }
  facet <- p$facet
  if (facet_cols > 1L && inherits(facet, c("FacetWrap", "FacetGrid"))) {
    y_axes <- isTRUE(facet$params$draw_axes$y) ||
      (inherits(facet, "FacetWrap") && isTRUE(facet$params$free$y))
    room <- if (angle == 0) (nchar + 1) * char else 1.2 * size / sin(abs(angle) * pi / 180)
    spacing <- room - if (y_axes) 2 * char + 5.5 else 0
    if (spacing > 5.5) elements$panel.spacing.x <- grid::unit(spacing, "pt")
  }
  if (length(elements)) do.call(ggplot2::theme, elements)
}

# Number of characters of the last tick label of a continuous x axis when
# that label reaches beyond the right end of the panels, as "15+" does at
# the plus group of an age axis or the last length on a length axis; 0
# otherwise. The breaks and labels are those of the scale for the range of
# the x values in the plot, with its expansion, and the panels are as wide
# as at the size that acl_figure_size() recommends. The labels are at
# `angle` degrees (.acl_label_reach()).
.acl_end_label_chars <- function(p, s, cols = 1L, angle = 0) {
  if (s$is_discrete() || !identical(.acl_scale_transformation(s), "identity")) return(0L)
  values <- .acl_aes_numbers(p, c("x", "xmin", "xmax", "xend"))
  if (!length(values)) return(0L)
  limits <- range(values)
  given <- suppressWarnings(as.numeric(s$limits))
  if (length(given) == 2L) limits <- ifelse(is.finite(given), given, limits)
  span <- diff(limits)
  if (!is.finite(span) || span <= 0) return(0L)
  expand <- if (inherits(s$expand, "waiver")) c(0.05, 0, 0.05, 0) else rep_len(as.numeric(s$expand), 4L)
  ends <- c(limits[1L] - expand[1L] * span - expand[2L], limits[2L] + expand[3L] * span + expand[4L])
  trained <- s$clone()
  trained$train(limits)
  breaks <- tryCatch(trained$get_breaks(ends), error = function(e) NULL)
  breaks <- breaks[is.finite(breaks) & breaks >= ends[1L] - 1e-8 * span & breaks <= ends[2L] + 1e-8 * span]
  if (!length(breaks)) return(0L)
  last <- which.max(breaks)
  labels <- tryCatch(trained$get_labels(breaks), error = function(e) NULL)
  label <- if (length(labels) == length(breaks)) labels[[last]] else .acl_number_labels(breaks[last], "")[[1L]]
  if (is.null(label) || (is.atomic(label) && (length(label) != 1L || is.na(label)))) return(0L)
  chars <- ceiling(.acl_label_chars(if (is.atomic(label)) as.character(label) else label))
  if (chars < 1) return(0L)
  size <- acl_theme("axis_text_size") %||% 10
  width <- .acl_panel_width(cols, if (cols > 1L) .acl_reference_width else .acl_single_width)
  room <- (ends[2L] - breaks[last]) / diff(ends) * width
  if (room >= .acl_label_reach(chars, angle, size) / 72) 0L else as.integer(chars)
}

# Finite numbers that the aesthetics `aes` (such as "x" and "xmax") take in
# the plot and in each of its layers.
.acl_aes_numbers <- function(p, aes) {
  evaluate <- function(mapping, data) {
    if (is.null(mapping) || !is.data.frame(data) || !nrow(data)) return(numeric())
    value <- tryCatch(eval(unclass(mapping)[[2L]], data, attr(mapping, ".Environment")),
                      error = function(e) NULL)
    if (is.numeric(value)) value[is.finite(value)] else numeric()
  }
  out <- numeric()
  for (a in aes) {
    out <- c(out, evaluate(p$mapping[[a]], p$data))
    for (layer in p$layers) {
      data <- if (is.data.frame(layer$data) && nrow(layer$data)) layer$data else p$data
      mapping <- layer$mapping[[a]] %||% (if (isTRUE(layer$inherit.aes)) p$mapping[[a]])
      out <- c(out, evaluate(mapping, data))
    }
  }
  out
}

# Room for whole points at the ends of a continuous x axis. When the plot
# draws points and its x scale keeps the expansion of the default x_expand
# setting, or the default expansion of ggplot2 (5%), the axis is widened to
# about 3% of its range at least, or to the radius of the points in a narrow
# panel, so that points at the first and last x value are not cut by the
# panel border. Only a side where a point lies at that end of the x range of
# the data, or within that room of it, is widened; the other side keeps its
# expansion, so that the open points of predicted time steps, which sit at
# the last time steps, leave no empty room before the first one. The x range
# is that of all layers except blank ones (expand_limits()), so that a single
# point keeps its room on both sides. Bars and error bars need no more room:
# the scale already holds their half width. An x_expand set by the user, and
# an expansion that a plot sets itself, are kept. On the y axis
# (`axis = "y"`) only the default expansion of ggplot2 is widened, on both
# sides, for points at the top and bottom of short facet panels; `rows` is
# the number of panel rows.
.acl_point_room <- function(p, s, cols = 1L, axis = "x", rows = 1L) {
  default <- .acl_defaults$x_expand
  if (s$is_discrete()) return(s)
  current <- if (inherits(s$expand, "waiver")) 0.05 else if (axis == "x" &&
    identical(acl_theme("x_expand"), default) &&
      identical(as.numeric(s$expand), as.numeric(ggplot2::expansion(mult = default)))) default[1L] else
    return(s)
  points <- Filter(function(layer) inherits(layer$geom, "GeomPoint"), p$layers)
  if (!length(points)) return(s)
  sizes <- unlist(lapply(points, function(layer) layer$aes_params$size))
  size <- max(c(acl_theme("point_size") %||% 2.5, sizes[is.numeric(sizes) & is.finite(sizes)]))
  # Radius in inches of a point of this size, with a margin of about a
  # point radius between the point and the panel border.
  radius <- size * ggplot2::.pt / 72 / 2 + 0.06
  # Width, or height, of a panel at the recommended figure size.
  width <- if (axis == "x") .acl_panel_width(cols, if (cols > 1L) .acl_reference_width else .acl_single_width) else
    if (rows > 1L) 1.1 else 3
  mult <- max(0.03, radius / width)
  if (mult <= current) return(s)
  sides <- c(TRUE, TRUE)
  if (axis == "x") {
    drawn <- p
    drawn$layers <- Filter(function(layer) !inherits(layer$geom, "GeomBlank"), p$layers)
    values <- .acl_aes_numbers(drawn, c("x", "xmin", "xmax", "xend"))
    # The x values of the points, layer by layer.
    at <- unlist(lapply(points, function(layer) {
      data <- if (is.data.frame(layer$data) && nrow(layer$data)) layer$data else p$data
      mapping <- layer$mapping$x %||% (if (isTRUE(layer$inherit.aes)) p$mapping$x)
      .acl_aes_numbers(list(mapping = list(x = mapping), data = data, layers = list()), "x")
    }))
    if (length(values) && length(at)) {
      ends <- range(values)
      reach <- mult * diff(ends)
      if (reach > 0) sides <- c(any(at <= ends[1L] + reach), any(at >= ends[2L] - reach))
    }
    if (!any(sides)) return(s)
  }
  expand <- if (inherits(s$expand, "waiver")) ggplot2::expansion(mult = current) else s$expand
  expand[c(1L, 3L)[sides]] <- mult
  s <- s$clone()
  s$expand <- expand
  s
}

# Cap width of error bars on points or lines, in units of x: a quarter of
# the spacing of the x values (the time step, or one year of age), about the
# size of the caps on bars. With a single x value there is no spacing: the
# cap is 0.06 of a unit, and .acl_show_singletons() keeps such an axis at
# least one unit wide, so that the cap stays short.
.acl_cap_width <- function(x) {
  x <- sort(unique(.acl_finite_values(x)))
  spacing <- diff(x)
  spacing <- spacing[spacing > 1e-8]
  if (!length(spacing)) return(0.06)
  0.25 * min(spacing)
}

# Breaks of a single panel: the usual breaks of ggplot2, unless one of their
# labels would need more than 4 significant digits, as on an axis with a
# very narrow range. Then the breaks of .acl_breaks(), which keeps to such
# labels.
.acl_short_breaks <- function() {
  function(limits) {
    breaks <- scales::breaks_extended()(limits)
    inside <- breaks[is.finite(breaks)]
    if (all(.acl_short_number(inside))) breaks else .acl_breaks(5L)(limits)
  }
}

# TRUE for values whose label needs at most `digits` significant digits,
# within rounding error relative to the value, so that very small values
# are judged as well as large ones.
.acl_short_number <- function(x, digits = 4L) {
  ok <- is.finite(x)
  out <- rep(TRUE, length(x))
  out[ok] <- abs(x[ok] - signif(x[ok], digits)) <= 1e-9 * abs(x[ok])
  out
}

# Name of the transformation of a continuous scale, such as "identity" or
# "log-10"; "identity" when the scale does not say.
.acl_scale_transformation <- function(s) {
  transformation <- tryCatch(s$get_transformation(), error = function(e) NULL)
  name <- transformation$name
  if (is.character(name) && length(name) == 1L && !is.na(name)) name else "identity"
}

# An attribute of a breaks function; a function stored in a scale is wrapped
# as a ggproto method.
.acl_breaks_attr <- function(breaks, which) {
  attr(breaks, which) %||% (if (is.function(breaks)) attr(environment(breaks)$f, which))
}

# Line width of the data lines of a plot when the call gives none: the theme
# value, marked as automatic while it is the value of the active style (1 and
# 0.9 under "default", 1.5 and 1.2 under "classic"), so that
# .acl_line_weights() can thin it in dense facets. `key` is "line_size" or
# "compare_line_size"; with "point_size" the same holds for the size of
# points (2.5 under both styles).
.acl_auto_size <- function(key = "line_size", fallback = .acl_defaults[[key]]) {
  value <- acl_theme(key) %||% fallback
  preset <- .acl_style_presets[[acl_theme("style") %||% "default"]][[key]] %||% .acl_defaults[[key]]
  if (identical(value, preset)) structure(value, acl_auto = TRUE) else value
}

# Data lines of dense facets: lines whose width comes from the theme default
# are drawn at full width up to 4 panels, at two thirds for 5 to 12 panels
# and at half beyond. Widths given in the call or set in the theme are kept.
# Point sizes marked as automatic (.acl_auto_size("point_size")) are reduced
# in the same way, so that the points do not hide the lines of small panels.
.acl_line_factor <- function(panels) if (panels <= 4L) 1 else if (panels <= 12L) 2 / 3 else 1 / 2
.acl_line_weights <- function(p, panels = 1L) {
  factor <- .acl_line_factor(panels)
  for (i in seq_along(p$layers)) {
    layer <- p$layers[[i]]
    params <- layer$aes_params
    width <- params$linewidth
    size <- params$size
    auto_size <- isTRUE(attr(size, "acl_auto"))
    if ((is.null(width) || is.null(attributes(width))) && !auto_size) next
    if (!is.null(width) && !is.null(attributes(width)))
      params$linewidth <- as.numeric(width) * if (isTRUE(attr(width, "acl_auto"))) factor else 1
    if (auto_size) params$size <- as.numeric(size) * factor
    p$layers[[i]] <- do.call(ggplot2::ggproto, list(NULL, layer, aes_params = params))
  }
  p
}

# Width of reference lines (zero, one, the line of equality): thin, so that
# they do not hide the data in small panels.
.acl_reference_linewidth <- 0.4

# Reference lines (horizontal, vertical and sloped lines) are drawn first,
# under the data.
.acl_reference_first <- function(p) {
  reference <- vapply(p$layers, function(layer)
    inherits(layer$geom, c("GeomHline", "GeomVline", "GeomAbline")) &&
      inherits(layer$stat, "StatIdentity"), logical(1))
  if (any(reference) && !all(reference)) p$layers <- c(p$layers[reference], p$layers[!reference])
  p
}

# A bottom legend placed in the empty cells at the end of the last row of a
# facet, so that the figure has no hole and needs no room below.
.acl_legend_in_hole <- function(p, dims) {
  empty <- dims[["rows"]] * dims[["cols"]] - dims[["panels"]]
  if (empty < 1L || dims[["rows"]] < 2L) return(p)
  filled <- dims[["cols"]] - empty
  p + ggplot2::theme(legend.position = "inside",
    legend.position.inside = c((filled + dims[["cols"]]) / (2 * dims[["cols"]]), 0.5 / dims[["rows"]]),
    legend.justification.inside = c(0.5, 0.5), legend.direction = "vertical")
}

# Facet labels of narrow panels on two lines: with two or more columns,
# labels longer than a panel holds at the reference width (about the panel
# width divided by the width of one character of strip text) are wrapped at
# a space so that they are not cut at the edge. Plain strips up to a third
# longer stay on one line in 90% of the strip size (at least 8 points) and
# may run into the free space above the next axis.
.acl_wrap_strips <- function(p, cols) {
  facet <- p$facet
  if (cols < 2L || !inherits(facet, "FacetWrap") ||
      !identical(facet$params$labeller, ggplot2::label_value)) return(p)
  labels <- .acl_strip_labels(p)
  size <- acl_theme("strip_text_size") %||% 10
  width <- .acl_strip_room(cols)
  if (!length(labels) || max(nchar(labels)) <= width) return(p)
  if (identical(acl_theme("strip"), "plain") && max(nchar(labels)) <= floor(width * 4 / 3)) {
    # Room at the right edge of the figure for the last column.
    return(p + ggplot2::theme(strip.text = ggplot2::element_text(size = max(8, 0.9 * size)),
                              plot.margin = ggplot2::margin(5.5, 24, 5.5, 5.5)))
  }
  wrapped <- ggplot2::ggproto(NULL, facet)
  params <- facet$params
  params$labeller <- ggplot2::label_wrap_gen(width = width)
  wrapped$params <- params
  p$facet <- wrapped
  p
}

# .acl_tidy_axes() for a plot or for the plot of a list(plot = , ...) result.
.acl_tidy_axes_result <- function(x) {
  if (is.list(x) && !inherits(x, "ggplot") && inherits(x$plot, "ggplot")) {
    x$plot <- .acl_tidy_axes(x$plot)
    return(x)
  }
  .acl_tidy_axes(x)
}

# Breaks of a discrete axis: all categories up to `max_labels`, otherwise
# every k-th one, so that at most `max_labels` labels are drawn. On a time
# axis (categories that are years or quarters, .acl_discrete_time()) the
# first and the last time step always carry a label, as on the continuous
# time axes, and a label closer to the last one than the room of one label
# (the number of categories divided by `max_labels`) is left out.
.acl_discrete_breaks <- function(max_labels) {
  force(max_labels)
  function(limits) {
    n <- length(limits)
    if (n <= max_labels) return(limits)
    keep <- seq.int(1L, n, by = ceiling(n / max_labels))
    if (.acl_discrete_time(limits)) keep <- c(keep[n - keep >= n / max_labels - 1e-8], n)
    limits[sort(unique(keep))]
  }
}

# TRUE for categories that are time steps: years ("2000", "Year 2000"),
# quarters ("2000 Q1") or decimal years ("2000.5").
.acl_discrete_time <- function(levels) {
  levels <- as.character(levels)
  length(levels) > 1L && !anyNA(levels) &&
    all(grepl("^(Year )?[12][0-9]{3}( Q[1-4]|[.][0-9]+)?$", levels))
}

# Relative luminance of a color (WCAG 2), and its contrast ratio with white.
.acl_contrast_white <- function(colour) {
  rgb <- grDevices::col2rgb(colour)[, 1L] / 255
  linear <- ifelse(rgb <= 0.03928, rgb / 12.92, ((rgb + 0.055) / 1.055)^2.4)
  luminance <- sum(c(0.2126, 0.7152, 0.0722) * linear)
  1.05 / (luminance + 0.05)
}

# A color mixed toward black in steps of 5% until its contrast ratio with a
# white background reaches `ratio` (4.5 to 1 for normal text). Colors that
# already pass are returned unchanged.
.acl_readable_color <- function(colour, ratio = 4.5) {
  if (.acl_contrast_white(colour) >= ratio) return(colour)
  rgb <- grDevices::col2rgb(colour)[, 1L]
  for (share in seq(0.05, 1, by = 0.05)) {
    mixed <- grDevices::rgb(t(rgb * (1 - share)), maxColorValue = 255)
    if (.acl_contrast_white(mixed) >= ratio) return(tolower(mixed))
  }
  "#000000"
}

# Wrap a title, subtitle or caption line by line at `width` characters.
.acl_wrap_text <- function(text, width) {
  if (!is.character(text) || length(text) != 1L || is.na(text)) return(text)
  lines <- strsplit(text, "\n", fixed = TRUE)[[1L]]
  paste(vapply(lines, function(line)
    if (nchar(line) > width) paste(strwrap(line, width), collapse = "\n") else line, character(1)),
    collapse = "\n")
}

# A legend of many keys: in rows of at most `per_row` keys below or above
# the panels, and in a column at the left or the right (a column of at most
# 20 keys, as in ggplot2). `position` is the position of the legend, by
# default that of a legend of series (.acl_series_legend_position()).
# `order` is the place of the legend among the legends of the plot, as in
# ggplot2::guide_legend(): 0 leaves it to ggplot2. `override.aes` sets
# aesthetics of the keys, as in ggplot2::guide_legend().
.acl_legend_rows <- function(n, per_row = 6L, position = .acl_series_legend_position(), order = 0L,
                             override.aes = list()) {
  if (isTRUE(position %in% c("left", "right")))
    return(ggplot2::guide_legend(ncol = max(1L, ceiling(n / 20)), order = order,
                                 override.aes = override.aes))
  ggplot2::guide_legend(nrow = max(1L, ceiling(n / per_row)), byrow = TRUE, order = order,
                        override.aes = override.aes)
}

# The dash pattern of a line type as grid draws it: the lengths of its
# dashes and gaps, in line widths (one line width is 1/96 inch times the
# line width in points, which is the ggplot2 line width times .pt). The
# line type is a name ("dashed" is "44": dashes and gaps of four line
# widths), a number from 0 to 6 (2 is "dashed") or a string of hex digits.
# NULL for a solid or blank line and for a value that is not a line type.
.acl_dash_pattern <- function(linetype) {
  codes <- c(blank = "", solid = "", dashed = "44", dotted = "13", dotdash = "1343",
             longdash = "73", twodash = "2262")
  if (length(linetype) != 1L || is.na(linetype)) return(NULL)
  if (is.numeric(linetype)) {
    if (linetype != round(linetype) || linetype < 0 || linetype > 6) return(NULL)
    linetype <- names(codes)[linetype + 1L]
  }
  linetype <- as.character(linetype)
  code <- if (linetype %in% names(codes)) codes[[linetype]] else linetype
  if (!grepl("^[1-9A-Fa-f]+$", code) || nchar(code) %% 2L) return(NULL)
  strtoi(strsplit(code, "", fixed = TRUE)[[1L]], 16L)
}

# Width in inches of legend keys whose lines, of the line types `linetypes`
# and the ggplot2 line widths `linewidths` (one per line type or one for
# all), each start with a dash, run through at least one whole period of
# their dash pattern and end at the end of a dash: "dashed" shows a dash, a
# gap and a dash, and "dotdash" a dot, a gap, a dash, a gap and a dot. With
# `point`, a point at the center of the key hides the middle of the line,
# and the lines run through at least two periods ("dashed" shows a dash and
# a gap on each side of the point). Of the lengths that end at the end of a
# dash, and inside a dash of every other line type of the legend, the one
# closest to the line of the ggplot2 default key of 1.2 lines (17.28 pt)
# is taken. ggplot2 draws the line of a key over the middle 80 percent of
# its width, so every line ends where the solid line ends and the labels
# are at the same distance from all of them. NULL when no line type has a
# dash pattern.
.acl_dash_key_width <- function(linetypes, linewidths, point = FALSE) {
  linewidths <- rep_len(as.numeric(linewidths), length(linetypes))
  patterns <- list()
  for (i in seq_along(linetypes)) {
    pattern <- .acl_dash_pattern(linetypes[[i]])
    if (is.null(pattern) || !is.finite(linewidths[i]) || linewidths[i] <= 0) next
    patterns[[length(patterns) + 1L]] <- pattern * linewidths[i] * ggplot2::.pt / 96
  }
  if (!length(patterns)) return(NULL)
  dashes <- function(x) seq(1L, length(x), by = 2L)
  # TRUE when a line of length `total` ends inside a dash of x or at its end.
  ends_in_dash <- function(x, total) {
    period <- sum(x)
    position <- total - period * floor(total / period)
    tolerance <- 1e-6 * period
    any(position > c(0, cumsum(x))[dashes(x)] + tolerance &
          position <= cumsum(x)[dashes(x)] + tolerance)
  }
  periods <- if (isTRUE(point)) 2L else 1L
  shortest <- max(vapply(patterns, function(x) periods * sum(x) + x[1L], numeric(1)))
  default <- 0.8 * 17.28 / 72
  longest <- 3 * max(shortest, default)
  # The ends of the dashes of every pattern between the shortest and the
  # longest length.
  ends <- unlist(lapply(patterns, function(x) {
    k <- seq.int(0L, ceiling(longest / sum(x)))
    as.vector(outer(cumsum(x)[dashes(x)], k * sum(x), "+"))
  }))
  ends <- sort(unique(ends[ends >= shortest - 1e-9 & ends <= longest]))
  ends <- ends[vapply(ends, function(total)
    all(vapply(patterns, ends_in_dash, logical(1), total = total)), logical(1))]
  if (!length(ends)) return(shortest / 0.8)
  ends[which.min(abs(ends - default))] / 0.8
}

# Legend keys wide enough for dashed lines (.acl_dash_key_width()): the key
# width of the line types `linetypes` drawn in the legends of the
# aesthetics `guides` (all aesthetics of a merged legend, such as "colour"
# and "linetype" of the comparison plots). `linewidths` are the ggplot2
# widths of the key lines, one per line type or one for all; NULL takes the
# widths that the legend sets with override.aes or else the width of the
# first line layer that maps one of `guides` and draws a legend. The width
# is set in the theme of the plot (legend.key.width), not in the guides, so
# that it applies to every legend of the plot, a later
# theme(legend.key.width = ) of the user changes it and a later guides() of
# the user keeps it, as in ggplot2; the guides keep their settings, such as
# override.aes and their number of rows. Apply this after .acl_tidy_axes(),
# which can make the lines of dense facets thinner. The plot is returned
# unchanged when no line type has a dash pattern or none of `guides` is
# drawn as a legend.
.acl_dashed_key <- function(p, linetypes = "dashed", linewidths = NULL, guides = "linetype",
                            point = FALSE) {
  guides <- vapply(guides, function(x) if (x == "color") "colour" else x, character(1), USE.NAMES = FALSE)
  current <- lapply(stats::setNames(guides, guides), function(aesthetic) {
    guide <- p$guides$guides[[aesthetic]]
    if (is.null(guide)) {
      scale <- p$scales$get_scales(aesthetic)
      guide <- if (is.null(scale)) NULL else if (inherits(scale$guide, "waiver")) "legend" else scale$guide
    }
    guide
  })
  if (is.null(linewidths)) {
    for (guide in current) {
      if (!inherits(guide, "GuideLegend")) next
      linewidths <- guide$params$override.aes$linewidth
      if (!is.null(linewidths)) break
    }
  }
  if (is.null(linewidths)) {
    for (layer in p$layers) {
      mapping <- c(names(layer$mapping), if (!isFALSE(layer$inherit.aes)) names(p$mapping))
      if (!inherits(layer$geom, "GeomPath") || isFALSE(layer$show.legend) ||
          !any(mapping %in% c(guides, if ("colour" %in% guides) "color"))) next
      value <- layer$aes_params$linewidth
      linewidths <- if (is.numeric(value) && length(value) == 1L && is.finite(value) && value > 0)
        as.numeric(value) else 0.5
      break
    }
  }
  width <- .acl_dash_key_width(linetypes, linewidths %||% 0.5, point)
  if (is.null(width)) return(p)
  legend <- vapply(current, function(guide) identical(guide, "legend") || inherits(guide, "GuideLegend"),
                   logical(1))
  if (!any(legend)) return(p)
  p + ggplot2::theme(legend.key.width = grid::unit(width, "in"))
}


# ---------------------------------------------------------------------------
# Figure sizes and saving
# ---------------------------------------------------------------------------

#' Recommended size of a saved figure
#'
#' Returns the width and height in inches at which a plot reads well when
#' saved. The plot functions return ggplot or patchwork objects whose saved
#' size the caller chooses, and this function computes a size from the
#' layout of the plot, that is, from the rows and columns of panels, the
#' title, subtitle and caption, slanted year labels and a legend below the
#' panels. A single time series gets about 8 x 4.5 inches, and faceted plots
#' and multi-panel figures about 10 inches of width and 1.5 to 1.9 inches of
#' height per row of panels. Plots of one quantity against another, such as
#' \code{plot_SSB_Rec()} and quantile-quantile plots, get a near-square
#' shape, and heat maps a shape whose cells are neither very flat nor very
#' tall. A legend at the left or the right of the panels widens the figure
#' by its own width, so that the panels are as wide as with a legend below
#' them.
#'
#' @param plot A ggplot or patchwork object, such as the result of a plot
#'   function of the package.
#' @param width Numeric or NULL. Width in inches. NULL chooses the width from
#'   the layout; a number fixes the width, which is used as given, and
#'   returns the height computed for it.
#' @return A named numeric vector \code{c(width = , height = )} in inches. A
#'   width or height that the function chooses lies between 3 and 14 inches;
#'   a width given is returned unchanged (rounded to two decimals).
#' @seealso \code{\link{acl_save_plot}()}, which saves a plot at this size.
#' @family acl_theme
#' @export
#' @examples
#' fit <- list(year = 2001:2020, report = list(Rec = 100 + 30 * sin(1:20)))
#' p <- plot_recruitment(fit)
#' size <- acl_figure_size(p)
#' size
#' file <- tempfile(fileext = ".png")
#' ggplot2::ggsave(file, p, width = size[["width"]], height = size[["height"]], dpi = 300)
#' acl_figure_size(p, width = 6)
acl_figure_size <- function(plot, width = NULL) {
  if (!inherits(plot, "ggplot"))
    stop("plot must be a ggplot or patchwork object.", call. = FALSE)
  if (!is.null(width) && (!is.numeric(width) || length(width) != 1L || !is.finite(width) || width <= 0))
    stop("width must be NULL or one positive number of inches.", call. = FALSE)
  # Text is measured on a device that draws nothing.
  previous <- grDevices::dev.cur()
  grDevices::pdf(NULL)
  on.exit({
    grDevices::dev.off()
    if (previous > 1L) grDevices::dev.set(previous)
  }, add = TRUE)
  # The range of 3 to 14 inches applies to the sizes chosen here; a width
  # given by the caller is used as given.
  bounded <- function(x) min(14, max(3, x))
  # Legends at the left or the right take their width from the figure, not
  # from the panels.
  drawn <- .acl_drawn(plot)
  width <- width %||% bounded(.acl_figure_width(plot) + .acl_side_legend_width(drawn$gt))
  height <- bounded(.acl_figure_height(plot, width, drawn = drawn))
  c(width = round(width, 2), height = round(height, 2))
}

#' Save a plot at its recommended size
#'
#' Saves a plot with \code{ggplot2::ggsave()}. A width or height that is not
#' given comes from \code{\link{acl_figure_size}()}. With both missing the
#' recommended size is used, and a given width gets the matching height.
#' The default resolution is 300 dots per inch and the background is white.
#'
#' @param plot A ggplot or patchwork object.
#' @param filename Character. File to write; the extension chooses the
#'   format, as in \code{ggplot2::ggsave()}.
#' @param width,height Numeric or NULL. Size in \code{units}. NULL takes the
#'   value of \code{acl_figure_size()}.
#' @param dpi Numeric. Resolution of raster formats in dots per inch, 300 by
#'   default.
#' @param units Unit of width and height: \code{"in"} (inches, the default),
#'   \code{"cm"}, \code{"mm"} or \code{"px"} (pixels at \code{dpi}).
#'   Letter case does not matter.
#' @param ... Further arguments of \code{ggplot2::ggsave()}, such as
#'   \code{device}, \code{path} or \code{bg} (default \code{"white"}).
#' @details The function checks that the file was written and stops with an
#'   error when it was not. In an R session that does not use UTF-8, such as
#'   one started with \code{LC_ALL=C}, the PNG, JPEG and TIFF devices of the
#'   ragg package, which \code{ggplot2::ggsave()} uses when ragg is
#'   installed, cannot open a path with non-ASCII characters, such as accented
#'   letters or Chinese characters, and write no file. Start R with a UTF-8
#'   locale, save to a path of ASCII characters, or pass a device of
#'   grDevices, for example \code{device = grDevices::png} for a PNG file.
#' @return The file name, invisibly.
#' @family acl_theme
#' @export
#' @examples
#' fit <- list(year = 2001:2020, report = list(Rec = 100 + 30 * sin(1:20)))
#' file <- tempfile(fileext = ".png")
#' acl_save_plot(plot_recruitment(fit), file)
#' file.exists(file)
#'
#' # A width in centimetres, with the matching height
#' acl_save_plot(plot_recruitment(fit), file, width = 16, units = "cm")
acl_save_plot <- function(plot, filename, width = NULL, height = NULL, dpi = 300, units = "in", ...) {
  if (!inherits(plot, "ggplot"))
    stop("plot must be a ggplot or patchwork object.", call. = FALSE)
  if (!is.character(filename) || length(filename) != 1L || is.na(filename) || !nzchar(filename))
    stop("filename must be one file name.", call. = FALSE)
  for (arg in c("width", "height")) {
    value <- get(arg)
    if (!is.null(value) && (!is.numeric(value) || length(value) != 1L || !is.finite(value) || value <= 0))
      stop(arg, " must be NULL or one positive number, in the unit set by units (inches by default).",
           call. = FALSE)
  }
  if (!is.numeric(dpi) || length(dpi) != 1L || !is.finite(dpi) || dpi <= 0)
    stop("dpi must be one positive number.", call. = FALSE)
  units <- .acl_match_choice(units, c("in", "cm", "mm", "px"), "units")
  args <- list(...)
  # Sizes in inches: those given are converted, the others come from
  # acl_figure_size().
  per_inch <- switch(units, `in` = 1, cm = 2.54, mm = 25.4, px = dpi)
  if (!is.null(width)) width <- width / per_inch
  if (!is.null(height)) height <- height / per_inch
  if (is.null(width) || is.null(height)) {
    size <- acl_figure_size(plot, width = width)
    width <- width %||% size[["width"]]
    height <- height %||% size[["height"]]
  }
  if (is.null(args$bg)) args$bg <- "white"
  # The file that ggsave() writes: `filename` in the folder `path` when that
  # is given.
  target <- if (is.null(args[["path"]])) filename else file.path(args[["path"]], filename)
  # A path that R cannot translate to the encoding of the session gives a
  # warning here and an error in ggsave(); the error is enough.
  before <- suppressWarnings(file.info(target, extra_cols = FALSE))
  start <- Sys.time()
  do.call(ggplot2::ggsave, c(list(filename = filename, plot = plot, width = width, height = height,
                                  units = "in", dpi = dpi), args))
  # A device that cannot open the file may write nothing and give no error,
  # as the ragg devices do with a path of non-ASCII characters in a session
  # that does not use UTF-8: the file is then missing, or an earlier file is
  # left as it was. A file name with "%" is a pattern that the device fills
  # in with the page number, and is not checked.
  after <- suppressWarnings(file.info(target, extra_cols = FALSE))
  unchanged <- !is.na(before$size) && !is.na(after$size) && before$size == after$size &&
    before$mtime == after$mtime && after$mtime < start - 1
  if (!grepl("%", basename(target), fixed = TRUE) && (is.na(after$size) || unchanged))
    stop("The figure was not written to ", target, ".",
         if (!isTRUE(l10n_info()[["UTF-8"]]) && grepl("[^ -~]", target, useBytes = TRUE))
           paste0(" The R session does not use UTF-8 and the path has non-ASCII characters, which the",
                  " ragg devices that ggplot2::ggsave() uses for PNG, JPEG and TIFF files cannot open;",
                  " start R with a UTF-8 locale (for example LC_ALL=en_US.UTF-8), save to a path of",
                  " ASCII characters, or pass a device of grDevices, for example",
                  " device = grDevices::png for a PNG file."),
         call. = FALSE)
  invisible(filename)
}

# Plots of a patchwork and its layout, as patchwork arranges them.
.acl_patches <- function(p) {
  patches <- p$patches
  self <- p
  self$patches <- NULL
  class(self) <- setdiff(class(self), "patchwork")
  plots <- patches$plots
  if (!inherits(self, "plot_filler")) plots <- c(plots, list(self))
  list(plots = plots, layout = patches$layout, annotation = patches$annotation)
}

# Kind of a single ggplot for its size: "square" (fixed aspect ratio or a
# quantile-quantile plot), "heat" (tiles), "facet" or "single".
.acl_figure_kind <- function(p) {
  if (!is.null(p$theme$aspect.ratio)) return("square")
  stats <- vapply(p$layers, function(layer) class(layer$stat)[1L], character(1))
  geoms <- vapply(p$layers, function(layer) class(layer$geom)[1L], character(1))
  if (any(stats %in% c("StatQq", "StatQqLine"))) return("square")
  if (any(geoms %in% c("GeomTile", "GeomRaster"))) return("heat")
  if (inherits(p$facet, "FacetWrap") || inherits(p$facet, "FacetGrid")) return("facet")
  "single"
}

# Default width: 10 inches for figures with two or more columns of panels,
# 6.5 for square plots and 8 otherwise. acl_figure_size() adds the width of
# legends at the left or the right (.acl_side_legend_width()).
.acl_figure_width <- function(p) {
  if (inherits(p, "patchwork")) {
    parts <- .acl_patches(p)
    n <- length(parts$plots)
    dims <- ggplot2::wrap_dims(max(1L, n), parts$layout$nrow, parts$layout$ncol)
    if (dims[2L] >= 2L) return(.acl_reference_width)
    return(max(vapply(parts$plots, function(x)
      if (inherits(x, "ggplot")) .acl_figure_width(x) else .acl_single_width, numeric(1))))
  }
  kind <- .acl_figure_kind(p)
  if (kind == "square") return(6.5)
  if (.acl_facet_dims(.acl_default_columns(p))[["cols"]] >= 2L) .acl_reference_width else .acl_single_width
}

# A plot built and laid out, for the measures of its size: the result of
# ggplot_build() (`built`) and the gtable (`gt`) of a ggplot, and the gtable
# of a patchwork (NULL when patchwork cannot lay it out). NULL for a plot
# without layers.
.acl_drawn <- function(p) {
  if (inherits(p, "patchwork"))
    return(list(gt = tryCatch(patchwork::patchworkGrob(p), error = function(e) NULL)))
  if (inherits(p, "plot_filler") || inherits(p, "guide_area") || !length(p$layers)) return(NULL)
  built <- ggplot2::ggplot_build(p)
  list(built = built, gt = ggplot2::ggplot_gtable(built))
}

# Width in inches of the legends at the left and the right of the panels of
# the gtable `gt` of a ggplot or a patchwork, with the space between each of
# them and the panels; 0 without such legends. ggplot2 names these legends
# "guide-box-left" and "guide-box-right" (with a number in a patchwork that
# keeps the legends of its plots); the legend that a patchwork collects is
# "guide-box", at the left or the right of all panels when it is not above
# or below them. Each column of the layout counts once, so that the legends
# of plots in one column of a patchwork add their width only once. With
# `collected = TRUE` only the legend that a patchwork collects counts.
.acl_side_legend_width <- function(gt, collected = FALSE) {
  if (!inherits(gt, "gtable")) return(0)
  layout <- gt$layout
  panels <- grepl("^panel", layout$name)
  if (!any(panels)) return(0)
  widths <- grid::convertWidth(gt$widths, "in", valueOnly = TRUE)
  first <- min(layout$l[panels])
  last <- max(layout$r[panels])
  columns <- integer()
  for (i in which(grepl("^guide-box", layout$name))) {
    if (inherits(gt$grobs[[i]], "zeroGrob")) next
    name <- layout$name[i]
    if (collected && name != "guide-box") next
    side <- if (startsWith(name, "guide-box-right")) "right" else if (startsWith(name, "guide-box-left")) "left" else
      if (name == "guide-box" && layout$l[i] > last) "right" else if (name == "guide-box" && layout$r[i] < first) "left" else ""
    # The space between a legend and the panels is the column next to it.
    if (side == "right") columns <- c(columns, (layout$l[i] - 1L):layout$r[i])
    if (side == "left") columns <- c(columns, layout$l[i]:(layout$r[i] + 1L))
  }
  columns <- unique(columns[columns >= 1L & columns <= length(widths)])
  sum(widths[columns])
}

# Height in inches of a plot drawn `width` inches wide: the fixed heights of
# its title, axes, strips and legend, measured on the gtable, plus panels of
# a height chosen from their width and kind. `cell` marks a plot that is one
# cell of a multi-panel figure, whose panels may be shorter. `drawn` is the
# plot built by .acl_drawn(), when it already is; the columns of a patchwork
# then share the width that a legend it collects at the left or the right
# leaves them.
.acl_figure_height <- function(p, width, cell = FALSE, drawn = NULL) {
  if (inherits(p, "patchwork"))
    return(.acl_patchwork_height(p, width - .acl_side_legend_width(drawn$gt, collected = TRUE)))
  if (!inherits(p, "ggplot") || inherits(p, "plot_filler") || inherits(p, "guide_area") ||
      !length(p$layers)) return(0)
  built <- drawn$built %||% ggplot2::ggplot_build(p)
  gt <- drawn$gt %||% ggplot2::ggplot_gtable(built)
  measure <- function(u, convert) {
    null <- grid::unitType(u) == "null"
    list(null = as.numeric(u[null]), fixed = sum(convert(u[!null], "in", valueOnly = TRUE)))
  }
  h <- measure(gt$heights, grid::convertHeight)
  w <- measure(gt$widths, grid::convertWidth)
  panel_w <- max(0.5, (width - w$fixed) / max(1, sum(w$null)))
  if (isTRUE(gt$respect)) return(h$fixed + sum(h$null) * panel_w)
  kind <- .acl_figure_kind(p)
  # A quantile-quantile panel inside a multi-panel figure takes the height
  # of the other panels of its row.
  if (cell && kind == "square") kind <- "single"
  bounded <- function(x, lo, hi) min(hi, max(lo, x))
  rows <- length(h$null)
  panel_h <- switch(kind,
    square = panel_w,
    heat = {
      tiles <- built$data[vapply(p$layers, function(layer)
        inherits(layer$geom, c("GeomTile", "GeomRaster")), logical(1))][[1L]]
      counts <- vapply(split(tiles, tiles$PANEL), function(d)
        c(length(unique(d$x)), length(unique(d$y))), numeric(2))
      cells <- apply(matrix(counts, nrow = 2L), 1L, max)
      bounded(0.6 * panel_w * cells[2L] / max(1, cells[1L]), if (rows > 1L) 1.05 else 2.4, 9)
    },
    facet = bounded(0.62 * panel_w, 1.05, 1.5),
    {
      # One panel: half as tall as wide, or about a quarter inch per
      # category of a discrete y axis.
      y <- built$layout$panel_params[[1L]]$y
      levels <- if (!is.null(y) && inherits(y, "ViewScale") && y$is_discrete()) length(y$get_limits()) else 0L
      if (levels > 0L) bounded(0.28 * levels, 1.2, 8) else
        if (cell) bounded(0.55 * panel_w, 1.6, 4) else bounded(0.5 * panel_w, 2.4, 5)
    })
  h$fixed + sum(h$null) * panel_h
}

# Height of a patchwork: the rows of its layout, each as tall as its tallest
# plot at the width of its column, plus the overall title, subtitle and
# caption.
.acl_patchwork_height <- function(p, width) {
  parts <- .acl_patches(p)
  n <- length(parts$plots)
  if (!n) return(0)
  dims <- ggplot2::wrap_dims(n, parts$layout$nrow, parts$layout$ncol)
  shares <- parts$layout$widths
  shares <- if (is.numeric(shares) && length(shares) == dims[2L]) shares / sum(shares) else rep(1 / dims[2L], dims[2L])
  byrow <- !identical(parts$layout$byrow, FALSE)
  rows <- numeric(dims[1L])
  for (i in seq_len(n)) {
    row <- if (byrow) (i - 1L) %/% dims[2L] + 1L else (i - 1L) %% dims[1L] + 1L
    col <- if (byrow) (i - 1L) %% dims[2L] + 1L else (i - 1L) %/% dims[1L] + 1L
    rows[row] <- max(rows[row], .acl_figure_height(parts$plots[[i]], width * shares[col], cell = TRUE))
  }
  annotation <- parts$annotation
  lines <- function(x) if (is.null(x) || !is.character(x)) 0 else length(strsplit(paste(x, collapse = "\n"), "\n")[[1L]])
  size <- acl_theme("title_size") %||% 14
  sum(rows) + (if (lines(annotation$title)) lines(annotation$title) * 1.4 * size / 72 + 0.1 else 0) +
    lines(annotation$subtitle) * 0.2 + lines(annotation$caption) * 0.2
}
