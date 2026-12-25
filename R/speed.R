#' Speed settings for model fitting
#'
#' Sets how \code{\link{run_acl}}, \code{\link{run_alscl}} and the functions
#' built on them (\code{\link{retro_model}}, \code{\link{sim_acl}}) evaluate
#' the model and compute standard errors. Arguments left out keep their
#' current value. \code{\link{alscl_speed_info}} shows what the current
#' settings mean on this computer.
#'
#' @param sd_cores \code{"auto"} or a positive integer, the number of cores
#'   used within one fit to compute standard errors. It also limits the Hessian
#'   workers of the additional Newton steps after `nlminb()` when forked
#'   processes are selected and the TMB version is checked. These steps use at
#'   most one worker per estimated fixed-effect parameter and stay sequential
#'   with one such parameter or in socket sessions. The results are identical
#'   to those of the sequential calculation. Where forked processes are safe
#'   (macOS and Linux outside GUI front-ends), the Hessian of the fixed effects
#'   (one column per task) and the delta-method variance of each ADREPORT
#'   quantity are computed in forked processes. Where forking is unavailable or
#'   discouraged (see \code{\link[parallel]{mclapply}}), on Windows, in GUI or
#'   embedded front-ends (R.app, RGui, RStudio, Positron) and with Apple's
#'   Accelerate BLAS, the delta method runs on socket workers when it would
#'   take more than about 3 seconds, and the Hessian is computed in the main
#'   process, because each new R process would first have to rebuild TMB's
#'   derivative tapes. The gain is then smaller. In tests in a macOS terminal,
#'   four cores made fits 1.1 to 1.4 times faster than one core with forked
#'   processes and at most 1.1 times faster with socket workers; RStudio
#'   itself and Windows were not timed. Forking is also avoided with a BLAS
#'   library that may use OpenMP threads (OpenBLAS built with OpenMP, BLIS,
#'   FlexiBLAS, Intel MKL) unless the thread settings for that library indicate
#'   one thread. Set thread limits before starting R. Only the full,
#'   per-quantity delta method uses socket workers. The optional blocked delta
#'   method runs in the main process in socket sessions. \code{"auto"} uses up
#'   to four cores and keeps one free. It counts physical cores where R can
#'   tell them from logical cores (macOS and Windows). It does not exceed the
#'   number of cores given to the job by Slurm (\code{SLURM_CPUS_PER_TASK}) or by
#'   \code{options(mc.cores = )}. This setting is separate from the
#'   \code{ncores} argument of \code{run_acl()} and \code{run_alscl()}, which
#'   sets the number of workers for several sets of starting values. When
#'   \code{retro_model()}, \code{sim_acl()} or \code{fit_scenarios()} run their
#'   fits on several workers (\code{ncores = 2} or more), each fit uses one
#'   core. With \code{ncores = 1} they fit in the main process and use this
#'   setting. Set \code{sd_cores = 1} when you run fits in your own parallel
#'   loop. Parallel standard errors are enabled for checked TMB versions
#'   1.9.21, 1.9.25 and 1.9.27; other versions use sequential standard errors
#'   until validated. Letter case does not matter.
#' @param framework Automatic-differentiation library that TMB compiles the
#'   model with. \code{"CppAD"} (default) is the default library of TMB, and
#'   with it parallel standard errors match the sequential calculation at the
#'   same parameters. \code{"TMBad"} computes the gradient of the marginal
#'   likelihood two to four times faster but gains less for the likelihood
#'   value. In the tests, whole ALSCL fits were 1.3 to 2.3 times faster than
#'   with \code{"CppAD"} and ACL fits were not faster. The results of the two
#'   libraries are not identical. In the tests in
#'   \url{https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/SPEED.md},
#'   with 5 to 13 fixed-effect parameters estimated and the default additional
#'   Newton steps, parameter estimates differed by less than 1 x 10^-11 and
#'   standard errors by less than 1 x 10^-9 (relative). Without these steps
#'   (\code{polish = FALSE}) estimates differed by up to 3 x 10^-8. A change
#'   takes effect at the next fit, which compiles the model once for each
#'   library. Letter case does not matter.
#' @details
#' TMB computes the Laplace approximation, its gradient and the delta-method
#' standard errors (Kristensen et al. 2016). Each column of the Hessian of the
#' fixed effects is a difference between two gradients (Braun 2017), as in
#' \code{\link[stats:optim]{optimHess}}. The columns can therefore be computed
#' on several cores, as in the assessment of yellowfin tuna by Magnusson et
#' al. (2023). The code that shares the delta method among several processes
#' was written for this package, and the package tests require its results to
#' be identical to those of \code{TMB::sdreport()}.
#'
#' The \code{algorithm} argument of \code{\link{run_alscl}} is a separate
#' setting. By default ALSCL sums the numbers over ages before it applies
#' growth, when M and survey catchability do not vary with age. The equations
#' by age and length are those of Zhang and Cadigan (2022), and the summed
#' equation has the same form as equation 1 of Cronin-Fine and Punt (2021), a
#' size-structured model without ages. This use of the sum to shorten a fit was
#' developed for this package; no publication that describes it was found. The
#' speed article gives the derivation, and the package tests check it.
#' @return The previous settings, invisibly, so that \code{options(old)}
#'   restores them.
#' @references
#' Braun, M. (2017). sparseHessianFD: An R package for estimating sparse
#' Hessian matrices. Journal of Statistical Software, 82(10), 1-22.
#' \doi{10.18637/jss.v082.i10}
#'
#' Cronin-Fine, L. and Punt, A. E. (2021). Modeling time-varying selectivity
#' in size-structured assessment models. Fisheries Research, 239, 105927.
#' \doi{10.1016/j.fishres.2021.105927}
#'
#' Kristensen, K., Nielsen, A., Berg, C. W., Skaug, H. and Bell, B. M. (2016).
#' TMB: Automatic differentiation and Laplace approximation. Journal of
#' Statistical Software, 70(5), 1-21. \doi{10.18637/jss.v070.i05}
#'
#' Magnusson, A., Day, J., Teears, T., Hampton, J., Davies, N. et al.
#' (2023). Stock assessment of yellowfin tuna in the western and central
#' Pacific Ocean: 2023. WCPFC-SC19-2023/SA-WP-04.
#' \url{https://meetings.wcpfc.int/node/19352}
#'
#' Zhang, F. and Cadigan, N. G. (2022). An age- and length-structured
#' statistical catch-at-length model for hard-to-age fisheries stocks. Fish
#' and Fisheries, 23(5), 1121-1135. \doi{10.1111/faf.12673}
#' @seealso \code{\link{alscl_speed_info}}; the user guide
#'   \url{https://fanzhang-lab-shou.github.io/ALSCL/articles/speed.html}.
#' @examples
#' old <- alscl_speed(sd_cores = 1)  # sequential standard errors
#' alscl_speed(framework = "TMBad")  # faster, results not identical
#' options(old)
#' @export
alscl_speed <- function(sd_cores = getOption("ALSCL.sd_cores", "auto"),
                        framework = getOption("ALSCL.framework", "CppAD")) {
  sd_cores <- .acl_canonical(sd_cores, "auto")
  .acl_check_cores(sd_cores, "sd_cores")
  framework <- .acl_match_choice(framework, c("CppAD", "TMBad"), "framework", partial = TRUE)
  invisible(options(ALSCL.sd_cores = sd_cores, ALSCL.framework = framework))
}

