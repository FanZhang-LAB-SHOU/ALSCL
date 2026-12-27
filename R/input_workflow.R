# Fully evaluate the original run_* formals without fitting. In particular,
# nstarts = ncores follows the final override, and named NULL entries survive.
# `caller` is the exported function that the user called (see
# .acl_bundle_args()).
.acl_resolved_args <- function(x, model, overrides = list(), caller = NULL) {
  model <- .acl_match_choice(model, c("acl", "alscl"), "model", partial = TRUE)
  fun <- if (model == "acl") run_acl else run_alscl
  args <- .acl_bundle_args(x, model, overrides, caller = caller)
  frame <- list2env(args, parent = environment(fun))
  defaults <- formals(fun)
  for (nm in setdiff(names(defaults), names(args)))
    assign(nm, eval(defaults[[nm]], envir = frame), envir = frame)
  resolved <- mget(names(defaults), envir = frame, inherits = FALSE)
  attr(resolved, "acl_t0_sources") <- attr(args, "acl_t0_sources")
  resolved
}

.acl_input_list <- function(x, label, allowed = NULL) {
  if (!is.list(x) || is.data.frame(x) || (length(x) &&
      (is.null(names(x)) || anyNA(names(x)) || any(!nzchar(names(x))) ||
       anyDuplicated(names(x)))))
    stop(label, " must be a list with unique, non-empty names.", call. = FALSE)
  if (!is.null(allowed) && length(setdiff(names(x), allowed)))
    stop(label, " contains unknown arguments: ",
         paste(setdiff(names(x), allowed), collapse = ", "), call. = FALSE)
  x
}

.acl_numeric_survey_table <- function(x, label) {
  if (length(dim(x)) != 2L || ncol(x) < 3L || nrow(x) < 2L)
    stop(label, " requires a label column, two time columns and two length bins.",
         call. = FALSE)
  x <- as.data.frame(x, stringsAsFactors = FALSE, check.names = FALSE)
  header <- names(x)
  # A data frame whose names were removed has no time labels. (A matrix
  # without column names has the names V1, V2, ... here; .acl_input_tables()
  # gives the same message for it.)
  if (is.null(header)) .acl_time_label_values(NULL, ncol(x) - 1L, label)
  # Each message names the table and the column or row, so that the cell can
  # be found in the file.
  unnamed <- which(is.na(header) | !nzchar(trimws(header)))
  if (length(unnamed))
    stop(label, ": column ", unnamed[1L], " has no name in the header row",
         if (unnamed[1L] > 1L) paste0(" (it follows the column ", header[unnamed[1L] - 1L], ")"),
         ". Give every time column a time label, or delete the column.", call. = FALSE)
  repeated <- which(duplicated(header))
  if (length(repeated))
    stop(label, ": the column name ", header[repeated[1L]], " appears more than once (columns ",
         .acl_word_list(which(header == header[repeated[1L]])), "). Every time column needs its own label.",
         call. = FALSE)
  labels <- trimws(as.character(x[[1L]]))
  missing <- which(is.na(labels) | !nzchar(labels))
  if (length(missing)) {
    i <- missing[1L]
    cells <- trimws(vapply(x[i, -1L], function(v) as.character(v)[1L], character(1)))
    empty <- all(is.na(cells) | cells %in% c("", "NA"))
    stop(label, ": row ", i, " below the header row",
         if (i > 1L && !is.na(labels[i - 1L])) paste0(" (after length bin ", labels[i - 1L], ")"),
         if (empty) " is empty. Delete empty rows inside the table." else
           " has values but no length label in the first column.", call. = FALSE)
  }
  repeated <- which(duplicated(labels))
  if (length(repeated))
    stop(label, ": the length label \"", labels[repeated[1L]], "\" appears more than once (rows ",
         .acl_word_list(which(labels == labels[repeated[1L]])), " below the header row).", call. = FALSE)
  x[[1L]] <- labels
  # A cell that is not a number stops here, with the length bin, the time
  # step and the value.
  .acl_numeric_matrix(x[-1L], label, labels)
  for (i in seq.int(2L, ncol(x))) {
    # Preserve native floating-point observations exactly. A round-trip through
    # as.character() can discard significant digits and alter a fitted result.
    if (is.numeric(x[[i]]) && !is.complex(x[[i]])) next
    old <- trimws(as.character(x[[i]]))
    old[is.na(old) | old %in% c("", "NA")] <- NA_character_
    x[[i]] <- suppressWarnings(as.numeric(old))
  }
  x
}

# Weights and maturity must be complete: the first cells (up to three) that
# are missing or out of range, as "length bin 14, time step 2003: NA", for
# the messages of the readers and the fitting functions.
.acl_check_biology <- function(weight, maturity, labels) {
  cells <- function(values, bad) {
    where <- which(bad, arr.ind = TRUE)
    times <- sub("^X", "", colnames(values) %||% as.character(seq_len(ncol(values))))
    shown <- utils::head(seq_len(nrow(where)), 3L)
    text <- vapply(shown, function(k) paste0("length bin ", trimws(as.character(labels[where[k, 1L]])),
      ", time step ", times[where[k, 2L]], ": ", format(values[where[k, 1L], where[k, 2L]])), character(1))
    more <- nrow(where) - length(shown)
    paste0(paste(text, collapse = "; "), if (more > 0L) paste0("; and ", more, " more cell", if (more > 1L) "s"))
  }
  bad <- !is.finite(weight) | weight < 0
  if (any(bad))
    stop("Weights must be finite and nonnegative. data.wgt has ", cells(weight, bad), ".", call. = FALSE)
  bad <- !is.finite(maturity) | maturity < 0 | maturity > 1
  if (any(bad))
    stop("Maturity must be finite and in [0, 1]. data.mat has ", cells(maturity, bad), ".", call. = FALSE)
  invisible(TRUE)
}

