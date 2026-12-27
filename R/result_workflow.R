# Attach plain inputs rather than retaining a caller environment or TMB pointer.
# The library is kept in settings and not in args: settings names the library
# that was used, also when the argument was "auto" or NULL.
.acl_attach_recipe <- function(result, model, args) {
  framework <- .acl_framework(model, framework = args$framework)
  args$framework <- NULL
  result$recipe <- list(schema_version = 1L, model = tolower(model), args = .acl_drop_t0_sources(args),
    versions = list(ALSCL = as.character(utils::packageVersion("ALSCL")),
                    TMB = as.character(utils::packageVersion("TMB")),
                    R = as.character(getRversion())),
    implementation = .acl_implementation(model),
    # The library that was used, not the setting "auto", so that refits,
    # profiles and self-tests of this fit keep it.
    settings = list(ALSCL.framework = framework,
                    ALSCL.sd_cores = getOption("ALSCL.sd_cores", "auto")))
  class(result) <- c("alscl_fit", "list")
  result
}

# Read an optional source-checkout revision without invoking git or storing paths.
.acl_checkout_revision <- function(root) {
  if (!is.character(root) || length(root) != 1L || is.na(root) || !nzchar(root) || !dir.exists(root))
    return(NA_character_)
  read_text <- function(path) {
    if (!file.exists(path) || dir.exists(path)) return(character())
    readLines(path, warn = FALSE)
  }
  valid_sha <- function(x) length(x) == 1L && !is.na(x) &&
    grepl("^([a-fA-F0-9]{40}|[a-fA-F0-9]{64})$", x)
  tryCatch({
    git_dir <- file.path(root, ".git")
    if (!dir.exists(git_dir)) {
      pointer <- read_text(git_dir)
      if (length(pointer) != 1L || !startsWith(pointer, "gitdir: ")) return(NA_character_)
      path <- substring(pointer, 9L)
      git_dir <- if (grepl("^(/|[A-Za-z]:[/\\\\])", path)) path else file.path(root, path)
    }
    head <- read_text(file.path(git_dir, "HEAD"))
    if (valid_sha(head)) return(tolower(head))
    if (length(head) != 1L || !startsWith(head, "ref: ")) return(NA_character_)
    ref <- substring(head, 6L)
    common <- read_text(file.path(git_dir, "commondir"))
    common_dir <- if (length(common) == 1L) {
      if (grepl("^(/|[A-Za-z]:[/\\\\])", common)) common else file.path(git_dir, common)
    } else git_dir
    for (directory in unique(c(git_dir, common_dir))) {
      sha <- read_text(file.path(directory, ref))
      if (valid_sha(sha)) return(tolower(sha))
      packed <- strsplit(read_text(file.path(directory, "packed-refs")), " ", fixed = TRUE)
      for (entry in packed) if (length(entry) == 2L && identical(entry[2L], ref) && valid_sha(entry[1L]))
        return(tolower(entry[1L]))
    }
    NA_character_
  }, error = function(e) NA_character_)
}

.acl_source_identity <- function(description, root) {
  field <- function(name) {
    value <- description[[name]]
    if (is.character(value) && length(value) == 1L && !is.na(value) && nzchar(value)) value else NA_character_
  }
  revision <- .acl_checkout_revision(root)
  revision_source <- if (!is.na(revision)) "checkout HEAD" else NA_character_
  if (is.na(revision)) {
    candidate <- field("RemoteSha")
    if (!is.na(candidate) && grepl("^([a-fA-F0-9]{40}|[a-fA-F0-9]{64})$", candidate)) {
      revision <- tolower(candidate)
      revision_source <- "DESCRIPTION RemoteSha"
    }
  }
  list(revision = revision, revision_source = revision_source,
    repository = field("Repository"), remote_type = field("RemoteType"), built = field("Built"))
}

.acl_implementation <- function(model) {
  description_file <- system.file("DESCRIPTION", package = "ALSCL")
  description <- tryCatch(as.list(read.dcf(description_file)[1L, ]), error = function(e) list())
  files <- c(paste0(toupper(model), ".cpp"), "model_math.hpp")
  paths <- vapply(files, function(file) system.file("extdata", file, package = "ALSCL"), character(1))
  hashes <- stats::setNames(rep(NA_character_, length(files)), files)
  present <- nzchar(paths) & file.exists(paths)
  hashes[present] <- unname(tools::md5sum(paths[present]))
  root <- if (nzchar(description_file)) dirname(description_file) else NA_character_
  r_files <- if (!is.na(root)) sort(list.files(file.path(root, "R"), pattern = "[.][Rr]$", full.names = TRUE)) else character()
  r_hashes <- stats::setNames(unname(tools::md5sum(r_files)), basename(r_files))
  blas <- unname(extSoftVersion()["BLAS"])
  list(source = .acl_source_identity(description, root),
    model_sources = hashes, r_sources = r_hashes,
    runtime = list(platform = R.version$platform, arch = R.version$arch, os = R.version$os,
      BLAS = if (length(blas) == 1L && !is.na(blas)) basename(blas) else NA_character_,
      LAPACK = La_version(), Matrix = as.character(utils::packageVersion("Matrix")),
      RcppEigen = as.character(utils::packageVersion("RcppEigen"))))
}

.acl_check_implementation <- function(recipe) {
  saved <- recipe$implementation
  if (!is.list(saved)) return(invisible(NULL))
  current <- .acl_implementation(recipe$model)
  changed <- character()
  different <- function(old, new) is.character(old) && length(old) == 1L &&
    !is.na(old) && nzchar(old) && is.character(new) && length(new) == 1L &&
    !is.na(new) && nzchar(new) && !identical(old, new)
  for (file in intersect(names(saved$model_sources), names(current$model_sources)))
    if (different(unname(saved$model_sources[file]), unname(current$model_sources[file])))
      changed <- c(changed, paste0("model source ", file))
  if (length(saved$r_sources) && length(current$r_sources) &&
      !identical(saved$r_sources[order(names(saved$r_sources))], current$r_sources[order(names(current$r_sources))]))
    changed <- c(changed, "R source files")
  if (different(saved$source$revision, current$source$revision)) changed <- c(changed, "source revision")
  for (package in c("ALSCL", "TMB"))
    if (different(recipe$versions[[package]], as.character(utils::packageVersion(package))))
      changed <- c(changed, paste(package, "version"))
  for (package in c("Matrix", "RcppEigen"))
    if (different(saved$runtime[[package]], current$runtime[[package]]))
      changed <- c(changed, paste(package, "version"))
  if (length(changed)) warning("The current implementation differs from the saved assessment (",
    paste(changed, collapse = "; "), "). Results may differ.",
    call. = FALSE)
  invisible(changed)
}

.acl_recipe <- function(fit) {
  .acl_stop_if_failed(fit)
  r <- fit[["recipe"]]
  if (!is.list(r) || !identical(r$schema_version, 1L) ||
      length(r$model) != 1L || !r$model %in% c("acl", "alscl") || !is.list(r$args))
    stop("A complete fit recipe is required. Refit with the current package or supply x when saving an older result.", call. = FALSE)
  r
}

.acl_conf_level <- function(x) {
  if (!is.numeric(x) || length(x) != 1L || !is.finite(x) || x <= 0 || x >= 1)
    stop("conf_level must be a finite number strictly between 0 and 1.", call. = FALSE)
  p <- (1 + x) / 2
  if (p == 1) stats::qnorm((1 - x) / 2, lower.tail = FALSE) else stats::qnorm(p)
}

# Inspect the stored recipe to list fixed and inactive parameters. Printing a
# stored assessment must not depend on the input checks of the installed
# version: an archive written by an earlier release can hold inputs that the
# current checks reject. Return the condition in that case, never stop.
.acl_recipe_inspection <- function(recipe) {
  args <- .acl_recipe_map_compat(recipe$args, recipe$model)
  # Optimizer controls do not affect the parameter map. Older archives can
  # contain controls accepted by an earlier fitting implementation.
  args$control <- list()
  tryCatch(inspect_parameters(args, model = recipe$model), error = function(e) e)
}

# A named NULL map entry only releases a default restriction. Release 2.4.3
# accepted such an entry for a parameter that the model does not have (for
# example t0 in a map shared by ACL and ALSCL) and ignored it. Drop these
# entries from a stored recipe so that it describes the same fit as before.
.acl_recipe_map_compat <- function(args, model) {
  mapping <- args$map
  if (!is.list(mapping) || is.data.frame(mapping) || !length(mapping) ||
      is.null(names(mapping))) return(args)
  known <- c(names(create_parameters(model_type = model)$parameters),
             "dev_log_R", "dev_log_F", "dev_log_N0")
  ignored <- vapply(mapping, is.null, logical(1)) & !names(mapping) %in% known
  if (any(ignored)) args["map"] <- list(mapping[!ignored])
  args
}

