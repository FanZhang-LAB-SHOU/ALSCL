# Run the R code of the website and record what it prints and draws.
#
# Usage, from the repository root (needs jsonlite and pkgload, and the Python
# environment of website/README.md as `python3` or in ALSCL_DOCS_PYTHON):
#   Rscript scripts/record_manual_outputs.R                  # every page
#   Rscript scripts/record_manual_outputs.R articles/speed reference/run_acl
#   Rscript scripts/record_manual_outputs.R --jobs 3
# Each article runs in an R process of its own, block by block in the order of
# the page, inside a temporary folder that holds copies of docs/data and
# scripts/. Objects that a page takes from an earlier page are made first by
# the "before" code of website/outputs/plan.json. The same file lists the
# blocks that are not run, with the reason, and the lines and plots to show.
# Calls that install packages are never run.
#
# The models are compiled once, in the folder ALSCL_MANUAL_CACHE (default: a
# temporary folder). Each R process starts with a copy of the two models of the
# default settings, in a folder that takes the place of the user's folder for
# compiled models, so that a page shows the same files in any order of the pages.
# Reference pages also have the models of the library that is not the default, so
# that their results are free of compiler output.
# In the recorded text this folder has the name of the default folder on macOS.
#
# Writes website/outputs/<page>.json and docs/figures/manual/*.png (300 dpi),
# which scripts/shrink_figures.py then makes smaller (needs Pillow in Python).
# It replaces files but deletes none; website/check.py names a plot that no page
# uses any more. Run scripts/inventory_manual_figures.py afterwards.
args <- commandArgs(trailingOnly = TRUE)
python <- Sys.getenv("ALSCL_DOCS_PYTHON", "python3")
child <- length(args) && args[1] == "--child"

source("scripts/checkout_guard.R")
suppressMessages(use_checkout_alscl())
source("scripts/plot_helpers.R")
root <- normalizePath(".")
settings <- list(width = 80, scipen = 100, digits = 7, cli.num_colors = 1L, crayon.enabled = FALSE,
                 useFancyQuotes = FALSE)

# ---- One expression ----------------------------------------------------------
# Printed text, messages and warnings in the order in which they appear, and
# the value when it is a plot.
run_expression <- function(expr, env) {
  file <- tempfile(); con <- file(file, open = "wt", encoding = "UTF-8")
  sink(con)
  open <- TRUE
  close_sink <- function() if (open) { sink(); close(con); open <<- FALSE }
  on.exit(close_sink())
  plot <- NULL
  warned <- character()
  withCallingHandlers({
    value <- withVisible(eval(expr, env))
    if (value$visible) {
      if (inherits(value$value, "ggplot")) plot <- value$value
      else print(value$value)
    }
  }, message = function(m) {
    cat(conditionMessage(m)); invokeRestart("muffleMessage")
  }, warning = function(w) {
    warned <<- c(warned, conditionMessage(w)); invokeRestart("muffleWarning")
  })
  if (length(warned)) cat("Warning message:\n", paste0(unique(warned), "\n"), sep = "")
  close_sink()
  list(text = readLines(file, encoding = "UTF-8", warn = FALSE), plot = plot)
}

