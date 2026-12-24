# Compare settings as used by the fitter. Only named options are unordered.
# In particular, never rearrange data columns, map codes or the survey grid.
.acl_recruitment_settings <- function(args, model) {
  args$F_structure <- .acl_match_choice(args$F_structure, c("group_year", "year"),
                                       "F_structure", partial = TRUE)
  args$structure <- .acl_structure(args$structure, model)$choices
  args$zero_action <- .acl_match_choice(args$zero_action, c("missing", "error"),
                                       "zero_action", partial = TRUE)
  if (model == "acl")
    args$bounds <- .acl_match_choice(args$bounds, c("default", "wide"), "bounds", partial = TRUE)
  if (model == "alscl" && !is.null(args$algorithm)) args$algorithm <- .acl_algorithm(args$algorithm)
  ordered <- function(x) if (length(x)) x[order(names(x), method = "radix")] else x
  numeric_value <- function(x) if (is.numeric(x) && length(x) == 1L && is.null(dim(x)))
    as.numeric(x) else x
  for (nm in c("parameters", "control", "map")) {
    x <- ordered(args[[nm]])
    if (length(x)) args[[nm]] <- if (nm == "map") x else lapply(x, numeric_value)
  }
  ordered(lapply(args, numeric_value))
}

# Retain survey design and model settings, without copying the measured index.
# This also permits calibration from an independent survey of the same design.
.acl_recruitment_design <- function(fit) {
  recipe <- .acl_recipe(fit)
  y <- fit$observations
  if (!is.matrix(y) || !is.numeric(y) || ncol(y) != length(fit$year))
    stop("The bootstrap t interval requires the survey observations.", call. = FALSE)
  # The same map and input arguments can give different fixed values or
  # bounds when they are derived from a survey (e.g. ACL log_Linf).
  args <- .acl_recipe_map_compat(recipe$args, recipe$model)
  setup <- .acl_preflight(args, recipe$model)$setup
  free <- names(fit$opt$par)
  bounds <- .acl_fit_bounds(fit, setup)
  if (is.null(bounds))
    stop("The bootstrap t interval requires the original optimizer bounds.", call. = FALSE)
  fixed <- setdiff(names(setup$config$parameters), free)
  values <- lapply(setup$parameters[fixed], as.numeric)
  # simulate_fit() writes these fixed values and bounds explicitly. Compare
  # them once, on their effective scale, and retain the free start rules.
  if (recipe$model == "acl" && "log_Linf" %in% free &&
      .acl_survey_linf_rule(args, setup, y, fit$len_mid)) {
    args$parameters$log_Linf <- NULL
    args$linf_from_survey <- TRUE
  }
  args[c("data.CatL", "silent", "output", "ncores", "parameters.L", "parameters.U")] <- NULL
  args$parameters <- args$parameters[setdiff(names(args$parameters), fixed)]
  if (!length(args$parameters)) args$parameters <- NULL
  args <- .acl_recruitment_settings(args, recipe$model)
  list(model = recipe$model, year = fit$year, age = fit$age, length = fit$len_mid,
       mask = is.finite(y) & y > 0, zeros = !is.na(y) & y == 0,
       free = free, fixed = values, bounds = bounds, settings = args)
}

