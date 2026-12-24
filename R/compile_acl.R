# Platform of this R build. A cache folder shared between machines or between
# two builds of R on one machine (for example arm64 and x86_64 R on one Mac)
# must not reuse a library compiled for another platform.
.acl_build_platform <- function()
  c(R.version$platform, R.version$arch, unname(Sys.info()[["machine"]]), .Platform$dynlib.ext)

# C++ settings that reach TMB::compile(): the compiler entries of R's Makeconf
# and the contents of the site and user Makevars files. TMB sets CXXFLAGS
# itself, but the compiler (CXX), CPPFLAGS and the linker settings come from
# these files.
.acl_build_toolchain <- function(makeconf = file.path(R.home("etc"), .Platform$r_arch, "Makeconf"),
                                 makevars = c(tools::makevars_site(), tools::makevars_user())) {
  read <- function(path) tryCatch(readLines(path, warn = FALSE), error = function(e) character())
  conf <- read(makeconf)
  conf <- conf[grepl("^(CXX|CPPFLAGS|LDFLAGS|SHLIB_CXX|SHLIB_OPENMP_CXX)", conf)]
  makevars <- makevars[file.exists(makevars)]
  c(conf, unlist(lapply(makevars, read), use.names = FALSE))
}

# Matrix ABI version that TMB was built against and the ABI version of the
# installed Matrix package, read with TMB's own functions. TMB warns as it
# loads when the two differ, and such a TMB binary can make every start of a
# fit fail. The functions are internal to TMB, so NULL is returned when a TMB
# version lacks them, and ok is NA when the versions cannot be compared.
.acl_tmb_matrix_abi <- function() {
  get <- function(name) tryCatch(utils::getFromNamespace(name, "TMB"), error = function(e) NULL)
  built <- get(".Matrix.abi.build.version")
  current_fun <- get("get_abi_version")
  if (is.null(built) || !is.function(current_fun)) return(NULL)
  current <- tryCatch(current_fun(), error = function(e) NULL)
  if (is.null(current)) return(NULL)
  ok <- tryCatch(all(current == built), error = function(e) NA)
  list(built = as.character(built), current = as.character(current),
       ok = if (is.logical(ok) && length(ok) == 1L) ok else NA)
}

# Error message when no start gave a finite objective. It gives the number of
# the muffled nlminb() warnings "NA/NaN function evaluation" (see
# .acl_optimize()). When TMB and Matrix do not match, it names the mismatch
# and how to remove it.
.acl_starts_failed_message <- function(starts, abi = .acl_tmb_matrix_abi()) {
  msg <- paste0("The optimization failed from every set of starting values: ",
                paste(vapply(starts, `[[`, character(1), "message"), collapse = "; "))
  nan_note <- .acl_nan_note(.acl_nan_total(starts), stored = FALSE)
  if (!is.null(nan_note)) msg <- paste0(msg, if (endsWith(msg, ".")) " " else ". ", nan_note)
  if (is.list(abi) && isFALSE(abi$ok))
    msg <- paste0(msg, "\nTMB was built with Matrix ABI version ", abi$built,
                  ", but the installed Matrix package has ABI version ", abi$current,
                  ". This mismatch can make every optimization run fail. Update both packages with ",
                  "install.packages(c(\"Matrix\", \"TMB\")) and restart R. If TMB still warns about the ",
                  "Matrix ABI version when it loads, reinstall TMB from source with ",
                  "install.packages(\"TMB\", type = \"source\"), restart R and fit again.")
  msg
}

# Name of the cache entry of a model template. It changes with the template
# sources, the R and package versions, the automatic-differentiation library,
# the platform and the C++ settings, so each combination has its own folder.
.acl_compile_key <- function(src, header, framework, platform = .acl_build_platform(),
                             toolchain = .acl_build_toolchain()) {
  key_file <- tempfile(); on.exit(unlink(key_file), add = TRUE)
  writeLines(c(unname(tools::md5sum(c(src, header))), R.version.string,
               as.character(utils::packageVersion("TMB")),
               as.character(utils::packageVersion("RcppEigen")), framework,
               platform, toolchain), key_file)
  substr(unname(tools::md5sum(key_file)), 1L, 12L)
}

# Move a finished build folder to its cache folder with one rename. R processes
# that share the cache (for example the tasks of a job array) then see either
# no library or a complete one, never a library that is still being written.
# Returns TRUE when this build was installed and FALSE when another process
# had already installed the same entry.
.acl_install_build <- function(build, cache, lib) {
  if (file.exists(lib)) return(invisible(FALSE))
  # A cache folder without a library was left by an interrupted build.
  # Check for the library again just before removing: another process may
  # have installed a complete entry since the first check.
  if (dir.exists(cache) && !file.exists(lib)) unlink(cache, recursive = TRUE)
  if (file.exists(lib)) return(invisible(FALSE))
  if (suppressWarnings(file.rename(build, cache))) return(invisible(TRUE))
  # The rename fails when another process installed the entry in the meantime.
  if (file.exists(lib)) return(invisible(FALSE))
  stop("Could not move the compiled model to ", cache,
       ". Check that the folder set by options(ALSCL.tmb.cache = ) is writable.", call. = FALSE)
}

# Version of an installed package as its DESCRIPTION writes it, for example
# "0.5.0.1-1" for RcppEigen, where packageVersion() prints 0.5.0.1.1. The
# version of a loaded namespace is read first. NULL when it cannot be read.
.acl_installed_version <- function(package)
  tryCatch(suppressWarnings(utils::packageDescription(package)$Version),
           error = function(e) NULL)

