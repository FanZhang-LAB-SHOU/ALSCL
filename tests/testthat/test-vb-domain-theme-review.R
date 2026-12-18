vb_domain_fixture <- function(model = "ACL", fixed = FALSE) {
  keys <- c("log_Linf", "log_vbk", if (model == "ACL") "t0" else "log_t0")
  covariance <- diag(c(.001, .002, .0005))
  dimnames(covariance) <- list(keys, keys)
  if (fixed) covariance <- matrix(.01, 1, 1, dimnames = list("log_N0", "log_N0"))
  # Shifting rec.age and t0 together preserves every fitted age-minus-t0 distance.
  list(model_type = model, age = seq(3, 17, by = if (model == "ACL") 1 else .25),
    report = list(Linf = 60, vbk = .2, t0 = 2 + 1 / 60),
    vcov = covariance, pdHess = TRUE)
}

test_that("default growth ages follow the fit without invalid negative-length intervals", {
  old <- options(acl.theme = NULL); on.exit(options(old), add = TRUE)
  # The von Bertalanffy curve of an ACL fit. In ALSCL, Linf, k and t0 are not
  # the parameters of a curve of mean length at age: see the next test.
  for (fixed in c(FALSE, TRUE)) {
    fit <- vb_domain_fixture("ACL", fixed)
    for (se in c(FALSE, TRUE)) {
      # With Linf, k and t0 all fixed the curve has no interval: a band of
      # zero width would suggest one.
      if (se && fixed) expect_warning(p <- plot_VB(fit, se = se), "at least one estimated growth parameter") else
        p <- plot_VB(fit, se = se)
      expect_equal(range(p$data$age), range(fit$age))
      expected <- fit$report$Linf * (1 - exp(-fit$report$vbk * (p$data$age - fit$report$t0)))
      expect_equal(p$data$length, expected)
      expect_true(all(p$data$length >= 0))
      if (se && !fixed) {
        expect_true(all(p$data$lower <= p$data$length))
        expect_true(all(p$data$upper >= p$data$length))
        expect_true(all(p$data$lower <= p$data$upper))
      }
      if (se && fixed) {
        expect_null(p$data$lower)
        expect_null(p$data$upper)
      }
      expect_s3_class(ggplot2::ggplot_build(p), "ggplot_built")
    }
  }
})

test_that("an ALSCL fit shows mean length at age from its numbers, with the parameter curve as an option", {
  old <- options(acl.theme = NULL); on.exit(options(old), add = TRUE)
  layer_of <- function(p, geom) which(vapply(p$layers, function(z) inherits(z$geom, geom), logical(1)))
  for (fixed in c(FALSE, TRUE)) {
    fit <- growth_plot_fixture(vb_domain_fixture("ALSCL", fixed))
    p <- plot_VB(fit)
    expect_equal(p$data$age, fit$age)
    expect_equal(p$data$length, ALSCL:::.acl_mean_length_at_age(fit, "population")$mean_length)
    expect_identical(p$labels$title, "Mean length at age")
    expect_length(layer_of(p, "GeomText"), 0L)
    expect_length(layer_of(p, "GeomLine"), 1L)
    # No standard error exists for these values: the request is reported.
    expect_warning(q <- plot_VB(fit, se = TRUE), "no standard error for mean length at age")
    expect_length(layer_of(q, "GeomRibbon"), 0L)
    expect_equal(q$data, p$data)
    # The curve computed from Linf, k and t0 as a reference line with its interval.
    for (kind in c("ribbon", "errorbar")) {
      # With Linf, k and t0 all fixed the curve has no interval.
      if (fixed) expect_warning(r <- plot_VB(fit, parameter_curve = TRUE, se = TRUE, se_type = kind),
                                "at least one estimated growth parameter") else
        expect_no_warning(r <- plot_VB(fit, parameter_curve = TRUE, se = TRUE, se_type = kind))
      lines <- layer_of(r, "GeomLine")
      expect_length(lines, 2L)
      curve <- r$layers[[lines[2L]]]$data
      expect_equal(range(curve$age), range(fit$age))
      expect_equal(curve$length,
                   fit$report$Linf * (1 - exp(-fit$report$vbk * (curve$age - fit$report$t0))))
      if (fixed) {
        expect_null(curve$lower)
        expect_length(c(layer_of(r, "GeomRibbon"), layer_of(r, "GeomErrorbar")), 0L)
      } else {
        expect_true(all(curve$lower <= curve$length & curve$upper >= curve$length))
        expect_length(layer_of(r, if (kind == "ribbon") "GeomRibbon" else "GeomErrorbar"), 1L)
      }
      expect_match(ggplot2::ggplot_build(r)$data[[layer_of(r, "GeomText")]]$label, "Curve from the growth parameters")
      expect_match(r$labels$caption, "mean length at age in the first time step")
      expect_equal(r$data, p$data)
    }
  }
  # A result without numbers at length and age in each time step has no such figure.
  expect_error(plot_VB(vb_domain_fixture("ALSCL")), "model_result must contain finite, increasing year metadata")
})