# Read the header as data. Otherwise read.csv() can silently use length
# labels as row names when a record has one more field than the header.
# count.fields() counts quoted commas correctly and reports a multiline
# record's width on its last line only.
.acl_read_csv_table <- function(path) {
  widths <- utils::count.fields(path, sep = ",", quote = '"', comment.char = "",
                                blank.lines.skip = FALSE)
  widths <- widths[!is.na(widths)]
  if (!length(widths) || widths[1L] == 0L)
    stop(basename(path), " has no header row. Give the length label and one name per time step.",
         call. = FALSE)
  x <- utils::read.csv(path, header = FALSE, col.names = seq_len(max(widths)),
                       row.names = NULL, colClasses = "character", na.strings = c("", "NA"),
                       blank.lines.skip = FALSE)
  if (nrow(x) != length(widths))
    stop("Cannot read the rows of ", basename(path), ". Check the quotation marks and commas.",
         call. = FALSE)

  # Ignore formatting outside the table. Subset only once and assign the
  # original header afterwards: [.data.frame would make duplicate names
  # unique, hiding repeated time labels and inventing names for empty columns.
  last <- vapply(x, function(v) {
    filled <- which(!is.na(v) & !trimws(v) %in% c("", "NA"))
    if (length(filled)) filled[length(filled)] else 0L
  }, integer(1))
  rows <- seq_len(max(1L, last))[-1L]
  cols <- seq_len(max(1L, which(last > 0L)))
  header <- unlist(x[1L, cols, drop = FALSE], use.names = FALSE)
  # Only trailing blank fields beyond the table may be omitted. Within
  # the table, filling a short row at the end can shift an observation to
  # the wrong time step. Leave empty interior rows to the table checks.
  short <- rows[widths[rows] < length(cols) & widths[rows] > 0L]
  if (length(short)) {
    i <- short[1L]
    stop(basename(path), ": row ", i - 1L, " below the header has ", widths[i],
         " fields. Expected ", length(cols), " including the length label. ",
         "Keep the commas around a missing survey value or write NA.", call. = FALSE)
  }
  x <- x[rows, cols, drop = FALSE]
  names(x) <- header
  rownames(x) <- NULL
  x
}

.acl_input_tables <- function(tables) {
  required <- c("data.CatL", "data.wgt", "data.mat")
  .acl_input_list(tables, "tables", required)
  if (!all(required %in% names(tables)))
    stop("Three input tables are required: data.CatL, data.wgt and data.mat.",
         call. = FALSE)
  # A matrix without column names has no time labels; its data frame copy
  # has the names V1, V2, ..., which are not the labels of the user.
  named <- !is.null(colnames(tables[["data.CatL"]]))
  tables <- stats::setNames(lapply(required, function(nm)
    .acl_numeric_survey_table(tables[[nm]], nm)), required)
  d <- tables$data.CatL
  for (nm in required[-1L]) {
    other <- tables[[nm]]
    if (!identical(dim(other), dim(d)) ||
        !identical(names(other)[-1L], names(d)[-1L]) ||
        !identical(other[[1L]], d[[1L]]))
      stop(.acl_table_mismatch(nm, names(other)[-1L], names(d)[-1L]), call. = FALSE)
  }
  .acl_survey_data(d)
  .acl_time_label_values(if (named) names(d)[-1L], ncol(d) - 1L)
  .acl_check_biology(as.matrix(tables$data.wgt[-1L]), as.matrix(tables$data.mat[-1L]), d[[1L]])
  tables
}

