test_that("Excel error cells survive equivalent XML attribute layouts", {
  skip_if(!nzchar(Sys.which("zip")), "A zip executable is needed to write workbook parts")
  folder <- withr::local_tempdir()
  dir.create(file.path(folder, "xl", "_rels"), recursive = TRUE)
  dir.create(file.path(folder, "xl", "worksheets"))
  # Only the three parts used by the error-cell check are needed here.
  writeLines(c("<workbook xmlns:sheet_rel='urn:relationships'><sheets><sheet",
               " name = 'data.CatL' sheet_rel:id = 'rId1'/></sheets></workbook>"),
             file.path(folder, "xl", "workbook.xml"))
  writeLines(c("<Relationships><Relationship Id = 'rId1'",
               " Target = '/xl/worksheets/sheet1.xml'/></Relationships>"),
             file.path(folder, "xl", "_rels", "workbook.xml.rels"))
  writeLines(c("<worksheet xmlns:x='urn:sheet'><sheetData>",
               "<row r='2'><c r='A2' t='n'><v>10</v></c>",
               "<c r='B2' t = 'e'><v>#DIV/0!</v></c></row>",
               '<row r="3"><x:c', 'r = "C3" t= "e"><v>#N/A</v></x:c></row>',
               "</sheetData></worksheet>"),
             file.path(folder, "xl", "worksheets", "sheet1.xml"))
  workbook <- withr::local_tempfile(fileext = ".xlsx")
  withr::with_dir(folder, utils::zip(workbook, list.files("xl", recursive = TRUE,
    full.names = TRUE), flags = "-q"))
  expect_identical(ALSCL:::.acl_excel_error_cells(workbook, "data.CatL"),
                   list(data.CatL = c("B2", "C3")))
})
