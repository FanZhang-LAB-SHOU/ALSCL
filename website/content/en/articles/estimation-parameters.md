# Estimation parameter lists

On this page you see every fixed-effect parameter of both models (every parameter that is not a random effect), its transformation to the natural scale, and the starting values and bounds of a preset. The keys are the entries of `parameters`, `parameters.L` and `parameters.U`, on the working scale (log or logit).

| ACL key | ALSCL key | Transform to natural scale | Meaning |
|---|---|---|---|
| `log_init_Z` | `log_init_Z` | exp |Total mortality parameter used to construct the initial age structure|
| `log_std_log_N0` | `log_sigma_log_N0` | exp |Standard deviation of the initial log-number-at-age deviations|
| `mean_log_R` | `mean_log_R` | exp |Log recruitment process mean; exp gives its natural-scale median|
| `log_std_log_R` | `log_sigma_log_R` | exp |Marginal SD of log recruitment deviations|
| `logit_log_R` | `logit_log_R` | plogis; 2 * plogis - 1 with `correlation_range = "symmetric"` |Recruitment correlation, between 0 and 1 by default and between -1 and 1 with the symmetric range|
| `mean_log_F` | `mean_log_F` | exp |Log F process mean; exp gives its natural-scale median|
| `log_std_log_F` | `log_sigma_log_F` | exp |Marginal SD of log F deviations|
| `logit_log_F_y` | `logit_log_F_y` | As `logit_log_R` |Correlation of F between time steps|
| `logit_log_F_a` | `logit_log_F_l` | As `logit_log_R` |Correlation of F between ages (ACL) or length bins (ALSCL)|
| `log_vbk` | `log_vbk` | exp |Growth rate parameter k of the von Bertalanffy curve, per year|
| `log_Linf` | `log_Linf` | exp |Asymptotic length|
| `t0` | `log_t0` |Identity (ACL); `t0_lower` + exp (ALSCL)|Age at length zero, t0, of the von Bertalanffy curve; in ALSCL it lies above `t0_lower`, which is 0 by default, so it is positive unless you set a negative `t0_lower`|
| `log_cv_len` | `log_cv_len` | exp |Coefficient of variation of length among fish of the same age|
| none | `log_cv_grow` | exp |Coefficient of variation of growth increments|
| `log_std_index` | `log_sigma_index` | exp |Standard deviation of the observation error (log scale)|

<h2 id="inspect">1. Inspect a preset</h2>

```r
p <- create_parameters(model_type = "alscl", species = "flatfish")
keys <- names(p$parameters)
parameter_table <- data.frame(
  Parameter = keys,
  Start = unlist(p$parameters[keys]),
  Lower = unlist(p$parameters.L[keys]),
  Upper = unlist(p$parameters.U[keys]))
parameter_table
p$parameters$log_sigma_index <- log(0.15)
p$parameters.U$log_sigma_index <- log(0.5)
fixed_index <- list(log_sigma_index = factor(NA))
```

`create_parameters()` returns the three lists for the model and preset. Unless they are supplied, a fit takes the starting values of `mean_log_R` and `log_init_Z` from the data, and the starting value and bounds of `Linf` from the length bins (for ACL only when the defaults do not suit the bins); `inspect_parameters()` shows the values that a fit uses. Complete lists passed to a fit or stored in the input list replace these values, so give only the entries you change ([Choose the fitting settings](fitting-controls.html#starts)). A changed starting value or bound does not change whether a parameter is estimated; a `map` entry such as `fixed_index` fixes it. The random effects `dev_log_R` (recruitment deviations), `dev_log_F` (F deviations) and `dev_log_N0` (initial log-number-at-age deviations) have no key above. [Choose the fitting settings](fitting-controls.html#correlation-range) explains `correlation_range` and `t0_lower`. `create_parameters(model_type = "acl", bounds = "wide")` returns the ACL lists with the ALSCL bounds of five parameters ([Choose the fitting settings](fitting-controls.html#starts)). In ALSCL with the original structure, `Linf` and `k` set the growth increment at length, and the standard deviations of the F and recruitment processes are marginal standard deviations in both models; [Model principles](model-theory.html#paper-differences) explains both.

<h2 id="next">What next</h2>

| What you want to do | Read |
|---|---|
| Fix or release parameters in the input list | [Choose the fitting settings](fitting-controls.html) |
| See the default fixes and releases in a complete script | [How do I fit my own survey data?](case-fit-survey.html) |
