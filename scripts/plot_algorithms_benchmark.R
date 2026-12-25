# Figure of the current fit times from the saved records, without refitting.
# Rscript scripts/plot_algorithms_benchmark.R [records.csv] [figure.png]
# Reads the output of scripts/benchmark_algorithms.R.
suppressPackageStartupMessages(library(ggplot2))
suppressMessages(pkgload::load_all('.', quiet = TRUE, export_all = FALSE))
source('scripts/plot_helpers.R')
suppressMessages(acl_theme_reset())
args <- commandArgs(trailingOnly = TRUE)
d <- read.csv(if (length(args)) args[1] else 'docs/results/speed/algorithms_259.csv')
out <- if (length(args) > 1) args[2] else 'docs/figures/speed/algorithms.png'
settings <- c(original = 'algorithm = "original"', one_core = 'sd_cores = 1',
              default = 'Default', socket = 'Socket workers', tmbad = 'framework = "TMBad"')
cols <- c(original = 'grey55', one_core = unname(acl_palette(role = 'recruitment')),
          default = unname(acl_palette(role = 'primary')), socket = unname(acl_palette(role = 'smooth')),
          tmbad = unname(acl_palette(role = 'accent')))
shapes <- c(original = 21, one_core = 23, default = 22, socket = 25, tmbad = 24)
cases <- c(whiting = 'North Sea whiting\n(1983-2002)', tuna = 'Tuna\n(20 quarters)', flatfish = 'Flatfish\n(20 years)',
           YTF10 = 'YTF_example\n(10 parameters)', YTF = 'YTF_example\n(5 parameters)')
d$case <- factor(cases[d$case], levels = cases)
d$setting <- factor(d$setting, levels = names(settings))
dodge <- position_dodge(width = .8)
p <- ggplot(d, aes(seconds_min, case, group = setting)) +
  geom_point(aes(fill = setting, shape = setting), position = dodge, size = 3, colour = 'white', stroke = .6) +
  geom_text(aes(label = sprintf('   %.1f s', seconds_min)), position = dodge, hjust = 0, size = 2.9) +
  facet_wrap(~model, scales = 'free_x') +
  scale_fill_manual(values = cols, labels = settings, name = NULL) +
  scale_shape_manual(values = shapes, labels = settings, name = NULL) +
  scale_x_continuous(limits = c(0, NA), expand = expansion(mult = c(0, .2))) +
  labs(x = 'Elapsed time per fit (seconds)', y = NULL, title = 'Fit time by speed setting',
       caption = sprintf(paste('Faster of %d runs in opposite order, compilation excluded, %d fits at a time.',
                               'Apple M2 Pro, R %s, TMB %s.'),
                         d$rounds[1], d$jobs[1], d$R[1], d$TMB[1])) +
  theme_acl() + theme(panel.spacing.x = unit(20, 'pt')) +  # keep the axis labels of the panels apart
  guides(fill = guide_legend(nrow = 1), shape = guide_legend(nrow = 1))
save_grid_free_plot(out, p, height = 7.6)
