#' Simulate a fish population and its survey
#'
#' Runs the operating model of the package, which simulates the population
#' dynamics and the survey of one or more replicates, each with its own
#' random seed, and saves each replicate to a file for [sim_model()]. The
#' operating model is age-based (flatfish and krill presets) or
#' length-based (tuna preset), as \code{bio_vars$model_type} from
#' \code{sim_cal()} sets.
#'
#' The age-based operating model projects the numbers at age forward and
#' converts them to numbers at length with the probability of length given
#' age (pla); F depends on age. The length-based operating model projects
#' the numbers at length and age, \code{nla[length, age]}, with the growth
#' transition matrix Gij; F depends on length, and the time steps can be
#' quarters.
#'
#' @param bio_vars A list from \code{sim_cal()} containing biological variables.
#' @param params A list from \code{initialize_params()} containing parameters.
#' @param sim_year Total simulation years; NULL uses params$nyear.
#' @param output_dir Directory where the replicates are saved; the default
#'   "." is the working directory. Each replicate is saved as a file
#'   sim_rep<ID>, so the defaults write 97 files (sim_rep4 to sim_rep100)
#'   into the working directory.
#' @param iter_range Distinct nonnegative integer replicate IDs, also used as
#'   random seeds (default 4:100). Zero is valid. The same IDs can be passed to
#'   sim_model(), sim_acl() or sim_alscl() to fit the saved replicates. Each
#'   replicate sets its own seed and generator, and the caller's generator
#'   kind and `.Random.seed` are restored after the call (with the Box-Muller
#'   normal sampler, a normal deviate that R kept after an odd number of
#'   draws is lost).
#' @param return_iter Integer or NULL. Replicate ID to return in memory;
#'   NULL returns the replicate with ID max(iter_range). All requested
#'   replicates are still saved to output_dir.
#'
#' @return A list with the simulated data of the observation window (after
#'   the burn-in), including SN_at_len, N_at_len, N_at_age and SSB. Matrices
#'   keep their dimensions also for an observation window of one time step.
#'   The \code{years} vector starts at \code{params$first.year} and advances by
#'   \code{growth_step}; burn-in must be an exact number of time steps.
#' @details Natural mortality and F_mean, the median of the F process, must
#'   be finite and nonnegative. F_mean scales exponentiated AR(1) log
#'   deviations before fishing selectivity is applied; it is not the
#'   arithmetic mean of F.
#'   Zero total mortality produces zero catch through the continuous Baranov
#'   limit. Invalid biological arrays are rejected before simulation; a replicate
#'   with nonfinite output is rejected before its file is written. Age-length
#'   probabilities must sum to one for each age; each growth-transition column
#'   must also sum to one, so probability arrays cannot lose population mass.
#'   Initial total mortality and all process/observation standard deviations
#'   must be finite and nonnegative. AR(1) coefficients may be negative but must
#'   lie strictly between -1 and 1. Beverton-Holt alpha and initial recruitment
#'   may be zero; beta must be positive. These process inputs are checked before
#'   creating the output directory or drawing random numbers.
#'   The length bins are checked against the convention of the fitted
#'   models, and the coordinates of the biological arrays must match the
#'   parameter list. The biological inputs and arrays must agree with params,
#'   so rerun sim_cal(params) after changing growth, ages, time step, length
#'   bins, catchability, weight, maturity or selectivity. A biological list
#'   without a record of its inputs is accepted when its arrays match the
#'   current parameters.
#'   Process settings (including mortality, recruitment and observation error),
#'   simulation duration and output controls can change without recalculating
#'   biology. When editing `params`, set `observation_error` to
#'   `"independent"` (default) or `"shared_time"` and `random_numbers` to
#'   `"sequential"` (default) or `"by_process"`. Use one full name for each
#'   setting, in any letter case. These checks run before creating files or
#'   drawing random numbers.
#'   The initial numbers at age, in the first simulated year (before the
#'   burn-in), are recruitment times exp(-init_Z (a - 1)) times a lognormal
#'   deviation. With the default form the deviations accumulate over ages:
#'   log N(a) = log N(a - 1) - init_Z + d(a - 1), with nage - 1 independent
#'   normal increments d of SD std_logN0. With
#'   `params$structure = list(initial_deviations = "independent")` every age,
#'   the first included, has one independent deviation of SD std_logN0, as in
#'   Equation 11 of Zhang and Cadigan (2022). The deviations of ages 2 to nage
#'   are then the draws that the default form uses for its increments, so the
#'   two forms share their random numbers; with `random_numbers =
#'   "sequential"` the extra draw of the first age changes the draws that
#'   follow (survey errors), whereas with `"by_process"` it does not. Other
#'   settings of `params$structure` (`initial_plus_group`, `initial_length`)
#'   combine with either form as in [run_alscl()]. After a long burn-in, such
#'   as the 80 years of the "flatfish" preset, the initial numbers have
#'   little effect on the returned years; use burn_in = 0 in
#'   [initialize_params()] to return the first simulated year.
#'   Survey observations keep true zeros and small positive values; no
#'   positive floor is applied. Survey biomass equals survey
#'   abundance times weight at length. Fitting still treats zeros as missing
#'   by default (or rejects them with zero_action = "error"); an all-zero survey
#'   cannot be fitted by the lognormal observation model.
#'
#' @examples
#' pa <- initialize_params(species = "flatfish", nyear = 12, burn_in = 2)
#' folder <- tempfile("simulation")
#' sm <- sim_data(sim_cal(pa), pa, iter_range = 1:2, output_dir = folder)
#'
#' # One file per replicate; the replicate with the largest ID is returned
#' list.files(folder)
#' sm$years
#' round(sm$SSB, 1)
#' unlink(folder, recursive = TRUE)
#' @export
sim_data <- function(bio_vars, params, sim_year = NULL,
                     output_dir = ".", iter_range = 4:100, return_iter = NULL) {

  if (is.null(sim_year)) sim_year <- params$nyear
  sim_year <- .acl_positive_integer(sim_year, "sim_year", 2L)
  if (!is.numeric(iter_range) || !length(iter_range) || any(!is.finite(iter_range)) ||
      any(iter_range < 0 | iter_range > .Machine$integer.max | iter_range != floor(iter_range)) ||
      anyDuplicated(iter_range))
    stop("iter_range must contain distinct nonnegative integer replicate IDs.", call. = FALSE)
  # Determine model type from bio_vars (set by sim_cal).
  model_type <- if (!is.null(bio_vars$model_type)) bio_vars$model_type else "age_based"
  .acl_simulation_biology(bio_vars, params, model_type)
  .acl_simulation_biology_matches(bio_vars, params)
  params <- .acl_simulation_process(params, model_type)
  grid <- .acl_simulation_grid(params, sim_year, model_type)
  params$growth_step <- grid$step
  params$burn_in <- grid$burn_in
  params$first.year <- grid$first.year
  if (is.null(return_iter)) return_iter <- max(iter_range)
  if (length(return_iter) != 1L || !is.numeric(return_iter) ||
      !is.finite(return_iter) || !(return_iter %in% iter_range))
    stop("return_iter must be NULL or one of the replicate IDs in iter_range.", call. = FALSE)
  dir.create(output_dir, recursive = TRUE, showWarnings = FALSE)
  # Each replicate sets its own seed; restore the caller's generator kind and
  # .Random.seed afterwards (see .acl_preserve_rng() for the Box-Muller
  # sampler).
  restore_rng <- .acl_preserve_rng()
  on.exit(restore_rng(), add = TRUE)

  if (model_type == "length_based") {
    .sim_data_length_based(bio_vars, params, sim_year, output_dir, iter_range, return_iter)
  } else {
    .sim_data_age_based(bio_vars, params, sim_year, output_dir, iter_range, return_iter)
  }
}

