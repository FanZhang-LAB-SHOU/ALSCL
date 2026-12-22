# Round 2 of the follow-up fixes of version 2.5.4: the plot theme, the
# recommended figure size, saving and single-fit plots. Each block names the
# finding of the gap review that it checks.

# Small ACL and ALSCL fits for the whole file (every parameter other than
# mean_log_R is fixed), with the survey table they were fitted to.
theme254_fits <- local({
  fits <- NULL
  function() {
    if (is.null(fits)) {
      acl <- fit_fixture("ACL")
      fits <<- list(acl = acl$result, alscl = fit_fixture("ALSCL")$result, catl = acl$input$data.CatL)
    }
    fits
  }
})
# The help pages of the package, parsed once for the whole file.
theme254_db <- local({
  db <- NULL
  function() {
    if (is.null(db)) db <<- test_rd_database()
    db
  }
})
# The text of a help page, with the white space of the Rd source collapsed.
theme254_rd <- function(name) gsub("\\s+", " ", paste(as.character(theme254_db()[[name]]), collapse = ""))
# One section of a help page ("\\arguments", "\\details"), as text.
theme254_rd_section <- function(name, section) {
  rd <- theme254_db()[[name]]
  tags <- vapply(rd, function(x) if (is.null(attr(x, "Rd_tag"))) "" else attr(x, "Rd_tag"), character(1))
  part <- rd[tags == section]
  class(part) <- "Rd"
  gsub("\\s+", " ", paste(as.character(part), collapse = ""))
}
# A recruitment series of 20 years, which the recruitment plot draws.
theme254_rec <- function(years = 2001:2020) list(year = years, report = list(Rec = 100 + 30 * sin(seq_along(years))))
# Width in inches of the panels of a plot saved `width` inches wide: the
# figure width less the fixed widths of its layout.
theme254_panel_width <- function(p, width) {
  grDevices::pdf(NULL)
  on.exit(grDevices::dev.off(), add = TRUE)
  gt <- if (inherits(p, "patchwork")) patchwork::patchworkGrob(p) else ggplot2::ggplotGrob(p)
  null <- grid::unitType(gt$widths) == "null"
  width - sum(grid::convertWidth(gt$widths[!null], "in", valueOnly = TRUE))
}
theme254_x_labels <- function(p) {
  built <- ggplot2::ggplot_build(p)
  labels <- built$layout$panel_params[[1L]]$x$get_labels()
  labels[!is.na(labels)]
}
theme254_right_margin <- function(p)
  as.numeric(ggplot2::calc_element("plot.margin", ggplot2::complete_theme(p$theme)))[2L]

test_that("acl_save_plot() stops when the device writes no file (paths-4)", {
  withr::local_options(list(acl.theme = NULL))
  p <- plot_recruitment(theme254_rec())
  folder <- tempfile("save")
  dir.create(folder)
  on.exit(unlink(folder, recursive = TRUE), add = TRUE)
  # A device that draws on a null device leaves no file, as the ragg devices
  # do with a path that they cannot open.
  nothing <- function(filename, ...) grDevices::pdf(NULL)
  file <- file.path(folder, "missing.png")
  message <- tryCatch({acl_save_plot(p, file, device = nothing); ""}, error = conditionMessage)
  expect_true(startsWith(message, paste0("The figure was not written to ", file, ".")))
  # An earlier file at the path, left as it was, is not taken for the figure.
  old <- file.path(folder, "old.png")
  writeBin(as.raw(1:10), old)
  Sys.setFileTime(old, Sys.time() - 3600)
  expect_error(acl_save_plot(p, old, device = nothing), "The figure was not written to", fixed = TRUE)
  expect_identical(file.size(old), 10)
  # Files that are written raise no error: a new file, a file written again
  # at once, and a file in the folder given by the path argument of ggsave().
  file <- file.path(folder, "written.png")
  expect_identical(acl_save_plot(p, file), file)
  expect_identical(acl_save_plot(p, file), file)
  expect_true(file.size(file) > 1000)
  expect_identical(acl_save_plot(p, "in_path.png", path = folder), "in_path.png")
  expect_true(file.exists(file.path(folder, "in_path.png")))
  # A file name with "%" is a page pattern that the device fills in.
  expect_no_error(acl_save_plot(p, file.path(folder, "page%02d.png"), device = grDevices::png))
  expect_true(file.exists(file.path(folder, "page01.png")))
  details <- theme254_rd_section("acl_save_plot.Rd", "\\details")
  expect_match(details, "checks that the file was written and stops with an error when it was not", fixed = TRUE)
  expect_match(details, "\\code{device = grDevices::png} for a PNG file", fixed = TRUE)
})