#' Show how fits will use the speed settings
#'
#' Reports the speed settings of \code{\link{alscl_speed}} and what they mean
#' in this R session, including the maximum core count for standard errors,
#' how the work is shared and which automatic-differentiation library is used. Use
#' it to check that a session gets the expected speed-up, and to record the
#' settings together with results. After a fit, \code{fit$sd_info} records
#' what was actually done for standard errors;
#' \code{fit$refinement$hessian_calculations} records each Hessian of the
#' additional Newton steps.
#'
#' @return A data frame with columns \code{item} and \code{value}, of class
#'   \code{"alscl_speed_info"}, which prints as a list of settings.
#' @examples
#' alscl_speed_info()
#' @export
alscl_speed_info <- function() {
  setting <- getOption("ALSCL.sd_cores", "auto")
  cores <- .acl_cores(setting)
  backend <- .acl_sd_backend()
  min_seconds <- .acl_socket_threshold()
  level <- .acl_se_level()
  delta <- .acl_delta_method()
  checked <- .acl_tmb_supported()
  work <- if (level == "hessian") "fixed-effect Hessian only"
    else if (delta == "blocked" && checked) "Hessian and blocked delta method"
    else "Hessian and delta method"
  reason <- .acl_sd_reason(cores, backend, supported = checked)
  sd_cores <- if (checked) cores else 1L
  if (level == "none") {
    sd_cores <- 0L
    method <- "skipped"
    reason <- 'options(ALSCL.se_level = "none") skips the standard-error calculation'
  } else if (sd_cores <= 1L) {
    method <- paste0("sequential (", work, ")")
  } else if (backend == "fork") {
    method <- sprintf("forked processes on %d cores: %s", cores, work)
  } else if (level == "hessian" || delta == "blocked") {
    sd_cores <- 1L
    method <- paste0("sequential (", work, ")")
    reason <- "only the full, per-quantity delta method can use socket workers"
  } else {
    method <- sprintf(paste("Hessian in the main process, delta method on up to %d socket workers",
                             "for at least two remaining quantities and an estimated time of at least %s s"),
                      cores, format(min_seconds))
  }
  framework <- .acl_framework()
  refinement <- if (cores > 1L && checked && backend == "fork")
    sprintf("up to %d forked processes, limited by the number of free fixed effects", cores)
    else "sequential"
  info <- data.frame(stringsAsFactors = FALSE,
    item = c("sd_cores setting", "cores for standard errors", "standard errors computed by",
             "Hessian, additional Newton steps", "reason", "framework", "cross-version numerical identity", "TMB version"),
    value = c(format(setting), sd_cores, method, refinement, reason, framework,
              "not guaranteed across package versions (the additional Newton steps can change estimates at numerical precision)",
              paste0(utils::packageVersion("TMB"),
                     if (checked) " (checked)" else " (not checked: parallel standard errors disabled)")))
  class(info) <- c("alscl_speed_info", class(info))
  info
}

#' @export
print.alscl_speed_info <- function(x, ...) {
  cat("ALSCL speed settings\n")
  cat(sprintf("  %-34s %s\n", paste0(x$item, ":"), x$value), sep = "")
  invisible(x)
}

.acl_framework <- function() {
  choice <- getOption("ALSCL.framework", "CppAD")
  position <- .acl_choice_position(choice, c("CppAD", "TMBad"), partial = TRUE)
  if (!is.character(choice) || length(choice) != 1L || is.na(choice) || position == 0L)
    stop("options(ALSCL.framework = ) must be \"CppAD\" or \"TMBad\".", call. = FALSE)
  c("CppAD", "TMBad")[position]
}

# Settings for socket workers that fit models themselves: the same AD
# library as the main process, and sequential standard errors, because the
# workers already run in parallel.
.acl_worker_options <- function() list(ALSCL.framework = .acl_framework(), ALSCL.sd_cores = 1L)

# How much of the standard-error step a fit runs. Internal setting, read from
# options(ALSCL.se_level = ):
#   "full"    (default) the covariance of the fixed effects and the
#             delta-method standard errors of all ADREPORT quantities;
#   "hessian" the covariance of the fixed effects and the positive-definite
#             check only (TMB::sdreport(skip.delta.method = TRUE)); standard
#             errors of ADREPORT quantities are NA;
#   "none"    nothing; the fit has no covariance and no Hessian check.
# Batch workflows that discard standard errors scope a reduced level around
# their fits. .acl_cluster_lapply() passes the level to socket workers. The
# level is not stored in the fit recipe, so refit_model() uses the session's.
.acl_se_levels <- c("full", "hessian", "none")
.acl_se_level <- function(x = getOption("ALSCL.se_level", "full")) {
  if (!is.character(x) || length(x) != 1L || is.na(x) || !x %in% .acl_se_levels)
    stop("options(ALSCL.se_level = ) must be \"full\", \"hessian\" or \"none\".", call. = FALSE)
  x
}

