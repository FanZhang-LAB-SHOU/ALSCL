# A failed start must not rerun the fits or change their number. In run_acl()
# and run_alscl() the default nstarts follows ncores, so give the resolved
# number of starts when suggesting a sequential retry.
.acl_start_fit_workers <- function(ncores, ..., nstarts = NULL) {
  cl <- NULL
  ready <- FALSE
  # An unresponsive worker may also fail to stop. Keep the startup error.
  on.exit(if (!ready && !is.null(cl)) try(parallel::stopCluster(cl), silent = TRUE))
  tryCatch({
    cl <- parallel::makeCluster(ncores, type = "PSOCK")
    .acl_initialize_workers(cl, ...)
    ready <- TRUE
    cl
  }, error = function(e) {
    retry <- if (is.null(nstarts)) "ncores = 1" else paste0("ncores = 1, nstarts = ", nstarts)
    stop(.acl_parallel_error(paste0(
      "Could not ", if (is.null(cl)) "start " else "initialize ", ncores,
      " socket workers for fitting (", conditionMessage(e),
      "). To run sequentially, retry with ", retry, ".")))
  })
}

# Configure workers without serializing an ALSCL namespace in the initializer.
# Otherwise deserialization may load an older default installation before the
# worker has applied the caller's library paths.
.acl_initialize_workers <- function(cl, cache = NULL, dll_path = NULL,
                                    settings = list(),
                                    tmb_version = as.character(utils::packageVersion("TMB"))) {
  package_path <- normalizePath(getNamespaceInfo(asNamespace("ALSCL"), "path"),
                                winslash = "/", mustWork = TRUE)
  source_mode <- !file.exists(file.path(package_path, "Meta", "package.rds"))
  # Libraries of the TMB and RcppEigen that the main process uses.
  libraries <- .acl_package_libraries(c("TMB", "RcppEigen"))
  initialize <- function(paths, package_path, source_mode, cache, dll_path, settings, tmb_version, libraries) {
    # An installed ALSCL is found in the library that holds it. The parent
    # folder of a source checkout is not a library: a sibling folder named
    # after a dependency would shadow the installed package.
    .libPaths(c(if (!source_mode) dirname(package_path), paths))
    # Another installation of the same version, for example beside ALSCL, can
    # be a different build. The worker would then compile a model of its own,
    # because the name of a compiled model depends on these builds.
    for (package in names(libraries)) loadNamespace(package, lib.loc = libraries[[package]])
    if (!is.null(cache)) options(ALSCL.tmb.cache = cache)
    options(settings)
    if (source_mode) {
      if (!requireNamespace("pkgload", quietly = TRUE))
        stop("Install pkgload to run socket workers from a source checkout, or install ALSCL first.",
             call. = FALSE)
      pkgload::load_all(package_path, quiet = TRUE, export_all = FALSE,
                        helpers = FALSE)
    } else loadNamespace("ALSCL", lib.loc = dirname(package_path))
    loaded <- normalizePath(getNamespaceInfo(asNamespace("ALSCL"), "path"),
                            winslash = "/", mustWork = TRUE)
    if (!identical(loaded, package_path))
      stop("Socket worker loaded a different ALSCL installation: ", loaded,
           "; expected ", package_path, call. = FALSE)
    # The compiled model and the standard-error code depend on the TMB version.
    worker_tmb <- as.character(utils::packageVersion("TMB"))
    if (!identical(worker_tmb, tmb_version))
      stop("Socket worker loaded TMB ", worker_tmb, " but the main process uses TMB ",
           tmb_version, ". Put the library that holds TMB ", tmb_version,
           " first on .libPaths().", call. = FALSE)
    if (!is.null(dll_path)) dyn.load(dll_path)
    invisible(NULL)
  }
  # Installations with R_KEEP_PKG_SOURCE retain source-file environments that
  # also refer to the package namespace. Strip those before serialization.
  initialize <- utils::removeSource(initialize)
  environment(initialize) <- baseenv()
  parallel::clusterCall(cl, initialize, .acl_dependency_paths("TMB"), package_path,
                        source_mode, cache, dll_path, settings, tmb_version, libraries)
  invisible(NULL)
}

# The library that holds each installed package, by the name of the package. A
# loaded package counts before the search path. Packages that are not installed
# or were loaded from source files are left out.
.acl_package_libraries <- function(packages) {
  paths <- vapply(packages, function(package) find.package(package, quiet = TRUE)[1L], character(1))
  paths <- paths[file.exists(file.path(paths, "Meta", "package.rds"))]
  stats::setNames(dirname(paths), names(paths))
}
