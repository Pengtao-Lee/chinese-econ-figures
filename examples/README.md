# 六个绘图示例

从仓库根目录运行 `Rscript --vanilla examples/render.R`。Windows 可用 `.\skills\chinese-econ-figures\scripts\run-r.cmd --vanilla examples/render.R`。图件写入 `build/figures/`，仓库中的预览不会被覆盖。全部数据均为模拟数据。下面的图题和图注可直接复制到稿件排版层，使用真实数据时要同步修改样本、单位和区间说明。

本目录中的原创脚本、模拟数据、示例图件和图注适用 [PolyForm Noncommercial License 1.0.0](../LICENSE)。

## 图 1　政策实施前后的动态估计

[PNG](figures/event-study.png) · [SVG](figures/event-study.svg) · [PDF](figures/event-study.pdf) · [制图数据](event_study.csv)

**图注**　横轴为相对政策实施的期数。实心点为模拟的系数估计，误差棒为示例给定的 95% 点态置信区间。第 −1 期为省略基期，以空心点标记，归一化为零。横向虚线表示零效应，竖向点线表示政策实施期。

CSV 仅保存有估计值的期次。每行对应一期，四列分别为 `period`、`estimate`、`lower` 和 `upper`。基期在绘图代码中单独添加。若估计时剔除了其他期次，保留相应横轴位置，不补零。更换基期时也要改脚本中的基期、数据检查及刻度范围。

## 图 2　两组就业份额的变化

[PNG](figures/trends.png) · [SVG](figures/trends.svg) · [PDF](figures/trends.pdf)

**图注**　实线圆点和虚线三角分别表示甲组和乙组。纵轴为就业份额，单位为百分比。模拟数据覆盖 2018—2023 年。

示例输入中的 12 表示 12%。甲组由 12% 升至 15%，增加了 3 个百分点。若原始数据以 0.12 表示 12%，应先换算单位。

## 图 3　两种情景下的行业增加值份额

[PNG](figures/bars.png) · [SVG](figures/bars.svg) · [PDF](figures/bars.pdf)

**图注**　深色条为基准情景，浅色条为政策情景。条长表示所列行业增加值占总增加值的比例。所列四个行业仅为部分行业，份额无须加总至 100%。

每个行业和情景组合只应有一条记录。长标签使用横向条形图，改为纵向柱状图时设置 `horizontal = FALSE`。

## 图 4　数字投入占比与服务业增加值份额

[PNG](figures/scatter.png) · [SVG](figures/scatter.svg) · [PDF](figures/scatter.pdf)

**图注**　每个圆点代表一个模拟观测，共 80 个观测。实线为未加权的普通最小二乘拟合值，灰色区域为条件均值的 95% 点态置信带。

模拟数据使用随机种子 432。若分析使用聚类标准误、抽样权重或其他模型，应从原模型导入预测值和区间，避免直接套用示例的拟合带。

## 图 5　基期与末期的工资核密度

[PNG](figures/density.png) · [SVG](figures/density.svg) · [PDF](figures/density.pdf)

**图注**　横轴为中心化后的对数工资。两组各含 200 个模拟观测，均使用高斯核，不加权，共用合并样本的带宽，约为 0.1502。

模拟数据使用随机种子 528。带宽由 `stats::bw.nrd0()` 计算。替换原始数据后应重新报告实际带宽。

## 图 6　分行业系数及区间估计

[PNG](figures/coefficients.png) · [SVG](figures/coefficients.svg) · [PDF](figures/coefficients.pdf)

**图注**　实心点表示行业系数，横线为预先给定的模拟区间，竖向虚线表示零效应。

示例使用 `term`、`estimate`、`lower` 和 `upper` 四列。真实稿件应注明置信水平和推断方法。若无效应的参照值为 1，可设置 `reference = 1`。

---

[查看全部 R 代码](render.R) · [统计口径核对](../skills/chinese-econ-figures/references/chart-methods.md) · [返回首页](../README.md)