# How the delta method is computed. Internal setting, read from
# options(ALSCL.delta_method = ): "exact" (default) repeats TMB's calculation
# for each ADREPORT quantity and is identical to TMB::sdreport(); "blocked"
# is faster and agrees to rounding error (see .acl_delta_blocked()).
.acl_delta_method <- function(x = getOption("ALSCL.delta_method", "exact")) {
  if (!is.character(x) || length(x) != 1L || is.na(x) || !x %in% c("exact", "blocked"))
    stop("options(ALSCL.delta_method = ) must be \"exact\" or \"blocked\".", call. = FALSE)
  x
}

.acl_socket_threshold <- function(x = getOption("ALSCL.sd_socket_min_seconds", 3)) {
  if (!is.numeric(x) || length(x) != 1L || !is.null(dim(x)) || !is.finite(x) || x < 0)
    stop("options(ALSCL.sd_socket_min_seconds = ) must be one finite nonnegative number.",
         call. = FALSE)
  x
}

# Validate every speed option once, with the message of the option at fault.
# A fit calls this before the additional Newton steps, whose Hessian step would
# otherwise report a malformed option as an unusable Hessian.
.acl_check_speed_options <- function() {
  .acl_framework()
  .acl_cores()
  choice <- getOption("ALSCL.sd_backend", "auto")
  # Unambiguous abbreviations in any letter case are accepted, as by
  # .acl_sd_backend(), which reads the option for the fits.
  if (!is.character(choice) || length(choice) != 1L || is.na(choice) ||
      .acl_choice_position(choice, c("auto", "fork", "socket"), partial = TRUE) == 0L)
    stop("options(ALSCL.sd_backend = ) must be \"auto\", \"fork\" or \"socket\".", call. = FALSE)
  .acl_se_level()
  .acl_delta_method()
  .acl_socket_threshold()
  invisible(TRUE)
}

.acl_check_cores <- function(x, name) {
  ok <- identical(x, "auto") ||
    (is.numeric(x) && length(x) == 1L && is.finite(x) && x >= 1 &&
     x <= .Machine$integer.max && x == round(x))
  if (!ok) stop(name, " must be \"auto\" or a positive integer.", call. = FALSE)
  invisible(x)
}

# Whether forked processes are safe, and why not. ?parallel::mclapply
# discourages forking in GUI and embedded front-ends and with multithreaded
# libraries in the parent process; Apple's Accelerate BLAS is multithreaded.
.acl_fork_ok <- "forked processes are safe here (macOS or Linux outside a GUI front-end)"
# A BLAS library that runs OpenMP threads can deadlock in a forked child (GNU
# OpenMP does not survive fork()). The file name tells which libraries may do
# so: OpenBLAS built with OpenMP, BLIS, FlexiBLAS (its default backend is
# often OpenMP OpenBLAS) and Intel MKL (with the GNU threading layer). OpenBLAS
# built with pthreads shuts its threads down before a fork and stays eligible.
.acl_blas_variables <- c("OMP_NUM_THREADS", "OPENBLAS_NUM_THREADS", "MKL_NUM_THREADS",
  "BLIS_NUM_THREADS", "OPENBLAS_DEFAULT_NUM_THREADS", "MKL_DOMAIN_NUM_THREADS",
  "BLIS_NT", "BLIS_JC_NT", "BLIS_KC_NT", "BLIS_IC_NT", "BLIS_JR_NT", "BLIS_IR_NT")
.acl_blas_thread_limit <- function() Sys.getenv(.acl_blas_variables)

# An unrelated library's thread setting says nothing about the active BLAS.
# Use the library's own controls first. If the backend or more specific
# overrides are ambiguous, prefer socket workers.
.acl_blas_fork_ok <- function(library_name, threads) {
  if (is.null(names(threads))) names(threads) <- .acl_blas_variables[seq_along(threads)]
  values <- threads[!is.na(threads) & nzchar(threads)]
  one <- function(keys) {
    selected <- intersect(keys, names(values))
    length(selected) > 0L && values[[selected[1L]]] == "1"
  }
  matches <- function(pattern) isTRUE(grepl(pattern, library_name, ignore.case = TRUE))
  if (matches("flexiblas"))
    return(one("OMP_NUM_THREADS") && all(values == "1"))
  omp_ok <- !"OMP_NUM_THREADS" %in% names(values) || one("OMP_NUM_THREADS")
  if (matches("mkl"))
    return(omp_ok && !"MKL_DOMAIN_NUM_THREADS" %in% names(values) &&
           one(c("MKL_NUM_THREADS", "OMP_NUM_THREADS")))
  if (matches("blis"))
    return(omp_ok && all(values[grepl("^BLIS_.._NT$", names(values))] == "1") &&
           one(c("BLIS_NUM_THREADS", "BLIS_NT", "OMP_NUM_THREADS")))
  # OPENBLAS_NUM_THREADS governs non-OpenMP builds. An unspecified build
  # may use OpenMP. A pthread build shuts its threads down before fork().
  if (matches("openblas") && !matches("openblas[-_]?pthread|openblasp"))
    return(one("OMP_NUM_THREADS") &&
           all(values[names(values) == "OPENBLAS_DEFAULT_NUM_THREADS"] == "1"))
  TRUE
}

.acl_fork_reason <- function(os = .Platform$OS.type, gui = .Platform$GUI,
                             front_ends = Sys.getenv(c("RSTUDIO", "POSITRON")),
                             blas = tryCatch(extSoftVersion()[["BLAS"]], error = function(e) ""),
                             threads = .acl_blas_thread_limit()) {
  if (!identical(os, "unix")) return("Windows: forked processes are not available, so socket workers are used")
  if (gui %in% c("AQUA", "Rgui", "RStudio") || any(front_ends == "1"))
    return("GUI front-end (R.app, RGui, RStudio or Positron): forking is discouraged, so socket workers are used")
  if (isTRUE(grepl("Accelerate|vecLib", blas)))
    return("Apple's Accelerate BLAS is multithreaded: forking is discouraged, so socket workers are used")
  library_name <- paste(basename(dirname(blas)), basename(blas))
  if (!.acl_blas_fork_ok(library_name, threads))
    return(paste("the BLAS library may run OpenMP threads: forking is discouraged, so socket workers are used",
                 "(check OMP_NUM_THREADS=1 and library-specific limits before starting R)"))
  .acl_fork_ok
}
.acl_fork_safe <- function(os = .Platform$OS.type, gui = .Platform$GUI,
                           front_ends = Sys.getenv(c("RSTUDIO", "POSITRON")),
                           blas = tryCatch(extSoftVersion()[["BLAS"]], error = function(e) ""),
                           threads = .acl_blas_thread_limit())
  identical(.acl_fork_reason(os, gui, front_ends, blas, threads), .acl_fork_ok)

