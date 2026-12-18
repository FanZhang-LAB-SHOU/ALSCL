# 从仓库根目录运行 / Run from the repository root after installing ALSCL.
# YTF 是参数列表；此脚本创建可直接拟合的教学数据 / YTF is a parameter list.
#
# 能重现什么 / What this script reproduces:
# 这段代码用 ALSCL 2.0.0 模拟了 data/YTF_example.rda 的三张表（种子 4）/
#   This code simulated the three tables of data/YTF_example.rda with
#   ALSCL 2.0.0 (seed 4).
# 用之后的版本（已用 2.5.4 核对）重跑，三张表只在浮点舍入误差内相同，并非逐位
#   相同 / Rerun with a later version (checked with 2.5.4), it gives the same
#   tables to within floating-point rounding (relative differences up to about
#   4 × 10⁻¹⁵), not bit for bit.
# 保存的对象保留 2.0.0 的三张表、truth 和 parameters；之后只改过 fit_config
#   （2.4.3.9000，见 provenance$fit_config_note）/ The stored object keeps the
#   tables, truth and parameters of 2.0.0; only fit_config has changed since,
#   in 2.4.3.9000 (provenance$fit_config_note).
# 用 ALSCL 2.5.4 重建的对象与保存的对象有以下差别 / A rebuild with ALSCL 2.5.4
#   differs from the stored object in these fields:
#   data.CatL、data.mat：多数单元格的最后几位不同，data.wgt 相同 /
#     data.CatL, data.mat: the last digits of most cells (data.wgt is the same);
#   parameters：多出 observation_years，years 为 1920-2019（保存的为 2000-2099）/
#     observation_years is added, and years runs 1920-2019 (stored: 2000-2099);
#   truth：多出 first.year、years、burn_in 和 provenance，nyear 为整数，
#     各数组的最后几位不同 / first.year, years, burn_in and provenance are
#     added, nyear is an integer, and the arrays differ in the last digits.
#   fit_args、fit_config 和 provenance 相同 / fit_args, fit_config and
#     provenance are the same.
# 用已安装的版本列出这些差别 / To list these differences with the installed
#   version: source("data-raw/YTF_example.R"); compare_ytf_example()
#
# source() 只定义函数，不写任何文件 / Sourcing this file defines the functions
#   and writes nothing.
# 作为脚本运行时（Rscript data-raw/YTF_example.R），列出差别并保存对象：三张表、
#   truth 和 parameters 取自保存的对象，fit_args、fit_config 和 provenance 取自
#   本脚本；按目前的设置，保存的对象与原对象完全相同 / Run as a script, it lists
#   the differences and saves data/YTF_example.rda with the tables, truth and
#   parameters of the stored object and with fit_args, fit_config and
#   provenance from this file; with the present settings it saves the stored
#   object unchanged.
# 要用重建结果替换三张表，改为保存 build_ytf_example()，并在
#   provenance$code_version 中记录所用版本 / To replace the tables by a
#   rebuild, save build_ytf_example() instead and record the installed version
#   in provenance$code_version.
library(ALSCL)
data("YTF", package = "ALSCL")

