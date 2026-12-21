# Forms of the natural mortality rate (M) and of survey catchability that
# run_acl() and run_alscl() accept, and their expansion to the data entries of
# the model templates.
#
# M has three forms:
#   "scalar"    a single number, the constant rate of the original structure;
#   "age_time"  a matrix with one row per age class and one column per time
#               step, or one column that is used for every time step;
#   "length"    a numeric vector with one value per length bin (ALSCL only).
# The `dim` attribute alone separates the last two forms: an object with two
# dimensions is M by age, also when it has one column, and a numeric vector
# without dimensions is M by length. A one-column matrix with as many rows as
# there are length bins is therefore still M by age.

.acl_M_forms_text <- function(nage, nlength, ntime)
  paste0("a single number; a numeric matrix with ", nage, " rows (one per age class) and ", ntime,
         " columns (one per time step) or one column; or a numeric vector with ", nlength,
         " values (one per length bin, ALSCL only)")

# Validate M against the dimensions of the data. Returns the form and M in a
# standard shape: the number, an age-by-time matrix, or the vector by length.
# `time` and `step` (the time steps of the data and the time step) check the
# column names of a matrix by time step (.acl_check_time_names()); `ages`,
# and `labels` and `mids` (the length labels and midpoints), check the row
# names of a matrix by age and the names of a vector by length
# (.acl_check_row_names()).
.acl_M_input <- function(M, nage, nlength, ntime, time = NULL, step = NULL, ages = NULL,
                         labels = NULL, mids = NULL) {
  if (is.data.frame(M) || !is.numeric(M) || length(dim(M)) > 2L)
    stop("M must be one of: ", .acl_M_forms_text(nage, nlength, ntime), ". It is ",
         if (is.data.frame(M)) "a data frame (convert it with as.matrix())" else
           if (is.numeric(M)) paste0("an array with ", length(dim(M)), " dimensions") else
             paste0("of class ", class(M)[1L]), ".", call. = FALSE)
  if (length(M) == 1L) return(list(form = "scalar", M = .acl_scalar(M, "M", 0)))
  if (length(dim(M)) == 2L) {
    if (nrow(M) != nage || !ncol(M) %in% c(1L, ntime))
      stop("M is a matrix with ", nrow(M), " rows and ", ncol(M), " columns. A matrix is read as the natural ",
           "mortality rate by age and time step and must have ", nage, " rows (one per age class) and ",
           ntime, " columns (one per time step) or one column.",
           if (nrow(M) == ntime && ncol(M) == nage) " Rows are age classes, so transpose it with t()." else "",
           call. = FALSE)
    .acl_check_time_names(M, time, "M", step)
    if (!is.null(ages)) .acl_check_row_names(M, "M", ages = ages, step = step)
    value <- matrix(as.numeric(M), nage, ntime)
    form <- "age_time"
  } else {
    if (length(M) != nlength)
      stop("M is a numeric vector with ", length(M), " values. A vector is read as the natural mortality ",
           "rate by length and must have ", nlength, " values (one per length bin). For the rate by age, ",
           "supply a matrix with ", nage, " rows and one column, for example matrix(M, ncol = 1).",
           call. = FALSE)
    if (!is.null(labels)) .acl_check_row_names(M, "M", labels = labels, mids = mids)
    value <- as.numeric(M)
    form <- "length"
  }
  if (any(!is.finite(value)) || any(value < 0))
    stop("M must contain finite, nonnegative values only.", call. = FALSE)
  list(form = form, M = value)
}

# One number that stands for a non-scalar M where the fitting setup needs one:
# the default start of init_Z. The median of the first time step is used.
.acl_M_summary <- function(input) {
  switch(input$form, scalar = input$M, age_time = stats::median(input$M[, 1L]),
         length = stats::median(input$M))
}

