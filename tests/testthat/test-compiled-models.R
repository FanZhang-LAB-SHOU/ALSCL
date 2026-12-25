# Compiled models that are kept between sessions: .acl_compile() and the
# functions that it uses. No test here runs the compiler more than the other
# test files do: .acl_build() is replaced by a function that returns a copy of
# a model that this test run has compiled already.

# Files and folders in a folder, hidden ones included.
entries <- function(folder) list.files(folder, all.files = TRUE, no.. = TRUE)

# Paths of the loaded libraries, and whether a library is loaded.
loaded_paths <- function() {
  paths <- vapply(getLoadedDLLs(), function(x) x[["path"]], character(1))
  normalizePath(paths[file.exists(paths)], winslash = "/")
}
is_loaded <- function(lib) normalizePath(lib, winslash = "/") %in% loaded_paths()

# Use the default folder for compiled models until the calling test ends: the
# option ALSCL.tmb.cache is not set, the test does not count as R CMD check, and
# the folder for the user's cache files is a new temporary one. Another new
# folder takes the place of the folder of the session, which can hold the
# compiled models of this test run. .acl_build() returns a copy of the compiled
# model `info`, with an object file as the compiler leaves it. Returns the two
# folders and an environment that counts the calls of .acl_build().
local_default_folder <- function(info, env = parent.frame()) {
  top <- withr::local_tempdir(.local_envir = env)
  # Windows cannot delete a library that is loaded, and later tests must find
  # the library of this test run under its name.
  withr::defer(for (path in loaded_paths()) if (startsWith(path, normalizePath(top, winslash = "/")))
    dyn.unload(path), envir = env)
  withr::local_envvar(c(R_USER_CACHE_DIR = file.path(top, "user"), `_R_CHECK_PACKAGE_NAME_` = NA),
                      .local_envir = env)
  withr::local_options(list(ALSCL.tmb.cache = NULL), .local_envir = env)
  compiler <- new.env()
  compiler$calls <- 0L
  session <- file.path(top, "session")
  testthat::local_mocked_bindings(
    .acl_session_folder = function() session,
    .acl_build = function(src, header, dll, framework) {
      compiler$calls <- compiler$calls + 1L
      build <- tempfile("copied-build-"); dir.create(build)
      file.copy(list.files(dirname(info$dll_path), full.names = TRUE), build)
      writeLines("object file", file.path(build, paste0(dll, ".o")))
      build
    }, .package = "ALSCL", .env = env)
  state <- ALSCL:::.acl_default_folder
  before <- as.list(state)
  rm(list = ls(state), envir = state)
  withr::defer({
    rm(list = ls(state), envir = state)
    list2env(before, envir = state)
  }, envir = env)
  list(default = tools::R_user_dir("ALSCL", "cache"), session = session, compiler = compiler)
}

# The paths that .acl_compile() returns for a model in the folder `root`.
kept_model <- function(info, root) {
  root <- normalizePath(root, winslash = "/")
  list(cpp_path = file.path(root, info$dll_name, basename(info$cpp_path)),
       dll_path = file.path(root, info$dll_name, basename(info$dll_path)), dll_name = info$dll_name)
}

test_that("the folder for compiled models follows the option, R CMD check and the default of R", {
  folder <- ALSCL:::.acl_cache_folder
  session <- file.path(tempdir(), "ALSCL-tmb")
  expect_identical(ALSCL:::.acl_session_folder(), session)
  own <- file.path(tempdir(), "a folder of the user")
  for (checking in c(FALSE, TRUE))
    expect_identical(folder(own, checking = checking), list(path = own, default = FALSE))
  for (bad in list(NA_character_, "", c("a", "b"), character(), 1, TRUE))
    expect_error(folder(bad), "options(ALSCL.tmb.cache = ) must be the path of one folder.", fixed = TRUE)
  user <- withr::local_tempdir()
  withr::local_options(list(ALSCL.tmb.cache = NULL))
  withr::local_envvar(c(R_USER_CACHE_DIR = user, `_R_CHECK_PACKAGE_NAME_` = NA))
  expect_identical(folder(), list(path = file.path(user, "R", "ALSCL"), default = TRUE))
  # R CMD check must leave no files in the user's folders.
  withr::local_envvar(c(`_R_CHECK_PACKAGE_NAME_` = "ALSCL"))
  expect_identical(folder(), list(path = session, default = FALSE))
  # Asking for the folder does not create it.
  expect_length(entries(user), 0L)
})

