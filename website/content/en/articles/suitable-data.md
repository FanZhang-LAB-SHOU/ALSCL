# Check whether ALSCL suits your data

ACL and ALSCL estimate population trends and fishing mortality from one survey index by length. They need no age readings and no catch data. This page lists the data you need, the questions the two models can answer, other models for other data, and published applications. The last column of each table gives the source.

<h2 id="needs">1. Check the data you have</h2>

| What you need | What the model does with it | Source |
|---|---|---|
| A survey index for each length bin and time step, from a survey carried out in the same way over time | The models are fitted to these values and to nothing else | [Zhang and Cadigan (2022)](https://doi.org/10.1111/faf.12673), pages 1124 and 1132 |
| Mean weight and proportion mature for each length bin and time step | Converts numbers of fish into biomass and spawning stock biomass | Same paper, page 1124 |
| A value of natural mortality (M) | The survey informs total mortality. Subtracting M gives fishing mortality (F) | Same paper, page 1133 |
| Survey catchability by length | Links the index to the population. A survey index alone cannot determine it, so derive it from the selectivity of the survey gear and from how well the survey covers fish of each length | Same paper, pages 1124, 1132 and 1133 |

Check three assumptions for your stock before you fit:

- **Survey catchability at length stays the same over time** (pages 1124 and 1132). If the gear changed, fit the years with one gear, as the authors did for yellowtail flounder (page 1128), or supply catchability by length bin and time step with `survey_q`.
- **Growth does not change over time.** The authors point out that this does not hold for many stocks (page 1133).
- **One growth curve describes all fish in the index.** If males and females grow differently, consider an index for one sex. The authors fitted the index of females (page 1128).

[Prepare your survey data](data-preparation.html) explains how to arrange the tables and how to enter a time step without a survey.

<h2 id="questions">2. Check the question you want to answer</h2>

| Question | What you get | Source |
|---|---|---|
| How did abundance, spawning stock biomass and recruitment change? | Relative series with standard errors. Absolute values need an index and a catchability curve calibrated to the stock | [Zhang and Cadigan (2022)](https://doi.org/10.1111/faf.12673), page 1124 |
| How high is F at each age or length? | F per time step. Its level depends on the M and the catchability curve you supply | Same paper, pages 1124 and 1133 |
| How fast do the fish grow? | Estimates of `Linf` and `vbk`, or fixed values if you know them | Same paper, page 1133 |
| How high is natural mortality? | No estimate. M is an input | Same paper, page 1133 |
| What happens to the stock under a given future F? | One trajectory from `project_model()` for the F and recruitment you supply, without standard errors | Help page of `project_model()` |
| Is the stock overfished? | No answer. This version does not calculate reference points | |

The [North Sea whiting case](case-north-sea-whiting.html#sensitivity) shows how much the level of F can depend on the inputs. Three fits with different M or catchability gave a mean F of 0.08 to 0.36 per year for 2013-2025, although the log spawning stock biomass series of the two alternative fits had correlations of 0.97 and 0.99 with that of the base model. Report the trend and repeat the fit with other plausible inputs before you interpret the level.

<h2 id="model">3. Choose between ACL and ALSCL</h2>

Use ALSCL when fish of the same age differ widely in length. ACL can be sufficient when they have similar lengths. This is the advice of [Zhang and Cadigan (2022)](https://doi.org/10.1111/faf.12673), page 1130. In their simulations ALSCL had smaller errors when mortality or growth depended on length within an age class, and ACL had smaller errors when neither did.

`run_acl()` and `run_alscl()` read the same tables. You can fit both and [compare them](model-comparison.html).

<h2 id="other-data">4. If you have other data</h2>

One fit uses one survey index table. This version cannot use a second survey, landings, catch at length or age readings. Zhang and Cadigan (2022, page 1131) explain that catch data would enter as additional likelihood terms and would make the absolute stock size estimable. The package does not offer this yet. The models below use other data.

| Your data | Model to consider | Source |
|---|---|---|
| Total catch and a biomass index, without lengths | SPiCT | [README of SPiCT](https://github.com/DTUAqua/spict) |
| Lengths of the catch from at least one year, without a survey | LIME, which can also use catch and an abundance index | [README of LIME](https://github.com/merrillrudd/LIME) |
| One representative length sample and knowledge of the life history | LBSPR | [README of LBSPR](https://github.com/AdrianHordyk/LBSPR) |
| Many years of age compositions | ASAP or SAM | [Punt et al. (2020)](https://doi.org/10.1016/j.fishres.2020.105617), section 4 |
| Catch at length together with surveys, few age readings | Stock Synthesis, CASAL or MULTIFAN-CL | [Zhang and Cadigan (2022)](https://doi.org/10.1111/faf.12673), page 1122 |

<h2 id="applications">5. See where the models have been applied</h2>

| Stock | Model and data | Result | Source |
|---|---|---|---|
| Female yellowtail flounder, Grand Bank off Newfoundland, 1996-2017 | ALSCL, spring survey index by length | Relative abundance and biomass by age, growth and F. The biomass trend resembled that of the surplus production model used for the stock, but F was much higher | [Zhang and Cadigan (2022)](https://doi.org/10.1111/faf.12673), sections 2.4 and 4.4 |
| Antarctic krill | ACL and ALSCL, estimating total mortality | The two models differed in spawning stock biomass, relative abundance, growth and total mortality | [Dong et al. (2025)](https://doi.org/10.3354/meps14923), abstract |
| Redfish on the eastern Grand Bank (NAFO Divisions 3LN), from 1990 | ACL, with catch at length and three surveys | The authors do not propose the model for management advice, because survey and catch lengths disagreed and large process errors were needed | [Cadigan et al. (2024)](https://arxiv.org/abs/2407.04799), pages 1-2 and 13 |
| The same redfish stock | ACL, with survey indices and landings | No version of the model removed the very large process variances | [Perreault and Hatefi (2025)](https://www.nafo.int/Portals/0/PDFs/sc/2025/scr25-002.pdf), page 2 |

The two redfish models were written by their authors and include data that this package cannot use. Cadigan et al. (2024, page 13) note that ALSCL may be more appropriate when mortality depends on length.

<h2 id="next">What next</h2>

| What you want to do | Read |
|---|---|
| Install the package and run the example | [Install ALSCL and run a first fit](getting-started.html) |
| Arrange your tables and settings | [Prepare your survey data](data-preparation.html) |
| Follow a complete analysis of a real survey | [What can a fit to a real survey be used for?](case-north-sea-whiting.html) |
| Read the equations and assumptions | [Model principles](model-theory.html) |