# self_test() reports exp(mean_log_R) and its delta-method SE. Undo that
# transformation to obtain the internal studentized error of each refit.
.acl_recruitment_pivot <- function(st, design, level, starts, lower, templates) {
  if (!inherits(st, "alscl_self_test") || !identical(st$settings$process, "resample") ||
      !identical(st$settings$start, "original") || !isTRUE(st$settings$preserve_missing) ||
      !isTRUE(st$settings$nstarts == starts))
    stop("calibration needs self_test() with process = \"resample\", the starting values of the ",
         "original fit (start = \"original\"), the same nstarts and the original observation mask.", call. = FALSE)
  source <- st$simulation$recruitment_design
  if (!is.list(source) || is.null(source$fixed) ||
      is.null(source$bounds$lower) || is.null(source$bounds$upper))
    stop("The self-test in calibration lacks the effective fixed values or optimizer bounds. ",
         "Run self_test() again with the current package.", call. = FALSE)
  check <- function(a, b, label) {
    keys <- union(names(a), names(b))
    different <- keys[!vapply(keys, function(k) identical(a[[k]], b[[k]]), logical(1))]
    if (length(different))
      stop("The survey design of the self-test in calibration differs from this fit in ", label, " for ",
           paste(different, collapse = ", "), ". Run self_test() with matching settings.",
           call. = FALSE)
  }
  check(source$fixed, design$fixed, "fixed values")
  check(source$bounds$lower, design$bounds$lower, "lower optimizer bounds")
  check(source$bounds$upper, design$bounds$upper, "upper optimizer bounds")
  # Earlier self_test() results kept the original spelling and list order.
  if (identical(source$model, design$model) && is.list(source$settings))
    source$settings <- .acl_recruitment_settings(source$settings, source$model)
  if (!identical(source, design) ||
      !identical(st$simulation$source_implementation$model_sources, templates))
    stop("The survey design or model settings of the self-test in calibration differ from this fit. ",
         "Run self_test() with the current package and matching settings.", call. = FALSE)
  x <- st$parameters[st$parameters$parameter == "mean_log_R", , drop = FALSE]
  m <- nrow(x)
  if (!m || m != st$settings$nsim || anyDuplicated(x$replicate) ||
      !identical(x$replicate, st$replicates$replicate) ||
      !identical(x$numerical_ok, st$replicates$numerical_ok) || anyNA(x$numerical_ok))
    stop("The refit records of the self-test in calibration are incomplete or inconsistent.", call. = FALSE)
  rho <- st$simulation$recruitment_rho
  r <- st$parameters[st$parameters$parameter == "logit_log_R", , drop = FALSE]
  requested <- st$settings$recruitment_rho
  if (!is.numeric(rho) || length(rho) != 1L || !is.finite(rho) || rho <= lower || rho >= 1 ||
      !identical(x$replicate, r$replicate) || !all(is.finite(r$truth)) ||
      any(abs(r$truth - rho) > 1e-12) ||
      (!is.null(requested) && !isTRUE(abs(requested - rho) <= 1e-12)))
    stop("Inconsistent generating recruitment correlation in calibration.", call. = FALSE)
  x <- x[x$numerical_ok, , drop = FALSE]
  if (any(!is.finite(x$estimate) | x$estimate <= 0 | !is.finite(x$truth) | x$truth <= 0 |
          !is.finite(x$std_error) | x$std_error <= 0) || length(unique(x$truth)) > 1L)
    stop("Invalid estimates or standard errors in the refits used for the bootstrap t interval.", call. = FALSE)
  z <- with(x, abs(log(estimate) - log(truth)) * estimate / std_error)
  if (any(!is.finite(z)))
    stop("Nonfinite standardized errors in the refits used for the bootstrap t interval.", call. = FALSE)
  # Do not interpolate past the observed tail. For exchangeable absolute
  # errors the rank of one new error among m_valid + 1 is uniform.
  valid <- length(z)
  rank <- ceiling((valid + 1) * level)
  if (rank > valid)
    stop("Too few passing refits for the bootstrap t interval at this confidence level (", valid,
         " of ", m, "). Review the failures or increase nsim.", call. = FALSE)
  k <- sort(z, partial = rank)[rank]
  if (!is.finite(k) || k <= 0)
    stop("The critical value of the bootstrap t interval is not a finite positive number. ",
         "Review the simulated refits.", call. = FALSE)
  data.frame(rho = rho, attempts = m, passed = valid,
             rank = rank, critical = k)
}