# Message for a failed TMB::compile() when TMB is older than 1.9.25 and
# RcppEigen is 0.5.0 or later. RcppEigen 0.5.0.1-1 moved from Eigen 3.4.0 to
# Eigen 5.0.1. TMB 1.9.21 and older stop in their own header density.hpp with
# it, and TMB finished its support of Eigen 5 in 1.9.25. tmb and rcppeigen are
# the versions as the packages write them; they are compared as package
# versions, as utils::packageVersion() returns them. NULL for other versions
# and for versions that cannot be read, so that the error is left as it is.
.acl_eigen5_message <- function(tmb, rcppeigen) {
  version <- function(x) {
    if (!is.character(x) || length(x) != 1L || is.na(x)) return(NULL)
    x <- package_version(x, strict = FALSE)
    if (is.na(x)) NULL else x
  }
  tmb_version <- version(tmb); eigen_version <- version(rcppeigen)
  if (is.null(tmb_version) || is.null(eigen_version) ||
      tmb_version >= "1.9.25" || eigen_version < "0.5.0") return(NULL)
  paste0("TMB ", tmb, " could not compile the model templates with RcppEigen ", rcppeigen,
         ", which uses Eigen 5. Update TMB to 1.9.25 or later. Where that is not possible ",
         "(Windows with R 4.1 to 4.2.2), install RcppEigen 0.3.4.0.2 with ",
         "remotes::install_version(\"RcppEigen\", \"0.3.4.0.2\"). Then restart R and fit again.")
}

# Compile a model template in a temporary folder next to its cache folder.
.acl_build <- function(src, header, root, dll, framework) {
  cache <- file.path(root, dll)
  build <- tempfile(paste0(".build-", dll, "-"), tmpdir = root)
  if (!dir.create(build))
    stop("Could not create a build folder in ", root,
         ". Check that the folder set by options(ALSCL.tmb.cache = ) is writable.", call. = FALSE)
  on.exit(unlink(build, recursive = TRUE), add = TRUE)
  cpp <- paste0(dll, ".cpp")
  file.copy(src, file.path(build, cpp), overwrite = TRUE)
  file.copy(header, file.path(build, "model_math.hpp"), overwrite = TRUE)
  # Let make see a plain filename, avoiding Windows backslashes and spaces in paths.
  # Leave the build folder before it is removed or renamed.
  previous_dir <- setwd(build); on.exit(setwd(previous_dir), add = TRUE, after = FALSE)
  # With TMB older than 1.9.25 and RcppEigen 0.5.0 or later, the compiler
  # errors do not name the cause. The error then keeps the first line of the
  # error of TMB::compile() and adds the message of .acl_eigen5_message().
  # Any other error passes unchanged.
  withCallingHandlers(
    TMB::compile(cpp, flags = "-O2", openmp = FALSE, framework = framework),
    error = function(e) {
      eigen5 <- .acl_eigen5_message(.acl_installed_version("TMB"), .acl_installed_version("RcppEigen"))
      if (!is.null(eigen5))
        stop("TMB::compile() stopped: ", sub("\n.*$", "", conditionMessage(e)), "\n", eigen5,
             call. = FALSE)
    })
  setwd(previous_dir)
  if (!file.exists(TMB::dynlib(file.path(build, dll))))
    stop("Compiling the model template ", cpp, " produced no library.", call. = FALSE)
  .acl_install_build(build, cache, TMB::dynlib(file.path(cache, dll)))
}

# Compile (once per cache entry) and load a model template. The default cache
# is a folder of this R session; options(ALSCL.tmb.cache = ) sets a persistent
# one. Returns the paths of the template and the library and the DLL name.
.acl_compile <- function(model, framework = .acl_framework()) {
  # Binary TMB installations do not necessarily install their LinkingTo headers.
  if (!requireNamespace("RcppEigen", quietly = TRUE))
    stop("Install RcppEigen to compile model templates.", call. = FALSE)
  src <- system.file("extdata", paste0(model, ".cpp"), package = "ALSCL")
  header <- system.file("extdata", "model_math.hpp", package = "ALSCL")
  if (!nzchar(src) || !nzchar(header))
    stop("Model sources are missing; reinstall the ALSCL package.", call. = FALSE)
  dll <- paste0(model, "_", .acl_compile_key(src, header, framework))
  root <- getOption("ALSCL.tmb.cache", file.path(tempdir(), "ALSCL-tmb"))
  dir.create(root, recursive = TRUE, showWarnings = FALSE)
  root <- normalizePath(root, winslash = "/", mustWork = TRUE)
  cache <- file.path(root, dll)
  cpp <- file.path(cache, paste0(dll, ".cpp")); lib <- TMB::dynlib(file.path(cache, dll))
  # Another process may install the entry while this one compiles; .acl_build()
  # checks again before it installs its own build.
  if (!file.exists(lib)) .acl_build(src, header, root, dll, framework)
  loaded <- vapply(getLoadedDLLs(), function(x) x[["path"]], character(1))
  loaded <- loaded[file.exists(loaded)] # R's built-in "base" entry is not a file.
  if (!normalizePath(lib, winslash = "/") %in% normalizePath(loaded, winslash = "/"))
    tryCatch(dyn.load(lib), error = function(e)
      stop("Could not load the compiled model ", lib, ": ", conditionMessage(e),
           " Delete the folder ", cache, " and fit again to compile it afresh.", call. = FALSE))
  invisible(list(cpp_path = cpp, dll_path = lib, dll_name = dll))
}
