#' Calculate the biological and fishing variables of a simulation
#'
#' Computes from a parameter list of [initialize_params()] the arrays that
#' [sim_data()] needs: length at age, weight at length, maturity, fishery
#' selectivity, survey catchability, and the probability of length given
#' age (pla), plus the growth transition matrix (Gij) for the length-based
#' operating model.
#'
#' @param params A list of parameters from \code{initialize_params()}.
#'   Must contain \code{model_type} ("age_based" or "length_based") to
#'   determine the matrix orientation and whether to build growth transitions.
#'   Each midpoint must lie inside its length bin. The first length bin has no
#'   lower bound and the last no upper bound. `t0` must be below the
#'   recruitment age `rec.age`. The coefficient of variation of length at age
#'   `cv_L` and, for the length-based model, of the growth increment `cv_inc`
#'   must each be one finite number of at least 0; zero gives length at age, or
#'   growth, without spread. These checks also apply to a parameter list edited
#'   by hand, and [sim_data()] repeats them before it writes any file. Fishery
#'   selectivity is `params$sel_type = "flat"` or `"dome"`. For a dome, set
#'   `sel_L50_asc < sel_L95_asc` for the ascending length curve and
#'   `sel_L50_desc > sel_L95_desc` for the descending length curve.
#'
#' @return A list containing:
#'   \describe{
#'     \item{model_type}{"age_based" or "length_based".}
#'     \item{LatA}{Length at age.}
#'     \item{W_at_len}{Weight at length.}
#'     \item{mat}{Proportion mature at length.}
#'     \item{q_surv}{Survey catchability at length.}
#'     \item{sel}{Fishery selectivity at age for age_based or at length for
#'       length_based. For an age-based dome, each age's value is the average
#'       of the length-specific selectivities weighted by its probabilities
#'       of length given age.}
#'     \item{pla}{Probability of length given age. Rows are ages and columns
#'       length bins for age_based, and the other way round for
#'       length_based. The probabilities of each age sum to one.}
#'     \item{Gij}{Growth transition probabilities for length_based. Row i
#'       and column j give the probability of moving from length bin j to i
#'       in one time step, and each column sums to one.}
#'     \item{nlen, len_mid, len_lower, len_upper}{Number, midpoints and
#'       bounds of the length bins.}
#'     \item{biology_inputs}{The biological parameters and age/length coordinates
#'       used to construct these arrays. sim_data() checks them against params;
#'       rerun sim_cal(params) after changing biological inputs.}
#'   }
#'
#' @examples
#' pa <- initialize_params(species = "flatfish")
#' bio <- sim_cal(pa)
#' bio$model_type
#'
#' # Length at age
#' round(bio$LatA, 1)
#'
#' # Probability of length given age: one row per age, and each row sums to one
#' dim(bio$pla)
#' range(rowSums(bio$pla))
#' @export
sim_cal <- function(params) {

  biology_inputs <- .acl_simulation_biology_inputs(params)
  bins <- .acl_simulation_bins(params$len_mid, params$len_border)

  # =========================================================================
  # Extract common parameters
  # =========================================================================
  nage       <- params$nage
  ages       <- params$ages
  vbk        <- params$vbk
  Linf       <- params$Linf
  t0         <- params$t0
  len_mid    <- bins$mid
  cv_L       <- params$cv_L
  cv_inc     <- params$cv_inc
  q_surv_L50 <- params$q_surv_L50
  q_surv_L95 <- params$q_surv_L95

  model_type <- biology_inputs$model_type
  growth_step <- biology_inputs$growth_step

  # =========================================================================
  # Length bin setup
  # =========================================================================
  nlen      <- length(len_mid)
  len_lower <- bins$lower
  len_upper <- bins$upper

  # =========================================================================
  # Common derived variables
  # =========================================================================
  # Length-at-age (VB growth curve)
  LatA <- VB_func(Linf, vbk, t0, ages)

  # Weight-at-length: W = a * L^b
  W_at_len <- params$a * (len_mid ^ params$b)

  # Maturity-at-length: logistic function
  mat <- mat_func(params$mat_L50, params$mat_L95, len_mid)

  # Survey catchability-at-length: logistic function
  q_surv <- mat_func(q_surv_L50, q_surv_L95, len_mid)

  # =========================================================================
  # Age-length probability matrix (pla) -- always built, needed for
  # initial conditions in both age-based and length-based models
  # NOTE: In M7 (age-based), pla is nage x nlen (rows=ages, cols=lengths)
  #       In M6 (length-based), pla is nlen x nage (rows=lengths, cols=ages)
  # =========================================================================
  sd_at_age <- cv_L * LatA
  pla <- vapply(seq_len(nlen), function(i)
    .acl_normal_interval(len_lower[i], len_upper[i], LatA, sd_at_age), numeric(nage))
  if (model_type == "length_based") pla <- t(pla)

  # =========================================================================
  # Selectivity
  # =========================================================================
  if (biology_inputs$sel_type == "flat") {
    sel <- rep(1, if (model_type == "length_based") nlen else nage)
  } else {
    # Dome-shaped double logistic selectivity at length
    # Ascending limb (small fish becoming selected)
    L50_asc  <- params$sel_L50_asc
    L95_asc  <- params$sel_L95_asc
    # Descending limb (large fish becoming unselected; note L50 > L95)
    L50_desc <- params$sel_L50_desc
    L95_desc <- params$sel_L95_desc

    # Find the break point: where ascending > 0.5 and descending starts
    mid_len  <- (L95_asc + L50_desc) / 2
    asc_idx  <- which(len_mid <= mid_len)
    desc_idx <- which(len_mid > mid_len)

    step_at_break <- abs(mat_func(L50_asc, L95_asc, mid_len) - mat_func(L50_desc, L95_desc, mid_len))
    if (step_at_break > 0.05)
      warning(sprintf(paste0("Dome selectivity is discontinuous: the ascending and descending limbs differ by %.2f ",
        "where they join (length %.4g). Move sel_L95_asc and sel_L95_desc further apart so that both limbs are near 1 there."),
        step_at_break, mid_len), call. = FALSE)

    sel <- numeric(nlen)
    sel[asc_idx]  <- mat_func(L50_asc, L95_asc, len_mid[asc_idx])
    sel[desc_idx] <- mat_func(L50_desc, L95_desc, len_mid[desc_idx])

    if (model_type == "age_based") sel <- pmin(1, drop(pla %*% sel))
  }

  # =========================================================================
  # Growth transition matrix Gij (length-based model only)
  # Gij[i,j] = probability of growing from bin j to bin i in one time step
  # Uses decreasing logistic growth increment model from M6 (tuna)
  # =========================================================================
  Gij <- NULL
  structure <- .acl_structure(params$structure, if (model_type == "length_based") "ALSCL" else "ACL")$choices
  if (model_type == "length_based" && (structure$growth_increment != "logistic" ||
                                       structure$growth_transition != "midpoint")) {
    Gij <- .acl_growth_matrix(len_mid, len_upper[-nlen], Linf, vbk, cv_inc, growth_step,
      structure$growth_increment, structure$growth_transition)
  } else if (model_type == "length_based") {
    Gij <- matrix(NA, nrow = nlen, ncol = nlen)

    for (j in 1:nlen) {
      # Decreasing logistic growth increment
      # Maximum expected size increment (annual)
      delta_max <- (1 - exp(-vbk)) * Linf
      # Size at which growth increment is 50% of maximum
      l50_grow <- 0.5 * Linf
      # Size at which growth increment is 95% of maximum
      l95_grow <- 0.05 * Linf
      # Expected growth increment per time step (scaled by growth_step)
      ml_inc <- growth_step * delta_max /
        (1 + exp(-log(19) * (len_mid[j] - l50_grow) / (l95_grow - l50_grow)))
      # Variability of growth increment
      sl_inc <- ml_inc * cv_inc

      for (i in 1:nlen) {
        if (i < j) {
          # Cannot shrink: no transition to smaller bins
          Gij[i, j] <- 0
        } else if (i == j) {
          # Stay in same bin: CDF up to upper border
          Gij[i, j] <- pnorm(len_upper[i] - len_mid[j], ml_inc, sl_inc)
        } else {
          # Grow to larger bin: CDF difference
          Gij[i, j] <- .acl_normal_interval(len_lower[i] - len_mid[j],
            len_upper[i] - len_mid[j], ml_inc, sl_inc)
        }
      }
    }
  }

  # =========================================================================
  # Return all calculated variables
  # =========================================================================
  result <- list(
    model_type = model_type,
    LatA       = LatA,
    W_at_len   = W_at_len,
    mat        = mat,
    pla        = pla,
    Gij        = Gij,
    q_surv     = q_surv,
    sel        = sel,
    len_mid    = len_mid,
    len_lower  = len_lower,
    len_upper  = len_upper,
    nlen       = nlen,
    biology_inputs = biology_inputs
  )
  .acl_simulation_biology(result, params, model_type)
  result
}

