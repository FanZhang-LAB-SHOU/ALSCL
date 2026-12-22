test_that("the last positive survey observation sets the retrospective end for both models", {
  for (model in c("ACL", "ALSCL")) {
    fixture <- fit_fixture(model)
    fit <- fixture$result
    retro <- if (model == "ACL") retro_acl else retro_alscl
    args <- c(fixture$input, list(parameters = fixture$parameters, map = fixture$map))
    args$data.CatL[["2004"]] <- NA_real_
    args$data.CatL[1L, "2003"] <- 0
    args$M <- matrix(args$M, args$nage, 5)
    args$survey_q <- matrix(survey_catchability(fit$len_mid, L50 = 20, L95 = 30),
                            nrow(args$data.CatL), 5)
    args$sel_L50 <- args$sel_L95 <- NULL
    args$map$dev_log_R <- factor(seq_len(5))
    args$map$dev_log_F <- factor(seq_len(5))
    expect_warning(out <- retro(args, nyear = 2, F_structure = "year", silent = TRUE),
                   "Excluding 1 trailing time step")
    expect_identical(out$retro_end, "last_observed")
    expect_equal(out$last_observed, 2003)
    expect_equal(out$trailing_steps_removed, 1)
    expect_equal(out$fit_diagnostics$last_observed, 2003:2001)
    expect_equal(out$fit_diagnostics$positive_removed, c(0, 8, 9))
    expect_equal(out$fit_diagnostics$positive_removed_total, c(0, 8, 17))
    expect_true(all(out$rho_by_peel$Valid))
    expect_match(plot_retro(out)$labels$caption, "2003.*excluded")

    # Independent manual trim of tables, covariates and both process maps.
    for (name in c("data.CatL", "data.wgt", "data.mat", "M", "survey_q"))
      args[[name]] <- args[[name]][, -ncol(args[[name]]), drop = FALSE]
    args$map$dev_log_R <- args$map$dev_log_F <- factor(seq_len(4))
    manual <- retro(args, nyear = 2, F_structure = "year", silent = TRUE)
    expect_equal(out$rho_by_peel, manual$rho_by_peel, tolerance = 1e-10)
    expect_equal(out$results, manual$results, tolerance = 1e-10)
  }
})

test_that("deviation plots mark prediction periods and retain values and intervals", {
  withr::local_options(list(acl.theme = NULL))
  for (model in c("ACL", "ALSCL")) {
    f <- fit_fixture(model)$result
    f$observations[, 4:5] <- NA_real_
    for (type in c("R", "F")) {
      p <- plot_deviance(f, type = type, se = TRUE)
      d <- p$data
      expected <- if (type == "R") 2003:2004 else 2002:2004
      expect_equal(unique(d$Year[d$extrapolated]), expected)
      quantity <- paste0("dev_log_", type)
      expect_equal(d$estimate, as.numeric(f$report[[quantity]]))
      se <- f$est_std[rownames(f$est_std) == quantity, "Std. Error"]
      expect_equal(d$upper - d$lower, 3.92 * as.numeric(se))
      expect_match(p$labels$caption, "Dashed lines.*predicted")
      lines <- Filter(function(layer) inherits(layer$geom, "GeomLine"), p$layers)
      expect_length(lines, 2)
      expect_identical(lines[[2L]]$aes_params$linetype, "22")
      expect_equal(unique(lines[[2L]]$data$Year), c(min(expected) - 1, expected))
      # A prediction segment starts from the previous point of each series.
      if (type == "F") expect_true(all(table(lines[[2L]]$data$Group) == 4L))
      expect_style_grid(p$theme)
      ratio <- plot_deviance(f, type = type, line_type = "dashed", log = FALSE)
      expect_equal(ratio$data$estimate, exp(d$estimate))
      expect_identical(ratio$data$extrapolated, d$extrapolated)
      expect_match(ratio$labels$caption, "Dotted lines")
      expect_s3_class(ggplot2::ggplot_build(ratio), "ggplot_built")
      hidden <- plot_deviance(f, type = type, se = TRUE, line_type = "blank")
      expect_match(hidden$labels$caption, paste("Predictions start at", min(expected)))
      lines <- Filter(function(layer) inherits(layer$geom, "GeomLine"), hidden$layers)
      expect_true(all(vapply(lines, function(layer)
        identical(layer$aes_params$linetype, "blank"), logical(1))))
      expect_equal(sum(vapply(hidden$layers, function(layer)
        inherits(layer$geom, "GeomPoint"), logical(1))), 1L)
    }
  }
})

test_that("survey catchability groups floating-point ties without empty time labels", {
  withr::local_options(list(acl.theme = NULL))
  q <- rbind(c(.3, .1 + .2, .7 - .4), c(.7, .7, .7))
  fit <- list(model_type = "ACL", year = 2001:2003, growth_step = 1, len_mid = c(14, 16),
              recipe = list(args = list(survey_q = q)))
  fixed <- plot_survey_catchability(fit, return_data = TRUE)
  expect_equal(fixed$data$Value, q[, 1L])
  expect_null(fixed$data$Curve)
  expect_style_grid(fixed$plot$theme)
  fit$recipe$args$survey_q[1L, 3L] <- .30001
  two <- plot_survey_catchability(fit, return_data = TRUE)
  expect_equal(levels(two$data$Curve), c("2001-2002", "2003"))
  expect_equal(two$data$Value, c(.3, .7, .30001, .7))
  expect_s3_class(ggplot2::ggplot_build(two$plot), "ggplot_built")
  # The two-model plot has no calendar legend and can read a legacy
  # recipe that records the curves but lacks the calendar.
  legacy <- fit
  legacy$year <- NULL
  expect_equal(length(unique(plot_compare_selectivity(legacy, fit)$data$Curve)), 4L)
  fit$recipe$args$survey_q[1, 1] <- Inf
  expect_error(plot_survey_catchability(fit), "finite positive")
  fit$recipe$args$survey_q <- q[, 1:2]
  expect_error(plot_survey_catchability(fit), "does not match")
})

test_that("native F comparisons reject nonfinite matrices before taking summaries", {
  for (model in c("ACL", "ALSCL")) {
    field <- if (model == "ACL") "F" else "FL"
    good <- list(model_type = model, year = 2000:2004, age = 1:3,
                 len_label = c("10", "20", "30"), len_mid = c(10, 20, 30))
    good$report[[field]] <- matrix(.2, 3, 5)
    bad <- good
    expected <- if (model == "ACL") "age class 2 at time 2002" else "length bin 20 at time 2002"
    for (value in c(Inf, NA_real_, NaN, -Inf)) {
      bad$report[[field]][2L, 3L] <- value
      expect_error(plot_compare_F(good, bad, "good", "bad"), paste0("bad.*finite values.*", expected))
      expect_error(plot_compare_F_ts(bad, good, "bad", "good"), paste0("bad.*finite values.*", expected))
      expect_error(plot_compare_F_ts(good, bad, method = "mean"), "finite values")
    }
  }
})
