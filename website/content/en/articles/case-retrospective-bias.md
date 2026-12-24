# Do estimates change when recent data are removed?

On this page you run a retrospective analysis of ACL and ALSCL on the synthetic YTF example. Each model is refitted after removing the last one, two and three time steps. Each of these shorter fits, called a peel, is compared with the full model (the fit to all time steps), and Mohn's rho summarizes the revisions. You need the package installed ([Install ALSCL](getting-started.html)); each analysis runs four fits, and [Run a retrospective analysis](retrospectives.html) explains the function and its tables. At the end you have both results, their figures and a saved folder.

<h2 id="run">1. Run the ALSCL retrospective analysis</h2>

```r
library(ALSCL)
data("YTF_example")
x <- YTF_example
rb <- retro_alscl(x, nyear = 3, train_times = 2, silent = TRUE)
rb$fit_diagnostics
rb$rho_text
plot_retro(rb, rho_digits = 3)
```

The last positive survey index in `YTF_example` is in 2019, so the default full model ends in 2019. The three peels end in 2018, 2017 and 2016. `nyear` sets the number of peels. Each peel removes another time step by default. On quarterly data use `peel_step = 4` to remove one year at a time. Each fit needs at least two time steps. To use multiple workers, set `ncores` in the retrospective call ([Run a retrospective analysis](retrospectives.html#run)).

Read `rb$fit_diagnostics` first. The full model (`Peel = 0`) and all three peels passed the convergence diagnostics (gradient, Hessian and covariance matrices, and parameters at a bound or limit) in the [recorded run](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/results/retro_diagnostics_ALSCL.csv). Each peel removed 23 additional positive survey values, one per length bin. The cumulative counts in `positive_removed_total` were 23, 46 and 69.

Check `positive_removed` on your own data. When a peel removes no additional positive values, the default analysis warns and withholds Mohn's rho. A fit that fails the convergence diagnostics, a missing terminal comparison or a full-model estimate of zero can also leave `rb$rho_text$Rho` unavailable. Inspect `rb$errors` and the convergence diagnostics. Use `rb$raw_rho_text` for diagnosis only.

![Bundled ALSCL retrospective example](../assets/manual/figures/ytf/retro_ALSCL.png)

Each line is one fit, colored by its last time step (under the default style the full model is orange and the peels are grey); the open point marks the terminal estimate that rho compares with the full model at the same time step. Peels that follow the full model for most of the series and split from it only in the last years, as here, show that the largest visible revisions are near the end of the series. In the recorded run rho is 0.022 for biomass, 0.010 for spawning stock biomass (SSB), 0.016 for abundance and −0.0051 for recruitment ([rho_ALSCL.csv](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/results/rho_ALSCL.csv)); a positive value means the peels gave higher terminal estimates on average, and a negative value lower ones. Terms of opposite sign cancel in the mean, so read `rb$rho_by_peel` as well. If no fit produced estimates, `plot_retro()` stops and asks you to read `fit_diagnostics` and `errors`.

<h2 id="acl">2. Run the ACL analysis and compare the two models</h2>

```r
ra <- retro_acl(x, nyear = 3, train_times = 2, silent = TRUE)
ra$fit_diagnostics
ra$rho_text
plot_retro(ra, rho_digits = 3)
```

![Synthetic YTF: ACL retrospective trajectories](../assets/manual/figures/ytf/retro_ACL.png)

Both models use the same observations and three peels. For biomass, SSB and total abundance, ACL has the smaller absolute Mohn's rho (the signed ACL values are 0.0054, 0.0070 and −0.0018, respectively). For recruitment, rho is −0.0105 for ACL and −0.0051 for ALSCL. In both models the peels therefore gave lower terminal recruitment estimates on average, and the absolute rho is larger for ACL. Inspect the individual terminal comparisons in `rho_by_peel` for their signs and magnitudes. [ACL results](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/results/rho_ACL.csv) · [ALSCL results](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/results/rho_ALSCL.csv).

<h2 id="save">3. Save the record</h2>

```r
dir.create("my_retrospective", showWarnings = FALSE)
write.csv(rb$results, "my_retrospective/alscl_trajectories.csv", row.names = FALSE)
write.csv(rb$rho_text, "my_retrospective/alscl_rho.csv", row.names = FALSE)
write.csv(rb$fit_diagnostics, "my_retrospective/fit_diagnostics.csv", row.names = FALSE)
write.csv(rb$rho_by_peel, "my_retrospective/rho_by_peel.csv", row.names = FALSE)
write.csv(ra$rho_text, "my_retrospective/acl_rho.csv", row.names = FALSE)
p_retro <- plot_retro(rb, rho_digits = 3)
acl_save_plot(p_retro, "my_retrospective/alscl.png")
saveRDS(list(ACL = ra, ALSCL = rb, fit_args = x$fit_args,
             fit_config = x$fit_config), "my_retrospective/results.rds")
writeLines(capture.output(sessionInfo()), "my_retrospective/session.txt")
list.files("my_retrospective")
```

The results are tables without a live TMB object, so `saveRDS()` keeps them whole and `plot_retro()` redraws them in a new session. `acl_save_plot()` saves a package plot at 300 dpi in the size that `acl_figure_size()` recommends for its layout. The folder records every fit's series, rho per quantity and peel, the convergence diagnostics, the figure, the settings of `x` and the session information. For your own assessment, run the analysis with the settings of the fit you report, so that the peels differ from the full model only in the removed observations; with quarterly data the four peels of `nyear = 4` remove one to four quarters.

<h2 id="next">What next</h2>

| What you want to do | Read |
|---|---|
| Read every returned table and the rho formula | [Run a retrospective analysis](retrospectives.html) |
| Repair a peel that failed the convergence diagnostics | [Judge whether a fit can be used](diagnostics.html) |
| Score predictions of the withheld time steps | [Can the fitted model reproduce observations and predict withheld time steps?](case-model-validation.html) |
| Run the peels on more cores | [Speed settings](speed.html) |