# Data entries of the templates for a non-scalar M. ACL takes M by age and
# time step (M_AY, A x Y). ALSCL takes M by length, age and time step (M_LAY,
# L x A x Y), to which both non-scalar forms are expanded.
.acl_M_data <- function(input, model, nlength, nage, ntime) {
  if (is.null(input) || input$form == "scalar") return(list())
  if (model == "ACL") {
    if (input$form == "length")
      stop("M is a numeric vector, which is read as the natural mortality rate by length. ACL does not accept ",
           "this form, because it follows numbers at age only and assigns lengths from the length-at-age distribution ",
           "in every time step. Fish therefore do not keep their length, and a rate by length cannot be applied to them. ",
           "Use run_alscl(), or supply the rate by age as a matrix with ", nage,
           " rows and one column, for example matrix(M_at_age, ncol = 1).", call. = FALSE)
    return(list(M_AY = input$M))
  }
  M_LAY <- if (input$form == "length") array(input$M, c(nlength, nage, ntime)) else
    aperm(array(input$M, c(nage, ntime, nlength)), c(3L, 1L, 2L))
  list(M_LAY = M_LAY)
}

# Keep the first `kept` time steps of an input when the data are cut to them
# (retrospective peels and hindcast training windows). The input is M or
# survey_q. Only a matrix with one column per time step of the complete data
# is cut; other forms do not depend on time. A matrix of another width is
# returned unchanged, so that the fit reports its dimensions.
.acl_truncate_time <- function(x, periods, kept) {
  if (is.numeric(x) && length(dim(x)) == 2L && ncol(x) > 1L && ncol(x) == periods && kept < periods)
    return(x[, seq_len(kept), drop = FALSE])
  x
}

# Values of M or survey_q for the `horizon` time steps after `origin`, for a
# matrix with one column per time step of the complete data. NULL for the
# forms that do not depend on time, for which the fitted input applies.
.acl_future_time <- function(x, periods, origin, horizon) {
  if (is.numeric(x) && length(dim(x)) == 2L && ncol(x) > 1L && ncol(x) == periods)
    return(unname(x[, origin + seq_len(horizon), drop = FALSE]))
  NULL
}

# Column names of an input by time step (M or survey_q) that are numbers
# must be the time steps of the data, in their order. With the time step
# `step`, a name matches when it lies within one hundredth of a time step of
# its time step, the tolerance of .acl_time_grid(), so that names written as
# the time labels (2000.083) and as the time steps of a fit
# (2000.08333333333) both match; without `step`, to a relative 1e-8. The
# message prints the time step with 15 significant digits, a name that
# matches. If any name gives a time, check every column. A matrix with
# only descriptive names still uses column order.
.acl_check_time_names <- function(x, time, name, step = NULL) {
  labels <- colnames(x)
  if (ncol(x) < 2L || is.null(labels) || is.null(time)) return(invisible(NULL))
  supplied <- suppressWarnings(as.numeric(sub("^X", "", labels)))
  if (!any(is.finite(supplied))) return(invisible(NULL))
  tolerance <- if (is.null(step)) 1e-8 * pmax(1, abs(time)) else 0.01 * step
  differs <- which(!is.finite(supplied) | abs(supplied - time) > tolerance)
  if (length(differs))
    stop("The column names of ", name, " do not match the time steps of data.CatL: column ", differs[1L],
         " is named ", labels[differs[1L]], " and the time step is ", format(time[differs[1L]], digits = 15),
         ". Order the columns of ", name, " as the time columns of data.CatL and name each column by its time step",
         if (is.null(step)) "" else ", to within one hundredth of a time step,", " or remove its column names.",
         call. = FALSE)
  invisible(NULL)
}