#' Read survey tables from three CSV files
#'
#' Read `data.CatL.csv`, `data.wgt.csv` and `data.mat.csv` from one directory.
#' The files are comma-separated, with points as decimal marks; a file
#' separated by semicolons or tabs, as spreadsheet programs write in some
#' locales, stops with a message that names it.
#' Each table has length labels in its first column and numeric time labels
#' in the remaining headers. Numbers stored as text or factors are converted
#' to numbers, and blank cells and `NA` are missing values. The tables keep
#' their row and column order. Rows below a table and columns to its right
#' that are completely empty, header included, are dropped: a spreadsheet
#' program writes them when cells next to the table carry formatting, and
#' [read_survey_excel()] does not import them either. Keep one field per
#' time step in each data row. For a missing middle observation, write
#' `10,1,,3` or `10,1,NA,3` under `LengthBin,2001,2002,2003`. A short
#' row such as `10,1,3` stops the import because the missing time step
#' is ambiguous. Add biological settings with [prepare_alscl_data()].
#' @param folder Directory containing the three CSV files.
#' @return A named list containing numeric data.CatL, data.wgt and data.mat
#'   tables. Missing time steps, weights and maturity values are not filled
#'   in.
#'   The weight and maturity tables must be complete; a missing value there
#'   is an error. Error messages name the table and the length bin or row,
#'   and for a cell also the time step and the value.
#' @seealso [prepare_alscl_data()], [check_alscl_data()]
#' @examples
#' # Write the three example tables as CSV files, then read them back
#' folder <- tempfile("survey")
#' dir.create(folder)
#' for (name in c("data.CatL", "data.wgt", "data.mat"))
#'   write.csv(YTF_example[[name]], file.path(folder, paste0(name, ".csv")),
#'             row.names = FALSE)
#' tables <- read_survey_csv(folder)
#' tables$data.CatL[1:3, 1:4]
#'
#' # Add the biological settings and check the input list before fitting
#' x <- prepare_alscl_data(tables, fit_args = YTF_example$fit_args)
#' check_alscl_data(x, "acl")$valid
#' unlink(folder, recursive = TRUE)
#' @export
read_survey_csv <- function(folder) {
  if (!is.character(folder) || length(folder) != 1L || is.na(folder) ||
      !dir.exists(folder))
    stop("folder must name an existing directory.", call. = FALSE)
  names <- c("data.CatL", "data.wgt", "data.mat")
  files <- file.path(folder, paste0(names, ".csv"))
  if (any(!file.exists(files)))
    stop("Missing survey CSV files: ",
         paste(basename(files[!file.exists(files)]), collapse = ", "), call. = FALSE)
  .acl_check_csv_separator(files)
  tables <- stats::setNames(lapply(files, .acl_read_csv_table), names)
  .acl_input_tables(tables)
}

# Stop at a CSV file whose first line has no comma but semicolons or tabs, as
# a spreadsheet program writes in locales with a decimal comma or when the
# tables are saved as text. utils::read.csv() would stop with an error that
# does not name the separator, or read the rows as one column.
.acl_check_csv_separator <- function(files) {
  found <- vapply(files, function(path) {
    first <- tryCatch(readLines(path, n = 1L, warn = FALSE), error = function(e) character())
    if (!length(first) || grepl(",", first, fixed = TRUE, useBytes = TRUE)) return("")
    if (grepl(";", first, fixed = TRUE, useBytes = TRUE)) return("semicolons")
    if (grepl("\t", first, fixed = TRUE, useBytes = TRUE)) return("tabs")
    ""
  }, character(1), USE.NAMES = FALSE)
  if (!any(nzchar(found))) return(invisible(NULL))
  parts <- vapply(intersect(c("semicolons", "tabs"), found), function(separator) {
    named <- basename(files)[found == separator]
    paste(.acl_word_list(named), if (length(named) > 1L) "are" else "is", "separated by", separator)
  }, character(1))
  stop(paste(parts, collapse = " and "), "; read_survey_csv() reads comma-separated files. ",
       "Save the tables as CSV with commas as separators and points as decimal marks.", call. = FALSE)
}

# Locate Excel errors and formulas without a saved result. readxl can
# import these cells as NA, which the survey tables read as missing
# observations. Only the zipped workbook formats (.xlsx, .xlsm) can be
# inspected; NULL means that the workbook could not be inspected.
.acl_excel_error_cells <- function(file, sheets) {
  tryCatch({
    parts <- utils::unzip(file, list = TRUE)$Name
    index <- c("xl/workbook.xml", "xl/_rels/workbook.xml.rels")
    if (!all(index %in% parts)) return(NULL)
    folder <- tempfile("alscl-workbook-")
    dir.create(folder)
    on.exit(unlink(folder, recursive = TRUE), add = TRUE)
    read_part <- function(part) {
      utils::unzip(file, files = part, exdir = folder)
      # A line break may separate the tag name from the first attribute.
      paste(readLines(file.path(folder, part), warn = FALSE, encoding = "UTF-8"), collapse = " ")
    }
    prefix <- "[A-Za-z_][A-Za-z0-9_.-]*:"
    tags <- function(text, element)
      regmatches(text, gregexpr(paste0("<(?:", prefix, ")?", element, "\\s[^>]*>"), text, perl = TRUE))[[1L]]
    attribute <- function(tag, name) {
      # XML permits either quote and whitespace around the equals sign.
      pattern <- paste0("\\s", name, "\\s*=\\s*(['\"])(.*?)\\1")
      found <- regmatches(tag, regexec(pattern, tag, perl = TRUE))
      vapply(found, function(m) if (length(m) == 3L) m[3L] else NA_character_, character(1))
    }
    sheet_tags <- tags(read_part(index[1L]), "sheet")
    relation_tags <- tags(read_part(index[2L]), "Relationship")
    sheet_names <- attribute(sheet_tags, "name")
    sheet_ids <- attribute(sheet_tags, paste0(prefix, "id"))
    targets <- stats::setNames(attribute(relation_tags, "Target"), attribute(relation_tags, "Id"))
    out <- stats::setNames(vector("list", length(sheets)), sheets)
    for (sheet in sheets) {
      target <- targets[[sheet_ids[match(sheet, sheet_names)]]]
      part <- if (startsWith(target, "/")) substring(target, 2L) else paste0("xl/", target)
      if (!part %in% parts) return(NULL)
      xml <- read_part(part)
      if (grepl("<!--", xml, fixed = TRUE)) xml <- gsub("<!--.*?-->", "", xml, perl = TRUE)
      cells <- tags(xml, "c")
      cells <- cells[grepl("\\st\\s*=\\s*(['\"])e\\1", cells, perl = TRUE)]
      references <- attribute(cells, "r")
      # Formula cells have an f element followed by a saved v element.
      # Never reach across a cell boundary to find another cell's value.
      ns <- paste0("(?:", prefix, ")?")
      if (grepl(paste0("<", ns, "f[\\s/>]"), xml, perl = TRUE)) {
        pattern <- paste0("<", ns, "c\\s[^>]*(?<!/)>\\s*<", ns,
                          "f(?=[\\s/>]).*?</", ns, "c\\s*>")
        formulas <- regmatches(xml, gregexpr(pattern, xml, perl = TRUE))[[1L]]
        saved <- grepl(paste0("<", ns, "v(?:\\s[^>]*)?(?<!/)>\\s*[^<\\s]"), formulas, perl = TRUE)
        invalid <- sub(">.*", "", formulas[!saved])
        references <- unique(c(references, attribute(invalid, "r")))
      }
      references[is.na(references)] <- "unknown cell"
      out[[sheet]] <- references
    }
    out
  }, error = function(e) NULL, warning = function(w) NULL)
}