# Expected growth increment over one time step for fish of length x; the R
# counterpart of growth_increment_mean() in inst/extdata/model_math.hpp.
.acl_growth_increment <- function(x, Linf, vbk, growth_step, increment = "logistic") {
  if (increment == "von_bertalanffy") {
    scale <- .01 * Linf
    u <- (Linf - x) / scale
    remaining <- ifelse(u > 30, Linf - x, scale * log(1 + exp(pmin(u, 30))))
    return((1 - exp(-vbk * growth_step)) * remaining)
  }
  growth_step * (1 - exp(-vbk)) * Linf /
    (1 + exp(-log(19) * (x - .5 * Linf) / (.05 * Linf - .5 * Linf)))
}

# Mean of the standard normal CDF over the interval between u_hi and u_lo; the
# R counterpart of mean_pnorm() in inst/extdata/model_math.hpp.
.acl_mean_pnorm <- function(u_lo, u_hi) {
  H <- function(u) u * stats::pnorm(u) + stats::dnorm(u)
  du <- u_lo - u_hi
  short <- abs(du) < 1e-8
  ifelse(short, stats::pnorm(.5 * (u_lo + u_hi)), (H(u_lo) - H(u_hi)) / ifelse(short, 1, du))
}

# Growth transition matrix G[i, j]: probability of moving from length bin j to
# bin i in one time step; the R counterpart of growth_matrix() in
# inst/extdata/model_math.hpp. len_border holds the interior borders.
# transition "midpoint": every fish starts at the bin midpoint.
# transition "bin": starting lengths are uniform within the bin, which is cut
# into eight pieces; within a piece the expected end length is linear in the
# starting length and the increment SD is constant, so the probability of
# ending below a border has a closed form.
.acl_growth_matrix <- function(len_mid, len_border, Linf, vbk, cv_inc, growth_step,
                               increment = "logistic", transition = "midpoint") {
  L <- length(len_mid); K <- 8L
  sd_floor <- 1e-12 * Linf
  mean_inc <- function(x) .acl_growth_increment(x, Linf, vbk, growth_step, increment)
  G <- matrix(0, L, L)
  G[L, L] <- 1
  for (j in seq_len(L - 1L)) {
    if (transition != "bin") {
      x <- len_mid[j]
      m <- mean_inc(x); s <- m * cv_inc + sd_floor
      z <- (len_border - x - m) / s
      for (i in j:L) G[i, j] <- if (i == L) stats::pnorm(-z[L - 1L]) else if (i == j) stats::pnorm(z[i]) else
        max(0, if (z[i - 1L] > 0) stats::pnorm(-z[i - 1L]) - stats::pnorm(-z[i]) else stats::pnorm(z[i]) - stats::pnorm(z[i - 1L]))
    } else {
      lower <- if (j == 1L) 2 * len_mid[1L] - len_border[1L] else len_border[j - 1L]
      upper <- len_border[j]
      below <- above <- numeric(L - 1L)
      for (k in seq_len(K)) {
        a <- lower + (upper - lower) * (k - 1L) / K
        b <- lower + (upper - lower) * k / K
        end_a <- a + mean_inc(a); end_b <- b + mean_inc(b)
        s <- cv_inc * mean_inc(.5 * (a + b)) + sd_floor
        u_a <- (len_border - end_a) / s; u_b <- (len_border - end_b) / s
        below <- below + .acl_mean_pnorm(u_a, u_b) / K
        above <- above + .acl_mean_pnorm(-u_b, -u_a) / K
      }
      for (i in j:L) G[i, j] <- if (i == L) above[L - 1L] else if (i == j) below[i] else
        max(0, if (below[i - 1L] > .5) above[i - 1L] - above[i] else below[i] - below[i - 1L])
    }
    G[, j] <- G[, j] / sum(G[, j])
  }
  G
}