# ---- One page ----------------------------------------------------------------
installs <- "install\\.packages|install_github|install_version"
# Fits are deterministic: the same call on the same bundle is computed once per process.
fits <- new.env()
fit_call <- "^(a|b|ra|rb) <- (run|retro)_(acl|alscl)\\(x, (nyear = 3, )?silent = TRUE\\)$"
remember <- function(expr, code, env) {
  if (!grepl(fit_call, code) || !identical(env$x, ALSCL::YTF_example) ||
      !is.null(getOption("ALSCL.tmb.cache")) || !identical(getOption("ALSCL.framework", "auto"), "auto"))
    return(FALSE)
  if (is.null(fits[[code]])) fits[[code]] <- eval(expr[[3]], env)
  assign(as.character(expr[[2]]), fits[[code]], envir = env)
  TRUE
}
record_page <- function(page, blocks, plan) {
  folder <- tempfile("page-"); dir.create(folder)
  folder <- normalizePath(folder)
  dir.create(file.path(folder, "docs"))
  file.copy(file.path(root, "docs", "data"), file.path(folder, "docs"), recursive = TRUE)
  file.copy(file.path(root, "scripts"), folder, recursive = TRUE)
  dir.create(file.path(folder, "my_data"))
  file.copy(file.path(root, "docs", "data", c("data.CatL.csv", "data.wgt.csv", "data.mat.csv")),
            file.path(folder, "my_data"))
  for (name in c("my_survey.xlsx", "survey.xlsx"))
    file.copy(file.path(root, "docs", "data", "ALSCL_Data_Entry_Example.xlsx"), file.path(folder, name))
  old <- setwd(folder); on.exit(setwd(old))
  saved <- options(settings); on.exit(options(saved), add = TRUE)
  suppressMessages(ALSCL::acl_theme_reset())
  env <- new.env(parent = globalenv())
  for (code in plan$before) for (expr in parse(text = code)) {
    text <- paste(deparse(expr, width.cutoff = 500L), collapse = "\n")
    if (!remember(expr, text, env)) invisible(utils::capture.output(suppressMessages(eval(expr, env))))
  }
  stem <- gsub("/", "-", sub("^(articles|reference)/", "", page))
  figures <- 0L
  recorded <- lapply(blocks, function(block) {
    out <- list(id = block$id, lines = as.list(block$lines), results = list())
    if (!is.null(block$skip)) return(c(out, skip = block$skip))
    exprs <- parse(text = block$lines, keep.source = TRUE)
    ends <- vapply(attr(exprs, "srcref"), function(s) s[3], 1L)
    drawn <- 0L
    for (i in seq_along(exprs)) {
      code <- paste(as.character(attr(exprs, "srcref")[[i]]), collapse = "\n")
      if (grepl(installs, code) || remember(exprs[[i]], code, env)) next
      result <- tryCatch(run_expression(exprs[[i]], env), error = function(e)
        stop(page, ", block ", block$id, ", ", code, ": ", conditionMessage(e), call. = FALSE))
      text <- gsub(folder, ".", sub("[[:space:]]+$", "", result$text), fixed = TRUE)
      # TMB prints this line when the user has compiler settings of their own.
      text <- text[!startsWith(text, "Note: Using Makevars in ")]
      for (path in unique(c(user_cache, normalizePath(user_cache))))
        text <- gsub(path, "~/Library/Caches/org.R-project.R", text, fixed = TRUE)
      while (length(text) && !nzchar(text[length(text)])) text <- text[-length(text)]
      text <- gsub(normalizePath(tempdir()), "tempdir", gsub(tempdir(), "tempdir", text, fixed = TRUE), fixed = TRUE)
      if (length(text)) {
        more <- max(0L, length(text) - block$max_lines)
        # One extra line costs as much space as saying that it is left out.
        if (more == 1L) more <- 0L
        out$results[[length(out$results) + 1L]] <- c(list(after = ends[i],
          text = as.list(utils::head(text, length(text) - more))), if (more) list(more = more))
      }
      if (!is.null(result$plot)) {
        drawn <- drawn + 1L
        if (identical(block$plots, "all") || drawn %in% unlist(block$plots)) {
          figures <<- figures + 1L
          name <- sprintf("%s-%d.png", stem, figures)
          suppressMessages(save_grid_free_plot(file.path(root, "docs/figures/manual", name), result$plot))
          out$results[[length(out$results) + 1L]] <- list(after = ends[i], figure = name,
            code = gsub("\\s+", " ", code))
        }
      }
    }
    message(sprintf("%s, block %s: %d results, %d plots drawn, %d shown", page, block$id,
      length(out$results), drawn, sum(vapply(out$results, function(r) !is.null(r$figure), NA))))
    out
  })
  environment <- list(ALSCL = as.character(utils::packageVersion("ALSCL")),
    R = as.character(getRversion()), TMB = as.character(utils::packageVersion("TMB")),
    system = switch(Sys.info()[["sysname"]], Darwin = "macOS", Sys.info()[["sysname"]]))
  text <- jsonlite::toJSON(list(page = page, environment = environment, blocks = recorded),
                           auto_unbox = TRUE, pretty = 1, null = "null")
  private <- c(path.expand("~"), Sys.info()[["user"]], "/private/", "/var/folders/")
  found <- private[vapply(private, grepl, NA, x = text, fixed = TRUE)]
  if (length(found)) stop(page, ": the output contains a local path or name: ", paste(found, collapse = ", "))
  target <- file.path(root, "website/outputs", paste0(page, ".json"))
  dir.create(dirname(target), recursive = TRUE, showWarnings = FALSE)
  writeLines(enc2utf8(text), target, useBytes = TRUE)
}