# Stop at cells below the header row that hold dates or the values TRUE or
# FALSE. The tables are read as text, and readxl writes a date as its day
# number in Excel (45292 for 1 January 2024), which every later check
# accepts as a survey value. TRUE and FALSE, which the table checks reject
# as text, are reported here with their cells as well. The type of a cell
# decides, never its value: the number 45292 in a cell formatted as a
# number is kept. The sheets are read
# from cell A1, so that the position of a cell in the result gives its
# reference, for example data.CatL!B2; readxl drops empty leading rows and
# columns only when no range is given.
.acl_excel_typed_cells <- function(file, sheets) {
  kind_of <- function(v) {
    if (inherits(v, c("POSIXt", "Date"))) return("date")
    if (is.logical(v)) return(if (is.na(v)) "empty" else "logical")
    "other"
  }
  column_name <- function(j) {
    text <- ""
    while (j > 0) {
      text <- paste0(LETTERS[(j - 1L) %% 26L + 1L], text)
      j <- (j - 1L) %/% 26L
    }
    text
  }
  found <- character()
  for (sheet in sheets) {
    cells <- readxl::read_excel(file, sheet = sheet, col_names = FALSE, col_types = "list",
      range = readxl::cell_limits(c(1L, 1L), c(NA, NA)), .name_repair = "minimal")
    if (!nrow(cells) || !ncol(cells)) next
    kind <- matrix(unlist(lapply(cells, function(column) vapply(column, kind_of, character(1))),
                          use.names = FALSE), nrow(cells))
    header <- which(rowSums(kind != "empty") > 0L)[1L]
    if (is.na(header)) next
    typed <- matrix(kind %in% c("date", "logical"), nrow(kind)) & row(kind) > header
    if (!any(typed)) next
    where <- which(typed, arr.ind = TRUE)
    where <- where[order(where[, 1L], where[, 2L]), , drop = FALSE]
    found <- c(found, vapply(seq_len(nrow(where)), function(k) {
      i <- where[k, 1L]; j <- where[k, 2L]
      v <- cells[[j]][[i]]
      shown <- if (kind[i, j] == "logical") format(v) else paste("the date",
        if (inherits(v, "Date") || as.numeric(v) %% 86400 == 0) format(v, "%Y-%m-%d") else
          format(v, "%Y-%m-%d %H:%M"))
      paste0(sheet, "!", column_name(j), i, " (", shown, ")")
    }, character(1)))
  }
  if (!length(found)) return(invisible(NULL))
  shown <- paste(utils::head(found, 10L), collapse = ", ")
  if (length(found) > 10L) shown <- paste0(shown, " and ", length(found) - 10L, " more")
  stop("Cells of the survey tables hold dates or the values TRUE or FALSE instead of numbers: ", shown,
       ". Excel stores a date as a day number (45292 for 1 January 2024), which would be imported as ",
       "an observation, weight or maturity without a message. Enter these values as numbers and ",
       "format the cells as numbers or text.", call. = FALSE)
}