# The reason shown by alscl_speed_info(), for the backend that fits will use.
# `automatic` is the reason for the automatic choice; an override through
# options(ALSCL.sd_backend = ) is named when it changes that choice.
.acl_sd_reason <- function(cores, backend, choice = getOption("ALSCL.sd_backend", "auto"),
                           supported = .acl_tmb_supported(), automatic = .acl_fork_reason()) {
  if (cores <= 1L) return("one core for standard errors, so no parallel workers are started")
  if (!supported)
    return("this TMB version was not checked against the parallel calculation, so TMB::sdreport() is used")
  fork_auto <- identical(automatic, .acl_fork_ok)
  if (identical(choice, "auto") || (backend == "fork") == fork_auto) return(automatic)
  if (backend == "fork")
    return(paste0("options(ALSCL.sd_backend = \"fork\") is set, so forked processes are used; the automatic ",
                  "choice would be socket workers (", sub(", so socket workers are used.*$", "", automatic), ")"))
  paste0("options(ALSCL.sd_backend = \"socket\") is set, so socket workers are used; the automatic ",
         "choice would be forked processes")
}

# R CMD check limits a package to two simultaneous processes when
# _R_CHECK_LIMIT_CORES_ is set (parallel's .check_ncores()). Every worker
# count passes through this limit, so checks never fail on it.
.acl_core_limit <- function(check = Sys.getenv("_R_CHECK_LIMIT_CORES_", "")) {
  check <- tolower(check)
  if (nzchar(check) && check != "false") 2L else .Machine$integer.max
}
.acl_workers <- function(n) as.integer(min(n, .acl_core_limit()))

# Cores that this R process was given: the Slurm allocation of the task
# (SLURM_CPUS_PER_TASK) and the user's limit for forked processes
# (options(mc.cores = )). parallel::detectCores() reports the cores of the
# whole node and knows neither. NA when neither is set.
.acl_core_allocation <- function(slurm = Sys.getenv("SLURM_CPUS_PER_TASK", ""),
                                 mc = getOption("mc.cores")) {
  count <- function(x) {
    x <- suppressWarnings(as.numeric(x))
    if (length(x) == 1L && is.finite(x) && x >= 1) floor(x) else NA_real_
  }
  limits <- c(count(slurm), if (!is.null(mc)) count(mc))
  limits <- limits[!is.na(limits)]
  if (length(limits)) as.integer(min(limits, .Machine$integer.max)) else NA_integer_
}

# Resolve a core request to an integer. "auto" uses up to four cores, keeps
# one of the detected cores free and stays within the cores given to this
# process (.acl_core_allocation()). detectCores(logical = FALSE) counts
# physical cores on macOS and Windows; on Linux it counts logical cores.
.acl_cores <- function(x = getOption("ALSCL.sd_cores", "auto"),
                       allocation = .acl_core_allocation(),
                       detected = parallel::detectCores(logical = FALSE)) {
  .acl_check_cores(x, "sd_cores")
  if (!identical(x, "auto")) return(.acl_workers(x))
  if (is.na(detected)) detected <- parallel::detectCores()
  available <- c(detected - 1L, allocation)
  available <- available[!is.na(available)]
  if (!length(available)) return(1L)
  .acl_workers(max(1L, min(4L, available)))
}

# How standard errors run in parallel: "fork" (forked processes for the
# Hessian and the delta method) where forking is safe, otherwise "socket"
# (socket workers for the delta method only; see .acl_delta_socket()).
# options(ALSCL.sd_backend = "fork" or "socket") overrides the choice; fork
# is never used on Windows.
.acl_sd_backend <- function(fork_safe = .acl_fork_safe(),
                            choice = getOption("ALSCL.sd_backend", "auto")) {
  choice <- .acl_match_choice(choice, c("auto", "fork", "socket"), "options(ALSCL.sd_backend = )", partial = TRUE)
  if (choice == "fork" && .Platform$OS.type != "unix") choice <- "socket"
  if (choice != "auto") return(choice)
  if (fork_safe) "fork" else "socket"
}

# TMB versions whose sdreport() the parallel delta method was checked
# against; tests/testthat/test-speed.R compares the two with identical().
# Other versions use TMB::sdreport() itself. To add a version, run the tests
# with it installed.
.acl_tmb_checked <- c("1.9.21", "1.9.25", "1.9.27")
.acl_tmb_supported <- function(version = utils::packageVersion("TMB"))
  as.character(version) %in% .acl_tmb_checked

.acl_parallel_error <- function(message)
  structure(class = c("acl_parallel_error", "error", "condition"),
            list(message = message, call = NULL))

# parallel::mclapply() that fails loudly: a failure to fork, a worker error
# or a worker killed by the system becomes an error of class
# "acl_parallel_error" instead of a silently missing element.
.acl_mclapply <- function(X, FUN, ncores, ...) {
  out <- tryCatch(withCallingHandlers(
    parallel::mclapply(X, FUN, ..., mc.cores = ncores, mc.preschedule = TRUE),
    warning = function(w) {
      # With prescheduled jobs and no affinity list, mclapply's own warnings
      # summarize missing or failed results. Report the worker's reason below.
      if (identical(conditionCall(w)[[1L]], quote(parallel::mclapply)))
        invokeRestart("muffleWarning")
    }), error = function(e) stop(.acl_parallel_error(conditionMessage(e))))
  bad <- vapply(out, function(z) is.null(z) || inherits(z, "try-error"), logical(1))
  if (any(bad)) {
    z <- out[bad][[1]]
    reason <- "a worker returned no result"
    if (inherits(z, "try-error")) {
      # A fatal error in the fork wrapper has text but no condition attribute.
      err <- attr(z, "condition", exact = TRUE)
      reason <- if (inherits(err, "condition")) conditionMessage(err) else as.character(z)
    }
    stop(.acl_parallel_error(reason))
  }
  out
}

