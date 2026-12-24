#' North Sea whiting survey index at length, 1983 to 2026
#'
#' The quarter 1 North Sea International Bottom Trawl Survey (NS-IBTS)
#' provides a length index for whiting (Merlangius merlangus). The data set
#' includes weight and maturity at length and settings for ACL and ALSCL.
#' Compare the fits with age readings from the survey and with estimates
#' from the International Council for the Exploration of the Sea (ICES).
#' Both comparisons share data with the fits.
#'
#' @format A list with nine components:
#' \describe{
#'   \item{data.CatL}{Data frame: 18 length-bin rows, a LengthBin column and 44
#'     annual columns labelled 1983 through 2026. Survey index in number of
#'     fish per hour of trawling. Bins are 2 cm wide and labelled by their
#'     midpoint (the bin labelled 11 holds 10 cm to below 12 cm); the bin
#'     labelled 9 holds all fish below 10 cm and the bin labelled 43 all fish
#'     of 42 cm and longer.}
#'   \item{data.wgt}{Mean weight at length in kg, same layout, the same in
#'     every year.}
#'   \item{data.mat}{Proportion mature at length, same layout, the same in
#'     every year.}
#'   \item{fit_args}{Settings shared by run_acl and run_alscl: rec.age = 1,
#'     nage = 10 (the last age class is a plus group), M = 0.5 per year,
#'     logistic survey catchability with sel_L50 = 10 and sel_L95 = 14 cm,
#'     len_mid, len_border (interior borders) and growth_step = 1.}
#'   \item{fit_config}{Two named lists, acl and alscl, with starting values of
#'     the growth parameters and a map that estimates t0 and fixes the
#'     coefficient of variation of length at age, cv_len, at 0.15. The alscl
#'     list also sets t0_lower = -2, so that t0 can be negative.}
#'   \item{age_readings}{List of two. length_at_age: data frame with period
#'     ("1983-2026" or a decade), age, mean_length and sd_length (cm), years
#'     (number of years in the mean) and n_aged (number of aged fish).
#'     index_at_age: matrix of the survey index by year (rows) and age 1 to 10
#'     (columns).}
#'   \item{ices}{List of three. M: natural mortality rate per year by age (rows
#'     1 to 5 and 6+) and year (columns 1983 to 2022). maturity: proportion
#'     mature by age and year (1991 to 2021). assessment: data frame with year
#'     (1982 to 2026), ssb (spawning stock biomass, t), recruitment_age0
#'     (thousands of fish), f_ages_2_5 (mean fishing mortality rate at ages 2
#'     to 5, per year) and catch (t). F and catch are missing for 2026.}
#'   \item{survey_coverage}{Data frame by year: hauls used, statistical
#'     rectangles, hauls_with_whiting, and hauls_missing, the number of valid
#'     hauls missing from the DATRAS catch-per-hour product across all
#'     areas and gears.}
#'   \item{provenance}{Survey, gear, areas, rules used to build each table,
#'     source of each setting, download dates, citations and licence.}
#' }
#' @details
#' ## How the index was built
#'
#' The index uses quarter 1 hauls recorded as GOV (Grande Ouverture
#' Verticale) bottom trawls in IBTS roundfish areas 1 to 7. For each year
#' and 1-cm length class, average the catch per hour across hauls within
#' each ICES statistical rectangle. Include zeros for hauls without whiting.
#' Give each sampled rectangle equal weight when averaging those means,
#' then sum over the length classes within each bin.
#'
#' ## Limits of the data
#'
#' The index comes from one survey in one quarter. The DATRAS product lacks
#' 63 of the 398 valid hauls of 2009 and 56 of the 389 valid hauls of 2012
#' (`survey_coverage$hauls_missing`); the index of these years is built from
#' the remaining hauls. The survey started to change to a new trawl in 2025,
#' and the index of 2025 and 2026 does not separate the hauls made with it
#' (see `provenance$gear`). Weight and maturity at length are one curve each
#' for all years.
#'
#' ## Settings
#'
#' The age readings inform the settings in `provenance$settings`. We used
#' 12 years as the maximum age in the estimator of Then et al. (2015).
#' This was the oldest age with at least three readings, a rule chosen
#' for this example. We rounded M to 0.50 per year and used it to choose
#' the number of age classes. The mean coefficient of variation of length
#' at ages 1 to 3 was 0.148, so we fixed cv_len at 0.15. The readings also
#' provided starting values for Linf, k and t0, which both models estimate.
#'
#' We assumed that relative survey catchability reaches 50 and 95 percent
#' at 10 and 14 cm in quarter 1. Both fits use this curve and M as fixed
#' inputs. The likelihood uses the index at length. The age tables provide
#' a consistency check because they share survey data with the fits.
#'
#' ## Age readings
#'
#' The survey samples otoliths by length class. To account for that
#' sampling, apply an annual age-length key to the survey index. Multiply
#' the index of each 1-cm length class by the proportion at each age among
#' fish aged in that class. Summing over length classes gives the index at
#' age. Weighting the class midpoints by the resulting indices gives the
#' mean and standard deviation of length at each age in the survey catch.
#' Compare these with `length_at_age(fit, "survey")`.
#'
#' For each age and period, the table gives the unweighted mean of annual
#' values for years with at least five aged fish at that age. Fish recorded
#' as a plus group are excluded from the length summaries. Age 1 refers to
#' the first quarter of the year after hatching.
#'
#' ## ICES tables
#'
#' Tables 22.15 and 22.14 of ICES (2026) provide M (1983 to 2022) and
#' maturity (1991 to 2021) for ages 1 to 5 and the 6+ group in this data
#' set. All 240 values of M and 186 maturity proportions match the
#' corresponding cells in the report.
#'
#' The 2026 ICES assessment of whiting in Subarea 4 and Division 7.d
#' (whg.27.47d) uses catch at age and model-based survey indices for
#' quarters 1 and 3. The quarter 1 data overlap with this example.
#' Compare trends and align cohorts by matching recruitment at age 1
#' with ICES recruitment at age 0 in the previous year.
#'
#' The script `data-raw/whiting_example.R` builds the object from the files in
#' `data-raw/whiting_example/`.
#' @source ICES Database of Trawl Surveys (DATRAS), extraction 12 November
#' 2026 of the North Sea International Bottom Trawl Survey (NS-IBTS), quarter 1.
#' ICES, Copenhagen, Denmark. \url{https://datras.ices.dk}
#'
#' ICES Stock Assessment Database. Copenhagen, Denmark. ICES. Accessed 13
#' November 2026. Assessment key 22488.
#' \url{https://standardgraphs.ices.dk/ViewSourceData.aspx?key=22488}
#'
#' ICES. 2026. Working Group on the Assessment of Demersal Stocks in the North
#' Sea and Skagerrak (WGNSSK). ICES Scientific Reports. 08:43. 1647 pp.
#' \doi{10.17895/ices.pub.32676345.v2}
#'
#' The public ICES data and WGNSSK report used here are available under
#' the Creative Commons Attribution 4.0 International licence (CC BY 4.0,
#' \url{https://creativecommons.org/licenses/by/4.0/}). See the ICES Data
#' Policy, \doi{10.17895/ices.pub.8883}. The package authors aggregated or
#' transcribed these tables and distribute them under CC BY 4.0. ICES did
#' not produce the derived tables. Their use implies no endorsement by ICES.
#' @references Then, A. Y., Hoenig, J. M., Hall, N. G. and Hewitt, D. A.
#' (2015). Evaluating the predictive performance of empirical estimators of
#' natural mortality rate using information on over 200 fish species. ICES
#' Journal of Marine Science 72, 82-92. \doi{10.1093/icesjms/fsu136}.
#' @seealso [YTF_example] for simulated data with known true values;
#'   [length_at_age()], [ssb_at_age()] and [relative_catch()] for the outputs
#'   that the check tables are compared with.
#' @examples
#' data(whiting_example)
#' dim(whiting_example$data.CatL)
#' whiting_example$fit_args[c("rec.age", "nage", "M", "sel_L50", "sel_L95")]
#' subset(whiting_example$age_readings$length_at_age, period == "1983-2026")
#' check_alscl_data(whiting_example, "alscl")$summary
#'
#' # A short series for a quicker fit, the first 20 years with the same
#' # settings
#' short <- whiting_example
#' for (tab in c("data.CatL", "data.wgt", "data.mat"))
#'   short[[tab]] <- short[[tab]][, 1:21]
#' check_alscl_data(short, "alscl")$summary
#' \dontrun{
#' # About 40 seconds per set of starting values; the complete series takes
#' # about 3 minutes
#' fit <- run_alscl(short, nstarts = 3, ncores = 3, start_spread = 0.5)
#' fit$start_diagnostics[, c("start_id", "objective", "convergence")]
#' fit$diagnostics$numerical_ok
#' }
"whiting_example"