.acl_recruitment_bootstrap <- function(fit, calibration, level) {
  if (!.acl_numerical_ok(fit))
    stop("The bootstrap t interval requires a fit that passes the convergence diagnostics.", call. = FALSE)
  if (!all(c("mean_log_R", "logit_log_R") %in% names(fit$opt$par)))
    stop("The bootstrap t interval requires estimated mean_log_R and logit_log_R.", call. = FALSE)
  if (inherits(calibration, "alscl_self_test")) calibration <- list(calibration)
  if (!is.list(calibration) || !length(calibration) || is.data.frame(calibration))
    stop("Supply calibration from one or more resampled self_test() runs.", call. = FALSE)
  design <- .acl_recruitment_design(fit)
  result <- do.call(rbind, lapply(calibration, .acl_recruitment_pivot,
      design = design, level = level, starts = fit$nstarts,
      lower = if (.acl_scale_settings(fit)$symmetric) -1 else 0,
      templates = fit$recipe$implementation$model_sources))
  if (any(result$passed - result$rank < 5L))
    warning("Fewer than five passing refits lie above the rank that gives the critical value of the ",
            "bootstrap t interval. ",
            "Increase nsim to assess tail stability.", call. = FALSE)
  if (any(result$passed < result$attempts / 2))
    warning("Fewer than half of the refits used for the bootstrap t interval passed in at least one scenario. ",
            "Coverage is conditional on passing the convergence diagnostics.", call. = FALSE)
  result
}

# Profile-likelihood interval of mean_log_R (internal scale). The signed root
# of the likelihood ratio r(mu) is compared with the cutoff
# sqrt(n * log(1 + q^2 / (n - 1))), q the t quantile on n - 1 degrees of
# freedom: for n independent normal values with unknown SD this interval is
# the t interval for their mean. Each profile fit is a refit with mean_log_R
# fixed, through profile_model(), from the fitted optimum.
.acl_recruitment_profile_cutoff <- function(n, level)
  sqrt(n * log1p(stats::qt((1 - level) / 2, df = n - 1L, lower.tail = FALSE)^2 / (n - 1L)))

.acl_recruitment_profile <- function(fit, level, ncores = 1L, reuse = TRUE) {
  method <- getOption("ALSCL.profile_method", "full")
  if (!is.character(method) || length(method) != 1L || !method %in% c("auto", "full"))
    stop("ALSCL.profile_method must be \"auto\" or \"full\".", call. = FALSE)
  # Without a full source report or after a switch of likelihood algorithm,
  # do not use a reduced check. Even finite estimates can overflow when
  # squared in the delta method.
  risky <- identical(fit$sd_info$level, "hessian") || length(fit$algorithm_fallback) ||
    any(vapply(fit$report, function(x)
      is.numeric(x) && any(abs(x) >= sqrt(.Machine$double.xmax), na.rm = TRUE), logical(1)))
  if (method == "auto" && .acl_delta_method() == "exact" && !risky) {
    attempt <- tryCatch(.acl_profile_search(fit, level, ncores, reuse, TRUE),
                        acl_profile_retry = identity)
    if (!inherits(attempt, "acl_profile_retry")) return(attempt)
    reason <- conditionMessage(attempt)
  } else {
    reason <- NULL
  }
  ans <- .acl_profile_search(fit, level, ncores, reuse, FALSE)
  if (!is.null(reason))
    warning(reason, " Repeated the entire profile with full standard errors.", call. = FALSE)
  ans$info$fallback <- reason
  ans
}

