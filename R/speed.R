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
#'   processes are selected and the comparison with \code{TMB::sdreport()}
#'   described below found identical results. These steps use at most one
#'   worker per estimated fixed-effect parameter and stay sequential with one
#'   such parameter or in socket sessions. The results are identical to those
#'   of the sequential calculation. Where forked processes are safe (macOS and
#'   Linux outside GUI front-ends), the Hessian of the fixed effects (one
#'   column per task) and the delta-method variance of each ADREPORT quantity
#'   are computed in forked processes. Where forking is unavailable or
#'   discouraged (see \code{\link[parallel]{mclapply}}), on Windows, in GUI or
#'   embedded front-ends (R.app, RGui, RStudio, Positron) and with Apple's
#'   Accelerate BLAS, the delta method runs on socket workers when it would
#'   take more than about 3 seconds, and the Hessian is computed in the main
#'   process, because each new R process would first have to rebuild TMB's
#'   derivative tapes. The gain is then smaller. In tests in a macOS terminal,
#'   four cores made fits 1.2 to 1.3 times faster than one core with forked
#'   processes and at most 1.1 times faster with socket workers. On Windows
#'   computers with two physical cores, two socket workers saved little or no
#'   time. RStudio itself was not timed. Forking is also avoided with a BLAS
#'   library other than OpenBLAS that may run OpenMP threads (Intel MKL, BLIS),
#'   unless its thread settings indicate one thread (see Details). Only the full,
#'   per-quantity delta method uses socket workers. The optional blocked delta
#'   method runs in the main process in socket sessions. \code{"auto"} uses up
#'   to four cores and keeps one free. It counts physical cores where R can
#'   tell them from logical cores (macOS and Windows). It does not exceed the
#'   number of cores given to the job by Slurm (\code{SLURM_CPUS_PER_TASK}) or
#'   by \code{options(mc.cores = )}. This setting is separate from the
#'   \code{ncores} argument of \code{run_acl()} and \code{run_alscl()}, which
#'   sets the number of workers for several sets of starting values. When
#'   \code{retro_model()}, \code{sim_acl()} or \code{fit_scenarios()} run their
#'   fits on several workers (\code{ncores = 2} or more), each fit uses one
#'   core. With \code{ncores = 1} they fit in the main process and use this
#'   setting. Set \code{sd_cores = 1} when you run fits in your own parallel
#'   loop. Before the first parallel calculation of a session, ALSCL compares
#'   it with \code{TMB::sdreport()} on a small model (8 length bins, 4 ages, 4
#'   time steps), separately for ACL and ALSCL and for forked processes and
#'   socket workers. If the results are not identical or the comparison fails,
#'   the standard errors of that model are computed sequentially for the rest
#'   of the session. The comparison took about 0.1 seconds with forked
#'   processes and 0.6 seconds with socket workers in our tests. Letter case
#'   does not matter.
#' @param framework Automatic-differentiation library that TMB compiles the
#'   model with: \code{"auto"} (default), \code{"CppAD"} or \code{"TMBad"}.
#'   \code{"auto"} uses TMBad for ALSCL and CppAD for ACL. CppAD is the default
#'   library of TMB, and TMBad is the newer one, added in TMB 1.8.0 (argument
#'   \code{framework} of \code{\link[TMB]{compile}}). On an Apple M2 Pro, TMBad
#'   made ALSCL fits 1.5 to 3.1 times faster than CppAD and ACL fits 1.4 to 1.6
#'   times faster. The gain depends on the data and on the processor. On most
#'   computers without an Apple processor ACL fits took longer with TMBad when
#'   we timed version 2.6.0
#'   (\url{https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/SPEED.md}).
#'   The results of the two libraries are not identical. We fitted ALSCL with
#'   both libraries to 62 data sets and model settings.
#'   In the fits that passed the convergence diagnostics, estimates and standard
#'   errors differed by at most 1.2 x 10^-8 (relative). In the fit to
#'   \code{YTF_example} the differences were below 1 x 10^-12, but up to
#'   2.2 x 10^-8 without the additional Newton steps (\code{polish = FALSE}).
#'   \code{"auto"} uses CppAD for both models with TMB before version 1.9.18,
#'   because \code{TMB::sdreport()} was very slow with TMBad (news of TMB
#'   1.9.18). A change takes effect at the next fit, which compiles the model
#'   if it was not compiled with that library before. A fit keeps its library:
#'   \code{\link{refit_model}}, \code{\link{profile_model}} and
#'   \code{\link{self_test}} use the library of the original fit. To choose the
#'   library for one call, use the argument \code{framework} of
#'   \code{\link{run_acl}}, \code{\link{run_alscl}},
#'   \code{\link{retro_model}} or \code{\link{sim_model}}, which comes before
#'   this setting. Letter case does not matter.
#' @details
#' TMB computes the Laplace approximation, its gradient and the delta-method
#' standard errors (Kristensen et al. 2016). Each column of the Hessian of the
#' fixed effects is a difference between two gradients (Braun 2017), as in
#' \code{\link[stats:optim]{optimHess}}. The columns can therefore be computed
#' on several cores, as in the assessment of yellowfin tuna by Magnusson et
#' al. (2023). The code that shares the delta method among several processes
#' was written for this package, and the package tests require its results to
#' be identical to those of \code{TMB::sdreport()}. Each session repeats this
#' comparison on a small model (see \code{sd_cores}). Punt et al. (2020,
#' section 8.5) recommend automated tests that show whether a change of the
#' software changes its results.
#'
#' The \code{algorithm} argument of \code{\link{run_alscl}} is a separate
#' setting. By default ALSCL sums the numbers over ages before it applies
#' growth, when M and survey catchability do not vary with age. The equations
#' by age and length are those of Zhang and Cadigan (2022), and the summed
#' equation has the same form as equation 1 of Cronin-Fine and Punt (2021), a
#' size-structured model without ages. This use of the sum to shorten a fit was
#' developed for this package; no publication that describes it was found. The
#' speed article gives the derivation, and the package tests check it.
#'
#' ## Threads of the BLAS library
#'
#' R calls a BLAS library for calculations with matrices;
#' \code{extSoftVersion()["BLAS"]} shows which. On Linux this is usually
#' OpenBLAS, which starts one thread for each core in every R process. The
#' matrices of a fit are small, so these threads save little or no time, and
#' the threads of several R processes compete for the same cores. The OpenBLAS
#' documentation
#' (\url{https://www.openmathlib.org/OpenBLAS/docs/faq/#multi-threaded})
#' advises one thread for programs that run in parallel themselves. ALSCL
#' therefore limits OpenBLAS to one thread during a fit and in the R processes
#' that it starts, and gives the threads back when the fit ends. On a Linux
#' computer with four logical cores, four ACL fits with \code{ncores = 2} took
#' 13 seconds with this limit and 138 seconds with four threads.
#'
#' To let OpenBLAS run several threads during a fit, set the environment
#' variable \code{OPENBLAS_NUM_THREADS} to their number before R starts. The
#' threads of other BLAS libraries are not changed. Limit them before R starts,
#' for example with \code{MKL_NUM_THREADS=1} for Intel MKL, when you run
#' several fits at the same time.
#'
#' ## Memory of a fit
#'
#' Every step of the inner optimization computes the Hessian of the random
#' effects, and TMB records this calculation in memory. With TMBad the record
#' grows with the length of the time series and with the number of length bins,
#' and it is larger with \code{algorithm = "original"}, which is used when M or
#' survey catchability varies with age, than with \code{"length"}. TMB can keep
#' it in a compressed form, which it calls experimental (news of TMB 1.9.18).
#' This form needs much less memory but makes the fit take 2 to 3 times as
#' long. A fit with TMBad uses it when it would otherwise need more than 8 GB
#' for the record. \code{options(ALSCL.hessian_memory = 4)} sets the limit to 4
#' GB, 0 always uses the compressed form and \code{Inf} never does. In our
#' tests the results agreed to rounding. \code{fit$hessian_info} holds the
#' expected memory, the limit and whether the compressed form was used. Fits
#' that run at the same time (\code{ncores}) need this memory each, so use
#' fewer workers or a lower limit when the memory of the computer is not enough
#' for all of them. With CppAD, or with TMB before version 1.9.18, the option
#' has no effect.
#'
#' ## Compiled models
#'
#' The first fit of a model compiles its C++ code. ALSCL keeps the compiled
#' model in the folder that R provides for the cache files of a package,
#' \code{\link[tools:userdir]{tools::R_user_dir}("ALSCL", "cache")}, so later
#' sessions load it without compiling. The CRAN Repository Policy
#' (\url{https://cran.r-project.org/web/packages/policies.html}, section
#' "Source packages") allows such files if they are small and the package
#' manages them. A model is compiled again when its code, the version of R, TMB
#' or RcppEigen, the compiler settings or the automatic-differentiation library
#' changes. ALSCL removes the compiled models that were not used for 90 days
#' when it adds a new one to this folder.
#' \code{options(ALSCL.tmb.cache = path)} keeps the models in another folder,
#' where ALSCL does not remove unused models, and
#' \code{options(ALSCL.tmb.cache = tempdir())} keeps them only until the end of
#' the session.
#' \code{unlink(tools::R_user_dir("ALSCL", "cache"), recursive = TRUE)} removes
#' all compiled models of the default folder. ALSCL uses the temporary folder
#' of the session when the default folder cannot be used and during
#' \code{R CMD check}.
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
#' Punt, A. E., Dunn, A., Elvarsson, B., Hampton, J., Hoyle, S. D. et al.
#' (2020). Essential features of the next-generation integrated fisheries stock
#' assessment package: A perspective. Fisheries Research, 229, 105617.
#' \doi{10.1016/j.fishres.2020.105617}
#'
#' Zhang, F. and Cadigan, N. G. (2022). An age- and length-structured
#' statistical catch-at-length model for hard-to-age fisheries stocks. Fish
#' and Fisheries, 23(5), 1121-1135. \doi{10.1111/faf.12673}
#' @seealso \code{\link{alscl_speed_info}}; the user guide
#'   \url{https://fanzhang-lab-shou.github.io/ALSCL/articles/speed.html}.
#' @examples
#' old <- alscl_speed(sd_cores = 1)  # sequential standard errors
#' alscl_speed(framework = "CppAD")  # the default library of TMB for both models
#' options(old)
#' @export
alscl_speed <- function(sd_cores = getOption("ALSCL.sd_cores", "auto"),
                        framework = getOption("ALSCL.framework", "auto")) {
  sd_cores <- .acl_canonical(sd_cores, "auto")
  .acl_check_cores(sd_cores, "sd_cores")
  framework <- .acl_match_choice(framework, c("auto", "CppAD", "TMBad"), "framework", partial = TRUE)
  invisible(options(ALSCL.sd_cores = sd_cores, ALSCL.framework = framework))
}

