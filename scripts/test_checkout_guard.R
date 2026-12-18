# Check scripts/checkout_guard.R without fitting models. Run from the repository root:
#   Rscript scripts/test_checkout_guard.R
# The guard must accept the checkout itself and name every kind of difference
# between the loaded package and a source tree: version, functions, templates and data.
local({
  source("scripts/checkout_guard.R", local = TRUE)
  use_checkout_alscl()
  stopifnot(identical(alscl_checkout_differences(), character(0)),
            isTRUE(require_checkout_alscl()))
  # A changed copy of the sources stands in for a checkout that has moved on
  # from the loaded package, which is what a stale installation looks like.
  other <- tempfile("alscl-other-checkout-")
  on.exit(unlink(other, recursive = TRUE), add = TRUE)
  dir.create(file.path(other, "inst"), recursive = TRUE)
  stopifnot(file.copy(c("DESCRIPTION", "R", "data"), other, recursive = TRUE),
            file.copy("inst/extdata", file.path(other, "inst"), recursive = TRUE))
  description <- readLines(file.path(other, "DESCRIPTION"))
  writeLines(sub("^Version: .*", "Version: 0.0.1", description), file.path(other, "DESCRIPTION"))
  cat("\nVB_func <- function(Linf, k, t0, age) Linf\nguard_test_new_function <- function() NULL\n",
      file = file.path(other, "R", "VB_func.R"), append = TRUE)
  cat("\n// changed\n", file = file.path(other, "inst", "extdata", "ACL.cpp"), append = TRUE)
  YTF <- list(changed = TRUE)
  save(YTF, file = file.path(other, "data", "YTF.rda"))
  found <- alscl_checkout_differences(other)
  expected <- c("version: loaded ", "functions absent from the loaded package: guard_test_new_function",
                "functions that differ: VB_func", "template differs: ACL.cpp", "data set differs: YTF")
  for (text in expected) if (!any(startsWith(found, text)))
    stop("The checkout guard did not report: ", text, call. = FALSE)
  stopifnot(length(found) == length(expected))
  error <- tryCatch(require_checkout_alscl(other), error = identity)
  stopifnot(inherits(error, "error"),
            grepl("does not match this checkout", conditionMessage(error), fixed = TRUE))
  # Without a loaded ALSCL the message names both ways to load the checkout;
  # a copy of the guard that sees no loaded namespaces stands in for such a
  # session.
  unloaded <- require_checkout_alscl
  environment(unloaded) <- list2env(list(loadedNamespaces = function() character()),
                                    parent = environment(require_checkout_alscl))
  error <- tryCatch(unloaded(), error = identity)
  stopifnot(inherits(error, "error"),
            identical(conditionMessage(error), paste(
              "ALSCL is not loaded. Load this checkout with pkgload::load_all(), or source",
              "scripts/checkout_guard.R and call use_checkout_alscl().")))
  # writes_to_docs() finds docs/ by a relative or an absolute path, also for a
  # folder that does not exist yet, and no other folder.
  docs <- normalizePath("docs", winslash = "/")
  inside <- c("docs", "./docs/figures", docs, file.path(docs, "new", "sub"),
              file.path(getwd(), "docs", "results"), file.path("..", basename(getwd()), "docs", "new"))
  outside <- c("output/simulation_examples", "docsx", file.path(getwd(), "docs2"), tempfile("out-"),
               file.path(getwd(), "R"))
  for (out in inside) if (!isTRUE(writes_to_docs(out)))
    stop("writes_to_docs() did not find docs/ in ", out, call. = FALSE)
  for (out in outside) if (!identical(writes_to_docs(out), FALSE))
    stop("writes_to_docs() found docs/ in ", out, call. = FALSE)
  cat("PASS: the checkout guard accepts this checkout and reports a changed version, function, template and data set;",
      "it names both ways to load the checkout and finds docs/ by relative and absolute paths.\n")
})
