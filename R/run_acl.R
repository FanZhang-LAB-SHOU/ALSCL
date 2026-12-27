#' Fit the ACL survey catch-at-length model
#'
#' Fits the age-structured catch-at-length (ACL) model to a survey index at
#' length. ACL follows the numbers at age and converts them to numbers at
#' length with the probability of length given age. The fit holds the
#' estimates, their standard errors and the convergence diagnostics, and the
#' other functions of the package take it as input.
#'
#' @param data.CatL The survey index table, a data frame or matrix with the
#'   length-bin labels in its first column, followed by at least two time
#'   columns with numeric labels. Alternatively, an input list such as
#'   [YTF_example], which supplies the other arguments; see "Input lists"
#'   in Details.
#' @param data.wgt The weight table, weight at length with the same labels,
#'   columns and dimensions as `data.CatL`.
#' @param data.mat The maturity table, the proportion mature at length
#'   between 0 and 1, with the same layout.
#' @param rec.age Recruitment age in years, greater than t0.
#' @param nage Number of age classes including the plus group (at least two).
#' @param M Nonnegative natural mortality rate per time step (for quarterly
#'   time steps, the annual rate divided by 4). One number is one rate for
#'   all ages and time steps. A matrix with one row per age class (`nage`
#'   rows) and one column per time step, or one column that is used for every
#'   time step, gives M by age and time step; M by age that is constant over
#'   time is `matrix(M_at_age, ncol = 1)`. A matrix with one column per time
#'   step may have numeric column names; each must equal the time step of
#'   its column to within one hundredth of a time step, so names written as
#'   the time labels of `data.CatL` (for example 2000.083) and as the time
#'   steps that the fit stores in `year` (2000.08333333333) are both
#'   accepted. If any column name gives a time, all must do so. Rows are
#'   read in order as well: row names that are numbers must be the ages of
#'   the model (rec.age, rec.age + growth_step, ...) in their order, to
#'   within one hundredth of a time step, and the last may end in "+" for a
#'   plus group. If any row name is a number, all must be ages. Duplicates,
#'   a wrong order or an age that is not in the model stop the fit with a
#'   message that names the first row out of place. Rows and columns without
#'   names, or with only descriptive names, are read in their order, so
#'   check that order yourself.
#'   A vector without dimensions is read as M by length, which
#'   only [run_alscl()] accepts, because ACL assigns lengths from the
#'   length-at-age distribution in every time step. See "Natural mortality
#'   and survey catchability" in Details.
#' @param sel_L50,sel_L95 Lengths at 50 and 95 percent survey catchability,
#'   which define a logistic survey catchability curve with a maximum of 1.
#'   Leave both as NULL when `survey_q` is supplied.
#' @param parameters Named list of starting values of the fixed-effect
#'   parameters, on the working scale (log or logit), for example
#'   `list(log_Linf = log(65))`. Parameters left out, and all of them with
#'   NULL, take the default starting values; see "Starting values, bounds and
#'   additional Newton steps" in Details.
#' @param parameters.L,parameters.U Named lists of lower and upper bounds on
#'   the working scale. They apply to the parameters that `map` leaves
#'   free; NULL uses the default bounds.
#' @param map Named list of TMB map factors. `factor(NA)` fixes a parameter
#'   at its starting value, and a named NULL releases a parameter that the
#'   model fixes by default. Default fixes that the list does not name stay
#'   in force; NULL or `list()` gives the default fixes. See "Estimated and
#'   fixed parameters" in Details.
#' @param len_mid Numeric vector with one increasing midpoint per length bin.
#'   NULL reads the midpoints from the length labels.
#' @param len_border Numeric vector of the interior borders of the length
#'   bins, one fewer than the number of bins. NULL reads them from interval
#'   labels such as "20-25", or puts them halfway between labels that are
#'   single numbers.
#' @param output Logical. TRUE saves diagnostic tables and plots in the
#'   folder output/ of the working directory.
#' @param train_times Positive integer. Number of optimizer passes from each
#'   set of starting values.
#' @param ncores Positive integer. Maximum number of socket workers that fit
#'   from different sets of starting values at the same time; at most `nstarts`
#'   are used. One set runs in one worker.
#' @param nstarts Positive integer. Number of sets of starting values, with one
#'   optimization run from each; the default is `ncores`, so set it when you
#'   compare worker counts at equal work. The first set holds the supplied
#'   values, and the later sets add deterministic perturbations (see
#'   `start_spread`) to the estimated parameters only, the same in sequential
#'   and parallel fits.
#' @param silent Logical. TRUE suppresses the progress messages of the fit.
#'   It does not suppress the output of the C++ compiler, which appears when
#'   a model is compiled: at the first fit, and again after an update of R,
#'   TMB, RcppEigen or the model code (see "Compiled models" in the Details of
#'   [alscl_speed()]).
#' @param growth_step Time between consecutive ages in years, for example
#'   0.25 for quarterly time steps. NULL uses rec.age when it is below one,
#'   and one otherwise. The time-column labels must lie on the regular grid
#'   that starts at the first label and has this spacing. A label within one
#'   hundredth of a time step of the grid is accepted and read as the grid
#'   value, so monthly labels (growth_step = 1/12) need three or more
#'   decimals, for example 2000.083; the fit stores the grid values in
#'   `year`. Keep time steps without survey data as columns of NA in
#'   `data.CatL`, with weights and maturity given for every time step.
#' @param zero_action `"missing"` (default) treats zero observations as
#'   missing; `"error"` stops at them. NA is always missing, and negative or
#'   infinite values are an error. Letter case does not matter.
#' @param control A named list of `nlminb()` control settings, for example
#'   `list(iter.max = 3000)`. The package changes two defaults of
#'   `nlminb()`: `iter.max = 2000` and `eval.max = 10000` (150 and 200 in
#'   `nlminb()`). The other settings keep the `nlminb()` defaults, and a NULL
#'   entry, for example `list(eval.max = NULL)`, restores the `nlminb()`
#'   default of that setting.
#' @param F_structure Structure of fishing mortality (F). `"group_year"`
#'   (default) has F by age (ACL) or length bin (ALSCL) and time step, with
#'   AR(1) deviations over both. `"year"` has one F per time step, shared by
#'   all ages or lengths, with AR(1) deviations over time steps; the unused
#'   correlation across ages or lengths is fixed and left out of the reports,
#'   and the other default fixes still apply. With quarterly time steps the
#'   shared F is one value per quarter. Letter case does not matter.
#' @param polish Logical. TRUE (default) takes up to five additional Newton
#'   steps after `nlminb()` in the selected fit, and up to five more when the
#'   maximum absolute gradient is still 0.001 or more because a step could not
#'   be accepted or the five were used. A step is kept only when the Hessian is
#'   positive definite, the parameters stay within their bounds, the maximum
#'   absolute gradient decreases and the objective does not rise by more than
#'   1 x 10^-8, or, in the further five steps, by more than its working
#'   precision. FALSE skips them. The Details of [run_acl()] list all
#'   conditions under "Starting values, bounds and additional Newton steps".
#' @param structure Optional model structures, the name of a set or a named
#'   list of settings. The default (an empty list) and `"original"` are the
#'   original structure, and `"von_bertalanffy"` is the other set. A list can
#'   name a set and add single settings, for example
#'   `list(set = "von_bertalanffy", correlation_range = "symmetric")`.
#'   `"published"` and `"consistent"` are accepted as other names for
#'   `"original"` and `"von_bertalanffy"`. Letter case does not matter in the
#'   names of sets and the values of settings. See "Model structures" in
#'   Details.
#' @param start_spread Positive number. Standard deviation of the normal
#'   deviates added to the starting values of the second and later sets, on the
#'   working scale (mostly logarithms); default 0.15. See "Starting values,
#'   bounds and additional Newton steps" in Details for when to use a larger
#'   value.
#' @param survey_q Optional survey catchability at length, a fixed input
#'   used in place of the logistic curve of `sel_L50` and `sel_L95`. A
#'   numeric vector has one positive value per length bin; a matrix with one
#'   row per length bin and one column per time step gives catchability by
#'   length and time step, for example after a change of survey gear, and a
#'   matrix with one column is read as the vector. A matrix by time step may
#'   have numeric column names; each must equal the time step of its column
#'   to within one hundredth of a time step, as for `M`. If any column
#'   name gives a time, all must do so. Row names of a matrix, or names of
#'   a vector, that are numbers or length labels must be the length labels
#'   of `data.CatL` or the bin midpoints, in their order.
#'   [survey_catchability()] computes logistic and dome-shaped curves.
#'   Supplying `survey_q` together with `sel_L50` or `sel_L95` is an error;
#'   when an input list or a stored fit holds these two, add
#'   `sel_L50 = NULL, sel_L95 = NULL` to the call.
#' @param survey_q_age Optional survey selectivity at age, a fixed input with
#'   one value per age class; NULL (default) is 1 for every age. The values
#'   multiply survey catchability at length, may be any positive number and are
#'   not rescaled to a maximum of one. Each value multiplies the numbers at its
#'   age before they are summed over ages into the expected survey index at
#'   length
#'   ([Survey observations](https://fanzhang-lab-shou.github.io/ALSCL/articles/model-theory.html#survey)).
#'   When `parameters` holds no starting value of mean_log_R, the default
#'   starting value of mean_log_R is raised by `-log(survey_q_age[1])`, because
#'   the survey then sees only that fraction of the recruits; the fit gives a
#'   message with this change unless `silent = TRUE`. Names that are numbers
#'   must be the ages of the model in their order.
#' @param bounds `"default"` or `"wide"`. `"default"` uses the default
#'   bounds of [create_parameters()]. `"wide"` gives ACL the wider bounds
#'   that ALSCL has for five parameters, which [create_parameters()] lists.
#'   Entries of `parameters.L` and `parameters.U` replace these bounds. When an
#'   ACL fit stops at one of the default upper bounds, `diagnostics$advice` and
#'   the message of the fit name this argument. Letter case does not matter.
#' @param framework Automatic-differentiation library that TMB compiles the
#'   model with for this fit: `"auto"`, `"CppAD"` or `"TMBad"`. NULL (default)
#'   follows the setting of the session, which is `"auto"` unless
#'   [alscl_speed()] changed it. `"auto"` is CppAD for ACL and TMBad for ALSCL.
#'   The argument does not change the setting of the session. ACL fits were
#'   1.4-1.6 times faster with TMBad on an Apple M2 Pro. On most computers
#'   without an Apple processor they took longer when we timed version 2.6.0.
#'   The first fit with a library compiles the model with it, and
#'   [refit_model()] keeps the library of a fit. The help of [alscl_speed()]
#'   says how closely the results of the two libraries agree. Letter case does
#'   not matter.
#' @details M and F are rates per time step, and vbk is a rate per year. The
#'   first and last length bins take in the tails of the length
#'   distribution. The first fit compiles the model, and later sessions use
#'   the compiled model again; see the Details of [alscl_speed()].
#'   [Choose the fitting settings](https://fanzhang-lab-shou.github.io/ALSCL/articles/fitting-controls.html)
#'   explains the settings.
#'
#'   ## Input lists
#'
#'   `run_acl(x)` also takes an input list, either a named list of fitting
#'   arguments or a structured input list such as [YTF_example] with data.CatL,
#'   data.wgt and data.mat, the shared settings in fit_args and optional ACL
#'   settings in fit_config$acl. Each source replaces the one before in this
#'   order: the tables, fit_args, fit_config$acl, the arguments of the call.
#'   A `parameters`, `map` or `control` given in the call replaces the whole
#'   stored list, also when it is NULL, and the fit names the stored
#'   starting values that such a `parameters` list leaves out (unless
#'   `silent = TRUE`). Other elements of a structured input list, such as
#'   simulation parameters and true values, are not fitting settings.
#'
#'   ## Estimated and fixed parameters
#'
#'   Every fixed-effect parameter is estimated unless `map` fixes it. By default
#'   ACL fixes log_std_log_F, logit_log_F_y, logit_log_F_a and t0, which
#'   leaves 10 fixed-effect parameters to estimate. To release one, pass
#'   `map = list(log_std_log_F = NULL)`. In a stored map, write the release
#'   as `map["name"] <- list(NULL)`, because `map$name <- NULL` deletes the
#'   entry and the default fix then applies again. A map given in the call
#'   replaces the stored map as a whole, so for an input list that stores
#'   a map, release the parameter in a copy of that map:
#'   `cfg <- x$fit_config$acl; cfg$map["log_std_log_F"] <- list(NULL); run_acl(x, map = cfg$map)`.
#'   M, survey catchability,
#'   weights, maturity and the age and length-bin settings are inputs. The
#'   recruitment deviations, the fishing mortality deviations and the initial
#'   log-number-at-age deviations are random effects and are not in `opt$par`.
#'
#'   A map that fixes or ties entries of dev_log_R, dev_log_F or dev_log_N0
#'   is accepted only when the standard deviation and the correlations of
#'   that process are fixed too, because the process densities are evaluated
#'   on the complete arrays; otherwise the estimates would be biased, and the
#'   fit stops. A tied value then has a smaller prior standard deviation
#'   than the stated one, the objective cannot be compared (for example by
#'   AIC) with fits that use another map for these deviations, and
#'   `restricted_random` in the fit names the arrays concerned. For one F
#'   per time step, use `F_structure = "year"`.
#'
#'   ## Starting values, bounds and additional Newton steps
#'
#'   An optimization from one set of starting values can stop at a local
#'   optimum that passes every convergence diagnostic, so a fit from one set
#'   (the default) gives a message unless `silent = TRUE`. For results that
#'   will be reported, use at least three sets of starting values with a wider
#'   spread, for example `nstarts = 3, start_spread = 0.5`, and compare the
#'   runs in `start_diagnostics` and `start_summary`
#'   ([Control the optimizer](https://fanzhang-lab-shou.github.io/ALSCL/articles/fitting-controls.html#optimizer)).
#'
#'   Starting values outside their bounds are moved to the nearest bound,
#'   with a warning for a supplied starting value and a message for a default
#'   one; `clamped_starts` lists them.
#'
#'   The default starting values of mean_log_R and log_init_Z, and in some
#'   cases that of Linf, are taken from the data, not from
#'   [create_parameters()]. The starting value of mean_log_R is the log of the
#'   mean, over the time steps with a positive total, of the survey index
#'   summed over length bins, raised by `-log(survey_q_age[1])` when
#'   `survey_q_age` is given. The starting value of log_init_Z is
#'   `log(M + 0.3)`, where M is the natural mortality rate per time step (the
#'   median of M in the first time step when M is not one number); when this
#'   value reaches the upper bound of log_init_Z, that bound is raised to
#'   `log(2 * (M + 0.3))`. The default starting value (60) and bounds (10 to
#'   100) of Linf suit the yellowtail flounder example. When the upper bound is
#'   below 1.2 times the largest length-bin midpoint, or the starting value is
#'   outside 0.7 to 2 times that midpoint, the starting value becomes 1.1 times
#'   the midpoint of the length bin at which the survey index, summed over time
#'   steps and accumulated over length bins, reaches 99 percent of its total;
#'   the lower bound becomes 0.5 times that midpoint when this is below the
#'   default, and the upper bound 2 times the largest midpoint
#'   ([Set starting values and bounds](https://fanzhang-lab-shou.github.io/ALSCL/articles/fitting-controls.html#starts)).
#'   A starting value or bound given in `parameters`, `parameters.L` or
#'   `parameters.U` replaces the value taken from the data, so the complete
#'   lists of [create_parameters()] replace all of them; give only the entries
#'   that you change. Because these rules read the starting values, one given
#'   in `parameters` can change the bounds: a starting value of Linf outside
#'   0.7 to 2 times the largest midpoint sets the bounds of Linf from the data,
#'   and a starting value of log_init_Z keeps the default upper bound.
#'   [self_test()], [profile_model()] and [retro_model()] give their refits the
#'   bounds of the original fit (for [retro_model()], the full model, the fit
#'   to all time steps), and new starting values given to [refit_model()] do
#'   not change the bounds.
#'
#'   With `polish = TRUE` the selected fit takes up to five additional Newton
#'   steps after `nlminb()`. A step is kept only when the Hessian is positive
#'   definite, the parameters stay within their bounds, the maximum absolute
#'   gradient decreases and the objective rises by at most 1 x 10^-8
#'   (roundoff). A Newton step that fails one of the last three conditions is
#'   halved, up to 15 times, until it meets them; when none of the halved steps
#'   meets them, the step cannot be accepted. The steps stop at a step that
#'   cannot be accepted, when the Hessian is not positive definite, when a
#'   parameter lies within 1 x 10^-7 of a bound, or when the maximum absolute
#'   gradient falls below 1 x 10^-6, the gradient tolerance of these steps.
#'   When this first pass ends at a step that cannot be accepted or after five
#'   steps, and the maximum absolute gradient is still 0.001 or more, a second
#'   pass of up to five steps keeps the other conditions and allows the
#'   objective to rise by at most its working precision,
#'   `sqrt(.Machine$double.eps)` times the larger of 1 and the absolute
#'   objective. The steps can change estimates at numerical precision and leave
#'   the raw optimizer codes as they were; `optimizer_history` and `refinement`
#'   record them, and
#'   [Speed settings](https://fanzhang-lab-shou.github.io/ALSCL/articles/speed.html)
#'   says how their Hessian is computed.
#'
#'   ## Convergence diagnostics
#'
#'   The convergence diagnostics use the gradient, the Hessian, the covariance
#'   matrix and the bounds, not the raw optimizer code, which is reported
#'   separately (`convergence_code`). Their verdict,
#'   `diagnostics$numerical_ok`, requires a maximum absolute gradient below
#'   0.001, positive-definite Hessian and covariance matrices, no parameter
#'   at an optimizer bound or at a natural-scale boundary and no parameter
#'   at its limit in practice, so a fit whose additional Newton steps reach a
#'   small gradient passes with a nonzero code. `diagnostics$notes` then gives
#'   the code and the message of `nlminb()`; for a fit that fails the checks
#'   they are the first entry of `diagnostics$issues`. A parameter at its limit
#'   in practice is the logarithm of a standard deviation or of a coefficient
#'   of variation (cv_len, and cv_grow of ALSCL) below -9 (a variance of zero)
#'   or a logit correlation with an absolute value above 15.
#'   `diagnostics$limit_parameters` lists such parameters and
#'   `diagnostics$advice` says what to do. `diagnostics$plausibility` holds
#'   notes that do not change the verdict, with the thresholds in
#'   `diagnostics$check_thresholds`.
#'   [Judge whether a fit can be used](https://fanzhang-lab-shou.github.io/ALSCL/articles/diagnostics.html#limits)
#'   explains each check and note.
#'
#'   A fit also fails if the 95 percent Wald interval for an estimated
#'   correlation covers both -15 and 15 on the logit scale. For an interior
#'   estimate this is recorded in `diagnostics$wide_correlation_intervals`,
#'   separately from estimates within 0.0001 of a natural-scale boundary.
#'   In either case, [extract_parameters()] and `summary()` omit that
#'   correlation's standard error and interval. If a correlation is near
#'   zero and negative values are plausible, consider refitting with
#'   `structure = list(correlation_range = "symmetric")`. This changes the
#'   range of every correlation, including the interpretation of supplied
#'   values, so check the starting values and fixed correlations first.
#'
#'   ## Model structures
#'
#'   The original structure implements the model of Zhang and Cadigan
#'   (2022). ACL has three settings, each with its default first:
#'   `initial_plus_group` (`"single_cohort"` or `"equilibrium"`),
#'   `correlation_range` (`"positive"` or `"symmetric"`) and
#'   `initial_deviations` (`"cumulative"` or `"independent"`). For ACL, the
#'   set `"von_bertalanffy"` is `initial_plus_group = "equilibrium"`. A
#'   correlation rho is `qlogis(rho)` on the working scale under
#'   `correlation_range = "positive"` and `qlogis((rho + 1) / 2)` under
#'   `"symmetric"`. Under `initial_deviations = "independent"`, `dev_log_N0`
#'   has `nage` entries in place of `nage - 1`, and the recruitment of the
#'   first time step includes the deviation of the first age. The
#'   `structure` element of the fit stores the settings, and
#'   `initial_deviations` only when it is `"independent"`.
#'   [Choose an optional model structure](https://fanzhang-lab-shou.github.io/ALSCL/articles/fitting-controls.html#structure)
#'   describes each setting.
#'
#'   ## Natural mortality and survey catchability
#'
#'   With M by age and time step, total mortality at age is F plus the M of
#'   that age and time step, in survival and in the catch equation, and the
#'   default starting value of init_Z uses the median of M in the first time
#'   step. A constant given as a matrix, `survey_q` equal to the logistic
#'   curve, a `survey_q` matrix with equal columns or `survey_q_age` of ones
#'   gives the fit of the default inputs up to rounding error.
#'
#'   M, `survey_q` and `survey_q_age` are assumptions that the survey index
#'   cannot check, because it informs total mortality but not its split into
#'   fishing and natural mortality. The objective of a fit is not a basis for
#'   choosing them
#'   ([Natural mortality and survey catchability in other forms](https://fanzhang-lab-shou.github.io/ALSCL/articles/data-preparation.html#mortality-catchability)).
#' @return A list of class alscl_fit. Its main elements are report (the
#'   fitted quantities), est_std (estimates and standard errors), opt (the
#'   optimizer result), obj (the TMB object), vcov, pdHess, gradient,
#'   max_abs_gradient (also final_outer_mgc), convergence_code, bound_hit,
#'   diagnostics (the convergence diagnostics), year, age, the length-bin
#'   metadata, growth_step, elapsed and framework (the automatic-differentiation
#'   library of the fit). start_diagnostics holds for the run
#'   from each set of starting values the process ID, the Unix start and end
#'   times, the elapsed and CPU seconds, the objective and the convergence
#'   code; workers holds the number of workers and nstarts the number of sets
#'   of starting values. The run with the lowest finite objective is selected.
#'   nan_evaluations is the number of points, over all runs, at which the
#'   objective function was NA or NaN; at each of them `nlminb()` warns "NA/NaN
#'   function evaluation", treats the objective as infinite and tries a shorter
#'   step. These warnings are not shown; the message of a fit that fails the
#'   convergence diagnostics, and the error when the optimization fails from
#'   every set of starting values, give their number. sd_info records how the
#'   standard errors were computed (the method, the cores, the elapsed seconds
#'   and a note; see [alscl_speed()]), hessian_info the memory in GB that the
#'   Hessian of the random effects was expected to need (NA with CppAD), the
#'   limit and whether the compressed form was used (see "Memory of a fit" in
#'   [alscl_speed()]), and recipe the inputs and software settings that
#'   [refit_model()] uses. obj can be evaluated in the same
#'   session and describes the fitted state; refit a result read from a file
#'   before you use obj.
#' @seealso [summary.alscl_fit()], [diagnose_model()], [extract_parameters()],
#'   [extract_estimates()], [save_assessment()] and [refit_model()] inspect,
#'   save and refit the result.
#' @examples
#' \donttest{
#' x <- YTF_example
#' fit <- run_acl(x, silent = TRUE)
#' fit
#'
#' # Two sets of starting values; compare their objectives
#' fit <- run_acl(x, nstarts = 2, silent = TRUE)
#' fit$start_diagnostics[, c("start_id", "objective", "convergence")]
#'
#' # Use the library TMBad for this fit only
#' fit <- run_acl(x, framework = "TMBad", silent = TRUE)
#' fit$framework
#' }
#' @export
run_acl <- function(data.CatL, data.wgt, data.mat, rec.age, nage, M, sel_L50 = NULL, sel_L95 = NULL,
                    parameters = NULL, parameters.L = NULL, parameters.U = NULL,
                    map = NULL, len_mid = NULL, len_border = NULL, output = FALSE,
                    train_times = 1, ncores = 1, silent = FALSE, growth_step = NULL,
                    zero_action = c("missing", "error"), control = list(), nstarts = ncores,
                      F_structure = c("group_year", "year"), polish = TRUE,
                    structure = list(), start_spread = 0.15,
                    survey_q = NULL, survey_q_age = NULL, bounds = c("default", "wide"),
                    framework = NULL) {
  if (is.list(data.CatL) && !is.data.frame(data.CatL))
    return(.acl_fit_bundle(data.CatL, "acl", match.call(), environment()))
  framework <- .acl_framework("acl", framework = framework)
  prepared <- .acl_prepare_data(data.CatL, data.wgt, data.mat, rec.age, nage, M,
    sel_L50, sel_L95, growth_step, len_mid, len_border, zero_action = zero_action,
    structure = structure, start_spread = start_spread,
    survey_q = survey_q, survey_q_age = survey_q_age, bounds = bounds)
  result <- .acl_fit("ACL", prepared, parameters, parameters.L, parameters.U, map,
           train_times, ncores, silent, output, control, nstarts, F_structure, polish,
           framework = framework)
  .acl_attach_recipe(result, model = "acl",
    args = mget(names(formals(run_acl)), envir = environment(), inherits = FALSE))
}
