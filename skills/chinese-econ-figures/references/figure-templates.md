# 内置统计图模板

在本次任务采用 R 时，按[环境检查](r-and-latex.md#环境检查)确认依赖。将 skill_dir 设为本技能安装目录，加载[绘图脚本](../scripts/paper_figures.R)。按论文实际放置尺寸替换示例宽高。以下数据均为模拟数据，绘图函数返回可继续调整的 ggplot 对象。`save_paper_figure()` 默认同时导出 PNG、SVG 和 PDF。指定文件名、选择部分格式或调整图例时见[样式与导出](r-and-latex.md#样式与导出)。

~~~r
source(file.path(skill_dir, "scripts", "paper_figures.R"), encoding = "UTF-8")
figure_mm <- c(width = 170, height = 103.36)
~~~

## 分组柱状图与横向条形图

比较各类别内的水平或不同情景的差异。传入 category、value 和可选的 group。每个类别与组别的组合提供一个有限数值。默认沿用首次出现的类别顺序，也可使用因子设置顺序。长标签用横向条形图，设 horizontal = TRUE。柱从零开始，并用灰度和边框区分组别。

相关研究见[赵扶扬、陈斌开（2021），土地的区域间配置与新发展格局](https://doi.org/10.19581/j.cnki.ciejournal.2021.08.006)、[刘颖杰等（2026），网络基础设施建设、数字鸿沟缩小与福利增进](https://doi.org/10.19581/j.cnki.ciejournal.2026.01.003)。

~~~r
bar_data <- data.frame(
  category = rep(c("食品制造", "机械装备", "交通运输", "信息服务"), each = 2),
  group = rep(c("基准情景", "政策情景"), 4),
  value = c(4.0, 5.2, 6.1, 7.3, 3.0, 2.2, 5.4, 7.0)
)
bar_plot <- paper_bars(bar_data, "行业增加值份额（%）", horizontal = TRUE)
save_paper_figure(bar_plot, "分情景行业增加值份额", figure_mm)
~~~

## 散点图与线性拟合

用于展示两个变量在同一批观测中的关系。传入 x 和 y，每行对应一个观测单位。只有需要展示普通最小二乘拟合时才设 fit = TRUE。示例置信带为拟合均值的点态区间。若论文已有加权、聚类或其他拟合结果，按原估计口径传入对应的拟合值和区间，并用 ggplot 图层添加。

相关研究见[赵扶扬等（2025），资本的空间配置效率](https://doi.org/10.19744/j.cnki.11-1235/f.2025.0087)、[陈晓佳、徐玮（2024），数据要素与产业结构升级](https://doi.org/10.19744/j.cnki.11-1235/f.2024.0046)、[钟粤俊等（2024），城市间要素配置](https://lib.cqvip.com/Qikan/Article/Detail?id=7111821378)。

~~~r
set.seed(432)
scatter_data <- data.frame(x = runif(80, 4, 35))
scatter_data$y <- 10 + 0.6 * scatter_data$x + rnorm(80, sd = 5)
scatter_plot <- paper_scatter(scatter_data, "数字投入占比（%）",
                              "服务业增加值份额（%）", fit = TRUE)
save_paper_figure(scatter_plot, "数字投入与服务业份额", figure_mm)
~~~

## 分组核密度图

用于比较分布的位置、离散程度和形状。输入未加权的观测值 value 与样本组 group。默认从合并样本算出一个带宽并用于所有组，也可传入与论文方法一致的正数 bandwidth。已有加权密度、边界修正或预先估计密度时，使用实际估计的密度点。稿件图注说明分组、变量变换和带宽。

相关研究见[黄文彬等（2023），劳动力配置效率与中国经济增长](https://doi.org/10.13821/j.cnki.ceq.2023.04.08)。

~~~r
set.seed(528)
density_data <- data.frame(
  value = c(rnorm(200, -0.15, 0.6), rnorm(200, 0.15, 0.45)),
  group = rep(c("基期", "末期"), each = 200)
)
density_plot <- paper_density(density_data, "中心化后的对数工资")
save_paper_figure(density_plot, "分时期工资核密度", figure_mm)
~~~

## 横向系数及置信区间图

用于按行业、样本或规格比较点估计。输入 term、estimate、lower 和 upper。同一项目只给一组估计，顺序来自输入行或 term 的因子顺序。默认以 0 作效应参照线，若系数定义的无效应值是 1，则传入 reference = 1。区间端点从已有估计结果导入，置信水平和标准误口径在稿件图注说明。

相关研究见[唐哲等（2025），低碳转型下的企业进入退出](https://www.jqte.net/sljjjsjjyj/ch/reader/view_abstract.aspx?file_no=20250408&flag=1)。

~~~r
coefficient_data <- data.frame(
  term = c("制造业", "交通运输业", "信息服务业", "批发零售业"),
  estimate = c(0.05, -0.01, 0.12, 0.03),
  lower = c(0.01, -0.08, 0.04, -0.03),
  upper = c(0.10, 0.05, 0.19, 0.08)
)
coefficient_plot <- paper_coefficients(coefficient_data)
save_paper_figure(coefficient_plot, "分行业系数与置信区间", figure_mm)
~~~
