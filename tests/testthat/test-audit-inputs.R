# Input checks from the review of release 2.5.4: Excel cells formatted as
# dates, row names of M and survey_q, coefficients of variation of growth in
# simulations, the maximum of a dome-shaped survey catchability curve, and
# the numerical checks of fits without stored diagnostics.

# A workbook whose cells hold numbers, written as Excel writes them: a
# number in a <v> element, with the style s = "1" (number format 14, a date)
# for the cells in `dates` and as a boolean for the cells in `flags`. Both
# map a sheet name to cell references. `offset` moves every table down and
# to the right by that many rows and columns.
audit_workbook <- function(tables, dates = list(), flags = list(), offset = c(0L, 0L)) {
  folder <- withr::local_tempdir(.local_envir = parent.frame())
  for (path in c("_rels", "xl/_rels", "xl/worksheets"))
    dir.create(file.path(folder, path), recursive = TRUE, showWarnings = FALSE)
  write_xml <- function(text, path) writeLines(text, file.path(folder, path), useBytes = TRUE)
  n <- seq_along(tables)
  main <- "http://schemas.openxmlformats.org/spreadsheetml/2006/main"
  relation <- "http://schemas.openxmlformats.org/officeDocument/2006/relationships/"
  office <- "application/vnd.openxmlformats-officedocument.spreadsheetml."
  write_xml(paste0('<Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types">',
    '<Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/>',
    '<Default Extension="xml" ContentType="application/xml"/>',
    '<Override PartName="/xl/workbook.xml" ContentType="', office, 'sheet.main+xml"/>',
    '<Override PartName="/xl/styles.xml" ContentType="', office, 'styles+xml"/>',
    paste0('<Override PartName="/xl/worksheets/sheet', n, '.xml" ContentType="', office,
           'worksheet+xml"/>', collapse = ""), '</Types>'), "[Content_Types].xml")
  write_xml(paste0('<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">',
    '<Relationship Id="rId1" Type="', relation, 'officeDocument" Target="xl/workbook.xml"/>',
    '</Relationships>'), "_rels/.rels")
  write_xml(paste0('<workbook xmlns="', main, '" xmlns:r="', relation, '"><sheets>',
    paste0('<sheet name="', names(tables), '" sheetId="', n, '" r:id="rId', n, '"/>', collapse = ""),
    '</sheets></workbook>'), "xl/workbook.xml")
  write_xml(paste0('<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">',
    paste0('<Relationship Id="rId', n, '" Type="', relation, 'worksheet" Target="worksheets/sheet', n,
           '.xml"/>', collapse = ""),
    '<Relationship Id="rId99" Type="', relation, 'styles" Target="styles.xml"/></Relationships>'),
    "xl/_rels/workbook.xml.rels")
  write_xml(paste0('<styleSheet xmlns="', main, '"><fonts count="1"><font/></fonts>',
    '<fills count="1"><fill/></fills><borders count="1"><border/></borders>',
    '<cellStyleXfs count="1"><xf numFmtId="0" fontId="0" fillId="0" borderId="0"/></cellStyleXfs>',
    '<cellXfs count="2"><xf numFmtId="0" fontId="0" fillId="0" borderId="0" xfId="0"/>',
    '<xf numFmtId="14" fontId="0" fillId="0" borderId="0" xfId="0" applyNumberFormat="1"/></cellXfs>',
    '</styleSheet>'), "xl/styles.xml")
  for (i in n) {
    table <- tables[[i]]
    cells <- rbind(names(table), as.matrix(format(table, digits = 15, trim = TRUE)))
    rows <- vapply(seq_len(nrow(cells)), function(r) {
      reference <- paste0(LETTERS[seq_len(ncol(cells)) + offset[2L]], r + offset[1L])
      text <- r == 1L & seq_len(ncol(cells)) == 1L
      if (r > 1L) text <- seq_len(ncol(cells)) == 1L & !grepl("^[0-9.]+$", cells[r, ])
      xml <- ifelse(text,
        paste0('<c r="', reference, '" t="inlineStr"><is><t>', cells[r, ], '</t></is></c>'),
        paste0('<c r="', reference, '"', ifelse(reference %in% dates[[names(tables)[i]]], ' s="1"', ""),
               '><v>', cells[r, ], '</v></c>'))
      flagged <- reference %in% flags[[names(tables)[i]]]
      xml[flagged] <- paste0('<c r="', reference[flagged], '" t="b"><v>1</v></c>')
      paste0('<row r="', r + offset[1L], '">', paste(xml, collapse = ""), '</row>')
    }, character(1))
    write_xml(paste0('<worksheet xmlns="', main, '"><sheetData>', paste(rows, collapse = ""),
      '</sheetData></worksheet>'), paste0("xl/worksheets/sheet", i, ".xml"))
  }
  workbook <- withr::local_tempfile(fileext = ".xlsx", .local_envir = parent.frame())
  withr::with_dir(folder, utils::zip(workbook,
    list.files(".", recursive = TRUE, all.files = TRUE, no.. = TRUE), flags = "-q"))
  workbook
}