#' Read survey tables from an Excel workbook
#'
#' Reads the three survey tables from the sheets `data.CatL`, `data.wgt` and
#' `data.mat` of one workbook, with the same layout as [read_survey_csv()].
#' The tables are checked as they are read; the biological settings are added
#' afterwards with [prepare_alscl_data()]. The function requires the optional
#' package readxl.
#' @param file Path to an existing Excel workbook.
#' @return A named list containing the three numeric survey tables.
#' @details Only blank cells and `NA` are missing values. A cell that holds
#'   an Excel error value, such as `#DIV/0!` or `#N/A` from a formula, is an
#'   error, because readxl would otherwise import it as a missing value and
#'   the observation would be left out of the likelihood without a message. The
#'   error names the sheet and the cells. A formula without a saved result can
#'   also appear to be missing. Recalculate the workbook and save it before
#'   importing. A saved result of zero is retained. If the workbook cannot
#'   be inspected for these problems, the reader warns before importing.
#'   This check reads the workbook file
#'   directly and applies to the `.xlsx` and `.xlsm` formats; cells of a
#'   workbook in the older `.xls` format cannot be checked in this way.
#'
#'   Time labels stored as dates, for example 1 January 2000, would be read
#'   as the day numbers of Excel (36526), so a header row with a date is an
#'   error that names the sheet. Enter the time labels as numbers, for
#'   example 2000 or 2000.25. Below the header row, a cell formatted as a
#'   date, or a cell that holds TRUE or FALSE, is an error that names the
#'   sheet and the cell, for example `data.CatL!B2`, because a date would
#'   otherwise be imported as its day number (45292 for 1 January 2024).
#'   The format of the cell decides, not its value: the number 45292 in a
#'   cell formatted as a number is kept.
#' @seealso [prepare_alscl_data()], [check_alscl_data()]
#' @examples
#' # The typical call is not run: the package has no example workbook, and R
#' # needs an additional package to write one.
#' \dontrun{
#' tables <- read_survey_excel("survey.xlsx")
#' x <- prepare_alscl_data(tables, fit_args = list(rec.age = 1, nage = 15,
#'   M = 0.2, sel_L50 = 15, sel_L95 = 20))
#' check_alscl_data(x, "acl")$valid
#' }
#'
#' # A workbook without the three sheets is rejected, and the message names
#' # the missing sheets.
#' if (requireNamespace("readxl", quietly = TRUE)) {
#'   workbook <- readxl::readxl_example("datasets.xlsx")
#'   try(read_survey_excel(workbook))
#' }
#' @export
read_survey_excel <- function(file) {
  if (!is.character(file) || length(file) != 1L || is.na(file) || !file.exists(file))
    stop("file must name an existing Excel workbook.", call. = FALSE)
  if (!requireNamespace("readxl", quietly = TRUE))
    stop("Reading Excel requires the optional readxl package; install.packages('readxl').",
         call. = FALSE)
  sheets <- c("data.CatL", "data.wgt", "data.mat")
  # In an R session that does not use UTF-8, readxl cannot open a workbook
  # whose path has non-ASCII characters, and its message ("zip file ...
  # cannot be opened") does not name the cause.
  found <- tryCatch(readxl::excel_sheets(file), error = function(e) {
    if (!isTRUE(l10n_info()[["UTF-8"]]) && grepl("[^ -~]", file, useBytes = TRUE))
      stop("readxl cannot open a workbook whose path has non-ASCII characters in an R session that ",
           "does not use UTF-8. Start R with a UTF-8 locale, for example LC_ALL=en_US.UTF-8, or copy ",
           "the workbook to a path of ASCII characters.", call. = FALSE)
    stop(e)
  })
  absent <- setdiff(sheets, found)
  if (length(absent))
    stop("Missing workbook sheets: ", paste(absent, collapse = ", "), call. = FALSE)
  flagged <- .acl_excel_error_cells(file, sheets)
  if (is.null(flagged) && tolower(tools::file_ext(file)) %in% c("xlsx", "xlsm"))
    warning("Could not check this workbook for Excel errors or formulas without a saved result. ",
            "Verify missing cells against the original sheets before fitting.", call. = FALSE)
  flagged <- flagged[lengths(flagged) > 0L]
  if (length(flagged)) {
    listing <- vapply(names(flagged), function(sheet) {
      cells <- flagged[[sheet]]
      shown <- paste(utils::head(cells, 10L), collapse = ", ")
      if (length(cells) > 10L) shown <- paste0(shown, " and ", length(cells) - 10L, " more")
      paste0("sheet ", sheet, ": ", shown)
    }, character(1))
    stop("The workbook contains Excel error values (for example #DIV/0! or #N/A) ",
         "or formulas without a saved result in ",
         paste(listing, collapse = "; "),
         ". Correct the formulas, recalculate and save the workbook, or clear the cells ",
         "to record missing values.", call. = FALSE)
  }
  # Time labels entered as dates would be read as day numbers (36526 for
  # 1 January 2000), so the header row is read with its cell types first.
  for (sheet in sheets) {
    header <- readxl::read_excel(file, sheet = sheet, col_names = FALSE, n_max = 1L,
                                 col_types = "list", .name_repair = "minimal")
    cells <- lapply(header[-1L], function(column) column[[1L]])
    dated <- which(vapply(cells, function(v) inherits(v, c("POSIXt", "Date")), logical(1)))
    if (length(dated))
      stop("The header row of sheet ", sheet, " holds dates as time labels (the first is ",
           format(as.Date(cells[[dated[1L]]])), "). Enter the time labels as numbers, for example 2000 or ",
           "2000.25, and format these cells as numbers or text.", call. = FALSE)
  }
  .acl_excel_typed_cells(file, sheets)
  tables <- stats::setNames(lapply(sheets, function(sheet) readxl::read_excel(file,
    sheet = sheet, col_types = "text", na = c("", "NA"), .name_repair = "minimal")), sheets)
  .acl_input_tables(tables)
}