#' Show how fits will use the speed settings
#'
#' Reports the speed settings of \code{\link{alscl_speed}} and what they mean
#' in this R session: the maximum core count for standard errors, how the work
#' is shared, the outcome of the comparison with \code{TMB::sdreport()}, the
#' automatic-differentiation library of each model and the folder for compiled
#' models. The function only reports; it compiles no model and starts no
#' workers. Use it to check that a session gets the expected speed-up, and to
#' record the settings together with results. After a fit,
#' \code{fit$sd_info} records what was actually done for standard errors;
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
  # A calculation that the comparison did not confirm in this session is not used.
  problem <- .acl_unconfirmed(.acl_compared_methods(cores, backend, level, delta))
  confirmed <- is.null(problem)
  work <- if (level == "hessian") "fixed-effect Hessian only"
    else if (delta == "blocked" && confirmed) "Hessian and blocked delta method"
    else "Hessian and delta method"
  reason <- .acl_sd_reason(cores, backend, problem = problem)
  sd_cores <- if (confirmed) cores else 1L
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
  framework <- .acl_framework_setting()
  if (framework == "auto")
    framework <- sprintf("auto: %s for ACL, %s for ALSCL", .acl_framework("ACL"), .acl_framework("ALSCL"))
  refinement <- if (cores > 1L && backend == "fork" && is.null(.acl_unconfirmed("fork")))
    sprintf("up to %d forked processes, limited by the number of free fixed effects", cores)
    else "sequential"
  comparison <- if (cores <= 1L && delta != "blocked") "not needed with one core" else .acl_comparison_text()
  limit <- .acl_hessian_limit()
  folder <- .acl_cache_folder()
  if (folder$default && isTRUE(.acl_default_folder$failed)) folder$path <- .acl_session_folder()
  info <- data.frame(stringsAsFactors = FALSE,
    item = c("sd_cores setting", "cores for standard errors", "standard errors computed by",
             "Hessian, additional Newton steps", "reason", "comparison with TMB::sdreport()", "framework",
             "memory limit for the Hessian", "folder for compiled models", "cross-version numerical identity",
             "TMB version"),
    value = c(format(setting), sd_cores, method, refinement, reason, comparison, framework,
              if (is.finite(limit)) paste(format(limit), "GB for each fit with TMBad") else "none",
              paste0(.acl_short_path(folder$path), if (.acl_session_only(folder$path)) " (this session only)"),
              "not guaranteed across package versions (the additional Newton steps can change estimates at numerical precision)",
              as.character(utils::packageVersion("TMB"))))
  class(info) <- c("alscl_speed_info", class(info))
  info
}