# ALSCL F at age and total mortality at age for every age and period. The
# template reports them, with standard errors, for the ages before the plus
# group and the periods before the last. Complete the other cells here
# to preserve the template's numerical results. Both branches use NLA,
# numbers by length, age and time step. A scalar M uses ZL. With M by age
# and time step or by length, use FL and M_LAY to calculate survival and
# subtract the mean M weighted by initial numbers at each length. Return
# the reported cells alone when inputs for the selected branch are missing.
.acl_F_at_age <- function(fit) {
  r <- fit$report
  FA <- r$FA; ZA <- r$ZA; NLA <- r$NLA; ZL <- r$ZL
  if (!is.matrix(FA) || !is.numeric(FA)) return(NULL)
  reported <- list(FA = FA, ZA = ZA, complete = FALSE)
  if (!is.null(r$M_LAY)) {
    M <- r$M_LAY; FL <- r$FL
    if (!is.array(NLA) || length(dim(NLA)) != 3L || !is.array(M) || !identical(dim(M), dim(NLA)) ||
        !is.matrix(FL) || !is.matrix(ZA) || !identical(dim(ZA), dim(FA)) ||
        any(!is.finite(NLA)) || any(!is.finite(M)) || any(!is.finite(FL)))
      return(reported)
    L <- dim(NLA)[1L]; A <- dim(NLA)[2L]; Y <- dim(NLA)[3L]
    if (!identical(dim(FA), c(A - 1L, Y - 1L)) || !identical(dim(FL), c(L, Y))) return(reported)
    F_array <- aperm(array(FL, c(L, Y, A)), c(1L, 3L, 2L))
    before <- matrix(apply(NLA, c(2L, 3L), sum), A, Y)
    after <- matrix(apply(NLA * exp(-(F_array + M)), c(2L, 3L), sum), A, Y)
    weight <- NLA + 1e-300
    mean_M <- matrix(apply(weight * M, c(2L, 3L), sum) / apply(weight, c(2L, 3L), sum), A, Y)
    all_Z <- log(pmax(before, 1e-300)) - log(pmax(after, 1e-300))
    all_F <- all_Z - mean_M
    old <- cbind(rep(seq_len(A - 1L), Y - 1L), rep(seq_len(Y - 1L), each = A - 1L))
    all_Z[old] <- ZA; all_F[old] <- FA  # keep the reported values in their cells
    return(list(FA = all_F, ZA = all_Z, complete = TRUE))
  }
  if (!is.array(NLA) || length(dim(NLA)) != 3L || !is.matrix(ZL) || !is.matrix(ZA) ||
      !identical(dim(ZA), dim(FA)) || any(!is.finite(NLA)) || any(!is.finite(ZL)))
    return(reported)
  L <- dim(NLA)[1L]; A <- dim(NLA)[2L]; Y <- dim(NLA)[3L]
  if (!identical(dim(FA), c(A - 1L, Y - 1L)) || !identical(dim(ZL), c(L, Y))) return(reported)
  before <- matrix(apply(NLA, c(2L, 3L), sum), A, Y)
  after <- matrix(vapply(seq_len(Y), function(y)
    colSums(matrix(NLA[, , y], L, A) * exp(-ZL[, y])), numeric(A)), A, Y)
  all_Z <- log(pmax(before, 1e-300)) - log(pmax(after, 1e-300))
  all_F <- all_Z - mean(ZA - FA)   # ZA - FA is the natural mortality rate
  old <- cbind(rep(seq_len(A - 1L), Y - 1L), rep(seq_len(Y - 1L), each = A - 1L))
  all_Z[old] <- ZA; all_F[old] <- FA  # keep the reported values in their cells
  list(FA = all_F, ZA = all_Z, complete = TRUE)
}

# One numerical-screen verdict for every consumer of a fitted result. A fit
# without stored diagnostics is screened from its stored fields, exactly as in
# summary(), compare_models() and the batch status tables.
.acl_numerical_ok <- function(fit) {
  isTRUE(tryCatch(.acl_fit_status(fit)$numerical_ok, error = function(e) FALSE))
}

# The last time step with a positive survey observation, or the last time
# step when the observations are not stored with the fit. F in a period is
# informed only by observations of later periods, so F (and the catch, which
# depends on it) is a prediction from this time step onwards. Used by
# extract_estimates() and relative_catch().
.acl_last_informed <- function(fit, years) {
  observed <- fit$observations
  if (is.matrix(observed) && ncol(observed) == length(years)) {
    with_data <- which(colSums(is.finite(observed) & observed > 0) > 0)
    if (length(with_data)) return(years[max(with_data)])
  }
  max(years)
}

#' Extract the fixed-effect parameter estimates of a fit
#'
#' Returns a table of the fixed-effect parameters of a fit, with estimates,
#' standard errors and approximate confidence intervals on the natural or the
#' working scale (log or logit). The table also lists the fixed parameters when
#' the fit has a recipe, so it shows which values were estimated and which were
#' assumed.
#'
#' @param fit A fitted ACL or ALSCL result, including a fit saved with
#'   [save_assessment()] and read with [read_assessment()].
#' @param scale `"natural"` (default) or `"internal"`, the working scale.
#'   Letter case does not matter.
#' @param conf_level Nominal confidence level of the approximate intervals,
#'   strictly between zero and one.
#' @param mean_log_R_ci Interval for the mean of log recruitment. The default
#'   `"wald"` uses the normal quantile. Use `"t"` for a small-sample
#'   sensitivity analysis with an estimated recruitment process SD and
#'   a fixed recruitment AR(1) coefficient. Use `"profile"` when the
#'   correlation is estimated; it refits the model with `mean_log_R` fixed
#'   over an adaptive grid. `"bootstrap"` with `calibration` gives a bootstrap
#'   t interval, whose critical value comes from refits to simulated surveys.
#'   See Details.
#' @param calibration For `mean_log_R_ci = "bootstrap"`, one [self_test()]
#'   result or a list of results with `process = "resample"`, the starting
#'   values of the original fit (`start = "original"`), the same number of sets
#'   of starting values (nstarts) and the original observation mask. The
#'   effective fixed values and optimizer bounds must match the fit. Use NULL
#'   for the other methods.
#' @param ncores For `mean_log_R_ci = "profile"`, the maximum number of
#'   simultaneous profile refits. The default runs one at a time.
#'   The calling session keeps its standard-error settings. Each socket
#'   worker uses one core for standard errors.
#'   Parallel batches share workers only within this interval. A batch
#'   containing one point runs in the calling R session.
#' @return A data frame with parameter, scale, status, estimate, std_error,
#'   conf_low, conf_high and numerical_ok. Fixed parameters are included when
#'   the fit has a recipe, with NA standard errors and intervals; without a
#'   recipe, only the estimated parameters can be identified. Random effects
#'   are not included.
#' @details Natural-scale estimates use exp for log and mean_log parameters,
#'   plogis for logit parameters (2 * plogis - 1 with correlation_range =
#'   "symmetric"), identity for ACL t0 and t0_lower + exp for ALSCL log_t0. The
#'   natural-scale SE uses the delta method. Interval endpoints transform an
#'   interval on the working scale. exp(mean_log_F) and exp(mean_log_R) are the
#'   medians of the F and recruitment processes, not arithmetic means over
#'   time. Parameter names keep their spelling in the code, which shows the
#'   transformation. Unavailable or invalid covariance entries give NA
#'   uncertainty, never zero. numerical_ok is the verdict of the convergence
#'   diagnostics of the fit (gradient, Hessian and covariance matrix, bounds
#'   and parameters at their limit), the same that summary() reports; do not
#'   read the intervals of a fit that fails these checks as valid uncertainty.
#'   For an estimated correlation at a natural-scale boundary or with a 95
#'   percent Wald interval spanning both practical limits (see [run_acl()]),
#'   the table retains the estimate but gives NA for its standard error and
#'   interval on either scale. This check is independent of conf_level. The
#'   unmodified covariance matrix remains in `fit$vcov` for diagnosis.
#'
#'   With `mean_log_R_ci = "t"`, the interval half-width for `mean_log_R`
#'   on the log scale is `qt((1 + conf_level) / 2, n - 1) * sqrt(n / (n - 1)) * SE`,
#'   where n is the number of model time steps. Each step must have a
#'   positive survey observation. The fit must pass the convergence diagnostics,
#'   estimate both the mean and the process SD, and have unrestricted
#'   recruitment deviations. The AR(1) coefficient must be fixed.
#'
#'   For directly observed Gaussian log recruitment with known correlation
#'   matrix, whitening leaves n - 1 residual degrees of freedom after fitting
#'   the mean. The square root converts the maximum likelihood divisor n to
#'   n - 1. Recruitment is latent in ACL and ALSCL, so the result is an
#'   approximation. Check coverage for the survey design with [self_test()]
#'   and `process = "resample"`. The option changes only these two endpoints.
#'   It preserves the reported SE, fitted model, annual recruitment intervals
#'   and the default Wald intervals in `summary(fit)`.
#'
#'   With `mean_log_R_ci = "profile"`, the interval contains the values of
#'   `mean_log_R` for which twice the increase in negative log likelihood
#'   does not exceed `c^2`. Each
#'   profile point is a refit with `mean_log_R` fixed, from the fitted
#'   optimum, that re-estimates all other free parameters, including the
#'   recruitment correlation and process SD (see [profile_model()]). With
#'   r the signed square root of twice the increase in the negative log
#'   likelihood, the endpoints solve r = +c and r = -c with
#'   `c = sqrt(n * log(1 + q^2 / (n - 1)))`, where
#'   `q = qt((1 + conf_level) / 2, n - 1)`. The count n runs from the first
#'   model step through the last step with a positive survey observation.
#'   It includes gaps within the series and excludes subsequent predictions.
#'   For n independent normal values with unknown SD this cutoff gives
#'   the t interval for their mean; for large n it approaches the normal
#'   quantile. A Wald interval uses the SE at the estimated correlation,
#'   which a short series tends to underestimate, whereas the profile lets
#'   the correlation change with the mean. The fit must pass the convergence
#'   diagnostics. The profile starts at 1, 2, 3, 4, 6 and 10 SE on each side of
#'   the estimate. On a side without a crossing the search distance doubles
#'   until it reaches the cutoff, an optimizer bound or 320 SE. The search then
#'   refines each crossing with up to 18 refits. Only the endpoints for
#'   `mean_log_R` change. The reported SE stays the Wald SE.
#'
#'   Inspect `attr(result, "profile_n")`, `attr(result, "cutoff")` and
#'   `attr(result, "profile")` for n, the cutoff and the evaluated points.
#'   `attr(result, "profile_endpoints")` records the checked point on each side
#'   on the working scale, its signed root, the absolute difference between its
#'   magnitude and the cutoff, and the refit diagnostics. A `verified` endpoint
#'   passes the convergence diagnostics and differs from the cutoff by at most
#'   0.001 in absolute root magnitude. With `nuisance_bound`, another parameter
#'   reaches its optimizer bound, all other convergence diagnostics pass, and
#'   the reported endpoint may depend on that bound. With `unverified` or
#'   `refit_failed`, the endpoint is NA. With `parameter_bound` or
#'   `search_limit`, the interval is open on that side (0 or Inf on the natural
#'   scale). A crossing may exist beyond the region searched. Check warnings
#'   with [profile_model()] before interpreting the interval.
#'
#'   By default every refit computes full standard errors.
#'   `options(ALSCL.profile_method = "auto")` computes only the fixed-effect
#'   covariance during the search and defers standard errors for derived
#'   quantities. It then refits both endpoints or search limits and points
#'   with diagnostic flags using full standard errors. For the ALSCL length
#'   algorithm, this also checks the first outer grid point on each side of
#'   the cutoff. The other search points have no check of derived standard
#'   errors. A prior algorithm fallback, a Hessian-only original fit or a model
#'   report too large to square triggers full calculation throughout.
#'   A change to a signed root, a bound or a screening
#'   decision triggers a complete repeat with full standard errors.
#'   The `"auto"` setting can be slower when many points have diagnostic flags.
#'   `attr(result, "profile_info")` gives the method used, the log-scale
#'   refit values with full standard errors (`full_values`) and any reason
#'   for a repeat (`fallback`). The center comes from the original fit.
#'
#'   When the fit estimates both `mean_log_R` and `logit_log_R`, `"bootstrap"`
#'   gives a bootstrap t interval, whose critical value comes from refits to
#'   simulated data: [self_test()] simulates new surveys and re-estimates all
#'   free parameters. For each passing refit, the symmetric studentized
#'   bootstrap uses the absolute error of mean log recruitment divided by its
#'   own log-scale SE. With m passing refits the critical value is the ordered
#'   error at rank `ceiling((m + 1) * conf_level)`. Increase nsim if this
#'   exceeds m. Use several hundred or more refits per scenario and assess
#'   stability across seeds. Failed refits do not enter this rank.
#'
#'   Supply several [self_test()] results with plausible generating
#'   correlations to use the largest critical value across the scenarios. The
#'   critical value used is at least the Wald quantile. Inspect
#'   `attr(result, "calibration")` for generating correlations, counts, ranks
#'   and critical values. The bootstrap t interval is conditional on the chosen
#'   survey design, generating parameters and passing the checks. It gives wide
#'   intervals when the true correlation is weaker than the scenarios, can give
#'   narrow ones when it is stronger than all of them, and cannot guarantee
#'   coverage outside the simulated settings. Keep any simulations used to
#'   measure coverage separate from the refits used for the bootstrap t
#'   interval. The matching checks include fixed values and bounds derived from
#'   the original survey, even when the inputs left them at their defaults.
#'   Repeat [self_test()] for an older result without this record.
#'
#'   Fixed and inactive parameters are listed by inspecting the stored recipe
#'   with [inspect_parameters()]. A saved fit can hold inputs that the current
#'   input checks reject. The table then contains the estimated parameters
#'   only, a warning gives the reason, and the reason is stored in the
#'   "inspection_error" attribute.
#' @examples
#' \donttest{
#' fit <- run_acl(YTF_example, silent = TRUE)
#' extract_parameters(fit)
#' extract_parameters(fit, scale = "internal")
#' }
#' @export
extract_parameters <- function(fit, scale = c("natural", "internal"), conf_level = .95,
                               mean_log_R_ci = c("wald", "t", "profile", "bootstrap"),
                               calibration = NULL, ncores = 1) {
  scale <- .acl_match_choice(scale, partial = TRUE); z <- .acl_conf_level(conf_level)
  mean_log_R_ci <- .acl_match_choice(mean_log_R_ci)
  .acl_stop_if_failed(fit)
  if (mean_log_R_ci != "bootstrap" && !is.null(calibration))
    stop("calibration requires mean_log_R_ci = \"bootstrap\".", call. = FALSE)
  ncores <- .acl_positive_integer(ncores, "ncores")
  critical <- if (mean_log_R_ci == "t") .acl_recruitment_t(fit, conf_level)
  if (mean_log_R_ci == "bootstrap") {
    runs <- .acl_recruitment_bootstrap(fit, calibration, conf_level)
    critical <- max(z, runs$critical)
  }
  profile <- if (mean_log_R_ci == "profile") .acl_recruitment_profile(fit, conf_level, ncores)
  out <- .acl_extract_parameters(fit, scale, z, critical, profile$interval)
  if (!is.null(profile)) {
    attr(out, "profile") <- profile$points
    attr(out, "cutoff") <- profile$cutoff
    attr(out, "profile_n") <- profile$n
    attr(out, "profile_endpoints") <- profile$endpoints
    attr(out, "profile_info") <- profile$info
  }
  if (mean_log_R_ci == "bootstrap") {
    attr(out, "calibration") <- runs
    attr(out, "critical_value") <- critical
  }
  problem <- attr(out, "inspection_error")
  if (!is.null(problem))
    warning("Fixed parameters are not listed: the stored inputs do not pass the current input checks (",
            problem, "). The table contains the estimated parameters only.", call. = FALSE)
  out
}

