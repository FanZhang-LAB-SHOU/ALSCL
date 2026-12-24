# Round 5 of the follow-up review of version 2.5.4, plotting code: the
# legend_pos argument of the comparison plots, the width of the legend keys
# of dashed lines, the order of the legends of plot_retro(), the labels of
# constant panels of plot_length_at_age(), room for a slanted tick label
# above an empty cell of a faceted figure, and the help on numbers at length
# and age.

# The text of a help page, with the white space of the Rd source collapsed.
r5_rd <- local({
  db <- NULL
  function(name) {
    if (is.null(db)) db <<- test_rd_database()
    gsub("\\s+", " ", paste(as.character(db[[name]]), collapse = ""))
  }
})

# The fit of the five-year fixture and the survey table it was fitted to,
# fitted once for the whole file.
r5_fit <- local({
  fit <- NULL
  function() {
    if (is.null(fit)) {
      f <- fit_fixture("ACL")
      fit <<- list(result = f$result, catl = f$input$data.CatL)
    }
    fit
  }
})

# Two hand-made results of the time series of plot_compare_ts(), as in
# test-round4-254.R.
r5_ts_fit <- function(model = "ACL") {
  list(model_type = model, year = 2000:2004, growth_step = 1,
       report = list(SSB = c(10, 12, 11, 13, 14), Rec = c(20, 22, 21, 24, 23), B = c(30, 31, 33, 32, 34),
                     N = c(40, 42, 41, 44, 43), CN = c(5, 6, 5, 7, 6)))
}

# A retrospective result, as plot_retro() reads it, in which the peels
# `failed` failed the numerical checks (r4_retro() of test-round4-254.R).
r5_retro <- function(times = 2000:2019, peels = 3L, failed = integer()) {
  Y <- length(times)
  d <- expand.grid(step = seq_len(Y), Peel = 0:peels, Variable = c("B", "Rec", "SSB", "N"),
                   stringsAsFactors = FALSE)
  d <- d[d$step <= Y - d$Peel, ]
  d$Year <- times[d$step]
  terminal <- times[Y - d$Peel]
  d$Value <- 1e5 + 1e3 * d$step + 100 * d$Peel
  d$NumericalOK <- !d$Peel %in% failed
  d$RetrospectiveYear <- factor(terminal, levels = rev(times[seq.int(Y - peels, Y)]))
  d$step <- NULL
  valid <- peels - length(failed)
  list(results = d, last_points = d[d$Year == terminal, ],
       rho_text = data.frame(Variable = c("B", "Rec", "SSB", "N"), Rho = if (valid == peels) .01 else NA_real_,
                             Year = times[2L], Valid = valid == peels, ValidPeels = valid, RequestedPeels = peels),
       model_type = "acl",
       fit_diagnostics = data.frame(Peel = 0:peels, RetrospectiveYear = times[Y - 0:peels], error = "",
                                    numerical_ok = !(0:peels) %in% failed))
}

# The gtable of a plot or a patchwork figure, built on a device that writes
# no file.
r5_gtable <- function(p) {
  grDevices::pdf(NULL)
  on.exit(grDevices::dev.off(), add = TRUE)
  if (inherits(p, "patchwork")) patchwork::patchworkGrob(p) else ggplot2::ggplotGrob(p)
}

# The legends that a plot draws (gtables with keys), in the order in which
# they are drawn: from top to bottom, then from left to right.
r5_legends <- function(p) {
  g <- r5_gtable(p)
  legends <- list()
  for (i in grep("^guide-box", g$layout$name)) {
    box <- g$grobs[[i]]
    if (!inherits(box, "gtable")) next
    inner <- which(box$layout$name == "guides")
    for (j in inner[order(box$layout$t[inner], box$layout$l[inner])]) legends <- c(legends, list(box$grobs[[j]]))
  }
  legends
}

# The first label found in a grob and its children.
r5_label <- function(grob) {
  if (!is.null(grob$label)) return(as.character(grob$label))
  for (child in c(grob$children, grob$grobs)) {
    label <- r5_label(child)
    if (length(label)) return(label)
  }
  character()
}

# Titles of the legends of a plot, in the order in which they are drawn.
r5_legend_titles <- function(p)
  vapply(r5_legends(p), function(legend) r5_label(legend$grobs[[which(legend$layout$name == "title")]]),
         character(1))