#' @export
print.alscl_speed_info <- function(x, ...) {
  cat("ALSCL speed settings\n")
  cat(sprintf("  %-34s %s\n", paste0(x$item, ":"), x$value), sep = "")
  invisible(x)
}

# The setting of the automatic-differentiation library: the framework argument
# of a fit, or options(ALSCL.framework = ) when the argument is NULL.
.acl_framework_setting <- function(framework = NULL) {
  if (!is.null(framework))
    return(.acl_match_choice(framework, c("auto", "CppAD", "TMBad"), "framework", partial = TRUE))
  choice <- getOption("ALSCL.framework", "auto")
  position <- .acl_choice_position(choice, c("auto", "CppAD", "TMBad"), partial = TRUE)
  if (!is.character(choice) || length(choice) != 1L || is.na(choice) || position == 0L)
    stop("options(ALSCL.framework = ) must be \"auto\", \"CppAD\" or \"TMBad\".", call. = FALSE)
  c("auto", "CppAD", "TMBad")[position]
}

# The automatic-differentiation library that a model is compiled with. "auto"
# is TMBad for ALSCL, whose fits it makes faster, and CppAD for ACL, whose fits
# take up to twice as long with TMBad on some processors (docs/SPEED.md). Before
# version 1.9.18 of TMB, TMB::sdreport() computed the variances of the random
# effects very slowly with TMBad (news of TMB 1.9.18), so "auto" is then CppAD
# for both models.
.acl_framework <- function(model, tmb = utils::packageVersion("TMB"), framework = NULL) {
  setting <- .acl_framework_setting(framework)
  if (setting != "auto") return(setting)
  if (toupper(model) == "ALSCL" && tmb >= "1.9.18") "TMBad" else "CppAD"
}

# Memory for the Hessian of the random effects. The inner optimization computes
# this Hessian in every step, so TMB records its calculation once. TMBad then
# needs much memory for a long time series: the matrix has one row for each
# random effect, and the calculation of each row can be as long as that of the
# whole gradient. TMB can record one calculation for each block of rows instead
# (its setting tmbad.sparse_hessian_compress). This compressed form needed less
# than 1 GB in the fits that we tried, but the fits took 2-3 times as long
# (docs/SPEED.md). A fit uses it only when it would otherwise need more memory
# than the limit in options(ALSCL.hessian_memory = ), in GB. The limit does not
# depend on the computer or on the number of workers, so that the results do
# not depend on them either.
.acl_hessian_limit <- function(limit = getOption("ALSCL.hessian_memory", 8)) {
  if (!is.numeric(limit) || length(limit) != 1L || is.na(limit) || limit < 0)
    stop("options(ALSCL.hessian_memory = ) must be one number of GB, 0 or larger.", call. = FALSE)
  as.numeric(limit)
}