build_ytf_example <- function() {
  # 固定算法与种子，退出时恢复随机状态 / Pin and restore the RNG state.
  old_kind <- RNGkind()
  had_seed <- exists(".Random.seed", envir = .GlobalEnv, inherits = FALSE)
  if (had_seed) old_seed <- get(".Random.seed", envir = .GlobalEnv)
  on.exit({
    do.call(RNGkind, as.list(old_kind))
    if (had_seed) assign(".Random.seed", old_seed, envir = .GlobalEnv)
    else if (exists(".Random.seed", envir = .GlobalEnv, inherits = FALSE))
      rm(".Random.seed", envir = .GlobalEnv)
  }, add = TRUE)
  RNGkind("Mersenne-Twister", "Inversion", "Rejection")
  folder <- tempfile("ytf-simulation-")
  dir.create(folder)
  on.exit(unlink(folder, recursive = TRUE), add = TRUE)

  # 全部共有生物参数取自 YTF，特别是 std_SN=0.1 / Reuse YTF, including std_SN=0.1.
  shared <- intersect(names(YTF), names(formals(initialize_params)))
  overrides <- YTF[setdiff(shared, "nyear")]
  pa <- do.call(initialize_params, c(list(
    species = "flatfish", nyear = 80 + YTF$nyear, burn_in = 80,
    first.year = 2000, growth_step = 1, observation_error = "independent"
  ), overrides))
  bio <- sim_cal(pa)
  truth <- sim_data(bio, pa, iter_range = 4L, return_iter = 4L,
                    output_dir = folder)
  years <- 2000 + seq_len(truth$nyear) - 1
  frame <- function(x) {
    ans <- data.frame(LengthBin = as.character(pa$len_mid), x,
                      check.names = FALSE)
    names(ans) <- c("LengthBin", as.character(years))
    ans
  }
  # 条件拟合固定已知生物参数；不用于证明可识别性 / Conditional teaching fits.
  # F_sd 是新息标准差；模型的 F 标准差是边际标准差 / F_sd is the innovation SD;
  # the models take the marginal SD of the AR(1) process.
  F_marginal_sd <- pa$F_sd / sqrt(1 - pa$F_ar^2)
  p_acl <- list(log_Linf = log(pa$Linf), log_vbk = log(pa$vbk),
    t0 = pa$t0, log_cv_len = log(pa$cv_L), log_std_log_F = log(F_marginal_sd),
    log_std_log_N0 = log(pa$std_logN0), logit_log_R = qlogis(pa$R_ar))
  p_alscl <- list(log_Linf = log(pa$Linf), log_vbk = log(pa$vbk),
    log_t0 = log(pa$t0), log_cv_len = log(pa$cv_L),
    log_cv_grow = log(pa$cv_inc), log_sigma_log_F = log(F_marginal_sd),
    log_sigma_log_N0 = log(pa$std_logN0), logit_log_R = qlogis(pa$R_ar))
  fixed <- function(x) setNames(rep(list(factor(NA)), length(x)), names(x))
  m_acl <- fixed(p_acl)
  m_alscl <- fixed(p_alscl)
  m_alscl$logit_log_F_l <- factor(NA)
  m_alscl$logit_log_F_y <- factor(NA)

  list(
    data.CatL = frame(t(truth$SN_at_len)),
    data.wgt = frame(truth$weight), data.mat = frame(truth$mat),
    parameters = pa, truth = truth,
    fit_args = list(rec.age = pa$rec.age, nage = pa$nage, M = pa$M,
      sel_L50 = pa$q_surv_L50, sel_L95 = pa$q_surv_L95,
      len_mid = pa$len_mid,
      len_border = pa$len_border[-c(1L, length(pa$len_border))],
      growth_step = 1),
    fit_config = list(acl = list(parameters = p_acl, map = m_acl),
                     alscl = list(parameters = p_alscl, map = m_alscl)),
    provenance = list(
      kind = "Synthetic teaching data; not observations from the paper",
      species = "Yellowtail flounder (Limanda ferruginea)",
      parameter_source = "ALSCL::YTF with flatfish operating-model defaults",
      # 保存的三张表由 2.0.0 模拟，运行本脚本时保留 / The stored tables were
      # simulated with 2.0.0, and running this file keeps them.
      code_version = "2.0.0", seed = 4L,
      rng = c("Mersenne-Twister", "Inversion", "Rejection"),
      generating_model = "age_based", burn_in_years = 80,
      observation_years = years, observation_log_sd = pa$std_SN,
      observation_error = "independent",
      time_labels = "2000:2019 are illustrative labels, not sampling dates",
      doi = "10.1111/faf.12673",
      # 2.4.3.9000 修改 fit_config 时加入的说明 / The note added when
      # fit_config changed in 2.4.3.9000.
      fit_config_note = paste(
        "Fixed log F standard deviation is the marginal SD of the AR(1) process,",
        "F_sd / sqrt(1 - F_ar^2); set in 2.4.3.9000. Data are unchanged.")))
}

