# R 绘制、导出与入稿

已有项目优先复用其主题和导出设备。以下示例使用 ggplot2 和带 Cairo 支持的 R。示例数据用于检查流程。用实际分析结果替换时保留字段含义，并按成稿尺寸调整出图宽高。

## 环境检查

先确认能启动 R 或在终端运行 `Rscript --version`。在 R 中检查本次所需的设备、包、字体和可选工具。

~~~R
capabilities(c("cairo", "png"))
sapply(c("ggplot2", "systemfonts"), requireNamespace, quietly = TRUE)
Sys.which(c("pdffonts", "pdfimages"))
~~~

共享脚本使用 ggplot2 和 systemfonts。缺包时按项目约定安装，或在 R 中运行 `install.packages(c("ggplot2", "systemfonts"))`。PDF 与 SVG 使用 Cairo。导出灰阶 PNG 时优先使用可选的 ragg 包，可用 `install.packages("ragg")` 安装。没有 ragg 时使用 R 的 Cairo PNG 设备。部分系统的字体抗锯齿会在黑色文字边缘产生彩色像素，要求逐像素灰阶时应使用 ragg 并核对实际文件。彩色 PNG 使用 Cairo PNG 设备。必要的设备不可用时，换用支持该设备的 R 并重新检查。普通出图不需要 LaTeX。自动核对 PDF 实际字号另需 Ghostscript 和 xml2，见[字号与成稿复核](#字号与成稿复核)。

### 系统配置

| 系统 | R 与工具 | 字体与复检 |
|---|---|---|
| Windows | 安装 R 后，从技能目录运行 `.\scripts\run-r.cmd --version`。 | 在系统字体设置中检查宋体和 Times New Roman。安装所需字体后重启 R，在 R 中核对实际族名。路径用 `file.path()` 或正斜杠。 |
| macOS | 在终端用 `command -v Rscript` 确认所用的 R。若从图形界面运行 R，在该会话中另查 `Sys.which("pdffonts")`。 | 用“字体册”检查或启用字体。未指定字体时可试 Songti SC 或 Noto Serif CJK SC。重启 R 后核对字体族名和中文字形。 |
| Linux | 用 `command -v Rscript` 核对 R。通过发行版包管理器补齐 R 设备、字体或 Poppler 工具。 | 在有 Fontconfig 的环境中运行 `fc-match SimSun` 和 `fc-match "Times New Roman"`。若输出其他字体，检查是否允许替换。可选 Noto Serif CJK SC 和 Liberation Serif。 |

Windows 的 [run-r.cmd](../scripts/run-r.cmd) 依次检查 PATH、`R_HOME`、当前用户和系统注册表、常见安装目录。便携安装可将 `R_HOME` 设为包含 `bin\Rscript.exe` 的 R 目录。启动器只在子进程中清除值为 `C.UTF-8` 或 `C.UTF8` 的 `LANG`、`LC_ALL` 和 `LC_CTYPE`，避免 Windows R 读取中文脚本时报 `INCOMPLETE_STRING`。从其他目录运行时可在 PowerShell 中使用 `& "技能目录\scripts\run-r.cmd" --vanilla "绘图脚本.R"`。

加载共享脚本前，用 `unique(systemfonts::system_fonts()$family)` 查找已安装的字体族名。脚本会核对实际匹配的族名，抽查“中文”和“A0”的字形，并报告所选字体。缺少默认字体时会警告并尝试备用字体。若没有可用字体，请安装所需字体或指定本机可用的字体族，再重新加载。

若稿件指定字体，在 `source()` 前运行 `Sys.setenv(FIGURE_CJK_FONT_FAMILY = "SimSun", FIGURE_LATIN_FONT_FAMILY = "Times New Roman")`，也可只设置其中一项。环境变量或 `paper_theme()` 明确指定的字体不可用时会报错。恢复自动选择时，运行 `Sys.unsetenv(c("FIGURE_CJK_FONT_FAMILY", "FIGURE_LATIN_FONT_FAMILY"))` 并重新加载脚本。

在目标系统上按[回归测试](validation.md)复检。本文提供三种系统的配置方法，目前已在 Linux 和 Windows 完成绘图测试。

## 样式与导出

将 `skill_dir` 设为本技能所在目录（在技能根目录运行时可用 `skill_dir <- getwd()`），加载[共享绘图脚本](../scripts/paper_figures.R)。导出 PDF 时，脚本调用可用的 `pdffonts` 列出 PDF 实际字体。核对字体名称和嵌入状态（emb 列应为 yes）。工具不可用时，按警告在 PDF 阅读器的文档属性中核对。抽查字形无法覆盖全部标签，仍需目视确认中文、负号和数学符号。

以下主题适用于中文轴标题、中文图例和数字刻度。遇到中文类别刻度或英文图例时，在相应的主题元素中设置其字体。中英文或数字需要写在同一标签里时，可按文字片段指定字体。

~~~r
source(file.path(skill_dir, "scripts", "paper_figures.R"), encoding = "UTF-8")
final_mm <- c(width = 170, height = 103.36)
~~~

PNG 的宽、高按成稿尺寸分别计算。将毫米除以 25.4 转为英寸，乘以目标 DPI 后向上取整。例如 170 × 103.36 mm 的图件在 600 dpi 下至少需要 4016 × 2442 像素。导出后用实际像素数除以成稿英寸数，核对横纵方向都达到下限。检查 PDF 内嵌的栅格元素时，可用 pdfimages -list 查看 x-ppi 和 y-ppi，按成稿中相对原图的缩放比例换算。

`save_paper_figure(plot, stem, size_mm, dpi = 600, output_dir = NULL, formats = NULL, final_width_mm = NULL, sizes = paper_sizes(), grayscale = TRUE)` 返回以小写格式名为键的绝对路径向量。默认目录为当前工作目录下的 `./figures`。可传入 `output_dir`，也可在 `stem` 中写入路径，前者优先。目录和主名中的百分号按原文填写，例如 `"政策效应与95%置信区间"`。

| 用户要求 | 调用示例（`p` 为已有 ggplot 图形） |
|---|---|
| 用户或期刊明确要求保留图中彩色 | `save_paper_figure(p, "就业份额", final_mm, grayscale = FALSE)` |
| 默认三格式 | `save_paper_figure(p, "就业份额", final_mm)` |
| 只导出指定英文文件名，图例在图内右下角 | `save_paper_figure(p + paper_legend("bottom-right"), "event_study.pdf", final_mm)` |
| 只导出 PNG 和 SVG | `save_paper_figure(p, "图2_Employment", final_mm, formats = c("png", "svg"))` |
| 只导出 PDF，保存到指定目录 | `save_paper_figure(p, "就业份额", final_mm, output_dir = "稿件插图", formats = "pdf")` |

`formats` 可选 png、svg、pdf，忽略大小写和重复项。省略时，识别到这三种扩展名之一就只输出对应格式，否则按主名输出三种。若同时指定扩展名和格式列表，列表应包含该扩展名，否则在写文件前报错。每次只核对返回的文件，不把目录中其他格式的旧文件当作本次交付物。

用 `p + paper_legend("right")` 将图例放到图外右侧。图外位置可选 bottom、top、left、right，图内四角可选 top-right、top-left、bottom-right、bottom-left。需要其他位置时直接追加 ggplot2 主题设置。在成稿尺寸下检查遮挡。

默认使用白底黑白灰。多系列在绘图时就应区分线型、点形或填充明度。置信带用浅灰色，误差棒用黑色。导出时，`grayscale = TRUE` 将常规图层、文字和图例中的彩色转为中性灰，保留透明度和矢量结构。使用 ggplot2 4.0 及以上版本时，普通图的自动色标优先分配不同明度的灰阶。手工指定的颜色可能转换成相近的灰色，必须再检查成图。自定义平铺图案需改为纯色填充或线型。使用 patchwork 拼图时，先在各面板设置好字号和线型，再将组合图整体交给导出函数。

只有用户明确要求或期刊明确规定使用彩色时才设 `grayscale = FALSE`，此时保留原图配色。仍须检查灰度预览。用其他工具或绕过导出函数时也遵循相同规则。

PNG 按整数像素生成，函数读取文件头复核宽高，任一方向低于目标即报错。

## 字号与成稿复核

按最终放置尺寸绘图。默认的图内字号见[成稿字号表](../SKILL.md#成稿字号)。`paper_theme()` 显式设置刻度、图例、轴标题和面板标识；导出函数给没有指定字号的 `geom_text()` 和 `geom_label()` 设置 10.5 pt。用 `labs(tag = "(a)")` 添加面板标识。用普通标注放置编号时，明确设置 12 pt，并按面板标识下限另行复核。

### 核对和重绘

以下示例使用后文[事件研究图](#事件研究图)的 `event_plot`、`event_files` 和 `final_mm`。函数仍返回具名路径向量。保留完整返回值，单独取出的路径不含字号记录。

```r
# 查看每种格式中每类文字的最小有效字号
audit <- attr(event_files, "text_audit")
aggregate(effective_pt ~ format + role + source, audit, min)

# 已有图件按 170 mm 放置。宽度改变时换成实际值，低于下限将报错
check_paper_placement(event_files, width_mm = 170)

# 改为 85 mm 宽，从原绘图对象重排并重新导出
narrow <- save_paper_figure(event_plot, "动态效应_窄版", final_mm,
                            final_width_mm = 85)
check_paper_placement(narrow, width_mm = 85)
```

`size_mm` 默认就是成稿尺寸。`final_width_mm` 按原宽高比改变画布，保留文字的物理字号。若要改变比例，直接给 `size_mm` 传入新宽高。仅调整插图宽度时，有效字号等于原字号乘以放置宽度与导出宽度之比。预检按等比缩放计算，放大栅格图时还须另查有效 DPI。

导出时先在暂存目录检查每种设备上的文字。轴标题、刻度、图例、数据标注或面板标识过小时，脚本会提示并按目标值重绘一次。仍不合格、常规横竖文字边界明显重叠或超出画布时，停止交付，已有文件保持原样。优先精简刻度、换行、调整边距或分面，不靠缩小字号解决拥挤。

### 导出后和排版后

- `source = device` 表示读取输出设备上排版后的文字对象。PNG 像素和转曲 SVG 无法直接还原字符字号。二次编辑、转图片或缩放后必须再检查实际放置尺寸和最终页面。
- `source = pdf` 表示从 PDF 文件逐字提取并核对了实际字号。需安装 Ghostscript 和 R 包 `xml2`。脚本依次在 PATH 中查找 `gs`、`gswin64c` 和 `gswin32c`，Windows 还可使用 MiKTeX 提供的 `mgs.exe`。用 `paper_pdf_tool()` 检查可用性，返回 `NULL` 表示缺少工具。单独导出 PDF 时若缺工具或无法匹配，脚本会警告，报告中保留设备检查结果。
- 入稿后打开稿件的最终页面。对于保留文字的 PDF，运行 `check_paper_proof(event_files, "论文.pdf", page = 3)`，页码从 1 开始。函数在指定页按图内文字的绘制顺序匹配，逐标签取最小字号，与各自下限比较。同页有多处相同文字时，按 PDF 绘制顺序指定 `occurrence = 1` 等序号，逐处核对。
- 缺工具、文字转曲、栅格化或提取顺序改变时，成稿检查函数会报错。先按实际宽度折算并目视检查，明确记录未自动核验的项目。检查斜排标签、数学上下标、非标准图层、图例遮挡数据、面板边缘裁切和排版后的重叠。字号不足时按实际尺寸重绘、重新入稿并复检。

### 期刊另有要求时

只有明确的稿件要求才覆盖默认下限。以下为演示参数。给导出函数传入两组具名向量，依次控制轴标题、刻度与类别、图例、数据标注、面板标识。目标字号不得低于对应下限。已显式指定的标注字号仍须满足下限。

```r
journal <- paper_sizes(
  target  = c(axis = 10, tick = 9, legend = 9, label = 9, tag = 10),
  minimum = c(axis = 9,  tick = 8, legend = 8, label = 8, tag = 9)
)
files <- save_paper_figure(event_plot, "动态效应_投稿", final_mm, sizes = journal)
```

## 双序列趋势图

序列外观用线型和点形同时区分。横轴保留真实的时间间隔，纵轴显示已经统一为百分数的份额。

~~~r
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

trend_files <- save_paper_figure(trend_plot, "两组就业份额趋势", final_mm)
print(trend_files[names(trend_files)])
~~~

## 事件研究图

estimates 只含有估计值和区间的期次。绘图时单独添加空心基期点。横向虚线对应零效应，竖向点线对应政策发生期。这两者和归一化基期的含义写入稿件图注。

~~~r
estimates <- data.frame(
  period = c(-3, -2, 0, 1, 2, 3),
  estimate = c(-0.01, 0.01, 0.03, 0.06, 0.08, 0.09),
  lower = c(-0.05, -0.02, -0.01, 0.02, 0.04, 0.05),
  upper = c(0.03, 0.05, 0.07, 0.10, 0.13, 0.14)
)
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

event_files <- save_paper_figure(event_plot, "政策动态效应", final_mm)
print(event_files[names(event_files)])
~~~

## Word 入稿

1. 按正文栏宽和版式确定图片实际宽度。将高清 PNG 或文档支持的 SVG 插入 Word，锁定纵横比。图题、图号、图注和来源用文档中的可编辑文字排版。
2. 按插图实际宽度核对字号。例如宽 14 cm 时调用 `check_paper_placement(event_files, width_mm = 140)`。若字号不足，按 140 mm 从原图对象重绘。PNG 还要按实际放置尺寸核对横纵有效分辨率，避免压缩或重采样导致低于 600 dpi。
3. 有稿件时查看最终页面，检查图题是否跨页、图例和标注是否清楚、图片是否裁切或变形。已有 Word 导出的 PDF 时，可直接复核页面。插图文字已经栅格化或转曲时，按实际图宽折算并目视检查，注明检查依据。没有稿件时只报告交付尺寸和图件检查结果。

## LaTeX 入稿

仅在需要编译 LaTeX 稿件或用户要求验证此示例时使用本节。普通出图、Word 入稿和独立 PDF 检查均跳过本节。

单栏稿件中的独立编号图上下排列。相关子面板需要并排时，放在同一个 figure 环境中，使用一个总图题命令和一个供正文引用的总图标签。按 (a)、(b) 区分面板，子图题由稿件排版层处理。

以下片段需要 graphicx，适用于可容纳 17 cm 图件的版面。用稿件模板中的图注样式替换示例的段落布局。

~~~latex
\begin{figure}[tbp]
  \centering
  \includegraphics[width=17cm]{figures/政策动态效应.pdf}
  \caption{政策实施前后的动态估计}
  \label{fig:event-study}
  \begin{minipage}{17cm}
    \small\raggedright
    注：空心点表示归一化基期，竖向点线标记政策发生期。
    误差棒表示 95\% 点态置信区间。示例使用虚构数据。
  \end{minipage}
\end{figure}
~~~

打开独立 PDF 与编译后的页面核对。独立 PDF 上只能看见图内元素。编译后的页面有图号、图题与图注，且文字、刻度和区间在插入宽度下可辨。