# Memory in GB that TMBad needs to record the Hessian of the random effects of
# `obj`: 44 bytes for each random effect and each input of an operation of the
# recorded gradient. Twelve fits of both models to series of 10-44 years needed
# 35-52 bytes. NA with CppAD, which does not report this size.
.acl_hessian_memory <- function(obj) {
  env <- obj$env
  inputs <- tryCatch(
    .Call(getNativeSymbolInfo("InfoADFunObject", PACKAGE = env$DLL), env$ADGrad$ptr)$inputs_size,
    error = function(e) NULL)
  if (length(inputs) != 1L) return(NA_real_)
  44 * length(env$random) * as.numeric(inputs) / 2^30
}

# The form of the Hessian in the fit of `obj`. The compressed form was improved
# in TMB 1.9.18 (news of that version), so earlier versions do not use it here.
.acl_hessian_info <- function(obj, tmb = utils::packageVersion("TMB")) {
  memory <- .acl_hessian_memory(obj)
  limit <- .acl_hessian_limit()
  list(memory = memory, limit = limit, compressed = isTRUE(memory > limit) && tmb >= "1.9.18")
}

# Turn the compressed form on (1) or off (0, the default of TMB) in the compiled
# model `dll` that this process has loaded.
.acl_set_compression <- function(dll, value)
  invisible(TMB::config(tmbad.sparse_hessian_compress = value, DLL = dll))

# Settings for socket workers that fit models themselves: the same AD
# library as the main process, and sequential standard errors, because the
# workers already run in parallel.
.acl_worker_options <- function() list(ALSCL.framework = .acl_framework_setting(), ALSCL.sd_cores = 1L)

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
  .acl_framework_setting()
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
  .acl_hessian_limit()
  invisible(TRUE)
}

.acl_check_cores <- function(x, name) {
  ok <- identical(x, "auto") ||
    (is.numeric(x) && length(x) == 1L && is.finite(x) && x >= 1 &&
     x <= .Machine$integer.max && x == round(x))
  if (!ok) stop(name, " must be \"auto\" or a positive integer.", call. = FALSE)
  invisible(x)
}

# Whether forked processes are safe and save time, and why not. ?parallel::mclapply
# discourages forking in GUI and embedded front-ends and with multithreaded
# libraries in the parent process; Apple's Accelerate BLAS is multithreaded.
.acl_fork_ok <- "forked processes are safe here (macOS or Linux outside a GUI front-end)"
# A BLAS library that runs OpenMP threads can deadlock in a forked child (GNU
# OpenMP does not survive fork()). The file name tells which libraries may do
# so: OpenBLAS built with OpenMP, BLIS, FlexiBLAS (its default backend is
# often OpenMP OpenBLAS) and Intel MKL (with the GNU threading layer). With one
# thread no OpenMP region starts, so forking is safe during a fit that limits
# the library (see .acl_limit_openblas()). OpenBLAS built with pthreads shuts
# its threads down before a fork.
.acl_blas_variables <- c("OMP_NUM_THREADS", "OPENBLAS_NUM_THREADS", "MKL_NUM_THREADS",
  "BLIS_NUM_THREADS", "OPENBLAS_DEFAULT_NUM_THREADS", "MKL_DOMAIN_NUM_THREADS",
  "BLIS_NT", "BLIS_JC_NT", "BLIS_KC_NT", "BLIS_IC_NT", "BLIS_JR_NT", "BLIS_IR_NT")
.acl_blas_thread_limit <- function() Sys.getenv(.acl_blas_variables)

# The thread settings that are in force, and whether the first of `keys` that
# is set asks for one thread.
.acl_thread_values <- function(threads) {
  if (is.null(names(threads))) names(threads) <- .acl_blas_variables[seq_along(threads)]
  threads[!is.na(threads) & nzchar(threads)]
}
.acl_one_thread <- function(values, keys) {
  selected <- intersect(keys, names(values))
  length(selected) > 0L && values[[selected[1L]]] == "1"
}

# An unrelated library's thread setting says nothing about the active BLAS.
# Use the library's own controls first. If the backend or more specific
# overrides are ambiguous, prefer socket workers.
.acl_blas_fork_ok <- function(library_name, threads) {
  values <- .acl_thread_values(threads)
  one <- function(keys) .acl_one_thread(values, keys)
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
  if (matches("openblas") && !matches(.acl_openblas_pthread))
    return(one("OMP_NUM_THREADS") &&
           all(values[names(values) == "OPENBLAS_DEFAULT_NUM_THREADS"] == "1"))
  TRUE
}

