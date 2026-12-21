# Small reports isolate the calendar and prediction rules from fitting.
plot_fit_256 <- function(step = 1, n = 5L, start = 2000, observed = n) {
  years <- start + (seq_len(n) - 1) * step
  survey <- matrix(10, 3L, n)
  survey[, seq_len(n) > observed] <- NA_real_
  report <- list(SSB = seq_len(n) + 10, CN = seq_len(n), CB = seq_len(n) / 2,
                 Rec = seq_len(n) + 1, F = matrix(seq_len(4L * n) / 100, 4L, n))
  blocks <- lapply(report, function(x) cbind(Estimate = as.numeric(x), "Std. Error" = 0.1))
  se <- do.call(rbind, blocks)
  rownames(se) <- rep(names(blocks), vapply(blocks, nrow, integer(1)))
  report[["NA"]] <- matrix(seq_len(4L * n), 4L, n)
  list(year = years, age = (1:4) * step, growth_step = step, model_type = "ACL",
       len_mid = c(10, 20, 30), observations = survey, report = report, est_std = se)
}

test_that("F requires matching periods and catch and recruitment retain their own periods", {
  withr::local_options(list(acl.theme = NULL))
  a <- plot_fit_256()
  b <- plot_fit_256(0.25)
  for (fun in list(plot_compare_F, plot_compare_F_ts)) {
    expect_error(fun(a, b), "same time step.*1 year.*0.25 years")
    expect_error(fun(b, a), "same time step.*0.25 years.*1 year")
  }
  cmp <- plot_compare_ts(a, b, c("catch", "CB", "R"), se = TRUE,
                         model1_name = "A", model2_name = "B")
  text <- gsub("\n", " ", cmp$labels$caption)
  expect_match(text, "Catch in numbers, catch in weight and recruitment")
  expect_match(text, "per year for A and per quarter for B")
  expect_equal(cmp$data$Value, unlist(lapply(c("CN", "CB", "Rec"), function(code)
    c(a$report[[code]], b$report[[code]]))))
  expect_null(plot_compare_ts(a, b, "SSB")$labels$caption)
  expect_style_grid(ggplot2::ggplot_build(cmp)$plot$theme)
})

test_that("the F heat map outlines exactly the predicted periods of each fit", {
  withr::local_options(list(acl.theme = NULL))
  for (step in c(1, 0.25)) {
    a <- plot_fit_256(step, observed = 3)
    b <- plot_fit_256(step, observed = 1)
    heat <- plot_compare_F(a, b)
    expect_identical(heat$data$extrapolated, rep(c(FALSE, FALSE, rep(TRUE, 8L)), each = 4L))
    expect_match(heat$labels$caption, "predicted fishing mortality")
    built <- ggplot2::ggplot_build(heat)
    border <- Filter(function(d) all(d$linetype == "dashed") && length(d$linetype) > 0L, built$data)
    expect_length(border, 1L)
    expect_equal(border[[1L]]$xmin, c(a$year[3L], b$year[1L]) - step / 2)
    expect_equal(border[[1L]]$xmax, rep(a$year[5L] + step / 2, 2L))
    expect_style_grid(built$plot$theme, heat_map = TRUE)
  }
})

test_that("rounded monthly labels align in both orders including the last period", {
  withr::local_options(list(acl.theme = NULL))
  jan <- plot_fit_256(1 / 12, 12L)
  feb <- plot_fit_256(1 / 12, 12L, start = 2000.083)
  months <- 2000 + (0:12) / 12
  for (pair in list(list(jan, feb), list(feb, jan))) {
    a <- pair[[1L]]
    b <- pair[[2L]]
    series <- plot_compare_ts(a, b, "SSB", se = TRUE)
    heat <- plot_compare_F(a, b)
    for (p in list(series, heat, plot_compare_F_ts(a, b))) {
      expect_equal(sort(unique(p$data$Year)), months, tolerance = 1e-12)
      x <- ggplot2::ggplot_build(p)$layout$panel_params[[1L]]$x
      expect_identical(x$get_labels()[c(1L, length(x$breaks))], c("2000.00", "2001.00"))
      expect_lte(length(x$breaks), 13L)
      expect_true(all(round((x$breaks - 2000) * 12, 6L) %in% 0:12))
    }
    expect_equal(series$layers[[2L]]$data$Year, series$data$Year, tolerance = 1e-12)
    tiles <- ggplot2::ggplot_build(heat)$data[[1L]]
    expect_equal(tiles$xmax - tiles$xmin, rep(1 / 12, nrow(tiles)))
    expect_equal(sum(heat$data$extrapolated), 8)
    shared <- plot_compare_F_ts(a, b, basis = "age")
    expect_equal(sort(unique(shared$data$Year)), months[2:12], tolerance = 1e-12)
  }
})

