# Re-estimate recruitment correlation, process SD, mean and five other
# fixed effects in every fit. Run from the installed checkout. See below.
source("scripts/validate-alscl-coverage.R")

ar_designs <- data.frame(id = c("sym12", "pos12", "sym08", "sym20", "acl12"),
  model = c(rep("ALSCL", 4), "ACL"), n = c(12, 12, 8, 20, 12),
  range = c("symmetric", "positive", rep("symmetric", 3)), stringsAsFactors = FALSE)

ar_inputs <- function(group, seed, rho) {
  x <- generate_case("growth", seed, Y = group$n, rho = rho, model = group$model)
  x$args$map$logit_log_R <- NULL
  x$args$parameters$logit_log_R <- qlogis(.35)
  x$args$structure <- list(correlation_range = group$range)
  # The R generator uses positive-range logits throughout. If the template
  # allows negative correlations, convert all supplied starts AND fixed F.
  convert <- function(p) {
    if (group$range == "symmetric")
      for (k in grep("^logit_", names(p), value = TRUE))
        p[[k]] <- qlogis((1 + plogis(p[[k]])) / 2)
    p
  }
  x$args$parameters <- convert(x$args$parameters)
  x$template <- convert(x$p)
  x
}

ar_fit <- function(x, model, verify = FALSE) {
  f <- do.call(if (model == "ACL") run_acl else run_alscl, x$args)
  sd_name <- if (model == "ACL") "log_std_log_R" else "log_sigma_log_R"
  stopifnot(length(f$opt$par) == 8L, all(c("logit_log_R", "mean_log_R", sd_name) %in% names(f$opt$par)),
            abs(f$report$phi_log_F_y - .55) < 1e-10)
  if (verify) {
    d <- f$obj$env$data
    joint <- ref_tmb_joint(model, d, x$template)
    stopifnot(abs(joint$nll - ref_joint_nll(model, d, x$p, x$truth)$total) < 1e-8,
              abs(joint$report$phi_log_R - plogis(x$p$logit_log_R)) < 1e-10)
    for (k in c("Elog_index", "Rec", "SSB"))
      stopifnot(isTRUE(all.equal(joint$report[[k]], x$truth[[k]],
                                check.attributes = FALSE, tolerance = 1e-9)))
  }
  f$obj <- NULL
  f
}

ar_plan <- function(count) {
  # Same survey for symmetric and positive windows of 12 years. Different
  # random numbers for calibration, validation and the initial pilot.
  do.call(rbind, lapply(seq_len(nrow(ar_designs)), function(i) {
    g <- ar_designs[i, ]
    grid <- if (i == 1L) c(.25, .60, .8) else c(.25, .60)
    do.call(rbind, lapply(seq_along(grid), function(j) {
      k <- seq_len(count)
      seed <- 800000L + (if (i == 2L) 1L else i) * 10000L + j * 2000L + k
      data.frame(g[rep(1L, count), ], rho = grid[j], seed, verify = k == 1L, row.names = NULL)
    }))
  }))
}

ar_holdout <- function(task) {
  x <- ar_inputs(task, task$seed, task$rho)
  w <- character()
  f <- withCallingHandlers(ar_fit(x, task$model, task$verify),
    warning = function(e) { w <<- c(w, conditionMessage(e)); invokeRestart("muffleWarning") })
  # Retain the data needed for interval extraction. Drop the objective
  # and the large population arrays before returning from a socket.
  f$est_std <- f$report <- NULL
  list(task = task, fit = f, warning = paste(w, collapse = " / "))
}

ar_validate <- function(out, count = 300L, workers = 1L) {
  stopifnot(count > 0, count <= 2000L, workers >= 1L, dir.create(out, recursive = TRUE))
  plan <- ar_plan(count)
  write.csv(plan, file.path(out, "plan.csv"), row.names = FALSE)
  cache <- dirname(dirname(ALSCL:::.acl_compile("ALSCL")$dll_path))
  invisible(ALSCL:::.acl_compile("ACL"))
  if (workers > 1L) {
    cl <- parallel::makePSOCKcluster(workers)
    on.exit(parallel::stopCluster(cl))
    parallel::clusterCall(cl, function(path) {
      options(ALSCL.tmb.cache = path)
      source("scripts/validate-recruitment-ar1.R")
      NULL
    }, cache)
  }
  ids <- seq_len(nrow(plan))
  for (index in split(ids, ceiling(ids / 50L))) {
    tasks <- lapply(index, function(i) plan[i, ])
    z <- if (workers == 1L) lapply(tasks, ar_holdout) else
      parallel::parLapplyLB(cl, tasks, ar_holdout)
    saveRDS(z, file.path(out, sprintf("holdout-%04d.rds", min(index))))
    message(Sys.time(), " ", max(index), " / ", nrow(plan))
  }
}

if (sys.nframe() == 0L) {
  a <- commandArgs(TRUE)
  ar_validate(a[1], if (length(a) > 1L) as.integer(a[2]) else 300L,
              if (length(a) > 2L) as.integer(a[3]) else 1L)
}