# Row names of an input by age or by length, or the names of a vector by age
# or by length, must name the age classes or the length bins of the model in
# their order. The models apply the rows by position, so a matrix whose rows
# were reordered together with their names would otherwise change the fit
# without a message. Without names, or with descriptive names (no name is a
# number, an age or a length label), the rows are read in order, as before.
#
# By age (`ages`, the ages of the model, and `step`, the time step): a name
# that is a number is an age; the last name may end in "+" (a plus group).
# If any name is an age, every name must equal the age of its row, to within
# one hundredth of a time step (as for the time steps of the columns).
# By length (`labels`, the length labels of data.CatL, and `mids`, the
# midpoints of the bins): each name must equal the label or the midpoint of
# its row, or the label as a number. The message names the first row whose
# name differs, and why: the name repeats another row, belongs to another
# row (wrong order), or names no age class or length bin of the model.
.acl_check_row_names <- function(x, name, ages = NULL, step = NULL, labels = NULL, mids = NULL) {
  by_row <- length(dim(x)) == 2L
  given <- if (by_row) rownames(x) else names(x)
  if (is.null(given)) return(invisible(NULL))
  given <- trimws(given)
  given[is.na(given)] <- ""
  n <- length(given)
  number <- function(v) suppressWarnings(as.numeric(v))
  if (!is.null(ages)) {
    value <- number(c(given[-n], sub("\\+$", "", given[n])))
    if (!any(is.finite(value))) return(invisible(NULL))
    tolerance <- if (is.null(step)) 1e-8 * pmax(1, abs(ages)) else rep(0.01 * step, n)
    same <- function(i, k) is.finite(value[i]) && abs(value[i] - ages[k]) <= tolerance[k]
    expected <- .acl_sentence_number(ages, 6L)
    what <- "age class"
    group <- "the age classes of the model"
  } else {
    labels <- trimws(as.character(labels))
    value <- number(given)
    label_value <- number(labels)
    # A vector of intervals can differ from *every* label, for example
    # after a change of bin widths or a spreadsheet's change of dashes.
    # Such names still specify bins. Compare the same interval spelling
    # across the dash and whitespace variants accepted by .acl_length_bins().
    bin_name <- function(x) {
      numeric_bin <- grepl(.acl_length_interval_pattern, x, perl = TRUE) |
        grepl(paste0("^[<>]\\s*", .acl_length_number_pattern, "$"), x, perl = TRUE)
      if (any(numeric_bin))
        x[numeric_bin] <- gsub("\\s+", "", gsub("[\u2013\u2212]", "-", x[numeric_bin]), perl = TRUE)
      list(key = x, specified = any(numeric_bin))
    }
    input_bins <- bin_name(given)
    if (!input_bins$specified && !any(is.finite(value)) && !any(given %in% labels)) return(invisible(NULL))
    data_bins <- bin_name(labels)
    tolerance <- 1e-8 * pmax(1, abs(mids))
    same <- function(i, k) input_bins$key[i] == data_bins$key[k] || (is.finite(value[i]) &&
      (abs(value[i] - mids[k]) <= tolerance[k] ||
         (is.finite(label_value[k]) && abs(value[i] - label_value[k]) <= tolerance[k])))
    expected <- labels
    what <- "length bin"
    group <- "the length bins of data.CatL"
  }
  wrong <- which(!vapply(seq_len(n), function(i) same(i, i), logical(1)))
  if (!length(wrong)) return(invisible(NULL))
  i <- wrong[1L]
  unit <- if (by_row) "row" else "element"
  repeated <- setdiff(which(given == given[i] |
    (is.finite(value) & is.finite(value[i]) & value == value[i])), i)
  belongs <- which(vapply(seq_len(n), function(k) same(i, k), logical(1)))
  reason <- if (length(repeated)) paste0("as is ", unit, " ", repeated[1L]) else
    if (length(belongs)) paste0("the ", what, " of ", unit, " ", belongs[1L]) else
      paste0("which is not ", if (is.null(ages)) "a " else "an ", what, " of the model")
  listing <- if (n > 4L) paste0(paste(expected[1:2], collapse = ", "), ", ..., ", expected[n]) else
    .acl_word_list(expected)
  names_of <- if (by_row) "row names" else "names"
  stop("The ", names_of, " of ", name, " do not match ", group, ": ", unit, " ", i, " is named \"",
       given[i], "\", ", reason, ", but the model reads ", unit, " ", i, " as the ", what, " ",
       expected[i], ". Order the ", unit, "s as ", group, " (", listing, ") and name each ", unit,
       " by its ", if (is.null(ages)) "length label or midpoint" else "age", ", or remove the ",
       names_of, " to read the ", unit, "s in their order.", call. = FALSE)
}

