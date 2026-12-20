# Run at the checkout root with this checkout installed, for example:
# Rscript scripts/validate-alscl-coverage.R /path/to/output 250 4
# Rscript scripts/validate-alscl-coverage.R /path/to/other-output 250 2 growth
# The optional arguments set replicates per design, socket workers and study.
# "growth" estimates seven parameters with annual F and uses independent seeds.
# One independent survey per replicate, identical for both algorithms.
# Population intervals use extract_estimates() defaults. Parameter intervals
# use the optimizer scale. Coverage uncertainty is across surveys, never
# calculated by treating length bins or years as independent replicates.
source("scripts/checkout_guard.R")
use_checkout_alscl(installed = TRUE)
alscl_speed(sd_cores = 1L, framework = "CppAD")
options(ALSCL.se_level = "full", ALSCL.delta_method = "exact")
source("tests/testthat/helper-review-reference.R")

# The generating model uses the full age-length state in an independent R
# implementation. The process SDs are marginal. The year-only design has a
# survey catchability change after year 6 and incomplete length sampling.
generate_case <- function(design, seed, Y = 12L, rho = .25, obs_sd = NULL, model = "ALSCL") {
  set.seed(seed, kind = "Mersenne-Twister", normal.kind = "Inversion",
           sample.kind = "Rejection")
  shared <- design %in% c("year", "growth")
  A <- 7L
  stopifnot(model %in% c("ALSCL", "ACL"), Y >= 2L, Y %% 2L == 0L, rho > 0, rho < 1)
  if (is.null(obs_sd)) obs_sd <- if (shared) .18 else .12
  mid <- seq(12, 48, by = 6)
  L <- length(mid)
  border <- mid[-1] - 3
  weight <- matrix(0.00001 * mid^3, L, Y)
  mat <- matrix(plogis((mid - 29) / 3), L, Y)
  q <- seq(.4, 1, length.out = L)
  if (shared) q <- outer(q, rep(c(1, .8), each = Y / 2))
  M <- .2
  truth <- list(log_init_Z = log(.45), log_sigma_log_N0 = log(.15),
    mean_log_R = log(300), log_sigma_log_R = log(.2), logit_log_R = qlogis(rho),
    mean_log_F = log(.25), log_sigma_log_F = log(.2), logit_log_F_y = qlogis(.55),
    logit_log_F_l = qlogis(.4), log_vbk = log(.3), log_Linf = log(60),
    log_t0 = log(.05), log_cv_len = log(.2), log_cv_grow = log(.25),
    log_sigma_index = log(obs_sd))
  # Draw the separable Gaussian field using Cholesky factors of the
  # correlations over length and time, with a single row for shared F.
  p <- truth
  groups <- if (shared) 1L else L
  factor_ar1 <- function(n, eta) chol(ref_ar1_correlation(n, plogis(eta)))
  p$dev_log_R <- exp(p$log_sigma_log_R) *
    drop(rnorm(Y) %*% factor_ar1(Y, p$logit_log_R))
  p$dev_log_F <- exp(p$log_sigma_log_F) *
    t(factor_ar1(groups, p$logit_log_F_l)) %*% matrix(rnorm(groups * Y), groups, Y) %*%
    factor_ar1(Y, p$logit_log_F_y)
  p$dev_log_N0 <- rnorm(A - 1L, sd = exp(p$log_sigma_log_N0))
  data <- list(A = A, L = L, Y = Y, len_mid = mid, len_border = border, age = seq_len(A),
               M = M, growth_step = 1, weight = weight, mat = mat, log_q = log(q),
               na_matrix = matrix(0, L, Y), logN_at_len = matrix(0, L, Y))
  acl_names <- function(x) {
    if (!is.null(x$log_t0)) x$t0 <- exp(x$log_t0)
    x$log_t0 <- x$log_cv_grow <- NULL
    names(x) <- sub("logit_log_F_l", "logit_log_F_a", sub("^log_sigma_", "log_std_", names(x)))
    x
  }
  sd_index <- exp(p$log_sigma_index)
  if (model == "ACL") {
    p <- acl_names(p)
    truth <- acl_names(truth)
  }
  population <- ref_dynamics(model, data, p)
  observations <- exp(population$Elog_index + rnorm(L * Y, sd = sd_index))
  if (shared) observations[seq(2, L * Y, 9)] <- NA_real_
  frame <- function(x) {
    colnames(x) <- 2000 + seq_len(Y) - 1L
    data.frame(LengthBin = mid, x, check.names = FALSE)
  }
  starts <- list(log_init_Z = log(.55), mean_log_R = log(250), mean_log_F = log(.3))
  if (shared) starts$log_sigma_index <- log(.15)
  if (design == "growth") starts <- c(starts, list(log_vbk = log(.27),
    log_Linf = log(62), log_sigma_log_R = log(.18)))
  if (model == "ACL") starts <- acl_names(starts)
  fixed <- setdiff(names(truth), names(starts))
  args <- list(data.CatL = frame(observations), data.wgt = frame(weight),
    data.mat = frame(mat), rec.age = 1, nage = A, M = M, survey_q = q,
    len_mid = mid, len_border = border, growth_step = 1,
    F_structure = if (shared) "year" else "group_year",
    parameters = modifyList(truth, starts), map = lapply(truth[fixed], function(x) factor(NA)),
    nstarts = 1L, ncores = 1L, silent = TRUE)
  list(args = args, truth = population, parameters = unlist(truth[names(starts)]), p = p)
}