.acl_recruitment_t <- function(fit, conf_level) {
  free <- names(fit$opt$par)
  if (!"mean_log_R" %in% free)
    stop("The t interval requires an estimated mean_log_R.", call. = FALSE)
  if ("dev_log_R" %in% fit$restricted_random)
    stop("The t interval requires unrestricted dev_log_R.", call. = FALSE)
  if (!any(c("log_sigma_log_R", "log_std_log_R") %in% free))
    stop("The t interval requires an estimated recruitment process SD.", call. = FALSE)
  if ("logit_log_R" %in% free)
    stop("The t interval requires a fixed recruitment correlation (logit_log_R).",
         call. = FALSE)
  n <- length(fit$year)
  y <- fit$observations
  if (n < 2L || !is.matrix(y) || !is.numeric(y) || ncol(y) != n ||
      any(colSums(is.finite(y) & y > 0) == 0))
    stop("The t interval requires at least two time steps and a positive survey observation in every step.",
         call. = FALSE)
  if (!.acl_numerical_ok(fit))
    stop("The t interval requires a fit that passes the convergence diagnostics.", call. = FALSE)
  stats::qt((1 - conf_level) / 2, df = n - 1L, lower.tail = FALSE) * sqrt(n / (n - 1L))
}

.acl_extract_parameters <- function(fit, scale, z, recruitment_critical = NULL,
                                    recruitment_interval = NULL) {
  par <- fit$opt$par
  if (!is.numeric(par) || !length(par) || is.null(names(par)) ||
      anyDuplicated(names(par)) || any(!is.finite(par)))
    stop("fit must contain finite, uniquely named fixed-effect estimates in opt$par.", call. = FALSE)
  values <- par; status <- rep("estimated", length(par)); names(status) <- names(par)
  problem <- NULL
  if (!is.null(fit[["recipe"]])) {
    recipe <- .acl_recipe(fit)
    inspection <- .acl_recipe_inspection(recipe)
    if (inherits(inspection, "error")) {
      problem <- conditionMessage(inspection)
      inspection <- NULL
    }
    # Inspection is also authoritative for data-adjusted fixed starting values.
    fixed <- if (is.null(inspection)) NULL else
      inspection[inspection$kind == "fixed_effect" &
                 !inspection$parameter %in% names(par), , drop = FALSE]
    if (!is.null(fixed) && nrow(fixed)) {
      fixed_values <- vapply(fixed$start, function(v) as.numeric(v)[1L], numeric(1))
      names(fixed_values) <- fixed$parameter
      values <- c(values, fixed_values)
      status <- c(status, stats::setNames(ifelse(fixed$status == "inactive", "inactive", "fixed"), fixed$parameter))
    }
  }
  se <- rep(NA_real_, length(values)); names(se) <- names(values)
  cov <- fit$vcov
  if (is.matrix(cov) && is.numeric(cov) && identical(dim(cov), c(length(par), length(par)))) {
    if (is.null(rownames(cov))) dimnames(cov) <- list(names(par), names(par))
    if (identical(rownames(cov), colnames(cov)) && all(names(par) %in% rownames(cov))) {
      d <- diag(cov[names(par), names(par), drop = FALSE])
      good <- is.finite(d) & d >= 0
      se[names(par)[good]] <- sqrt(d[good])
    }
  }
  settings <- .acl_scale_settings(fit)
  screened <- .acl_correlation_screen(par, se[names(par)], settings$symmetric)
  se[c(screened$boundary, screened$wide)] <- NA_real_
  lo <- values - z * se; hi <- values + z * se
  if (!is.null(recruitment_critical)) {
    half_width <- recruitment_critical * se["mean_log_R"]
    lo["mean_log_R"] <- values["mean_log_R"] - half_width
    hi["mean_log_R"] <- values["mean_log_R"] + half_width
  }
  if (!is.null(recruitment_interval)) {
    lo["mean_log_R"] <- recruitment_interval[["lower"]]
    hi["mean_log_R"] <- recruitment_interval[["upper"]]
  }
  if (scale == "natural") {
    transform <- function(x) vapply(seq_along(values), function(i)
      .acl_parameter_transform(names(values)[i], x[i], settings = settings), numeric(1))
    se <- se * vapply(seq_along(values), function(i)
      abs(.acl_parameter_transform(names(values)[i], values[i], derivative = TRUE, settings = settings)), numeric(1))
    lo <- transform(lo); hi <- transform(hi); values <- stats::setNames(transform(values), names(values))
  }
  out <- data.frame(parameter = names(values), scale = scale, status = unname(status),
    estimate = unname(values), std_error = unname(se), conf_low = unname(lo),
    conf_high = unname(hi), numerical_ok = .acl_numerical_ok(fit), row.names = NULL)
  attr(out, "inspection_error") <- problem
  out
}