# Seed one replicate with fixed generator settings, so a replicate ID gives the
# same data whatever generator the session uses.
.acl_simulation_seed <- function(iter) {
  set.seed(iter, kind = "Mersenne-Twister", normal.kind = "Inversion", sample.kind = "Rejection")
  list(seed = as.integer(iter), RNGkind = RNGkind(),
       ALSCL_version = as.character(utils::packageVersion("ALSCL")))
}

# Draws for one process of a replicate under random_numbers = "by_process":
# each process (recruitment, F, initial numbers, survey error) has its own
# stream and a fixed number of standard normal draws, so changing the settings
# of one process leaves the draws of the others unchanged. With `ar`, the
# result is a stationary AR(1) series with unit innovation variance.
.acl_simulation_streams <- function(params) {
  if (!identical(params$random_numbers, "by_process")) return(NULL)
  sample.int(.Machine$integer.max, 4L)
}
.acl_simulation_normal <- function(n, streams, process, ar = NULL) {
  set.seed(streams[process], kind = "Mersenne-Twister", normal.kind = "Inversion", sample.kind = "Rejection")
  z <- rnorm(n)
  if (is.null(ar)) return(z)
  x <- numeric(n)
  x[1L] <- z[1L] / sqrt(1 - ar^2)
  if (n > 1L) for (t in 2:n) x[t] <- ar * x[t - 1L] + z[t]
  x
}

# Deviations of the initial log numbers at age 1 to nage in the independent
# form (Equation 11 of Zhang and Cadigan 2022). Ages 2 to nage take the draws
# that the cumulative form uses for its nage - 1 increments, and age 1 takes
# one more draw, so the two forms share their random numbers.
.acl_simulation_initial_deviations <- function(nage, sd, streams) {
  z <- if (is.null(streams)) rnorm(nage, 0, sd) else .acl_simulation_normal(nage, streams, 3L) * sd
  z[c(nage, seq_len(nage - 1L))]
}

# AR(1) series with unit innovation variance. A zero coefficient is white
# noise; stats::arima.sim() returns it but warns about the polynomial root.
.acl_simulation_ar1 <- function(ar, n) {
  if (isTRUE(ar == 0)) return(suppressWarnings(arima.sim(list(order = c(1, 0, 0), ar = ar), n = n)))
  arima.sim(list(order = c(1, 0, 0), ar = ar), n = n)
}

# Replicate file name; the ID is formatted as an integer so that the name does
# not depend on options(scipen) or on the storage type of the ID.
.acl_simulation_file <- function(output_dir, iter)
  file.path(output_dir, paste0("sim_rep", sprintf("%d", as.integer(iter))))

# Write all replicates after every one has been generated and validated, each
# through a temporary file, so a failed run leaves no partly updated set.
.acl_simulation_write <- function(replicates, output_dir) {
  for (iter in names(replicates)) {
    sim.data <- replicates[[iter]]
    target <- .acl_simulation_file(output_dir, as.numeric(iter))
    temporary <- tempfile(".sim_rep-", tmpdir = output_dir)
    save(sim.data, file = temporary)
    if (!file.rename(temporary, target)) {
      unlink(temporary)
      stop("Could not write simulation replicate ", iter, " to ", target, call. = FALSE)
    }
  }
  invisible(NULL)
}


