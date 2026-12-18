test_that("one nonnumeric name cannot hide misaligned M or survey_q columns", {
  for (name in c("M", "survey_q")) {
    x <- fixture_frames()
    if (name == "survey_q") x$sel_L50 <- x$sel_L95 <- NULL
    rows <- if (name == "M") x$nage else nrow(x$data.CatL)
    check <- function(labels) {
      x[[name]] <- matrix(rep(seq(.1, .5, .1), each = rows), nrow = rows,
                          dimnames = list(NULL, labels))
      check_alscl_data(x, "acl")
    }
    years <- names(x$data.CatL)[-1L]
    expect_true(check(NULL)$valid)
    expect_true(check(paste0("month", 1:5))$valid)
    expect_true(check(paste0("X", years))$valid)
    shifted <- check(c(rev(years)[1:4], "unknown"))
    expect_false(shifted$valid)
    expect_match(shifted$errors, paste("column names of", name), fixed = TRUE)
    expect_match(shifted$errors, "column 1 is named 2004 and the time step is 2000", fixed = TRUE)
    for (bad in c("unknown", "", NA_character_, "Inf")) {
      mixed <- check(replace(years, 3L, bad))
      expect_false(mixed$valid)
      expect_match(mixed$errors, "column 3 is named", fixed = TRUE)
    }
  }
})

test_that("both operating models respect edited survey error and random number settings", {
  folder <- tempfile("simulation-options-")
  on.exit(unlink(folder, recursive = TRUE), add = TRUE)
  for (species in c("flatfish", "tuna")) {
    p <- initialize_params(species = species, nyear = 3, burn_in = 1)
    bio <- sim_cal(p)
    simulate <- function(settings) {
      capture.output(sm <- sim_data(bio, settings, iter_range = 1, output_dir = folder))
      sm
    }
    legacy <- p
    legacy$observation_error <- NULL
    expect_identical(simulate(legacy), simulate(p))
    p$observation_error <- "shared_time"
    p$random_numbers <- "by_process"
    reference <- simulate(p)
    p$observation_error <- c(mode = "SHARED_TIME")
    p$random_numbers <- c(stream = "By_Process")
    edited <- simulate(p)
    expect_identical(edited, reference)
    expect_identical(edited$provenance$random_numbers, "by_process")
    expected <- edited$N_at_len[1L, ] * edited$q_surv
    keep <- expected > 0
    expect_gt(sum(keep), 1)
    expect_lt(stats::sd(log(edited$SN_at_len[1L, keep] / expected[keep])), 1e-10)
  }
})

test_that("invalid simulation modes stop before output or random draws", {
  p <- initialize_params(nyear = 3, burn_in = 1)
  bio <- sim_cal(p)
  folder <- tempfile("invalid-simulation-options-")
  on.exit(unlink(folder, recursive = TRUE), add = TRUE)
  withr::local_seed(254)
  before <- .Random.seed
  modes <- list(observation_error = c("independent", "shared_time"),
                random_numbers = c("sequential", "by_process"))
  for (name in names(modes)) {
    for (bad in list("typo", NA_character_, modes[[name]], 1, character())) {
      changed <- p
      changed[[name]] <- bad
      expect_error(sim_data(bio, changed, iter_range = 1, output_dir = folder), name)
      expect_false(dir.exists(folder))
      expect_identical(.Random.seed, before)
    }
  }
})

test_that("editing t0 cannot give recruits a nonpositive mean length", {
  for (species in c("flatfish", "tuna")) {
    p <- initialize_params(species = species, t0 = -0.1)
    expect_gt(sim_cal(p)$LatA[1L], 0)
    p$t0 <- p$rec.age
    expect_error(sim_cal(p), "t0 below the recruitment age rec.age", fixed = TRUE)
    p$t0 <- p$rec.age + 0.1
    expect_error(sim_cal(p), "t0 below the recruitment age rec.age", fixed = TRUE)
  }
})