#' Extract population estimates with explicit time and group coordinates
#'
#' Returns the estimated population quantities of a fit (spawning stock
#' biomass, recruitment, biomass, abundance, catch and fishing mortality, in
#' total, at age or at length) as one long table with the time step, age and
#' length of every row, standard errors and confidence intervals. Use it to
#' report, tabulate or plot the estimates outside the package.
#'
#' @param fit A fitted ACL or ALSCL result, including a fit saved with
#'   [save_assessment()] and read with [read_assessment()].
#' @param quantities Character vector of reported population quantities. F resolves
#'   to age-specific F for ACL and length-specific FL for ALSCL. Both models
#'   report SSB, Rec, B, N, CN, NA, NL, BL, SBL, CNA and F. ALSCL also
#'   reports CB, BA, SBA, CNL, CBA, CBL, FL, FA and the joint arrays NLA, BLA,
#'   SBLA, CNLA and CBLA; asking an ACL fit for these is an error.
#'   Numbers at age can be requested as N_at_age, an alias of NA. A table with
#'   the label "NA" loses that label when it is written to a CSV file and read
#'   back with the default settings of \code{read.csv()}, which read "NA" as a
#'   missing value (use N_at_age, or \code{na.strings = ""} when reading).
#'   In the fitted report the matrix is \code{fit$report[["NA"]]}; the
#'   double brackets are needed because NA is a reserved word in R.
#'   Letter case does not matter, so \code{"ssb"} gives the same as \code{"SSB"} and \code{"n_at_age"} the same as \code{"N_at_age"}.
#' @param conf_level Nominal confidence level of the approximate intervals
#'   on the reported scale, strictly between zero and one.
#' @param interval Form of the interval. `"lognormal"` (default) is
#'   `exp(log(estimate) +/- z * SE / estimate)`, as in the plots of the
#'   package and in [self_test()]. `"wald"` is `estimate +/- z * SE`.
#'   Letter case does not matter.
#' @return A long data frame with quantity, report_name, year, age, length,
#'   length_label, estimate, std_error, conf_low, conf_high, numerical_ok and
#'   extrapolated. Unavailable standard errors stay NA, and F is neither
#'   averaged nor converted to an annual rate. numerical_ok is the verdict of
#'   the convergence diagnostics of the fit (gradient, Hessian and covariance
#'   matrix, bounds and parameters at their limit), the same that summary()
#'   reports. extrapolated is TRUE for rows that no later survey observation
#'   informs directly, namely rows that depend on the fishing mortality rate
#'   (F) of the last time step and every row after the last time step with a
#'   survey observation. The column marks this position in time; how such a
#'   value is obtained depends on the map of the F deviations (see Details).
#' @details Estimates come from report. Complete finite nonnegative standard errors
#'   come from exact matching rows of est_std. Incomplete uncertainty for a quantity
#'   remains NA, and so do its interval bounds. Lognormal intervals of a
#'   positive estimate stay positive. An estimate of zero, or one whose
#'   lognormal upper bound overflows, keeps the Wald bounds with the lower
#'   bound stopped at zero, and a negative estimate keeps the Wald bounds.
#'   Wald intervals are not truncated at zero. FA is labelled with the age
#'   and time step at the start of the survival interval of the cohort, not
#'   at its end.
#'
#'   The survey index of a time step measures abundance at its start, so F
#'   of a time step affects the index only from the next time step on. No
#'   later survey observation therefore informs F in the last time step, and
#'   how the reported F of that time step (F and FL) is obtained depends on
#'   the map of the log F deviations (dev_log_F). When the deviations of the
#'   last time step are estimated freely, as in the default map, F of each
#'   age class or length bin is the first-order autoregressive (AR(1))
#'   prediction from the time step before, exp(mean_log_F + phi * d), with d
#'   the deviation of that time step and phi the correlation over time
#'   (phi_log_F_y in the report). Its standard error combines the process
#'   error of the last time step with the uncertainty of d and of the
#'   estimated parameters, which the data of earlier time steps inform, so
#'   it is larger than the standard error of the process error alone. When
#'   map ties the deviations of the last time step to those of an earlier
#'   time step, both time steps share one F, which the survey informs through
#'   the earlier time step, and a change in the last survey observation
#'   changes both. When map fixes them, F is exp(mean_log_F + d) with the
#'   fixed value d, and its standard error reflects only the uncertainty of
#'   mean_log_F (zero when mean_log_F is fixed as well). Catch in number (CN,
#'   CNA, CNL, CNLA) and catch in weight (CB, CBA, CBL, CBLA) of the last time
#'   step are the product of an abundance that the data inform and this F.
#'   These rows have extrapolated = TRUE whatever the map, as do the rows of
#'   ALSCL F at age (FA) of the last time step. When the last time steps have
#'   no positive survey observation, the same applies to F and catch from the
#'   last time step with an observation onwards, and every other quantity
#'   (SSB, B, N, Rec and the quantities at age and at length) is a prediction
#'   in the time steps after it; all these rows have extrapolated = TRUE.
#'
#'   For ALSCL, FA covers every age, including the plus group, and every time
#'   step. The fitted report (\code{fit$report$FA}) holds the ages before
#'   the plus group and the time steps before the last, with standard errors.
#'   To fill the other cells, the function uses numbers at length and age
#'   (NLA) and, for a scalar M, total mortality at length (ZL). With M by
#'   age and time step or by length, it uses NLA, F at length (FL) and
#'   the array of natural mortality rates (M_LAY). F at age is then total
#'   mortality at age minus the mean M weighted by numbers at each length
#'   of that age at the start of the time step. Standard errors for the
#'   added cells are NA.
#'
#'   FA is a summary derived from the fit; survival and catch in the model
#'   use FL. With M that varies with length, FA can be negative, in the
#'   reported and in the added cells. The survival of an age class averages
#'   exp(-M) over its lengths before the logarithm is taken, so the
#'   subtracted mean M is larger than the rate at which the age class would
#'   decline without fishing, and FA is negative when this difference exceeds
#'   the fishing mortality that the survival implies. Do not read a negative
#'   FA as a negative fishing rate or set it to zero. The rate
#'   `log(sum(N * exp(-M)) / sum(N * exp(-M - FL)))` over the length bins
#'   of the age class, with N from NLA at the start of the time step and M from
#'   M_LAY, is never negative; the function does not report it, and the
#'   standard errors of FA do not apply to it. See
#'   \url{https://fanzhang-lab-shou.github.io/ALSCL/articles/model-theory.html#growth}.
#' @examples
#' \donttest{
#' fit <- run_acl(YTF_example, silent = TRUE)
#' estimates <- extract_estimates(fit, c("SSB", "Rec", "F"))
#' head(estimates)
#' path <- tempfile(fileext = ".csv")
#' write.csv(estimates, path, row.names = FALSE)
#' unlink(path)
#' }
#' @export
extract_estimates <- function(fit, quantities = c("SSB", "Rec", "B", "N", "CN", "F"), conf_level = .95,
                              interval = c("lognormal", "wald")) {
  z <- .acl_conf_level(conf_level)
  interval <- .acl_match_choice(interval, partial = TRUE)
  time_only <- c("SSB", "Rec", "B", "N", "CN", "CB")
  age_time <- c("NA", "BA", "SBA", "CNA", "CBA", "F", "FA")
  length_time <- c("NL", "BL", "SBL", "CNL", "CBL", "FL")
  joint <- c("NLA", "BLA", "SBLA", "CNLA", "CBLA")
  # Quantity names in any letter case: "ssb" gives "SSB" and "n_at_age" "N_at_age".
  quantities <- .acl_canonical(quantities, c(time_only, age_time, length_time, joint, "N_at_age"))
  if (!is.character(quantities) || !length(quantities) || anyNA(quantities) || anyDuplicated(quantities))
    stop("quantities must be distinct, nonmissing quantity names.", call. = FALSE)
  .acl_stop_if_failed(fit)
  years <- .acl_plot_year(fit)
  numerical_ok <- .acl_numerical_ok(fit)
  # Terminal-period F enters no likelihood term; catch depends on it.
  terminal_F <- c("F", "FL", "FA", "CN", "CNA", "CNL", "CNLA", "CB", "CBA", "CBL", "CBLA")
  last_informed <- .acl_last_informed(fit, years)
  rows <- lapply(quantities, function(quantity) {
    nm <- if (quantity == "F" && is.null(fit$report[["F"]])) "FL" else
      if (quantity == "N_at_age") "NA" else quantity
    if (!nm %in% c(time_only, age_time, length_time, joint))
      stop("Unsupported population quantity: ", quantity, call. = FALSE)
    value <- fit$report[[nm]]
    # F at age is completed with the plus group and the last period.
    if (nm == "FA" && isTRUE(.acl_F_at_age(fit)$complete)) value <- .acl_F_at_age(fit)$FA
    if (is.null(value) && !is.null(fit$model_type))
      stop("Quantity '", quantity, "' is not reported by ", fit$model_type, " fits.", call. = FALSE)
    if (!is.numeric(value) || !length(value) || any(!is.finite(value)))
      stop("Quantity '", quantity, "' is unavailable or contains nonfinite estimates.", call. = FALSE)
    # F at age from earlier versions has no plus-group row and no last period.
    short_FA <- nm == "FA" && is.matrix(value) && ncol(value) == length(years) - 1L
    period <- if (short_FA) head(years, -1L) else years
    age <- if (short_FA) head(fit$age, -1L) else fit$age
    if (nm %in% time_only) {
      if (length(value) != length(period)) stop("Time dimensions do not match for ", nm, call. = FALSE)
      coords <- data.frame(year = period, age = NA_real_, length = NA_real_, length_label = NA_character_)
    } else if (nm %in% age_time) {
      if (!is.numeric(age) || any(!is.finite(age)) || !identical(dim(value), c(length(age), length(period))))
        stop("Age/time dimensions do not match for ", nm, call. = FALSE)
      coords <- data.frame(year = rep(period, each = length(age)), age = rep(age, length(period)),
        length = NA_real_, length_label = NA_character_)
    } else {
      mid <- fit$len_mid; labels <- fit$len_label
      if (!is.numeric(mid) || any(!is.finite(mid)) || length(labels) != length(mid) || anyNA(labels))
        stop("Complete length coordinates are required for ", nm, call. = FALSE)
      if (nm %in% length_time) {
        if (!identical(dim(value), c(length(mid), length(period)))) stop("Length/time dimensions do not match for ", nm, call. = FALSE)
        coords <- data.frame(year = rep(period, each = length(mid)), age = NA_real_,
          length = rep(mid, length(period)), length_label = rep(as.character(labels), length(period)))
      } else {
        if (!is.numeric(age) || any(!is.finite(age)) || !identical(dim(value), c(length(mid), length(age), length(period))))
          stop("Length/age/time dimensions do not match for ", nm, call. = FALSE)
        coords <- data.frame(year = rep(period, each = length(mid) * length(age)),
          age = rep(rep(age, each = length(mid)), length(period)),
          length = rep(mid, length(age) * length(period)),
          length_label = rep(as.character(labels), length(age) * length(period)))
      }
    }
    se <- rep(NA_real_, length(value)); tab <- fit$est_std
    if (length(dim(tab)) == 2L && !is.null(rownames(tab)) && "Std. Error" %in% colnames(tab)) {
      selected <- tab[which(rownames(tab) == nm), "Std. Error"]
      if (is.numeric(selected) && length(selected) == length(value) && all(is.finite(selected)) && all(selected >= 0)) se <- as.numeric(selected)
      # Standard errors of F at age exist for the cells the template reports.
      if (nm == "FA" && is.matrix(value) && is.matrix(fit$report$FA) && length(selected) == length(fit$report$FA) &&
          length(selected) < length(value) && is.numeric(selected) && all(is.finite(selected)) && all(selected >= 0)) {
        placed <- matrix(NA_real_, nrow(value), ncol(value))
        placed[seq_len(nrow(fit$report$FA)), seq_len(ncol(fit$report$FA))] <- selected
        se <- as.numeric(placed)
      }
    }
    bounds <- .acl_interval(value, se, interval, z)
    data.frame(quantity = quantity, report_name = if (quantity == "N_at_age") quantity else nm,
      coords, estimate = as.numeric(value),
      std_error = se, conf_low = bounds$lower,
      conf_high = bounds$upper, numerical_ok = numerical_ok,
      # Every quantity after the last time step with a survey observation is
      # a prediction; F and catch are predictions from that time step on.
      extrapolated = coords$year > last_informed | (nm %in% terminal_F & coords$year >= last_informed),
      row.names = NULL)
  })
  do.call(rbind, rows)
}