plan <- jsonlite::fromJSON("website/outputs/plan.json", simplifyVector = FALSE)$pages
if (child) {
  pages <- jsonlite::fromJSON(args[2], simplifyVector = FALSE)
  # The folder is outside the temporary folder of this process, as the user's folder is.
  user_cache <- tempfile("user-cache-", tmpdir = dirname(args[2]))
  dir.create(user_cache)
  models <- if (all(startsWith(args[-(1:2)], "reference/"))) "models-reference" else "models"
  file.copy(file.path(dirname(args[2]), models, "R"), user_cache, recursive = TRUE)
  Sys.setenv(R_USER_CACHE_DIR = user_cache)
  failed <- FALSE
  for (page in args[-(1:2)]) tryCatch(record_page(page, pages[[page]], plan[[page]]), error = function(e) {
    message("Error: ", conditionMessage(e)); failed <<- TRUE
  })
  quit(save = "no", status = as.integer(failed))
}

# ---- Driver ------------------------------------------------------------------
jobs <- 1L
if (length(at <- which(args == "--jobs"))) { jobs <- as.integer(args[at + 1L]); args <- args[-c(at, at + 1L)] }
listing <- tempfile(fileext = ".json")
if (system2(python, "website/example_output.py", stdout = listing) != 0L) stop("Could not list the code of the pages.")
pages <- jsonlite::fromJSON(listing, simplifyVector = FALSE)
wanted <- if (length(args)) args else names(pages)
if (length(bad <- setdiff(wanted, names(pages)))) stop("No such page: ", paste(bad, collapse = ", "))
dir.create("docs/figures/manual", recursive = TRUE, showWarnings = FALSE)
# Reference pages share the fits of the setup code, so several run in one process.
reference <- grepl("^reference/", wanted)
groups <- c(as.list(wanted[!reference]),
            unname(split(wanted[reference], ceiling(seq_len(sum(reference)) / 14))))
options(ALSCL.tmb.cache = Sys.getenv("ALSCL_MANUAL_CACHE", tempfile("cache-")))
compiled <- function(...) dirname(ALSCL:::.acl_compile(...)$dll_path)
copy_models <- function(folder, models) {
  copies <- file.path(tempdir(), folder, "R", "ALSCL")
  dir.create(copies, recursive = TRUE)
  if (!all(file.copy(models, copies, recursive = TRUE))) stop("Could not copy the compiled models.")
}
defaults <- c(compiled("ACL"), compiled("ALSCL"))
copy_models("models", defaults)
if (any(reference)) copy_models("models-reference", c(defaults, compiled("ACL", "TMBad"), compiled("ALSCL", "CppAD")))
logs <- file.path(tempdir(), sprintf("log-%d.txt", seq_along(groups)))
status <- unlist(parallel::mclapply(seq_along(groups), function(i) system2(file.path(R.home("bin"), "Rscript"),
  shQuote(c("scripts/record_manual_outputs.R", "--child", listing, groups[[i]])),
  stdout = logs[i], stderr = logs[i]), mc.cores = jobs, mc.preschedule = FALSE))
for (i in seq_along(groups)) writeLines(grep("block|Error|rror in|stop", readLines(logs[i], warn = FALSE), value = TRUE))
figures <- unlist(lapply(wanted, function(page) {
  file <- file.path("website/outputs", paste0(page, ".json"))
  if (file.exists(file)) lapply(jsonlite::fromJSON(file, simplifyVector = FALSE)$blocks,
    function(block) lapply(block$results, function(result) result$figure))
}))
if (length(figures) && system2(python, shQuote(c("scripts/shrink_figures.py", file.path("docs/figures/manual", figures)))) != 0L)
  message("The figures were not made smaller: install Pillow and run scripts/shrink_figures.py docs/figures/manual/*.png")
if (any(status != 0L)) stop("Failed: ", paste(unlist(groups[status != 0L]), collapse = ", "))