# ===========================================================================
# Age-based simulation engine (M7 flatfish / krill)
# Source: M7.R operating model
# ===========================================================================
.sim_data_age_based <- function(bio_vars, params, sim_year, output_dir,
                                iter_range, return_iter) {

  # --- Extract variables ---
  nlen    <- bio_vars$nlen
  W_at_len <- bio_vars$W_at_len
  mat     <- bio_vars$mat
  pla     <- bio_vars$pla      # nage x nlen
  q_surv  <- bio_vars$q_surv
  sel     <- bio_vars$sel      # at-age (length nage)

  nage    <- params$nage
  M       <- params$M
  init_Z  <- params$init_Z
  len_mid <- params$len_mid
  std_logR  <- params$std_logR
  std_logN0 <- params$std_logN0
  std_SN    <- params$std_SN
  alpha   <- params$alpha
  beta    <- params$beta
  R_init  <- if (!is.null(params$R_init)) params$R_init else 500
  F_mean  <- if (!is.null(params$F_mean)) params$F_mean else 0.3
  F_ar    <- if (!is.null(params$F_ar))   params$F_ar   else 0.75
  F_sd    <- if (!is.null(params$F_sd))   params$F_sd   else 0.2
  R_ar    <- if (!is.null(params$R_ar))   params$R_ar   else 0.1

  structure <- .acl_structure(params$structure, "ACL")$choices
  independent <- .acl_initial_deviations(structure) == "independent"
  grid <- .acl_simulation_grid(params, sim_year, "age_based")
  sim_year <- grid$nstep
  # Observation window indices use integer steps, never fractional subscripts.
  obs_start <- grid$burn_steps + 1L
  obs_end   <- sim_year
  nyear_obs <- length(grid$years)

  return_data <- NULL
  replicates <- list()

  for (iter in iter_range) {

    # --- Recruitment deviations (AR1) ---
    provenance <- .acl_simulation_seed(iter)
    streams <- .acl_simulation_streams(params)
    provenance$random_numbers <- if (is.null(streams)) "sequential" else "by_process"
    dev_logR <- (if (is.null(streams)) .acl_simulation_ar1(R_ar, sim_year) else
      .acl_simulation_normal(sim_year, streams, 1L, R_ar)) * std_logR
    Rec <- exp(log(R_init) + dev_logR)

    # --- Fishing mortality (AR1) ---
    F_yr <- F_mean * exp((if (is.null(streams)) .acl_simulation_ar1(F_ar, sim_year) else
      .acl_simulation_normal(sim_year, streams, 2L, F_ar)) * F_sd)

    Z_at_age <- matrix(NA, nrow = sim_year, ncol = nage)
    F_at_age <- matrix(NA, nrow = sim_year, ncol = nage)
    M_at_age <- matrix(M, nrow = sim_year, ncol = nage)
    for (i in 1:sim_year) {
      F_at_age[i, ] <- F_yr[i] * sel
      Z_at_age[i, ] <- F_at_age[i, ] + M_at_age[i, ]
    }

    # --- Initial age structure ---
    if (independent) {
      dev_logN0 <- .acl_simulation_initial_deviations(nage, std_logN0, streams)
      N0_at_age <- Rec[1] * exp(-init_Z * (seq_len(nage) - 1) + dev_logN0)
    } else {
      N0_at_age <- rep(NA, nage)
      dev_logN0 <- if (is.null(streams)) rnorm(nage - 1, 0, std_logN0) else
        .acl_simulation_normal(nage - 1, streams, 3L) * std_logN0
      N0_at_age[1] <- Rec[1]
      for (i in 2:nage) {
        N0_at_age[i] <- N0_at_age[i - 1] * exp(-init_Z + dev_logN0[i - 1])
      }
    }
    if (structure$initial_plus_group == "equilibrium")
      N0_at_age[nage] <- N0_at_age[nage] / (1 - exp(-init_Z))

    # --- Pre-allocate ---
    N_at_age <- matrix(NA, nrow = sim_year, ncol = nage)
    N_at_len <- matrix(NA, nrow = sim_year, ncol = nlen)
    B_at_len <- matrix(NA, nrow = sim_year, ncol = nlen)
    SB_at_len <- matrix(NA, nrow = sim_year, ncol = nlen)
    CN_at_age <- matrix(NA, nrow = sim_year, ncol = nage)
    CN_at_len <- matrix(NA, nrow = sim_year, ncol = nlen)
    CB_at_len <- matrix(NA, nrow = sim_year, ncol = nlen)
    SSB <- TN <- TB <- CN_tot <- CB_tot <- rep(NA, sim_year)

    # --- Year 1: initialization ---
    N_at_age[1, ] <- N0_at_age
    N_at_len[1, ] <- N_at_age[1, ] %*% pla
    B_at_len[1, ] <- N_at_len[1, ] * W_at_len
    SB_at_len[1, ] <- B_at_len[1, ] * mat
    SSB[1] <- sum(SB_at_len[1, ])

    # --- Forward dynamics ---
    for (i in 2:sim_year) {
      # Beverton-Holt recruitment with AR1 error
      logR <- log(alpha * SSB[i - 1] / (beta + SSB[i - 1]))
      Rec[i] <- exp(logR + dev_logR[i])
      N_at_age[i, 1] <- Rec[i]

      # Survival (ages 2 to nage-1)
      if (nage > 2L) for (j in 2:(nage - 1)) {
        N_at_age[i, j] <- N_at_age[i - 1, j - 1] * exp(-Z_at_age[i - 1, j - 1])
      }
      # Plus group
      N_at_age[i, nage] <- N_at_age[i - 1, nage - 1] * exp(-Z_at_age[i - 1, nage - 1]) +
        N_at_age[i - 1, nage] * exp(-Z_at_age[i - 1, nage])

      # Age -> Length conversion
      N_at_len[i, ] <- N_at_age[i, ] %*% pla
      B_at_len[i, ] <- N_at_len[i, ] * W_at_len
      SB_at_len[i, ] <- B_at_len[i, ] * mat
      SSB[i] <- sum(SB_at_len[i, ])
    }

    # --- Derived quantities ---
    for (i in 1:sim_year) {
      for (j in 1:nage) {
        CN_at_age[i, j] <- .acl_baranov_catch(N_at_age[i, j],
          F_at_age[i, j], Z_at_age[i, j])
      }
      CN_at_len[i, ] <- CN_at_age[i, ] %*% pla
      CB_at_len[i, ] <- CN_at_len[i, ] * W_at_len
      TN[i] <- sum(N_at_len[i, ])
      TB[i] <- sum(B_at_len[i, ])
      CN_tot[i] <- sum(CN_at_len[i, ])
      CB_tot[i] <- sum(CB_at_len[i, ])
    }

    # --- Survey index ---
    RVN_at_len <- matrix(NA, nrow = sim_year, ncol = nlen)
    RVB_at_len <- matrix(NA, nrow = sim_year, ncol = nlen)
    surv_error <- matrix(if (is.null(streams)) rnorm(sim_year * nlen, 0, std_SN) else
      .acl_simulation_normal(sim_year * nlen, streams, 4L) * std_SN, sim_year, nlen)
    if (identical(params$observation_error, "shared_time")) surv_error[,] <- surv_error[,1L]
    for (i in 1:sim_year) {
      RVN_at_len[i, ] <- N_at_len[i, ] * q_surv * exp(surv_error[i, ])
      RVB_at_len[i, ] <- RVN_at_len[i, ] * W_at_len
    }

    # --- Extract observation window ---
    idx <- obs_start:obs_end

    sim.data <- list(
      SN_at_len  = RVN_at_len[idx, , drop = FALSE],
      q_surv     = q_surv,
      len_mid    = len_mid,
      len_border = params$len_border[-c(1L, length(params$len_border))],
      rec.age = params$rec.age, growth_step = grid$step,
      first.year = grid$first.year, years = grid$years, burn_in = grid$burn_in,
      q_surv_L50 = params$q_surv_L50, q_surv_L95 = params$q_surv_L95,
      nyear      = nyear_obs,
      nage       = nage,
      nlen       = nlen,
      ages       = params$ages,
      weight     = matrix(rep(W_at_len, nyear_obs), nrow = nlen, ncol = nyear_obs),
      mat        = matrix(rep(mat, nyear_obs), nrow = nlen, ncol = nyear_obs),
      sel        = sel,
      F_at_age   = F_at_age[idx, , drop = FALSE],
      M_at_age   = M_at_age[idx, , drop = FALSE],
      N_at_len   = N_at_len[idx, , drop = FALSE],
      N_at_age   = N_at_age[idx, , drop = FALSE],
      B_at_len   = B_at_len[idx, , drop = FALSE],
      SB_at_len  = SB_at_len[idx, , drop = FALSE],
      CN_at_len  = CN_at_len[idx, , drop = FALSE],
      CN_at_age  = CN_at_age[idx, , drop = FALSE],
      CB_at_len  = CB_at_len[idx, , drop = FALSE],
      RVN_at_len = RVN_at_len[idx, , drop = FALSE],
      RVB_at_len = RVB_at_len[idx, , drop = FALSE],
      Rec        = N_at_age[idx, 1],
      TN         = TN[idx],
      TB         = TB[idx],
      CN         = CN_tot[idx],
      CB         = CB_tot[idx],
      SSB        = SSB[idx]
    )

    sim.data$provenance <- provenance
    tryCatch(.acl_validate_simulated_result(sim.data, iter), error = function(e)
      stop(conditionMessage(e), " No replicate file of this call was written; files already in output_dir are unchanged.", call. = FALSE))
    replicates[[sprintf("%d", as.integer(iter))]] <- sim.data
    if (iter == return_iter) {
      return_data <- sim.data
      return_data$iter <- iter
    }
  }
  .acl_simulation_write(replicates, output_dir)

  cat("Simulated replicates:", min(iter_range), "to", max(iter_range),
      "(", length(iter_range), "replicates )\n")
  cat("Returned iteration:", return_iter, "\n")
  return(return_data)
}


