#' Anonymous survey example tables from the ALSCL repository
#'
#' Three unchanged tables from FanZhang-LAB-SHOU/ALSCL. The original documentation
#' describes them as anonymized survey observations. Species, units, sampling
#' design and original source are not recorded, so empirical provenance remains
#' unverified. These data must not be described as the observations of Zhang and
#' Cadigan (2022), or used for stock advice without recovering their metadata.
#'
#' @format A list of three data frames, each with 9 rows and 22 columns:
#' \describe{
#'   \item{data.CatL}{LengthBin and 21 survey-index columns, 2001-2021;
#'     includes zero values whose meaning is undocumented.}
#'   \item{data.wgt}{Weight-at-length, constant across years; units undocumented.}
#'   \item{data.mat}{Maturity proportions, constant across years.}
#' }
#' @details The length labels are 0-20, 21-25, ..., 56-60. They are not
#' contiguous intervals, so the fitting functions reject the tables as they
#' are unless len_mid and len_border are supplied. Recover the actual
#' measurement and binning convention before converting the labels, and do
#' not close the gaps without it.
#' This example is useful for learning data inspection and validation.
#' \code{YTF_example} is the reproducible fitting and plotting example.
#' @source \url{https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/data/example_data.rda}
#' (Git blob b64858b21cb9a1009688a48f039ac48816b1ad81).
#' @examples
#' data(example_data)
#' dim(example_data$data.CatL)
#' colSums(example_data$data.CatL[-1] == 0, na.rm = TRUE)
"example_data"