# Survey catchability at length supplied directly (survey_q), in place of the
# logistic curve from sel_L50 and sel_L95. A numeric vector, or a matrix with
# one column, is survey catchability at length for every time step (form
# "length"). A matrix with one column per time step is survey catchability by
# length and time step (form "length_time"). `time` and `step` check the
# column names of a matrix by time step, and `labels` and `mids` the row
# names of a matrix or the names of a vector, as for M.
.acl_survey_q <- function(survey_q, nlength, ntime, time = NULL, step = NULL, labels = NULL,
                          mids = NULL) {
  expected <- paste0("survey_q must be a numeric vector with ", nlength,
    " finite positive values (one survey catchability per length bin), or a numeric matrix with ", nlength,
    " rows (one per length bin) and ", ntime, " columns (one per time step).")
  if (!is.numeric(survey_q) || length(dim(survey_q)) > 2L) stop(expected, call. = FALSE)
  by_time <- length(dim(survey_q)) == 2L && ncol(survey_q) > 1L
  if (by_time) {
    if (nrow(survey_q) != nlength || ncol(survey_q) != ntime)
      stop(expected, " It is a matrix with ", nrow(survey_q), " rows and ", ncol(survey_q), " columns.",
           if (nrow(survey_q) == ntime && ncol(survey_q) == nlength)
             " Rows are length bins, so transpose it with t()." else "", call. = FALSE)
    .acl_check_time_names(survey_q, time, "survey_q", step)
    value <- matrix(as.numeric(survey_q), nlength, ntime)
  } else {
    if (length(survey_q) != nlength) stop(expected, call. = FALSE)
    value <- as.numeric(survey_q)
  }
  if (any(!is.finite(value)) || any(value <= 0)) stop(expected, call. = FALSE)
  if (!is.null(labels)) .acl_check_row_names(survey_q, "survey_q", labels = labels, mids = mids)
  list(form = if (by_time) "length_time" else "length", q = value)
}

# Survey catchability multiplier by age (survey_q_age). `ages` and `step`
# check its names (.acl_check_row_names()).
.acl_survey_q_age <- function(survey_q_age, nage, ages = NULL, step = NULL) {
  if (!is.numeric(survey_q_age) || length(dim(survey_q_age)) > 1L || length(survey_q_age) != nage ||
      any(!is.finite(survey_q_age)) || any(survey_q_age <= 0))
    stop("survey_q_age must be a numeric vector with ", nage,
         " finite positive values, one survey catchability multiplier per age class.", call. = FALSE)
  if (!is.null(ages)) .acl_check_row_names(survey_q_age, "survey_q_age", ages = ages, step = step)
  as.numeric(survey_q_age)
}

# Simulation functions use one natural mortality rate. Give a clear error for
# the non-scalar forms that the fitting functions accept.
.acl_single_M <- function(M, caller) {
  if (is.numeric(M) && length(M) > 1L)
    stop(caller, " uses a single natural mortality rate. M must be one nonnegative number. ",
         "run_acl() and run_alscl() accept a rate by age and time step (a matrix); only run_alscl() ",
         "accepts a rate by length (a vector).", call. = FALSE)
  invisible(M)
}

# Short descriptions of the non-default input forms of a fit, read from its
# recipe. A fit from an earlier version has none of these entries.
.acl_input_forms <- function(fit) {
  args <- fit$recipe$args
  if (!is.list(args)) return(character())
  out <- character()
  M <- args$M
  if (is.numeric(M) && length(M) > 1L)
    out <- c(out, if (length(dim(M)) == 2L)
      paste0("natural mortality rate by age", if (ncol(M) > 1L) " and time step" else
        " (the same in every time step)") else "natural mortality rate by length")
  q <- args$survey_q
  if (!is.null(q)) out <- c(out, paste0("survey catchability at length",
    if (length(dim(q)) == 2L && ncol(q) > 1L) " and time step" else "", " supplied as survey_q"))
  if (!is.null(args$survey_q_age)) out <- c(out, "survey catchability multiplier by age (survey_q_age)")
  out
}

