# Retain survey design and model settings, without copying the measured index.
# This also permits calibration from an independent survey of the same design.
.acl_recruitment_design <- function(fit) {
  recipe <- .acl_recipe(fit)
  args <- recipe$args
  args[c("data.CatL", "silent", "output", "ncores")] <- NULL
  y <- fit$observations
  if (!is.matrix(y) || !is.numeric(y) || ncol(y) != length(fit$year))
    stop("Recruitment calibration requires the survey observations.", call. = FALSE)
  list(model = recipe$model, year = fit$year, age = fit$age, length = fit$len_mid,
       mask = is.finite(y) & y > 0, zeros = !is.na(y) & y == 0,
       free = names(fit$opt$par), settings = args)
}

# self_test() reports exp(mean_log_R) and its delta-method SE. Undo that
# transformation to obtain the internal studentized error of each refit.
.acl_recruitment_pivot <- function(st, design, level, starts, lower, templates) {
  if (!inherits(st, "alscl_self_test") || !identical(st$settings$process, "resample") ||
      !identical(st$settings$start, "original") || !isTRUE(st$settings$preserve_missing) ||
      !isTRUE(st$settings$nstarts == starts))
    stop("calibration needs self_test() with process = \"resample\", original starts, ",
         "the same nstarts and the original observation mask.", call. = FALSE)
  if (!identical(st$simulation$recruitment_design, design) ||
      !identical(st$simulation$source_implementation$model_sources, templates))
    stop("The calibration survey design or model settings differ from this fit. ",
         "Run self_test() with the current package and matching settings.", call. = FALSE)
  x <- st$parameters[st$parameters$parameter == "mean_log_R", , drop = FALSE]
  m <- nrow(x)
  if (!m || m != st$settings$nsim || anyDuplicated(x$replicate) ||
      !identical(x$replicate, st$replicates$replicate) ||
      !identical(x$numerical_ok, st$replicates$numerical_ok) || anyNA(x$numerical_ok))
    stop("The calibration refit records are incomplete or inconsistent.", call. = FALSE)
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
    stop("Invalid estimates or standard errors in the calibration refits.", call. = FALSE)
  z <- with(x, abs(log(estimate) - log(truth)) * estimate / std_error)
  if (any(!is.finite(z)))
    stop("Nonfinite standardized errors in the calibration refits.", call. = FALSE)
  # Do not interpolate past the observed tail. For exchangeable absolute
  # errors the rank of one new error among m_valid + 1 is uniform.
  valid <- length(z)
  rank <- ceiling((valid + 1) * level)
  if (rank > valid)
    stop("Too few passing calibration refits at this confidence level (", valid,
         " of ", m, "). Review the failures or increase nsim.", call. = FALSE)
  k <- sort(z, partial = rank)[rank]
  if (!is.finite(k) || k <= 0)
    stop("Degenerate recruitment calibration. Review the simulated refits.", call. = FALSE)
  data.frame(rho = rho, attempts = m, passed = valid,
             rank = rank, critical = k)
}