# The mean and SD of length at the first age require t0 < min(age).
# Keep optimHess's usual step except when the positive probe would reach
# that age. The margin is measured on the optimizer scale in both models.
.acl_hessian_steps <- function(obj, par) {
  step <- rep(1e-3, length(par))
  i <- which(names(par) %in% c("t0", "log_t0"))
  if (!length(i)) return(step)
  data <- obj$env$data
  if (!length(data$age)) return(step)
  age <- min(data$age)
  edge <- if (names(par)[i] == "t0") age else log(age - (data$t0_lower %||% 0))
  if (par[i] + step[i] >= edge) {
    step[i] <- min(1e-5, (edge - par[i]) / 4)
    if (step[i] <= 0 || par[i] + step[i] == par[i])
      stop("Insufficient space below the recruitment age for a t0 Hessian step.", call. = FALSE)
  }
  step
}

# Check the affected diagonal at half the local step. Avoid judging a flat
# likelihood by a relative error on a value arbitrarily close to zero.
.acl_check_t0_curvature <- function(obj, par, steps, H) {
  i <- which(steps < 1e-3)
  if (!length(i)) return(H)
  half <- steps[i] / 2
  plus <- minus <- par
  plus[i] <- par[i] + half
  minus[i] <- par[i] - half
  finer <- (obj$gr(plus)[i] - obj$gr(minus)[i]) / (2 * half)
  coarse <- H[i, i]
  if (!is.finite(coarse) || !is.finite(finer) || plus[i] == par[i] || minus[i] == par[i] ||
      abs(finer - coarse) > .001 * max(1, abs(finer), abs(coarse)))
    stop("Unstable Hessian for t0 near the recruitment age at two step sizes.", call. = FALSE)
  H
}

.acl_sequential_hessian <- function(obj, par, steps = .acl_hessian_steps(obj, par)) {
  H <- stats::optimHess(par, obj$fn, obj$gr, control = list(ndeps = steps))
  .acl_check_t0_curvature(obj, par, steps, H)
}

# stats::optimHess(par, obj$fn, obj$gr) with its columns computed in
# parallel. R's C routine (optimhess) reuses one parameter vector: after
# column j it resets coordinate j to ((p + eps) - 2 eps) + eps, which can
# differ from p in the last bit, and later columns see that value. With
# random effects, every gradient call starts the inner optimisation from
# obj$env$last.par.best, which gradient calls do not change, so each column
# starts from the same point as in the sequential calculation. The result is
# identical to optimHess().
.acl_optimhess <- function(obj, par, ncores) {
  eps <- .acl_hessian_steps(obj, par)
  drifted <- ((par + eps) - 2 * eps) + eps
  column <- function(i) {
    x <- par
    if (i > 1L) x[seq_len(i - 1L)] <- drifted[seq_len(i - 1L)]
    x[i] <- par[i] + eps[i]; g1 <- as.numeric(obj$gr(x))
    x[i] <- x[i] - 2 * eps[i]; g2 <- as.numeric(obj$gr(x))
    (g1 - g2) / (2 * eps[i])
  }
  cols <- if (ncores > 1L) .acl_mclapply(seq_along(par), column, ncores) else lapply(seq_along(par), column)
  H <- do.call(cbind, cols)
  H <- 0.5 * (H + t(H))
  if (!is.null(names(par))) dimnames(H) <- list(names(par), names(par))
  .acl_check_t0_curvature(obj, par, eps, H)
}

# Delta-method variance of ADREPORT quantity `chunk`, step by step as
# TMB::sdreport(..., getReportCovariance = FALSE) computes it (TMB 1.9.21,
# doDeltaMethod(chunk = i)). `s` holds the ADREPORT object (obj2), the
# objective's evaluation function (f), the random-effect indices (r), the
# joint mode (par), the ADREPORT values (phi), the fixed-effect covariance
# (Vtheta) and the random-effect Hessian. It uses only its arguments, base R
# and Matrix, so socket workers can run it without ALSCL.
.acl_delta_one <- function(chunk, s) {
  phi <- s$phi; r <- s$r; par <- s$par; Vtheta <- s$Vtheta; obj2 <- s$obj2; f <- s$f
  hessian.random <- s$hessian.random
  simpleCase <- is.null(r)
  w <- rep(0, length(phi))
  phiDeriv <- function(i) {
    w[i] <- 1
    obj2$env$f(par, order = 1, rangeweight = w, doforward = 0)
  }
  Dphi <- t(sapply(chunk, phiDeriv))
  phi <- phi[chunk]
  if (!is.null(r)) {
    Dphi.random <- Dphi[, r, drop = FALSE]
    Dphi.fixed <- Dphi[, -r, drop = FALSE]
    if (all(Dphi.random == 0)) {
      simpleCase <- TRUE
      Dphi <- Dphi.fixed
    }
  }
  if (simpleCase) return(Dphi %*% Vtheta %*% t(Dphi))
  tmp <- Matrix::solve(hessian.random, t(Dphi.random))
  tmp <- as.matrix(tmp)
  term1 <- Dphi.random %*% tmp
  w <- rep(0, length(par))
  reverse.sweep <- function(i) {
    w[r] <- tmp[, i]
    -f(par, order = 1, type = "ADGrad", rangeweight = w, doforward = 0)[-r]
  }
  A <- t(do.call("cbind", lapply(seq_along(phi), reverse.sweep))) + Dphi.fixed
  term2 <- A %*% (Vtheta %*% t(A))
  term1 + term2
}

# What the delta method needs at the joint mode `par`: the ADREPORT object
# and values, the objective's evaluation function, the random-effect indices
# and Hessian (with the Cholesky factor that sdreport() left) and the
# fixed-effect covariance. NULL when the model reports no ADREPORT quantity.
.acl_delta_state <- function(obj, par, Vtheta) {
  env <- obj$env
  r <- env$random
  obj2 <- TMB::MakeADFun(env$data, env$parameters, type = "ADFun", ADreport = TRUE,
                         DLL = env$DLL, silent = env$silent)
  phi <- try(obj2$fn(par), silent = TRUE)
  if (is.character(phi) || length(phi) == 0) return(NULL)
  hessian.random <- NULL
  if (!is.null(r)) {
    hessian.random <- env$spHess(par, random = TRUE)
    L <- env$L.created.by.newton
    if (!is.null(L)) hessian.random@factors <- list(SPdCholesky = L)
    # Forward sweep of the gradient tape once, so that each quantity needs
    # only reverse sweeps (doforward = 0).
    env$f(par, order = 0, type = "ADGrad")
  }
  list(obj2 = obj2, f = env$f, r = r, par = par, phi = phi, Vtheta = Vtheta,
       hessian.random = hessian.random)
}

