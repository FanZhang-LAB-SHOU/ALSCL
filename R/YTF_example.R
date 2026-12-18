#' Reproducible simulated yellowtail flounder teaching data
#'
#' An input bundle with one fixed simulation based on the biological
#' parameters in \code{YTF} and the flatfish operating model, used in the
#' examples and articles of the package. It holds the survey index, weight
#' and maturity tables, the true values of the simulation, and the settings
#' of conditional fits with the biology fixed. These are simulated data, not
#' the observations used in the paper of Zhang and Cadigan (2022).
#'
#' @format A list with eight components:
#' \describe{
#'   \item{data.CatL}{Data frame: 23 length-bin rows, a LengthBin column and
#'     20 annual survey-index columns labelled 2000 through 2019.}
#'   \item{data.wgt}{Mean weight at length with the same layout.}
#'   \item{data.mat}{Maturity proportions with the same layout.}
#'   \item{parameters}{Full simulation settings, including an 80-year burn-in.}
#'   \item{truth}{Population states and derived quantities from seed 4.}
#'   \item{fit_args}{Shared biological and time-step arguments for run_acl and
#'     run_alscl; len_border contains interior boundaries only.}
#'   \item{fit_config}{Two named lists, acl and alscl, containing initial values
#'     and maps for conditional teaching fits with known biology held fixed.}
#'   \item{provenance}{Source, seed, RNG, time-label and observation-error metadata.}
#' }
#' @details \code{YTF} is a parameter list with 26 elements.
#' \code{YTF_example} uses its standard deviation of the log observation
#' error, 0.1, in place of the 0.2 of the flatfish preset. The annual
#' age-based simulation has independent lognormal observation errors by
#' length bin and time step, and the years are labels for display. The
#' recruitment process of the simulation differs from that of the fitted
#' models, and the structure of ALSCL differs from that of the age-based
#' operating model. The conditional fits show how the functions work; they
#' do not show that the parameters are identifiable and do not reproduce the
#' published study. The bundled survey was simulated with ALSCL 2.0.0. The
#' source script \code{data-raw/YTF_example.R} contains that simulation. It
#' gives the same tables to within floating-point rounding, not bit for bit,
#' when rerun with a later version of ALSCL. Running it as a script keeps the
#' stored tables, \code{truth} and \code{parameters}, prints how a rebuild
#' differs from them and leaves \code{provenance$code_version} at "2.0.0".
#' @source Biological parameters from \code{YTF}; simulated using
#' \code{initialize_params}, \code{sim_cal}, and \code{sim_data}.
#' @references Zhang, F. and Cadigan, N. G. (2022). An age- and
#'   length-structured statistical catch-at-length model for hard-to-age
#'   fisheries stocks. Fish and Fisheries, 23(5), 1121-1135.
#'   \doi{10.1111/faf.12673}
#' @examples
#' data(YTF_example)
#' dim(YTF_example$data.CatL)
#' YTF_example$data.CatL[1:3, 1:4]
#' YTF_example$provenance$seed
#' \donttest{
#' x <- YTF_example
#' inputs <- x[c("data.CatL", "data.wgt", "data.mat")]
#' fit <- run_acl(x, train_times = 2, silent = TRUE)
#' plot_recruitment(fit, se = TRUE)
#' }
"YTF_example"