# Drawn width of the keys of each legend of a plot, in inches (the width of
# the column of the first key), as the review measured it.
r5_key_widths <- function(p) {
  grDevices::pdf(NULL)
  on.exit(grDevices::dev.off(), add = TRUE)
  vapply(r5_legends(p), function(legend) {
    key <- grep("^key-", legend$layout$name)[1L]
    grid::convertWidth(legend$widths[legend$layout$l[key]], "in", valueOnly = TRUE)
  }, numeric(1))
}

# Cell (top, left, bottom, right) of the gtable of a patchwork figure that
# holds the legend shared by its panels; NULL without a legend.
r5_shared_legend_cell <- function(p) {
  g <- r5_gtable(p)
  holds <- function(grob) inherits(grob, "gtable") &&
    ("guides" %in% grob$layout$name || any(vapply(grob$grobs, holds, logical(1))))
  i <- which(vapply(g$grobs, holds, logical(1)))
  if (!length(i)) return(NULL)
  unlist(g$layout[i[1L], c("t", "l", "b", "r")])
}

# The left edge of the first x tick label of the panel in row `row` and
# column `col` of a facet_wrap() figure and the right edge of the panel
# below and to the left of it, in inches from the left edge of the figure,
# with the figure laid out at the size at which acl_save_plot() saves it.
# The label extent comes from the width of its text on the device, the
# angle and the justification of the tick labels.
r5_label_room <- function(p, row, col) {
  size <- acl_figure_size(p)
  grDevices::pdf(NULL, width = size[["width"]], height = size[["height"]])
  on.exit(grDevices::dev.off(), add = TRUE)
  g <- ggplot2::ggplotGrob(p)
  # Column widths at this figure width: fixed widths first, the rest shared
  # by the panels.
  null <- grid::unitType(g$widths) == "null"
  widths <- grid::convertWidth(g$widths, "in", valueOnly = TRUE)
  widths[null] <- 0
  share <- ifelse(null, as.numeric(g$widths), 0)
  widths <- widths + (size[["width"]] - sum(widths)) * share / sum(share)
  right <- cumsum(widths)
  columns <- sort(unique(g$layout$l[grepl("^panel", g$layout$name)]))
  built <- ggplot2::ggplot_build(p)
  cells <- built$layout$layout
  view <- built$layout$panel_params[[which(cells$ROW == row & cells$COL == col)]]$x
  breaks <- view$get_breaks()
  range <- view$continuous_range
  inside <- which(is.finite(breaks) & breaks >= range[1L] & breaks <= range[2L])
  first <- inside[which.min(breaks[inside])]
  text <- ggplot2::calc_element("axis.text.x.bottom", ggplot2::complete_theme(p$theme))
  label <- grid::textGrob(view$get_labels(breaks)[first],
                          gp = grid::gpar(fontsize = text$size, fontfamily = text$family))
  width <- grid::convertWidth(grid::grobWidth(label), "in", valueOnly = TRUE)
  height <- grid::convertHeight(grid::grobHeight(label), "in", valueOnly = TRUE)
  # Corners of the rotated text box around its anchor at the tick.
  angle <- text$angle * pi / 180
  u <- c(-text$hjust, 1 - text$hjust) * width
  v <- c(-text$vjust, 1 - text$vjust) * height
  reach <- -min(outer(u * cos(angle), v * sin(angle), "-"))
  panel <- columns[col]
  tick <- right[panel] - widths[panel] + (breaks[first] - range[1L]) / diff(range) * widths[panel]
  c(label = tick - reach, border = right[columns[col - 1L]])
}

# codeP-1: legend_pos of the comparison plots -----------------------------------