#' Natural mortality rate as a power function of length
#'
#' Compute `M_ref * (length / L_ref)^exponent` at each supplied length.
#' Pass the resulting vector as `M` to [run_alscl()]. ACL accepts a constant
#' rate or a matrix by age, but cannot use a vector by length.
#' @param length Positive lengths at which M is wanted, usually the midpoints
#'   of the length bins of the model, in the unit of `L_ref`.
#' @param M_ref Natural mortality rate at the reference length `L_ref`. For
#'   use in a model it is a rate per model time step (for quarterly time
#'   steps, the annual rate divided by 4).
#' @param L_ref Positive reference length at which M equals `M_ref`.
#' @param exponent Exponent of length. The default -1 assumes that M is
#'   inversely proportional to length within a population.
#' @return A numeric vector with one natural mortality rate per element of
#'   `length`, in the unit of `M_ref`.
#' @details Choose `M_ref` for fish of length `L_ref`. If an external
#'   estimate represents adults, use an independently measured adult length,
#'   such as the mean length of mature fish. A maximum-age estimate alone
#'   does not specify a reference length. Using the asymptotic length from
#'   the same fit would make the assumed M depend on that fit.
#'
#'   The default exponent of -1 makes M inversely proportional to length.
#'   Lorenzen et al. (2022, Table 2) estimated a common within-population
#'   exponent of -0.97 in their combined data. Check the smallest bins
#'   before fitting. M can be large there, and young juveniles below about
#'   20 percent of asymptotic length may depart from the inverse
#'   relationship (Lorenzen 2022, Fig. 8).
#'
#'   For a fixed exponent, `M_ref * L_ref^(-exponent)` sets the scale of the
#'   curve. Vary one of these two inputs at a time. The survey index alone
#'   gives limited information on how total mortality divides between
#'   fishing and natural mortality. Compare the results under plausible
#'   alternatives and justify the choice of M with independent data.
#' @references
#' Lorenzen, K. (2022). Size- and age-dependent natural mortality in fish
#' populations: Biology, models, implications, and a generalized
#' length-inverse mortality paradigm. Fisheries Research, 255, 106454.
#' \doi{10.1016/j.fishres.2022.106454}
#'
#' Lorenzen, K., Camp, E. V., and Garlock, T. M. (2022). Natural mortality
#' and body size in fish populations. Fisheries Research, 252, 106327.
#' \doi{10.1016/j.fishres.2022.106327}
#' @seealso [run_alscl()]
#' @examples
#' # Length-bin midpoints of the example data (cm) and an adult M of 0.2 per
#' # year at a reference length of 40 cm
#' mid <- YTF_example$fit_args$len_mid
#' M_length <- lorenzen_M(mid, M_ref = 0.2, L_ref = 40)
#' round(M_length, 3)
#'
#' # A steeper decline with length
#' round(lorenzen_M(mid, M_ref = 0.2, L_ref = 40, exponent = -1.5), 3)
#' @export
lorenzen_M <- function(length, M_ref, L_ref, exponent = -1) {
  if (!is.numeric(length) || !base::length(length) || any(!is.finite(length)) || any(length <= 0))
    stop("length must contain finite positive lengths.", call. = FALSE)
  .acl_scalar(M_ref, "M_ref", 0)
  .acl_scalar(L_ref, "L_ref", 0, TRUE)
  if (!is.numeric(exponent) || length(exponent) != 1L || !is.finite(exponent))
    stop("exponent must be one finite number.", call. = FALSE)
  M_ref * (as.numeric(length) / L_ref)^exponent
}

utils::globalVariables("Curve")