test_that("read_survey_excel() rejects data cells formatted as dates or holding TRUE or FALSE", {
  skip_if_not_installed("readxl")
  skip_if(!nzchar(Sys.which("zip")), "A zip executable is needed to write the test workbook")
  tables <- fixture_frames()[c("data.CatL", "data.wgt", "data.mat")]
  expected <- prepare_alscl_data(tables)[names(tables)]
  expect_identical(read_survey_excel(audit_workbook(tables)), expected)

  # The number 45292 is kept when the cell is formatted as a number: the
  # format of the cell decides, not its value.
  dated <- tables
  dated$data.CatL[1L, 2L] <- 45292
  plain <- read_survey_excel(audit_workbook(dated))
  expect_identical(plain$data.CatL[1L, 2L], 45292)
  # The same cell formatted as a date: readxl reads it as a date, and the
  # reader stops with the sheet and the cell.
  book <- audit_workbook(dated, dates = list(data.CatL = "B2"))
  raw <- readxl::read_excel(book, sheet = "data.CatL", range = "B2", col_names = FALSE,
                            col_types = "list", .name_repair = "minimal")[[1L]][[1L]]
  expect_s3_class(raw, "POSIXct")
  expect_identical(format(raw, "%Y-%m-%d"), "2024-01-01")
  expect_error(read_survey_excel(book), paste0("Cells of the survey tables hold dates or the values TRUE ",
    "or FALSE instead of numbers: data.CatL!B2 (the date 2024-01-01). Excel stores a date as a day number ",
    "(45292 for 1 January 2024), which would be imported as an observation, weight or maturity without a ",
    "message. Enter these values as numbers and format the cells as numbers or text."), fixed = TRUE)
  expect_error(prepare_alscl_data(file = book, format = "excel"), "data.CatL!B2 (the date 2024-01-01)",
               fixed = TRUE)

  # Weights and maturity, numeric length labels and TRUE or FALSE are
  # checked as well; the cells are listed by sheet, then by row and column.
  numbered <- tables
  for (nm in names(numbered)) numbered[[nm]][[1L]] <- as.character(seq(15, 55, 5))
  several <- audit_workbook(numbered, dates = list(data.wgt = c("D5", "C3"), data.CatL = "A4"),
                            flags = list(data.mat = "F10"))
  expect_error(read_survey_excel(several), paste0("data.CatL!A4 (the date 1900-01-25), ",
    "data.wgt!C3 (the date 1900-01-01), data.wgt!D5 (the date 1900-01-01), data.mat!F10 (TRUE)."),
    fixed = TRUE)

  # Tables away from cell A1 are named by their cells in the sheet.
  moved <- audit_workbook(dated, dates = list(data.CatL = "D4"), offset = c(2L, 2L))
  expect_identical(read_survey_excel(audit_workbook(dated, offset = c(2L, 2L)))$data.CatL[1L, 2L], 45292)
  expect_error(read_survey_excel(moved), "data.CatL!D4 (the date 2024-01-01)", fixed = TRUE)

  # A date in the header row keeps its own message.
  header <- audit_workbook(tables, dates = list(data.CatL = "B1"))
  expect_error(read_survey_excel(header), "The header row of sheet data.CatL holds dates", fixed = TRUE)
})