#' Prepare an input list for ACL and ALSCL fitting
#'
#' Builds an input list, the named list that [run_acl()] and [run_alscl()]
#' take as their first argument, from the three survey tables and the
#' fitting settings. The tables are checked for alignment and values without
#' compiling or fitting. Supply the biological settings in fit_args; no stock
#' biology, time step or map is read from a file. Run [check_alscl_data()]
#' to check the complete input list for a model before fitting.
#' @param data.CatL The survey index table, or a named list containing all
#'   three tables.
#' @param data.wgt The weight table (weight at length).
#' @param data.mat The maturity table (proportion mature at length).
#' @param file CSV directory or Excel workbook when format is not "tables".
#' @param format Input format: "tables", "csv" or "excel".
#'   Letter case does not matter.
#' @param fit_args Named list of shared fitting arguments, including rec.age,
#'   nage, M, and either sel_L50 and sel_L95 or survey_q. M can be a single
#'   number, a matrix by age and time step or, for ALSCL, a vector by length;
#'   survey_q can be a vector by length or a matrix by length and time step;
#'   survey_q_age is the optional survey selectivity at age, one value per age
#'   class that multiplies survey catchability at length. See [run_alscl()] for
#'   these forms and for the column names of the matrices by time step.
#'   Matrices of M and survey_q are read in order: row names that are ages or
#'   length labels must follow the age classes or the length bins of the model,
#'   and [check_alscl_data()] names the first row that does not. Keep the three
#'   tables outside this list. The ALSCL arguments len_lower and len_upper are
#'   deprecated; they cannot change a fit, ACL fits ignore them, and they will
#'   be removed. A setting that only one model takes (bounds for ACL, t0_lower
#'   for ALSCL) can be kept here. A fit of the other model leaves it out with a
#'   message that names it, so the input list works for both models.
#' @param fit_config Optional named list with acl and/or alscl model-specific
#'   settings. A model without an entry uses the shared fit_args only.
#' @details Settings are taken in this order, each replacing the one
#'   before: the shared fit_args, the fit_config of the model, then the
#'   arguments of the call to run_acl() or run_alscl(). A list given in the
#'   call replaces the whole stored list, and named NULL releases in a map
#'   are kept. Zeros stay zeros; the zero_action of the fit decides whether
#'   they are left out or rejected. Time steps without survey data must be
#'   columns of their own, with complete weights and maturity. The function
#'   never fills in or reorders time steps.
#'
#'   Only the three tables, fit_args and fit_config are fitting settings. A
#'   fitting argument stored at the top level of the returned list, for example
#'   `x$M <- 0.3` or `x$map <- ...`, is not used, and fitting warns about it.
#'   Store such a setting in `x$fit_args` or `x$fit_config$acl` or
#'   `x$fit_config$alscl`. A top-level `parameters` entry is not used either.
#'   Fitting warns about it only when all its names are parameters of the
#'   model, as listed by [create_parameters()], because example input lists such
#'   as YTF_example keep their simulation settings there. Put starting values
#'   in `x$fit_config$acl$parameters` or `x$fit_config$alscl$parameters`.
#' @return An input list with the three tables, fit_args and optional
#'   fit_config. It can be saved with saveRDS() and used with either model.
#' @examples
#' x <- prepare_alscl_data(YTF_example[c("data.CatL", "data.wgt", "data.mat")],
#'   fit_args = YTF_example$fit_args, fit_config = YTF_example$fit_config)
#' check_alscl_data(x, "acl")$valid
#' inspect_parameters(x, "acl")
#' @export
prepare_alscl_data <- function(data.CatL = NULL, data.wgt = NULL, data.mat = NULL,
                               file = NULL, format = c("tables", "csv", "excel"),
                               fit_args = list(), fit_config = NULL) {
  format <- .acl_match_choice(format, partial = TRUE)
  table_names <- c("data.CatL", "data.wgt", "data.mat")
  allowed <- setdiff(union(names(formals(run_acl)), names(formals(run_alscl))), table_names)
  .acl_input_list(fit_args, "fit_args", allowed)
  if (!is.null(fit_config)) {
    .acl_input_list(fit_config, "fit_config", c("acl", "alscl"))
    for (model in names(fit_config))
      .acl_input_list(fit_config[[model]], paste0("fit_config$", model),
        setdiff(names(formals(if (model == "acl") run_acl else run_alscl)), table_names))
  }
  bounds <- c("len_lower", "len_upper")
  if (any(bounds %in% names(fit_args)) || any(bounds %in% names(fit_config$alscl)))
    .acl_deprecated_bin_bounds("prepare_alscl_data")
  if (format == "tables") {
    if (!is.null(file)) stop("file is only used with format = 'csv' or 'excel'.", call. = FALSE)
    tables <- if (is.list(data.CatL) && !is.data.frame(data.CatL)) {
      if (!is.null(data.wgt) || !is.null(data.mat))
        stop("Supply either a three-table list or three separate tables.", call. = FALSE)
      data.CatL
    } else list(data.CatL = data.CatL, data.wgt = data.wgt, data.mat = data.mat)
    tables <- .acl_input_tables(tables)
  } else {
    if (!is.null(data.CatL) || !is.null(data.wgt) || !is.null(data.mat))
      stop("File imports cannot also supply table arguments.", call. = FALSE)
    # read_survey_csv() would name its own argument, folder.
    if (format == "csv" && (!is.character(file) || length(file) != 1L || is.na(file) || !dir.exists(file)))
      stop("With format = \"csv\", file must name an existing directory with data.CatL.csv, ",
           "data.wgt.csv and data.mat.csv.", call. = FALSE)
    tables <- if (format == "csv") read_survey_csv(file) else read_survey_excel(file)
  }
  tables$fit_args <- fit_args
  if (!is.null(fit_config)) tables$fit_config <- fit_config
  tables
}