# Check the independent R generator at the actual simulated parameter vector
# before interpreting coverage. Both programs use the same observation mask.
check_generator <- function(fit, x) {
  d <- fit$obj$env$data
  joint <- ref_tmb_joint("ALSCL", d, x$p)
  for (name in c("SSB", "FL", "FA", "Rec", "NLA", "Elog_index"))
    stopifnot(isTRUE(all.equal(joint$report[[name]], x$truth[[name]],
                               tolerance = 1e-10, check.attributes = FALSE)))
  stopifnot(abs(ref_joint_nll("ALSCL", d, x$p, x$truth)$total - joint$nll) < 1e-8)
}

extract_targets <- function(fit, x) {
  e <- extract_estimates(fit, c("SSB", "Rec", "FL", "FA"))
  # The template reports uncertainty for FA before the plus group and
  # before the final year. FL in the final year is a prediction.
  keep <- e$quantity != "FA" | (!e$extrapolated & e$age < max(fit$age))
  e <- e[keep, ]
  e$truth <- unlist(x$truth[c("SSB", "Rec", "FL", "FA")], use.names = FALSE)
  e$quantity[e$extrapolated] <- "FL_prediction"
  if (x$args$F_structure == "year") {
    # Shared F has just one value per year, so count it once.
    e <- e[!startsWith(e$quantity, "FL") | e$length == min(fit$len_mid), ]
  }
  p <- extract_parameters(fit, scale = "internal")
  p <- p[p$status == "estimated", ]
  stopifnot(setequal(p$parameter, names(x$parameters)))
  p$quantity <- p$parameter
  p$truth <- x$parameters[p$parameter]
  keys <- c("quantity", "estimate", "std_error", "conf_low", "conf_high", "truth")
  z <- rbind(e[keys], p[keys])
  stopifnot(all(is.finite(as.matrix(z[-1]))), all(z$std_error > 0))
  z$covered <- with(z, conf_low <= truth & truth <= conf_high)
  z
}

