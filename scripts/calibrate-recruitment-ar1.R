# Rscript scripts/calibrate-recruitment-ar1.R DIR [design number] [workers]
# Calibrate independently of the test surveys in validate-recruitment-ar1.R.
source("scripts/validate-recruitment-ar1.R")

ar_reference <- function(i) {
  g <- ar_designs[i, ]
  # The first fit passing the package checks, with no selection by its
  # estimates, interval width, or results in any validation survey.
  for (attempt in seq_len(30L)) {
    seed <- 730000L + i * 100L + attempt
    x <- ar_inputs(g, seed, .40)
    fit <- ar_fit(x, g$model, TRUE)
    if (isTRUE(fit$diagnostics$numerical_ok))
      return(list(fit = fit, seed = seed, attempt = attempt))
  }
  stop("No original fit passes the convergence diagnostics.")
}

ar_calibrate <- function(out, i, workers = 1L) {
  g <- ar_designs[i, ]
  target <- file.path(out, g$id)
  stopifnot(dir.create(target, recursive = TRUE))
  source_fit <- ar_reference(i)
  saveRDS(source_fit, file.path(target, "source.rds"))
  fit <- source_fit$fit
  print(list(id = g$id, source_seed = source_fit$seed, estimates = fit$opt$par))
  runs <- list()
  for (j in 1:2) {
    r <- c(.20, .65)[j]
    run <- self_test(fit, nsim = if (g$range == "positive") 400L else 300L,
      ncores = workers, process = "resample", seed = 740000L + 100L * i + j,
      recruitment_rho = r, quantities = "Rec")
    saveRDS(run, file.path(target, paste0("cal", j, ".rds")))
    rows <- subset(run$parameters, parameter %in% c("logit_log_R", "mean_log_R"))
    stopifnot(all(abs(rows$truth[rows$parameter == "logit_log_R"] - r) < 1e-10))
    print(run$screen)
    message(Sys.time(), " ", g$id, " rho = ", r)
    runs[[j]] <- run
  }
  tab <- extract_parameters(fit, "internal", mean_log_R_ci = "bootstrap", calibration = runs)
  print(attr(tab, "calibration"))
  print(tab[tab$parameter == "mean_log_R", ])
  invisible(tab)
}

if (sys.nframe() == 0L) {
  argv <- commandArgs(TRUE)
  ids <- if (length(argv) >= 2L) as.integer(argv[2]) else seq_len(nrow(ar_designs))
  for (i in ids) ar_calibrate(argv[1], i, if (length(argv) > 2L) as.integer(argv[3]) else 1L)
}