# Delta-method standard errors of the ADREPORT quantities, one quantity per
# task. Must be called right after TMB::sdreport(), which leaves the Cholesky
# factor of the random-effect Hessian at `par` in obj$env$L.created.by.newton.
# Returns the ADREPORT values, the standard errors and how they were computed.
.acl_delta_sd <- function(obj, par, Vtheta, ncores, backend = "fork",
                          min_seconds = .acl_socket_threshold()) {
  s <- .acl_delta_state(obj, par, Vtheta)
  if (is.null(s))
    return(list(value = numeric(0), sd = numeric(0), method = "sequential", cores = 1L))
  phi <- s$phi
  if (backend == "socket") {
    res <- .acl_delta_socket(obj, s, ncores, min_seconds)
    return(list(value = phi, sd = sqrt(as.numeric(unlist(res$variances))),
                method = res$method, cores = res$cores))
  }
  tmp <- if (ncores > 1L) .acl_mclapply(seq_along(phi), .acl_delta_one, ncores, s = s)
         else lapply(seq_along(phi), .acl_delta_one, s = s)
  list(value = phi, sd = sqrt(as.numeric(unlist(tmp))),
       method = if (ncores > 1L) "forked processes" else "sequential", cores = ncores)
}

# Library paths and versions that socket workers need to load the TMB and
# Matrix of this process. A package loaded with library(lib.loc = ) from a
# library that is not on .libPaths() would otherwise be replaced in the
# workers by the first copy on the search path. Such a library is put first;
# the order of the libraries already on the path is kept. Only installed
# packages add a path: the parent folder of a source checkout is not a library.
.acl_dependency_paths <- function(packages = c("TMB", "Matrix"), paths = .libPaths()) {
  normal <- function(x) normalizePath(x, winslash = "/", mustWork = FALSE)
  extra <- unlist(lapply(packages, function(package) {
    path <- getNamespaceInfo(asNamespace(package), "path")
    if (file.exists(file.path(path, "Meta", "package.rds"))) dirname(path)
  }), use.names = FALSE)
  extra <- unique(extra[!normal(extra) %in% normal(paths)])
  c(extra, paths)
}
.acl_dependency_versions <- function(packages = c("TMB", "Matrix"))
  stats::setNames(lapply(packages, function(package) as.character(utils::packageVersion(package))),
                  packages)

# Delta method on socket workers, for sessions where forking is unsafe. The
# first quantities are computed here to measure the time per quantity; the
# rest go to socket workers only if computing them here would take longer
# than `min_seconds`. Each worker rebuilds the objective (MakeADFun) and the
# ADREPORT object from the same data and parameters and receives the joint
# mode, the fixed-effect covariance and the random-effect Hessian computed
# here, so it needs no sparse Hessian tape. The worker functions use only
# base R, TMB and Matrix (not ALSCL), and keep their state in options().
# min_seconds = 0 skips timing when at least two quantities can be shared.
.acl_delta_socket <- function(obj, s, ncores, min_seconds) {
  m <- length(s$phi)
  out <- vector("list", m)
  started <- proc.time()[["elapsed"]]
  k <- 0L
  while (min_seconds > 0 && k < m && k < 200L && (k < 5L || proc.time()[["elapsed"]] - started < 0.5)) {
    k <- k + 1L
    out[[k]] <- .acl_delta_one(k, s)
  }
  rest <- if (k < m) seq.int(k + 1L, m) else integer(0)
  per_quantity <- if (k > 0L) (proc.time()[["elapsed"]] - started) / k else Inf
  if (length(rest) <= 1L || ncores <= 1L || per_quantity * length(rest) < min_seconds) {
    out[rest] <- lapply(rest, .acl_delta_one, s = s)
    return(list(variances = out, method = "sequential", cores = 1L))
  }
  env <- obj$env
  workers <- min(ncores, length(rest))
  path <- getLoadedDLLs()[[env$DLL]][["path"]]
  one <- utils::removeSource(.acl_delta_one); environment(one) <- globalenv()
  setup <- function(paths, versions, path, dll, data, parameters, random, par, Vtheta, hessian.random, one) {
    .libPaths(paths)
    loadNamespace("TMB"); loadNamespace("Matrix")
    # The delta method uses TMB internals, so a worker must run the TMB and
    # Matrix versions of the main process. A difference stops the worker; the
    # main process then computes the standard errors itself.
    for (package in names(versions)) {
      loaded <- as.character(utils::packageVersion(package))
      if (!identical(loaded, versions[[package]]))
        stop("a socket worker loaded ", package, " ", loaded, " but the main process uses ",
             versions[[package]], call. = FALSE)
    }
    if (!dll %in% names(getLoadedDLLs())) dyn.load(path)
    obj <- TMB::MakeADFun(data, parameters, random = random, DLL = dll, silent = TRUE)
    obj2 <- TMB::MakeADFun(data, parameters, type = "ADFun", ADreport = TRUE, DLL = dll, silent = TRUE)
    phi <- obj2$fn(par)
    if (!is.null(random)) obj$env$f(par, order = 0, type = "ADGrad")
    options(ALSCL.delta_state = list(obj = obj, one = one, s = list(
      obj2 = obj2, f = obj$env$f, r = random, par = par, phi = phi, Vtheta = Vtheta,
      hessian.random = hessian.random)))
    phi
  }
  task <- function(chunk) {
    state <- getOption("ALSCL.delta_state")
    lapply(chunk, state$one, s = state$s)
  }
  # Retained source references can otherwise preload an unrelated ALSCL/TMB
  # installation while the callbacks are being deserialized on the workers.
  setup <- utils::removeSource(setup); task <- utils::removeSource(task)
  environment(setup) <- globalenv(); environment(task) <- globalenv()
  cl <- tryCatch(parallel::makePSOCKcluster(workers),
                 error = function(e) stop(.acl_parallel_error(conditionMessage(e))))
  on.exit(parallel::stopCluster(cl), add = TRUE)
  tryCatch({
    phis <- parallel::clusterCall(cl, setup, .acl_dependency_paths(), .acl_dependency_versions(),
                                  path, env$DLL, env$data, env$parameters,
                                  s$r, s$par, s$Vtheta, s$hessian.random, one)
    # The workers' ADREPORT values must be those of this session.
    if (!all(vapply(phis, identical, logical(1), s$phi)))
      stop("the socket workers' reported values differ from those in the main process", call. = FALSE)
    chunks <- split(rest, cut(seq_along(rest), workers, labels = FALSE))
    out[rest] <- unlist(parallel::clusterApply(cl, chunks, task), recursive = FALSE)
  }, error = function(e) stop(.acl_parallel_error(conditionMessage(e))))
  list(variances = out, method = "socket workers", cores = workers)
}