.acl_recruitment_bootstrap <- function(fit, calibration, level) {
  if (!.acl_numerical_ok(fit))
    stop("Recruitment calibration requires a fit that passes the numerical checks.", call. = FALSE)
  if (!all(c("mean_log_R", "logit_log_R") %in% names(fit$opt$par)))
    stop("Recruitment calibration requires estimated mean_log_R and logit_log_R.", call. = FALSE)
  if (inherits(calibration, "alscl_self_test")) calibration <- list(calibration)
  if (!is.list(calibration) || !length(calibration) || is.data.frame(calibration))
    stop("Supply calibration from one or more resampled self_test() runs.", call. = FALSE)
  design <- .acl_recruitment_design(fit)
  result <- do.call(rbind, lapply(calibration, .acl_recruitment_pivot,
      design = design, level = level, starts = fit$nstarts,
      lower = if (.acl_scale_settings(fit)$symmetric) -1 else 0,
      templates = fit$recipe$implementation$model_sources))
  if (any(result$passed - result$rank < 5L))
    warning("Fewer than five passing refits above a calibration rank. ",
            "Increase nsim to assess tail stability.", call. = FALSE)
  if (any(result$passed < result$attempts / 2))
    warning("Fewer than half the calibration refits passed in at least one scenario. ",
            "Coverage is conditional on passing the numerical checks.", call. = FALSE)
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

.acl_recruitment_profile <- function(fit, level, ncores = 1L) {
  free <- names(fit$opt$par)
  if (!"mean_log_R" %in% free)
    stop("The profile interval requires an estimated mean_log_R.", call. = FALSE)
  if (length(free) < 2L)
    stop("The profile interval requires at least one other estimated parameter.", call. = FALSE)
  if (!.acl_numerical_ok(fit))
    stop("The profile interval requires a fit that passes the numerical checks.", call. = FALSE)
  n <- length(fit$year)
  if (n < 2L)
    stop("The profile interval requires at least two time steps.", call. = FALSE)
  cov <- fit$vcov
  se <- if (is.matrix(cov) && "mean_log_R" %in% rownames(cov)) sqrt(cov["mean_log_R", "mean_log_R"]) else NA
  if (!is.finite(se) || se <= 0)
    stop("The profile interval requires a finite standard error of mean_log_R.", call. = FALSE)
  mu <- fit$opt$par[["mean_log_R"]]
  cutoff <- .acl_recruitment_profile_cutoff(n, level)
  bounds <- .acl_fit_bounds(fit)
  if (is.null(bounds))
    stop("Original optimizer bounds are unavailable.", call. = FALSE)
  inside <- function(v) pmin(pmax(v, bounds$lower$mean_log_R + 1e-8),
                             bounds$upper$mean_log_R - 1e-8)
  points <- data.frame(value = mu, r = 0, numerical_ok = TRUE, at_bound = "")
  # Parameters of a profile refit at one of the optimizer bounds of the fit.
  at_bound <- function(g) {
    pl <- if (is.list(g)) g$par_low_up
    if (!is.matrix(pl) || !all(c("estimate", "lower", "upper") %in% colnames(pl))) return("")
    hit <- pl[, "estimate"] - pl[, "lower"] <= 1e-7 | pl[, "upper"] - pl[, "estimate"] <= 1e-7
    paste(unique(rownames(pl)[hit %in% TRUE]), collapse = ", ")
  }
  evaluate <- function(values) {
    values <- setdiff(unique(inside(values)), points$value)
    if (!length(values)) return(invisible(NULL))
    p <- profile_model(fit, "mean_log_R", values, scale = "internal", ncores = ncores)
    g <- p$grid
    if (any(!is.finite(g$delta_nll)))
      stop("A profile fit of mean_log_R failed: ", paste(stats::na.omit(g$error), collapse = "; "),
           call. = FALSE)
    if (any(g$delta_nll < -1e-6))
      stop("A profile fit of mean_log_R has a lower objective than the fit, so the fit is not at ",
           "the optimum. Refit before computing the interval.", call. = FALSE)
    bound <- if (length(p$fits) == nrow(g)) vapply(p$fits, at_bound, character(1)) else rep("", nrow(g))
    points <<- rbind(points, data.frame(value = g$internal_value,
      r = sign(mu - g$internal_value) * sqrt(pmax(0, 2 * g$delta_nll)),
      numerical_ok = g$numerical_ok %in% TRUE, at_bound = unname(bound)))
    invisible(NULL)
  }
  k <- c(1, 2, 3, 4, 6, 10)
  evaluate(c(mu - k * se, mu + k * se))
  adjusted <- FALSE
  solve <- function() {
    o <- order(points$value); v <- points$value[o]; r <- points$r[o]
    # A refit that stops at a local optimum gives too large an |r|. For a
    # unimodal profile, |r| at a point is at most |r| at any point farther
    # from the estimate, so drop points that exceed a farther one.
    low <- v < mu; high <- v > mu
    envelope <- r
    envelope[low] <- cummin(r[low])
    envelope[high] <- rev(cummax(rev(r[high])))
    consistent <- abs(envelope - r) <= 1e-6
    if (!all(consistent)) adjusted <<- TRUE
    # Flatten reversals below the tolerance as well. Feeding even a tiny
    # reversal to the inverse Hyman spline breaks its monotonicity check.
    v <- v[consistent]; r <- envelope[consistent]
    # On a plateau, keep the point nearest the estimate.
    ord <- order(abs(v - mu))
    keep <- logical(length(v)); keep[ord] <- !duplicated(signif(r[ord], 10))
    v <- v[keep]; r <- r[keep]
    # r decreases with mu; invert with a monotone spline through the points.
    f <- stats::splinefun(rev(r), rev(v), method = "hyman")
    c(lower = if (max(r) >= cutoff) f(cutoff) else -Inf,
      upper = if (min(r) <= -cutoff) f(-cutoff) else Inf)
  }
  ends <- solve()
  for (round in 1:3) {
    open <- !is.finite(ends)
    target <- ends[!open]
    if (!length(target)) break
    near <- vapply(target, function(e) {
      i <- which.min(abs(points$value - e)); abs(abs(points$r[i]) - cutoff) < 1e-3 &&
        abs(points$value[i] - e) < 1e-4 * se
    }, logical(1))
    if (all(near)) break
    evaluate(target[!near])
    ends <- solve()
  }
  nearest <- vapply(ends, function(e) if (is.finite(e)) which.min(abs(points$value - e)) else NA_integer_,
                    integer(1))
  used <- points$numerical_ok[nearest]
  failed <- nearest[!is.na(used) & !used]
  bounded <- unique(unlist(strsplit(points$at_bound[failed], ", ", fixed = TRUE)))
  if (adjusted)
    warning("A profile refit of mean_log_R stopped at a higher objective than a refit farther from ",
            "the estimate and was not used. Inspect attr(result, \"profile\").",
            call. = FALSE)
  if (length(failed) && length(bounded) && all(nzchar(points$at_bound[failed])))
    warning("At an endpoint of the mean_log_R interval, the profile refit has ",
            paste(bounded, collapse = ", "), " at an optimizer bound, so the interval ",
            "depends on that bound. Inspect attr(result, \"profile\").", call. = FALSE)
  else if (length(failed))
    warning("A profile fit at an endpoint of the mean_log_R interval fails the numerical checks. ",
            "Inspect attr(result, \"profile\").", call. = FALSE)
  # A failed refit outside the interpolated endpoint can force the spline
  # to cross the cutoff even when the nearest point inside it passes.
  # Do not report such an endpoint as if its likelihood had been verified.
  unresolved <- is.finite(ends) & abs(abs(points$r[nearest]) - cutoff) > 1e-3
  if (any(unresolved))
    warning("The profile refits did not confirm the cutoff at the ",
            paste(c("lower", "upper")[unresolved], collapse = " and "),
            " endpoint of the mean_log_R interval. Check the profile near the endpoint ",
            "with profile_model() before using the interval.", call. = FALSE)
  if (any(!is.finite(ends)))
    warning("The profile likelihood of mean_log_R does not reach the cutoff within ",
            "10 standard errors or the parameter bounds on the ",
            paste(c("lower", "upper")[!is.finite(ends)], collapse = " and "),
            " side, so the interval is open there. The data do not bound mean_log_R; ",
            "fix or constrain the recruitment correlation.", call. = FALSE)
  points <- points[order(points$value), ]
  rownames(points) <- NULL
  list(interval = ends, cutoff = cutoff, points = points)
}
