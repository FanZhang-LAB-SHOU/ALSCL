# Where the tests are

Test files in `tests/testthat/` are named by the release or review in which they were added,
not by feature. This table says which files to read or run for each part of the package.
Run one group with, for example, `devtools::test(filter = "retro")`.

| Part of the package | Test files (`test-*.R`) |
|:--|:--|
| ALSCL likelihood by length, automatic fallback and standard errors | `alscl-algorithm`, `blocked-standard-errors` |
| Correlation diagnostics and intervals for mean log recruitment | `correlation-uncertainty`, `recruitment-ci`, `recruitment-ar1` |
| Input checks, refit bounds and reporting | `audit-inputs`, `audit-refit`, `audit-finish`, `audit-followups` |
| Monthly survey data, open length bins and model comparisons | `audit-plots` |
| Model equations of the TMB templates, checked against independent R code | `model-core`, `review-tests-reference-likelihood`, `review-tests-growth-matrix`, `review-tests-stationarity`, `review-core-structure`, `review-core-structure-sets`, `review-core-options`, `ns-structure-names` (names of the structure sets, their earlier names, and the message for a part of a set), `ns-initial-deviations` (deviations of the initial numbers at age, cumulative or independent by age) |
| Fitting: starts, bounds, maps, refinement, multistart, parallel starts | `fit`, `review-core-fitting`, `map-controls-followup`, `refinement`, `parallel`, `parallel-startup-254`, `parallel-refinement`, `fit-state-review`, `core-225`, `core-performance`, `review-tests-estimation` |
| Standard errors, speed settings, compiled models, workers | `speed`, `speed-single-quantity`, `sdreport-comparison` (comparison of the parallel standard errors with `TMB::sdreport()` on a small model in each session), `compiled-models` (compiled models kept between sessions: the folder, loading without compiling, libraries that do not load or come from another process, incomplete copies, removal of old models), `review-infra-speed`, `review-infra-compile`, `review-infra-workers`, `review-infra-diagnostics`, `eigen5-254` (the message when compiling a template fails with TMB older than 1.9.25 and RcppEigen 0.5.0 or later) |
| Natural mortality by age and time step or by length, survey catchability supplied as `survey_q` and `survey_q_age`, `lorenzen_M()` and `survey_catchability()`: validation, the templates, retrospectives, hindcasts and projections | `ns-mortality-catchability`, `input-guards` (time labels) |
| Input reading and checks (tables, CSV, Excel, bundles, length bins) | `input`, `input-precision`, `input-workflow`, `survey-csv-shape`, `reader-edge-254` (Excel XML attributes), `bin-bounds-227`, `fit-bundle`, `review-workflows-bundle`, `review-workflows-excel` |
| Results: summaries, parameter and estimate tables, archives, S3 methods | `result-workflow`, `assessment-provenance`, `assessment-regression`, `review-workflows-archive`, `review-workflows-s3-methods`, `ytf-example`, `whiting-example` |
| Diagnostics, residuals and model comparison | `diagnostics`, `diagnostics-225`, `review-workflows-check-fit`, `comparison-review`, `comparison-screen`, `review-fixes-254` (restricted deviations and constant series), `review-workflows-compare`, `survey-comparison-archive` |
| Checks of a fit: parameters at their limit in practice, plausibility notes, advice, the message for a single start, `bounds = "wide"` for ACL | `ns-fit-checks` |
| Outputs for comparison with age readings and other assessments (`length_at_age()`, `ssb_at_age()`, `relative_catch()`) and the growth, length-at-age and catch tables of `compare_models()` | `ns-outputs` |
| Retrospectives, Mohn's rho, hindcasts, profiles, projections, scenarios | `retro-workflow`, `retro-fixed-defaults`, `data-retro-review`, `review-workflows-retro`, `review-workflows-plot-retro`, `review-tests-mohn-rho`, `hindcast-model`, `batch-profile-api`, `projection-fit-status`, `scientific-workflows`, `workflow-release229` |
| Operating models and simulation studies | `simulation`, `input-guards` (edited settings), `simulation-224`, `simulation-release228`, `simulation-review`, `simulation-consistency-review`, `simulation-provenance-243`, `simulation-summary-api`, `sim-model-api`, `sim-multistart`, `sim-tails-selectivity`, `simulate-fit`, `review-core-simulation`, `review-infra-sim`, `review-infra-summary`, `review-infra-tables`, `review-tests-operating-model`, `theme-simulation-contracts-242` |
| Self-test of a fitted model (`self_test()`, `plot_self_test()`): relative errors against the simulated truth of each replicate, starting values, reproducibility with a seed and with one or two workers, errors for legacy and failed fits | `ns-self-test` |
| Plots of fitted quantities (data, intervals, axes, facets, layouts and figure sizes) | `plot-review`, `plot-data-227`, `plot-workflow`, `plots-225`, `plot-release228`, `plot-semantics-release229`, `plot-arguments-240`, `plot-labels-review`, `plot-facets-reference-review`, `plot-archive-domain-review`, `singleton-plot-rendering`, `missing-lag-224`, `catchability-plot`, `survey-axis-label`, `survey-plot-gaps`, `survey-runs-and-axis-labels`, `review-plots-intervals`, `review-plots-axes`, `figure-fixes-250`, `figure-layout-250`, `axis-labels-252`, `followup-plots-254` (time and age labels, monthly time steps, predicted state quantities) |
| Comparison plots and growth plots | `comparison-plots-224`, `review-plots-compare-theme`, `vb-domain-theme-review`, `vb-style-227` |
| Plots of mean length at age (`plot_VB()`, `plot_compare_growth()`, `plot_length_at_age()`), relative catch (`plot_relative_catch()`), the natural mortality rate and survey catchability used in a fit (`plot_natural_mortality()`, `plot_survey_catchability()`) and the SSB from maturity at age in `plot_SSB()` | `ns-plots` |
| Theme, palettes and plot style | `theme-225`, `theme-226`, `palettes`, `plot-style-243`, `style-release229`, `fishing-theme-followup`, `population-theme-inheritance`, `default-style-250`, `readable-text-250` |
| Choice arguments in any letter case: plot types, theme keys, fits and workflows | `case-insensitive-252` |
| Help pages that the tests read, from the source tree or from the installed library (`helper-rd.R`) | `help-loading` |
| Fixes found in release reviews; each file covers several parts of the package, and its first lines say which | `ns-after-release` (fixes after release 2.4.4), `review-245`, `review-250`, `review-fixes-252`, `review-fixes-253`, `review-fixes-254`, `followup-inputs-254` (readers, hindcast folds, optimizer warnings, help of the fitting functions), `round2-fit-254` (help of polish and of the numerical checks, optimizer note, order of the arguments of diagnostic_metrics() and diagnose_model(), settings that fit_scenarios() does not use), `round2-inputs-254` (bundles, readers, time and length labels, simulation inputs), `round2-workflows-254` (projections, profiles, retrospectives, simulations, model comparisons, residual checks), `round2-compare-254` (comparison and self-test plots), `round2-theme-254` (theme, figure size, saving, single-fit plots), `round3-254`, `round4-254`, `round5-fit-254` (column names of M and survey_q and of a future M in project_model(), the rule of the time grid in the message and the help of growth_step, source fits without stored diagnostics in project_model() and simulate_fit(), time labels in fit_scenarios(), the message of nlminb() in compare_models(), the form in which the maximum absolute gradient is printed, help of diagnose_model() on the optimizer code and of create_parameters() on the other starts, numbers at length and age in help and messages), `round5-plots-254` (legend_pos and compare_legend_pos of the comparison plots, width of the legend keys of dashed lines, order of the legends of plot_retro(), labels of constant panels of plot_length_at_age(), room for a slanted tick label above an empty cell of a faceted figure, help of the growth plots on numbers at length and age, the spelling "centered" in the help of theme_acl()) |