#' Summarize an assessment fit
#'
#' Collects the convergence diagnostics (gradient, Hessian and covariance
#' matrix, bounds and parameters at their limit), the parameter estimates on
#' the natural scale, the advice and plausibility notes and the fixed inputs of
#' a fit in one object, and prints them. Printing a fit gives a shorter
#' overview. Read the summary before you interpret the estimates of a fit.
#'
#' @param object A fitted alscl_fit object.
#' @param digits Number of significant digits of the printed values; NULL
#'   prints 4.
#' @param ... Reserved for future methods.
#' @return summary returns a summary.alscl_fit list with convergence
#'   diagnostics and a natural-scale parameter table. print returns its input
#'   invisibly. Printing a fit gives a short overview: the model, the time
#'   steps, the F structure, the verdict of the convergence diagnostics with
#'   the checks that failed, the objective and the number of estimated
#'   parameters. Printing its summary gives the convergence diagnostics and the
#'   estimated and the fixed parameters in two blocks, named in words with the
#'   name used in code beside them. A parameter that the F structure does not
#'   use (the correlation of F across groups with F_structure = "year", status
#'   "inactive" in the parameter table) is listed with the fixed parameters and
#'   marked "not used with this F structure". The returned objects are not
#'   changed by printing.
#' @details The verdict of the convergence diagnostics is computed once and is
#'   the same in the diagnostics row and in the parameter table. For a fit
#'   without stored diagnostics it is computed from the stored estimates,
#'   gradient, Hessian status, covariance matrix and boundary status. The
#'   verdict does not use the optimizer code: for a fit that passes the
#'   convergence diagnostics with a nonzero code, notes gives the code and the
#'   message of `nlminb()` and says why the fit passes, as `diagnostics$notes`
#'   of the fit does. A fit saved with [save_assessment()] whose inputs do not
#'   pass the current input checks is still summarized; the parameter table
#'   then contains the estimated parameters only, and notes gives the reason.
#'   print shows the notes below the table of the convergence diagnostics. For
#'   an ALSCL fit in which growth stops below Linf under the midpoint growth
#'   transition, growth_check holds the message described in the Details of
#'   [run_alscl()]. When the fit used a natural mortality rate by age and time
#'   step or by length, or a survey catchability supplied as survey_q or
#'   survey_q_age, inputs names these forms and print shows them as fixed
#'   inputs. A fit with a single natural mortality rate and the logistic survey
#'   catchability curve has no such element. advice holds what to do about
#'   parameters that are at their limit in practice and about upper bounds that
#'   can be widened, and plausibility holds the plausibility notes of the fit;
#'   both are described in the Details of [run_acl()] and are absent when the
#'   fit has none or does not store them.
#' @examples
#' \donttest{
#' fit <- run_acl(YTF_example, silent = TRUE)
#' fit
#' s <- summary(fit)
#' s$diagnostics
#' print(s, digits = 3)
#' }
#' @export
summary.alscl_fit <- function(object, ...) {
  object$diagnostics <- .acl_stored_diagnostics(object)
  years <- object$year
  periods <- if (is.numeric(years) && any(is.finite(years)))
    range(years[is.finite(years)]) else c(NA_real_, NA_real_)
  parameters <- .acl_extract_parameters(object, "natural", .acl_conf_level(.95))
  problem <- attr(parameters, "inspection_error")
  attr(parameters, "inspection_error") <- NULL
  diagnostics <- .acl_fit_status(object)
  parameters$numerical_ok <- rep(isTRUE(diagnostics$numerical_ok), nrow(parameters))
  out <- list(model = object$model_type, periods = periods,
    F_structure = object$F_structure, elapsed = object$elapsed,
    diagnostics = diagnostics, parameters = parameters)
  # The time step, for printing; kept as an attribute so that the elements
  # of the summary stay those of earlier versions.
  attr(out, "time_step") <- object$growth_step
  # A fit that passes the numerical checks with a nonzero optimizer code has
  # a note that gives the code and says why it does not change the verdict
  # (.acl_fit_diagnostics()). A fit stored without diagnostics gets the same
  # note from the checks computed by .acl_fit_status().
  notes <- if (is.list(object$diagnostics)) object$diagnostics$notes else
    if (isTRUE(diagnostics$numerical_ok)) {
      normalized <- object
      normalized$convergence_code <- diagnostics$convergence_code
      normalized$max_abs_gradient <- diagnostics$max_abs_gradient
      .acl_optimizer_code_text(normalized, TRUE)
    }
  if (!is.character(notes)) notes <- character()
  notes <- notes[!is.na(notes) & nzchar(notes)]
  if (!is.null(problem))
    notes <- c(notes, paste0("Fixed parameters are not listed: the stored inputs do not pass the current input ",
                             "checks (", problem, ")."))
  if (length(notes)) out$notes <- notes
  if (isTRUE(object$growth_check$stalled)) out$growth_check <- object$growth_check$message
  # Non-default forms of natural mortality and survey catchability, if any.
  inputs <- .acl_input_forms(object)
  if (length(inputs)) out$inputs <- inputs
  advice <- object$diagnostics$advice
  if (is.character(advice) && length(advice)) out$advice <- advice
  plausibility <- object$diagnostics$plausibility
  if (is.data.frame(plausibility) && nrow(plausibility) && is.character(plausibility$note))
    out$plausibility <- plausibility$note
  structure(out, class = "summary.alscl_fit")
}

