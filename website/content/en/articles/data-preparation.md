# Prepare your survey data

Prepare an input list `x` for `run_acl(x)` and `run_alscl(x)` and check it before fitting. The input list is an R list that holds the three survey tables and the settings of the models. [Install ALSCL](getting-started.html) and gather the survey index, mean weight and proportion mature by length and time step. Step 4 lists the biological inputs for your stock.

| Step | What you will have afterwards |
|---|---|
| 1. Lay out three tables | A workbook or three CSV files with identical rows and columns |
| 2. Choose the time step | A time grid without hidden gaps and a decision about zeros |
| 3. Read the files | The three tables as a list in R, already checked for alignment |
| 4. Add the biology | The input list `x` with your stock's settings |
| 5. Check the input list | A confirmation that `x` can be fitted, and the list of parameters that will be estimated |

<h2 id="table-layout">1. Lay out three matching tables</h2>

Download the [example workbook](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/data/ALSCL_Data_Entry_Example.xlsx) and replace the values in a copy. Keep the length bins in rows and the time steps in columns, in the same order in all three tables.

| Table | What to enter in each cell |
|---|---|
| `data.CatL` | Survey numbers at length or a standardized index, such as numbers per tow |
| `data.wgt` | Mean weight of one fish |
| `data.mat` | Proportion of fish that are mature, from 0 to 1 |

Use the same layout for an Excel workbook or three CSV files.

| Location | Rule |
|---|---|
| Sheet names | Exactly `data.CatL`, `data.wgt` and `data.mat` (or three CSV files with these names) |
| Cell A1 | `LengthBin`; no title rows above the header |
| Column A | One length bin per row; the example uses the midpoints 6, 8, ..., 50 cm |
| Row 1 | Increasing numeric time labels: 2000, 2001, ... for years; 2000, 2000.25, 2000.5, ... for quarters. Store them as numbers or text, not as dates |
| Other cells | One number per bin and time step; nothing else inside the grid |
| All three tables | Identical bins, time labels and order |

Under the three headings below, each table of the example is shown in full; the workbook and the CSV files in `docs/data` hold the same values. Scroll inside a table to see every time step. The header row and the `LengthBin` column stay in view. The line under each table gives the unit and a link to the CSV file.

<h3 id="survey-table">Survey index table data.CatL</h3>

Use the same standardization throughout the survey series. Decimal values are valid. A zero means the survey sampled the bin and caught no fish. For an unobserved bin, leave the cell blank or enter `NA`. Avoid a dash, `<1` or a zero for missing data.

**Check the scale before labelling plots.** With an index such as numbers per tow, report abundance, biomass, spawning stock biomass (SSB), recruitment and catch on a relative scale. The default logistic catchability approaches 1 for large fish. The models do not estimate the overall scale of catchability.

Absolute estimates require an index and catchability calibrated to stock abundance. For example, when expanding a swept-area survey to the stock area, account for the catchability of the survey gear. Multiplying every index value by the same constant changes the abundance scale but leaves fishing mortality rates on the same time scale.

<!-- data-table: docs/data/data.CatL.csv digits=3 -->

<h3 id="weight-table">Weight table data.wgt</h3>

Enter the mean weight of one fish in each bin and time step, in one unit throughout (the example uses kg). Every cell needs a value, because the model multiplies numbers by weight to obtain biomass. If you have a length-weight relationship instead of yearly measurements, fill all time steps with its values and say so when you report the assessment.

<!-- data-table: docs/data/data.wgt.csv digits=5 -->

<h3 id="maturity-table">Maturity table data.mat</h3>

Enter the proportion mature as a number between 0 and 1 (0.6 for 60%). Every cell needs a value; 0 and 1 are valid. Spawning stock biomass is numbers times weight times maturity, so this table decides which bins count as spawners.

<!-- data-table: docs/data/data.mat.csv digits=4 -->

<h2 id="time-and-bins">2. Choose the time step and handle gaps</h2>

The models advance the population one time step at a time, and `growth_step` is the length of that step in years, 1 for annual surveys and 0.25 for quarterly surveys. The time labels must lie on the regular grid that starts at the first label and has the spacing `growth_step`, so the models know how much time passed between two columns. A label within one hundredth of a time step of the grid is accepted and read as the grid value, so monthly labels (`growth_step = 1/12`) need three or more decimals, for example 2000.083; a fit stores the grid values in its element `year`. A time step without a survey stays in the table as a column of blank survey cells with its weight and maturity filled in; the models then treat that step as unobserved.

