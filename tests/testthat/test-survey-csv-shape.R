csv_shape_fixture <- function(folder) {
  for (nm in c("data.CatL", "data.wgt", "data.mat"))
    writeLines(c("LengthBin,2001,2002,2003", "10,1,1,1", "20,1,1,1"),
               file.path(folder, paste0(nm, ".csv")))
  file.path(folder, "data.CatL.csv")
}

test_that("CSV formatting outside a table cannot rename its columns", {
  folder <- withr::local_tempdir()
  path <- csv_shape_fixture(folder)
  clean <- read_survey_csv(folder)
  writeLines(c("LengthBin,2001,2002,2003,,,,", "10,1,1,1", "20,1,1,1,,,,",
               ",,,,,,,,,", "", ",,,"), path)
  expect_identical(read_survey_csv(folder), clean)
  writeLines(c("LengthBin,2001,2001,2003,,,", "10,1,1,1,,,", "20,1,1,1,,,"), path)
  expect_error(read_survey_csv(folder), "the column name 2001 appears more than once", fixed = TRUE)
  writeLines(c("LengthBin,2001,2002,2003", "10,1,1,1,7", "20,1,1,1,9"), path)
  expect_error(read_survey_csv(folder), "column 5 has no name", fixed = TRUE)
})

test_that("CSV rows keep the intended time step for missing survey observations", {
  folder <- withr::local_tempdir()
  path <- csv_shape_fixture(folder)
  header <- '"Length, cm",2001,2002,2003'
  writeLines(c(header, "10,1,,3", "20,4,5,"), path)
  table <- read_survey_csv(folder)$data.CatL
  expect_identical(names(table), c("Length, cm", "2001", "2002", "2003"))
  expect_identical(table[["2002"]], c(NA_real_, 5))
  expect_identical(table[["2003"]], c(3, NA_real_))
  writeLines(c(header, "10,1,NA,3", "20,4,5,NA"), path)
  expect_identical(read_survey_csv(folder)$data.CatL, table)
  writeLines(c(header, "10,1,3", "20,4,5,6"), path)
  expect_error(prepare_alscl_data(file = folder, format = "csv"),
               "data.CatL.csv: row 1 below the header has 3 fields. Expected 4", fixed = TRUE)
  writeLines(c(header, "10,1,2,3", "", "20,4,5,6"), path)
  expect_error(read_survey_csv(folder), "row 2 below the header row (after length bin 10) is empty",
               fixed = TRUE)
  writeLines(character(), path)
  expect_error(read_survey_csv(folder), "data.CatL.csv has no header row", fixed = TRUE)
})