test_that("in a session without UTF-8 a path of non-ASCII characters is written or named in an error (paths-4)", {
  skip_on_cran()
  skip_on_os("windows")
  installed <- getNamespaceInfo(asNamespace("ALSCL"), "path")
  # A source checkout loaded by pkgload cannot be loaded by another R process.
  skip_if_not(file.exists(file.path(installed, "Meta", "package.rds")), "ALSCL is not loaded from an installed library")
  folder <- tempfile("locale")
  dir.create(folder)
  on.exit(unlink(folder, recursive = TRUE), add = TRUE)
  config <- file.path(folder, "config.rds")
  saveRDS(list(lib = dirname(installed), paths = .libPaths(), folder = folder), config)
  # Another R process runs in the C locale. Its folder, the French word for
  # data with an e acute, is named by the bytes that a UTF-8 terminal sends
  # when a user types the path. The plot is saved there with the default
  # device and with the device of grDevices that the error message proposes.
  script <- file.path(folder, "save.R")
  writeLines(c(
    "cfg <- readRDS(commandArgs(TRUE)[1])",
    ".libPaths(c(cfg$lib, cfg$paths))",
    "suppressPackageStartupMessages(library(ALSCL))",
    "dir <- file.path(cfg$folder, rawToChar(as.raw(c(0x64, 0x6f, 0x6e, 0x6e, 0xc3, 0xa9, 0x65, 0x73))))",
    "made <- dir.create(dir)",
    "p <- plot_recruitment(list(year = 2001:2010, report = list(Rec = 100 + 10 * sin(1:10))))",
    "save <- function(file, ...) if (!made) 'no folder' else",
    "  tryCatch({suppressWarnings(acl_save_plot(p, file, ...))",
    "    if (file.exists(file)) 'written' else 'not written, no error'}, error = function(e) conditionMessage(e))",
    "result <- c(isTRUE(l10n_info()[['UTF-8']]), save(file.path(dir, 'default.png')),",
    "  if (capabilities('png')) save(file.path(dir, 'grdevices.png'), device = grDevices::png) else 'no png device')",
    "writeLines(as.character(result), file.path(cfg$folder, 'result.txt'), useBytes = TRUE)"
  ), script)
  log <- file.path(folder, "save.log")
  status <- system2(file.path(R.home("bin"), "Rscript"), c("--vanilla", shQuote(script), shQuote(config)),
                    stdout = log, stderr = log, env = c("LANG=C", "LC_ALL=C"))
  expect_equal(status, 0L, info = paste(readLines(log, warn = FALSE), collapse = "\n"))
  result <- readLines(file.path(folder, "result.txt"), warn = FALSE)
  skip_if(identical(result[1L], "TRUE"), "the C locale uses UTF-8 here")
  skip_if(identical(result[2L], "no folder"), "a folder with a non-ASCII name cannot be made here")
  # Either the device writes the file, or the error names the file and the
  # cause; never a file name returned for a file that does not exist.
  expect_true(identical(result[2L], "written") ||
    (startsWith(result[2L], paste0("The figure was not written to ", folder, "/donn")) &&
     grepl("default.png. The R session does not use UTF-8 and the path has non-ASCII characters", result[2L],
           fixed = TRUE, useBytes = TRUE)), info = result[2L])
  # The device of grDevices that the message proposes writes the file.
  if (!identical(result[3L], "no png device")) expect_identical(result[3L], "written")
})