test_that("maturity curves keep distinct legend colors through SSB predictions", {
  withr::local_options(list(acl.theme = NULL))
  grDevices::pdf(NULL)
  on.exit(grDevices::dev.off(), add = TRUE)
  fit <- plot_fit_256(observed = 1L)
  for (style in c("default", "classic")) {
    acl_theme_set(style = style)
    p <- plot_SSB(fit, maturity_at_age = rep(0.65, 4), weight_at_age = rep(1, 4),
                  line_color = "#eb5c24", se = TRUE)
    expect_silent(ggplot2::ggplotGrob(p))
    built <- ggplot2::ggplot_build(p)
    expect_style_grid(built$plot$theme)
    keys <- ggplot2::get_guide_data(p, "colour")
    expect_identical(as.character(keys$.label), c("Maturity at length (model)", "Maturity at age"))
    expect_length(unique(keys$colour), 2L)
    dotted <- Filter(function(d) identical(unique(d$linetype), "dotted"), built$data)
    expect_length(dotted, 2L)
    expect_setequal(vapply(dotted, function(d) d$colour[1L], character(1)), keys$colour)
    points <- do.call(rbind, Filter(function(d) !is.null(d$shape), built$data))
    expect_equal(sum(points$shape == 21), 8L)
    expect_setequal(points$colour[points$shape == 21], keys$colour)
    expect_equal(points$x[points$shape != 21], rep(2000, 2L))
  }
})

test_that("a lone F estimate before predictions is a filled point in each panel", {
  withr::local_options(list(acl.theme = NULL))
  grDevices::pdf(NULL)
  on.exit(grDevices::dev.off(), add = TRUE)
  fit <- plot_fit_256(n = 2L)
  for (p in list(plot_fishing_mortality(fit), plot_compare_F_ts(fit, fit))) {
    expect_silent(ggplot2::ggplotGrob(p))
    built <- ggplot2::ggplot_build(p)
    expect_style_grid(built$plot$theme)
    points <- do.call(rbind, Filter(function(d) !is.null(d$shape), built$data))
    n <- if (is.null(p$data$Model)) 4L else 2L
    expect_equal(points$x[points$shape != 21], rep(2000, n))
    expect_equal(points$x[points$shape == 21], rep(2001, n))
  }
  # Only one shared year, with later data in both fits. Neither estimate
  # is a prediction, so no splitting of the layers takes place.
  other <- fit
  other$year[2L] <- 2002
  p <- plot_compare_F_ts(fit, other, basis = "age")
  expect_silent(ggplot2::ggplotGrob(p))
  expect_equal(ggplot2::ggplot_build(p)$data[[2L]]$x, rep(2000, 2))
})

test_that("alternate survey catchability curves keep every period inside the export", {
  withr::local_options(list(acl.theme = NULL))
  grDevices::pdf(NULL)
  on.exit(grDevices::dev.off(), add = TRUE)
  for (n in c(20L, 60L)) {
    fit <- plot_fit_256(n = n)
    fit$recipe$args$survey_q <- outer(c(.2, .5, .8), rep(c(.75, 1), n / 2))
    p <- plot_survey_catchability(fit)
    labels <- ggplot2::get_guide_data(p, "colour")$.label
    expect_identical(gsub("\n", " ", labels), levels(p$data$Curve))
    if (n == 60L) expect_true(all(grepl("\n", labels)))
    size <- acl_figure_size(p)
    gt <- ggplot2::ggplotGrob(p)
    guide <- gt$grobs[[match("guide-box-bottom", gt$layout$name)]]
    expect_lt(grid::convertWidth(sum(guide$widths), "in", valueOnly = TRUE), size[["width"]])
    expect_style_grid(ggplot2::ggplot_build(p)$plot$theme)
  }
})