# OpenBLAS, the usual BLAS library of R on Linux, starts one thread for each core
# in every R process. The matrices of a fit are small, so the threads cost more
# time than they save. When several processes run at once, all their threads
# compete for the cores: on a computer with four logical cores, four ACL fits
# with two workers took 138 s, against 28 s one after another and 13 s with one
# thread in each worker (docs/SPEED.md). The OpenBLAS FAQ therefore recommends
# one thread for programs that run in parallel themselves.
#
# OpenBLAS runs threads of its own (pthreads, the default on Debian and Ubuntu)
# or OpenMP threads (the default on Fedora and RHEL, where R calls it through
# FlexiBLAS). A fit limits the first kind with openblas_set_num_threads(), a
# function of the library, and the second with the number of OpenMP threads of
# the process, which this build reads at every call (num_cpu_avail() in
# common_thread.h of OpenBLAS) and TMB can read and set. OpenBLAS reads its
# environment variables when R starts, so a line in .Renviron or Sys.setenv()
# comes too late.
.acl_openblas_pthread <- "openblas[-_]?pthread|openblasp"
.acl_openblas_variables <- c("OPENBLAS_NUM_THREADS", "OPENBLAS_DEFAULT_NUM_THREADS")
.acl_blas_path <- function() tryCatch(extSoftVersion()[["BLAS"]], error = function(e) "")
.acl_blas_name <- function(blas) paste(basename(dirname(blas)), basename(blas))
.acl_openblas_threaded <- function(library_name, threads)
  isTRUE(grepl(.acl_openblas_pthread, library_name, ignore.case = TRUE)) &&
    !.acl_one_thread(.acl_thread_values(threads), c(.acl_openblas_variables, "OMP_NUM_THREADS"))

# The kind of threads that OpenBLAS runs ("pthreads", "OpenMP" or "" when this is
# another library or the kind is unknown) and its function that sets their
# number, in the form that takes a pointer, for .C(). The kind is part of names
# such as openblas-pthread/libblas.so.3 and FlexiBLAS OPENBLAS-OPENMP, but not of
# libopenblasp-r0.3.30.so. The OpenMP build needs omp_get_max_threads(). R has
# loaded the library already; dyn.load() gives access to its functions.
.acl_blas_state <- new.env(parent = emptyenv())
.acl_openblas <- function(blas = .acl_blas_path()) {
  if (!identical(.acl_blas_state$blas, blas)) {
    named <- function(pattern) isTRUE(grepl(pattern, .acl_blas_name(blas), ignore.case = TRUE))
    find <- function(name) tryCatch(getNativeSymbolInfo(name, dyn.load(blas)), error = function(e) NULL)
    kind <- ""; set <- NULL
    if (named("openblas") && !named("serial")) {
      set <- find("openblas_set_num_threads_")
      kind <- if (named("openmp") || !is.null(find("omp_get_max_threads"))) "OpenMP" else
        if (!is.null(set)) "pthreads" else ""
    }
    .acl_blas_state$library <- list(threads = kind, set = set)
    .acl_blas_state$blas <- blas
  }
  .acl_blas_state$library
}

# The number of OpenMP threads of this process, after setting it to `n`. NULL
# when TMB was compiled without OpenMP, as on macOS.
.acl_openmp_threads <- function(n = NULL) {
  threads <- tryCatch({
    routine <- getNativeSymbolInfo("omp_num_threads", PACKAGE = "TMB")
    .Call(routine, n)
  }, warning = function(w) 0L, error = function(e) 0L)
  if (is.integer(threads) && length(threads) == 1L && !is.na(threads) && threads > 0L) threads
}

# The number of threads that OpenBLAS returns to after a fit. R code changes it
# with the package RhpcBLASctl, which can also read it. 0 stands for the number
# that OpenBLAS started with.
.acl_openblas_number <- function(package = "RhpcBLASctl") {
  if (!isNamespaceLoaded(package)) return(0L)
  n <- tryCatch(as.integer(getExportedValue(package, "blas_get_num_procs")()), error = function(e) 0L)
  if (length(n) == 1L && !is.na(n) && n > 0L) n else 0L
}

# Whether a fit limits OpenBLAS to one thread. A larger number that was set for
# OpenBLAS itself is left alone. OMP_NUM_THREADS is often set for other programs.
.acl_limits_openblas <- function(blas = .acl_blas_path(), threads = .acl_blas_thread_limit()) {
  values <- .acl_thread_values(threads)
  if (any(.acl_openblas_variables %in% names(values)) && !.acl_one_thread(values, .acl_openblas_variables))
    return(FALSE)
  switch(.acl_openblas(blas)$threads, pthreads = TRUE, OpenMP = !is.null(.acl_openmp_threads()), FALSE)
}

# Limit OpenBLAS to one thread in this process and in the processes forked from
# it. Returns a function that ends the limit. A limit within a limit changes
# nothing.
.acl_limit_openblas <- function(library = if (.acl_limits_openblas()) .acl_openblas()) {
  if (is.null(library) || isTRUE(.acl_blas_state$limited)) return(function() invisible(NULL))
  openmp <- library$threads == "OpenMP"
  set <- if (openmp) .acl_openmp_threads else function(n) .C(library$set, n)
  number <- if (openmp) .acl_openmp_threads() else .acl_openblas_number()
  set(1L)
  .acl_blas_state$limited <- TRUE
  function() {
    .acl_blas_state$limited <- FALSE
    set(number)
    invisible(NULL)
  }
}