| Situation | What to enter |
|---|---|
| Annual survey, no survey in 2002 | Keep a 2002 column; leave its survey cells blank; fill weight and maturity |
| Quarterly survey | Labels 2000, 2000.25, 2000.5, 2000.75, ...; `growth_step = 0.25` in step 4 |
| One bin not observed in one time step | Leave that survey cell blank |
| A recorded zero | Keep the 0; decide in step 4 whether zeros are treated as missing (`zero_action = "missing"`, the default) or stop the fit (`"error"`) |

Supply one midpoint per length bin (`len_mid`) and one internal boundary between adjacent bins (`len_border`). With equally spaced midpoints, the internal boundaries lie halfway between them. Otherwise give the boundaries used in the survey. For unevenly spaced numeric labels, omitting `len_border` makes the model use the halfway points and issue a warning.

You can also label bins with intervals such as `7-9`, using a hyphen, an en dash or a minus sign. The first bin may have no lower bound and the last bin no upper bound, written for example as `<7` and `>49`. The model uses these labels to fill in a missing `len_mid` or `len_border`. Unless you supply both, adjacent intervals must meet without gaps.

<h2 id="import">3. Read the files into R</h2>

Use one of the two readers. Both return a list with the three tables, convert numeric text to numbers, and stop with a message when the tables differ.

```r
library(ALSCL)
# Once; only needed for Excel files.
if (getRversion() < "4.2.0") {
  install.packages("remotes")
  remotes::install_version("readxl", version = "1.4.5", upgrade = "never")
} else {
  install.packages("readxl")
}
tables <- read_survey_excel("my_survey.xlsx")
str(tables)
```