# Settings of the fixture tables for a fit (run_acl() arguments without the
# tables): four ages from age 1, five years, nine length bins.
audit_bundle <- function(...) {
  f <- fixture_frames()
  args <- utils::modifyList(f[c("rec.age", "nage", "M", "sel_L50", "sel_L95")], list(...))
  c(f[c("data.CatL", "data.wgt", "data.mat")], list(fit_args = args))
}
audit_prepare <- function(...) {
  f <- fixture_frames()
  args <- utils::modifyList(f, list(...))
  do.call(ALSCL:::.acl_prepare_data, args[intersect(names(args), names(formals(ALSCL:::.acl_prepare_data)))])
}

test_that("row names of M by age must be the ages of the model in their order", {
  f <- fixture_frames()
  ages <- 1:4
  M <- matrix(c(.8, .5, .3, .1), 4L, 5L, dimnames = list(ages, 2000:2004))
  # Names in order give the same input as no names.
  expect_identical(audit_prepare(M = M)$data, audit_prepare(M = unname(M))$data)
  expect_identical(audit_prepare(M = M)$natural_mortality, audit_prepare(M = unname(M))$natural_mortality)
  expect_true(check_alscl_data(audit_bundle(M = M), "acl")$valid)
  plus <- M; rownames(plus)[4L] <- "4+"
  expect_true(check_alscl_data(audit_bundle(M = plus), "acl")$valid)
  descriptive <- M; rownames(descriptive) <- c("young", "juvenile", "adult", "old")
  expect_true(check_alscl_data(audit_bundle(M = descriptive), "alscl")$valid)

  reversed <- M[4:1, ]
  message <- paste0("The row names of M do not match the age classes of the model: row 1 is named \"4\", ",
    "the age class of row 4, but the model reads row 1 as the age class 1. Order the rows as the age classes ",
    "of the model (1, 2, 3 and 4) and name each row by its age, or remove the row names to read the rows ",
    "in their order.")
  expect_error(audit_prepare(M = reversed), message, fixed = TRUE)
  for (model in c("acl", "alscl")) {
    check <- check_alscl_data(audit_bundle(M = reversed), model)
    expect_false(check$valid)
    expect_identical(check$errors, message)
  }
  repeated <- M; rownames(repeated) <- c(1, 2, 2, 4)
  expect_error(audit_prepare(M = repeated), "row 3 is named \"2\", as is row 2, but the model reads row 3 as the age class 3.",
               fixed = TRUE)
  extra <- M; rownames(extra) <- c(1, 2, 3, 5)
  expect_error(audit_prepare(M = extra),
               "row 4 is named \"5\", which is not an age class of the model, but the model reads row 4 as the age class 4.",
               fixed = TRUE)
  # One column used for every time step: the rows are checked as well.
  expect_error(audit_prepare(M = M[4:1, 1L, drop = FALSE]), "row 1 is named \"4\"", fixed = TRUE)

  # Quarterly ages: names agree to within one hundredth of a time step.
  quarterly <- matrix(.2, 4L, 5L, dimnames = list(c(0.25, 0.5, 0.75, 1) + 0.002, NULL))
  frames <- fixture_frames()
  for (nm in c("data.CatL", "data.wgt", "data.mat")) names(frames[[nm]])[-1L] <- 2000 + 0:4 / 4
  quarter <- function(M) do.call(ALSCL:::.acl_prepare_data, c(frames[c("data.CatL", "data.wgt", "data.mat")],
    list(rec.age = 0.25, nage = 4, M = M, sel_L50 = 20, sel_L95 = 30, growth_step = 0.25)))
  expect_silent(quarter(quarterly))
  rownames(quarterly) <- c(0.25, 0.5, 0.75, 1) + 0.003
  expect_error(quarter(quarterly), "row 1 is named \"0.253\", which is not an age class of the model",
               fixed = TRUE)
})