test_that("title_color = 'quantity' gives the title the line color under the classic style (refC2-10)", {
  local_classic_style()
  acl_theme_set(title_color = "quantity")
  expect_null(acl_theme("recruitment_color"))
  p <- plot_recruitment(theme254_rec())
  title <- ggplot2::calc_element("plot.title", ggplot2::complete_theme(p$theme))$colour
  expected <- ALSCL:::.acl_readable_color(acl_theme("line_color"))
  expect_identical(title, expected)
  expect_identical(p$layers[[1L]]$aes_params$colour, acl_theme("line_color"))
  expect_identical(ALSCL:::.acl_title_color("F"), expected)
  # Plots of no quantity keep a black title.
  expect_null(ALSCL:::.acl_title_color(NULL))
  # The default style keeps the color of the quantity.
  withr::local_options(list(acl.theme = NULL))
  acl_theme_set(title_color = "quantity")
  expect_identical(ALSCL:::.acl_title_color("stock"), ALSCL:::.acl_readable_color(acl_theme("stock_color")))
  expect_match(theme254_rd("acl_theme_set.Rd"),
               "the global color of that quantity, or line_color when that color is NULL (as under \"classic\")", fixed = TRUE)
  expect_match(theme254_rd("theme_acl.Rd"), "or line_color when the color of the quantity is NULL", fixed = TRUE)
})

test_that("labels at negative angles start at their tick and get room at the right (refC2-11)", {
  withr::local_options(list(acl.theme = NULL))
  just <- function(angle) {
    text <- ALSCL:::.acl_x_angle_theme(angle)$axis.text.x
    c(text$hjust, text$vjust)
  }
  expect_identical(just(45), c(1, 1))
  expect_identical(just(90), c(1, 0.5))
  expect_identical(just(-45), c(0, 1))
  expect_identical(just(-90), c(0, 0.5))
  expect_identical(theme_acl(x_angle = -45)[[3L]]$axis.text.x$hjust, 0)
  fit <- theme254_rec()
  # Labels at a positive angle end at their tick and need no room.
  acl_theme_set(x_angle = 45)
  expect_equal(theme254_right_margin(plot_recruitment(fit)), 5.5)
  # "2020" at -45 degrees reaches 4 characters of 6 points times cos(45)
  # beyond its tick, the last of the panel.
  acl_theme_set(x_angle = -45)
  reach <- 4 * 6 * cos(pi / 4) + 1
  expect_equal(theme254_right_margin(plot_recruitment(fit)), reach)
  expect_equal(theme254_right_margin(plot_recruitment(fit, x_breaks = c(2001, 2010, 2020))), reach)
  expect_identical(theme254_x_labels(plot_recruitment(fit, x_breaks = c(2001, 2010, 2020))),
                   c("2001", "2010", "2020"))
  # At -90 degrees a label is centred on its tick and reaches half a line.
  acl_theme_set(x_angle = -90)
  expect_equal(theme254_right_margin(plot_recruitment(fit)), 6)
  expect_match(theme254_rd("theme_acl.Rd"),
               "slanted labels end at their tick mark for positive angles and start at it for negative angles",
               fixed = TRUE)
})