# ===========================================================================
# Length-based simulation engine (M6 tuna)
# Source: ALSCL_simulation.R (M6 operating model)
# Three-dimensional tracking: nla[nlen, nage] at each time step
# Growth via Gij transition matrix; F is length-dependent
# ===========================================================================
.sim_data_length_based <- function(bio_vars, params, sim_year, output_dir,
                                   iter_range, return_iter) {

  # --- Extract variables ---
  nlen     <- bio_vars$nlen
  W_at_len <- bio_vars$W_at_len
  mat      <- bio_vars$mat
  pla      <- bio_vars$pla      # nlen x nage (transposed orientation for length-based)
  Gij      <- bio_vars$Gij      # nlen x nlen growth transition matrix
  q_surv   <- bio_vars$q_surv
  sel      <- bio_vars$sel      # at-length (length nlen)
  len_lower <- bio_vars$len_lower
  len_upper <- bio_vars$len_upper

  nage      <- params$nage
  M         <- params$M
  init_Z    <- params$init_Z
  len_mid   <- params$len_mid
  std_logR  <- params$std_logR
  std_logN0 <- params$std_logN0
  std_SN    <- params$std_SN
  alpha     <- params$alpha
  beta      <- params$beta
  R_init    <- if (!is.null(params$R_init)) params$R_init else 10000
  F_mean    <- if (!is.null(params$F_mean)) params$F_mean else 0.2
  F_ar      <- if (!is.null(params$F_ar))   params$F_ar   else 0.75
  F_sd      <- if (!is.null(params$F_sd))   params$F_sd   else 0.2
  R_ar      <- if (!is.null(params$R_ar))   params$R_ar   else 0.1

  structure <- .acl_structure(params$structure, "ALSCL")$choices
  independent <- .acl_initial_deviations(structure) == "independent"
  grid <- .acl_simulation_grid(params, sim_year, "length_based")
  nstep <- grid$nstep

  # Observation window in integer time steps.
  obs_start <- grid$burn_steps + 1L
  obs_end   <- nstep
  nstep_obs <- length(grid$years)

  return_data <- NULL
  replicates <- list()

  for (iter in iter_range) {

    # --- Recruitment deviations (AR1, at quarterly resolution) ---
    provenance <- .acl_simulation_seed(iter)
    streams <- .acl_simulation_streams(params)
    provenance$random_numbers <- if (is.null(streams)) "sequential" else "by_process"
    dev_logR <- (if (is.null(streams)) .acl_simulation_ar1(R_ar, nstep) else
      .acl_simulation_normal(nstep, streams, 1L, R_ar)) * std_logR
    Rec <- exp(log(R_init) + dev_logR)

    # --- Length-dependent fishing mortality (AR1) ---
    F_yr <- F_mean * exp((if (is.null(streams)) .acl_simulation_ar1(F_ar, nstep) else
      .acl_simulation_normal(nstep, streams, 2L, F_ar)) * F_sd)

    Z_at_len <- matrix(NA, nrow = nstep, ncol = nlen)
    F_at_len <- matrix(NA, nrow = nstep, ncol = nlen)
    M_at_len <- matrix(M, nrow = nstep, ncol = nlen)
    for (i in 1:nstep) {
      F_at_len[i, ] <- F_yr[i] * sel
      Z_at_len[i, ] <- F_at_len[i, ] + M_at_len[i, ]
    }

    # --- Initial age structure ---
    if (independent) {
      dev_logN0 <- .acl_simulation_initial_deviations(nage, std_logN0, streams)
      N0_at_age <- Rec[1] * exp(-init_Z * (seq_len(nage) - 1) + dev_logN0)
    } else {
      N0_at_age <- rep(NA, nage)
      dev_logN0 <- if (is.null(streams)) rnorm(nage - 1, 0, std_logN0) else
        .acl_simulation_normal(nage - 1, streams, 3L) * std_logN0
      N0_at_age[1] <- Rec[1]
      for (i in 2:nage) {
        N0_at_age[i] <- N0_at_age[i - 1] * exp(-init_Z + dev_logN0[i - 1])
      }
    }

    # --- 3D arrays: nla[nlen, nage] at each step ---
    nla_list  <- vector("list", nstep)
    bla_list  <- vector("list", nstep)
    sbla_list <- vector("list", nstep)
    cnla_list <- vector("list", nstep)
    cbla_list <- vector("list", nstep)

    nla  <- matrix(NA, nrow = nlen, ncol = nage)
    bla  <- matrix(NA, nrow = nlen, ncol = nage)
    sbla <- matrix(NA, nrow = nlen, ncol = nage)
    cnla <- matrix(NA, nrow = nlen, ncol = nage)
    cbla <- matrix(NA, nrow = nlen, ncol = nage)

    SSB <- TN <- TB <- CN_tot <- CB_tot <- rep(NA, nstep)

    # --- Step 1: Initialize from age structure ---
    if (structure$initial_length == "growth" && independent) {
      # Length distributions follow from growth and survival at init_Z
      # without deviations; the deviation of an age multiplies the numbers of
      # that age only (for an equilibrium plus group, the sum of the older
      # cohorts).
      state <- Rec[1] * pla[, 1]
      nla[, 1] <- state * exp(dev_logN0[1])
      for (a in 2:nage) {
        state <- as.vector(Gij %*% state) * exp(-init_Z)
        if (a == nage && structure$initial_plus_group == "equilibrium")
          state <- as.vector(solve(diag(nlen) - exp(-init_Z) * Gij, state))
        nla[, a] <- state * exp(dev_logN0[a])
      }
    } else if (structure$initial_length == "growth") {
      # Each age is the previous age after survival at init_Z and one growth
      # step; the plus group optionally sums all older cohorts.
      state <- N0_at_age[1] * pla[, 1]
      nla[, 1] <- state
      for (a in 2:nage) {
        state <- as.vector(Gij %*% state) * exp(-init_Z + dev_logN0[a - 1])
        if (a == nage && structure$initial_plus_group == "equilibrium")
          state <- as.vector(solve(diag(nlen) - exp(-init_Z) * Gij, state))
        nla[, a] <- state
      }
    } else if (structure$initial_plus_group == "equilibrium") {
      N0_at_age[nage] <- N0_at_age[nage] / (1 - exp(-init_Z))
    }
    for (a in 1:nage) {
      if (structure$initial_length != "growth") nla[, a]  <- N0_at_age[a] * pla[, a]
      bla[, a]  <- nla[, a] * W_at_len
      sbla[, a] <- bla[, a] * mat
      cnla[, a] <- .acl_baranov_catch(nla[, a], F_at_len[1, ], Z_at_len[1, ])
      cbla[, a] <- cnla[, a] * W_at_len
    }
    nla_list[[1]]  <- nla
    bla_list[[1]]  <- bla
    sbla_list[[1]] <- sbla
    cnla_list[[1]] <- cnla
    cbla_list[[1]] <- cbla
    TN[1]  <- sum(nla)
    TB[1]  <- sum(bla)
    SSB[1] <- sum(sbla)
    CN_tot[1] <- sum(cnla)
    CB_tot[1] <- sum(cbla)

    # --- Forward dynamics: 3D length-age tracking with growth transition ---
    for (i in 2:nstep) {
      # Recruitment: age-1 group distributed across length bins
      logR <- log(alpha * SSB[i - 1] / (beta + SSB[i - 1]))
      Rec[i] <- exp(logR + dev_logR[i])
      nla[, 1]  <- Rec[i] * pla[, 1]
      bla[, 1]  <- nla[, 1] * W_at_len
      sbla[, 1] <- bla[, 1] * mat
      cnla[, 1] <- .acl_baranov_catch(nla[, 1], F_at_len[i, ], Z_at_len[i, ])
      cbla[, 1] <- cnla[, 1] * W_at_len

      # Ages 2 to nage-1: survive + grow via Gij
      if (nage > 2L) for (j in 2:(nage - 1)) {
        nla_survival <- nla_list[[i - 1]][, j - 1] * exp(-Z_at_len[i - 1, ])
        nla[, j]  <- Gij %*% nla_survival
        bla[, j]  <- nla[, j] * W_at_len
        sbla[, j] <- bla[, j] * mat
        cnla[, j] <- .acl_baranov_catch(nla[, j], F_at_len[i, ], Z_at_len[i, ])
        cbla[, j] <- cnla[, j] * W_at_len
      }

      # Plus group: combine last two ages, survive + grow
      nla_survival <- nla_list[[i - 1]][, nage - 1] * exp(-Z_at_len[i - 1, ]) +
        nla_list[[i - 1]][, nage] * exp(-Z_at_len[i - 1, ])
      nla[, nage]  <- Gij %*% nla_survival
      bla[, nage]  <- nla[, nage] * W_at_len
      sbla[, nage] <- bla[, nage] * mat
      cnla[, nage] <- .acl_baranov_catch(nla[, nage], F_at_len[i, ], Z_at_len[i, ])
      cbla[, nage] <- cnla[, nage] * W_at_len

      nla_list[[i]]  <- nla
      bla_list[[i]]  <- bla
      sbla_list[[i]] <- sbla
      cnla_list[[i]] <- cnla
      cbla_list[[i]] <- cbla

      TN[i]     <- sum(nla)
      TB[i]     <- sum(bla)
      SSB[i]    <- sum(sbla)
      CN_tot[i] <- sum(cnla)
      CB_tot[i] <- sum(cbla)
    }

    # --- Aggregate 3D -> 2D arrays ---
    N_at_age  <- matrix(NA, nrow = nstep, ncol = nage)
    N_at_len  <- matrix(NA, nrow = nstep, ncol = nlen)
    B_at_len  <- matrix(NA, nrow = nstep, ncol = nlen)
    SB_at_len <- matrix(NA, nrow = nstep, ncol = nlen)
    CN_at_len <- matrix(NA, nrow = nstep, ncol = nlen)
    CB_at_len <- matrix(NA, nrow = nstep, ncol = nlen)
    CN_at_age <- matrix(NA, nrow = nstep, ncol = nage)

    for (i in 1:nstep) {
      N_at_age[i, ]  <- colSums(nla_list[[i]])
      N_at_len[i, ]  <- rowSums(nla_list[[i]])
      B_at_len[i, ]  <- rowSums(bla_list[[i]])
      SB_at_len[i, ] <- rowSums(sbla_list[[i]])
      CN_at_len[i, ] <- rowSums(cnla_list[[i]])
      CB_at_len[i, ] <- rowSums(cbla_list[[i]])
      CN_at_age[i, ] <- colSums(cnla_list[[i]])
    }

    # --- Survey index (3D-aware, like M6 original) ---
    RVN_at_len <- matrix(NA, nrow = nstep, ncol = nlen)
    RVB_at_len <- matrix(NA, nrow = nstep, ncol = nlen)
    surv_error <- matrix(if (is.null(streams)) rnorm(nstep * nlen, 0, std_SN) else
      .acl_simulation_normal(nstep * nlen, streams, 4L) * std_SN, nstep, nlen)
    if (identical(params$observation_error, "shared_time")) surv_error[,] <- surv_error[,1L]
    for (i in 1:nstep) {
      # Apply q_surv to each age column, then sum across ages
      rvnla <- nla_list[[i]] * q_surv * exp(surv_error[i, ])
      RVN_at_len[i, ] <- rowSums(rvnla)
      RVB_at_len[i, ] <- RVN_at_len[i, ] * W_at_len
    }

    # --- Extract observation window ---
    idx <- obs_start:obs_end

    sim.data <- list(
      SN_at_len  = RVN_at_len[idx, , drop = FALSE],
      q_surv     = q_surv,
      len_mid    = len_mid,
      len_border = params$len_border[-c(1L, length(params$len_border))],
      rec.age = params$rec.age, growth_step = grid$step,
      first.year = grid$first.year, years = grid$years, burn_in = grid$burn_in,
      q_surv_L50 = params$q_surv_L50, q_surv_L95 = params$q_surv_L95,
      nyear      = nstep_obs,              # number of time steps in obs window
      nage       = nage,
      nlen       = nlen,
      ages       = params$ages,
      weight     = matrix(rep(W_at_len, nstep_obs), nrow = nlen, ncol = nstep_obs),
      mat        = matrix(rep(mat, nstep_obs), nrow = nlen, ncol = nstep_obs),
      sel        = sel,
      F_at_len   = F_at_len[idx, , drop = FALSE],
      M_at_len   = M_at_len[idx, , drop = FALSE],
      N_at_len   = N_at_len[idx, , drop = FALSE],
      N_at_age   = N_at_age[idx, , drop = FALSE],
      B_at_len   = B_at_len[idx, , drop = FALSE],
      SB_at_len  = SB_at_len[idx, , drop = FALSE],
      CN_at_len  = CN_at_len[idx, , drop = FALSE],
      CN_at_age  = CN_at_age[idx, , drop = FALSE],
      CB_at_len  = CB_at_len[idx, , drop = FALSE],
      RVN_at_len = RVN_at_len[idx, , drop = FALSE],
      RVB_at_len = RVB_at_len[idx, , drop = FALSE],
      Rec        = N_at_age[idx, 1],
      TN         = TN[idx],
      TB         = TB[idx],
      CN         = CN_tot[idx],
      CB         = CB_tot[idx],
      SSB        = SSB[idx]
    )

    sim.data$provenance <- provenance
    tryCatch(.acl_validate_simulated_result(sim.data, iter), error = function(e)
      stop(conditionMessage(e), " No replicate file of this call was written; files already in output_dir are unchanged.", call. = FALSE))
    replicates[[sprintf("%d", as.integer(iter))]] <- sim.data
    if (iter == return_iter) {
      return_data <- sim.data
      return_data$iter <- iter
    }
  }
  .acl_simulation_write(replicates, output_dir)

  cat("Simulated replicates:", min(iter_range), "to", max(iter_range),
      "(", length(iter_range), "replicates )\n")
  cat("Returned iteration:", return_iter, "\n")
  return(return_data)
}