test_that("legend_pos of the comparison plots takes the values of compare_legend_pos (codeP-1)", {
  withr::local_options(list(acl.theme = NULL))
  choices <- paste0("\"", c("bottom", "top", "left", "right", "none", "inside"), "\"", collapse = ", ")
  first <- list(model_type = "ACL")
  second <- list(model_type = "ALSCL")
  # The value is checked before the fits and the survey table are read.
  for (f in list(plot_compare_residuals, plot_compare_CatL, plot_compare_metrics)) {
    expect_error(f(first, second, NULL, legend_pos = "bottm"),
                 paste0("legend_pos must be one of ", choices, " in any letter case, not \"bottm\"."), fixed = TRUE)
    expect_error(f(first, second, NULL, legend_pos = 3),
                 paste0("legend_pos must be one of ", choices, " in any letter case."), fixed = TRUE)
    expect_error(f(first, second, NULL, legend_pos = c(0.8, 0.2)), "legend_pos must be one of", fixed = TRUE)
  }
  expect_error(acl_theme_set(compare_legend_pos = "bottm"),
               paste0("compare_legend_pos must be one of ", choices, " in any letter case, not \"bottm\"."),
               fixed = TRUE)
  # Any letter case; NULL takes the setting.
  defaults <- ALSCL:::.acl_compare_defaults
  expect_identical(defaults(legend_pos = "InSide")$legend_pos, "inside")
  expect_identical(defaults(legend_pos = "TOP")$legend_pos, "top")
  expect_identical(defaults()$legend_pos, "bottom")
  acl_theme_set(compare_legend_pos = "Right")
  expect_identical(defaults()$legend_pos, "right")
  # A legend that the panels of a patchwork figure share is placed as for
  # "bottom" when "inside" is asked for.
  shared <- ALSCL:::.acl_shared_legend_position
  expect_identical(vapply(c("bottom", "top", "left", "right", "none", "inside"), shared, character(1), USE.NAMES = FALSE),
                   c("bottom", "top", "left", "right", "none", "bottom"))
  # The help lists the values.
  expect_match(r5_rd("plot_compare_residuals.Rd"), paste(
    "Position of the legend that the four panels share: \"bottom\", \"top\", \"left\", \"right\" or \"none\",",
    "in any letter case. \"inside\", which compare_legend_pos of acl_theme_set() also takes, places the legend",
    "below the panels, as \"bottom\" does"), fixed = TRUE)
  expect_match(r5_rd("plot_compare_metrics.Rd"), "places the legend as \"bottom\" does", fixed = TRUE)
  expect_match(r5_rd("plot_compare_CatL.Rd"), paste(
    "\"none\" or \"inside\" (in the panel area, at its center unless theme(legend.position.inside = ) gives",
    "another place), in any letter case."), fixed = TRUE)
  expect_match(r5_rd("acl_theme_set.Rd"), paste(
    "plot_compare_residuals() and plot_compare_metrics(), whose panels share one legend, place it as for",
    "\"bottom\""), fixed = TRUE)
})

test_that("every legend position of plot_compare_ts() draws the legend where the help says (codeP-1)", {
  withr::local_options(list(acl.theme = NULL))
  boxes <- function(p) {
    g <- r5_gtable(p)
    visible <- vapply(g$grobs, function(grob) !inherits(grob, "zeroGrob"), logical(1))
    g$layout$name[grepl("^guide-box", g$layout$name) & visible]
  }
  for (style in c("default", "classic")) {
    for (position in c("bottom", "top", "left", "right", "none", "inside")) {
      acl_theme_set(style = style, compare_legend_pos = position)
      p <- plot_compare_ts(r5_ts_fit("ACL"), r5_ts_fit("ALSCL"))
      # Five panels: "bottom" puts the legend into the empty cell.
      expected <- switch(position, none = character(), bottom = "guide-box-inside",
                         paste0("guide-box-", position))
      expect_identical(boxes(p), expected, info = paste(style, position))
    }
  }
})

test_that("the legends that the panels of a figure share are visible at every position (codeP-1)", {
  skip_on_cran()
  skip_if_not_installed("patchwork")
  withr::local_options(list(acl.theme = NULL))
  fit <- r5_fit()
  for (f in list(plot_compare_residuals, plot_compare_metrics)) {
    cells <- lapply(c("bottom", "top", "left", "right", "none", "inside"), function(position)
      r5_shared_legend_cell(suppressMessages(f(fit$result, fit$result, fit$catl, model1_name = "first",
                                              model2_name = "second", legend_pos = position))))
    names(cells) <- c("bottom", "top", "left", "right", "none", "inside")
    expect_null(cells$none)
    for (position in c("bottom", "top", "left", "right")) expect_length(cells[[position]], 4L)
    expect_identical(cells$inside, cells$bottom)
    expect_identical(length(unique(cells[c("bottom", "top", "left", "right")])), 4L)
  }
  # plot_compare_CatL() is one plot: "inside" puts the legend in the panel area.
  for (position in c("inside", "right")) {
    p <- plot_compare_CatL(fit$result, fit$result, fit$catl, model1_name = "first", model2_name = "second",
                           legend_pos = position)
    g <- r5_gtable(p)
    box <- g$grobs[[which(g$layout$name == paste0("guide-box-", position))]]
    expect_s3_class(box, "gtable")
  }
  # A legend at the left of plot_compare_metrics() runs under panel titles
  # that start at the left edge of their plot; the titles then start at the
  # panel.
  metrics <- function(position) plot_compare_metrics(fit$result, fit$result, fit$catl, model1_name = "first",
                                                     model2_name = "second", legend_pos = position)
  expect_identical(metrics("left")[[1L]]$theme$plot.title.position, "panel")
  expect_identical(metrics("bottom")[[1L]]$theme$plot.title.position, "plot")
})