.acl_profile_search <- function(fit, level, ncores, reuse, fast) {
  # The objective, gradients, Hessian and optimizer settings are unchanged.
  # Only the delta method for derived quantities is deferred during search.
  old <- options(ALSCL.se_level = if (fast) "hessian" else "full")
  on.exit(options(old), add = TRUE)
  retry <- function(message)
    stop(structure(list(message = message, call = NULL),
                   class = c("acl_profile_retry", "error", "condition")))
  free <- names(fit$opt$par)
  if (!"mean_log_R" %in% free)
    stop("The profile interval requires an estimated mean_log_R.", call. = FALSE)
  if (length(free) < 2L)
    stop("The profile interval requires at least one other estimated parameter.", call. = FALSE)
  if (!.acl_numerical_ok(fit))
    stop("The profile interval requires a fit that passes the convergence diagnostics.", call. = FALSE)
  # Preserve the time spacing of the AR(1) process across gaps. Predictions
  # after the last observed survey supply no information for the cutoff.
  n <- length(fit$year)
  y <- fit[["observations"]]
  if (is.null(y) && !is.null(fit$recipe$args$data.CatL))
    y <- .acl_survey_data(fit$recipe$args$data.CatL)$observed
  if (!is.null(y)) {
    if (!is.matrix(y) || !is.numeric(y) || ncol(y) != n)
      stop("Profile observations must match the fitted time steps.", call. = FALSE)
    n <- max(c(0L, which(colSums(is.finite(y) & y > 0) > 0)))
  }
  if (n < 2L)
    stop("The profile interval requires at least two time steps through the last positive survey observation.",
         call. = FALSE)
  cov <- fit$vcov
  se <- if (is.matrix(cov) && "mean_log_R" %in% rownames(cov)) sqrt(cov["mean_log_R", "mean_log_R"]) else NA
  if (!is.finite(se) || se <= 0)
    stop("The profile interval requires a finite standard error of mean_log_R.", call. = FALSE)
  mu <- fit$opt$par[["mean_log_R"]]
  cutoff <- .acl_recruitment_profile_cutoff(n, level)
  if (!is.finite(cutoff) || cutoff <= 0)
    stop("conf_level is too close to zero for a distinct profile cutoff.", call. = FALSE)
  bounds <- .acl_fit_bounds(fit)
  if (is.null(bounds))
    stop("Original optimizer bounds are unavailable.", call. = FALSE)
  direction <- c(lower = -1, upper = 1)
  limits <- c(lower = bounds$lower$mean_log_R, upper = bounds$upper$mean_log_R)
  inside <- function(v) pmin(pmax(v, limits[1L]), limits[2L])
  points <- data.frame(value = mu, r = 0, numerical_ok = TRUE, at_bound = "",
                       bound_only = FALSE, issues = "")
  # Parameters of a profile refit at one of the optimizer bounds of the fit.
  at_bound <- function(g) {
    pl <- if (is.list(g)) g$par_low_up
    if (!is.matrix(pl) || !all(c("estimate", "lower", "upper") %in% colnames(pl))) return("")
    hit <- pl[, "estimate"] - pl[, "lower"] <= 1e-7 | pl[, "upper"] - pl[, "estimate"] <= 1e-7
    paste(unique(rownames(pl)[hit %in% TRUE]), collapse = ", ")
  }
  # A bound on another parameter can give a conditional endpoint. Retain
  # it only if all other components of the numerical screen pass.
  bound_only <- function(g) {
    d <- g$diagnostics
    isTRUE(g$pdHess) && isTRUE(d$stationary) && isTRUE(d$covariance_ok) &&
      isTRUE(d$report_ok) && identical(d$natural_boundary, FALSE) &&
      identical(d$at_limit, FALSE) && !length(d$wide_correlation_intervals)
  }
  # One lazy socket cluster for this interval only. The calling process
  # still handles singleton batches. Keep the unpooled path for validation.
  profile_grid <- profile_model
  pool <- NULL
  if (ncores > 1L && reuse) {
    pool <- new.env(parent = emptyenv())
    on.exit(if (!is.null(pool$cl)) parallel::stopCluster(pool$cl), add = TRUE)
    profile_grid <- function(...) .acl_profile_model(..., .pool = pool)
  }
  reference_checked <- FALSE
  refit <- function(values) {
    p <- profile_grid(fit, "mean_log_R", values, scale = "internal", ncores = ncores)
    # The first batch checked a fit of another version or an unverified recipe
    # against its original objective. Later batches of this search use the
    # same implementation, so mark this local copy as checked.
    if (is.list(fit$recipe) && !isTRUE(reference_checked)) {
      fit$recipe$provenance <<- NULL
      fit$recipe$versions <<- .acl_profile_versions()
      fit$recipe$implementation <<- .acl_implementation(fit$recipe$model)
      reference_checked <<- TRUE
    }
    g <- p$grid
    if (fast && any(!is.finite(g$delta_nll) | g$delta_nll < -1e-6))
      retry("A profile refit failed or improved on the original optimum.")
    if (any(!is.finite(g$delta_nll)))
      stop("A profile fit of mean_log_R failed: ", paste(stats::na.omit(g$error), collapse = "; "),
           call. = FALSE)
    if (any(g$delta_nll < -1e-6))
      stop("A profile fit of mean_log_R has a lower objective than the fit, so the fit is not at ",
           "the optimum. Refit before computing the interval.", call. = FALSE)
    bound <- if (length(p$fits) == nrow(g)) vapply(p$fits, at_bound, character(1)) else rep("", nrow(g))
    only <- nzchar(bound)
    if (any(only)) only[only] <- vapply(p$fits[only], bound_only, logical(1))
    data.frame(value = g$internal_value,
      r = sign(mu - g$internal_value) * sqrt(pmax(0, 2 * g$delta_nll)),
      numerical_ok = g$numerical_ok %in% TRUE, at_bound = unname(bound),
      bound_only = unname(only), issues = g$issues %||% "")
  }
  evaluate <- function(values) {
    values <- setdiff(unique(inside(values)), points$value)
    if (length(values)) points <<- rbind(points, refit(values))
    invisible(NULL)
  }
  k <- c(1, 2, 3, 4, 6, 10)
  evaluate(c(mu - k * se, mu + k * se))
  # Expand only a side that has not crossed the cutoff. A finite search
  # cannot show that the likelihood stays below the cutoff indefinitely.
  for (radius in c(20, 40, 80, 160, 320)) {
    missing <- vapply(direction, function(sign)
      abs(points$r[which.max(sign * points$value)]) < cutoff, logical(1))
    more <- setdiff(inside(mu + direction[missing] * radius * se), points$value)
    if (!length(more)) break
    evaluate(more)
  }

  # A failed delta method can make ALSCL switch from the length algorithm
  # to the original algorithm. Also check the first point outside the
  # cutoff on each side of the initial grid before accepting that bracket.
  outer <- integer()
  if (fast && identical(fit$algorithm, "length")) {
    for (sign in direction) {
      distance <- sign * (points$value - mu)
      beyond <- which(distance > 0 & abs(points$r) >= cutoff)
      if (length(beyond)) outer <- c(outer, beyond[which.min(distance[beyond])])
    }
  }
  # Invert each side independently. The refits at the proposed endpoints
  # are used both for the next interpolation and to check the final result.
  # On a unimodal profile, a point higher than a more distant refit is
  # likely a local optimum. Discard it and flatten smaller reversals.
  adjusted <- FALSE
  locate <- function(sign) {
    distance <- (points$value - mu) * sign
    i <- which(distance >= 0)
    i <- i[order(distance[i])]
    root <- abs(points$r[i])
    envelope <- rev(cummin(rev(root)))
    keep <- root - envelope <= 1e-6
    if (!all(keep)) adjusted <<- TRUE
    i <- i[keep]
    r <- envelope[keep]
    if (max(r) < cutoff)
      return(list(index = i[length(i)], open = TRUE, next_value = NA_real_))
    j <- which(r >= cutoff)[1L]
    a <- i[j - 1L]
    b <- i[j]
    candidate <- i[distance[i] > 0]
    best <- candidate[which.min(abs(abs(points$r[candidate]) - cutoff))]
    if (abs(abs(points$r[best]) - cutoff) <= min(1e-7, cutoff * 1e-5))
      return(list(index = best, open = FALSE, next_value = NA_real_))
    # Secant step from the two closest distinct ordinates. If it leaves
    # the bracket or stalls, bisect the bracket instead.
    o <- order(abs(r - cutoff))
    near <- o[!duplicated(r[o])][1:2]
    v <- points$value[i[near]]
    trial <- v[1L] + diff(v) * (cutoff - r[near[1L]]) / diff(r[near])
    if (!is.finite(trial) || sign * (trial - points$value[a]) <= 0 ||
        sign * (trial - points$value[b]) >= 0 || trial %in% points$value)
      trial <- mean(points$value[c(a, b)])
    list(index = best, open = FALSE, next_value = trial)
  }
  for (step in 0:18) {
    sides <- lapply(direction, locate)
    trial <- vapply(sides, `[[`, numeric(1), "next_value")
    trial <- setdiff(trial[is.finite(trial)], points$value)
    if (!length(trial) || step == 18L) break
    evaluate(trial)
  }

  index <- vapply(sides, `[[`, integer(1), "index")
  open <- vapply(sides, `[[`, logical(1), "open")
  # Refit endpoints (including finite search limits) and suspect points.
  # Row names depend on batch size. Compare the actual columns exactly.
  checked <- seq_len(nrow(points))[-1L]
  if (fast) {
    checked <- setdiff(unique(c(index, outer, which(!points$numerical_ok | nzchar(points$issues) |
                                             nzchar(points$at_bound)))), 1L)
    options(ALSCL.se_level = "full")
    if (length(checked)) {
      verified <- refit(points$value[checked])
      original <- points[checked, , drop = FALSE]
      rownames(original) <- rownames(verified) <- NULL
      # A rejected point can acquire additional reasons for failure when
      # derived SEs are computed. Keep the full explanation. A change of
      # the root, of either decision or of any bound still forces a retry.
      failed <- !original$numerical_ok & !original$bound_only
      original$issues[failed] <- verified$issues[failed]
      if (!identical(verified, original))
        retry("Full profile refits changed the likelihood or diagnostics.")
      points[checked, ] <- verified
    }
  }
  info <- list(method = if (fast) "auto" else "full", full_values = sort(points$value[checked]))
  last <- points[index, ]
  gap <- abs(abs(last$r) - cutoff)
  status <- rep("verified", 2L)
  status[open] <- ifelse(last$value[open] == limits[open], "parameter_bound", "search_limit")
  status[!open & nzchar(last$at_bound)] <- "nuisance_bound"
  status[!open & gap > min(1e-3, cutoff * 1e-3)] <- "unverified"
  status[!last$bound_only & (!last$numerical_ok | nzchar(last$at_bound))] <- "refit_failed"
  unresolved <- status %in% c("unverified", "refit_failed")
  ends <- stats::setNames(last$value, names(direction))
  ends[open] <- direction[open] * Inf
  ends[unresolved] <- NA_real_
  endpoints <- data.frame(side = names(direction), status = status,
    internal_value = last$value, r = last$r, cutoff_error = gap,
    numerical_ok = last$numerical_ok, at_bound = last$at_bound, issues = last$issues)
  if (adjusted)
    warning("A profile refit of mean_log_R stopped at a higher objective than a refit farther from ",
            "the estimate and was not used. Inspect attr(result, 'profile').",
            call. = FALSE)
  bounded <- unique(unlist(strsplit(last$at_bound[!unresolved], ", ", fixed = TRUE)))
  if (length(bounded))
    warning("A profile refit at the mean_log_R endpoint or search limit has ",
            paste(bounded, collapse = ", "), " at an optimizer bound. The interval ",
            "may depend on that bound. Inspect attr(result, 'profile_endpoints').", call. = FALSE)
  if (any(unresolved))
    warning("The profile refits did not confirm the cutoff at the ",
            paste(names(direction)[unresolved], collapse = " and "),
            " endpoint of the mean_log_R interval. Check convergence diagnostics in ",
            "attr(result, 'profile_endpoints') and refit with profile_model().", call. = FALSE)
  if (any(open & !unresolved))
    warning("The profile likelihood of mean_log_R did not reach the cutoff on the ",
            paste(names(direction)[open & !unresolved], collapse = " and "),
            " side before reaching the parameter bound or the search limit (320 SE). ",
            "The interval is open there. Inspect attr(result, 'profile_endpoints').", call. = FALSE)
  points <- points[order(points$value), ]
  rownames(points) <- NULL
  list(interval = ends, cutoff = cutoff, n = n, points = points, endpoints = endpoints, info = info)
}