test_that("a compiled model stays in the default folder and is loaded without compiling", {
  info <- ALSCL:::.acl_compile("ACL")
  folder <- local_default_folder(info)
  first <- ALSCL:::.acl_compile("ACL")
  expect_identical(folder$compiler$calls, 1L)
  expect_identical(first, kept_model(info, folder$default))
  expect_true(is_loaded(first$dll_path))
  # The template, its header and the library are kept; the object file is not,
  # and no build folder is left.
  expect_setequal(entries(dirname(first$dll_path)),
                  basename(c(info$cpp_path, "model_math.hpp", info$dll_path)))
  expect_identical(entries(folder$default), info$dll_name)
  expect_false(dir.exists(folder$session))
  # A later session, which has not loaded the library.
  dyn.unload(first$dll_path)
  expect_silent(second <- ALSCL:::.acl_compile("ACL", silent = FALSE))
  expect_identical(second, first)
  expect_true(is_loaded(first$dll_path))
  # A later fit of the same session.
  expect_silent(third <- ALSCL:::.acl_compile("ACL", silent = FALSE))
  expect_identical(third, first)
  expect_identical(folder$compiler$calls, 1L)
})

test_that("a compiled model in a folder set by the user is loaded without compiling", {
  info <- ALSCL:::.acl_compile("ACL")
  folder <- local_default_folder(info)
  own <- withr::local_tempdir()
  withr::defer(dyn.unload(kept_model(info, own)$dll_path))
  withr::local_options(list(ALSCL.tmb.cache = own))
  expect_identical(ALSCL:::.acl_compile("ACL"), kept_model(info, own))
  dyn.unload(kept_model(info, own)$dll_path)
  expect_identical(ALSCL:::.acl_compile("ACL"), kept_model(info, own))
  expect_identical(folder$compiler$calls, 1L)
  expect_identical(entries(own), info$dll_name)
  expect_false(dir.exists(folder$default))
  expect_false(dir.exists(folder$session))
})

test_that("a compiled model that does not load is replaced when the new one is ready", {
  info <- ALSCL:::.acl_compile("ACL")
  folder <- local_default_folder(info)
  copy_build <- ALSCL:::.acl_build
  dir.create(file.path(folder$default, info$dll_name), recursive = TRUE)
  kept <- kept_model(info, folder$default)
  writeLines("not a library", kept$dll_path)
  writeLines("an old template", kept$cpp_path)
  # When the compiler fails, the old files stay: the library may load again
  # later, for example after the compiler module of a cluster was loaded.
  testthat::with_mocked_bindings(
    expect_error(ALSCL:::.acl_compile("ACL"), "the compiler failed"),
    .acl_build = function(...) stop("the compiler failed"), .package = "ALSCL")
  expect_identical(readLines(kept$dll_path), "not a library")
  expect_identical(ALSCL:::.acl_compile("ACL"), kept)
  expect_identical(folder$compiler$calls, 1L)
  expect_true(is_loaded(kept$dll_path))
  expect_identical(readLines(kept$cpp_path), readLines(info$cpp_path))
  # Another R process may still use the old library, so it stays for one day
  # under the name of a build folder.
  old <- setdiff(entries(folder$default), info$dll_name)
  expect_match(old, paste0("^\\.build-", info$dll_name, "-[0-9a-f]+$"))
  expect_identical(readLines(file.path(folder$default, old, basename(kept$dll_path))), "not a library")
  clean <- function() ALSCL:::.acl_remove_old_models(folder$default, keep = info$dll_name)
  expect_length(clean(), 0L)
  Sys.setFileTime(file.path(folder$default, old), Sys.time() - 2 * 86400)
  expect_identical(clean(), old)
  expect_identical(entries(folder$default), info$dll_name)
})