# Start new R processes, with one BLAS thread each when this process is limited
# to one. They read the number of threads when they start.
.acl_start_processes <- function(n, limit = .acl_limits_openblas()) {
  if (limit) {
    one <- c(OPENBLAS_NUM_THREADS = "1", OMP_NUM_THREADS = "1")
    old <- Sys.getenv(names(one), unset = NA)
    on.exit({
      Sys.unsetenv(names(old)[is.na(old)])
      if (!all(is.na(old))) do.call(Sys.setenv, as.list(old[!is.na(old)]))
    })
    do.call(Sys.setenv, as.list(one))
  }
  parallel::makeCluster(n, type = "PSOCK")
}

.acl_fork_reason <- function(os = .Platform$OS.type, gui = .Platform$GUI,
                             front_ends = Sys.getenv(c("RSTUDIO", "POSITRON")),
                             blas = .acl_blas_path(), threads = .acl_blas_thread_limit(),
                             limited = .acl_limits_openblas(blas, threads)) {
  if (!identical(os, "unix")) return("Windows: forked processes are not available, so socket workers are used")
  if (gui %in% c("AQUA", "Rgui", "RStudio") || any(front_ends == "1"))
    return("GUI front-end (R.app, RGui, RStudio or Positron): forking is discouraged, so socket workers are used")
  if (isTRUE(grepl("Accelerate|vecLib", blas)))
    return("Apple's Accelerate BLAS is multithreaded: forking is discouraged, so socket workers are used")
  library_name <- .acl_blas_name(blas)
  if (limited) return(.acl_fork_ok)
  if (!.acl_blas_fork_ok(library_name, threads))
    return(paste("the BLAS library may run OpenMP threads: forking is discouraged, so socket workers are used",
                 "(check OMP_NUM_THREADS=1 and library-specific limits before starting R)"))
  if (.acl_openblas_threaded(library_name, threads))
    return(paste("OpenBLAS runs several threads in every forked process, which makes a fit slower, so socket workers are used",
                 "(set OPENBLAS_NUM_THREADS=1 before starting R to use forked processes)"))
  .acl_fork_ok
}
.acl_fork_safe <- function(os = .Platform$OS.type, gui = .Platform$GUI,
                           front_ends = Sys.getenv(c("RSTUDIO", "POSITRON")),
                           blas = .acl_blas_path(), threads = .acl_blas_thread_limit(),
                           limited = .acl_limits_openblas(blas, threads))
  identical(.acl_fork_reason(os, gui, front_ends, blas, threads, limited), .acl_fork_ok)