# Blocked delta method: variances of all ADREPORT quantities in `chunk` from
# one sparse solve with several right-hand sides. `s` is the list built by
# .acl_delta_state() plus H_fixed_random, the block of the joint Hessian of the
# objective between the fixed effects (rows) and the random effects (columns),
# which .acl_delta_blocked() computes once. TMB repeats a reverse sweep of the
# gradient tape for every ADREPORT quantity. With J the Jacobian of the quantities
# (J_r, J_f its random- and fixed-effect columns), H_rr the random-effect
# Hessian and S = solve(H_rr, t(J_r)), the variance of quantity i is
#   sum(J_r[i, ] * S[, i]) + A[i, ] V_theta t(A[i, ]),  A = J_f - t(S) t(H_fr).
# This is the calculation of TMB::sdreport() in a different order of
# floating-point operations, so the results agree to rounding error (about
# 1e-14 relative) and are not identical.
.acl_delta_block <- function(chunk, s) {
  phi <- s$phi; r <- s$r; par <- s$par; Vtheta <- s$Vtheta; obj2 <- s$obj2
  w <- rep(0, length(phi))
  J <- matrix(vapply(chunk, function(i) {
    w[i] <- 1
    as.numeric(obj2$env$f(par, order = 1, rangeweight = w, doforward = 0))
  }, numeric(length(par))), nrow = length(chunk), byrow = TRUE)
  if (is.null(r)) return(rowSums((J %*% Vtheta) * J))
  Jr <- J[, r, drop = FALSE]; A <- J[, -r, drop = FALSE]
  term1 <- numeric(length(chunk))
  active <- which(rowSums(Jr != 0) > 0)
  if (length(active)) {
    S <- as.matrix(Matrix::solve(s$hessian.random, t(Jr[active, , drop = FALSE])))
    term1[active] <- colSums(t(Jr[active, , drop = FALSE]) * S)
    A[active, ] <- A[active, , drop = FALSE] - t(S) %*% t(s$H_fixed_random)
  }
  term1 + rowSums((A %*% Vtheta) * A)
}

# Use the framework of the fitted DLL even if the session setting has since
# changed. TMBad's lazy ADGrad tape omits the fixed-effect gradient, so reverse
# sweeps weighted on the fixed effects would give a zero mixed Hessian. Follow
# TMB::sdreport's calculation for the random-effect covariance instead.
.acl_mixed_hessian <- function(obj, par) {
  env <- obj$env
  r <- env$random
  fixed <- seq_along(par)[-r]
  get_framework <- getNativeSymbolInfo("getFramework", PACKAGE = env$DLL)
  framework <- .Call(get_framework)
  if (framework == "TMBad") {
    if (length(r) > length(fixed) && is.function(env$retape_adgrad) &&
        "lazy" %in% names(formals(env$retape_adgrad))) {
      # Differentiate the smaller set of outputs on a temporary full tape.
      original <- env$ADGrad
      on.exit(env$ADGrad <- original, add = TRUE)
      env$retape_adgrad(lazy = FALSE)
      H <- env$f(par, order = 1, type = "ADGrad", keepx = r, keepy = fixed)
    } else {
      H <- t(env$f(par, order = 1, type = "ADGrad", keepx = fixed, keepy = r))
    }
  } else if (framework == "CppAD") {
    w <- numeric(length(par))
    H <- matrix(vapply(fixed, function(k) {
      w[k] <- 1
      as.numeric(env$f(par, order = 1, type = "ADGrad", rangeweight = w, doforward = 0))[r]
    }, numeric(length(r))), nrow = length(fixed), byrow = TRUE)
  } else stop("Unknown TMB framework: ", framework, call. = FALSE)
  if (!identical(dim(H), c(length(fixed), length(r))))
    stop("Unexpected mixed Hessian dimensions.", call. = FALSE)
  H
}

# Blocked delta-method standard errors of all ADREPORT quantities, in chunks
# of `chunk_size` quantities so that memory stays bounded. With several cores
# and forked processes the chunks are shared out between the processes. Call
# it in the state that .acl_delta_sd() requires.
.acl_delta_blocked <- function(obj, par, Vtheta, ncores = 1L, chunk_size = 500L) {
  s <- .acl_delta_state(obj, par, Vtheta)
  if (is.null(s)) return(list(value = numeric(0), sd = numeric(0), method = "sequential", cores = 1L))
  if (!is.null(s$r)) s$H_fixed_random <- .acl_mixed_hessian(obj, par)
  index <- seq_along(s$phi)
  chunks <- split(index, ceiling(index / chunk_size))
  if (ncores > 1L && length(chunks) < ncores && length(index) >= ncores)
    chunks <- split(index, cut(index, ncores, labels = FALSE))
  ncores <- min(ncores, length(chunks))
  variances <- if (ncores > 1L) .acl_mclapply(chunks, .acl_delta_block, ncores, s = s)
               else lapply(chunks, .acl_delta_block, s = s)
  list(value = s$phi, sd = sqrt(as.numeric(unlist(variances, use.names = FALSE))),
       method = if (ncores > 1L) "forked processes" else "sequential", cores = ncores)
}