Shared helpers:

- `helper-fixtures.R`: small inputs and fast fits (`fixture_frames()`, `cpp_fixture()`, `fit_fixture()`), and
  `growth_plot_fixture()`, which adds what the growth plots read to a hand-made result.
- `helper-rd.R`: `test_rd_database()`, which reads the help pages of the loaded package from its source
  tree or from its installed library; the tests of help text use it.
- `helper-review-reference.R`: independent R implementations of the age-length probability matrix
  (`ref_length_age_key()`), the growth transition matrix, the population dynamics and the joint
  negative log-likelihood of both models (original structure). Use these when a change to the
  templates must be checked against something that is not the template itself.

Notes for new tests:

- The suite runs with `stop_on_warning = TRUE`.
- A test run compiles the models into the temporary folder of its session. Set `ALSCL_TEST_CACHE` to a
  folder to keep the compiled models between runs. `helper-fixtures.R` also moves the folder for the user's
  cache files (`R_USER_CACHE_DIR`) into the temporary folder, so tests never write into the user's folder
  for compiled models.
- Many tests fit the small fixtures of `helper-fixtures.R` (`fit_fixture()`) without `skip_on_cran()`, so these
  fits also run when `NOT_CRAN` is unset. A new test that fits a bundled data set or runs many fits should
  call `skip_on_cran()`.
- Add a test to an existing file for the same part of the package where one exists; name a new file
  by feature (for example `test-retro-peel-step.R`).