.acl_preflight <- function(x, model, caller = NULL) {
  args <- .acl_resolved_args(x, model, caller = caller)
  data_names <- intersect(names(formals(.acl_prepare_data)), names(args))
  prepared <- do.call(.acl_prepare_data, args[data_names])
  structure <- .acl_match_choice(args$F_structure, c("group_year", "year"), "F_structure", partial = TRUE)
  setup <- .acl_model_setup(toupper(model), prepared, args$parameters,
    args$parameters.L, args$parameters.U, args$map, structure)
  if (model == "alscl") .acl_algorithm(args$algorithm)
  if (!is.null(args$framework)) .acl_framework_setting(args$framework)
  .acl_check_fit_flags(args$polish, args$silent, args$output)
  .acl_fit_control(args$control)
  .acl_start_spread(args$start_spread)
  for (nm in c("train_times", "ncores", "nstarts"))
    .acl_positive_integer(args[[nm]], nm)
  scalar_names <- names(setup$config$parameters)
  free <- scalar_names[vapply(scalar_names, function(nm)
    is.null(setup$map[[nm]]) || any(!is.na(setup$map[[nm]])), logical(1))]
  if (!length(free)) stop("At least one fixed-effect parameter must remain free.", call. = FALSE)
  .acl_bounds(unlist(setup$parameters[free]), setup$config)
  list(args = args, prepared = prepared, setup = setup)
}

# Shared optimizer/natural-scale transformation; no arithmetic-mean claim is
# attached to exponentiated log locations or log random-effect deviations.
.acl_parameter_transform <- function(name, value, derivative = FALSE, inverse = FALSE,
                                     settings = .acl_scale_settings()) {
  correlation <- grepl("^logit_", name)
  positive <- grepl("^(log_|mean_log_|dev_log_)", name)
  shift <- if (identical(name, "log_t0")) settings$t0_lower else 0
  if (inverse) {
    if (correlation) return(stats::qlogis(if (settings$symmetric) (value + 1) / 2 else value))
    if (positive) return(log(value - shift))
    return(value)
  }
  if (correlation) {
    p <- stats::plogis(value)
    if (settings$symmetric) return(if (derivative) 2 * p * (1 - p) else 2 * p - 1)
    return(if (derivative) p * (1 - p) else p)
  }
  if (positive) return(if (derivative) exp(value) else shift + exp(value))
  if (derivative) rep(1, length(value)) else value
}

.acl_parameter_table <- function(preflight, model) {
  setup <- preflight$setup; args <- preflight$args
  settings <- .acl_scale_settings(list(structure = setup$structure, t0_lower = setup$t0_lower))
  default_map <- .acl_map(setup$parameters, NULL, toupper(model))
  group <- if (model == "acl") "logit_log_F_a" else "logit_log_F_l"
  rows <- lapply(names(setup$parameters), function(nm) {
    value <- setup$parameters[[nm]]; mapping <- setup$map[[nm]]
    size <- length(value)
    fixed <- if (is.null(mapping)) 0L else sum(is.na(mapping))
    free <- if (is.null(mapping)) size else length(unique(mapping[!is.na(mapping)]))
    tied <- size - fixed - free
    inactive <- setup$F_structure == "year" && nm == group
    source <- if (inactive) "F_structure" else if (nm %in% names(args$map))
      "explicit" else if (nm %in% names(default_map)) "default" else "unmapped"
    status <- if (inactive) "inactive" else if (fixed == size) "fixed" else if (fixed > 0L)
      "mixed" else if (tied > 0L) "tied" else "free"
    scalar <- nm %in% names(setup$config$parameters)
    data.frame(parameter = nm, kind = if (scalar) "fixed_effect" else "random_effect",
      start = unname(value[1L]), natural_start = unname(.acl_parameter_transform(nm, value[1L], settings = settings)),
      lower = if (scalar) setup$config$parameters.L[[nm]] else -Inf,
      upper = if (scalar) setup$config$parameters.U[[nm]] else Inf,
      transform = if (grepl("^logit_", nm)) (if (settings$symmetric) "2*plogis-1" else "plogis") else
        if (nm == "log_t0" && settings$t0_lower != 0) "t0_lower+exp" else
        if (grepl("^(log_|mean_log_|dev_log_)", nm)) "exp" else "identity",
      status = status, map_source = source, size = size,
      dimensions = paste(if (is.null(dim(value))) length(value) else dim(value), collapse = " x "),
      n_free = free, n_fixed = fixed, n_tied = tied, stringsAsFactors = FALSE)
  })
  out <- do.call(rbind, rows)
  rownames(out) <- NULL
  out
}