# 读取本仓库保存的对象 / Read the stored object of this checkout.
stored_ytf_example <- function(file = file.path("data", "YTF_example.rda")) {
  if (!file.exists(file))
    stop(file, " does not exist; run this script from the repository root.",
         call. = FALSE)
  e <- new.env(parent = emptyenv())
  load(file, envir = e)
  e$YTF_example
}

# 要保存的对象：三张表、truth 和 parameters 取自保存的对象，其余取自重建的对象 /
# The object to save: the tables, truth and parameters of the stored object,
# and fit_args, fit_config and provenance of the rebuilt one.
ytf_example_to_save <- function(rebuilt = build_ytf_example(),
                                stored = stored_ytf_example()) {
  kept <- c("data.CatL", "data.wgt", "data.mat", "parameters", "truth")
  rebuilt[kept] <- stored[kept]
  rebuilt
}

# 比较重建的对象与保存的对象并打印差别 / Compare a rebuilt object with the
# stored one and print the differences: for each table the largest relative
# difference and the number of cells that differ, and for each other
# component the fields present in only one object and the common fields that
# differ. Returns the differences invisibly.
compare_ytf_example <- function(rebuilt = build_ytf_example(),
                                stored = stored_ytf_example()) {
  force(rebuilt)
  force(stored)
  relative <- function(a, b) {
    d <- abs(a - b) / pmax(abs(a), abs(b))
    d[a == b] <- 0
    max(c(0, d), na.rm = TRUE)
  }
  listing <- function(x) if (length(x)) paste(x, collapse = ", ") else "none"
  range_text <- function(x) if (length(x) == 1L) format(x) else
    paste(format(min(x)), "to", format(max(x)))
  # 句中的小数写成 3.8 x 10^-15，与拟合的消息相同；表中保留 R 的格式 /
  # Numbers in a sentence in the form 3.8 x 10^-15, as in the messages of a
  # fit; the table keeps the formatting of R.
  sentence_number <- function(x) {
    text <- format(signif(x, 2))
    if (!grepl("e", text, fixed = TRUE)) return(text)
    exponent <- floor(log10(abs(x)))
    mantissa <- signif(x / 10^exponent, 2)
    if (abs(mantissa) >= 10) {
      mantissa <- mantissa / 10
      exponent <- exponent + 1
    }
    paste0(format(mantissa), " x 10^", exponent)
  }
  # 只在最后几位不同的数值字段返回 NA，其余返回差别说明 / NA for numbers that
  # differ only in the last digits; otherwise a description of the difference.
  describe <- function(a, b) {
    if (is.numeric(a) && is.numeric(b) && length(a) == length(b) &&
        identical(dim(a), dim(b))) {
      if (!identical(as.vector(is.na(a)), as.vector(is.na(b))))
        return("missing values (NA) in different elements")
      if (all(a == b, na.rm = TRUE)) {
        values <- if (length(a) == 1L) "the same value" else "the same values"
        if (identical(typeof(a), typeof(b)))
          return(paste(values, "with other attributes"))
        return(paste0(values, ", stored as ", typeof(a), " and rebuilt as ",
                      typeof(b)))
      }
      if (relative(a, b) < 1e-10) return(NA_character_)
      return(paste0("stored ", range_text(a), ", rebuilt ", range_text(b)))
    }
    if (is.character(a) && is.character(b) && length(a) == 1L && length(b) == 1L)
      return(paste0("stored \"", a, "\", rebuilt \"", b, "\""))
    paste0("stored ", class(a)[1L], " of length ", length(a), ", rebuilt ",
           class(b)[1L], " of length ", length(b))
  }

  cat("Rebuilt with ALSCL ", as.character(utils::packageVersion("ALSCL")),
      "; the stored tables were simulated with ALSCL ",
      stored$provenance$code_version, ".\n", sep = "")
  cat("Components only in the stored object: ",
      listing(setdiff(names(stored), names(rebuilt))), "\n", sep = "")
  cat("Components only in the rebuilt object: ",
      listing(setdiff(names(rebuilt), names(stored))), "\n", sep = "")

  tables <- intersect(c("data.CatL", "data.wgt", "data.mat"),
                      intersect(names(stored), names(rebuilt)))
  cat("\nTables: largest relative difference, cells that differ\n")
  table_rows <- lapply(tables, function(n) {
    a <- stored[[n]]
    b <- rebuilt[[n]]
    same_layout <- identical(names(a), names(b)) &&
      identical(a$LengthBin, b$LengthBin)
    if (!same_layout) {
      cat(sprintf("  %-9s  the length bins or time steps differ\n", n))
      return(data.frame(table = n, max_relative = NA_real_,
                        cells_differ = NA_integer_, cells = NA_integer_))
    }
    a <- as.matrix(a[-1L])
    b <- as.matrix(b[-1L])
    row <- data.frame(table = n, max_relative = relative(a, b),
                      cells_differ = sum(a != b), cells = length(a))
    cat(sprintf("  %-9s  %-8s  %d of %d\n", n, format(row$max_relative, digits = 2),
                row$cells_differ, row$cells))
    row
  })

  others <- setdiff(intersect(names(stored), names(rebuilt)), tables)
  same <- others[vapply(others, function(n) identical(stored[[n]], rebuilt[[n]]),
                        logical(1))]
  fields <- list()
  for (n in setdiff(others, same)) {
    a <- stored[[n]]
    b <- rebuilt[[n]]
    cat("\n", n, "\n", sep = "")
    if (!is.list(a) || !is.list(b)) {
      note <- describe(a, b)
      cat("  ", if (is.na(note)) "the last digits differ" else note, "\n", sep = "")
      next
    }
    only_stored <- setdiff(names(a), names(b))
    only_rebuilt <- setdiff(names(b), names(a))
    common <- intersect(names(a), names(b))
    differ <- common[!vapply(common, function(k) identical(a[[k]], b[[k]]),
                             logical(1))]
    notes <- vapply(differ, function(k) describe(a[[k]], b[[k]]), character(1))
    digits <- differ[is.na(notes)]
    cat("  only in the stored object: ", listing(only_stored), "\n", sep = "")
    cat("  only in the rebuilt object: ", listing(only_rebuilt), "\n", sep = "")
    for (k in differ[!is.na(notes)]) cat("  ", k, ": ", notes[[k]], "\n", sep = "")
    if (length(digits)) {
      largest <- max(vapply(digits, function(k) relative(a[[k]], b[[k]]), numeric(1)))
      cat("  last digits differ (largest relative difference ",
          sentence_number(largest), "): ", listing(digits), "\n", sep = "")
    }
    fields[[n]] <- list(only_stored = only_stored, only_rebuilt = only_rebuilt,
                        differ = differ)
  }
  cat("\nThe same in both objects: ", listing(same), "\n", sep = "")
  invisible(list(tables = do.call(rbind, table_rows), fields = fields,
                 same = same))
}

# source() 只定义上面的函数；作为脚本运行时保存数据 / Sourcing this file
# defines the functions only; running it as a script saves the data set.
if (sys.nframe() == 0L) {
  stored <- stored_ytf_example()
  rebuilt <- build_ytf_example()
  compare_ytf_example(rebuilt, stored)
  YTF_example <- ytf_example_to_save(rebuilt, stored)
  dir.create("data", showWarnings = FALSE)
  save(YTF_example, file = "data/YTF_example.rda", compress = "xz", version = 2)
  message("Saved data/YTF_example.rda: 23 length bins x 20 annual observations ",
          "simulated with ALSCL ", YTF_example$provenance$code_version,
          "; fit_args, fit_config and provenance from this script")
}
