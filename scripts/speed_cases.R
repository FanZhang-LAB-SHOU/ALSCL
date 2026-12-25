# Fit arguments of the benchmark cases and the name of the processor, used by
# the scripts that time fits. YTF_example uses the conditional
# configuration bundled with this checkout; flatfish and tuna follow
# scripts/case_studies.R. YTF10 is YTF_example with five more fixed-effect
# parameters estimated, ten in all. These cases are simulated. whiting is the
# real survey index of whiting_example with its bundled configuration, for the
# first 20 years (1983 to 2002), so that every case has 20 time steps.
speed_case_args <- function(case, model, repo = ".") {
  if (case %in% c("YTF", "YTF10", "whiting")) {
    name <- if (case == "whiting") "whiting_example" else "YTF_example"
    e <- new.env()
    load(file.path(repo, "data", paste0(name, ".rda")), envir = e)
    x <- e[[name]]
    tables <- x[c("data.CatL", "data.wgt", "data.mat")]
    if (case == "whiting") tables <- lapply(tables, function(d) d[c("LengthBin", as.character(1983:2002))])
    fit_args <- c(tables, x$fit_args, x$fit_config[[tolower(model)]])
    if (case == "YTF10")
      fit_args$map[c("log_Linf", "log_vbk", "log_cv_len", "logit_log_R",
                     if (model == "ACL") "log_std_log_N0" else "log_sigma_log_N0")] <- NULL
  } else {
    z <- readRDS(file.path(repo, "docs", "data", "cases", case, "truth.rds"))
    pa <- z$parameters; sm <- z$truth
    years <- 2000 + (seq_len(sm$nyear) - 1) * pa$growth_step
    frame <- function(m) {
      d <- data.frame(LengthBin = as.character(pa$len_mid), m, check.names = FALSE)
      names(d) <- c("LengthBin", as.character(years)); d
    }
    p <- if (model == "ACL") list(log_Linf = log(pa$Linf), log_vbk = log(pa$vbk), t0 = pa$t0,
           log_cv_len = log(pa$cv_L), log_std_log_F = log(pa$F_sd / sqrt(1 - pa$F_ar^2)),
           log_std_log_N0 = log(pa$std_logN0), logit_log_R = qlogis(pa$R_ar))
         else list(log_Linf = log(pa$Linf), log_vbk = log(pa$vbk), log_t0 = log(pa$t0),
           log_cv_len = log(pa$cv_L), log_cv_grow = log(pa$cv_inc), log_sigma_log_F = log(pa$F_sd / sqrt(1 - pa$F_ar^2)),
           log_sigma_log_N0 = log(pa$std_logN0), logit_log_R = qlogis(pa$R_ar))
    m <- lapply(p, function(v) factor(NA))
    if (model == "ALSCL") m$logit_log_F_l <- m$logit_log_F_y <- factor(NA)
    fit_args <- list(data.CatL = frame(t(sm$SN_at_len)), data.wgt = frame(sm$weight),
                     data.mat = frame(sm$mat), rec.age = pa$rec.age, nage = pa$nage, M = pa$M,
                     sel_L50 = pa$q_surv_L50, sel_L95 = pa$q_surv_L95, len_mid = pa$len_mid,
                     len_border = pa$len_border[-c(1, length(pa$len_border))],
                     growth_step = pa$growth_step, parameters = p, map = m)
  }
  fit_args
}

# The name of the processor, NA when it cannot be read.
processor_name <- function() tryCatch(trimws(switch(Sys.info()[["sysname"]],
  Linux = sub("^[^:]*: *", "", grep("^model name", readLines("/proc/cpuinfo"), value = TRUE)[1L]),
  Darwin = system2("sysctl", c("-n", "machdep.cpu.brand_string"), stdout = TRUE),
  # readRegistry() warns about values of other types in the same key.
  Windows = suppressWarnings(utils::readRegistry("HARDWARE\\DESCRIPTION\\System\\CentralProcessor\\0"))$ProcessorNameString,
  NA_character_)), error = function(e) NA_character_)