test_that("a legend at the left or the right widens the recommended figure, not its panels (refC2-12)", {
  withr::local_options(list(acl.theme = NULL))
  d <- data.frame(x = rep(1:10, 2), y = c(1:10, 10:1), g = rep(c("first series", "second series"), each = 10))
  base <- ggplot2::ggplot(d, ggplot2::aes(x, y, colour = g)) + ggplot2::geom_line()
  at <- function(p, pos) p + ggplot2::theme(legend.position = pos)
  bottom <- acl_figure_size(at(base, "bottom"))
  expect_equal(bottom[["width"]], 8)
  for (pos in c("right", "left")) {
    side <- acl_figure_size(at(base, pos))
    expect_gt(side[["width"]], 9)
    expect_lt(abs(theme254_panel_width(at(base, pos), side[["width"]]) -
                  theme254_panel_width(at(base, "bottom"), bottom[["width"]])), 0.02)
  }
  # A legend that a patchwork collects at the right.
  pair <- function(pos) patchwork::wrap_plots(base, base) + patchwork::plot_layout(guides = "collect") &
    ggplot2::theme(legend.position = pos)
  wide <- acl_figure_size(pair("right"))
  narrow <- acl_figure_size(pair("bottom"))
  expect_equal(narrow[["width"]], 10)
  expect_gt(wide[["width"]], 11)
  expect_lt(abs(theme254_panel_width(pair("right"), wide[["width"]]) -
                theme254_panel_width(pair("bottom"), narrow[["width"]])), 0.02)
  # A width given is used as given.
  expect_equal(acl_figure_size(at(base, "right"), width = 8)[["width"]], 8)
  expect_match(theme254_rd("acl_figure_size.Rd"),
               "A legend at the left or the right of the panels widens the figure by its own width", fixed = TRUE)

  # The residual comparison of the finding: the year labels keep their room.
  skip_on_cran()
  fits <- theme254_fits()
  # The ACL fit twice under two names: the ALSCL fixture is fitted to other
  # survey data.
  cres <- function(pos) suppressMessages(plot_compare_residuals(fits$acl, fits$acl, fits$catl, model1_name = "first",
                                                                model2_name = "second", legend_pos = pos))
  right <- acl_figure_size(cres("right"))
  below <- acl_figure_size(cres("bottom"))
  expect_equal(below[["width"]], 10)
  expect_gt(right[["width"]], 10.5)
  expect_lt(right[["height"]], below[["height"]] + 0.3)
  expect_lt(abs(theme254_panel_width(cres("right"), right[["width"]]) -
                theme254_panel_width(cres("bottom"), below[["width"]])), 0.02)
})

test_that("the examples of theme_acl() and acl_theme() follow the figure rules (refC2-13, refC2-14)", {
  withr::local_options(list(acl.theme = NULL))
  example <- theme254_rd("theme_acl.Rd")
  expect_match(example, "ggplot2::scale_x_continuous(breaks = c(2001, 2004, 2007, 2010))", fixed = TRUE)
  expect_match(example, "ggplot2::expand_limits(y = 0)", fixed = TRUE)
  d <- data.frame(year = 2001:2010, value = c(3, 5, 4, 6, 8, 7, 9, 8, 10, 11))
  p <- ggplot2::ggplot(d, ggplot2::aes(year, value)) +
    ggplot2::geom_line(color = acl_palette(role = "primary")) +
    ggplot2::scale_x_continuous(breaks = c(2001, 2004, 2007, 2010)) +
    ggplot2::expand_limits(y = 0) +
    ggplot2::labs(title = "My series") +
    theme_acl()
  labels <- theme254_x_labels(p)
  expect_identical(labels[c(1L, length(labels))], c("2001", "2010"))
  expect_lte(ggplot2::ggplot_build(p)$layout$panel_params[[1L]]$y.range[1L], 0)
  expect_match(theme254_rd("acl_theme.Rd"),
               "ggplot2::theme(legend.position = \"top\", legend.direction = \"horizontal\")", fixed = TRUE)
})