# The Baranov factor has a continuous limit of one at zero total mortality.
# expm1 also preserves precision when mortality is positive but very small.
.acl_baranov_catch <- function(number, F, Z) {
  factor <- rep(1, length(Z))
  positive <- Z > 0
  factor[positive] <- -expm1(-Z[positive]) / Z[positive]
  number * F * factor
}

# Validate process scales before random draws or output writes. Missing optional
# fields retain the defaults used by each simulation engine.
.acl_simulation_process <- function(params, model_type) {
  .acl_single_M(params$M, "sim_data()")
  for (name in c("M", "init_Z", "std_logR", "std_logN0", "std_SN", "alpha"))
    .acl_scalar(params[[name]], name, 0)
  .acl_scalar(params$beta, "beta", 0, TRUE)
  defaults <- list(R_init = if (model_type == "length_based") 10000 else 500,
    F_mean = if (model_type == "length_based") 0.2 else 0.3,
    F_sd = 0.2, F_ar = 0.75, R_ar = 0.1)
  for (name in c("R_init", "F_mean", "F_sd"))
    .acl_scalar(params[[name]] %||% defaults[[name]], name, 0)
  # A hand-edited list must select a single mode. Both simulation engines
  # compare the stored values exactly, including any names on the strings.
  modes <- list(observation_error = c("independent", "shared_time"),
                random_numbers = c("sequential", "by_process"))
  for (name in names(modes)) {
    value <- params[[name]]
    if (!is.null(value) && length(value) != 1L)
      stop(name, " must be one value. Choose ", paste(modes[[name]], collapse = " or "), ".",
           call. = FALSE)
    params[[name]] <- .acl_match_choice(value, modes[[name]], name)
  }
  for (name in c("F_ar", "R_ar")) {
    value <- .acl_scalar(params[[name]] %||% defaults[[name]], name)
    if (abs(value) >= 1)
      stop(name, " must be strictly between -1 and 1.", call. = FALSE)
  }
  invisible(params)
}