test_that("a library that another process installs while this one compiles is used or replaced", {
  info <- ALSCL:::.acl_compile("ACL")
  folder <- local_default_folder(info)
  copy_build <- ALSCL:::.acl_build
  library_file <- basename(info$dll_path)
  # The other process puts its library into the folder during the compilation.
  # Its template is another file, which shows whose model is in the folder.
  other <- function(root, contents = NULL) {
    testthat::local_mocked_bindings(.acl_build = function(...) {
      dir.create(file.path(root, info$dll_name), recursive = TRUE, showWarnings = FALSE)
      to <- file.path(root, info$dll_name, library_file)
      if (is.null(contents)) file.copy(info$dll_path, to, overwrite = TRUE) else writeLines(contents, to)
      writeLines("other process", file.path(root, info$dll_name, basename(info$cpp_path)))
      copy_build(...)
    }, .package = "ALSCL")
    ALSCL:::.acl_compile("ACL")
  }
  whose <- function(root) readLines(file.path(root, info$dll_name, basename(info$cpp_path)))[1L]
  # Each case has a new folder, either the default folder or one of the user.
  # Linux can keep a C++ library in memory after dyn.unload(). A file that then
  # takes its place under the same path is not read, so that a library that does
  # not load would seem to load.
  top <- withr::local_tempdir()
  withr::defer(for (path in loaded_paths()) if (startsWith(path, normalizePath(top, winslash = "/")))
    dyn.unload(path))
  new_folder <- function(default) {
    path <- tempfile("case-", tmpdir = top)
    options(ALSCL.tmb.cache = if (!default) path)
    if (!default) return(path)
    Sys.setenv(R_USER_CACHE_DIR = path)
    tools::R_user_dir("ALSCL", "cache")
  }
  for (default in c(TRUE, FALSE)) {
    # The folder is empty, or it holds a library that does not load.
    for (before in c(FALSE, TRUE)) {
      root <- new_folder(default)
      if (before) {
        dir.create(file.path(root, info$dll_name), recursive = TRUE)
        writeLines("not a library", file.path(root, info$dll_name, library_file))
      }
      expect_identical(other(root), kept_model(info, root))
      expect_true(is_loaded(kept_model(info, root)$dll_path))
      expect_identical(whose(root), "other process")
      expect_identical(entries(root), info$dll_name)
    }
    # The library of the other process does not load here.
    root <- new_folder(default)
    expect_identical(other(root, "not a library"), kept_model(info, root))
    expect_true(is_loaded(kept_model(info, root)$dll_path))
    expect_identical(whose(root), readLines(info$cpp_path)[1L])
    aside <- setdiff(entries(root), info$dll_name)
    expect_length(aside, 1L)
    expect_identical(readLines(file.path(root, aside, library_file)), "not a library")
  }
})

test_that("a copy that is not complete is not installed", {
  same <- ALSCL:::.acl_same_files
  a <- withr::local_tempfile(lines = c("first", "second"))
  b <- withr::local_tempfile(lines = c("first", "second"))
  expect_true(same(a, b))
  expect_true(same(c(a, b), c(b, a)))
  writeLines("first", b)
  expect_false(same(a, b))
  writeLines(c("first", "socond"), b)
  expect_false(same(a, b))
  expect_false(same(a, paste0(b, "-missing")))

  info <- ALSCL:::.acl_compile("ACL")
  folder <- local_default_folder(info)
  incomplete <- function(a, b) !grepl("/R/ALSCL/", chartr("\\", "/", a[1L]), fixed = TRUE) && same(a, b)
  testthat::local_mocked_bindings(.acl_same_files = incomplete, .acl_session_only = function(path) FALSE,
                                  .package = "ALSCL")
  messages <- capture_messages(model <- ALSCL:::.acl_compile("ACL", silent = FALSE))
  expect_identical(model, kept_model(info, folder$session))
  expect_match(messages[2L], paste0("could not be kept in .*/R/ALSCL \\(the copy is not complete, for example ",
                                    "because the disk is full\\)\\. It is available in this session only"))
  expect_length(entries(folder$default), 0L)
})

test_that("the name of a folder is not read as a pattern", {
  info <- ALSCL:::.acl_compile("ACL")
  folder <- local_default_folder(info)
  top <- withr::local_tempdir()
  # As a pattern, "run[1]" is the name of the folder "run1".
  own <- file.path(top, "run[1]"); similar <- file.path(top, "run1")
  for (root in c(own, similar)) dir.create(file.path(root, info$dll_name), recursive = TRUE)
  other <- file.path(similar, info$dll_name, "model of another folder")
  writeLines("model", other)
  withr::local_options(list(ALSCL.tmb.cache = own))
  # The folder of an interrupted build is removed first, and then the new model,
  # because it does not load.
  writeLines("part", file.path(own, info$dll_name, "part of a build"))
  testthat::local_mocked_bindings(.acl_load_model = function(lib) "Operation not permitted", .package = "ALSCL")
  expect_error(ALSCL:::.acl_compile("ACL"), "Operation not permitted")
  expect_length(entries(own), 0L)
  expect_true(file.exists(other))
})

