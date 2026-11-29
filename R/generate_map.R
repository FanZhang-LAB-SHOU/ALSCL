#' Generate a custom map or use default values for the stock assessment model
#'
#' Returns the ACL map with the default fixes, merged with the entries of a
#' given list, which replace the defaults of the parameters they name. Use
#' it to see or extend the default fixes of ACL.
#'
#' @param map A named list of map entries that replace the defaults
#'   (default NULL). These entries are fixed by default (factor(NA)).
#'   - log_std_log_F
#'   - logit_log_F_y
#'   - logit_log_F_a
#'   - t0
#'
#'   Growth parameters log_vbk and log_Linf are free unless explicitly mapped.
#'
#' @details The function uses the ACL defaults and drops named NULL entries
#'   from its result. To release default fixes in run_acl(), pass the list
#'   with named NULL entries directly as map, not through generate_map(),
#'   because the fit would otherwise apply the defaults of the dropped entries
#'   again.
#'
#' @return A named list of map factors.
#' @examples
#' # ACL parameters that are fixed by default
#' names(generate_map())
#'
#' # Also fix the von Bertalanffy growth coefficient at its starting value
#' map <- generate_map(list(log_vbk = factor(NA)))
#' names(map)
#' @export
generate_map <- function(map = NULL) {
  allowed <- c(names(create_parameters(model_type = "acl")$parameters),
               "dev_log_R", "dev_log_F", "dev_log_N0")
  .acl_merge_map(map, "ACL", allowed)
}

.acl_merge_map <- function(map, model, allowed) {
  default_map <- if (model == "ACL") {
    list(log_std_log_F = factor(NA), logit_log_F_y = factor(NA),
         logit_log_F_a = factor(NA), t0 = factor(NA))
  } else {
    list(log_sigma_log_F = factor(NA), log_t0 = factor(NA))
  }
  if (!is.null(map)) {
    if (!is.list(map) || is.data.frame(map) || (length(map) &&
        (is.null(names(map)) || anyNA(names(map)) || any(!nzchar(names(map))) ||
         anyDuplicated(names(map)))))
      stop("map must be a named list with unique, non-empty parameter names.", call. = FALSE)
    # A named NULL releases a default fix. Check its spelling before removal.
    unknown <- setdiff(names(map), allowed)
    if (length(unknown))
      stop("Unknown map parameter: ", paste(unknown, collapse = ", "), call. = FALSE)
    default_map[names(map)] <- map
  }
  default_map[!vapply(default_map, is.null, logical(1))]
}

# TMB allocates a coordinate for every level, including unused levels. Work
# with integer codes so a genuine fixed entry stays missing even when a free
# group has an NA label (which base droplevels() can merge with that entry).
.acl_drop_map_levels <- function(value) {
  codes <- as.integer(value)
  used <- which(tabulate(codes, nbins = nlevels(value)) > 0L)
  if (length(used) == nlevels(value)) return(value)
  names(codes) <- names(value)
  factor(codes, levels = used, labels = levels(value)[used], ordered = is.ordered(value))
}