#' @rdname summary.alscl_fit
#' @param x A fitted object or its summary.
#' @export
print.summary.alscl_fit <- function(x, digits = NULL, ...) {
  digits <- digits %||% 4L
  step <- attr(x, "time_step")
  count <- if (is.numeric(step) && length(step) == 1L && is.finite(step) && step > 0 && all(is.finite(x$periods)))
    round(diff(range(x$periods)) / step) + 1L
  cat(x$model %||% "Assessment", " fit\n", .acl_time_steps_text(x$periods, step, count), "\n", sep = "")
  cat("F structure: ", .acl_F_structure_text(x$F_structure, x$model), "\n", sep = "")
  status <- x$diagnostics
  .acl_cat_wrapped(paste0("Convergence diagnostics: ", .acl_checks_text(status, issues = FALSE)))
  # The gradient in the form of the optimizer note and of diagnose_model()
  # (2.967 x 10^-11), not in E notation.
  .acl_cat_table(data.frame(Check = c("Optimizer convergence code", "Maximum absolute gradient",
                                      "Positive-definite Hessian", "Parameter at an optimizer bound",
                                      "Parameter at a natural-scale boundary"),
    Value = c(format(status$convergence_code), .acl_sentence_number(status$max_abs_gradient, digits),
              format(status$pdHess), format(status$bound_hit), format(status$natural_boundary))))
  issues <- if (length(status$issues) && nzchar(status$issues)) strsplit(status$issues, "; ", fixed = TRUE)[[1L]]
  if (length(issues)) .acl_cat_list("Issues", issues)
  # The notes follow the checks: the optimizer code of a fit that passes them
  # with a nonzero code, and why the fixed parameters below are not listed.
  if (length(x$notes)) .acl_cat_wrapped(paste0("Note: ", paste(x$notes, collapse = " ")))
  if (length(x$inputs)) .acl_cat_wrapped(paste0("Fixed inputs: ", paste(x$inputs, collapse = "; ")), before = "\n")
  parameters <- x$parameters
  # An inactive parameter (the correlation across groups under a shared F)
  # is not estimated: it is listed with the fixed parameters and marked.
  estimated <- parameters[!parameters$status %in% c("fixed", "inactive"), , drop = FALSE]
  fixed <- parameters[parameters$status %in% c("fixed", "inactive"), , drop = FALSE]
  if (nrow(estimated)) {
    cat("\nEstimated parameters (natural scale, 95% confidence interval):\n")
    .acl_cat_table(data.frame(Parameter = .acl_parameter_name(estimated$parameter),
      Estimate = .acl_signif_text(estimated$estimate, digits), `Std. error` = .acl_signif_text(estimated$std_error, digits),
      Lower = .acl_signif_text(estimated$conf_low, digits), Upper = .acl_signif_text(estimated$conf_high, digits),
      `Name in code` = estimated$parameter, check.names = FALSE), wrap = 1L, right = 2:5)
  }
  if (nrow(fixed)) {
    cat("\nFixed parameters (natural scale):\n")
    .acl_cat_table(data.frame(Parameter = paste0(.acl_parameter_name(fixed$parameter),
                                                 ifelse(fixed$status == "inactive", " (not used with this F structure)", "")),
      Value = .acl_signif_text(fixed$estimate, digits), `Name in code` = fixed$parameter, check.names = FALSE),
      wrap = 1L, right = 2L)
  }
  if (length(x$growth_check)) .acl_cat_wrapped(paste0("Growth check: ", x$growth_check), before = "\n")
  if (length(x$advice)) .acl_cat_list("Advice", x$advice, before = "\n")
  if (length(x$plausibility)) .acl_cat_list("Plausibility notes", x$plausibility, before = "\n")
  invisible(x)
}

#' @rdname summary.alscl_fit
#' @export
print.alscl_fit <- function(x, ...) {
  status <- .acl_fit_status(x)
  cat(x$model_type %||% "Assessment", " fit\n", sep = "")
  times <- suppressWarnings(as.numeric(x$year))
  cat(.acl_time_steps_text(times, x$growth_step, sum(is.finite(times))), "\n", sep = "")
  cat("F structure: ", .acl_F_structure_text(x$F_structure, x$model_type), "\n", sep = "")
  .acl_cat_wrapped(paste0("Convergence diagnostics: ", .acl_checks_text(status)))
  objective <- x$opt$objective
  if (is.numeric(objective) && length(objective) == 1L)
    cat("Objective (negative log-likelihood): ", format(objective, digits = 7), "\n", sep = "")
  cat("Estimated parameters: ", .acl_npar(x), "\n", sep = "")
  cat("Details: summary(fit); time series: extract_estimates(fit)\n")
  invisible(x)
}

# Printed text of fits, summaries and comparisons
# ---------------------------------------------------------------------------

# Values at `digits` significant digits in decimal form, in scientific form
# only below 0.0001; "" for NA.
.acl_signif_text <- function(x, digits = 4L) {
  x <- suppressWarnings(as.numeric(x))
  out <- rep("", length(x))
  ok <- is.finite(x)
  tiny <- ok & x != 0 & abs(x) < 1e-4
  plain <- ok & !tiny
  out[plain] <- formatC(signif(x[plain], digits), format = "fg", digits = digits, big.mark = ",")
  out[tiny] <- formatC(x[tiny], format = "e", digits = max(0L, digits - 1L))
  out[!ok & !is.na(x)] <- format(x[!ok & !is.na(x)])
  trimws(out)
}

# "Time steps 2000 to 2019 (annual), 20 time steps" from the time steps of a
# fit (or their first and last value), the time step in years and the number
# of time steps (left out when NULL). The first and the last time step are
# written as in the plots (.acl_time_labels()), "2000.00 to 2000.92" for
# monthly steps.
.acl_time_steps_text <- function(times, step = NULL, count = NULL) {
  times <- suppressWarnings(as.numeric(times))
  times <- times[is.finite(times)]
  if (!length(times)) return("Time steps not recorded")
  if (!is.numeric(step) || length(step) != 1L || !is.finite(step) || step <= 0)
    step <- if (length(times) > 1L) min(diff(sort(unique(times)))) else NA_real_
  labels <- .acl_time_labels(times, step = step, prefix = FALSE)
  ends <- labels[c(which.min(times), which.max(times))]
  kind <- if (!is.finite(step)) NULL else if (abs(step - 1) < 1e-8) "annual" else
    if (abs(step - 0.5) < 1e-8) "half-yearly" else if (abs(step - 0.25) < 1e-8) "quarterly" else
      if (abs(step - 1 / 12) < 1e-6) "monthly" else paste("every", format(step), "years")
  count <- if (length(count) == 1L && is.finite(count))
    paste0(", ", count, " time step", if (count == 1L) "" else "s")
  paste0("Time steps ", ends[1L], " to ", ends[2L], if (!is.null(kind)) paste0(" (", kind, ")"), count)
}

# The F structure of a fit in words.
.acl_F_structure_text <- function(structure, model = NULL) {
  if (length(structure) != 1L || is.na(structure)) return("not recorded")
  groups <- if (identical(toupper(model %||% ""), "ALSCL")) "length bin" else "age class"
  switch(structure,
    group_year = paste0("group_year (one F deviation per ", groups, " and time step)"),
    year = "year (one F deviation per time step, shared by all groups)",
    structure)
}

# The verdict of the numerical checks of a fit (a row of .acl_fit_status()),
# with the checks that failed unless `issues` is FALSE.
.acl_checks_text <- function(status, issues = TRUE) {
  if (isTRUE(status$numerical_ok)) return("passed")
  failed <- if (issues && length(status$issues) && !is.na(status$issues) && nzchar(status$issues)) status$issues
  paste0("failed", if (!is.null(failed)) paste0(" (", failed, ")"))
}

# Text wrapped at the width of the console, later lines indented by
# `exdent` spaces.
.acl_cat_wrapped <- function(text, before = "", exdent = 2L) {
  cat(before, paste(strwrap(text, width = getOption("width", 80L), exdent = exdent), collapse = "\n"), "\n",
      sep = "")
}

# A heading and a list of entries, each wrapped at the width of the console.
.acl_cat_list <- function(heading, entries, before = "") {
  cat(before, heading, ":\n", sep = "")
  for (entry in entries) {
    lines <- strwrap(entry, width = getOption("width", 80L) - 4L)
    cat("  - ", paste(lines, collapse = "\n    "), "\n", sep = "")
  }
}

# A table of text printed within the width of the console, with a header
# line. The column `wrap` (a name or a description) is wrapped to the width
# that the other columns leave, at least 20 characters, with its later lines
# indented; the columns `right` (numbers) are right-aligned so that their
# digits line up. NA prints as an empty cell.
.acl_cat_table <- function(table, wrap = NULL, right = integer()) {
  cells <- lapply(table, function(x) {
    x <- as.character(x)
    x[is.na(x)] <- ""
    x
  })
  heads <- names(table)
  widths <- vapply(seq_along(cells), function(j) max(nchar(c(heads[j], cells[[j]]))), numeric(1))
  if (!is.null(wrap)) {
    room <- getOption("width", 80L) - 1L - sum(widths[-wrap]) - 2L * (length(widths) - 1L)
    widths[wrap] <- min(widths[wrap], max(room, 20L, nchar(heads[wrap])))
  }
  line <- function(values) {
    text <- vapply(seq_along(values), function(j)
      formatC(values[j], width = if (j %in% right) widths[j] else -widths[j]), character(1))
    cat(sub("\\s+$", "", paste0(" ", paste(text, collapse = "  "))), "\n", sep = "")
  }
  line(heads)
  for (i in seq_len(nrow(table))) {
    row <- vapply(cells, function(x) x[i], character(1))
    pieces <- if (!is.null(wrap) && nzchar(row[wrap])) strwrap(row[wrap], width = widths[wrap] + 1L, exdent = 2L)
    if (length(pieces)) row[wrap] <- pieces[1L]
    line(row)
    for (piece in pieces[-1L]) {
      more <- rep("", length(row))
      more[wrap] <- piece
      line(more)
    }
  }
  invisible(table)
}

# A stored covariance is usable only when it is finite, has the dimension of
# the free fixed effects and is positive definite. TMB fills the matrix with
# NaN when the Hessian cannot be inverted.
.acl_valid_vcov <- function(fit) {
  cov <- fit$vcov; par <- fit$opt$par
  if (!is.matrix(cov) || !is.numeric(cov) || !length(par) ||
      !identical(dim(cov), c(length(par), length(par))) ||
      any(!is.finite(cov)) || any(diag(cov) <= 0)) return(FALSE)
  all(eigen((cov + t(cov)) / 2, symmetric = TRUE, only.values = TRUE)$values > 0)
}

#' Extract optimizer coefficients and covariance
#'
#' Returns the estimated fixed-effect parameters of a fit on the working scale
#' and their covariance matrix, as coef() and vcov() do for other model fits
#' in R. Use [extract_parameters()] for estimates on the natural scale.
#'
#' @param object A fitted alscl_fit object.
#' @param ... Reserved for future methods.
#' @return coef returns the estimated fixed-effect parameters on the working
#'   scale, and vcov their covariance matrix, or NULL when it is unavailable.
#'   Parameters fixed by the map and random effects are excluded; use
#'   extract_parameters for natural-scale estimates.
#' @details vcov returns NULL when no covariance was stored, and when the
#'   stored matrix contains nonfinite values or is not positive definite, as
#'   happens when the Hessian is singular. The stored matrix remains available
#'   as object$vcov for inspection.
#' @examples
#' \donttest{
#' fit <- run_acl(YTF_example, silent = TRUE)
#' coef(fit)
#'
#' # Standard errors on the working scale
#' sqrt(diag(vcov(fit)))
#' }
#' @export
coef.alscl_fit <- function(object, ...) object$opt$par

