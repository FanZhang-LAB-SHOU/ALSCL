# Platform of this R build. A cache folder shared between machines or between
# two builds of R on one machine (for example arm64 and x86_64 R on one Mac)
# must not reuse a library compiled for another platform.
.acl_build_platform <- function()
  c(R.version$platform, R.version$arch, unname(Sys.info()[["machine"]]), .Platform$dynlib.ext)

# C++ settings that reach TMB::compile(): the compiler entries of R's Makeconf
# and the contents of the site and user Makevars files. TMB sets CXXFLAGS
# itself, but the compiler (CXX), CPPFLAGS and the linker settings come from
# these files. TMB reads ~/.R/Makevars also when R would prefer a file for the
# platform, such as Makevars.win, so both are included.
.acl_build_toolchain <- function(makeconf = file.path(R.home("etc"), .Platform$r_arch, "Makeconf"),
                                 makevars = unique(c(tools::makevars_site(), tools::makevars_user(),
                                                     path.expand("~/.R/Makevars")))) {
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

# Compiler options of the model templates. TMB compiles with -O2. The other
# options shorten fits with TMBad and leave the results identical
# (scripts/benchmark_flags.R, docs/SPEED.md).
#
# -fno-tree-slp-vectorize: after each operation of a model, TMBad adds to two
# neighbouring integers. At -O2, GCC (since version 12) and clang merge the two
# additions into one vector instruction. Without this step, fits took about 0.8
# times the processor time on an Apple M2 Pro.
#
# -fno-align-*: TMBad calls a small function for each operation of a model. On
# AMD EPYC 7763 and 9V74 processors the time of a fit depends on where the
# compiler puts these functions, for a reason that we do not know. At -O2, GCC
# starts functions at multiples of 16 bytes. Without the gaps that this leaves,
# fits took 0.4 to 0.95 times the processor time with GCC 13, 14 and 15 on
# Linux. On Windows each of these functions keeps its multiple of 16 bytes, and
# clang does not support three of the options.
.acl_compile_flags <- function(system = Sys.info()[["sysname"]], arch = R.version$arch,
                               toolchain = .acl_build_toolchain()) {
  gcc <- !any(grepl("^ *CXX[0-9]* *=.*clang", toolchain))
  paste(c("-O2 -fno-tree-slp-vectorize", if (system == "Linux" && arch == "x86_64" && gcc)
    "-fno-align-functions -fno-align-loops -fno-align-jumps -fno-align-labels"), collapse = " ")
}

# Name of the cache entry of a model template. It changes with the template
# sources, the R and package versions, the automatic-differentiation library,
# the platform, the compiler flags and the C++ settings, so each combination
# has its own folder. Entries are kept for months, so the name also changes
# with the field "Built" of TMB and RcppEigen: a development version that is
# installed again under the same number is not combined with an older library.
.acl_compile_key <- function(src, header, framework, platform = .acl_build_platform(),
                             toolchain = .acl_build_toolchain(), flags = .acl_compile_flags(),
                             built = c(utils::packageDescription("TMB")$Built,
                                       utils::packageDescription("RcppEigen")$Built)) {
  key_file <- tempfile(); on.exit(unlink(key_file), add = TRUE)
  writeLines(c(unname(tools::md5sum(c(src, header))), R.version.string,
               as.character(utils::packageVersion("TMB")),
               as.character(utils::packageVersion("RcppEigen")), built, framework,
               platform, flags, toolchain), key_file)
  substr(unname(tools::md5sum(key_file)), 1L, 12L)
}

# Folder of this session for compiled models.
.acl_session_folder <- function() file.path(tempdir(), "ALSCL-tmb")

# Folder for compiled models. options(ALSCL.tmb.cache = path) sets it. The
# default is the folder that R provides for the cache files of a package, so
# that a model is compiled once and not in every session. R CMD check must
# leave no files in the user's folders and uses the folder of the session.
# `default` is TRUE for the folder of R_user_dir() only: ALSCL removes old
# models there and falls back to the folder of the session. R_user_dir() warns
# when the home directory does not exist; that case also falls back.
.acl_cache_folder <- function(choice = getOption("ALSCL.tmb.cache"),
                              checking = nzchar(Sys.getenv("_R_CHECK_PACKAGE_NAME_"))) {
  if (!is.null(choice)) {
    if (!is.character(choice) || length(choice) != 1L || is.na(choice) || !nzchar(choice))
      stop("options(ALSCL.tmb.cache = ) must be the path of one folder.", call. = FALSE)
    return(list(path = choice, default = FALSE))
  }
  if (checking) return(list(path = .acl_session_folder(), default = FALSE))
  list(path = suppressWarnings(tools::R_user_dir("ALSCL", "cache")), default = TRUE)
}

# Whether the default folder could not be used in this session (`failed`) and
# whether the user was told so (`told`).
.acl_default_folder <- new.env(parent = emptyenv())

# Whether `path` lies in the temporary folder of this session, which R removes
# when the session ends. normalizePath() resolves links only in paths that
# exist, so the paths are also compared as they are.
.acl_session_only <- function(path) {
  inside <- function(path, folder) startsWith(paste0(path, "/"), paste0(folder, "/"))
  normal <- function(x) normalizePath(x, winslash = "/", mustWork = FALSE)
  inside(path, tempdir()) || inside(normal(path), normal(tempdir()))
}

# A path for messages: forward slashes, and "~" for the home directory.
.acl_short_path <- function(path) {
  slashes <- function(x) chartr("\\", "/", x)
  path <- slashes(path)
  for (home in slashes(c(path.expand("~"), normalizePath("~", mustWork = FALSE))))
    if (startsWith(path, paste0(home, "/"))) return(paste0("~", substring(path, nchar(home) + 1L)))
  path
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
  if (dir.exists(cache) && !file.exists(lib)) unlink(cache, recursive = TRUE, expand = FALSE)
  if (file.exists(lib)) return(invisible(FALSE))
  if (suppressWarnings(file.rename(build, cache))) return(invisible(TRUE))
  # The rename fails when another process installed the entry in the meantime.
  if (file.exists(lib)) return(invisible(FALSE))
  stop("it could not be moved to ", cache, call. = FALSE)
}

# Result of a file operation that returns TRUE or FALSE and gives the reason of
# a failure in a warning, such as dir.create() and file.copy(). Returns NULL
# when it succeeded and otherwise the reason.
.acl_file_problem <- function(done) {
  reason <- NULL
  ok <- withCallingHandlers(done, warning = function(w) {
    if (is.null(reason)) reason <<- conditionMessage(w)
    invokeRestart("muffleWarning")
  })
  if (all(ok)) return(NULL)
  # dir.create() warns "cannot create dir 'path', reason 'Permission denied'".
  sub("^.*, reason '(.*)'$", "\\1", reason %||% "unknown reason")
}

# Whether folders can be created in `root`, which is created itself if
# necessary. Returns NULL or the reason why not.
.acl_folder_problem <- function(root) {
  test <- tempfile(".build-", tmpdir = root)
  on.exit(unlink(test, recursive = TRUE, expand = FALSE), add = TRUE)
  .acl_file_problem(dir.create(test, recursive = TRUE))
}

# Whether each file of `a` has the size and the contents of the file of `b`.
.acl_same_files <- function(a, b)
  identical(file.size(a), file.size(b)) &&
    identical(unname(tools::md5sum(a)), unname(tools::md5sum(b)))

# Copy a compiled model from its build folder into the folder `root`. The
# object file is as large as the library and is not needed again, so it is left
# out. The files are first copied into a hidden folder in `root`, which
# .acl_install_build() then renames. The copies are compared with the files of
# the build folder, because file.copy() can return TRUE for a file that was cut
# short on a full disk, and loading such a library can end R. Returns the value
# of .acl_install_build() and stops with the reason of a failure.
.acl_store_build <- function(build, root, dll) {
  hidden <- tempfile(paste0(".build-", dll, "-"), tmpdir = root)
  on.exit(unlink(hidden, recursive = TRUE, expand = FALSE), add = TRUE)
  files <- c(paste0(dll, ".cpp"), "model_math.hpp", TMB::dynlib(dll))
  problem <- .acl_file_problem(dir.create(hidden, recursive = TRUE)) %||%
    .acl_file_problem(file.copy(file.path(build, files), hidden)) %||%
    if (!.acl_same_files(file.path(hidden, files), file.path(build, files)))
      "the copy is not complete, for example because the disk is full"
  if (!is.null(problem)) stop(problem, call. = FALSE)
  .acl_install_build(hidden, file.path(root, dll), TMB::dynlib(file.path(root, dll, dll)))
}

# Load a compiled model unless its library is loaded already. Returns NULL or
# the reason why it could not be loaded.
.acl_load_model <- function(lib) {
  loaded <- vapply(getLoadedDLLs(), function(x) x[["path"]], character(1))
  loaded <- loaded[file.exists(loaded)] # R's built-in "base" entry is not a file.
  if (normalizePath(lib, winslash = "/") %in% normalizePath(loaded, winslash = "/")) return(NULL)
  tryCatch({
    dyn.load(lib)
    NULL
  }, error = conditionMessage)
}

# Move a compiled model that does not load out of the way, so that a new one can
# be installed. Another R process, possibly on another computer that shares the
# folder, may still use its library. The folder is therefore not deleted but
# gets the name of a build folder with one rename, and
# .acl_remove_old_models() removes it when it is older than one day. Windows
# does not rename a folder with a loaded library, which then stays as it is.
.acl_set_aside <- function(folder) {
  hidden <- tempfile(paste0(".build-", basename(folder), "-"), tmpdir = dirname(folder))
  if (suppressWarnings(file.rename(folder, hidden))) Sys.setFileTime(hidden, Sys.time())
  invisible(NULL)
}

# Put a new model into its folder and load it from there. A library that is
# already in the folder did not load before the compiler ran, or another
# process installed it in the meantime. It is used when it loads now and
# otherwise replaced. `info` holds the paths of the model. Returns whether the
# folder holds a library (`kept`) and why the model could not be kept or loaded
# (`problem`, NULL when it was loaded).
.acl_keep_build <- function(build, info) {
  lib <- info$dll_path
  folder <- dirname(lib)
  if (file.exists(lib)) {
    if (is.null(.acl_load_model(lib))) return(list(kept = TRUE, problem = NULL))
    .acl_set_aside(folder)
  }
  own <- tryCatch(.acl_store_build(build, dirname(folder), info$dll_name), error = conditionMessage)
  if (is.character(own)) return(list(kept = FALSE, problem = own))
  problem <- .acl_load_model(lib)
  # Only a model that this process has just installed is deleted.
  if (!is.null(problem) && own) unlink(folder, recursive = TRUE, expand = FALSE)
  list(kept = TRUE, problem = problem)
}

# The modification time of the .cpp file of a compiled model is the time of its
# last use. It is updated at most once a day.
.acl_mark_used <- function(cpp) {
  days <- as.numeric(difftime(Sys.time(), file.mtime(cpp), units = "days"))
  if (isTRUE(days > 1)) Sys.setFileTime(cpp, Sys.time())
  invisible(NULL)
}

# Remove from the folder `root` the build folders that are older than one day,
# which an interrupted R process or .acl_set_aside() left, and with models =
# TRUE (the default folder) also the compiled models that were not used for 90
# days. The names of build folders end with the digits (0-9 and a-f) that
# tempfile() gives. Other files and the model `keep` stay. Failures are silent.
.acl_remove_old_models <- function(root, keep, models = TRUE) {
  entries <- list.files(root, all.files = TRUE)
  older <- function(names, files, days)
    names[which(difftime(Sys.time(), file.mtime(files), units = "days") > days)]
  models <- if (models) setdiff(grep("^(ACL|ALSCL)_[0-9a-f]{12}$", entries, value = TRUE), keep)
  builds <- grep("^\\.build-((ACL|ALSCL)_[0-9a-f]{12}-)?[0-9a-f]+$", entries, value = TRUE)
  old <- c(older(models, file.path(root, models, paste0(models, ".cpp")), 90),
           older(builds, file.path(root, builds), 1))
  if (length(old)) unlink(file.path(root, old), recursive = TRUE, expand = FALSE)
  invisible(old)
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

# Compile a model template in a temporary folder of this session. Returns the
# folder, which the caller removes.
.acl_build <- function(src, header, dll, framework) {
  build <- tempfile(paste0("build-", dll, "-"))
  problem <- .acl_file_problem(dir.create(build))
  if (!is.null(problem))
    stop("Could not create a folder for the compiler in ", tempdir(), ": ", problem, ".", call. = FALSE)
  finished <- FALSE
  on.exit(if (!finished) unlink(build, recursive = TRUE, expand = FALSE), add = TRUE)
  cpp <- paste0(dll, ".cpp")
  file.copy(src, file.path(build, cpp), overwrite = TRUE)
  file.copy(header, file.path(build, "model_math.hpp"), overwrite = TRUE)
  # Let make see a plain filename, avoiding Windows backslashes and spaces in paths.
  # Leave the build folder before it is removed.
  previous_dir <- setwd(build); on.exit(setwd(previous_dir), add = TRUE, after = FALSE)
  # With TMB older than 1.9.25 and RcppEigen 0.5.0 or later, the compiler
  # errors do not name the cause. The error then keeps the first line of the
  # error of TMB::compile() and adds the message of .acl_eigen5_message().
  # Any other error passes unchanged.
  withCallingHandlers(
    TMB::compile(cpp, flags = .acl_compile_flags(), openmp = FALSE, framework = framework),
    error = function(e) {
      eigen5 <- .acl_eigen5_message(.acl_installed_version("TMB"), .acl_installed_version("RcppEigen"))
      if (!is.null(eigen5))
        stop("TMB::compile() stopped: ", sub("\n.*$", "", conditionMessage(e)), "\n", eigen5,
             call. = FALSE)
    })
  if (!file.exists(TMB::dynlib(dll)))
    stop("Compiling the model template ", cpp, " produced no library.", call. = FALSE)
  finished <- TRUE
  build
}

# Compile a model template once and load it. The compiled model is kept in the
# folder of .acl_cache_folder(), by default between sessions, and a model found
# there is loaded without compiling. When the default folder cannot be used,
# for example because it cannot be written or its file system does not allow
# programs to run, the model is kept in the folder of this session. A folder set
# by options(ALSCL.tmb.cache = ) has no such replacement: a problem there stops
# the call. Returns the paths of the template and the library and the DLL name.
.acl_compile <- function(model, framework = .acl_framework(model), silent = TRUE) {
  # Binary TMB installations do not necessarily install their LinkingTo headers.
  if (!requireNamespace("RcppEigen", quietly = TRUE))
    stop("Install RcppEigen to compile model templates.", call. = FALSE)
  src <- system.file("extdata", paste0(model, ".cpp"), package = "ALSCL")
  header <- system.file("extdata", "model_math.hpp", package = "ALSCL")
  if (!nzchar(src) || !nzchar(header))
    stop("Model sources are missing; reinstall the ALSCL package.", call. = FALSE)
  dll <- paste0(model, "_", .acl_compile_key(src, header, framework))
  folder <- .acl_cache_folder()
  roots <- unique(c(folder$path, if (folder$default) .acl_session_folder()))
  is_default <- function(root) folder$default && root == folder$path
  entry <- function(root) {
    root <- normalizePath(root, winslash = "/", mustWork = FALSE)
    list(cpp_path = file.path(root, dll, paste0(dll, ".cpp")),
         dll_path = TMB::dynlib(file.path(root, dll, dll)), dll_name = dll)
  }
  # Load a model that was compiled before. One that does not load is compiled
  # again and stays in its folder until the new one is ready.
  for (root in roots) {
    info <- entry(root)
    if (file.exists(info$dll_path) && is.null(.acl_load_model(info$dll_path))) {
      if (is_default(root)) .acl_mark_used(info$cpp_path)
      return(invisible(info))
    }
  }
  not_kept <- function(root, reason)
    stop("Could not keep the compiled model in ", root, ": ", reason, ".",
         if (!folder$default) " Check that the folder set by options(ALSCL.tmb.cache = ) is writable.",
         call. = FALSE)
  # Test the folder before the compiler runs, which can take half a minute.
  problem <- .acl_folder_problem(folder$path)
  if (!is.null(problem) && !folder$default) not_kept(folder$path, problem)
  if (!silent) {
    kept <- is.null(problem) && !.acl_session_only(folder$path) &&
      !(folder$default && isTRUE(.acl_default_folder$failed))
    message("Compiling the ", model, " model with ", framework, if (kept) paste0(
      ". The compiled model is kept in ", .acl_short_path(folder$path), " for later sessions.")
      else " for this session.")
  }
  build <- .acl_build(src, header, dll, framework)
  on.exit(unlink(build, recursive = TRUE, expand = FALSE), add = TRUE)
  for (root in roots) {
    # normalizePath() resolves links only in the path of a folder that exists.
    dir.create(root, recursive = TRUE, showWarnings = FALSE)
    info <- entry(root)
    result <- .acl_keep_build(build, info)
    if (is.null(result$problem)) {
      if (is_default(root)) .acl_default_folder$failed <- FALSE
      .acl_remove_old_models(dirname(dirname(info$cpp_path)), keep = dll, models = is_default(root))
      return(invisible(info))
    }
    if (!is_default(root)) {
      if (!result$kept) not_kept(root, result$problem)
      stop("Could not load the compiled model ", info$dll_path, ": ", result$problem, call. = FALSE)
    }
    .acl_default_folder$failed <- TRUE
    if (!silent && !isTRUE(.acl_default_folder$told)) {
      message("The compiled model could not be kept in ", .acl_short_path(root), " (", result$problem,
              "). It is available in this session only.")
      .acl_default_folder$told <- TRUE
    }
  }
}
