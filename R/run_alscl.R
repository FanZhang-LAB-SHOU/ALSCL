#' Fit the ALSCL survey catch-at-length model
#'
#' Fits the age- and length-structured statistical catch-at-length (ALSCL)
#' model of Zhang and Cadigan (2022) to a survey index at length. ALSCL
#' follows the numbers at length and age in each time step. Mortality at
#' length determines survival, and a growth transition matrix moves the
#' survivors between length bins. The fit holds the estimates, their
#' standard errors and the convergence diagnostics, and the other functions of
#' the package take it as input. [run_acl()] fits the age-structured model; its
#' help describes the settings that both functions share.
#'
#' @inheritParams run_acl
#' @param data.CatL The survey index table, a data frame or matrix with the
#'   length-bin labels in its first column, followed by at least two time
#'   columns with numeric labels. Alternatively, an input list such as
#'   [YTF_example], which supplies the other arguments, as for [run_acl()];
#'   the ALSCL settings of a structured input list are in fit_config$alscl.
#' @param M Nonnegative natural mortality rate per time step (for quarterly
#'   time steps, the annual rate divided by 4), in one of three forms that
#'   the `dim` attribute tells apart. One number is one rate for all
#'   lengths, ages and time steps. A matrix with one row per age class
#'   (`nage` rows) and one column per time step, or one column that is used
#'   for every time step, gives M by age and time step. An object with two
#'   dimensions is read as M by age, so M by age that is constant over time
#'   is `matrix(M_at_age, ncol = 1)`. A matrix with one column per time step
#'   may have numeric column names; each must equal the time step of its
#'   column to within one hundredth of a time step, so names written as the
#'   time labels of `data.CatL` (for example 2000.083) and as the time steps
#'   that the fit stores in `year` (2000.08333333333) are both accepted.
#'   If any column name gives a time, all must do so. Rows are read in
#'   order as well: row names that are numbers must be the ages of the model
#'   (rec.age, rec.age + growth_step, ...) in their order, to within one
#'   hundredth of a time step, and the last may end in "+" for a plus group.
#'   If any row name is a number, all must be ages. Duplicates, a wrong
#'   order or an age that is not in the model stop the fit with a message
#'   that names the first row out of place. A numeric vector without
#'   dimensions, with one value per length bin, gives M by length, the same
#'   for all ages and time steps; [lorenzen_M()] computes such a vector. The
#'   names of a vector by length that are numbers or length labels must be
#'   the length labels of `data.CatL` or the bin midpoints, in order. Rows,
#'   columns and elements without names, or with only descriptive names, are
#'   read in their order, so check that order yourself. Any other object is
#'   rejected with the expected dimensions. See "Natural mortality" in
#'   Details.
#' @param structure Optional model structures, the name of a set or a named
#'   list of settings. The default (an empty list) and `"original"` are the
#'   original structure, and `"von_bertalanffy"` sets four settings
#'   together. A list can name a set and add single settings, for example
#'   `list(set = "von_bertalanffy", correlation_range = "symmetric")`.
#'   `"published"` and `"consistent"` are accepted as other names for
#'   `"original"` and `"von_bertalanffy"`. Letter case does not matter in the
#'   names of sets and the values of settings. See "Model structures" in
#'   Details.
#' @param t0_lower Lower limit of the von Bertalanffy parameter t0, in years.
#'   The default 0 is the original parameterization, in which t0 is
#'   positive; a negative value, for example -1, allows a negative t0. See
#'   "Negative t0" in Details.
#' @param algorithm How to calculate the survey likelihood. With `"auto"`,
#'   ALSCL sums numbers over ages before applying growth when M is the
#'   same for all ages within each length bin and time step and
#'   `survey_q_age` is absent. Otherwise it follows each age separately.
#'   Use `"original"` to follow each age separately in every fit. The results
#'   agree to rounding error; the Details of [alscl_speed()] give the source
#'   of the sum over ages.
#' @param len_lower,len_upper Deprecated, and will be removed. The first length
#'   bin has no lower bound, the last has no upper bound and the other bounds
#'   equal len_border, so these arguments cannot change a fit; leave both NULL.
#'   A value that is given must agree with len_border, with -Inf as the first
#'   lower bound and Inf as the last upper bound.
#' @details M and F are rates per time step, and vbk is a rate per year. ALSCL
#'   estimates F at length; F at age (FA) summarizes the survival of a
#'   cohort over a time step. Input lists, the rules for `map`, the starting
#'   values, their bounds and the additional Newton steps work as described in
#'   the Details of [run_acl()]; the sections below give what differs.
#'
#'   ## Estimated and fixed parameters
#'
#'   By default ALSCL fixes log_sigma_log_F and log_t0, which leaves 13
#'   fixed-effect parameters to estimate; release one with
#'   `map = list(log_sigma_log_F = NULL)`. A map given in the call replaces
#'   the stored map as a whole, so for an input list that stores a map,
#'   release the parameter in a copy of that map:
#'   `cfg <- x$fit_config$alscl; cfg$map["log_sigma_log_F"] <- list(NULL); run_alscl(x, map = cfg$map)`.
#'
#'   ## Starting values, bounds and additional Newton steps
#'
#'   Unless supplied, the starting value of Linf is 1.1 times the largest
#'   length-bin midpoint and its bounds are 0.7 and 2 times that midpoint.
#'   Supply `parameters.L$log_Linf` when the bins extend well beyond the
#'   largest fish, because a Linf below 0.7 times the largest midpoint is
#'   otherwise excluded. The default starting values of mean_log_R and
#'   log_init_Z, and the upper bound of log_init_Z for a large M, are also
#'   taken from the data, as the Details of [run_acl()] describe, and not from
#'   [create_parameters()]. A starting value or bound given in `parameters`,
#'   `parameters.L` or `parameters.U` replaces the value taken from the data; a
#'   starting value of log_init_Z given in `parameters` keeps the default upper
#'   bound. [self_test()], [profile_model()] and [retro_model()] give their
#'   refits the bounds of the original fit, and new starting values given to
#'   [refit_model()] do not change the bounds. The other rules are those of
#'   [run_acl()].
#'
#'   ## Convergence diagnostics
#'
#'   The two algorithms use the same model, parameter map, random effects
#'   and standard error calculation. Both retain the full numbers at age
#'   and length for reporting. Changing the order of addition can affect
#'   rounding and the optimizer's path. With `algorithm = "auto"`, an
#'   error during the faster fit, a failed convergence diagnostic or nonfinite
#'   estimates or standard errors in a fit that computes standard errors
#'   trigger one refit with the original algorithm, from the same starting
#'   values. A fit that fails the checks only because a parameter is at an
#'   optimizer bound or at a limit of its natural range, or because a
#'   correlation interval spans both limits, is not refitted when no objective
#'   evaluation returned NaN: both algorithms have the same likelihood and stop
#'   at the same limit. The returned diagnostics describe the final fit. If it
#'   fails, investigate the cause before interpreting the intervals. A refit
#'   never changes the correlation range.
#'
#'   The convergence diagnostics are those of [run_acl()], with two additions. A
#'   `log_t0` below -10 is a parameter at its limit in practice (t0 then
#'   equals `t0_lower`), and an estimated coefficient of variation of the
#'   growth increment (cv_grow) above 0.3 gives a plausibility note, as
#'   cv_len does.
#'
#'   ## Model structures
#'
#'   The original structure implements the model of Zhang and Cadigan
#'   (2022). The settings and their values, with the default first:
#'   \describe{
#'   \item{`growth_increment`}{`"logistic"`: the expected growth increment is
#'     a decreasing logistic function of length, multiplied by `growth_step`.
#'     Zhang and Cadigan (2022) define this function but give neither the
#'     lengths at which the increment is 50% and 95% of its maximum (0.5 Linf
#'     and 0.05 Linf in the code) nor its conversion to a time step shorter
#'     than one year. `"von_bertalanffy"`: the expected increment over one
#'     time step is (1 - exp(-vbk * growth_step)) * s * log(1 +
#'     exp((Linf - L) / s)) with s = 0.01 * Linf. It is within 0.2% of the
#'     von Bertalanffy increment (Linf - L)(1 - exp(-vbk * growth_step)) for
#'     L below 0.95 Linf, stays positive near Linf (0.075 at L = Linf = 60
#'     with vbk = 0.2 and growth_step = 1) and declines towards zero above
#'     it. Linf is the asymptotic length, and fish can grow slightly beyond
#'     it.}
#'   \item{`growth_transition`}{`"midpoint"`: every fish in a length bin
#'     grows from the bin midpoint. `"bin"`: starting lengths are uniform
#'     within the bin and the transition is integrated over the bin, so fish
#'     keep moving to the next bin when the increment per time step is small
#'     relative to the bin width.}
#'   \item{`initial_length`}{`"length_at_age"`: in the first time step every
#'     age has the length-at-age distribution with coefficient of variation
#'     cv_len. `"growth"`: the first age has that distribution, and each older
#'     age is the previous age after survival at init_Z and one growth step.}
#'   \item{`initial_plus_group`}{`"single_cohort"`: the plus group of the
#'     first time step holds one cohort. `"equilibrium"`: it holds the sum of
#'     all older cohorts at total mortality init_Z.}
#'   \item{`correlation_range`}{`"positive"`: the AR(1) correlations of
#'     recruitment and of F lie between 0 and 1, and a correlation rho is
#'     `qlogis(rho)` on the working scale. `"symmetric"`: they lie between
#'     -1 and 1, and rho is `qlogis((rho + 1) / 2)`.}
#'   \item{`initial_deviations`}{`"cumulative"`: the deviations of the log
#'     numbers at age in the first time step accumulate over ages, and
#'     `dev_log_N0` has `nage - 1` entries. `"independent"`: Equation 11 of
#'     Zhang and Cadigan (2022), with `nage` independent deviations; the
#'     recruitment reported for the first time step then includes the
#'     deviation of the first age, and `dev_log_R` keeps its density.}
#'   }
#'   The set `"von_bertalanffy"` selects the first four settings together,
#'   so that the first time step and the growth transition follow one growth
#'   model; `correlation_range` and `initial_deviations` do not belong to
#'   it. Fits with only some of the four can fail when the growth increment
#'   per time step is small relative to the bin width, so a `structure` list
#'   that changes one, two or three of them gives a message that names the
#'   settings left at their original values (unless `silent = TRUE`; once per
#'   call of a function that runs several fits). A list that names the set
#'   and replaces one of its settings, for example
#'   `list(set = "von_bertalanffy", growth_transition = "midpoint")`, gives
#'   no message. `"von_bertalanffy"` is also a value of `growth_increment`,
#'   so `structure = list(growth_increment = "von_bertalanffy")` changes
#'   that one setting. The `structure` element of the fit stores the
#'   settings, and `initial_deviations` only when it is `"independent"`.
#'   [Choose an optional model structure](https://fanzhang-lab-shou.github.io/ALSCL/articles/fitting-controls.html#structure)
#'   explains the settings and how they combine.
#'
#'   With `growth_transition = "midpoint"`, growth stops at the length where
#'   the increment in one time step falls well below half the bin width,
#'   whatever the value of Linf, for example with quarterly time steps and
#'   5 cm bins. The fit stores the result in `growth_check`. When the fitted
#'   transition has a length bin, with a midpoint below 90% of the estimated
#'   Linf, in which fish stay with a probability of at least 0.99 per time
#'   step, the fit reports it in a message (unless `silent = TRUE`) and
#'   `summary()` prints it. Consider a refit with
#'   `structure = "von_bertalanffy"`; the two structures have the same number
#'   of parameters, so their objectives can be compared directly.
#'
#'   ## Negative t0
#'
#'   The model uses t0 = t0_lower + exp(log_t0), and t0 lies below rec.age.
#'   With a negative `t0_lower`, supply a known t0 as
#'   `parameters = list(log_t0 = log(t0 - t0_lower))`. When log_t0 is not
#'   supplied, its default starting value is converted so that t0 keeps its
#'   default value (1/60 year, fixed by default); a supplied log_t0 is read
#'   with the new limit. When `t0_lower` and log_t0 come from different places,
#'   one from the call and the other from the input list or a saved recipe (for
#'   example `run_alscl(YTF_example, t0_lower = -1)`, whose input list stores a
#'   log_t0 chosen for `t0_lower = 0`), the fit gives a message with the t0
#'   that it means (unless `silent = TRUE`). There is no message when both are
#'   stored in the input list, as in [whiting_example], or both are given in
#'   the same call. Reported t0 values are on the natural scale.
#'
#'   ## Natural mortality
#'
#'   With M by age and time step or by length, M replaces the single rate in
#'   survival, in the catch equation and in total mortality (Z) and F at age.
#'   In the plus group, the fish that enter from the age before it and the
#'   fish already in it each have the M of their own age class. F at age
#'   (`FA`) is then Z at age minus the mean of M over lengths, weighted by
#'   the numbers at length of that age, and Z at length (`ZL`) is F at length
#'   plus the mean of M over ages, weighted by the numbers at age of that
#'   length, a summary that no single age experiences
#'   ([Growth transition matrix](https://fanzhang-lab-shou.github.io/ALSCL/articles/model-theory.html#growth)).
#'   The report holds the rates used as `M_LAY` (length by age by time
#'   step). The default starting value of init_Z uses the median of M in the
#'   first time step, and a constant given in another form gives the fit of a
#'   single M up to rounding error. M, `survey_q` and `survey_q_age` are
#'   assumptions; the Details of [run_acl()] say why the fit cannot choose
#'   them.
#' @return A list of class alscl_fit with the elements that [run_acl()]
#'   describes, together with `growth_check`, which reports whether growth
#'   stops below Linf under the midpoint growth transition (stalled, the
#'   length and the probability of staying in that length bin per time
#'   step). `t0_lower` holds the lower limit of t0 used by the fit; fits of
#'   [run_acl()] hold it too, with the value 0.
#'   `algorithm` identifies the calculation used for the returned fit
#'   (`"length"` or `"original"`). `algorithm_fallback` gives the reason
#'   for a retry, or is NULL when no retry was needed.
#' @seealso [summary.alscl_fit()], [diagnose_model()], [extract_parameters()],
#'   [extract_estimates()], [save_assessment()] and [refit_model()] inspect,
#'   save and refit the result.
#' @examples
#' \donttest{
#' # One fishing mortality rate (F) shared by all lengths in each year keeps
#' # this example short. The default, F by length and year, takes several
#' # times longer for these data.
#' x <- YTF_example
#' fit <- run_alscl(x, F_structure = "year", silent = TRUE)
#' fit
#' }
#' @export
run_alscl <- function(data.CatL, data.wgt, data.mat, rec.age, nage, M, sel_L50 = NULL, sel_L95 = NULL,
                      growth_step = NULL, parameters = NULL, parameters.L = NULL, parameters.U = NULL,
                      map = NULL, len_mid = NULL, len_border = NULL, len_lower = NULL, len_upper = NULL,
                      output = FALSE, train_times = 1, ncores = 1, silent = FALSE,
                      zero_action = c("missing", "error"), control = list(), nstarts = ncores,
                      F_structure = c("group_year", "year"), polish = TRUE,
                    structure = list(), start_spread = 0.15, t0_lower = 0,
                    survey_q = NULL, survey_q_age = NULL, algorithm = "auto", framework = NULL) {
  if (is.list(data.CatL) && !is.data.frame(data.CatL))
    return(.acl_fit_bundle(data.CatL, "alscl", match.call(), environment()))
  algorithm <- .acl_algorithm(algorithm)
  framework <- .acl_framework("alscl", framework = framework)
  prepared <- .acl_prepare_data(data.CatL, data.wgt, data.mat, rec.age, nage, M,
    sel_L50, sel_L95, growth_step, len_mid, len_border, len_lower, len_upper, zero_action,
    structure, start_spread, t0_lower, survey_q, survey_q_age)
  result <- .acl_fit("ALSCL", prepared, parameters, parameters.L, parameters.U, map,
           train_times, ncores, silent, output, control, nstarts, F_structure, polish, algorithm,
           framework = framework)
  .acl_attach_recipe(result, model = "alscl",
    args = mget(names(formals(run_alscl)), envir = environment(), inherits = FALSE))
}

.acl_algorithm <- function(algorithm) {
  if (!is.character(algorithm) || length(algorithm) != 1L || is.na(algorithm))
    stop("algorithm must be \"auto\" or \"original\".", call. = FALSE)
  .acl_match_choice(algorithm, c("auto", "original"), "algorithm")
}
