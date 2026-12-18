#' Yellowtail flounder parameter values
#'
#' Biological and survey parameter values of yellowtail flounder on the Grand
#' Bank off Newfoundland, based on empirical data, for setting up
#' simulations. YTF is a parameter list, not a set of survey tables; use
#' \code{YTF_example} for simulated tables ready for fitting.
#' @format A list with 26 elements:
#' \describe{
#'   \item{nyear}{Number of annual time steps with survey data (20).}
#'   \item{nlen}{Number of length bins (23).}
#'   \item{nage}{Number of age classes (15).}
#'   \item{len_mid}{the midpoints of length bins (cm).}
#'   \item{len_border}{all 24 borders of the length bins (cm), the first and
#'     last being -Inf and Inf; [run_acl()] and [run_alscl()] take the 22
#'     interior borders.}
#'   \item{len_lower}{lower bounds of length bins (cm); the first is -Inf.}
#'   \item{len_upper}{upper bounds of length bins (cm); the last is Inf.}
#'   \item{vbk}{von Bertalanffy growth rate parameter k (per year).}
#'   \item{Linf}{asymptotic length parameter (cm).}
#'   \item{t0}{von Bertalanffy age at length zero (years).}
#'   \item{rec.age}{age at recruitment (years).}
#'   \item{init_Z}{initial total mortality rate (per year) that determines the age structure in the initial time step.}
#'   \item{cv_L}{the coefficient of variation of length at age.}
#'   \item{cv_inc}{the coefficient of variation of the growth increment.}
#'   \item{M}{natural mortality rate (per year).}
#'   \item{std_logR}{standard deviation of log recruitment (the innovation standard deviation of the log recruitment deviations; see [initialize_params()]).}
#'   \item{std_logN0}{standard deviation of the deviations of initial log numbers at age.}
#'   \item{std_SN}{standard deviation of the log survey index (observation error).}
#'   \item{a}{parameter a of the length-weight relationship.}
#'   \item{b}{parameter b of the length-weight relationship.}
#'   \item{alpha}{parameter alpha of the Beverton-Holt stock-recruitment
#'     relationship.}
#'   \item{beta}{parameter beta of the Beverton-Holt stock-recruitment
#'     relationship.}
#'   \item{mat_L50}{length (cm) at which 50% of individuals are mature.}
#'   \item{mat_L95}{length (cm) at which 95% of individuals are mature.}
#'   \item{q_surv_L50}{length (cm) at which survey catchability is 50% of its maximum.}
#'   \item{q_surv_L95}{length (cm) at which survey catchability is 95% of its maximum.}
#' }
#' @source Parameter values based on empirical data of yellowtail flounder on
#'   the Grand Bank off Newfoundland.
#' @references Zhang, F. and Cadigan, N. G. (2022). An age- and
#'   length-structured statistical catch-at-length model for hard-to-age
#'   fisheries stocks. Fish and Fisheries, 23(5), 1121-1135.
#'   \doi{10.1111/faf.12673}
YTF <- list(
  nyear = 20,
  nlen = length(seq(6,50,2)),
  nage=15,
  len_mid=seq(6,50,2),
  len_border=c(-Inf,7,9,11,13,15,17,19,21,23,25,27,29,31,33,35,37,39,41,43,45,47,49,Inf),
  len_lower = c(-Inf,7,9,11,13,15,17,19,21,23,25,27,29,31,33,35,37,39,41,43,45,47,49),
  len_upper = c(7,9,11,13,15,17,19,21,23,25,27,29,31,33,35,37,39,41,43,45,47,49,Inf),
  vbk  = 0.2,
  Linf  = 60,
  t0 = 1/60,
  rec.age=1,
  init_Z  = 0.5,
  cv_L = 0.2,
  cv_inc  = 0.2,
  M = 0.2,
  std_logR = 0.3,
  std_logN0 = 0.2,
  std_SN = 0.1,
  a = exp(-12),
  b = 3,
  alpha = 400,
  beta = 10,
  mat_L95  = 40,
  mat_L50  = 35,
  q_surv_L95  = 20,
  q_surv_L50  = 15
)
