#' Initialize the parameters of the population simulation
#'
#' Returns the list of biological, fishing and survey parameters that
#' \code{sim_cal()} and \code{sim_data()} use to simulate a population and
#' its survey. Start from a species preset (\code{"flatfish"},
#' \code{"tuna"} or \code{"krill"}) and supply the biological and process
#' assumptions of the intended simulation.
#'
#' @param species Character or NULL. Species preset name, one of
#'   \code{"flatfish"}, \code{"tuna"}, \code{"krill"}, or \code{"?"} to list
#'   presets. NULL (default) uses generic defaults equivalent to flatfish.
#'   Letter case does not matter. Every other argument defaults to NULL,
#'   which takes the value of the selected preset; the values in parentheses
#'   below are those of the flatfish preset, which other presets change (the
#'   tuna preset, for example, has alpha 15000, beta 150, nage 20 and
#'   growth_step 0.25).
#' @param nyear Integer. Total simulation years including burn-in (default 100).
#' @param rec.age Numeric. Age of recruitment (default 1; use 0.25 for quarterly).
#' @param first.year Numeric. First year of the observation window (default 2020).
#'   Fractional years are allowed for subannual observations.
#' @param nage Integer. Number of age classes including the plus group
#'   (default 15).
#' @param M Numeric. Natural mortality rate per time step (default 0.2).
#' @param init_Z Numeric. Total mortality rate per time step that sets the
#'   initial age distribution (default 0.5).
#' @param vbk Numeric. Von Bertalanffy growth rate parameter k per year
#'   (default 0.2).
#' @param Linf Numeric. Asymptotic length (default 60).
#' @param t0 Numeric. Von Bertalanffy t0 in years (default 1/60).
#' @param len_mid Numeric vector. Finite, positive, increasing midpoints of
#'   length bins. Each midpoint must lie strictly inside its bin.
#' @param len_border Numeric vector. Increasing borders of length bins, one
#'   more than the number of midpoints. The first and last borders are converted
#'   to -Inf and Inf so that the outer bins absorb the distribution tails.
#' @param a Numeric. Length-weight coefficient (default exp(-12)).
#' @param b Numeric. Length-weight exponent (default 3).
#' @param mat_L50 Numeric. Length at 50 percent maturity (default 35).
#' @param mat_L95 Numeric. Length at 95 percent maturity (default 40), distinct
#'   from mat_L50. An increasing maturity curve uses mat_L95 > mat_L50.
#' @param cv_L Numeric. Coefficient of variation of length at age (default
#'   0.2). One finite number of at least 0; zero gives no spread. sim_cal()
#'   rejects other values.
#' @param cv_inc Numeric. Coefficient of variation of the growth increment
#'   (default 0.2), used only by the length-based model (tuna preset). One
#'   finite number of at least 0; zero gives no spread. For the length-based
#'   model, sim_cal() rejects other values.
#' @param std_logR Numeric. Innovation SD of AR(1) log-recruitment deviations
#'   (default 0.3); the marginal SD is
#'   std_logR / sqrt(1 - R_ar^2).
#' @param std_logN0 Numeric. SD of the normal deviations of the initial log
#'   numbers at age (default 0.2). With the default form the deviations are
#'   increments between neighbouring ages, so the total log deviation at each
#'   age accumulates them. Set `params$structure <- list(initial_deviations =
#'   "independent")` before [sim_data()] to give each age, the first included,
#'   one independent deviation (Equation 11 of Zhang and Cadigan 2022).
#' @param alpha Numeric. Beverton-Holt alpha (default 400).
#' @param beta Numeric. Beverton-Holt beta (default 10).
#' @param std_SN Numeric. Standard deviation of the survey observation error
#'   on the log scale (default 0.2).
#' @param q_surv_L50 Numeric. Length at 50 percent survey catchability (default 15).
#' @param q_surv_L95 Numeric. Length at 95 percent survey catchability (default 20);
#'   must be greater than q_surv_L50.
#' @param R_init Numeric. Initial recruitment (default 500).
#' @param F_mean Numeric. Median fishing mortality rate per time step
#'   (default 0.3). The simulator multiplies this value by exponentiated
#'   zero-mean AR(1) log deviations and then by fishery selectivity, so it is
#'   the median of the F process before selectivity, not its arithmetic mean.
#' @param F_ar Numeric. AR(1) coefficient for log-F deviations (default 0.75).
#' @param F_sd Numeric. Innovation SD of AR(1) log-F deviations (default 0.2).
#'   Their marginal SD is F_sd / sqrt(1 - F_ar^2).
#' @param R_ar Numeric. AR(1) coefficient of the recruitment deviations
#'   (default 0.1).
#' @param growth_step Time step in years. NULL takes it from the species
#'   preset (1, or 0.25 for tuna); without a preset, a rec.age below 1 is
#'   used as the time step.
#' @param burn_in Simulation years discarded before returning observations
#'   (default 80; 95 in the tuna preset); must be an exact multiple of
#'   \code{growth_step} and smaller than \code{nyear}.
#' @param random_numbers How \code{sim_data()} draws the random numbers of a
#'   replicate. \code{"sequential"} (default) draws all processes from one
#'   stream, so changing a setting of one process (for
#'   example the recruitment correlation) then also changes the draws of F,
#'   the initial numbers and the survey errors. \code{"by_process"} gives
#'   recruitment, F, initial numbers and survey errors separate streams with
#'   a fixed number of draws each, so that scenarios which differ in one
#'   process share the random numbers of the others. The two settings give
#'   different data for the same replicate ID.
#'   Letter case does not matter.
#' @param observation_error \code{"independent"} (default) draws an
#'   independent lognormal error for each length bin and time step.
#'   \code{"shared_time"} draws one error per time step, shared by all
#'   length bins, for a deliberately misspecified scenario with perfectly
#'   correlated errors.
#'   Letter case does not matter.
#' @return A list with all parameters and the derived variables (ages,
#'   years and others), to pass to \code{sim_cal()}.
#'
#' @details
#' F_mean of this simulator is the median of the F process, whereas
#' [simulate_example_data()] rescales its F trajectory so that its mean_F is
#' the arithmetic mean over the returned years; the two arguments have
#' similar names but different definitions.
#'
#' The species presets and their main parameters are listed below. The
#' list printed by \code{initialize_params(species = "?")} names the
#' flatfish and tuna operating models M7 and M6.
#' \itemize{
#'   \item flatfish: nage 15, Linf 60, vbk 0.2, M 0.2, annual time steps
#'   \item tuna: nage 20, Linf 152, vbk 0.38, M 0.2, quarterly time steps
#'   \item krill: nage 5, Linf 60, vbk 0.3, M 0.3, annual time steps
#' }
#'
#' @examples
#' # List available presets
#' initialize_params(species = "?")
#'
#' # The flatfish preset, the same as the default
#' params <- initialize_params(species = "flatfish")
#'
#' # The tuna preset, with quarterly time steps
#' params <- initialize_params(species = "tuna")
#'
#' # The krill preset with another M
#' params <- initialize_params(species = "krill", M = 0.4)
#'
#' # No preset
#' params <- initialize_params(nage = 10, Linf = 80, vbk = 0.15)
#'
#' @export
initialize_params <- function(nyear      = NULL,
                              rec.age    = NULL,
                              first.year = NULL,
                              nage       = NULL,
                              M          = NULL,
                              init_Z     = NULL,
                              vbk        = NULL,
                              Linf       = NULL,
                              t0         = NULL,
                              len_mid    = NULL,
                              len_border = NULL,
                              a          = NULL,
                              b          = NULL,
                              mat_L50    = NULL,
                              mat_L95    = NULL,
                              cv_L       = NULL,
                              cv_inc     = NULL,
                              std_logR   = NULL,
                              std_logN0  = NULL,
                              alpha      = NULL,
                              beta       = NULL,
                              std_SN     = NULL,
                              q_surv_L50 = NULL,
                              q_surv_L95 = NULL,
                              R_init     = NULL,
                              F_mean     = NULL,
                              F_ar       = NULL,
                              F_sd       = NULL,
                              R_ar       = NULL, species = NULL,
                              growth_step = NULL, burn_in = NULL,
                              observation_error = c("independent", "shared_time"),
                              random_numbers = c("sequential", "by_process")) {
  random_numbers <- .acl_match_choice(random_numbers, partial = TRUE)
  if (is.character(nyear) && length(nyear) == 1L && is.null(species)) {species <- nyear; nyear <- NULL}
  observation_error <- .acl_match_choice(observation_error, partial = TRUE)

  # =========================================================================
  # Help: list available presets
  # =========================================================================
  if (!is.null(species) && is.character(species) && length(species) == 1 && species == "?") {
    message("Available species presets for initialize_params():\n",
            "  'flatfish' -- M7 yellowtail flounder (annual, Linf=60, nage=15, M=0.2)\n",
            "  'tuna'     -- M6 tuna (quarterly, Linf=152, nage=20, rec.age=0.25)\n",
            "  'krill'    -- Antarctic krill (Linf=60, nage=5, M=0.3, 5mm bins)\n",
            "Use species=NULL for generic defaults (same as 'flatfish').")
    return(invisible(NULL))
  }

  # =========================================================================
  # Load species preset defaults
  # =========================================================================
  if (!is.null(species)) {
    species <- .acl_match_choice(species, c("flatfish", "tuna", "krill"), "species", partial = TRUE)
  }

  # -----------------------------------------------------------------------
  # FLATFISH (M7) -- Annual, age-based, Linf=60
  # Source: M7.R operating model
  # -----------------------------------------------------------------------
  if (is.null(species) || species == "flatfish") {
    sp <- list(
      model_type  = "age_based",           # age-based dynamics with pla matrix
      growth_step = 1,                     # annual time step
      burn_in     = 80,                    # 80-year burn-in -> 20-year obs window
      nyear      = 100,
      rec.age    = 1,
      first.year = 2020,
      nage       = 15,
      M          = 0.2,
      init_Z     = 0.5,
      vbk        = 0.2,
      Linf       = 60,
      t0         = 1 / 60,
      len_mid    = seq(6, 50, 2),          # 23 bins, 2mm width
      len_border = seq(5, 51, 2),          # 24 borders -> -Inf/Inf applied below
      a          = exp(-12),
      b          = 3,
      mat_L50    = 35,
      mat_L95    = 40,
      cv_L       = 0.2,
      cv_inc     = 0.2,
      std_logR   = 0.3,
      std_logN0  = 0.2,
      alpha      = 400,
      beta       = 10,
      std_SN     = 0.2,
      q_surv_L50 = 15,
      q_surv_L95 = 20,
      sel_type   = "flat",                 # flat selectivity at age: sel = rep(1, nage)
      R_init     = 500,
      F_mean     = 0.3,
      F_ar       = 0.75,
      F_sd       = 0.2,
      R_ar       = 0.1
    )

  # -----------------------------------------------------------------------
  # TUNA (M6) -- Quarterly, length-based dynamics, Linf=152
  # Source: ALSCL_simulation.R (M6 operating model)
  # -----------------------------------------------------------------------
  } else if (species == "tuna") {
    sp <- list(
      model_type  = "length_based",        # 3D length-based dynamics with Gij matrix
      growth_step = 0.25,                  # quarterly time step
      burn_in     = 95,                    # 95-year burn-in -> 5-year obs (20 quarterly steps)
      nyear      = 100,
      rec.age    = 0.25,                   # quarterly recruitment
      first.year = 2020,
      nage       = 20,                     # quarterly ages: 0.25, 0.5, ..., 5.0
      M          = 0.2,                    # quarterly natural mortality
      init_Z     = 0.1,
      vbk        = 0.38,
      Linf       = 152,
      t0         = 1 / 152,
      len_mid    = seq(12.5, 122.5, 5),    # 23 bins, 5mm width
      len_border = seq(10, 125, 5),        # 24 borders
      a          = 2e-5,
      b          = 3,
      mat_L50    = 100,
      mat_L95    = 120,
      cv_L       = 0.2,
      cv_inc     = 0.3,
      std_logR   = 0.5,
      std_logN0  = 0.3,
      alpha      = 15000,
      beta       = 150,
      std_SN     = 0.1,
      q_surv_L50 = 30,
      q_surv_L95 = 50,
      sel_type   = "dome",                 # dome-shaped double logistic at length
      sel_L50_asc  = 30,                   # ascending limb L50
      sel_L95_asc  = 40,                   # ascending limb L95
      sel_L50_desc = 120,                  # descending limb L50 (note: L50 > L95)
      sel_L95_desc = 90,                   # descending limb L95
      R_init     = 10000,
      F_mean     = 0.2,                    # quarterly F
      F_ar       = 0.75,
      F_sd       = 0.2,
      R_ar       = 0.1
    )

  # -----------------------------------------------------------------------
  # KRILL -- Annual, short-lived, Linf=60
  # Source: ACL_krill.R biological parameters + operating model inference
  # -----------------------------------------------------------------------
  } else if (species == "krill") {
    sp <- list(
      model_type  = "age_based",           # age-based dynamics (like flatfish)
      growth_step = 1,                     # annual time step
      burn_in     = 80,                    # 80-year burn-in -> 20-year obs window
      nyear      = 100,
      rec.age    = 1,
      first.year = 2020,
      nage       = 5,
      M          = 0.3,
      init_Z     = 0.5,
      vbk        = 0.3,
      Linf       = 60,
      t0         = 1 / 60,
      len_mid    = c(15, 23, 28, 33, 38, 43, 48, 53, 58),  # 9 bins, ~5mm
      len_border = c(10, 20, 25, 30, 35, 40, 45, 50, 55, 60),  # 10 borders
      a          = exp(-12),
      b          = 3,
      mat_L50    = 40,
      mat_L95    = 45,
      cv_L       = 0.2,
      cv_inc     = 0.2,
      std_logR   = 0.3,
      std_logN0  = 0.2,
      alpha      = 400,
      beta       = 10,
      std_SN     = 0.2,
      q_surv_L50 = 40,                    # survey selects larger krill
      q_surv_L95 = 45,
      sel_type   = "flat",                 # flat selectivity at age
      R_init     = 500,
      F_mean     = 0.3,
      F_ar       = 0.75,
      F_sd       = 0.2,
      R_ar       = 0.1
    )
  }

  # =========================================================================
  # Override with user-supplied values (explicit args beat preset defaults)
  # =========================================================================
  if (!is.null(nyear))      sp$nyear      <- nyear
  if (!is.null(rec.age))    sp$rec.age    <- rec.age
  if (!is.null(first.year)) sp$first.year <- first.year
  if (!is.null(nage))       sp$nage       <- nage
  if (!is.null(M))          sp$M          <- M
  if (!is.null(init_Z))     sp$init_Z     <- init_Z
  if (!is.null(vbk))        sp$vbk        <- vbk
  if (!is.null(Linf))       sp$Linf       <- Linf
  if (!is.null(t0))         sp$t0         <- t0
  if (!is.null(len_mid))    sp$len_mid    <- len_mid
  if (!is.null(len_border)) sp$len_border <- len_border
  if (!is.null(a))          sp$a          <- a
  if (!is.null(b))          sp$b          <- b
  if (!is.null(mat_L50))    sp$mat_L50    <- mat_L50
  if (!is.null(mat_L95))    sp$mat_L95    <- mat_L95
  if (!is.null(cv_L))       sp$cv_L       <- cv_L
  if (!is.null(cv_inc))     sp$cv_inc     <- cv_inc
  if (!is.null(std_logR))   sp$std_logR   <- std_logR
  if (!is.null(std_logN0))  sp$std_logN0  <- std_logN0
  if (!is.null(alpha))      sp$alpha      <- alpha
  if (!is.null(beta))       sp$beta       <- beta
  if (!is.null(std_SN))     sp$std_SN     <- std_SN
  if (!is.null(q_surv_L50)) sp$q_surv_L50 <- q_surv_L50
  if (!is.null(q_surv_L95)) sp$q_surv_L95 <- q_surv_L95
  if (!is.null(R_init))     sp$R_init     <- R_init
  if (!is.null(F_mean))     sp$F_mean     <- F_mean
  if (!is.null(F_ar))       sp$F_ar       <- F_ar
  if (!is.null(F_sd))       sp$F_sd       <- F_sd
  if (!is.null(R_ar))       sp$R_ar       <- R_ar

  .acl_scalar(sp$rec.age, "rec.age", 0, TRUE)
  if (is.null(species) && is.null(growth_step) && !is.null(rec.age) && rec.age < 1) sp$growth_step <- rec.age
  if (!is.null(growth_step)) sp$growth_step <- growth_step
  if (!is.null(burn_in)) sp$burn_in <- burn_in
  sp$observation_error <- observation_error
  # Stored only when it differs from the default, so default parameter lists
  # are the same as in earlier versions.
  if (random_numbers != "sequential") sp$random_numbers <- random_numbers
  sp$nage <- .acl_positive_integer(sp$nage, "nage", 2L)
  sp$nyear <- .acl_positive_integer(sp$nyear, "nyear", 2L)
  .acl_scalar(sp$growth_step, "growth_step", 0, TRUE)
  .acl_single_M(sp$M, "initialize_params()")
  .acl_scalar(sp$M, "M", 0)
  .acl_scalar(sp$t0, "t0")
  if (sp$t0 >= sp$rec.age)
    stop("t0 must be below the recruitment age rec.age; t0 is ", .acl_sentence_number(sp$t0, 4L),
         " and rec.age is ", .acl_sentence_number(sp$rec.age, 4L), ".", call. = FALSE)
  .acl_survey_catchability_lengths(sp)
  bins <- .acl_simulation_bins(sp$len_mid, sp$len_border, normalize_outer = TRUE)

  # Ensure model_type & growth_step exist (for backward compat / custom usage)
  if (is.null(sp$model_type))  sp$model_type  <- "age_based"
  if (is.null(sp$growth_step)) sp$growth_step <- 1
  if (is.null(sp$burn_in))     sp$burn_in     <- 80
  if (is.null(sp$sel_type))    sp$sel_type    <- "flat"

  # =========================================================================
  # Derived variables
  # =========================================================================
  # Apply -Inf / Inf to first/last border
  sp$len_mid <- bins$mid
  sp$len_border <- c(-Inf, bins$border, Inf)

  # Generate age and year vectors. years retains the full-duration vector;
  # observation_years is the post-burn-in grid returned by sim_data().
  grid <- .acl_simulation_grid(sp, sp$nyear, sp$model_type, years_name = "nyear")
  sp$observation_years <- grid$years
  sp$ages <- sp$rec.age + seq.int(0L, sp$nage-1L) * sp$growth_step
  sp$years <- grid$first.year - grid$burn_in + seq.int(0L, grid$nstep-1L) * sp$growth_step

  return(sp)
}

# The simulator stores all borders, whereas fitting stores interior borders.
# Share containment and open-tail checks with fitting before constructing any
# biological arrays. Only initialize_params normalizes supplied outer borders.
.acl_simulation_bins <- function(len_mid, len_border, normalize_outer = FALSE) {
  if (!is.numeric(len_mid) || length(len_mid) < 2L ||
      any(!is.finite(len_mid)) || any(len_mid <= 0) || any(diff(len_mid) <= 0))
    stop("len_mid must contain at least two finite, positive, increasing midpoints.",
         call. = FALSE)
  n <- length(len_mid)
  if (!is.numeric(len_border) || length(len_border) != n + 1L ||
      anyNA(len_border) || any(!is.finite(len_border[-c(1L, n + 1L)])) ||
      any(diff(len_border) <= 0))
    stop("len_border must contain one more increasing boundary than len_mid, with finite interior boundaries.",
         call. = FALSE)
  if (normalize_outer) len_border[c(1L, n + 1L)] <- c(-Inf, Inf)
  .acl_length_bins(as.character(seq_len(n)), len_mid = len_mid,
    len_border = len_border[-c(1L, n + 1L)],
    len_lower = len_border[seq_len(n)], len_upper = len_border[seq_len(n) + 1L])
}