test_that("row names of survey_q and names of vectors by length or age must follow the model", {
  f <- fixture_frames()
  labels <- f$data.CatL[[1L]]
  mids <- audit_prepare()$bins$mid
  q <- matrix(seq(.2, .8, length.out = 9L), 9L, 5L, dimnames = list(labels, 2000:2004))
  base <- list(sel_L50 = NULL, sel_L95 = NULL)
  prepare_q <- function(q) do.call(audit_prepare, c(base, list(survey_q = q)))
  expect_identical(prepare_q(q)$data, prepare_q(unname(q))$data)
  by_mid <- q; rownames(by_mid) <- mids
  expect_identical(prepare_q(by_mid)$data, prepare_q(unname(q))$data)

  message <- paste0("The row names of survey_q do not match the length bins of data.CatL: row 1 is named ",
    "\"55-60\", the length bin of row 9, but the model reads row 1 as the length bin 0-20. Order the rows as ",
    "the length bins of data.CatL (0-20, 20-25, ..., 55-60) and name each row by its length label or ",
    "midpoint, or remove the row names to read the rows in their order.")
  expect_error(prepare_q(q[9:1, ]), message, fixed = TRUE)
  x <- audit_bundle(survey_q = q[9:1, ], sel_L50 = NULL, sel_L95 = NULL)
  expect_identical(check_alscl_data(x, "alscl")$errors, message)
  expect_identical(check_alscl_data(x, "acl")$errors, message)
  expect_error(prepare_q(by_mid[9:1, ]), "row 1 is named \"57.5\", the length bin of row 9", fixed = TRUE)

  # A vector by length (survey_q and the ALSCL M by length) has element names.
  vector_q <- stats::setNames(seq(.2, .8, length.out = 9L), labels)
  expect_identical(prepare_q(vector_q)$data, prepare_q(unname(vector_q))$data)
  expect_error(prepare_q(rev(vector_q)), "The names of survey_q do not match the length bins of data.CatL: element 1",
               fixed = TRUE)
  M_length <- stats::setNames(seq(.4, .2, length.out = 9L), labels)
  expect_silent(audit_prepare(M = M_length))
  expect_error(audit_prepare(M = rev(M_length)), "The names of M do not match the length bins", fixed = TRUE)
  expect_silent(audit_prepare(M = stats::setNames(unname(M_length), paste0("bin", 1:9))))

  q_age <- stats::setNames(c(.5, 1, 1, 1), 1:4)
  expect_identical(audit_prepare(survey_q_age = q_age)$data, audit_prepare(survey_q_age = unname(q_age))$data)
  expect_error(audit_prepare(survey_q_age = rev(q_age)),
               "The names of survey_q_age do not match the age classes of the model: element 1 is named \"4\"",
               fixed = TRUE)
})

test_that("survey_catchability() scales a dome by its highest local maximum or its right tail", {
  # The search of release 2.5.4, for comparison.
  dome_254 <- function(length, L50, L95, L50_desc, L95_desc, minimum) {
    ascending <- function(x) stats::plogis(log(19) * (x - L50) / (L95 - L50))
    descending <- function(x) minimum + (1 - minimum) *
      stats::plogis(-log(19) * (x - L50_desc) / (L50_desc - L95_desc))
    dome <- function(x) ascending(x) * descending(x)
    width <- max(L95 - L50, L50_desc - L95_desc)
    grid <- seq(L50 - 20 * width, L50_desc + 20 * width, length.out = 4001L)
    best <- which.max(dome(grid))
    around <- grid[c(max(best - 1L, 1L), min(best + 1L, 4001L))]
    peak <- max(dome(grid[best]), stats::optimize(dome, around, maximum = TRUE, tol = 1e-10)$objective)
    dome(length) / peak
  }
  mid <- YTF_example$fit_args$len_mid
  x <- c(mid, seq(0, 120, by = 0.37))
  shapes <- list(c(15, 20, 42, 34, 0.2), c(15, 20, 42, 34, 0), c(10, 30, 20, 19, 0.2), c(10, 30, 20, 19, 0.9),
                 c(30, 40, 120, 90, 0.5), c(5, 6, 60, 20, 0.05), c(20, 60, 25, 24.5, 0.3))
  for (s in shapes) {
    args <- list(L50 = s[1L], L95 = s[2L], L50_desc = s[3L], L95_desc = s[4L], minimum = s[5L])
    expect_identical(do.call(survey_catchability, c(list(x, "dome"), args)), do.call(dome_254, c(list(x), args)))
  }

  # A narrow local maximum at length 19 lies above the limit of the right
  # tail (0.7813); release 2.5.4 scaled by the tail and returned 1.0000937.
  q <- function(length) survey_catchability(length, "dome", L50 = 10, L95 = 30, L50_desc = 20,
                                             L95_desc = 19, minimum = 0.7813)
  expect_gt(dome_254(19, 10, 30, 20, 19, 0.7813), 1.00009)
  expect_equal(q(19), 0.9999999993, tolerance = 1e-9)
  dense <- seq(0, 400, by = 0.001)
  expect_lte(max(q(dense)), 1)
  expect_equal(max(q(dense)), 1, tolerance = 1e-9)
  # When the tail is higher than every local maximum, the curve approaches 1
  # at large lengths only.
  tail_q <- survey_catchability(c(19, 60, 200, 1000), "dome", L50 = 10, L95 = 30, L50_desc = 20,
                                L95_desc = 19, minimum = 0.9)
  expect_lt(tail_q[1L], 1)
  expect_identical(tail_q[4L], 1)
  expect_true(all(diff(tail_q) > 0 | tail_q[-1L] == 1))
})