# Reject corrupted biological arrays before random draws or output writes.
.acl_simulation_biology <- function(bio, params, model_type) {
  if (!is.character(model_type) || length(model_type) != 1L ||
      !model_type %in% c("age_based", "length_based"))
    stop("Unknown simulation model_type.", call. = FALSE)
  nage <- .acl_positive_integer(params$nage, "nage", 2L)
  nlen <- .acl_positive_integer(bio$nlen, "nlen", 2L)
  bins <- .acl_simulation_bins(params$len_mid, params$len_border)
  if (length(bins$mid) != nlen)
    stop("nlen does not match the simulation length bins.", call. = FALSE)
  # Older biological lists can lack coordinates. Check all metadata that is
  # available without requiring new fields in those otherwise usable lists.
  for (name in c("len_mid", "len_lower", "len_upper")) {
    value <- bio[[name]]
    expected <- bins[[switch(name, len_mid = "mid", len_lower = "lower", len_upper = "upper")]]
    if (!is.null(value) && (!is.numeric(value) ||
        !isTRUE(all.equal(as.numeric(value), expected, tolerance = 1e-8))))
      stop("bio_vars$", name, " must match the parameter length bins.", call. = FALSE)
  }
  check <- function(value, name, size, upper = Inf) {
    if (!is.numeric(value) || length(value) != size ||
        any(!is.finite(value)) || any(value < 0 | value > upper))
      stop(name, " must contain ", size,
           " finite nonnegative values", if (is.finite(upper)) " in [0, 1]" else "",
           ".", call. = FALSE)
  }
  check(bio$W_at_len, "W_at_len", nlen)
  check(bio$mat, "mat", nlen, 1)
  check(bio$q_surv, "q_surv", nlen, 1)
  check(bio$sel, "sel", if (model_type == "age_based") nage else nlen, 1)
  dimensions <- if (model_type == "age_based") c(nage, nlen) else c(nlen, nage)
  if (!is.matrix(bio$pla) || !identical(dim(bio$pla), dimensions))
    stop("pla dimensions do not match the simulation model_type, nage and nlen.", call. = FALSE)
  check(bio$pla, "pla", nage * nlen, 1)
  totals <- if (model_type == "age_based") rowSums(bio$pla) else colSums(bio$pla)
  if (any(abs(totals - 1) > 1e-8))
    stop("pla probabilities must sum to one for each age.", call. = FALSE)
  if (model_type == "length_based") {
    if (!is.matrix(bio$Gij) || !identical(dim(bio$Gij), c(nlen, nlen)))
      stop("Gij must be an nlen by nlen matrix.", call. = FALSE)
    check(bio$Gij, "Gij", nlen * nlen, 1)
    if (any(abs(colSums(bio$Gij) - 1) > 1e-8))
      stop("Gij probabilities must sum to one in every source-length column.", call. = FALSE)
  }
  invisible(NULL)
}