# The reason shown by alscl_speed_info(), for the backend that fits will use.
# `automatic` is the reason for the automatic choice; an override through
# options(ALSCL.sd_backend = ) is named when it changes that choice.
# `problem` is the value of .acl_unconfirmed(): NULL, or why the comparison
# with TMB::sdreport() in this session did not confirm the calculation.
.acl_sd_reason <- function(cores, backend, choice = getOption("ALSCL.sd_backend", "auto"),
                           problem = NULL, automatic = .acl_fork_reason()) {
  if (cores <= 1L) return("one core for standard errors, so no parallel workers are started")
  if (!is.null(problem)) return(paste0(problem, ", so TMB::sdreport() is used"))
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

# Outcomes of .acl_compare_sdreport() in this session, by compiled model and
# method: "identical", "different", or "failed: " with the reason.
.acl_comparisons <- new.env(parent = emptyenv())

# The calculations that a fit uses only after a comparison with
# TMB::sdreport(). The blocked delta method runs in the main process where
# forked processes are not used, so it needs no socket workers.
.acl_compared_methods <- function(ncores, backend, level, delta) {
  blocked <- level == "full" && delta == "blocked"
  c(if (blocked) "blocked",
    if (ncores > 1L && (backend == "fork" || (level == "full" && !blocked))) backend)
}

# Whether the calculation of standard errors by `method` gives the results of
# TMB::sdreport() on this computer: "fork" (forked processes), "socket" (socket
# workers) or "blocked" (the blocked delta method). The calculation follows the
# steps of sdreport() and uses functions internal to TMB, which a TMB release
# can change. The two are therefore compared on a small model before the first
# use in a session, once for each compiled model and method. An error, for
# example when socket workers do not start, gives a warning and also counts for
# the rest of the session: waiting for workers can take two minutes, which
# every fit would repeat. Returns list(ok, note); the note says why a
# calculation cannot be used.
.acl_sdreport_comparison <- function(dll, method = c("fork", "socket", "blocked")) {
  method <- match.arg(method)
  key <- paste(dll, method)
  if (is.null(.acl_comparisons[[key]]))
    .acl_comparisons[[key]] <- tryCatch(.acl_compare_sdreport(dll, method), error = function(e) {
      warning("The comparison with TMB::sdreport() on a small model failed (", conditionMessage(e),
              "); computing standard errors sequentially in this session.", call. = FALSE)
      paste("failed:", conditionMessage(e))
    })
  outcome <- .acl_comparisons[[key]]
  if (outcome == "identical") return(list(ok = TRUE, note = ""))
  list(ok = FALSE, note =
    if (outcome != "different") paste("the comparison with TMB::sdreport()", outcome)
    else paste(if (method == "blocked") "the blocked delta method did not agree with TMB::sdreport()"
               else "the parallel calculation was not identical to TMB::sdreport()",
               "in the comparison on this computer"))
}

# Comparisons of this session, for alscl_speed_info(): model, method, outcome.
.acl_comparison_table <- function() {
  keys <- sort(ls(.acl_comparisons))
  data.frame(model = sub("_.*$", "", keys), method = sub("^.* ", "", keys),
             outcome = vapply(keys, function(key) .acl_comparisons[[key]], character(1), USE.NAMES = FALSE))
}

# Why this session does not use one of the calculations in `methods`: the
# comparison did not confirm it for any of the models that were compared. NULL
# when a comparison confirmed each calculation or has not run yet.
.acl_unconfirmed <- function(methods, done = .acl_comparison_table()) {
  for (method in methods) {
    outcomes <- done$outcome[done$method == method]
    if (!length(outcomes) || "identical" %in% outcomes) next
    failed <- setdiff(outcomes, "different")
    return(paste("the comparison with TMB::sdreport()",
                 if (length(failed)) failed[1L] else "found different results on this computer"))
  }
  NULL
}

# The comparisons of this session in words.
.acl_comparison_text <- function(done = .acl_comparison_table()) {
  if (!nrow(done)) return("runs before the first parallel calculation of a session")
  labels <- c(fork = "forked processes", socket = "socket workers", blocked = "blocked delta method")
  done$outcome <- sub(":.*$", "", done$outcome) # The row "reason" gives the reason of a failure.
  text <- character()
  for (outcome in c("identical", "different", "failed")) for (method in names(labels)) {
    models <- unique(done$model[done$method == method & done$outcome == outcome])
    if (!length(models)) next
    text <- c(text, paste0(
      if (method == "blocked" && outcome == "identical") "equal to rounding" else outcome,
      " for ", paste(models, collapse = " and "), " (", labels[[method]], ")",
      if (outcome != "identical") paste0(", so ", if (length(models) > 1L) "their" else "its",
                                         " standard errors are sequential")))
  }
  paste(text, collapse = "; ")
}

# Compute the standard errors of the small model with TMB::sdreport() and by
# `method`. Returns "identical" when all results are identical and otherwise
# "different". The blocked delta method changes the order of the floating-point
# operations, so for it the reported values and standard errors may differ by
# 1e-8 (relative). Starting socket workers draws random numbers; the random
# number state of the session is restored.
.acl_compare_sdreport <- function(dll, method) {
  restore_rng <- .acl_preserve_rng()
  on.exit(restore_rng(), add = TRUE)
  # Start socket workers although the small model needs only a moment.
  old <- options(ALSCL.sd_socket_min_seconds = 0)
  on.exit(options(old), add = TRUE)
  quiet <- function(x) withCallingHandlers(x, warning = function(w)
    if (grepl("NaNs produced", conditionMessage(w), fixed = TRUE)) invokeRestart("muffleWarning"))
  blocked <- method == "blocked"
  obj <- .acl_small_model(dll)
  reference <- quiet(TMB::sdreport(obj, par.fixed = obj$par, getReportCovariance = FALSE))
  obj <- .acl_small_model(dll)
  result <- quiet(.acl_sdreport(obj, obj$par, ncores = if (blocked) 1L else 2L, compare = FALSE,
    fallback = FALSE, backend = if (method == "socket") "socket" else "fork", level = "full",
    delta = if (blocked) "blocked" else "exact"))
  agree <- function(part) {
    x <- reference[[part]]; y <- result[[part]]
    if (blocked && part %in% c("value", "sd"))
      return(length(x) == length(y) && isTRUE(all(abs(x - y) <= 1e-8 * abs(x))))
    identical(x, y)
  }
  same <- identical(names(reference), names(result)) &&
    all(vapply(setdiff(names(reference), "env"), agree, logical(1)))
  if (same) "identical" else "different"
}

# The small model of .acl_compare_sdreport() for the compiled template `dll`:
# 8 length bins, 4 ages, 4 time steps, four estimated fixed effects and the
# random effects. Every value is given here, so the comparison does not depend
# on the defaults of create_parameters(). The observations are the expected
# index at these values plus small deviations, so that the Hessian is positive
# definite and every standard error is finite.
.acl_small_model <- function(dll) {
  acl <- startsWith(dll, "ACL_")
  L <- 8L; A <- 4L; Y <- 4L
  data <- list(logN_at_len = matrix(0, L, Y), na_matrix = matrix(1, L, Y), log_q = numeric(L),
    len_mid = seq(10, 45, by = 5), len_border = seq(12.5, 42.5, by = 5), age = seq_len(A),
    Y = Y, A = A, L = L, weight = matrix(seq_len(L) / 10, L, Y), mat = matrix(0.5, L, Y),
    M = 0.2, growth_step = 1)
  parameters <- c(
    list(log_init_Z = log(0.6), mean_log_R = log(100), logit_log_R = 0, mean_log_F = log(0.3),
         logit_log_F_y = 0, log_vbk = log(0.3), log_Linf = log(50), log_cv_len = log(0.15)),
    if (acl) list(log_std_log_N0 = log(0.3), log_std_log_R = log(0.3), log_std_log_F = log(0.3),
                  logit_log_F_a = 0, t0 = 0, log_std_index = log(0.3))
    else list(log_sigma_log_N0 = log(0.3), log_sigma_log_R = log(0.3), log_sigma_log_F = log(0.3),
              logit_log_F_l = 0, log_t0 = log(0.01), log_cv_grow = log(0.3), log_sigma_index = log(0.3)),
    list(dev_log_R = numeric(Y), dev_log_F = matrix(0, if (acl) A else L, Y), dev_log_N0 = numeric(A - 1L)))
  expected <- TMB::MakeADFun(data, parameters, DLL = dll, type = "Fun", silent = TRUE)
  data$logN_at_len <- expected$report(unlist(expected$env$parameters))$Elog_index +
    0.1 * outer(seq_len(L), seq_len(Y), function(i, j) sin(3 * i + 5 * j))
  estimated <- c("log_init_Z", "mean_log_R", "mean_log_F", if (acl) "log_std_index" else "log_sigma_index")
  random <- c("dev_log_R", "dev_log_F", "dev_log_N0")
  fixed <- setdiff(names(parameters), c(estimated, random))
  obj <- TMB::MakeADFun(data, parameters, random = random, DLL = dll, silent = TRUE,
                        map = stats::setNames(rep(list(factor(NA)), length(fixed)), fixed))
  obj$fn(obj$par)
  obj
}

.acl_parallel_error <- function(message)
  structure(class = c("acl_parallel_error", "error", "condition"),
            list(message = message, call = NULL))

# parallel::mclapply() that fails loudly: a failure to fork, a worker error
# or a worker killed by the system becomes an error of class
# "acl_parallel_error" instead of a silently missing element. A fit has limited
# OpenBLAS already. The limit is set here as well, because a forked process can
# wait forever when it calls OpenBLAS with several OpenMP threads.
.acl_mclapply <- function(X, FUN, ncores, ...) {
  end_limit <- .acl_limit_openblas()
  on.exit(end_limit())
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
    # A forked process that crashes deletes the temporary folder of this
    # session, which the next compilation needs.
    tempdir(check = TRUE)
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
# doDeltaMethod(chunk = i); unchanged from TMB 1.9.18 to 1.9.27). `s` holds the
# ADREPORT object (obj2), the objective's evaluation function (f), the
# random-effect indices (r), the joint mode (par), the ADREPORT values (phi),
# the fixed-effect covariance (Vtheta) and the random-effect Hessian. It uses
# only its arguments, base R and Matrix, so socket workers can run it without
# ALSCL.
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
# `compare` is passed to .acl_delta_socket().
.acl_delta_sd <- function(obj, par, Vtheta, ncores, backend = "fork",
                          min_seconds = .acl_socket_threshold(), compare = FALSE) {
  s <- .acl_delta_state(obj, par, Vtheta)
  if (is.null(s))
    return(list(value = numeric(0), sd = numeric(0), method = "sequential", cores = 1L))
  phi <- s$phi
  if (backend == "socket") {
    res <- .acl_delta_socket(obj, s, ncores, min_seconds, compare)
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
# With compare = TRUE the comparison with TMB::sdreport() runs here, just
# before the workers start: short fits never start workers, and starting them
# can make a firewall ask for permission. When it does not confirm the socket
# workers, a condition of class "acl_parallel_unconfirmed" ends the calculation.
.acl_delta_socket <- function(obj, s, ncores, min_seconds, compare = FALSE) {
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
  if (compare) {
    comparison <- .acl_sdreport_comparison(env$DLL, "socket")
    if (!comparison$ok)
      stop(structure(class = c("acl_parallel_unconfirmed", "error", "condition"),
                     list(message = comparison$note, call = NULL)))
  }
  cl <- tryCatch(.acl_start_processes(workers),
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
# sequential TMB::sdreport() for one core, when the comparison on a small model
# (.acl_sdreport_comparison()) did not confirm the parallel calculation, or,
# with a warning, if the parallel calculation fails. The comparison itself and
# the tests of the parallel code use compare = FALSE, and fallback = FALSE so
# that a parallel failure is an error rather than a silent comparison of TMB
# with itself. The attribute "acl_sd_info" records how the standard errors
# were computed and how long they took.
#
# `level` (see .acl_se_level()) reduces the work: "hessian" stops after the
# fixed-effect covariance, identical to TMB::sdreport(skip.delta.method =
# TRUE), with the Hessian still computed in forked processes where that is
# selected; "none" returns NULL, which .acl_fit() treats as standard errors
# not available. `delta` (see .acl_delta_method()) = "blocked" replaces the
# per-quantity delta method by .acl_delta_blocked() when the comparison
# confirmed it; only that choice gives up identity with TMB::sdreport().
.acl_sdreport <- function(obj, par.fixed, ncores = .acl_cores(), compare = TRUE,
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
  # With socket workers the Hessian is computed in the main process, so the
  # "hessian" level has nothing to run in parallel.
  if (skip && backend != "fork") return(sequential("fixed-effect covariance only"))
  if (compare) for (method in .acl_compared_methods(ncores, backend, level, delta)) {
    # Socket workers are compared in .acl_delta_socket(), only if they will
    # start. When this was done before, its outcome counts already here, so
    # that the Hessian is not computed twice.
    if (method == "socket" && is.null(.acl_comparisons[[paste(obj$env$DLL, method)]])) next
    comparison <- .acl_sdreport_comparison(obj$env$DLL, method)
    if (!comparison$ok) return(sequential(comparison$note))
  }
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
    else .acl_delta_sd(obj, par, ans$cov.fixed, ncores, backend, compare = compare)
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
  tryCatch(in_parallel(), acl_parallel_unconfirmed = function(e) sequential(conditionMessage(e)),
           acl_parallel_error = function(e) {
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
