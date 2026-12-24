# Compare the two ALSCL algorithms on the same survey, with identical starts.
# Rscript scripts/validate-alscl-surveys.R OUT CASE [BUNDLES]
# CASE: early, recent, symmetric, YTF or a species folder containing inputs_x.rds.
# BUNDLES is optional. Append -symmetric to a species name to test the
# alternative range for all correlations, or -year for shared F.
# No survey project files are written.
source("scripts/checkout_guard.R")
use_checkout_alscl(installed = TRUE)
args <- commandArgs(TRUE)
stopifnot(length(args) >= 2L)
out <- args[1L]
dir.create(out, recursive = TRUE, showWarnings = FALSE)
case <- args[2L]
if (case == "YTF") {
  x <- YTF_example
} else {
  if (case %in% c("early", "recent", "symmetric")) {
    x <- whiting_example
    years <- if (case == "early") 1983:2002 else 2005:2024
    if (case == "symmetric")
      x$fit_config$alscl$structure <- list(correlation_range = "symmetric")
  } else {
    species <- sub("-(symmetric|year)$", "", case)
    x <- readRDS(file.path(args[3L], species, "inputs_x.rds"))
    if (endsWith(case, "-year")) x$fit_config$alscl$F_structure <- "year"
    if (endsWith(case, "-symmetric"))
      x$fit_config$alscl$structure <- list(correlation_range = "symmetric")
    years <- 2005:2016
  }
  for (nm in c("data.CatL", "data.mat", "data.wgt")) {
    j <- match(years, names(x[[nm]]))
    stopifnot(!anyNA(j))
    x[[nm]] <- x[[nm]][c(1L, j)]
  }
}
stopifnot(isTRUE(check_alscl_data(x, "alscl")$valid))
alscl_speed(sd_cores = 1, framework = "CppAD")
options(ALSCL.se_level = "full", ALSCL.delta_method = "exact")
invisible(ALSCL:::.acl_compile("ALSCL"))
one <- function(method) {
  set.seed(123)
  f <- run_alscl(x, nstarts = 1L, ncores = 1L, silent = TRUE, algorithm = method)
  stopifnot(isTRUE(f$obj$env$data$index_by_length == 1L) == identical(f$algorithm, "length"))
  print(list(case = case, requested = method, used = f$algorithm, retry = f$algorithm_fallback,
             objective = f$opt$objective, elapsed = f$elapsed, gradient = f$max_abs_gradient,
             ok = f$diagnostics$numerical_ok, issues = f$diagnostics$issues))
  p <- extract_parameters(f)
  q <- extract_estimates(f, quantities = c("SSB", "F", "Rec"))
  list(meta = data.frame(case = case, request = method, used = f$algorithm,
         retry = length(f$algorithm_fallback) > 0L, first = min(f$year), last = max(f$year),
         elapsed = f$elapsed, objective = f$opt$objective, gradient = f$max_abs_gradient,
         fixed = length(f$opt$par), hessian = f$pdHess, ok = f$diagnostics$numerical_ok),
       par = f$opt$par, cov = f$vcov, sd = f$est_std, SSB = f$report$SSB,
       FL = f$report$FL, Rec = f$report$Rec, parameters = p, estimates = q)
}
a <- one("auto")
invisible(gc())
b <- one("original")
stopifnot(identical(dimnames(a$sd),dimnames(b$sd)),
          identical(a$parameters$parameter,b$parameters$parameter),
          identical(a$estimates$quantity,b$estimates$quantity))
write.csv(rbind(a$meta,b$meta), file.path(out,paste0(case,"-fits.csv")),row.names=FALSE)
diffs <- function(nm,x,y) {
  stopifnot(identical(dim(x),dim(y)), length(x)==length(y),
            identical(is.finite(x),is.finite(y)))
  i <- is.finite(y)
  d <- abs(x[i]-y[i])
  if (!any(i)) stop("No comparable values for ", nm)
  data.frame(case = case, item = nm, n = sum(i), missing = sum(!i),
             max_abs = max(d), max_scaled = max(d/pmax(1,abs(y[i]))))
}
tab <- do.call(rbind, c(lapply(c("par","cov","SSB","FL","Rec"), function(nm)
  diffs(nm,a[[nm]],b[[nm]])), list(
  diffs("objective",a$meta$objective,b$meta$objective),
  diffs("SE",a$sd[,2],b$sd[,2]),
  diffs("estimates",a$sd[,1],b$sd[,1]),
  diffs("95% CI",as.matrix(a$estimates[c("conf_low","conf_high")]),
                 as.matrix(b$estimates[c("conf_low","conf_high")])),
  diffs("parameter CI",as.matrix(a$parameters[c("conf_low","conf_high")]),
                       as.matrix(b$parameters[c("conf_low","conf_high")])))))
print(tab)
write.csv(tab,file.path(out,paste0(case,"-comparison.csv")),row.names=FALSE)
saveRDS(list(auto=a,original=b),file.path(out,paste0(case,".rds")))
# A fallback to the original path cannot demonstrate algorithm agreement.
if (a$meta$used == "length" && all(c(a$meta$ok,b$meta$ok))) {
  stopifnot(tab$max_abs[tab$item == "objective"] < 1e-8,
            all(tab$max_scaled < 1e-6))
} else {
  message("Review the convergence diagnostics and the algorithm used. Exclude this pair from the agreement evidence.")
}
