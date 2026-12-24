#' Create starting values and bounds for ACL or ALSCL fits
#'
#' Returns complete lists of starting values and lower and upper bounds of
#' the fixed-effect parameters of ACL or ALSCL, on the working scale (log or
#' logit), for no preset or a species preset. Use them to see the defaults and
#' to choose values that match the biology and units of the assessment. A fit
#' takes some starting values from the data instead, and complete lists passed
#' to [run_acl()] or [run_alscl()] replace those values; to change one starting
#' value, give that entry only (see "Passing values to a fit" in Details).
#'
#' @param model_type Character. Either \code{"acl"} or \code{"alscl"}.
#'   Determines which TMB model parameter names and defaults to use.
#'   Letter case does not matter.
#' @param species Character or NULL. Optional species preset:
#'   \code{"flatfish"} (the annual operating model of a flatfish like
#'   yellowtail flounder, Linf 60), \code{"tuna"} (the quarterly tuna
#'   operating model, Linf 152), or \code{"krill"} (Antarctic krill-like,
#'   Linf 60 to 90).
#'   When NULL (default), generic defaults are used.
#'   Each preset supplies initial values and bounds; inspect these before
#'   fitting a different stock. See Details.
#'   Letter case does not matter.
#' @param parameters A named list of starting values that replace the
#'   defaults (or those of the preset); NULL (default) keeps all of them.
#' @param parameters.L A named list of lower bounds that replace the
#'   defaults; NULL (default) keeps them.
#' @param parameters.U A named list of upper bounds that replace the
#'   defaults; NULL (default) keeps them.
#' @param bounds Character. \code{"default"} gives the default bounds.
#'   \code{"wide"} gives ACL the bounds that ALSCL has for five
#'   parameters; see Details. It has no effect for \code{model_type = "alscl"}.
#'   Entries of \code{parameters.L} and \code{parameters.U} replace the bounds
#'   of either choice.
#'   Letter case does not matter.
#'
#' @return A list with three elements: \code{parameters}, \code{parameters.L},
#'   and \code{parameters.U}. Each is a named list of parameter values with
#'   names matching the corresponding TMB model template.
#'
#' @details
#' ## Passing values to a fit
#'
#' A fit does not take every starting value from these lists. [run_acl()] and
#' [run_alscl()] take the starting values of mean_log_R and log_init_Z from the
#' data (the survey index and M), and the starting value and bounds of Linf
#' from the length bins (always for ALSCL; for ACL when the defaults do not
#' suit the bins); the Details of [run_acl()] and [run_alscl()] give the rules.
#' An input list such as [YTF_example] also stores starting values in
#' `fit_config` (for ACL in `x$fit_config$acl$parameters`). Passing the
#' complete lists returned here in `parameters`, `parameters.L` and
#' `parameters.U`, or storing them in `fit_config`, replaces all of these: the
#' values taken from the data and the starting values stored in the input list.
#' To change one starting value, assign that entry only, for example
#' `x$fit_config$acl$parameters$log_Linf <- log(65)` for an input list, or give
#' `parameters = list(log_Linf = log(65))` when the fit is called with tables;
#' the other parameters keep the starting values stored in the input list, the
#' defaults or the values taken from the data.
#'
#' ## Species presets
#'
#' A species preset returns the starting values and bounds listed below.
#' They come from simulation operating models and are not settings checked
#' for a stock; whether a fit converges depends on the data, the model
#' assumptions and the optimizer, and must be checked for each fit.
#'
#' \tabular{lllllll}{
#'   \strong{Preset}  \tab \strong{Linf} \tab \strong{vbk} \tab \strong{nage} \tab \strong{M} \tab \strong{growth_step} \tab \strong{Notes} \cr
#'   flatfish \tab 60  \tab 0.2  \tab 15 \tab 0.2 \tab 1    \tab annual flatfish operating model \cr
#'   tuna     \tab 152 \tab 0.38 \tab 20 \tab 0.2 \tab 0.25 \tab quarterly tuna operating model \cr
#'   krill    \tab 90/60 \tab 0.3 \tab 5/7 \tab 0.3/0 \tab 1 \tab starting Linf 90 (ACL) or 60 (ALSCL) \cr
#' }
#'
#' The nage, M and growth_step columns describe the workflows that the
#' presets come from; this function does not set them. Presets return only
#' starting values and bounds, so supply the biology to run_acl() or
#' run_alscl(). The starting value of Linf in the krill preset for ACL is 90,
#' and Linf is estimated unless \code{map = list(log_Linf = factor(NA))} fixes
#' it. No preset creates a map. The list printed by
#' \code{create_parameters("acl", species = "?")} names the flatfish and tuna
#' operating models M7 and M6.
#'
#' ## Parameter names in ACL and ALSCL
#'
#' \tabular{lll}{
#'   \strong{Concept}            \tab \strong{ACL name}     \tab \strong{ALSCL name} \cr
#'   SD of N0 deviations         \tab log_std_log_N0        \tab log_sigma_log_N0 \cr
#'   SD of R deviations          \tab log_std_log_R         \tab log_sigma_log_R \cr
#'   SD of F deviations          \tab log_std_log_F         \tab log_sigma_log_F \cr
#'   F correlation (age/length)  \tab logit_log_F_a         \tab logit_log_F_l \cr
#'   t0 parameter                \tab t0 (raw scale)        \tab log_t0 (log scale) \cr
#'   Observation error SD        \tab log_std_index         \tab log_sigma_index \cr
#' }
#'
#' ALSCL has one more parameter, \code{log_cv_grow}, the logarithm of the
#' coefficient of variation of the growth increment, which sets the spread
#' of the growth transition matrix.
#'
#' ## Wide bounds for ACL
#'
#' Without a species preset, the default upper bounds of ACL are lower than
#' those of ALSCL for five parameters, and ACL fits to other stocks than the
#' yellowtail flounder example often stop at them. \code{bounds = "wide"}
#' gives ACL the ALSCL bounds of these parameters, listed below on the
#' natural scale (rates per time step, k per year).
#'
#' \tabular{llll}{
#'   \strong{Parameter} \tab \strong{Quantity} \tab \strong{Default bounds} \tab \strong{Wide bounds} \cr
#'   log_init_Z     \tab initial total mortality rate \tab 0.01 to 1 \tab 0.01 to 10 \cr
#'   mean_log_F     \tab median fishing mortality rate \tab 0.01 to 1 \tab 0.01 to 2 \cr
#'   log_std_log_N0 \tab standard deviation of the initial numbers at age (log scale) \tab 0 to 1 \tab 0 to 10 \cr
#'   log_std_log_R \tab standard deviation of recruitment (log scale) \tab 0.01
#'   to 1 \tab 0.01 to 10 \cr log_vbk \tab von Bertalanffy growth rate
#'   parameter k \tab 0.1 to 1 \tab 0.05 to 2 \cr
#' }
#'
#' With a species preset the ACL and ALSCL bounds of these parameters are
#' equal, so \code{bounds} changes nothing. Starting values are not changed.
#'
#' @examples
#' # Generic ACL starting values with the default bounds, which are narrower
#' # than those of ALSCL for five parameters (see Details)
#' p <- create_parameters("acl")
#'
#' # Flatfish preset, the starting values and bounds of the flatfish operating
#' # model; check them before fitting another stock
#' p <- create_parameters("acl", species = "flatfish")
#'
#' # Tuna preset for ALSCL, for quarterly dynamics
#' p <- create_parameters("alscl", species = "tuna")
#'
#' # Krill ACL preset with another starting value of Linf
#' p <- create_parameters("acl", species = "krill",
#'   parameters = list(log_Linf = log(85)))
#'
#' # ACL with the bounds of ALSCL for five parameters
#' exp(unlist(create_parameters("acl", bounds = "wide")$parameters.U[
#'   c("log_init_Z", "mean_log_F", "log_std_log_N0", "log_std_log_R", "log_vbk")]))
#'
#' # List available presets
#' create_parameters("acl", species = "?")
#'
#' @export
create_parameters <- function(model_type = c("acl", "alscl"),
                              species      = NULL,
                              parameters   = NULL,
                              parameters.L = NULL,
                              parameters.U = NULL,
                              bounds       = c("default", "wide")) {

  if (is.null(model_type) || is.list(model_type)) {
    legacy <- list(parameters = model_type, lower = species, upper = parameters)
    model_type <- "acl"; species <- NULL
    parameters <- legacy$parameters; parameters.L <- legacy$lower; parameters.U <- legacy$upper
  }
  model_type <- .acl_match_choice(model_type, partial = TRUE)
  bounds <- .acl_match_choice(bounds, partial = TRUE)

  # =========================================================================
  # Backward compatibility: run_acl()/run_alscl() may call
  #   create_parameters("acl", params_list, params_L, params_U)
  # using the OLD positional signature (without species).
  # If species got a list, it's actually the parameters argument.
  # Shift all positional arguments back.
  # =========================================================================
  if (!is.null(species) && is.list(species)) {
    # species actually received 'parameters' (old 2nd positional arg)
    # parameters actually received 'parameters.L' (old 3rd)
    # parameters.L actually received 'parameters.U' (old 4th)
    old_params   <- species
    old_params_L <- parameters
    old_params_U <- parameters.L

    species      <- NULL
    parameters   <- old_params
    parameters.L <- old_params_L
    parameters.U <- old_params_U
  }

  # =========================================================================
  # Species presets -- biologically-calibrated starting values and bounds
  # sourced from actual assessment scripts:
  #   flatfish: A7.R (ACL) + M7 operating model (ALSCL)
  #   tuna:     ALSCL_simulation.R (both ACL & ALSCL)
  #   krill:    ACL_krill.R (ACL) + auto_alscl_2.R (ALSCL)
  # =========================================================================
  if (!is.null(species) && is.character(species)) {

    # Help: list available presets
    if (length(species) == 1 && species == "?") {
      message("Available species presets for create_parameters():\n",
              "  'flatfish' -- M7 yellowtail flounder (annual, Linf=60, nage=15)\n",
              "  'tuna'     -- M6 tuna (quarterly, Linf=152, nage=20)\n",
              "  'krill'    -- Antarctic krill (starting Linf: ACL=90; ALSCL=60; map controls fixes)\n",
              "Use species = NULL for the defaults without a preset; for ACL, ",
              "bounds = \"wide\" gives the wider bounds of ALSCL for five parameters.")
      return(invisible(NULL))
    }

    species <- .acl_match_choice(species, c("flatfish", "tuna", "krill"), "species", partial = TRUE)

    # -----------------------------------------------------------------------
    # FLATFISH (M7) -- annual, age-based, Linf=60, vbk=0.2
    # ACL source: A7.R   |  ALSCL: adapted from A7.R with ALSCL naming
    # -----------------------------------------------------------------------
    if (species == "flatfish") {
      if (model_type == "acl") {
        defaults <- list(
          log_init_Z     = log(0.5),
          log_std_log_N0 = log(0.5),
          mean_log_R     = 5,
          log_std_log_R  = log(0.2),
          logit_log_R    = log(0.75 / 0.25),
          mean_log_F     = log(0.3),
          log_std_log_F  = log(0.8),
          logit_log_F_y  = log(0.75 / 0.25),
          logit_log_F_a  = log(0.75 / 0.25),
          log_vbk        = log(0.2),
          log_Linf       = log(60),
          t0             = 1 / 60,
          log_cv_len     = log(0.3),
          log_std_index  = log(0.1)
        )
        defaults_L <- list(
          log_init_Z     = log(0.01),
          log_std_log_N0 = -Inf,
          mean_log_R     = log(10),
          log_std_log_R  = log(0.01),
          logit_log_R    = -30,
          mean_log_F     = log(0.01),
          log_vbk        = log(0.1),
          log_Linf       = log(10),
          log_cv_len     = log(0.01),
          log_std_index  = -20
        )
        defaults_U <- list(
          log_init_Z     = log(1),
          log_std_log_N0 = log(1),
          mean_log_R     = 10,
          log_std_log_R  = log(1),
          logit_log_R    = 20,
          mean_log_F     = log(1),
          log_vbk        = log(1),
          log_Linf       = log(100),
          log_cv_len     = log(1),
          log_std_index  = log(1)
        )
      } else {
        defaults <- list(
          log_init_Z       = log(0.5),
          log_sigma_log_N0 = log(0.5),
          mean_log_R       = 5,
          log_sigma_log_R  = log(0.2),
          logit_log_R      = log(0.75 / 0.25),
          mean_log_F       = log(0.3),
          log_sigma_log_F  = log(0.8),
          logit_log_F_y    = log(0.75 / 0.25),
          logit_log_F_l    = log(0.75 / 0.25),
          log_vbk          = log(0.2),
          log_Linf         = log(60),
          log_t0           = log(1 / 60),
          log_cv_len       = log(0.3),
          log_cv_grow      = log(0.2),
          log_sigma_index  = log(0.1)
        )
        defaults_L <- list(
          log_init_Z       = log(0.01),
          log_sigma_log_N0 = -Inf,
          mean_log_R       = log(10),
          log_sigma_log_R  = log(0.01),
          logit_log_R      = -30,
          mean_log_F       = log(0.01),
          log_vbk          = log(0.1),
          log_Linf         = log(10),
          log_cv_len       = log(0.01),
          log_cv_grow      = log(0.01),
          log_sigma_index  = -20
        )
        defaults_U <- list(
          log_init_Z       = log(1),
          log_sigma_log_N0 = log(1),
          mean_log_R       = 10,
          log_sigma_log_R  = log(1),
          logit_log_R      = 20,
          mean_log_F       = log(1),
          log_vbk          = log(1),
          log_Linf         = log(100),
          log_cv_len       = log(1),
          log_cv_grow      = log(1),
          log_sigma_index  = log(1)
        )
      }

    # -----------------------------------------------------------------------
    # TUNA (M6) -- quarterly, length-based dynamics, Linf=152, vbk=0.38
    # Source: ALSCL_simulation.R (both operating model & assessment)
    # -----------------------------------------------------------------------
    } else if (species == "tuna") {
      if (model_type == "acl") {
        defaults <- list(
          log_init_Z     = log(1),
          log_std_log_N0 = log(0.5),
          mean_log_R     = 5,
          log_std_log_R  = log(0.3),
          logit_log_R    = log(0.75 / 0.25),
          mean_log_F     = log(0.2),
          log_std_log_F  = log(0.5),
          logit_log_F_y  = log(0.75 / 0.25),
          logit_log_F_a  = log(0.75 / 0.25),
          log_vbk        = log(0.38),
          log_Linf       = log(152),
          t0             = 1 / 152,
          log_cv_len     = log(0.2),
          log_std_index  = log(0.1)
        )
        defaults_L <- list(
          log_init_Z     = log(0.1),
          log_std_log_N0 = log(0.01),
          mean_log_R     = 1,
          log_std_log_R  = log(0.01),
          logit_log_R    = -20,
          mean_log_F     = log(0.0001),
          log_vbk        = log(0.1),
          log_Linf       = log(100),
          log_cv_len     = log(0.01),
          log_std_index  = log(0.01)
        )
        defaults_U <- list(
          log_init_Z     = log(3),
          log_std_log_N0 = log(5),
          mean_log_R     = 10,
          log_std_log_R  = log(1),
          logit_log_R    = 10,
          mean_log_F     = log(1),
          log_vbk        = log(0.5),
          log_Linf       = log(200),
          log_cv_len     = log(1),
          log_std_index  = log(1)
        )
      } else {
        defaults <- list(
          log_init_Z       = log(1),
          log_sigma_log_N0 = log(0.5),
          mean_log_R       = 5,
          log_sigma_log_R  = log(0.3),
          logit_log_R      = log(0.75 / 0.25),
          mean_log_F       = log(0.2),
          log_sigma_log_F  = log(0.5),
          logit_log_F_y    = log(0.75 / 0.25),
          logit_log_F_l    = log(0.75 / 0.25),
          log_vbk          = log(0.38),
          log_Linf         = log(152),
          log_t0           = log(1 / 152),
          log_cv_len       = log(0.2),
          log_cv_grow      = log(0.2),
          log_sigma_index  = log(0.1)
        )
        defaults_L <- list(
          log_init_Z       = log(0.1),
          log_sigma_log_N0 = log(0.01),
          mean_log_R       = 1,
          log_sigma_log_R  = log(0.01),
          logit_log_R      = -20,
          mean_log_F       = log(0.0001),
          log_vbk          = log(0.1),
          log_Linf         = log(100),
          log_cv_len       = log(0.01),
          log_cv_grow      = log(0.01),
          log_sigma_index  = log(0.01)
        )
        defaults_U <- list(
          log_init_Z       = log(3),
          log_sigma_log_N0 = log(5),
          mean_log_R       = 10,
          log_sigma_log_R  = log(1),
          logit_log_R      = 10,
          mean_log_F       = log(1),
          log_vbk          = log(0.5),
          log_Linf         = log(200),
          log_cv_len       = log(1),
          log_cv_grow      = log(1),
          log_sigma_index  = log(1)
        )
      }

    # -----------------------------------------------------------------------
    # KRILL -- ACL: nage=5, M=0.3, Linf=90 (fixed via map)
    #         ALSCL: nage=7, M=0, Linf=60 (estimated, bounds 40-70)
    # ACL source: ACL_krill.R  |  ALSCL source: auto_alscl_2.R
    # -----------------------------------------------------------------------
    } else if (species == "krill") {
      if (model_type == "acl") {
        defaults <- list(
          log_init_Z     = log(0.5),
          log_std_log_N0 = log(1),
          mean_log_R     = 5,
          log_std_log_R  = log(1),
          logit_log_R    = log(0.01 / 0.99),
          mean_log_F     = log(0.3),
          log_std_log_F  = log(1),
          logit_log_F_y  = log(0.75 / 0.25),
          logit_log_F_a  = log(0.75 / 0.25),
          log_vbk        = log(0.3),
          log_Linf       = log(90),       # typically fixed via map for krill
          t0             = 1 / 60,
          log_cv_len     = log(0.3),
          log_std_index  = log(0.1)
        )
        defaults_L <- list(
          log_init_Z     = log(0.01),
          log_std_log_N0 = -Inf,
          mean_log_R     = log(10),
          log_std_log_R  = log(0.01),
          logit_log_R    = -30,
          mean_log_F     = log(0.01),
          log_vbk        = log(0.1),
          log_Linf       = log(50),
          log_cv_len     = log(0.01),
          log_std_index  = log(0.01)
        )
        defaults_U <- list(
          log_init_Z     = log(10),
          log_std_log_N0 = log(10),
          mean_log_R     = 20,
          log_std_log_R  = log(10),
          logit_log_R    = 20,
          mean_log_F     = log(2),
          log_vbk        = log(1),
          log_Linf       = log(100),
          log_cv_len     = log(1),
          log_std_index  = log(1)
        )
      } else {
        defaults <- list(
          log_init_Z       = log(0.5),
          log_sigma_log_N0 = log(1),
          mean_log_R       = 5,
          log_sigma_log_R  = log(1),
          logit_log_R      = log(0.01 / 0.99),
          mean_log_F       = log(0.3),
          log_sigma_log_F  = log(1),
          logit_log_F_y    = log(0.75 / 0.25),
          logit_log_F_l    = log(0.75 / 0.25),
          log_vbk          = log(0.3),
          log_Linf         = log(60),     # estimated (not fixed) for krill ALSCL
          log_t0           = log(1 / 60),
          log_cv_len       = log(0.3),
          log_cv_grow      = log(0.3),
          log_sigma_index  = log(0.1)
        )
        defaults_L <- list(
          log_init_Z       = log(0.01),
          log_sigma_log_N0 = -Inf,
          mean_log_R       = log(10),
          log_sigma_log_R  = log(0.01),
          logit_log_R      = -30,
          mean_log_F       = log(0.01),
          log_vbk          = log(0.1),
          log_Linf         = log(40),     # krill ALSCL: Linf bounds 40-70
          log_cv_len       = log(0.01),
          log_cv_grow      = log(0.01),
          log_sigma_index  = log(0.01)
        )
        defaults_U <- list(
          log_init_Z       = log(10),
          log_sigma_log_N0 = log(10),
          mean_log_R       = 20,
          log_sigma_log_R  = log(10),
          logit_log_R      = 20,
          mean_log_F       = log(2),
          log_vbk          = log(1),
          log_Linf         = log(70),     # krill ALSCL: Linf bounds 40-70
          log_cv_len       = log(1),
          log_cv_grow      = log(1),
          log_sigma_index  = log(1.5)
        )
      }
    }

  # =========================================================================
  # Generic defaults (no species preset) -- wide-range, conservative
  # =========================================================================
  } else {

    if (model_type == "acl") {

      defaults <- list(
        log_init_Z     = log(0.5),
        log_std_log_N0 = log(0.5),
        mean_log_R     = 5,
        log_std_log_R  = log(0.2),
        logit_log_R    = log(0.75 / 0.25),
        mean_log_F     = log(0.3),
        log_std_log_F  = log(0.8),
        logit_log_F_y  = log(0.75 / 0.25),
        logit_log_F_a  = log(0.75 / 0.25),
        log_vbk        = log(0.2),
        log_Linf       = log(60),
        t0             = 1 / 60,
        log_cv_len     = log(0.3),
        log_std_index  = log(0.1)
      )

      defaults_L <- list(
        log_init_Z     = log(0.01),
        log_std_log_N0 = -Inf,
        mean_log_R     = log(10),
        log_std_log_R  = log(0.01),
        logit_log_R    = -30,
        mean_log_F     = log(0.01),
        log_vbk        = log(0.1),
        log_Linf       = log(10),
        log_cv_len     = log(0.01),
        log_std_index  = -20
      )

      defaults_U <- list(
        log_init_Z     = log(1),
        log_std_log_N0 = log(1),
        mean_log_R     = 10,
        log_std_log_R  = log(1),
        logit_log_R    = 20,
        mean_log_F     = log(1),
        log_vbk        = log(1),
        log_Linf       = log(100),
        log_cv_len     = log(1),
        log_std_index  = log(1.5)
      )

    } else {

      defaults <- list(
        log_init_Z       = log(0.5),
        log_sigma_log_N0 = log(1),
        mean_log_R       = 5,
        log_sigma_log_R  = log(1),
        logit_log_R      = log(0.01 / 0.99),
        mean_log_F       = log(0.3),
        log_sigma_log_F  = log(1),
        logit_log_F_y    = log(0.75 / 0.25),
        logit_log_F_l    = log(0.75 / 0.25),
        log_vbk          = log(0.4),
        log_Linf         = log(60),
        log_t0           = log(1 / 60),
        log_cv_len       = log(0.3),
        log_cv_grow      = log(0.3),
        log_sigma_index  = log(0.1)
      )

      defaults_L <- list(
        log_init_Z       = log(0.01),
        log_sigma_log_N0 = -Inf,
        mean_log_R       = log(10),
        log_sigma_log_R  = log(0.01),
        logit_log_R      = -30,
        mean_log_F       = log(0.01),
        log_vbk          = log(0.05),
        log_Linf         = log(20),
        log_cv_len       = log(0.01),
        log_cv_grow      = log(0.01),
        log_sigma_index  = log(0.01)
      )

      defaults_U <- list(
        log_init_Z       = log(10),
        log_sigma_log_N0 = log(10),
        mean_log_R       = 20,
        log_sigma_log_R  = log(10),
        logit_log_R      = 20,
        mean_log_F       = log(2),
        log_vbk          = log(2),
        log_Linf         = log(200),
        log_cv_len       = log(1),
        log_cv_grow      = log(1),
        log_sigma_index  = log(1.5)
      )
    }
  }

  if (is.null(species)) {
    defaults_L$mean_log_R <- -20
    defaults_U$mean_log_R <- 30
  }
  # Bounds exist for every fixed parameter; maps determine which enter nlminb.
  missing_L <- setdiff(names(defaults), names(defaults_L))
  missing_U <- setdiff(names(defaults), names(defaults_U))
  defaults_L[missing_L] <- as.list(rep(-Inf, length(missing_L)))
  defaults_U[missing_U] <- as.list(rep(Inf, length(missing_U)))
  # The bounds of the F standard deviation, the F correlations and t0 are the
  # same for every model and preset and are set here only.
  for (nm in intersect(c("log_std_log_F", "log_sigma_log_F"), names(defaults))) {
    defaults_L[[nm]] <- log(.01); defaults_U[[nm]] <- log(5)
  }
  for (nm in intersect(c("logit_log_F_y", "logit_log_F_a", "logit_log_F_l"), names(defaults))) {
    defaults_L[[nm]] <- -20; defaults_U[[nm]] <- 20
  }
  if ("t0" %in% names(defaults)) {defaults_L$t0 <- -5; defaults_U$t0 <- 5}
  if ("log_t0" %in% names(defaults)) {defaults_L$log_t0 <- -20; defaults_U$log_t0 <- log(5)}
  # bounds = "wide": ACL takes the bounds that ALSCL has for the same request.
  if (bounds == "wide" && model_type == "acl") {
    wide <- .acl_wide_bounds(if (is.character(species)) species else NULL)
    defaults_L[names(wide$lower)] <- wide$lower
    defaults_U[names(wide$upper)] <- wide$upper
  }
  override_lists <- list(parameters = parameters, parameters.L = parameters.L, parameters.U = parameters.U)
  for (list_name in names(override_lists)) {
    overrides <- override_lists[[list_name]]
    if (is.null(overrides)) next
    if (!is.list(overrides) || (length(overrides) && (is.null(names(overrides)) || anyDuplicated(names(overrides)))))
      stop(list_name, " must be a named list with one entry per parameter.", call. = FALSE)
    unknown <- setdiff(names(overrides), names(defaults))
    if (length(unknown)) {
      # The two models name the same quantities differently; point to the equivalent name.
      other <- c(t0 = "log_t0", log_t0 = "t0", log_std_log_N0 = "log_sigma_log_N0",
        log_sigma_log_N0 = "log_std_log_N0", log_std_log_R = "log_sigma_log_R", log_sigma_log_R = "log_std_log_R",
        log_std_log_F = "log_sigma_log_F", log_sigma_log_F = "log_std_log_F", log_std_index = "log_sigma_index",
        log_sigma_index = "log_std_index", logit_log_F_a = "logit_log_F_l", logit_log_F_l = "logit_log_F_a")
      hint <- other[intersect(unknown, names(other))]
      hint <- hint[hint %in% names(defaults)]
      stop(list_name, " has parameter(s) that the ", toupper(model_type), " model does not have: ",
           paste(unknown, collapse = ", "), ". ",
           if (length(hint)) paste0("The ", toupper(model_type), " name is ",
             paste(sprintf("%s (not %s)", hint, names(hint)), collapse = ", "), ". ") else "",
           "Known parameters: ", paste(names(defaults), collapse = ", "), ".", call. = FALSE)
    }
    bad <- names(overrides)[!vapply(overrides, function(x) is.numeric(x) && length(x) == 1L && !is.na(x), logical(1))]
    if (length(bad))
      stop("Each entry of ", list_name, " must be one number; check ", paste(bad, collapse = ", "), ".", call. = FALSE)
  }

  # =========================================================================
  # Merge user overrides (partial updates supported via modifyList)
  # =========================================================================
  params   <- if (!is.null(parameters))   modifyList(defaults,   parameters)   else defaults
  params_L <- if (!is.null(parameters.L)) modifyList(defaults_L, parameters.L) else defaults_L
  params_U <- if (!is.null(parameters.U)) modifyList(defaults_U, parameters.U) else defaults_U

  list(parameters = params, parameters.L = params_L, parameters.U = params_U)
}


#' @rdname create_parameters
#' @details \code{create_parameters_alscl()} is a convenience wrapper that calls
#'   \code{create_parameters("alscl", ...)}.
#' @export
create_parameters_alscl <- function(species      = NULL,
                                    parameters   = NULL,
                                    parameters.L = NULL,
                                    parameters.U = NULL) {
  create_parameters("alscl", species, parameters, parameters.L, parameters.U)
}