# codeP-2: the width of the keys of dashed lines --------------------------------

test_that("the widened keys of dashed lines follow a later theme() and keep a later guides() (codeP-2)", {
  withr::local_options(list(acl.theme = NULL))
  for (style in c("default", "classic")) {
    acl_theme_set(style = style)
    p <- plot_compare_ts(r5_ts_fit("ACL"), r5_ts_fit("ALSCL"))
    # The width is set in the theme of the plot, not in a guide.
    width <- grid::convertWidth(p$theme$legend.key.width, "in", valueOnly = TRUE)
    expect_length(p$guides$guides, 0L)
    expect_gt(width, 0.25)
    expect_equal(r5_key_widths(p), width)
    # A theme() of the user sets the drawn width.
    expect_equal(r5_key_widths(p + ggplot2::theme(legend.key.width = grid::unit(2, "cm"))), 2 / 2.54)
    # A guides() of the user keeps the widened keys.
    override <- p + ggplot2::guides(colour = ggplot2::guide_legend(override.aes = list(linewidth = 2)))
    expect_equal(r5_key_widths(override), rep(width, length(r5_key_widths(override))))
  }
  # Every legend of the figure gets the width: both legends of plot_retro()
  # with a failed fit.
  acl_theme_set(style = "default")
  p <- plot_retro(r5_retro(failed = 1L))
  expect_equal(r5_key_widths(p), rep(grid::convertWidth(p$theme$legend.key.width, "in", valueOnly = TRUE), 2L))
})

# codeP-3: the order of the legends of plot_retro() -----------------------------

test_that("plot_retro() draws the legend of the terminal time steps before that of the convergence diagnostics (codeP-3)", {
  withr::local_options(list(acl.theme = NULL))
  for (x in list(r5_retro(times = 2005:2024, peels = 3L, failed = 1L), r5_retro(failed = 1L),
                 r5_retro(times = 2005:2024, peels = 9L, failed = 1L))) {
    p <- plot_retro(x)
    expect_equal(p$scales$get_scales("colour")$guide$params$order, 1)
    expect_equal(p$scales$get_scales("linetype")$guide$params$order, 2)
    expect_identical(r5_legend_titles(p), c("Terminal year", "Convergence diagnostics"))
  }
  expect_identical(r5_legend_titles(plot_retro(r5_retro())), "Terminal year")
})

# codeP-4: labels of constant panels of plot_length_at_age() --------------------

test_that("the labels of constant panels of plot_length_at_age() have the same number of decimals (codeP-4)", {
  withr::local_options(list(acl.theme = NULL))
  # Mean lengths at age 47.8, 47.21 and 45 in every time step.
  pla <- matrix(c(0.22, 0.78, 0.279, 0.721, 0.5, 0.5), 2L, 3L)
  fit <- growth_plot_fixture(list(model_type = "ACL", age = 1:3, len_mid = c(40, 50), report = list(pla = pla)))
  p <- plot_length_at_age(fit)
  labels <- vapply(1:3, function(panel) ggplot2::get_guide_data(p, "y", panel = panel)$.label, character(1))
  expect_identical(labels, c("47.80", "47.21", "45.00"))
  # An ACL fit (the five-year fixture): every panel is constant and its
  # label has the same number of decimals.
  p <- plot_length_at_age(r5_fit()$result)
  panels <- nrow(ggplot2::ggplot_build(p)$layout$layout)
  labels <- lapply(seq_len(panels), function(panel) ggplot2::get_guide_data(p, "y", panel = panel)$.label)
  expect_true(all(lengths(labels) == 1L))
  expect_length(unique(nchar(sub("^[^.]*\\.?", "", unlist(labels)))), 1L)
})

# codeP-5: a slanted tick label above an empty cell -----------------------------