# TMB::sdreport(obj, par.fixed, getReportCovariance = FALSE) with the
# fixed-effect Hessian and the per-quantity delta method computed in
# parallel; the returned object is identical to the sequential one. TMB
# computes everything else (skip.delta.method = TRUE). Falls back to the
# sequential TMB::sdreport() for one core, for TMB versions not in
# .acl_tmb_checked, or, with a warning, if the parallel calculation fails.
# The tests use check_version = FALSE to run the parallel code with any TMB
# version, and fallback = FALSE so that a parallel failure is an error rather
# than a silent comparison of TMB with itself. The attribute "acl_sd_info"
# records how the standard errors were computed and how long they took.
#
# `level` (see .acl_se_level()) reduces the work: "hessian" stops after the
# fixed-effect covariance, identical to TMB::sdreport(skip.delta.method =
# TRUE), with the Hessian still computed in forked processes where that is
# selected; "none" returns NULL, which .acl_fit() treats as standard errors
# not available. `delta` (see .acl_delta_method()) = "blocked" replaces the
# per-quantity delta method by .acl_delta_blocked() for checked TMB versions;
# only that choice gives up identity with TMB::sdreport().
.acl_sdreport <- function(obj, par.fixed, ncores = .acl_cores(), check_version = TRUE,
                          fallback = TRUE, backend = .acl_sd_backend(),
                          level = .acl_se_level(), delta = .acl_delta_method()) {
  if (level == "none") return(NULL)
  skip <- level == "hessian"
  started <- proc.time()[["elapsed"]]
  steps <- .acl_hessian_steps(obj, par.fixed)
  reduced <- any(steps < 1e-3)
  done <- function(ans, method, cores, note = NULL) {
    force(ans)  # evaluate sdreport() before the time is taken
    info <- list(method = method, cores = as.integer(cores),
                 seconds = proc.time()[["elapsed"]] - started, note = note)
    if (reduced) info$t0_step <- min(steps)
    # Fits with the default settings keep the fields above only.
    if (skip) info$level <- "hessian" else if (delta == "blocked") info$delta_method <- blocked_used
    attr(ans, "acl_sd_info") <- info
    ans
  }
  blocked_used <- "exact"
  sequential <- function(note) {
    # Evaluate before sdreport() so the gradient at the fitted parameters
    # restores the joint mode after the last finite-difference probe.
    h <- if (reduced) .acl_sequential_hessian(obj, par.fixed, steps) else NULL
    done(TMB::sdreport(obj, par.fixed = par.fixed, hessian.fixed = h,
                       getReportCovariance = FALSE, skip.delta.method = skip),
         "sequential", 1L, note)
  }
  blocked <- !skip && delta == "blocked"
  if (length(par.fixed) == 0L) return(sequential(if (ncores <= 1L) "one core" else "no fixed effects"))
  if (ncores <= 1L && !blocked) return(sequential("one core"))
  if (check_version && !.acl_tmb_supported())
    return(sequential(paste("TMB", utils::packageVersion("TMB"), "was not checked")))
  # With socket workers the Hessian is computed in the main process, so the
  # "hessian" level has nothing to run in parallel.
  if (skip && backend != "fork") return(sequential("fixed-effect covariance only"))
  in_parallel <- function() {
    # Socket workers would each have to rebuild TMB's sparse Hessian tape to
    # compute gradients, which costs more than the Hessian itself, so with
    # socket workers the Hessian is computed here.
    fork_cores <- if (backend == "fork") ncores else 1L
    hessian.fixed <- .acl_optimhess(obj, par.fixed, fork_cores)
    ans <- TMB::sdreport(obj, par.fixed = par.fixed, hessian.fixed = hessian.fixed,
                         getReportCovariance = FALSE, skip.delta.method = TRUE)
    if (skip) return(done(ans, "forked processes", ncores))
    # sdreport() left obj$env$last.par at the joint mode for par.fixed, the
    # point at which it evaluated everything; the checks below confirm it.
    par <- obj$env$last.par
    r <- obj$env$random
    same <- if (is.null(r)) identical(unname(par), unname(par.fixed))
            else identical(unname(par[-r]), unname(par.fixed)) &&
                 identical(unname(par[r]), unname(ans$par.random))
    # Only errors in the optional blocked calculation qualify for this
    # fallback. Include local solves and assembly as well as fork failures.
    # Interrupts and failures of TMB::sdreport() itself propagate unchanged.
    delta_sd <- if (!same) NULL else if (blocked) tryCatch({
      out <- .acl_delta_blocked(obj, par, ans$cov.fixed, fork_cores)
      if (!is.numeric(out$sd) || length(out$sd) != length(ans$value))
        stop("incomplete blocked standard errors", call. = FALSE)
      out
    }, error = function(e) stop(.acl_parallel_error(conditionMessage(e))))
    else .acl_delta_sd(obj, par, ans$cov.fixed, ncores, backend)
    if (!same || !identical(unname(delta_sd$value), unname(ans$value)))
      stop(.acl_parallel_error("the parameter or reported values differ from those in TMB::sdreport()"))
    ans$sd <- delta_sd$sd
    if (blocked) {
      blocked_used <<- "blocked"
      return(done(ans, delta_sd$method, delta_sd$cores,
        if (backend == "socket" && ncores > 1L) "blocked delta method runs in the main process"))
    }
    method <- if (backend == "fork") "forked processes"
              else if (delta_sd$method == "socket workers") "socket workers (delta method)"
              else "sequential"
    done(ans, method, if (method == "sequential") 1L else if (backend == "fork") ncores else delta_sd$cores,
         if (method == "sequential") "too little work to start socket workers")
  }
  if (!fallback) return(in_parallel())
  tryCatch(in_parallel(), acl_parallel_error = function(e) {
    if (blocked) {
      warning("Blocked delta method failed (", conditionMessage(e),
              "). Using TMB::sdreport() for standard errors.", call. = FALSE)
      return(sequential(paste("blocked delta method failed:", conditionMessage(e))))
    }
    warning("Parallel standard errors failed (", conditionMessage(e),
            "); computing them sequentially.", call. = FALSE)
    sequential(paste("parallel calculation failed:", conditionMessage(e)))
  })
}

# One line describing how standard errors were computed, for fit messages.
.acl_sd_message <- function(info) {
  if (is.null(info)) return(NULL)
  how <- switch(info$method,
    "forked processes" = sprintf("forked processes on %d cores", info$cores),
    "socket workers (delta method)" = sprintf("%d socket workers for the delta method", info$cores),
    "sequential" = paste0("sequential", if (!is.null(info$note)) paste0(" (", info$note, ")")))
  what <- if (identical(info$level, "hessian"))
    "Covariance of the fixed effects only (no standard errors of derived quantities)"
    else if (identical(info$delta_method, "blocked")) "Standard errors (blocked delta method)"
    else "Standard errors"
  sprintf("%s: %s, %.1f s.", what, how, info$seconds)
}