test_that("the folder of the session replaces a default folder that cannot be written", {
  info <- ALSCL:::.acl_compile("ACL")
  folder <- local_default_folder(info)
  # A file in the place of the folder. No user can write into it, the
  # administrator included, and this also holds on Windows.
  dir.create(dirname(dirname(folder$default)), recursive = TRUE)
  writeLines("a file", dirname(folder$default))
  forget <- function() {
    dyn.unload(kept_model(info, folder$session)$dll_path)
    unlink(folder$session, recursive = TRUE)
  }
  expect_silent(model <- ALSCL:::.acl_compile("ACL"))
  expect_identical(model, kept_model(info, folder$session))
  expect_true(is_loaded(model$dll_path))
  forget()
  # The message appears once in a session.
  messages <- capture_messages(ALSCL:::.acl_compile("ACL", silent = FALSE))
  expect_length(messages, 2L)
  expect_identical(messages[1L], sprintf("Compiling the ACL model with %s for this session.\n",
                                         ALSCL:::.acl_framework("ACL")))
  expect_match(messages[2L], paste0("^The compiled model could not be kept in .*/R/ALSCL ",
                                    "\\(.+\\)\\. It is available in this session only\\.\n$"))
  forget()
  expect_identical(capture_messages(ALSCL:::.acl_compile("ACL", silent = FALSE)), messages[1L])
  # Later fits of the session find the model in the folder of the session.
  expect_silent(ALSCL:::.acl_compile("ACL", silent = FALSE))
  expect_identical(folder$compiler$calls, 3L)
  expect_identical(readLines(dirname(folder$default)), "a file")
})

test_that("the folder of the session replaces a default folder whose libraries do not load", {
  info <- ALSCL:::.acl_compile("ACL")
  folder <- local_default_folder(info)
  load_model <- ALSCL:::.acl_load_model
  # As on a file system that does not allow programs to run.
  testthat::local_mocked_bindings(.acl_load_model = function(lib) {
    if (startsWith(lib, normalizePath(folder$default, winslash = "/"))) "Operation not permitted" else load_model(lib)
  }, .acl_session_only = function(path) FALSE, .package = "ALSCL")
  messages <- capture_messages(model <- ALSCL:::.acl_compile("ACL", silent = FALSE))
  expect_identical(model, kept_model(info, folder$session))
  expect_match(messages[1L], "The compiled model is kept in .*/R/ALSCL for later sessions\\.\n$")
  expect_match(messages[2L], "could not be kept in .*/R/ALSCL \\(Operation not permitted\\)\\. It is available")
  # The model that did not load is removed. alscl_speed_info() names the folder in use.
  expect_length(entries(folder$default), 0L)
  speed <- alscl_speed_info()
  expect_match(speed$value[speed$item == "folder for compiled models"], "/session$")
})

test_that("a folder set by the user is never replaced by another folder", {
  info <- ALSCL:::.acl_compile("ACL")
  folder <- local_default_folder(info)
  file <- withr::local_tempfile(lines = "a file")
  withr::local_options(list(ALSCL.tmb.cache = file))
  error <- tryCatch(ALSCL:::.acl_compile("ACL"), error = conditionMessage)
  expect_match(error, paste("Could not keep the compiled model in", file), fixed = TRUE)
  expect_match(error, paste0(": .+\\. Check that the folder set by options\\(ALSCL\\.tmb\\.cache = \\) ",
                             "is writable\\.$"))
  # The folder is tested before the compiler runs.
  expect_identical(folder$compiler$calls, 0L)
  expect_false(dir.exists(folder$default))
  expect_false(dir.exists(folder$session))
  # A model in the folder of the session is not used instead.
  own <- withr::local_tempdir()
  withr::local_options(list(ALSCL.tmb.cache = own))
  dir.create(folder$session)
  file.copy(dirname(info$dll_path), folder$session, recursive = TRUE)
  load_model <- ALSCL:::.acl_load_model
  testthat::local_mocked_bindings(.acl_load_model = function(lib) {
    if (startsWith(lib, normalizePath(own, winslash = "/"))) "Operation not permitted" else load_model(lib)
  }, .package = "ALSCL")
  expect_error(ALSCL:::.acl_compile("ACL"),
               paste0("^Could not load the compiled model .*", info$dll_name, ".*: Operation not permitted$"))
  expect_identical(folder$compiler$calls, 1L)
  expect_length(entries(own), 0L)
})

test_that("the message before compiling names the library and the folder", {
  info <- ALSCL:::.acl_compile("ACL")
  folder <- local_default_folder(info)
  framework <- ALSCL:::.acl_framework("ACL")
  # Every folder of the tests lies in the temporary folder, whose files are
  # removed when the session ends.
  expect_identical(capture_messages(ALSCL:::.acl_compile("ACL", silent = FALSE)),
                   paste0("Compiling the ACL model with ", framework, " for this session.\n"))
  dyn.unload(kept_model(info, folder$default)$dll_path)
  unlink(folder$default, recursive = TRUE)
  testthat::local_mocked_bindings(.acl_session_only = function(path) FALSE, .package = "ALSCL")
  expect_identical(capture_messages(ALSCL:::.acl_compile("ACL", silent = FALSE)),
                   paste0("Compiling the ACL model with ", framework, ". The compiled model is kept in ",
                          ALSCL:::.acl_short_path(folder$default), " for later sessions.\n"))
})