test_that("palettes of continuous colors accept unique abbreviations and stop on other names (refC2-16)", {
  withr::local_options(list(acl.theme = NULL))
  scale_colors <- function(scale) scale$palette(c(0, 0.5, 1))
  ours <- function(palette) scale_colors(ALSCL:::.acl_fill_continuous(palette))
  viridis <- function(option) scale_colors(ggplot2::scale_fill_viridis_c(option = option))
  expect_identical(ours("lan"), ours("lancet"))
  expect_identical(ours("np"), ours("npg"))
  expect_identical(ours("mag"), viridis("magma"))
  expect_identical(ours("MAGMA"), viridis("magma"))
  expect_identical(ours("tur"), viridis("turbo"))
  expect_identical(ours("d"), viridis("D"))
  expect_identical(ours("H"), viridis("H"))
  accepted <- paste0("palette must be one of \"default\", \"npg\", \"aaas\", \"nejm\", \"lancet\", \"jama\", ",
                     "\"magma\", \"inferno\", \"plasma\", \"viridis\", \"cividis\", \"rocket\", \"mako\", \"turbo\", ",
                     "\"A\", \"B\", \"C\", \"D\", \"E\", \"F\", \"G\", \"H\" in any letter case, not ")
  expect_error(ALSCL:::.acl_fill_continuous("zzz"), paste0(accepted, "\"zzz\"."), fixed = TRUE)
  # "ma" may be magma or mako, "n" npg or nejm.
  expect_error(ALSCL:::.acl_fill_continuous("ma"), paste0(accepted, "\"ma\"."), fixed = TRUE)
  expect_error(ALSCL:::.acl_fill_continuous("n"), paste0(accepted, "\"n\"."), fixed = TRUE)
  skip_on_cran()
  fits <- theme254_fits()
  expect_no_error(suppressMessages(plot_compare_F(fits$acl, fits$alscl, palette = "lan")))
  expect_error(suppressMessages(plot_compare_F(fits$acl, fits$alscl, palette = "zzz")), paste0(accepted, "\"zzz\"."),
               fixed = TRUE)
})

test_that("plot_deviance() draws points of the default size smaller in dense facets (refC1-9, refC1-4)", {
  withr::local_options(list(acl.theme = NULL))
  set.seed(1)
  deviations <- function(groups, years = 2001:2010) list(model_type = "ACL", year = years, age = seq_len(groups),
    report = list(F = matrix(0.1, groups, length(years)),
                  dev_log_F = matrix(stats::rnorm(groups * length(years), 0, 0.2), groups),
                  dev_log_R = stats::rnorm(length(years), 0, 0.3)))
  sizes <- function(p) unname(vapply(Filter(function(layer) inherits(layer$geom, "GeomPoint"), p$layers),
                                     function(layer) as.numeric(layer$aes_params$size), numeric(1)))
  widths <- function(p) unname(vapply(Filter(function(layer) inherits(layer$geom, "GeomLine"), p$layers),
                                      function(layer) as.numeric(layer$aes_params$linewidth), numeric(1)))
  expect_equal(sizes(plot_deviance(deviations(15), type = "R")), 2.5)
  expect_equal(sizes(plot_deviance(deviations(4), type = "F")), 2.5)
  expect_equal(sizes(plot_deviance(deviations(6), type = "F")), 2.5 * 2 / 3)
  expect_equal(sizes(plot_deviance(deviations(15), type = "F")), 1.25)
  # Fitted and predicted segments have the same width.
  expect_equal(widths(plot_deviance(deviations(15), type = "F")), c(0.5, 0.5))
  # A size given in the call or set in the theme is used as given.
  expect_equal(sizes(plot_deviance(deviations(15), type = "F", point_size = 2)), 2)
  acl_theme_set(point_size = 3)
  expect_equal(sizes(plot_deviance(deviations(15), type = "F")), 3)
  # The classic style has the same default point size.
  options(acl.theme = NULL)
  acl_theme_set(style = "classic")
  expect_equal(sizes(plot_deviance(deviations(15), type = "F")), 1.25)
  text <- theme254_rd("plot_deviance.Rd")
  expect_match(text, "Fill color of the points, used by shapes 21 to 25 (the outline is black). Default is \"white\".",
               fixed = TRUE)
  expect_match(text, "While that setting keeps its default value, facets of more than four panels draw smaller points.",
               fixed = TRUE)
  expect_match(theme254_rd("acl_theme_set.Rd"), "plot_deviance() draws its points, like its lines, at two thirds of it",
               fixed = TRUE)
})