# Shape checks alone cannot detect arrays generated under different growth,
# catchability or age/time settings. Legacy lists have no input provenance, so
# recompute deterministic arrays as well. This also detects edited arrays in
# newer lists whose provenance was not updated. Never use RNG or touch files.
.acl_simulation_biology_matches <- function(bio, params) {
  inputs <- .acl_simulation_biology_inputs(params)
  mismatch <- function(fields) stop("bio_vars do not match params (",
    paste(fields, collapse = ", "), "); rerun sim_cal(params).", call. = FALSE)
  if (!identical(bio$model_type %||% "age_based", inputs$model_type))
    mismatch("model_type")
  same <- function(x, y) isTRUE(all.equal(x, y, tolerance = 0, check.attributes = FALSE))
  recorded <- bio$biology_inputs
  if (!is.null(recorded)) {
    if (!is.list(recorded)) mismatch("biology_inputs")
    changed <- names(inputs)[!vapply(names(inputs), function(name)
      same(recorded[[name]], inputs[[name]]), logical(1))]
    if (length(changed)) mismatch(changed)
  }
  expected <- sim_cal(params)
  fields <- c("W_at_len", "mat", "q_surv", "sel", "pla")
  if (!is.null(bio$LatA)) fields <- c(fields, "LatA")
  if (inputs$model_type == "length_based") fields <- c(fields, "Gij")
  changed <- fields[!vapply(fields, function(name) {
    if (name %in% c("q_surv", "mat", "sel", "pla", "Gij"))
      return(.acl_simulation_probabilities_match(bio[[name]], expected[[name]]))
    if (name == "W_at_len")
      return(.acl_simulation_nonnegative_match(bio[[name]], expected[[name]]))
    isTRUE(all.equal(bio[[name]], expected[[name]], tolerance = 1e-12,
                     check.attributes = FALSE))
  }, logical(1))]
  if (length(changed)) mismatch(changed)
  invisible(NULL)
}