test_that("paths in messages are shortened and folders of the session are recognized", {
  short <- ALSCL:::.acl_short_path
  home <- chartr("\\", "/", path.expand("~"))
  expect_identical(short(file.path(path.expand("~"), "cache", "ALSCL")), "~/cache/ALSCL")
  expect_identical(short(paste0(home, "-other/ALSCL")), paste0(home, "-other/ALSCL"))
  expect_identical(short("Z:\\cache\\ALSCL"), "Z:/cache/ALSCL")
  only <- ALSCL:::.acl_session_only
  expect_true(only(tempdir()))
  expect_true(only(ALSCL:::.acl_session_folder()))
  expect_true(only(file.path(normalizePath(tempdir()), "a new folder")))
  expect_false(only(paste0(tempdir(), "-other")))
  expect_false(only(home))
})

test_that("models not used for 90 days are removed from the default folder, old build folders from both", {
  info <- ALSCL:::.acl_compile("ACL")
  folder <- local_default_folder(info)
  age <- function(path, days) Sys.setFileTime(path, Sys.time() - days * 86400)
  old_builds <- c(".build-ACL_0123456789ab-16f7b", ".build-16f7c")
  fill <- function(root) {
    model <- function(name, days) {
      dir.create(file.path(root, name), recursive = TRUE)
      cpp <- file.path(root, name, paste0(name, ".cpp"))
      writeLines("template", cpp); age(cpp, days)
    }
    model("ACL_0123456789ab", 91); model("ALSCL_0123456789ab", 300); model("ALSCL_0123456789ac", 89)
    # Names that ALSCL does not give.
    model("ACL_notes", 300); model("My_ACL_0123456789ab", 300); model("ACL_0123456789abc", 300)
    for (name in c("notes.txt", "ACL_0123456789ad.cpp")) {
      writeLines("keep", file.path(root, name)); age(file.path(root, name), 300)
    }
    for (name in c(old_builds, ".build-ACL_0123456789ab-16f7a", ".build-other", ".other")) {
      dir.create(file.path(root, name)); age(file.path(root, name), if (endsWith(name, "16f7a")) 0.5 else 2)
    }
    entries(root)
  }
  before <- fill(folder$default)
  removed <- c("ACL_0123456789ab", "ALSCL_0123456789ab", old_builds)
  expect_true(all(removed %in% before))
  model <- ALSCL:::.acl_compile("ACL")
  expect_setequal(entries(folder$default), c(setdiff(before, removed), info$dll_name))
  # The model just added stays, whatever the time of its file.
  age(model$cpp_path, 300)
  expect_length(ALSCL:::.acl_remove_old_models(folder$default, keep = info$dll_name), 0L)
  # No model is removed from a folder of the user.
  own <- file.path(withr::local_tempdir(), "own")
  before <- fill(own)
  withr::local_options(list(ALSCL.tmb.cache = own))
  withr::defer(dyn.unload(kept_model(info, own)$dll_path))
  ALSCL:::.acl_compile("ACL")
  expect_setequal(entries(own), c(setdiff(before, old_builds), info$dll_name))
})

test_that("a model of the default folder records the time of its last use once a day", {
  info <- ALSCL:::.acl_compile("ACL")
  folder <- local_default_folder(info)
  hours <- function(path) as.numeric(difftime(Sys.time(), file.mtime(path), units = "hours"))
  model <- ALSCL:::.acl_compile("ACL")
  Sys.setFileTime(model$cpp_path, Sys.time() - 60 * 86400)
  ALSCL:::.acl_compile("ACL")
  expect_lt(hours(model$cpp_path), 1)
  Sys.setFileTime(model$cpp_path, Sys.time() - 12 * 3600)
  ALSCL:::.acl_compile("ACL")
  expect_equal(hours(model$cpp_path), 12, tolerance = 0.01)
  # Files in a folder of the user keep their time.
  withr::local_options(list(ALSCL.tmb.cache = folder$default))
  Sys.setFileTime(model$cpp_path, Sys.time() - 60 * 86400)
  ALSCL:::.acl_compile("ACL")
  expect_equal(hours(model$cpp_path), 60 * 24, tolerance = 0.01)
})