test_that("the help of plot_recruitment(), plot_length_at_age() and plot_residuals() says what the code does (refC1-5, refC1-6, refC1-12)", {
  expect_match(theme254_rd("plot_recruitment.Rd"),
               "any list whose report element holds the recruitment Rec and whose year element holds the time steps.",
               fixed = TRUE)
  expect_match(theme254_rd("plot_length_at_age.Rd"),
               "Name of the observed points, in the legend with \\code{facet_by = \"age\"} and in the caption with \\code{facet_by = \"none\"}.",
               fixed = TRUE)
  arguments <- theme254_rd_section("plot_residuals.Rd", "\\arguments")
  details <- theme254_rd_section("plot_residuals.Rd", "\\details")
  expect_match(arguments, "Numeric greater than 0 and at most 1. Span of the loess trend", fixed = TRUE)
  expect_match(arguments, "The span covers at least five observations. Default is 0.4.", fixed = TRUE)
  expect_false(grepl("Within each facet", arguments, fixed = TRUE))
  expect_match(details, "Within each facet, missing observations break the residual line and trend.", fixed = TRUE)
  expect_match(details, "longer runs use loess with at least five neighbors.", fixed = TRUE)
})

test_that("plot_natural_mortality() checks facet_scales for every form of M (refC1-7)", {
  skip_on_cran()
  withr::local_options(list(acl.theme = NULL))
  fit <- theme254_fits()$acl
  expect_error(plot_natural_mortality(fit, facet_scales = "bogus"),
               "facet_scales must be one of \"fixed\", \"free_x\", \"free_y\", \"free\" in any letter case, not \"bogus\".",
               fixed = TRUE)
  expect_s3_class(plot_natural_mortality(fit, facet_scales = "FREE_Y"), "ggplot")
  expect_match(theme254_rd("plot_natural_mortality.Rd"),
               "Facet scales of the panels of M by age class and time step", fixed = TRUE)
})

test_that("plot_pla() labels one monthly age class in every k, and the first and the last (refC1-2)", {
  withr::local_options(list(acl.theme = NULL))
  set.seed(1)
  monthly <- function(n, lengths = 20L) {
    pla <- matrix(stats::runif(lengths * n), lengths, n)
    list(model_type = "ACL", age = seq_len(n) / 12, report = list(pla = sweep(pla, 2L, colSums(pla), "/")),
         len_label = paste0(seq(10, by = 2, length.out = lengths), "-", seq(12, by = 2, length.out = lengths)))
  }
  positions <- function(p) match(theme254_x_labels(p), sub("^Age ", "", levels(p$data$variable)))
  for (case in list(c(24, 2), c(36, 3), c(60, 4))) {
    p <- plot_pla(monthly(case[1L]))
    at <- positions(p)
    expect_identical(range(at), c(1L, as.integer(case[1L])))
    steps <- diff(at)
    expect_true(all(steps[-length(steps)] == case[2L]))
    expect_true(steps[length(steps)] >= case[2L] && steps[length(steps)] < 2 * case[2L])
  }
  expect_identical(positions(plot_pla(monthly(15))), 1:15)
  # The label of the last age class, "5.00+", reaches beyond the panel of 60
  # narrow columns, and the right plot margin holds it.
  expect_gt(theme254_right_margin(plot_pla(monthly(60))), 5.5)
  expect_equal(theme254_right_margin(plot_pla(monthly(15))), 5.5)
  # Results without age metadata are labelled with the positions as drawn.
  legacy <- monthly(24)
  legacy$age <- NULL
  legacy$model_type <- NULL
  expect_identical(theme254_x_labels(plot_pla(legacy)), paste("Age bin", c(1, 4, 7, 10, 13, 16, 19, 24)))
  expect_match(theme254_rd("plot_pla.Rd"),
               "one age class in every k is labelled, k being the smallest step at which the labels fit (2 for 24 monthly age classes, 3 for 36, 4 for 60), and the first and the last age class are always labelled.",
               fixed = TRUE)
})

test_that("the growth curve of an ACL fit labels the first and the last age (refC1-8)", {
  withr::local_options(list(acl.theme = NULL))
  fit <- list(model_type = "ACL", age = 1:15, report = list(Linf = 60, vbk = 0.2, t0 = -0.5))
  labels <- theme254_x_labels(plot_VB(fit))
  expect_identical(labels[c(1L, length(labels))], c("1", "15+"))
  labels <- theme254_x_labels(plot_VB(fit, age_range = c(1, 25)))
  expect_identical(labels[c(1L, length(labels))], c("1", "25"))
})
