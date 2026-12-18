plot_workflow_fixture <- function() {
  F <- matrix(c(.1, .2, .4, .3, .5, .8), 3L, 2L)
  list(model_type = "ALSCL", year = c(2001, 2002),
       len_mid = c(7.5, 15, 45), len_label = c("5-10", "10-20", "20-70"),
       report = list(FL = F),
       est_std = matrix(c(as.numeric(F), seq_len(6L) / 100), 6L, 2L,
                        dimnames = list(rep("FL", 6L), c("Estimate", "Std. Error"))))
}

test_that("comparison plots use the diagnostic observation mask and metrics", {
  observed <- matrix(c(10, NA, 0, 20, 30, 40), 3L, 2L)
  data <- data.frame(LengthBin = c("5-10", "10-20", "20-70"), observed)
  predicted <- matrix(c(8, 999, 999, 22, 27, 44), 3L, 2L)
  model <- list(report = list(Elog_index = log(predicted)),
                opt = list(par = c(a = 1, b = 2), objective = 10))
  expected <- diagnostic_metrics(data, model)
  display_names <- c(RMSE = "RMSE", MAE = "MAE", Rsquared = "R2",
                     MAPE = "MAPE", AIC = "AIC", BIC = "BIC")
  panels <- list(error = c("RMSE", "MAE"), R2 = "Rsquared", MAPE = "MAPE",
                 IC = c("AIC", "BIC"), npar = character())
  for (panel_name in names(panels)) {
    p <- plot_compare_metrics(model, model, data, metrics = panel_name,
                               model1_name = "Original", model2_name = "Shared F")
    panel <- if (inherits(p, "patchwork")) p[[1L]] else p
    plot_data <- panel$data
    expect_setequal(unique(plot_data$Model), c("Original", "Shared F"))
    expect_true(all(is.finite(plot_data$Metric_Value)))
    for (metric in panels[[panel_name]]) {
      expect_equal(plot_data$Metric_Value[plot_data$Metric_Name == display_names[[metric]]],
                   rep(expected$Value[expected$Metric == metric], 2L))
    }
    if (panel_name == "IC") {
      expect_equal(plot_data$Metric_Value[plot_data$Metric_Name == "NLL"], c(10, 10))
    }
    if (panel_name == "npar") {
      expect_equal(plot_data$Metric_Value, c(2, 2))
    }
  }
  expect_error(plot_compare_metrics(model, model, data[1:2, ]),
               "Model 1 does not match data.CatL: prediction dimensions")
  model$report$Elog_index[1L, 1L] <- Inf
  expect_error(plot_compare_metrics(model, model, data),
               "Model 1 does not match data.CatL: nonfinite predictions")
})

# The drawn F lines: the estimated and the predicted part (2.5.4) of each line
# together, without the point that both parts share, by panel and x.
plot_workflow_lines <- function(p) {
  built <- ggplot2::ggplot_build(p)
  index <- which(vapply(p$layers, function(l) inherits(l$geom, "GeomLine"), logical(1)))
  lines <- unique(do.call(rbind, lapply(built$data[index], `[`, c("PANEL", "x", "y"))))
  lines[order(lines$PANEL, lines$x), , drop = FALSE]
}
plot_workflow_layer <- function(p, geom) {
  ggplot2::ggplot_build(p)$data[[which(vapply(p$layers, function(l) inherits(l$geom, geom), logical(1)))[1L]]]
}

test_that("length fishing-mortality plots use actual midpoints and facet by year", {
  model <- plot_workflow_fixture()
  out <- plot_fishing_mortality(model, type = "length", return_data = TRUE)
  expect_equal(out$data$Length, rep(model$len_mid, 2L))
  expect_equal(out$data$Year, rep(model$year, each = 3L))
  expect_equal(out$data$F, as.numeric(model$report$FL))
  built <- ggplot2::ggplot_build(out$plot)
  expect_equal(as.character(built$layout$layout$Period), ALSCL:::.acl_time_labels(model$year))
  expect_equal(plot_workflow_lines(out$plot)$x, rep(model$len_mid, 2L))
  expect_equal(plot_workflow_lines(out$plot)$y, as.numeric(model$report$FL))
  expect_equal(out$plot$labels$x, "Length")

  for (se_type in c("ribbon", "errorbar")) {
    out <- plot_fishing_mortality(model, type = "length", se = TRUE,
                                  se_type = se_type, return_data = TRUE)
    expect_equal(out$data$Length, rep(model$len_mid, 2L))
    expect_equal(out$data$estimate, as.numeric(model$report$FL))
    # The default interval is lognormal: exp(log(estimate) +/- 1.96 SE / estimate).
    cv <- model$est_std[, "Std. Error"] / model$est_std[, "Estimate"]
    expect_equal(out$data$lower, model$est_std[, "Estimate"] * exp(-1.96 * cv), ignore_attr = TRUE)
    expect_equal(out$data$upper, model$est_std[, "Estimate"] * exp(1.96 * cv), ignore_attr = TRUE)
    built <- ggplot2::ggplot_build(out$plot)
    expect_equal(as.character(built$layout$layout$Period), ALSCL:::.acl_time_labels(model$year))
    interval <- plot_workflow_layer(out$plot, if (se_type == "ribbon") "GeomRibbon" else "GeomErrorbar")
    expect_equal(interval$x, rep(model$len_mid, 2L))
    expect_equal(interval$ymin, out$data$lower)
    expect_equal(interval$ymax, out$data$upper)
  }
})

test_that("year fishing-mortality plots preserve time axes and length facets", {
  model <- plot_workflow_fixture()
  for (se in c(FALSE, TRUE)) {
    out <- plot_fishing_mortality(model, type = "year", se = se, return_data = TRUE)
    built <- ggplot2::ggplot_build(out$plot)
    expect_equal(length(unique(built$layout$layout$Group)), 3L)
    expect_equal(plot_workflow_lines(out$plot)$x, rep(model$year, 3L))
    expect_equal(plot_workflow_lines(out$plot)$y, as.numeric(t(model$report$FL)))
    expect_equal(out$plot$labels$x, "Year")
  }
})

test_that("length plots reject incomplete outputs and identify the legacy ACL alias", {
  model <- plot_workflow_fixture()
  for (midpoints in list(NULL, matrix(model$len_mid))) {
    model$len_mid <- midpoints
    expect_error(plot_fishing_mortality(model, type = "length"),
                 paste("model_result$len_mid must give a finite midpoint for each of the 3 length bins to draw F",
                       "against length (type = \"length\"); use the len_mid that run_alscl() stored in the fit."),
                 fixed = TRUE)
  }
  model <- plot_workflow_fixture()
  ss <- model$est_std
  for (incomplete in list(NULL, ss[-1L, , drop = FALSE], ss[, "Estimate", drop = FALSE])) {
    model$est_std <- incomplete
    expect_error(plot_fishing_mortality(model, type = "length", se = TRUE),
                 "Standard errors for 'FL' are unavailable or incomplete in this model output. Use se = FALSE to draw estimates only.",
                 fixed = TRUE)
  }
  model$report$F <- model$report$FL
  model$report$FL <- NULL
  expect_warning(out <- plot_fishing_mortality(model, type = "length", return_data = TRUE),
                 "ACL has no length-specific F")
  expected <- plot_fishing_mortality(model, type = "age", return_data = TRUE)
  expect_equal(out$data, expected$data)
  expect_equal(out$plot$labels$x, "Age bin")
})