#' @rdname coef.alscl_fit
#' @export
vcov.alscl_fit <- function(object, ...) {
  if (.acl_valid_vcov(object)) object$vcov else NULL
}

#' Fitted values, log-likelihood and number of observations of an assessment fit
#'
#' Methods of the R generics fitted(), logLik() and nobs() for a fit, so that
#' AIC() and BIC() work on it. fitted() gives the fitted log survey index of
#' every observation.
#'
#' @param object A fitted alscl_fit object, including a fit saved with
#'   [save_assessment()] and read with [read_assessment()].
#' @param ... Reserved for future methods; unused arguments are rejected.
#' @return fitted returns a data frame with year, length, length_label and
#'   fitted_log, the fitted natural-log survey index, with rows ordered by
#'   time and then length as in [residuals.alscl_fit()]. logLik returns an
#'   object of class logLik: the negative of the minimized objective, with df
#'   equal to the number of estimated fixed-effect parameters and nobs equal to
#'   the number of observations in the likelihood. nobs returns that number of
#'   observations.
#' @details The objective is the Laplace approximation of the marginal
#'   negative log-likelihood, with random effects integrated out. AIC() and
#'   BIC() computed from logLik therefore equal the values reported by
#'   [diagnostic_metrics()] and [compare_models()]. They count the fixed-effect
#'   parameters only and are valid for comparing fits to the same
#'   observations. Zero and
#'   missing observations are excluded from the likelihood and from nobs.
#' @examples
#' \donttest{
#' fit <- run_acl(YTF_example, silent = TRUE)
#' head(fitted(fit))
#' logLik(fit)
#' AIC(fit)
#' nobs(fit)
#' }
#' @export
fitted.alscl_fit <- function(object, ...) {
  if (length(list(...))) stop("Unused arguments to fitted().", call. = FALSE)
  expected <- object$report$Elog_index
  if (!is.numeric(expected) || !is.matrix(expected))
    stop("The fit does not contain a fitted log index matrix (report$Elog_index).", call. = FALSE)
  coordinates <- .acl_check_coordinates(object, nrow(expected), ncol(expected))
  data.frame(year = rep(coordinates$year, each = nrow(expected)),
    length = rep(coordinates$length, times = ncol(expected)),
    length_label = rep(coordinates$labels, times = ncol(expected)),
    fitted_log = as.vector(expected), stringsAsFactors = FALSE)
}

#' @rdname fitted.alscl_fit
#' @export
nobs.alscl_fit <- function(object, ...) {
  if (length(list(...))) stop("Unused arguments to nobs().", call. = FALSE)
  as.integer(sum(is.finite(.acl_observed_log(object, "object"))))
}

#' @rdname fitted.alscl_fit
#' @export
logLik.alscl_fit <- function(object, ...) {
  if (length(list(...))) stop("Unused arguments to logLik().", call. = FALSE)
  objective <- object$opt$objective
  npar <- .acl_npar(object)
  if (!is.numeric(objective) || length(objective) != 1L || !is.finite(objective) || is.na(npar))
    stop("The fit must contain a finite objective (opt$objective) and finite free parameters (opt$par).",
         call. = FALSE)
  n <- tryCatch(nobs.alscl_fit(object), error = function(e) NA_integer_)
  structure(-as.numeric(objective), df = npar, nobs = n, class = "logLik")
}

#' Methods for a failed fit record
#'
#' Batch functions such as [sim_model()] and [fit_scenarios()] keep a record of
#' class alscl_fit_error for a fit that stopped with an error. The record is a
#' list with converge = "FAILED" and the error message in error.
#' @param object,x A failure record of class alscl_fit_error.
#' @param ... Reserved for future methods.
#' @return print and summary report the error message. summary returns a
#'   summary.alscl_fit_error list with the error, the replicate number when
#'   recorded, and a one-row diagnostics table with numerical_ok = FALSE.
#'   coef, vcov and fitted return NULL, nobs returns NA and logLik returns an NA
#'   log-likelihood, so AIC() and BIC() give NA. A loop over a batch of results
#'   therefore does not stop at a failed fit.
#' @examples
#' # A scenario with an invalid natural mortality rate stops before any model
#' # is fitted, and its error is kept as a failure record.
#' z <- fit_scenarios(YTF_example, list(negative_M = list(M = -1)))
#' failed <- z$fits$negative_M
#' failed
#' summary(failed)$diagnostics$numerical_ok
#' coef(failed)
#' AIC(failed)
#' @export
summary.alscl_fit_error <- function(object, ...) {
  message_text <- .acl_error_text(object)
  structure(list(error = message_text, iter = object$iter,
    diagnostics = .acl_fit_status(unclass(object), error = message_text)),
    class = "summary.alscl_fit_error")
}

.acl_error_text <- function(object) {
  value <- object[["error"]]
  if (is.character(value) && length(value) == 1L && !is.na(value) && nzchar(value)) value else
    "no error message was recorded"
}

#' @rdname summary.alscl_fit_error
#' @export
print.summary.alscl_fit_error <- function(x, ...) {
  cat("Failed fit", if (length(x$iter) == 1L) paste0("(replicate ", x$iter, ")"), "\n")
  cat("Error:", x$error, "\n")
  invisible(x)
}

#' @rdname summary.alscl_fit_error
#' @export
print.alscl_fit_error <- function(x, ...) {
  print(summary(x), ...)
  invisible(x)
}

#' @rdname summary.alscl_fit_error
#' @export
coef.alscl_fit_error <- function(object, ...) NULL

#' @rdname summary.alscl_fit_error
#' @export
vcov.alscl_fit_error <- function(object, ...) NULL

#' @rdname summary.alscl_fit_error
#' @export
fitted.alscl_fit_error <- function(object, ...) NULL

#' @rdname summary.alscl_fit_error
#' @export
nobs.alscl_fit_error <- function(object, ...) NA_integer_

#' @rdname summary.alscl_fit_error
#' @export
logLik.alscl_fit_error <- function(object, ...)
  structure(NA_real_, df = NA_integer_, nobs = NA_integer_, class = "logLik")

# An older fit can lack fields that later functions read from the result. Its
# observations may exist only in the live TMB object, which an archive drops.
# Fill absent fields from the supplied inputs; never replace a stored field.
.acl_legacy_metadata <- function(fit, args) {
  notes <- character()
  prepared <- tryCatch(do.call(.acl_prepare_data,
    args[intersect(names(formals(.acl_prepare_data)), names(args))]),
    error = function(e) e)
  if (inherits(prepared, "error"))
    return(list(fit = fit, notes = paste0(
      "Missing result fields were not filled from x: ", conditionMessage(prepared), ".")))
  if (is.null(fit$observations)) {
    supplied <- prepared$observations
    positive <- is.finite(supplied) & supplied > 0
    fitted_log <- tryCatch(.acl_observed_log(fit, "fit"), error = function(e) NULL)
    if (!is.null(fitted_log)) {
      used <- is.finite(fitted_log)
      if (!identical(dim(fitted_log), dim(supplied)) || !identical(unname(used), unname(positive)) ||
          any(abs(fitted_log[used] - log(supplied[positive])) > 1e-8))
        stop("x$data.CatL does not match the observations in the fitted TMB object. ",
             "Supply the survey table that was used for this fit.", call. = FALSE)
      notes <- c(notes, "Observations were copied from x after they matched the data in the fitted TMB object.")
    } else {
      notes <- c(notes, "Observations were copied from x and could not be compared with the data used in the fit.")
    }
    fit$observations <- supplied
  }
  fill <- list(year = prepared$year, len_mid = prepared$bins$mid,
    len_label = prepared$bins$labels, len_border = prepared$bins$border,
    len_lower = prepared$bins$lower, len_upper = prepared$bins$upper,
    growth_step = prepared$growth_step, age = prepared$data$age,
    F_structure = .acl_match_choice(args$F_structure %||% "group_year", c("group_year", "year"), "F_structure",
                                    partial = TRUE))
  absent <- names(fill)[vapply(names(fill), function(nm) is.null(fit[[nm]]), logical(1))]
  if (length(absent)) {
    fit[absent] <- fill[absent]
    notes <- c(notes, paste0("Fields taken from x: ", paste(absent, collapse = ", "), "."))
  }
  list(fit = fit, notes = notes)
}