#' Survey catchability at length for common shapes
#'
#' Compute survey catchability at length, the factor by which the models
#' multiply numbers at length to obtain the expected survey index, as a
#' logistic curve or as a dome-shaped curve. The result can be passed as
#' `survey_q` to [run_acl()] and [run_alscl()].
#' @param length Lengths at which survey catchability is wanted, usually the
#'   midpoints of the length bins of the model, in the unit of `L50`.
#' @param shape `"logistic"`: catchability increases with length to 1.
#'   `"dome"`: catchability increases with length, reaches 1 and decreases
#'   for larger fish.
#'   Letter case does not matter.
#' @param L50,L95 Lengths at which the ascending logistic curve is 0.5 and
#'   0.95, with `L50` below `L95`. They have the meaning of `sel_L50` and
#'   `sel_L95` in [run_alscl()].
#' @param L50_desc,L95_desc For a dome, the lengths where the descending
#'   logistic curve equals 0.5 and 0.95 before adjustment for `minimum`.
#'   `L50_desc` must exceed both `L95_desc` and `L50`.
#' @param minimum Lower asymptote of the descending factor before peak
#'   scaling. For a dome, use a value from 0 up to but excluding 1.
#' @return A numeric vector with one survey catchability per element of
#'   `length`. For `"logistic"` it holds the values that `sel_L50 = L50` and
#'   `sel_L95 = L95` give in [run_alscl()]. For `"dome"` it is the product of
#'   the ascending and the descending curve, divided by the maximum of that
#'   product over all lengths (or by its limit for large lengths, when that
#'   is higher), so the curve has a maximum of 1. The largest returned value
#'   is below 1 when no element of `length` lies at the peak.
#' @details For a dome, let `D` be the descending logistic curve. The
#'   descending factor is `minimum + (1 - minimum) * D`.
#'   With `minimum = 0.2`, this factor is 0.96 at `L95_desc` and 0.60 at
#'   `L50_desc`. The function multiplies it by the ascending curve and scales the
#'   product to a peak of 1. The returned catchability at those lengths can
#'   therefore differ from 0.96 and 0.60.
#'
#'   With a positive `minimum`, the curve approaches `minimum` before
#'   scaling for large lengths, and it can fall below that value after its
#'   peak and rise again in the tail. The scaling compares every local
#'   maximum with this limit. When the limit is higher, the curve has no
#'   peak at a finite length and approaches 1 only for large lengths.
#'
#'   A survey may record few large fish because fewer survived or because
#'   the gear catches them less efficiently. A relative survey index alone
#'   may not distinguish these effects (Cook 2013). Thompson (1994) showed
#'   that natural mortality and a selectivity parameter could not be
#'   estimated jointly in a particular age-based model.
#'
#'   Use independent evidence for the gear, species and season, such as the
#'   North Sea trawl study by Fraser et al. (2007). Compare plausible curves
#'   and report how they affect estimates of mortality and biomass.
#'
#'   All values of `survey_q` must be positive. If the descending tail
#'   rounds to zero, check the lengths and consider a small positive
#'   `minimum` if supported by gear data. If the survey gear changes,
#'   compute a vector for each gear and combine the vectors into a matrix
#'   with one column per time step.
#' @references
#' Cook, R. M. (2013). A fish stock assessment model using survey data when
#' estimates of catch are unreliable. Fisheries Research, 143, 1-11.
#' \doi{10.1016/j.fishres.2013.01.003}
#'
#' Fraser, H. M., Greenstreet, S. P. R., and Piet, G. J. (2007). Taking
#' account of catchability in groundfish survey trawls: implications for
#' estimating demersal fish biomass. ICES Journal of Marine Science, 64,
#' 1800-1819. \doi{10.1093/icesjms/fsm145}
#'
#' Thompson, G. G. (1994). Confounding of gear selectivity and the natural
#' mortality rate in cases where the former is a nonmonotone function of
#' age. Canadian Journal of Fisheries and Aquatic Sciences, 51, 2654-2664.
#' \doi{10.1139/f94-265}
#' @seealso [run_alscl()], [plot_compare_selectivity()]
#' @examples
#' mid <- YTF_example$fit_args$len_mid
#' # The logistic curve of the example settings (sel_L50 = 15, sel_L95 = 20)
#' round(survey_catchability(mid, "logistic", L50 = 15, L95 = 20), 3)
#'
#' # Before multiplication and scaling, the descending factor is 0.96 at
#' # 34 cm and 0.60 at 42 cm.
#' dome <- survey_catchability(mid, "dome", L50 = 15, L95 = 20,
#'                             L50_desc = 42, L95_desc = 34, minimum = 0.2)
#' round(dome, 3)
#'
#' # Survey catchability by time step, with the logistic curve in the first 15
#' # years and the dome in the last 5 years of the example data
#' logistic <- survey_catchability(mid, "logistic", L50 = 15, L95 = 20)
#' by_time <- cbind(matrix(logistic, length(mid), 15), matrix(dome, length(mid), 5))
#' dim(by_time)
#' @export
survey_catchability <- function(length, shape = c("logistic", "dome"), L50, L95,
                                L50_desc = NULL, L95_desc = NULL, minimum = 0) {
  shape <- .acl_match_choice(shape, partial = TRUE)
  if (!is.numeric(length) || !base::length(length) || any(!is.finite(length)))
    stop("length must contain finite lengths.", call. = FALSE)
  one <- function(x, name) {
    if (!is.numeric(x) || base::length(x) != 1L || !is.finite(x))
      stop(name, " must be one finite number.", call. = FALSE)
    x
  }
  one(L50, "L50"); one(L95, "L95"); one(minimum, "minimum")
  if (L95 <= L50) stop("L95 must be greater than L50.", call. = FALSE)
  ascending <- function(x) stats::plogis(log(19) * (x - L50) / (L95 - L50))
  if (shape == "logistic") {
    if (!is.null(L50_desc) || !is.null(L95_desc) || minimum != 0)
      stop("L50_desc, L95_desc and minimum describe the descending part of a dome; use shape = \"dome\".",
           call. = FALSE)
    return(ascending(as.numeric(length)))
  }
  if (is.null(L50_desc) || is.null(L95_desc))
    stop("shape = \"dome\" requires L50_desc and L95_desc, the lengths at which the descending curve is 0.5 and 0.95.",
         call. = FALSE)
  one(L50_desc, "L50_desc"); one(L95_desc, "L95_desc")
  if (L95_desc >= L50_desc)
    stop("L95_desc must be below L50_desc, because the descending curve is 0.95 at L95_desc and 0.5 at L50_desc.",
         call. = FALSE)
  if (L50_desc <= L50) stop("L50_desc must be greater than L50.", call. = FALSE)
  if (minimum < 0 || minimum >= 1) stop("minimum must be at least 0 and below 1.", call. = FALSE)
  descending <- function(x) minimum + (1 - minimum) *
    stats::plogis(-log(19) * (x - L50_desc) / (L50_desc - L95_desc))
  dome <- function(x) ascending(x) * descending(x)
  # Maximum of the curve over all lengths: a grid search between the two
  # curves, refined by a one-dimensional search around the best grid point.
  width <- max(L95 - L50, L50_desc - L95_desc)
  grid <- seq(L50 - 20 * width, L50_desc + 20 * width, length.out = 4001L)
  best <- which.max(dome(grid))
  around <- grid[c(max(best - 1L, 1L), min(best + 1L, 4001L))]
  peak <- max(dome(grid[best]),
              stats::optimize(dome, around, maximum = TRUE, tol = 1e-10)$objective)
  # With minimum = 0 the logarithm of the curve is concave, so the curve has
  # one maximum, and the search above finds it. With a positive minimum the
  # curve can fall below minimum after a local maximum and rise back towards
  # minimum at large lengths. The best grid point can then lie in the right
  # tail although a narrow local maximum is higher (for example L50 = 10,
  # L95 = 30, L50_desc = 20, L95_desc = 19 and minimum = 0.7813, with the
  # local maximum at length 19). Every local maximum of a finer grid around
  # both curves is therefore refined and compared with the limit of the
  # right tail, minimum. A candidate replaces the maximum found above only
  # when it is higher by more than a relative 10^-12, so that two searches of
  # the same maximum, which can differ by rounding, leave the values of
  # curves with one maximum unchanged.
  if (minimum > 0) {
    narrow <- min(L95 - L50, L50_desc - L95_desc)
    fine <- sort(unique(c(grid,
      seq(L50 - 20 * narrow, L95 + 20 * narrow, length.out = 4001L),
      seq(L95_desc - 20 * narrow, L50_desc + 20 * narrow, length.out = 4001L))))
    values <- dome(fine)
    inner <- seq.int(2L, base::length(fine) - 1L)
    local <- inner[values[inner] > values[inner - 1L] & values[inner] >= values[inner + 1L]]
    candidates <- c(minimum, values[local], vapply(local, function(i)
      stats::optimize(dome, fine[c(i - 1L, i + 1L)], maximum = TRUE, tol = 1e-10)$objective, numeric(1)))
    if (max(candidates) > peak * (1 + 1e-12)) peak <- max(candidates)
  }
  dome(as.numeric(length)) / peak
}
