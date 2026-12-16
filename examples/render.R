# SPDX-License-Identifier: PolyForm-Noncommercial-1.0.0
# Direct Rscript calls may inherit a Unix locale that Windows R rejects.
if (.Platform$OS.type == "windows" && !l10n_info()[["UTF-8"]] &&
    any(toupper(Sys.getenv(c("LC_ALL", "LC_CTYPE", "LANG"))) %in% c("C.UTF-8", "C.UTF8"))) {
  invisible(Sys.setlocale("LC_CTYPE", ""))
}
# 在仓库根目录执行 Rscript --vanilla examples/render.R
# 仅使用随附的模拟数据。可将第一个参数设为其他输出目录。
args <- commandArgs(trailingOnly = TRUE)
if (length(args) > 1L) stop("仅接受一个输出目录")
out <- if (length(args)) args[[1L]] else file.path("build", "figures")
source(file.path("skills", "chinese-econ-figures", "scripts", "paper_figures.R"), encoding = "UTF-8")
figure_mm <- c(width = 170, height = 103.36)

export <- function(plot, stem) {
  files <- save_paper_figure(plot, stem, figure_mm, output_dir = out)
  audit <- check_paper_placement(files, figure_mm[["width"]])
  stopifnot(all(file.exists(files)), all(audit$effective_pt + 0.01 >= audit$min_pt))
  message(stem, "    ", paste(names(files), collapse = ", "))
  invisible(files)
}

# 1. 事件研究。省略基期单独绘制，不给它构造置信区间。
estimates <- read.csv(file.path("examples", "event_study.csv"))
stopifnot(identical(names(estimates), c("period", "estimate", "lower", "upper")),
          !anyDuplicated(estimates$period), !any(estimates$period == -1),
          all(is.finite(as.matrix(estimates))), all(estimates$lower <= estimates$upper))
estimates <- estimates[order(estimates$period), ]
baseline <- data.frame(period = -1, estimate = 0)

event_plot <- ggplot(estimates, aes(period, estimate)) +
  geom_hline(yintercept = 0, linetype = "dashed", colour = "grey45") +
  geom_vline(xintercept = 0, linetype = "dotted", colour = "grey45") +
  geom_errorbar(aes(ymin = lower, ymax = upper), width = 0.15, linewidth = 0.35) +
  geom_point(size = 1.7) +
  geom_point(data = baseline, shape = 1, size = 2) +
  scale_x_continuous(breaks = -3:3) +
  labs(x = "政策相对期", y = "回归系数") +
  paper_theme()

export(event_plot, "event-study")

# 2. 就业份额。用线型和点形区分两组。
trends <- data.frame(
  year = rep(2018:2023, 2),
  group = factor(rep(c("甲组", "乙组"), each = 6), levels = c("甲组", "乙组")),
  share_pct = c(12, 13, 12.5, 14, 14.5, 15, 10, 10.5, 11, 11, 12, 12.5)
)

trend_plot <- ggplot(trends, aes(year, share_pct, group = group)) +
  geom_line(aes(linetype = group), linewidth = 0.45) +
  geom_point(aes(shape = group), size = 1.7) +
  scale_linetype_manual(values = c("甲组" = "solid", "乙组" = "dashed")) +
  scale_shape_manual(values = c("甲组" = 16, "乙组" = 17)) +
  scale_x_continuous(breaks = c(2018, 2020, 2022, 2023)) +
  scale_y_continuous(labels = function(x) paste0(x, "%")) +
  labs(x = "年份", y = "就业份额") +
  paper_theme()

export(trend_plot, "trends")

# 3. 比较同一行业在两种情景中的份额。
bar_data <- data.frame(
  category = rep(c("食品制造", "机械装备", "交通运输", "信息服务"), each = 2),
  group = rep(c("基准情景", "政策情景"), 4),
  value = c(4.0, 5.2, 6.1, 7.3, 3.0, 2.2, 5.4, 7.0)
)
bar_plot <- paper_bars(bar_data, "行业增加值份额（%）", horizontal = TRUE)
export(bar_plot, "bars")

# 4. 散点图与普通最小二乘拟合。
set.seed(432)
scatter_data <- data.frame(x = runif(80, 4, 35))
scatter_data$y <- 10 + 0.6 * scatter_data$x + rnorm(80, sd = 5)
scatter_plot <- paper_scatter(scatter_data, "数字投入占比（%）",
                              "服务业增加值份额（%）", fit = TRUE)
export(scatter_plot, "scatter")

# 5. 两组共用合并样本带宽。
set.seed(528)
density_data <- data.frame(
  value = c(rnorm(200, -0.15, 0.6), rnorm(200, 0.15, 0.45)),
  group = rep(c("基期", "末期"), each = 200)
)
density_plot <- paper_density(density_data, "中心化后的对数工资")
export(density_plot, "density")

# 6. 各行业的点估计和预先给出的区间端点。
coefficient_data <- data.frame(
  term = c("制造业", "交通运输业", "信息服务业", "批发零售业"),
  estimate = c(0.05, -0.01, 0.12, 0.03),
  lower = c(0.01, -0.08, 0.04, -0.03),
  upper = c(0.10, 0.05, 0.19, 0.08)
)
coefficient_plot <- paper_coefficients(coefficient_data)
export(coefficient_plot, "coefficients")