#' Save a fit and its refit recipe to a file
#'
#' Writes a fit to a file, with the estimates, the input tables and every
#' setting needed to refit the model but without the TMB object of the session.
#' The saved fit can be read in a new session with [read_assessment()],
#' summarized and plotted without refitting, and refitted with [refit_model()].
#'
#' @param fit A fitted result, including one read with [read_assessment()]. The
#'   results of [retro_model()], [hindcast_model()], [compare_models()],
#'   [sim_model()] and other functions that hold several fits, or none, are not
#'   one fit and stop with a message; save them with `saveRDS()`.
#' @param file Destination RDS file. Its parent directory must exist.
#' @param x Optional complete input list, for a fit without a recipe.
#' @param overwrite Logical. Replace an existing file; default FALSE.
#' @return The normalized path of the file, invisibly. The fit is unchanged.
#' @details The file excludes the TMB object of the session and stores a
#'   schema version, fitted estimates, input tables, map, bounds, settings and
#'   software versions. New fits also record available source revisions, MD5
#'   hashes of the model template and shared header, and platform, BLAS, LAPACK
#'   and dependency information in recipe$implementation. These identify the
#'   recorded source files; a checkout revision alone does not establish that
#'   the working tree was clean. R source-file hashes are also recorded when
#'   available in a source tree; ordinary installed packages need not retain
#'   those files. Missing source metadata stays unavailable, and no source
#'   revision is inferred for a fit without a recipe supplied with x. For such
#'   a fit, result fields that it lacks (observations, time labels, ages, length
#'   bins, time step and F structure) are filled from x, so that residuals,
#'   estimates and plots remain available after the live TMB object is
#'   dropped. Observations are compared with the data in the live TMB object
#'   when it is present, and a mismatch is an error. recipe$provenance lists
#'   the fields that came from x. The file uses R serialization version 3,
#'   which records the character encoding of length labels and column names.
#'   Concurrent saves to the same path use a temporary lock directory during
#'   the final rename. With overwrite = FALSE, only the first save writes the
#'   file. If an interrupted process leaves a lock, confirm that the writer
#'   has stopped before removing the lock directory named in the error. A new
#'   session can summarize and plot the saved fit without a TMB object.
#'   refit_model rebuilds the TMB object; a refit with other software versions
#'   can differ numerically. Read saved fits only from trusted sources.
#' @examples
#' \donttest{
#' fit <- run_acl(YTF_example, silent = TRUE)
#' path <- tempfile(fileext = ".rds")
#' save_assessment(fit, path)
#' saved <- read_assessment(path)
#' summary(saved)
#' unlink(path)
#' }
#' @export
save_assessment <- function(fit, file, x = NULL, overwrite = FALSE) {
  # Results of retro_model(), hindcast_model() and other workflow functions
  # hold several fits or none, so saveRDS() saves them, not this function.
  kind <- .acl_result_kind(fit)
  if (!is.null(kind))
    stop("fit is ", kind, ", not one fit. save_assessment() saves one fit with its refit recipe; ",
         "save this result with saveRDS() and read it with readRDS().", call. = FALSE)
  if (!is.character(file) || length(file) != 1L || is.na(file) || !nzchar(file) || !dir.exists(dirname(file)))
    stop("file must be a path with an existing parent directory.", call. = FALSE)
  if (!is.logical(overwrite) || length(overwrite) != 1L || is.na(overwrite)) stop("overwrite must be TRUE or FALSE.", call. = FALSE)
  if (dir.exists(file) || (file.exists(file) && !overwrite)) stop("Archive already exists; use overwrite = TRUE for a file.", call. = FALSE)
  if (!is.null(x)) {
    if (!is.null(fit[["recipe"]])) stop("x is only accepted for older fits without a recipe.", call. = FALSE)
    model <- tolower(fit$model_type)
    if (!model %in% c("acl", "alscl")) stop("An explicit ACL or ALSCL model_type is required.", call. = FALSE)
    args <- .acl_resolved_args(x, model, caller = "save_assessment")
    unknown <- .acl_validate_survey_fit(fit, .acl_survey_data(args$data.CatL))
    filled <- .acl_legacy_metadata(fit, args)
    fit <- .acl_attach_recipe(filled$fit, model, args)
    # Current source metadata cannot establish which implementation fitted legacy results.
    fit$recipe$implementation <- NULL
    # Fits without a recipe come from versions before 2.3.0, whose default library was CppAD.
    if (.acl_framework_setting(args$framework) == "auto") fit$recipe$settings$ALSCL.framework <- "CppAD"
    fit$recipe$provenance <- paste(c("User-supplied recipe for legacy fit; original biology, weights, maturity, maps, bounds, starting values, software and computational settings unverified.",
      if (length(unknown)) paste0("Observation checks incomplete: ", paste(unknown, collapse = "; "), ".") else "Stored observations match supplied observations.",
      filled$notes), collapse = " ")
  }
  .acl_recipe(fit)
  portable <- fit; portable$obj <- NULL
  class(portable) <- c("alscl_fit", "list")
  temporary <- tempfile(".alscl-archive-", tmpdir = dirname(file))
  on.exit(unlink(temporary, expand = FALSE), add = TRUE)
  # Serialization version 3 records the native encoding of the writing session,
  # so labels with non-ASCII characters are converted when read elsewhere.
  saveRDS(list(format = "ALSCL assessment", schema_version = 1L, fit = portable), temporary, version = 3)
  # Two writers may both have observed an absent archive before serialization.
  # Acquire an exclusive directory only for the existence check and rename.
  lock <- file.path(dirname(file), paste0(".", basename(file), ".alscl-lock"))
  if (!dir.create(lock, showWarnings = FALSE))
    stop("Could not acquire the archive lock: ", lock, call. = FALSE)
  on.exit(unlink(lock, recursive = TRUE, expand = FALSE), add = TRUE)
  if (!overwrite && file.exists(file))
    stop("Archive already exists; use overwrite = TRUE for a file.", call. = FALSE)
  if (!file.rename(temporary, file))
    stop("Could not install the assessment archive.", call. = FALSE)
  invisible(normalizePath(file, winslash = "/"))
}

#' Read a fit saved with save_assessment()
#'
#' Reads a fit written by [save_assessment()]. The result can be summarized,
#' plotted and passed to the extract and workflow functions; it has no TMB
#' object until [refit_model()] rebuilds one. When the saved fit passed an
#' earlier version of the convergence diagnostics, the current package also
#' checks whether the Wald interval for an estimated correlation spans both
#' practical limits (see [run_acl()]). If the archive lacks a report check, the
#' package checks the stored estimates and the standard errors required by the
#' original fit. A recorded failure stays a failure.
#'
#' @param file RDS file created by save_assessment.
#' @return An alscl_fit object with a recipe and no TMB object (obj).
#' @examples
#' \donttest{
#' fit <- run_acl(YTF_example, silent = TRUE)
#' path <- tempfile(fileext = ".rds")
#' save_assessment(fit, path)
#' saved <- read_assessment(path)
#'
#' # The saved fit has no TMB object, and the estimates are unchanged
#' is.null(saved$obj)
#' all.equal(coef(saved), coef(fit))
#' plot_SSB(saved)
#' unlink(path)
#' }
#' @export
read_assessment <- function(file) {
  archive <- readRDS(file)
  if (!is.list(archive) || !identical(archive$format, "ALSCL assessment") ||
      !identical(archive$schema_version, 1L) || !is.list(archive$fit))
    stop("Unsupported assessment archive or schema version.", call. = FALSE)
  fit <- archive$fit
  .acl_recipe(fit)
  fit$diagnostics <- .acl_stored_diagnostics(fit)
  fit$obj <- NULL; class(fit) <- c("alscl_fit", "list")
  fit
}

#' Refit a stored assessment with optional argument overrides
#'
#' Fits the model again from the recipe stored in a fit, with the same
#' inputs and settings unless arguments of the call replace them. Use it to
#' rebuild the TMB object of a fit saved with [save_assessment()] or to change
#' one setting, such as M, and keep all others.
#'
#' @param fit A fit with a complete recipe, including one read with
#'   [read_assessment()].
#' @param ... Named run_acl or run_alscl argument overrides. Lists replace the
#'   corresponding whole list, and explicit NULL is preserved. Output file writing
#'   is disabled unless output = TRUE is explicitly requested.
#' @return A fresh fitted result with a live TMB object and an updated recipe.
#' @details The refit uses the automatic-differentiation library of the fit,
#'   unless the call gives another `framework`, and the recorded setting for
#'   standard errors. The settings of the session are restored afterwards. The
#'   refit starts from the recorded original starting values, and a refit with
#'   other software can give other results. When `parameters` replaces the
#'   starting values, the bounds that a fit derives from its starting values
#'   (the upper bound of log_init_Z for a large M and, in ACL, the bounds of
#'   Linf; see [run_acl()]) are derived with the recorded starting values and
#'   the inputs of the refit and written into parameters.L and parameters.U of
#'   the refit, so new starting values alone do not change the bounds. Bounds given in
#'   parameters.L or parameters.U are used as given. When the recipe records
#'   them, a change in the hashes of the model or R sources, in the source
#'   revision or in the version of ALSCL, TMB, Matrix or RcppEigen gives a
#'   warning before fitting; a recipe without these records is accepted.
#'   Platform and build information is kept for inspection and does not show
#'   that results agree across platforms. A stored map can hold a named NULL
#'   entry for a parameter that the model does not have; such an entry is
#'   dropped before refitting unless map is given in the call.
#' @examples
#' \donttest{
#' fit <- run_acl(YTF_example, silent = TRUE)
#'
#' # Refit with a lower natural mortality rate; other settings are unchanged
#' low_M <- refit_model(fit, M = 0.15)
#' low_M$recipe$args$M
#' extract_parameters(low_M)[1:5, c("parameter", "estimate")]
#' }
#' @export
refit_model <- function(fit, ...) {
  recipe <- .acl_recipe(fit)
  .acl_check_implementation(recipe)
  overrides <- list(...)
  if (!"output" %in% names(overrides)) overrides$output <- FALSE
  stored <- .acl_recipe_map_compat(recipe$args, recipe$model)
  args <- .acl_bundle_args(stored, recipe$model, overrides)
  # New starts alone must not change the bounds that a fit derives from its
  # starts, such as the upper bound of log_init_Z for a large M.
  if ("parameters" %in% names(overrides))
    args <- .acl_start_bounds(args, stored$parameters, recipe$model)
  .acl_replaced_parameters_note(.acl_replaced_parameters(recipe$args$parameters, overrides, args$map),
                                isTRUE(args$silent), "fit$recipe$args$parameters")
  previous <- options(recipe$settings); on.exit(options(previous), add = TRUE)
  .acl_with_t0_sources(args, do.call(if (recipe$model == "acl") run_acl else run_alscl, args))
}