# Catchability, maturity, selectivity and weight enter model calculations
# multiplicatively. Compare each cell on its own scale, allowing ordinary
# relative rounding and a few subnormal steps at the underflow boundary.
.acl_simulation_probabilities_match <- function(actual, expected) {
  .acl_simulation_nonnegative_match(actual, expected) &&
    all(actual <= 1 & expected <= 1)
}

.acl_simulation_nonnegative_match <- function(actual, expected) {
  if (!is.numeric(actual) || !is.numeric(expected) ||
      length(actual) != length(expected) || any(!is.finite(actual)) ||
      any(!is.finite(expected)) || any(actual < 0) || any(expected < 0))
    return(FALSE)
  underflow_rounding <- 8 * .Machine$double.xmin * .Machine$double.eps
  all(abs(actual - expected) <=
        1e-10 * pmax(actual, expected) + underflow_rounding)
}

.acl_validate_simulated_result <- function(simulation, iter) {
  bad <- names(simulation)[vapply(simulation, function(x)
    is.numeric(x) && any(!is.finite(x)), logical(1))]
  if (length(bad))
    stop("Simulation replicate ", iter, " produced nonfinite values in ",
         paste(bad, collapse = ", "), "; no file was saved for this replicate.",
         call. = FALSE)
  invisible(NULL)
}

# Validate simulator timing centrally so both operating models use the same grid.
# `years_name` names the duration in messages: the argument sim_year of
# sim_data(), or nyear for initialize_params().
.acl_simulation_grid <- function(params, sim_year, model_type, years_name = "sim_year") {
  step <- params$growth_step
  if (is.null(step)) step <- if (model_type == "length_based") 0.25 else 1
  step <- .acl_scalar(step, "growth_step", 0, TRUE)
  steps_per_year <- round(1 / step)
  if (!is.finite(steps_per_year) || steps_per_year < 1L ||
      steps_per_year > .Machine$integer.max || abs(steps_per_year * step - 1) > 1e-8)
    stop("The simulator requires a growth_step that divides one year.", call. = FALSE)
  burn <- params$burn_in
  if (is.null(burn)) burn <- if (model_type == "length_based") 95 else 80
  burn <- .acl_scalar(burn, "burn_in", 0)
  if (burn >= sim_year)
    stop("burn_in must be smaller than ", years_name, ".", call. = FALSE)
  burn_steps <- burn / step
  if (abs(burn_steps - round(burn_steps)) > 1e-8)
    stop("burn_in must be an exact multiple of growth_step.", call. = FALSE)
  nstep <- .acl_positive_integer(sim_year * steps_per_year, "total simulation steps", 2L)
  first <- params$first.year
  if (is.null(first)) first <- 2000
  first <- .acl_scalar(first, "first.year")
  burn_steps <- as.integer(round(burn_steps))
  list(step = step, burn_in = burn, burn_steps = burn_steps, nstep = nstep,
    first.year = first, years = first + (seq_len(nstep - burn_steps) - 1L) * step)
}

# Files predating time metadata keep the former 2000-based convention.
.acl_simulation_years <- function(simulation, step) {
  n <- .acl_positive_integer(simulation$nyear, "simulation nyear")
  .acl_scalar(step, "simulation growth_step", 0, TRUE)
  years <- simulation$years
  if (is.null(years)) {
    first <- simulation$first.year
    if (is.null(first)) first <- 2000
    first <- .acl_scalar(first, "simulation first.year")
    years <- first + (seq_len(n) - 1L) * step
  }
  if (!is.numeric(years) || length(years) != n || any(!is.finite(years)) ||
      any(abs(diff(years) - step) > 1e-8 * max(1, step)))
    stop("Simulation years must match nyear and growth_step.", call. = FALSE)
  years
}
