test_that("default growth reference fits slow growth across a wide range of observed ages", {
  skip_if_not_installed("patchwork")
  ages <- seq(5, 41, 3)
  fitted_growth <- list(Linf = 75, vbk = 0.075, t0 = 0)
  acl <- growth_plot_fixture(list(model_type = "ACL", age = 1:41, report = fitted_growth))
  alscl <- growth_plot_fixture(list(model_type = "ALSCL", age = 1:41, report = fitted_growth))

  # With paired deviations the least-squares curve is the same as for exact readings.
  for (deviations in list(0, c(-0.4, 0.4))) {
    readings <- data.frame(Age = rep(ages, each = length(deviations)))
    readings$Length <- 75 * -expm1(-0.075 * readings$Age) + rep(deviations, times = length(ages))
    expect_no_warning(plot <- plot_compare_growth(acl, alscl, age_range = range(ages),
      ref_data = readings, ref_name = "Age readings"))
    panels <- ALSCL:::.acl_patches(plot)$plots
    mean_length <- Filter(function(p) all(c("Age", "Length", "Model") %in% names(p$data)) &&
      !"Probability" %in% names(p$data), panels)[[1L]]$data
    curve <- mean_length[mean_length$Model == "Age readings", ]
    expect_gt(nrow(curve), 1L)
    expect_equal(range(curve$Age), range(ages))
    expect_equal(curve$Length, 75 * -expm1(-0.075 * curve$Age), tolerance = 1e-6)
  }
})

test_that("growth reference retries require an increasing curve with a finite asymptote", {
  age <- 0:8
  # Length proportional to age has no finite asymptote. The second series
  # has a finite asymptote but approaches it from above.
  for (lengths in list(2 * age, 10 + 30 * exp(-age), rep(0, length(age)))) {
    expect_null(ALSCL:::.acl_vb_retry_start(data.frame(Age = age, Length = lengths)))
  }
})