# Compute each bin mass from its nearer tail so small positive right-tail
# probabilities are retained even when both lower-tail CDFs round to one.
.acl_normal_interval <- function(lower, upper, mean, sd) {
  ifelse(lower > mean,
    stats::pnorm(lower, mean, sd, lower.tail = FALSE) -
      stats::pnorm(upper, mean, sd, lower.tail = FALSE),
    stats::pnorm(upper, mean, sd) - stats::pnorm(lower, mean, sd))
}

# The survey catchability curve of the simulation must increase with length.
# sim_model() rejects the replicates of a decreasing curve only when it fits
# them (see .acl_simulation_catchability()), so initialize_params() and
# sim_cal() check the parameter list before any data are simulated.
.acl_survey_catchability_lengths <- function(params) {
  for (name in c("q_surv_L50", "q_surv_L95")) .acl_scalar(params[[name]], name)
  if (params$q_surv_L95 <= params$q_surv_L50)
    stop("q_surv_L95 must be greater than q_surv_L50; sim_model() cannot fit replicates with a ",
         "decreasing survey catchability curve.", call. = FALSE)
  invisible(params)
}

# The coefficients of variation of length at age (cv_L) and of the growth
# increment (cv_inc, length-based model only) multiply means to give the
# standard deviations of normal distributions. A negative cv_inc flips the
# distribution of the growth increment in .acl_growth_matrix() (with the
# tuna preset and cv_inc = -0.3, half of the fish of the first length bin
# reached the last bin in one time step), and an infinite value puts half
# of every distribution into each outer length bin. Zero gives no spread:
# the code then uses step functions or a floor on the standard deviation and
# does not divide by zero. sim_cal() and sim_data() check the parameter list
# before any array is built or any file is written, also when it was edited
# by hand after initialize_params().
.acl_simulation_cv <- function(x, name, what) {
  if (!is.numeric(x) || length(x) != 1L || !is.finite(x) || x < 0)
    stop(name, ", the coefficient of variation of ", what, ", must be one finite number of at least 0; it is ",
         if (is.null(x)) "missing" else if (is.numeric(x) && length(x) == 1L) .acl_sentence_number(x, 4L) else
           "not one number", ".", call. = FALSE)
  invisible(x)
}