fit_case <- function(x, method, check) {
  warnings <- character()
  fit <- tryCatch(withCallingHandlers(
    do.call(run_alscl, c(x$args, list(algorithm = method))),
    warning = function(w) {
      warnings <<- c(warnings, conditionMessage(w))
      invokeRestart("muffleWarning")
    }), error = identity)
  failed <- inherits(fit, "error")
  one <- function(x) if (length(x)) paste(x, collapse = " / ") else NA_character_
  status <- data.frame(method, algorithm = if (failed) NA_character_ else one(fit$algorithm),
    fallback = if (failed) NA_character_ else one(fit$algorithm_fallback),
    error = if (failed) conditionMessage(fit) else NA_character_, warning = one(warnings),
    code = if (failed) NA_integer_ else fit$opt$convergence,
    objective = if (failed) NA_real_ else fit$opt$objective,
    gradient = if (failed) NA_real_ else fit$max_abs_gradient,
    pdHess = !failed && isTRUE(fit$pdHess),
    ok = !failed && isTRUE(fit$diagnostics$numerical_ok),
    issues = if (failed) NA_character_ else one(fit$diagnostics$issues))
  if (!status$ok) return(list(status = status))
  # An automatic retry via the original objective is not an accelerated fit.
  stopifnot(isTRUE(fit$obj$env$data$index_by_length == 1L) ==
              identical(fit$algorithm, "length"))
  if (check) check_generator(fit, x)
  stopifnot(is.matrix(fit$est_std), all(is.finite(fit$est_std)))
  list(status = status, targets = extract_targets(fit, x), sd = fit$est_std)
}

compare_values <- function(a, b) {
  difference <- abs(a - b)
  c(absolute = max(difference), relative = max(difference / pmax(abs(a), 1e-12)),
    outside = sum(difference > 1e-8 + 1e-6 * abs(a)))
}

run_pair <- function(task) {
  x <- generate_case(task$design, task$seed)
  a <- fit_case(x, "original", task$replicate == 1L)
  b <- fit_case(x, "auto", task$replicate == 1L)
  status <- rbind(a$status, b$status)
  paired <- all(status$ok) && identical(status$algorithm, c("original", "length"))
  result <- list(status = data.frame(task[rep(1L, nrow(status)), ], status, paired,
                                     row.names = NULL))
  if (!paired) return(result)
  stopifnot(identical(dimnames(a$sd), dimnames(b$sd)),
            identical(a$targets[c("quantity", "truth")], b$targets[c("quantity", "truth")]))
  result$all <- data.frame(task, objective = abs(diff(status$objective)),
    as.list(unlist(list(estimate = compare_values(a$sd[, 1], b$sd[, 1]),
                        se = compare_values(a$sd[, 2], b$sd[, 2])))))
  by_quantity <- split(seq_len(nrow(a$targets)), a$targets$quantity)
  result$values <- do.call(rbind, lapply(by_quantity, function(i) {
    u <- a$targets[i, ]
    v <- b$targets[i, ]
    summarize <- function(z) with(z, c(coverage = mean(covered), bias = mean(estimate - truth),
      mse = mean((estimate - truth)^2), mean_se = mean(std_error)))
    row <- c(original = list(summarize(u)), length = list(summarize(v)),
             estimate = list(compare_values(u$estimate, v$estimate)),
             se = list(compare_values(u$std_error, v$std_error)),
             ci = list(compare_values(c(u$conf_low, u$conf_high), c(v$conf_low, v$conf_high))))
    data.frame(task, quantity = u$quantity[1], n = nrow(u), changed = sum(u$covered != v$covered),
               as.list(unlist(row)))
  }))
  result
}

summarize_pairs <- function(rows) {
  groups <- split(rows, list(rows$design, rows$quantity), drop = TRUE)
  mcse <- function(v) sd(v) / sqrt(length(v))
  do.call(rbind, lapply(groups, function(b) {
    data.frame(design = b$design[1], quantity = b$quantity[1], paired = nrow(b),
      intervals = sum(b$n), changed = sum(b$changed),
      original = mean(b$original.coverage), length = mean(b$length.coverage),
      original_mcse = mcse(b$original.coverage), length_mcse = mcse(b$length.coverage),
      difference_mcse = mcse(b$length.coverage - b$original.coverage),
      original_bias = mean(b$original.bias), length_bias = mean(b$length.bias),
      original_rmse = sqrt(mean(b$original.mse)), length_rmse = sqrt(mean(b$length.mse)),
      original_se = mean(b$original.mean_se), length_se = mean(b$length.mean_se),
      max_abs_estimate = max(b$estimate.absolute), max_rel_estimate = max(b$estimate.relative),
      max_abs_se = max(b$se.absolute), max_rel_se = max(b$se.relative),
      max_abs_ci = max(b$ci.absolute), max_rel_ci = max(b$ci.relative))
  }))
}

