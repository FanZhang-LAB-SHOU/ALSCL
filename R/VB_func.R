#' @title Von Bertalanffy growth function
#' @description Calculate length at age using the von Bertalanffy growth function.
#' @param Linf The asymptotic length: one or more finite positive numbers.
#' @param k The growth coefficient: one or more finite positive numbers.
#' @param t0 The theoretical age at zero length: one or more finite numbers.
#' @param age Age of the fish: one or more finite numbers.
#' @return Length at age.
#' @details Each argument has one value or as many values as the longest
#'   argument, and the result has that many values: one set of growth
#'   parameters with several ages gives the length at each age, and several
#'   sets of parameters with one age give one length per set. The function
#'   stops with a message that names the argument when an argument has
#'   another number of values, when a value is not finite (NA included) or
#'   when Linf or k is not positive.
#' @examples
#' # Length at ages 1 to 15 with the yellowtail flounder parameters in YTF
#' VB_func(Linf = YTF$Linf, k = YTF$vbk, t0 = YTF$t0, age = 1:15)
#' @export
VB_func <- function(Linf, k, t0, age) {
  check <- function(x, name, positive = FALSE) {
    if (!is.numeric(x) || !length(x) || any(!is.finite(x)) || (positive && any(x <= 0)))
      stop(name, " must contain finite", if (positive) " positive", " numbers.", call. = FALSE)
  }
  check(Linf, "Linf", positive = TRUE)
  check(k, "k", positive = TRUE)
  check(t0, "t0")
  check(age, "age")
  sizes <- c(Linf = length(Linf), k = length(k), t0 = length(t0), age = length(age))
  n <- max(sizes)
  bad <- names(sizes)[sizes != 1L & sizes != n]
  if (length(bad))
    stop(bad[1L], " has ", sizes[[bad[1L]]], " values and ", names(sizes)[which.max(sizes)], " has ", n,
         "; each argument must have one value or as many values as the longest argument.", call. = FALSE)
  Lt = Linf * (1 - exp(-k * (age - t0)))
  return(Lt)
}