test_that("sim_cal() and sim_data() reject invalid coefficients of variation before any file", {
  tuna <- function(...) initialize_params(species = "tuna", nyear = 2, burn_in = 0, ...)
  message <- function(name, what, value) paste0(name, ", the coefficient of variation of ", what,
    ", must be one finite number of at least 0; it is ", value, ".")
  for (structure in list(list(), list(growth_increment = "von_bertalanffy"), "von_bertalanffy")) {
    for (value in list(-0.3, Inf, NaN, NA_real_)) {
      p <- tuna(cv_inc = value)
      p$structure <- structure
      expect_error(sim_cal(p), message("cv_inc", "the growth increment", format(value)), fixed = TRUE)
    }
  }
  for (species in c("tuna", "flatfish")) {
    p <- initialize_params(species = species, nyear = 2, burn_in = 0, cv_L = Inf)
    expect_error(sim_cal(p), message("cv_L", "length at age", "Inf"), fixed = TRUE)
    p$cv_L <- NULL
    expect_error(sim_cal(p), message("cv_L", "length at age", "missing"), fixed = TRUE)
    p$cv_L <- c(0.2, 0.2)
    expect_error(sim_cal(p), message("cv_L", "length at age", "not one number"), fixed = TRUE)
  }
  p <- tuna(cv_inc = -1e-20)
  expect_error(sim_cal(p), "it is -1 x 10^-20.", fixed = TRUE)
  # cv_inc is not used by the age-based model.
  expect_silent(sim_cal(initialize_params(species = "flatfish", cv_inc = -0.3)))

  # Zero gives growth or length at age without spread.
  for (structure in list(list(), "von_bertalanffy")) {
    p <- tuna(cv_inc = 0)
    p$structure <- structure
    bio <- sim_cal(p)
    expect_true(all(is.finite(bio$Gij)))
    expect_equal(colSums(bio$Gij), rep(1, nrow(bio$Gij)), tolerance = 1e-12)
  }
  bio <- sim_cal(initialize_params(species = "flatfish", cv_L = 0))
  expect_true(all(bio$pla %in% c(0, 1)))

  # A parameter list edited by hand after sim_cal() is rejected by
  # sim_data() before it creates the output folder.
  p <- tuna()
  bio <- sim_cal(p)
  p$cv_inc <- -0.3
  folder <- file.path(withr::local_tempdir(), "simulations")
  expect_error(sim_data(bio, p, iter_range = 1L, output_dir = folder),
               message("cv_inc", "the growth increment", "-0.3"), fixed = TRUE)
  expect_false(dir.exists(folder))
})

