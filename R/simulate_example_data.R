#' Simulate simple example survey data
#'
#' Generates a survey abundance index, individual weights and maturity
#' proportions at length for a generic short-lived species, with length bins
#' of equal or unequal width. The simple population model makes simulated data
#' quickly, for learning the package and for tests; [sim_data()] runs the full
#' operating model.
#'
#' @param years Numeric vector of consecutive annual observation years.
#'   Default 2000:2025. Use \code{sim_data()} for subannual simulations.
#' @param bin_breaks Numeric vector of bin boundary points. Defines n+1
#'   boundaries for n bins. Default \code{c(0, 20, 25, 30, 35, 40, 45, 50, 55, 60)}
#'   gives 9 bins, 0-20, 20-25, 25-30, ..., 55-60. Bins of any width, equal
#'   or unequal, are accepted. Values must be finite and give positive
#'   midpoints; they are sorted and duplicates removed before use. The outer
#'   values set the first and last midpoints and labels, and the first and
#'   last bins take in the tails of the length distribution, as in the
#'   fitted models.
#' @param Linf Numeric. Von Bertalanffy asymptotic length. Default 55.
#' @param vbk Numeric. Von Bertalanffy growth rate parameter k per year.
#'   Default 0.45.
#' @param t0 Numeric. Von Bertalanffy theoretical age at length 0, in years.
#'   Default -0.1.
#' @param M Finite nonnegative numeric. Natural mortality per annual model
#'   time step. Default 0.8.
#' @param nage Integer. Maximum age (plus group). Default 7.
#' @param L50_sel Numeric. Length at 50 percent survey catchability. Default 28.
#' @param L95_sel Numeric. Length at 95 percent survey catchability, greater than
#'   L50_sel. Default 36.
#' @param L50_mat Numeric. Length at 50 percent maturity. Default 33.
#' @param L95_mat Numeric. Length at 95 percent maturity, greater than
#'   L50_mat. Default 40.
#' @param wgt_a Numeric. Weight-length parameter a in W = a * L^b. Default
#'   0.0000022 (2.2 x 10^-6).
#' @param wgt_b Numeric. Weight-length parameter b in W = a * L^b. Default 3.2.
#' @param mean_F Nonnegative numeric. Arithmetic mean fishing mortality across
#'   the returned years (default 0.3). Zero gives zero fishing mortality in every
#'   year. The time-varying trajectory is rescaled to this realized mean.
#' @param cv_catch Numeric. Coefficient of variation of the multiplicative
#'   lognormal observation error of the survey abundance index. Default 0.3.
#' @param rec_sigma Numeric. Standard deviation of log recruitment. Default
#'   0.5.
#' @param seed Integer or NULL. Random seed. NULL (default) gives another
#'   result in each run; a seed, for example \code{seed = 42}, gives the same
#'   result in any session and restores the caller's generator kind and
#'   `.Random.seed` (with the Box-Muller normal sampler, a normal deviate that
#'   R kept after an odd number of draws is lost).
#' @param save_csv Logical. Save the three tables as the CSV files
#'   data.CatL.csv, data.wgt.csv and data.mat.csv in output_dir, the names
#'   that \code{\link{read_survey_csv}(output_dir)} reads. Numbers are
#'   written in decimal form, without scientific notation. Default FALSE.
#' @param output_dir Character. Directory of the CSV files, created when it
#'   does not exist. Default ".", the working directory.
#'
#' @return A list, returned invisibly, with components:
#'   \describe{
#'     \item{data.CatL}{The survey index table, a data frame with the
#'       length-bin labels followed by annual time columns.}
#'     \item{data.wgt}{The weight table, with the same layout.}
#'     \item{data.mat}{The maturity table, with the same layout.}
#'     \item{true_params}{List of the true parameter values of the
#'       simulation.}
#'   }
#'
#' @details Biological inputs must be finite scalars, Linf and vbk must be
#'   positive, t0 must be below recruitment age 1, and variation parameters and
#'   the weight coefficient must be nonnegative. Invalid inputs and nonfinite
#'   simulated values are rejected before any CSV files are created or replaced.
#'   The age-length transition matrix of the simulation is calculated as in
#'   ACL, with no lower bound for the first length bin and no upper bound for
#'   the last, but the recruitment process differs from that of the fitted
#'   models. The simulated population differs from the default fitting
#'   assumptions in three ways: t0 is -0.1 (the ACL default map fixes t0 at
#'   1/60), the initial numbers at age have no deviations, and fishing
#'   mortality follows a smooth deterministic curve without process error.
#'   Recruitment is independent between years. A fit with all defaults
#'   therefore estimates a biased vbk and usually fails the convergence
#'   diagnostics, because the standard deviation of the initial deviations or
#'   the recruitment correlation goes to zero; see the example for settings
#'   that match the data. Progress is reported with `message()`.
#' @export
#'
#' @examples
#' # The defaults give 9 length bins
#' sim <- simulate_example_data(seed = 42)
#' sim$data.CatL[, 1]
#' # [1] "0-20" "20-25" "25-30" "30-35" "35-40" "40-45" "45-50" "50-55" "55-60"
#'
#' # Bins of equal width 5
#' sim2 <- simulate_example_data(bin_breaks = seq(10, 60, by = 5))
#'
#' # Custom unequal bins
#' sim3 <- simulate_example_data(bin_breaks = c(0, 15, 25, 35, 45, 60))
#'
#' # Save the tables as CSV files and read them back
#' folder <- tempfile("example_data")
#' sim <- simulate_example_data(seed = 42, save_csv = TRUE, output_dir = folder)
#' list.files(folder)
#' tables <- read_survey_csv(folder)
#' names(tables)
#' unlink(folder, recursive = TRUE)
#'
#' \donttest{
#' # Run ACL with simulated data. The simulated population has t0 = -0.1, no
#' # deviations in the initial numbers at age, independent recruitment and
#' # smooth changes in F. Settings that match it: t0 at its true value (the
#' # ACL default fixes it at 1/60, which biases vbk), a small fixed standard
#' # deviation for the initial deviations, a recruitment correlation fixed
#' # near zero, and a smaller fixed standard deviation of log F. With these
#' # the fit passes the convergence diagnostics and recovers Linf and vbk.
#' sim <- simulate_example_data(seed = 123)
#' result <- run_acl(
#'   data.CatL = sim$data.CatL,
#'   data.wgt  = sim$data.wgt,
#'   data.mat  = sim$data.mat,
#'   rec.age = 1, nage = 7, M = 0.8,
#'   sel_L50 = 28, sel_L95 = 36,
#'   parameters = list(t0 = sim$true_params$t0, log_std_log_N0 = log(0.1),
#'                     log_std_log_F = log(0.3), logit_log_R = qlogis(0.01)),
#'   map = list(log_std_log_N0 = factor(NA), logit_log_R = factor(NA)),
#'   silent = TRUE
#' )
#' result$diagnostics$numerical_ok
#' }
simulate_example_data <- function(years      = 2000:2025,
                                  bin_breaks = c(0, 20, 25, 30, 35, 40, 45, 50, 55, 60),
                                  Linf       = 55,
                                  vbk        = 0.45,
                                  t0         = -0.1,
                                  M          = 0.8,
                                  nage       = 7,
                                  L50_sel    = 28,
                                  L95_sel    = 36,
                                  L50_mat    = 33,
                                  L95_mat    = 40,
                                  wgt_a      = 2.2e-6,
                                  wgt_b      = 3.2,
                                  mean_F     = 0.3,
                                  cv_catch   = 0.3,
                                  rec_sigma  = 0.5,
                                  seed       = NULL,
                                  save_csv   = FALSE,
                                  output_dir = ".") {

  if (!is.numeric(years) || !is.null(dim(years)) || length(years) < 2L || any(!is.finite(years)) ||
      any(abs(diff(years) - 1) > 1e-8))
    stop("years must be two or more consecutive years in increasing order, such as 2000:2025. For time ",
         "steps shorter than a year, use sim_data().", call. = FALSE)
  nage <- .acl_positive_integer(nage, "nage", 2L)
  .acl_scalar(cv_catch, "cv_catch", 0)
  .acl_scalar(mean_F, "mean_F", 0)
  .acl_scalar(Linf, "Linf", 0, TRUE)
  .acl_scalar(vbk, "vbk", 0, TRUE)
  .acl_scalar(t0, "t0")
  .acl_single_M(M, "simulate_example_data()")
  .acl_scalar(M, "M", 0)
  .acl_scalar(rec_sigma, "rec_sigma", 0)
  .acl_scalar(wgt_a, "wgt_a", 0)
  .acl_scalar(wgt_b, "wgt_b")
  .acl_scalar(L50_sel, "L50_sel")
  .acl_scalar(L95_sel, "L95_sel")
  .acl_scalar(L50_mat, "L50_mat")
  .acl_scalar(L95_mat, "L95_mat")
  if (L95_sel <= L50_sel) stop("L95_sel must be greater than L50_sel.", call. = FALSE)
  if (L95_mat <= L50_mat) stop("L95_mat must be greater than L50_mat.", call. = FALSE)
  if (!is.numeric(bin_breaks) || length(bin_breaks) < 3L ||
      any(!is.finite(bin_breaks)))
    stop("bin_breaks must contain at least three finite boundaries.", call. = FALSE)
  .acl_check_flag(save_csv, "save_csv")
  if (save_csv && (!is.character(output_dir) || length(output_dir) != 1L ||
                   is.na(output_dir) || !nzchar(output_dir)))
    stop("output_dir must be one nonempty path.", call. = FALSE)
  if (!is.null(seed)) seed <- .acl_positive_integer(seed, "seed", 0L)
  if (t0 >= 1) stop("t0 must be below the recruitment age of 1.", call. = FALSE)
  nY  <- length(years)
  bin_breaks <- sort(unique(bin_breaks))
  nL  <- length(bin_breaks) - 1

  if (nL < 2) stop("bin_breaks must contain at least three distinct finite boundaries.", call. = FALSE)

  ages <- 1:nage

  # --- Bin boundaries and midpoints ---
  bin_lower <- bin_breaks[1:nL]
  bin_upper <- bin_breaks[2:(nL + 1)]
  len_mid   <- bin_lower / 2 + bin_upper / 2
  if (any(!is.finite(len_mid)) || any(len_mid <= 0) || any(diff(len_mid) <= 0))
    stop("bin_breaks must define finite positive increasing midpoints.", call. = FALSE)

  # --- Build length bin labels ---
  # Always use raw break values: "0-20", "20-25", "25-30", etc.
  # This is mathematically consistent for any bin width (1mm, 2mm, 5mm, ...)
  # and ensures run_acl/run_alscl parsers compute correct midpoints.
  len_labels <- paste0(bin_lower, "-", bin_upper)

  # --- VB: mean length-at-age ---
  mean_La <- Linf * (1 - exp(-vbk * (ages - t0)))
  cv_len <- 0.1
  sd_La <- cv_len * mean_La
  if (any(!is.finite(mean_La) | mean_La <= 0) ||
      any(!is.finite(sd_La) | sd_La <= 0))
    stop("Growth inputs must produce finite positive length means and standard deviations.", call. = FALSE)

  # Stable logistic probabilities share validation with the other simulators.
  sel_L <- mat_func(L50_sel, L95_sel, len_mid)
  mat_L <- mat_func(L50_mat, L95_mat, len_mid)
  wgt_L <- wgt_a * len_mid^wgt_b
  observation_log_sd <- sqrt(log1p(cv_catch^2))
  if (any(!is.finite(wgt_L)) || !is.finite(observation_log_sd))
    stop("Simulation inputs produce nonfinite weights or observation variation; no CSV files were saved.", call. = FALSE)

  # Match length_age_key() in model_math.hpp: open tails, stable right-tail
  # differences and the same tiny probability floor before normalization.
  borders <- bin_breaks[-c(1L, nL + 1L)]
  pla <- matrix(0, nrow = nL, ncol = nage)
  for (a in seq_along(ages)) {
    z <- (borders - mean_La[a]) / sd_La[a]
    pla[1L, a] <- stats::pnorm(z[1L])
    if (nL > 2L) for (l in 2:(nL - 1L)) {
      pla[l, a] <- if (z[l - 1L] > 0)
        stats::pnorm(-z[l - 1L]) - stats::pnorm(-z[l]) else
        stats::pnorm(z[l]) - stats::pnorm(z[l - 1L])
    }
    pla[nL, a] <- stats::pnorm(-z[nL - 1L])
    pla[, a] <- pmax(pla[, a], 1e-300)
    pla[, a] <- pla[, a] / sum(pla[, a])
  }
  if (!is.null(seed)) {
    # Restore the caller's generator kind and .Random.seed afterwards (see
    # .acl_preserve_rng() for the Box-Muller sampler).
    restore_rng <- .acl_preserve_rng()
    on.exit(restore_rng(), add = TRUE)
    # The generator of sim_data(), so a seed gives the same data in any session.
    set.seed(seed, kind = "Mersenne-Twister", normal.kind = "Inversion", sample.kind = "Rejection")
  }

  # --- Time-varying fishing mortality ---
  F_shape <- 1 + 0.5 * sin(seq(-pi/2, 3*pi/2, length.out = nY))
  F_trend <- mean_F * F_shape / mean(F_shape)

  # --- Simulate population dynamics ---
  N <- matrix(0, nrow = nage, ncol = nY)
  log_R0 <- log(1e5)
  log_rec <- log_R0 + stats::rnorm(nY, 0, rec_sigma)
  N[1, ] <- exp(log_rec)

  for (a in 2:nage) {
    N[a, 1] <- N[1, 1] * exp(-M * (a - 1))
  }
  for (y in 2:nY) {
    for (a in 2:nage) {
      N[a, y] <- N[a-1, y-1] * exp(-M - F_trend[y-1])
    }
    N[nage, y] <- N[nage, y] + N[nage, y-1] * exp(-M - F_trend[y-1])
  }

  # --- Generate survey abundance indices at length ---
  CatL_mat <- matrix(0, nrow = nL, ncol = nY)
  for (y in seq_len(nY)) {
    # Survey index observes abundance, not fishery removals.
    C_L <- as.numeric(pla %*% N[, y]) * sel_L
    noise <- exp(stats::rnorm(nL, 0, observation_log_sd))
    C_L <- C_L * noise
    CatL_mat[, y] <- pmax(round(C_L, 2), 0)
  }

  # Validate all derived values before creating an output directory or files.
  N_at_len <- pla %*% N
  derived <- list(F_trend = F_trend, log_rec = log_rec, N_at_age = N,
                  N_at_len = N_at_len, CatL = CatL_mat, weight = wgt_L,
                  maturity = mat_L, selectivity = sel_L, pla = pla)
  bad <- names(derived)[vapply(derived, function(x) any(!is.finite(x)), logical(1))]
  if (length(bad))
    stop("Simulation produced nonfinite values in ", paste(bad, collapse = ", "),
         "; no CSV files were saved.", call. = FALSE)

  # --- Assemble data.frames ---
  year_char <- as.character(years)

  data.CatL <- data.frame(LengthBin = len_labels, CatL_mat, check.names = FALSE)
  colnames(data.CatL) <- c("LengthBin", year_char)

  wgt_mat <- matrix(rep(round(wgt_L, 6), nY), nrow = nL, ncol = nY)
  data.wgt <- data.frame(LengthBin = len_labels, wgt_mat, check.names = FALSE)
  colnames(data.wgt) <- c("LengthBin", year_char)

  mat_mat <- matrix(rep(round(mat_L, 4), nY), nrow = nL, ncol = nY)
  data.mat <- data.frame(LengthBin = len_labels, mat_mat, check.names = FALSE)
  colnames(data.mat) <- c("LengthBin", year_char)

  # --- Save CSV if requested ---
  if (save_csv) {
    if (!dir.exists(output_dir)) dir.create(output_dir, recursive = TRUE)
    # The file names that read_survey_csv() reads; numbers in decimal form.
    old <- options(scipen = 100)
    on.exit(options(old), add = TRUE)
    files <- c("data.CatL.csv", "data.wgt.csv", "data.mat.csv")
    utils::write.csv(data.CatL, file.path(output_dir, files[1L]), row.names = FALSE)
    utils::write.csv(data.wgt,  file.path(output_dir, files[2L]), row.names = FALSE)
    utils::write.csv(data.mat,  file.path(output_dir, files[3L]), row.names = FALSE)
    message("Saved to: ", output_dir, paste0("\n  ", files, collapse = ""))
  }

  # --- Return ---
  true_params <- list(
    Linf = Linf, vbk = vbk, t0 = t0, M = M, nage = nage,
    L50_sel = L50_sel, L95_sel = L95_sel,
    L50_mat = L50_mat, L95_mat = L95_mat,
    wgt_a = wgt_a, wgt_b = wgt_b,
    mean_F = mean_F, F_trend = F_trend,
    log_rec = log_rec, cv_catch = cv_catch,
    rec_sigma = rec_sigma, seed = seed,
    bin_breaks = bin_breaks, N_at_age = N, N_at_len = N_at_len,
    cv_len = cv_len, observation_log_sd = observation_log_sd
  )

  result <- list(
    data.CatL   = data.CatL,
    data.wgt    = data.wgt,
    data.mat    = data.mat,
    true_params = true_params
  )

  message(sprintf("Simulated data: %d length bins x %d years\n", nL, nY),
    sprintf("  Bins: %s\n", paste(len_labels, collapse = ", ")),
    sprintf("  Years: %s-%s\n", as.character(min(years)), as.character(max(years))),
    sprintf("  True VB: Linf=%.1f, k=%.3f, t0=%.2f\n", Linf, vbk, t0),
    sprintf("  True M=%.2f, mean F=%.2f", M, mean_F))

  invisible(result)
}