# Record only inputs that determine the biological arrays or their time scale.
# Process scales, simulation duration, burn-in, labels and output controls can
# change without rebuilding biology. Defaults match the simulation engines.
.acl_simulation_biology_inputs <- function(params) {
  model_type <- params$model_type %||% "age_based"
  if (!is.character(model_type) || length(model_type) != 1L ||
      !model_type %in% c("age_based", "length_based"))
    stop("Unknown simulation model_type.", call. = FALSE)
  nage <- .acl_positive_integer(params$nage, "nage", 2L)
  step <- .acl_scalar(params$growth_step %||%
    if (model_type == "length_based") 0.25 else 1, "growth_step", 0, TRUE)
  rec_age <- .acl_scalar(params$rec.age, "rec.age", 0, TRUE)
  ages <- params$ages
  expected <- rec_age + seq.int(0L, nage - 1L) * step
  if (!is.numeric(ages) || length(ages) != nage || any(!is.finite(ages)) ||
      any(abs(ages - expected) > 1e-8 * pmax(1, abs(expected))))
    stop("ages must equal rec.age + (0:(nage - 1)) * growth_step; ",
         "update the age grid and rerun sim_cal(params).", call. = FALSE)
  bins <- .acl_simulation_bins(params$len_mid, params$len_border)
  sel_type <- params$sel_type %||% "flat"
  if (!is.character(sel_type) || length(sel_type) != 1L ||
      !sel_type %in% c("flat", "dome"))
    stop("sel_type must be 'flat' or 'dome'.", call. = FALSE)
  fields <- c("Linf", "vbk", "t0", "cv_L", "a", "b", "mat_L50", "mat_L95",
              "q_surv_L50", "q_surv_L95")
  # Checked here, and not only by VB_func(), so that a message names vbk and
  # not k, the argument of VB_func().
  .acl_scalar(params$Linf, "Linf", 0, TRUE)
  .acl_scalar(params$vbk, "vbk", 0, TRUE)
  .acl_scalar(params$t0, "t0")
  if (params$t0 >= rec_age || params$t0 >= ages[1L])
    stop("Set t0 below the recruitment age rec.age so that recruits have positive mean length.",
         call. = FALSE)
  .acl_survey_catchability_lengths(params)
  .acl_simulation_cv(params$cv_L, "cv_L", "length at age")
  if (model_type == "length_based") {
    .acl_simulation_cv(params$cv_inc, "cv_inc", "the growth increment")
    fields <- c(fields, "cv_inc")
  }
  if (sel_type == "dome") {
    limbs <- c("sel_L50_asc", "sel_L95_asc", "sel_L50_desc", "sel_L95_desc")
    for (name in limbs) .acl_scalar(params[[name]], name)
    if (params$sel_L50_asc >= params$sel_L95_asc || params$sel_L50_desc <= params$sel_L95_desc)
      stop("Dome selectivity requires sel_L50_asc < sel_L95_asc and sel_L50_desc > sel_L95_desc.",
           call. = FALSE)
    fields <- c(fields, limbs)
  }
  inputs <- c(list(model_type = model_type, nage = nage, rec.age = rec_age, ages = ages,
    growth_step = step, len_mid = bins$mid, len_border = c(-Inf, bins$border, Inf),
    sel_type = unname(sel_type)), params[fields])
  # Growth structures other than the original one determine the growth matrix.
  structure <- .acl_structure(params$structure, if (model_type == "length_based") "ALSCL" else "ACL")$choices
  growth <- structure[intersect(c("growth_increment", "growth_transition"), names(structure))]
  growth <- growth[!vapply(names(growth), function(nm) growth[[nm]] == .acl_structure_choices[[nm]][1L], logical(1))]
  c(inputs, growth)
}