test_that("project_model() checks row names of M by age, and a known nonfinite gradient fails", {
  fit <- fit_fixture("ACL")$result
  expect_true(isTRUE(fit$diagnostics$numerical_ok))
  L <- length(fit$len_mid)
  M <- matrix(c(.8, .5, .3, .1), 4L, 2L, dimnames = list(fit$age, NULL))
  project <- function(fit, M, ...) project_model(fit, F = c(.2, .2), recruitment = c(100, 100),
    weight = matrix(1, L, 2), maturity = matrix(.5, L, 2), M = M, ...)
  expect_identical(project(fit, M)$summary, project(fit, unname(M))$summary)
  expect_error(project(fit, M[4:1, ]), paste0("The row names of M do not match the age classes of the ",
    "model: row 1 is named \"4\", the age class of row 4, but the model reads row 1 as the age class 1."),
    fixed = TRUE)
  expect_error(project(fit, M[4:1, 1L, drop = FALSE]), "row 1 is named \"4\"", fixed = TRUE)

  # A fit without stored diagnostics: a gradient of 1, Inf or NaN fails;
  # NA in the gradient, or no gradient, leaves the status unknown.
  legacy <- fit
  legacy$diagnostics <- NULL
  status <- function(fit) c(
    projection = tryCatch(project(fit, 0.2)$assumptions$source_fit_status, error = function(e) "rejected"),
    simulation = tryCatch(simulate_fit(fit, seed = 7)$metadata$source_fit_status,
                          error = function(e) "rejected"))
  expect_identical(status(legacy), c(projection = "unknown", simulation = "unknown"))
  for (value in list(1, Inf, -Inf, NaN)) {
    bad <- legacy
    bad$gradient[1L] <- bad$max_abs_gradient <- bad$final_outer_mgc <- value
    expect_identical(status(bad), c(projection = "rejected", simulation = "rejected"))
    expect_false(ALSCL:::.acl_source_screen(bad))
  }
  bad <- legacy
  bad$gradient[1L] <- Inf
  expect_error(project(bad, 0.2), "The original fit failed the convergence diagnostics.", fixed = TRUE)
  expect_error(simulate_fit(bad, seed = 7), "The original fit failed the convergence diagnostics.", fixed = TRUE)
  expect_warning(override <- project(bad, 0.2, allow_failed_fit = TRUE), "exploratory projection")
  expect_identical(override$assumptions$source_fit_status, "failed")
  expect_warning(simulated <- simulate_fit(bad, seed = 7, allow_failed_fit = TRUE), "exploratory simulation")
  expect_identical(simulated$metadata$source_fit_status, "failed")
  # Only the gradient field that the checks read is used, in the order
  # gradient, max_abs_gradient, final_outer_mgc.
  bad <- legacy
  bad$gradient <- NULL
  bad$max_abs_gradient <- bad$final_outer_mgc <- Inf
  expect_false(ALSCL:::.acl_source_screen(bad))
  missing <- legacy
  missing$gradient[1L] <- NA
  expect_identical(status(missing), c(projection = "unknown", simulation = "unknown"))
  missing$gradient <- missing$max_abs_gradient <- missing$final_outer_mgc <- NULL
  expect_identical(status(missing), c(projection = "unknown", simulation = "unknown"))
})

test_that("an entire vector of unmatched bin ranges is not treated as descriptive names", {
  bins <- fixture_frames()$data.CatL[[1L]]
  q <- stats::setNames(seq(.1, .9, .1), bins)
  checked <- function(q) check_alscl_data(audit_bundle(survey_q = q, sel_L50 = NULL, sel_L95 = NULL), "alscl")

  # A different dash and spaces leave the bins and their order unchanged.
  named <- q
  names(named) <- sub("-", " \u2013 ", bins)
  expect_true(checked(named)$valid)
  expect_false(checked(rev(named))$valid)
  expect_error(audit_prepare(M = rev(named)), "the length bin of element 9", fixed = TRUE)

  # All intervals are from a different grid, without a single exact match.
  wrong <- q
  names(wrong) <- paste(seq(1, 41, 5), seq(6, 46, 5), sep = "-")
  expect_false(checked(wrong)$valid)
  expect_error(audit_prepare(M = wrong), "not a length bin of the model", fixed = TRUE)
  expect_false(checked(matrix(wrong, 9L, 5L, dimnames = list(names(wrong), NULL)))$valid)

  # Arbitrary descriptive names remain positional.
  names(q) <- paste0("bin", seq_along(q))
  expect_true(checked(q)$valid)
})