test_that("growth ranges retain valid explicit endpoints and reject pre-t0 extrapolation", {
  fit <- vb_domain_fixture()
  for (se in c(FALSE, TRUE)) {
    expect_error(plot_VB(fit, age_range = c(1, 25), se = se), "start at or after t0")
    for (bounds in list(c(fit$report$t0, 3), c(3.01, 3.04), c(3.13, 8.37), c(20, 25))) {
      p <- plot_VB(fit, age_range = bounds, se = se)
      expect_equal(range(p$data$age), bounds)
      expect_gte(nrow(p$data), 2L)
      expect_true(all(diff(p$data$age) > 0))
      expect_true(all(p$data$length >= 0))
      if (se) expect_true(all(p$data$lower <= p$data$upper))
    }
  }
  p <- plot_VB(fit, age_range = c(fit$report$t0, 3), se = TRUE)
  expect_equal(p$data$length[1], 0)
  expect_equal(p$data$lower[1], 0)
  expect_gte(p$data$upper[1], 0)
  for (bad in list(c(3, 3), c(4, 3), numeric(), 3, c(3, 4, 5), c(NA, 5), c(3, Inf), "3"))
    expect_error(plot_VB(fit, age_range = bad), "finite increasing pair")
  for (bad in list(NA, 1, c(TRUE, FALSE), "TRUE"))
    expect_error(plot_VB(fit, se = bad), "se must be TRUE or FALSE")
  expect_error(plot_VB(fit, se_type = "band"), "se_type must be one of")
})

test_that("automatic ranges have a safe documented fallback and validate age metadata", {
  fit <- vb_domain_fixture()
  fit$report$t0 <- -.1
  fit$age <- NULL
  expect_equal(range(plot_VB(fit)$data$age), c(1, 25))
  fit$report$t0 <- 2.5
  p <- plot_VB(fit, se = TRUE)
  expect_equal(range(p$data$age), c(2.5, 25))
  expect_true(all(p$data$lower <= p$data$upper))
  fit$age <- c(1, 2, 3, 4)
  expect_equal(range(plot_VB(fit)$data$age), c(2.5, 4))
  fit$age <- c(1, 2)
  expect_error(plot_VB(fit), "positive span")
  fit$age <- c(3, NA)
  expect_error(plot_VB(fit), "finite numeric ages")
  expect_no_error(plot_VB(fit, age_range = c(3, 5)))
})

test_that("growth annotations and axis labels respect global and per-call styles in every mode", {
  old <- options(acl.theme = NULL); on.exit(options(old), add = TRUE)
  fit <- vb_domain_fixture()
  acl_theme_set(font_family = "mono", ylab = list(growth = "Length (cm)"))
  for (kind in c("plain", "ribbon", "errorbar")) {
    args <- list(model_result = fit, se = kind != "plain", text_size = 4.1, text_color = "orange")
    if (kind != "plain") args$se_type <- kind
    p <- do.call(plot_VB, args)
    b <- ggplot2::ggplot_build(p)
    text_layer <- which(vapply(p$layers, function(z) inherits(z$geom, "GeomText"), logical(1)))
    expect_length(text_layer, 1L)
    expect_equal(b$data[[text_layer]]$family, "mono")
    expect_equal(b$data[[text_layer]]$size, 4.1)
    expect_equal(b$data[[text_layer]]$colour, "orange")
    expect_match(b$data[[text_layer]]$label, "Asymptotic length (Linf) = 60", fixed = TRUE)
    expect_equal(p$labels$y, "Length (cm)")
    expect_style_grid(b$plot$theme)
    args$font_family <- "serif"; args$ylab <- "Body length"
    p <- do.call(plot_VB, args)
    b <- ggplot2::ggplot_build(p)
    expect_equal(b$data[[text_layer]]$family, "serif")
    expect_equal(p$labels$y, "Body length")
  }
  fit$vcov <- NULL
  expect_warning(p <- plot_VB(fit, se = TRUE, font_family = "serif", text_color = "purple"),
                 "no interval is drawn")
  b <- ggplot2::ggplot_build(p)
  expect_equal(b$data[[2]]$family, "serif")
  expect_equal(b$data[[2]]$colour, "purple")
  expect_equal(p$labels$y, "Length (cm)")
})