run_study <- function(out, n = 250L, workers = 1L, study = "baseline") {
  stopifnot(n >= 2, workers >= 1, study %in% c("baseline", "growth"))
  if (!dir.create(out, recursive = TRUE, showWarnings = FALSE))
    stop("Use a new writable output directory.")
  designs <- if (study == "growth") "growth" else c("group_year", "year")
  tasks <- expand.grid(design = designs, replicate = seq_len(n),
                       stringsAsFactors = FALSE)
  tasks$seed <- (if (study == "growth") 550000L else 540000L) + seq_len(nrow(tasks))
  cache <- dirname(dirname(ALSCL:::.acl_compile("ALSCL")$dll_path))
  capture.output(sessionInfo(), file = file.path(out, "session.txt"))
  write.csv(tools::md5sum(c("inst/extdata/ALSCL.cpp", "inst/extdata/model_math.hpp",
    "tests/testthat/helper-review-reference.R", "scripts/validate-alscl-coverage.R",
    list.files("R", "[.]R$", full.names = TRUE))), file.path(out, "sources.csv"))
  if (workers > 1L) {
    cl <- parallel::makePSOCKcluster(workers)
    on.exit(parallel::stopCluster(cl))
    parallel::clusterCall(cl, function(path) {
      options(ALSCL.tmb.cache = path)
      source("scripts/validate-alscl-coverage.R")
      NULL
    }, cache)
  }
  indices <- seq_len(nrow(tasks))
  batches <- split(indices, ceiling(indices / (workers * 10L)))
  collected <- lapply(batches, function(batch) {
    jobs <- lapply(batch, function(i) tasks[i, , drop = FALSE])
    res <- if (workers > 1L) parallel::parLapplyLB(cl, jobs, run_pair) else lapply(jobs, run_pair)
    message("Completed ", max(batch), " of ", length(indices), " pairs.")
    res
  })
  pairs <- do.call(c, unname(collected))
  collect <- function(name) {
    values <- do.call(rbind, lapply(pairs, "[[", name))
    write.csv(values, file.path(out, paste0(name, ".csv")), row.names = FALSE)
    values
  }
  status <- collect("status")
  print(with(status, table(design, method, algorithm, ok, useNA = "ifany")))
  if (!any(status$paired)) stop("There were no successful accelerated pairs.")
  all_sd <- collect("all")
  values <- collect("values")
  report <- summarize_pairs(values)
  write.csv(report, file.path(out, "coverage.csv"), row.names = FALSE)
  print(report[c("design", "quantity", "paired", "changed", "original", "length", "length_mcse")],
        row.names = FALSE)
  # A fallback remains visible in status but cannot certify the faster path.
  if (!all(status$paired))
    message(sum(!status$paired) / 2L, " unpaired surveys. Review status.csv before using the results.")
  if (any(!is.na(status$error)) || any(!is.na(status$warning)) ||
      any(status$ok[status$method == "original"] != status$ok[status$method == "auto"]) ||
      any(status$ok & !status$paired) || any(all_sd$objective > 1e-8) || any(values$changed) ||
      any(all_sd$estimate.outside + all_sd$se.outside > 0) || any(values$ci.outside > 0))
    stop("Review unpaired fits or numerical differences in the output tables.")
}

if (sys.nframe() == 0L) {
  argv <- commandArgs(TRUE)
  if (!length(argv)) stop("Supply an output directory, then optionally n and workers.")
  run_study(argv[1], if (length(argv) > 1L) as.integer(argv[2]) else 250L,
            if (length(argv) > 2L) as.integer(argv[3]) else 1L,
            if (length(argv) > 3L) argv[4] else "baseline")
}