#' Inspect the starting values, bounds and map restrictions of a fit
#'
#' Lists the fixed-effect parameters and random-effect blocks that a fit of an
#' input list would use, with their starting values, bounds and status
#' (estimated, fixed or tied), without compiling or fitting. The table is
#' built by the same preparation as a fit, so it shows starting values set from
#' the data, starting values moved into their bounds, bounds set from the
#' recruitment age and the parameters fixed by a shared F, which a table made
#' only from create_parameters() cannot show. Run it after every change of map,
#' starting values or bounds.
#' @param x Named input list accepted by run_acl() or run_alscl().
#' @param model Model to inspect: "acl" or "alscl".
#'   Letter case does not matter.
#' @return A data frame with one row per parameter or random-effect block.
#'   Columns include parameter, kind, start, natural_start, lower, upper,
#'   transform, status, map_source, size, dimensions, n_free, n_fixed and
#'   n_tied. Bounds and starting values (start) are on the working scale (log
#'   or logit). natural_start applies exp, plogis (2 * plogis - 1 with
#'   correlation_range = "symmetric"), identity (ACL t0) or t0_lower + exp
#'   (ALSCL log_t0 with t0_lower other than 0); the transform column names the
#'   one used, which for log_t0 with the default t0_lower = 0 is exp.
#'   exp(mean_log_R) and exp(mean_log_F) are the medians of the recruitment and
#'   F processes, not arithmetic means. The starting values of the random
#'   effects are all zero, and their natural_start is 1, a multiplicative
#'   factor. n_free counts the values that are estimated, and n_tied the
#'   further entries that share one of these values. kind = "fixed_effect"
#'   marks a fixed-effect parameter, whatever its status. An inactive
#'   correlation is fixed because a shared F does not use it.
#' @seealso [check_alscl_data()], [prepare_alscl_data()]
#' @examples
#' starts <- inspect_parameters(YTF_example, "alscl")
#' starts[, c("parameter", "natural_start", "lower", "upper", "status")]
#' @export
inspect_parameters <- function(x, model = c("acl", "alscl")) {
  model <- .acl_match_choice(model, partial = TRUE)
  .acl_parameter_table(.acl_preflight(x, model, "inspect_parameters"), model)
}

#' Check a complete input list for ACL or ALSCL without fitting
#'
#' Runs the checks of the tables, time steps, biology, length bins, natural
#' mortality rate and survey catchability (including the row and column
#' names of their matrices), starting values, bounds and map that a fit
#' runs, without compiling TMB or running the optimizer, and returns the
#' errors and warnings instead of stopping. Use it before a fit and after every
#' change of the input list. An input list that passes is consistent; whether
#' the parameters are identifiable and the fit converges is known only after
#' fitting.
#' @param x Named input list accepted by run_acl() or run_alscl().
#' @param model Model to check: "acl" or "alscl".
#'   Letter case does not matter.
#' @return A list with valid, model (the model checked), errors, warnings,
#'   summary, time and length_bins. An invalid input list returns valid = FALSE
#'   and an error message. summary records the positive, zero and missing
#'   observations, the time steps and length bins without observations, and the
#'   numbers of estimated fixed-effect parameters and random effects. Warnings
#'   name excluded zeros, time steps and length bins without observations, and
#'   very sparse observations; they are not a statistical test of whether the
#'   data suffice.
#' @seealso [inspect_parameters()], [prepare_alscl_data()]
#' @examples
#' check <- check_alscl_data(YTF_example, "acl")
#' check$valid
#' check$summary
#'
#' # An invalid setting is reported and the call does not stop
#' x <- YTF_example
#' x$fit_args$M <- -1
#' check_alscl_data(x, "acl")$errors
#' @export
check_alscl_data <- function(x, model = c("acl", "alscl")) {
  model <- .acl_match_choice(model, partial = TRUE)
  preflight <- tryCatch(.acl_preflight(x, model, "check_alscl_data"), error = function(e) e)
  if (inherits(preflight, "error"))
    return(list(valid = FALSE, model = model, errors = conditionMessage(preflight),
      warnings = character(), summary = NULL, time = NULL, length_bins = NULL))
  obs <- preflight$prepared$observations
  mask <- is.finite(obs) & obs > 0
  table <- .acl_parameter_table(preflight, model)
  fixed <- sum(table$n_free[table$kind == "fixed_effect"])
  random <- sum(table$n_free[table$kind == "random_effect"])
  empty_periods <- which(colSums(mask) == 0L)
  empty_bins <- which(rowSums(mask) == 0L)
  zeros <- sum(obs == 0, na.rm = TRUE)
  messages <- character()
  if (zeros) messages <- c(messages, paste(zeros, "zero observations will be excluded by zero_action = 'missing'."))
  if (length(empty_periods)) messages <- c(messages,
    paste("No positive observations in time steps:", paste(preflight$prepared$year[empty_periods], collapse = ", ")))
  if (length(empty_bins)) messages <- c(messages,
    paste("No positive observations in length bins:", paste(preflight$prepared$bins$labels[empty_bins], collapse = ", ")))
  if (sum(mask) <= fixed) messages <- c(messages,
    "Positive observation count does not exceed the free fixed-parameter count; review identifiability.")
  list(valid = TRUE, model = model, errors = character(), warnings = messages,
    summary = data.frame(length_bins = nrow(obs), time_steps = ncol(obs),
      positive = sum(mask), zeros = zeros, missing = sum(is.na(obs)),
      unobserved_periods = length(empty_periods), unobserved_bins = length(empty_bins),
      free_fixed = fixed, free_random = random),
    time = preflight$prepared$year, length_bins = preflight$prepared$bins)
}