On R 4.1, use [readxl 1.4.5](https://github.com/tidyverse/readxl/blob/v1.4.5/DESCRIPTION), which supports that R version. The code above chooses it automatically. CSV files do not need readxl.

```r
# Three files data.CatL.csv, data.wgt.csv and data.mat.csv in one folder
tables <- read_survey_csv("my_data")
str(tables)
```

`str(tables)` should show three data frames with the same number of rows and columns, the first column of each being the length labels. When a table cannot be read, the message names the table and the length bin or row, and for a cell also the time step and the value. For example, `Not a number in length bin 14, time step 2002: "1,234.5"` points to a text entry in the grid, and "must match data.CatL length labels and time columns" means that the rows or columns of one table differ from the others. `read_survey_excel()` also stops when a cell holds an Excel error value such as `#DIV/0!` or `#N/A`, and names the sheet and the cells; only blank cells and `NA` denote missing values. It stops as well when the header row of a sheet holds dates, which Excel stores as day numbers (36526 for 1 January 2000). Enter the time labels as numbers, for example 2000 or 2000.25, and format these cells as numbers or text. A cell below the header row that is formatted as a date, or that holds TRUE or FALSE, also stops the import, and the message names the cell, for example `data.CatL!B2`. The format of the cell decides, not its value, so the number 45292 in a cell formatted as a number is kept. `read_survey_csv()` drops empty rows below a table and empty columns to its right, which a spreadsheet program writes when cells next to the table carry formatting, but an empty row inside a table is an error. It reads files with commas as separators and points as decimal marks; for a file separated by semicolons or tabs, as spreadsheet programs write in some locales, it stops with a message that names the file. Fix the file and read it again.

Keep one field for each time step, including missing observations. Under `LengthBin,2001,2002,2003`, write `10,1,,3` or `10,1,NA,3` when the 2002 survey value is missing. The row `10,1,3` is ambiguous, so the reader stops and identifies the file and row. If the last value is missing, keep the last comma or write `NA`.

For `.xlsx` and `.xlsm` files, a formula without a saved result also stops the import. Recalculate the workbook in Excel and save it, then read it again. A result of zero is valid. If the reader warns that it could not inspect the workbook, check missing cells against the original sheets before fitting.

<h3 id="import-details">Details on cell values and the outer bins</h3>

Native numeric columns retain their precision when other time columns contain numeric text or factors. This also applies when you pass tables directly to `run_acl()` or `run_alscl()`; diagnostics read the same values. Complex-valued cells are invalid.

In the calculation of the age-length transition matrix, the first and last length bins absorb the normal distribution's lower and upper tails, with mathematical bounds of negative and positive infinity. The distribution is not truncated at zero; this is a probability-allocation convention, not a negative observed length.

<h2 id="bundle">4. Add the biology and build the input list</h2>

`prepare_alscl_data()` combines the three tables with the settings both models share, `fit_args`, into the input list `x`. The settings describe your stock and your survey; the models take them as given.

| Setting | Meaning | Where the value comes from |
|---|---|---|
| `rec.age` | Age of the youngest age class in the model, in years | Age at which fish first appear in the survey |
| `nage` | Number of age classes, including the oldest (plus) group | Choose the starting age A of the plus group on the age grid, in years. Set `nage = 1 + (A - rec.age) / growth_step` |
| `M` | Natural mortality rate per time step, in one of the forms below | Use the stock assessment where available. With a reliable maximum age in years, one option for annual M is 5.40 divided by that age ([Hamel and Cope 2022](https://doi.org/10.1016/j.fishres.2022.106477), Eq. 7). Divide an annual rate by 4 for quarterly steps |
| `sel_L50`, `sel_L95` | Lengths at which survey catchability reaches 50% and 95% of its maximum, which is fixed at 1. Leave both out when `survey_q` is supplied | Calibration or comparative fishing trials for the survey gear. If borrowing a curve, document the assumption and test sensitivity to it. |
| `survey_q`, `survey_q_age` | Optional. Survey catchability at length supplied directly, and survey selectivity at age, which multiplies it | Next subsection |
| `growth_step` | Years per time step | Step 2 |
| `len_mid`, `len_border` | Bin midpoints and internal boundaries | Step 2 |
| `zero_action` | How a 0 in the survey table is treated | `"missing"` (default) or `"error"` |

```r
x <- prepare_alscl_data(tables, fit_args = list(
  rec.age = 1, nage = 15, M = 0.2, sel_L50 = 15, sel_L95 = 20,
  growth_step = 1, len_mid = seq(6, 50, 2), len_border = seq(7, 49, 2)))
saveRDS(x, "my_bundle.rds")
names(x)
```

The numbers above are the settings of the synthetic example; replace them with the values for your stock. `x` is a plain list, so `saveRDS()` keeps it for later sessions and `readRDS()` brings it back. Starting values and a `map` for each model can be added later as `fit_config`; without them the models use their default starting values and fix the parameters listed in [Choose the fitting settings](fitting-controls.html).

<h3 id="mortality-catchability">Natural mortality and survey catchability in other forms</h3>

```r
mid <- seq(6, 50, 2)
# M by age class, the same in every time step: a matrix with one column
M_age <- matrix(c(0.4, 0.3, rep(0.2, 13)), ncol = 1)
# M by length bin (ALSCL only): inversely proportional to length, 0.2 at 40 cm
M_length <- lorenzen_M(mid, M_ref = 0.2, L_ref = 40)
round(M_length, 2)
# A dome-shaped survey catchability in place of sel_L50 and sel_L95
q_dome <- survey_catchability(mid, "dome", L50 = 15, L95 = 20,
                              L50_desc = 42, L95_desc = 34, minimum = 0.2)
round(q_dome, 2)
x_dome <- prepare_alscl_data(tables, fit_args = list(
  rec.age = 1, nage = 15, M = M_age, survey_q = q_dome,
  growth_step = 1, len_mid = mid, len_border = seq(7, 49, 2)))
check_alscl_data(x_dome, "acl")$valid
```

The example uses `M_age` and `q_dome`. Check that `check_alscl_data(x_dome, "acl")$valid` returns `TRUE`. The vector `M_length` illustrates a separate option for ALSCL. All M values are rates per time step.

| How M varies | What to supply | Models |
|---|---|---|
| Constant | One number | ACL and ALSCL |
| By age, constant over time | A one-column matrix, `matrix(M_at_age, ncol = 1)` | ACL and ALSCL |
| By age and time step | A matrix with ages in rows and time steps in columns | ACL and ALSCL |
| By length | A numeric vector without dimensions, one value per length bin | ALSCL only |

**Check M at small lengths.** `lorenzen_M()` computes `M_ref * (length / L_ref)^exponent`. At the default exponent of -1, a rate of 0.2 at 40 cm gives 1.33 at 6 cm and 0.16 at 50 cm. If `M_ref` represents adults, choose `L_ref` from independent adult length data. Using the fitted `Linf` would make the assumed M depend on the fit.

The default approximates the within-population relationship reported by [Lorenzen et al. (2022), Table 2](https://doi.org/10.1016/j.fishres.2022.106327). Young juveniles below about 20% of asymptotic length may depart from this relationship ([Lorenzen 2022, Fig. 8](https://doi.org/10.1016/j.fishres.2022.106454)).

**Choose how to supply survey catchability.** Use either `sel_L50` and `sel_L95` or `survey_q`. Supplying both forms causes an error. Give `survey_q` one positive value per length bin. If gear changed, use a matrix with length bins in rows and time steps in columns. The optional `survey_q_age` gives survey selectivity at age, with one value per age class. These values multiply survey catchability at length, may be any positive number and are not rescaled to a maximum of one.

`survey_catchability()` produces a logistic or dome-shaped curve. For a dome-shaped curve, the descending logistic curve equals 0.95 at `L95_desc` and 0.5 at `L50_desc`. With `minimum = 0.2`, the adjusted descending factor equals 0.96 at 34 cm and 0.60 at 42 cm in this example. The function multiplies this factor by the ascending curve and scales the product to a peak of 1. The returned values at these lengths can therefore differ from 0.96 and 0.60.

For a matrix of `M` or `survey_q` with one column per time step, compare `colnames(M)` or `colnames(survey_q)` with `names(x$data.CatL)[-1]`. If one column gives a numeric time, every column must match its time step. Without time labels the package uses column order, so check that order yourself. Rows are also read in order. Row names that are ages, length labels or bin midpoints must follow the age classes or the length bins of the model; otherwise the fit and `check_alscl_data()` stop and name the first row out of place. Without row names, check the row order yourself.

A relative survey index alone gives limited information on the split between fishing and natural mortality. Fewer large fish in the survey may reflect lower survival, lower catchability or both ([Model principles](model-theory.html#survey)).

Use independent evidence, such as a multispecies assessment for M by age and time step or gear studies for survey catchability. Record the source of each input and [compare plausible alternatives](diagnostics.html#sensitivity) before reporting your estimates.

<h2 id="check">5. Check the input list before fitting</h2>

```r
check <- check_alscl_data(x, "acl")
check$valid
check$errors
check$warnings
check$summary
plan <- inspect_parameters(x, "acl")
plan[, c("parameter", "status", "natural_start", "n_free")]
```

`check_alscl_data()` prepares the data exactly as a fit would, without compiling anything, and reports whether the input list can be fitted. `check$summary` counts the bins, time steps, positive observations, zeros, blanks, time steps and bins without any observation, and the numbers of fixed-effect parameters (`free_fixed`) and random effects (`free_random`) that will be estimated. `inspect_parameters()` lists every parameter with its starting value on the natural scale and its status: `free` (estimated), `fixed` or `tied`. Run both again with `"alscl"` when you intend to fit that model.

If `check$valid` is `FALSE`, the messages in `check$errors` name the table, column or setting to correct; warnings point to things worth a look, such as many zeros or an unobserved time step. When the check passes, fit with `run_acl(x)` or `run_alscl(x)` and continue as in [Understand your first fit](first-model.html).

<h2 id="legacy">Repository script and compatibility data</h2>

Scripts that call `validate_survey_tables()` or `fit_survey_tables()` from `scripts/real_data_workflow.R` in the repository still work; the script's readers call the package functions above. The package also ships `example_data`, three ALSCL tables with 9 bins and the years 2001-2021 whose species, units and bin boundaries are undocumented; use it only to try the functions.

<h2 id="next">What next</h2>

| What you want to do | Read |
|---|---|
| Fit the input list and judge the result | [Understand your first fit](first-model.html) |
| Decide which parameters to fix or estimate, choose the F structure | [Choose the fitting settings](fitting-controls.html) |
| Follow a complete own-data example from CSV to saved results | [How do I fit my own survey data?](case-fit-survey.html) |
| Check the time grid of a quarterly survey | [Annual and quarterly time steps](case-studies.html) |