test_that("a slanted tick label above an empty cell stays clear of the panel below-left in the saved figure (codeP-5)", {
  withr::local_options(list(acl.theme = NULL))
  quarters <- seq(2018, 2019.75, 0.25)
  # Quarterly results with narrow tick labels on the y axis of the third
  # column (the case of the review), and with three-digit labels.
  narrow <- function(model, k) {
    s <- k * (5 + sin(seq_along(quarters)))
    list(model_type = model, year = quarters, growth_step = 0.25,
         report = list(SSB = s, Rec = s * 1000, B = s, N = s * 1000, CN = s * 1000))
  }
  wide <- function(model, k) {
    s <- k * (100 + 10 * sin(seq_along(quarters)))
    list(model_type = model, year = quarters, growth_step = 0.25,
         report = list(SSB = s, Rec = s * 2, B = s * 3, N = s * 4, CN = s * 0.5))
  }
  file <- tempfile(fileext = ".png")
  on.exit(unlink(file), add = TRUE)
  for (style in c("default", "classic")) {
    acl_theme_set(style = style)
    for (make in list(narrow, wide)) {
      p <- plot_compare_ts(make("ACL", 1), make("ALSCL", 1.1))
      expect_identical(acl_save_plot(p, file), file)
      expect_true(file.exists(file))
      # Panel 3 (total biomass) draws its own slanted axis above the empty
      # cell; panel 5 (catch in numbers) is below and to the left of it.
      text <- ggplot2::calc_element("axis.text.x.bottom", ggplot2::complete_theme(p$theme))
      expect_equal(text$angle, 45)
      room <- r5_label_room(p, 1L, 3L)
      expect_gt(room[["label"]], room[["border"]])
    }
    # The same figure with the spacing of the theme: the label crosses the
    # border.
    if (style == "default") {
      p <- plot_compare_ts(narrow("ACL", 1), narrow("ALSCL", 1.1))
      room <- r5_label_room(p + ggplot2::theme(panel.spacing.x = grid::unit(5.5, "pt")), 1L, 3L)
      expect_lt(room[["label"]], room[["border"]])
    }
  }
  # Figures whose labels fit are not changed: annual labels are horizontal.
  acl_theme_set(style = "default")
  p <- plot_compare_ts(r5_ts_fit("ACL"), r5_ts_fit("ALSCL"))
  expect_identical(ALSCL:::.acl_empty_cell_room(p), p)
  # The distance of a tick from the left edge of its panel counts: the same
  # long slanted label at the edge needs room, halfway along the axis none.
  d <- data.frame(x = rep(c(0, 10), 5), y = rep(c(0, 1), 5), f = rep(letters[1:5], each = 2))
  base <- ggplot2::ggplot(d, ggplot2::aes(x, y)) + ggplot2::geom_line() +
    ggplot2::facet_wrap(~f, ncol = 3, scales = "free_y") +
    ggplot2::theme(axis.text.x = ggplot2::element_text(angle = 45, hjust = 1, vjust = 1))
  edge <- base + ggplot2::scale_x_continuous(breaks = c(0, 10), labels = c("long label", "10"), expand = c(0, 0))
  halfway <- base + ggplot2::scale_x_continuous(breaks = c(5, 10), labels = c("long label", "10"), expand = c(0, 0))
  spacing <- as.numeric(ALSCL:::.acl_empty_cell_room(edge)$theme$panel.spacing.x)
  expect_equal(spacing[1L], 5.5)
  expect_gt(spacing[2L], 5.5)
  expect_identical(ALSCL:::.acl_empty_cell_room(halfway), halfway)
  # Reach of a label to the left of its tick, in points (0.6 of the text
  # size for a character).
  left <- ALSCL:::.acl_label_left
  expect_equal(left(7L, 0, 10), 21)
  expect_equal(left(7L, 90, 10), 5)
  expect_equal(left(7L, 45, 10), 42 * cos(pi / 4))
  expect_equal(left(7L, -45, 10), 10 * sin(pi / 4))
})

# helpref-2 and the spelling of the help --------------------------------------

test_that("the help of the growth plots names numbers at length and age (helpref-2)", {
  for (page in c("plot_VB.Rd", "plot_compare_growth.Rd", "plot_length_at_age.Rd")) {
    text <- r5_rd(page)
    expect_match(text, "numbers at length and age", fixed = TRUE, info = page)
    expect_false(grepl("numbers by length", text, fixed = TRUE), info = page)
    expect_false(grepl("length bin, age class", text, fixed = TRUE), info = page)
  }
  expect_match(r5_rd("plot_length_at_age.Rd"), "numbers at length and age in each time step", fixed = TRUE)
  expect_false(grepl("centred", r5_rd("theme_acl.Rd"), fixed = TRUE))
})
