# 中文经济学论文绘图

**chinese-econ-figures** 是一个面向中文经济学论文的 Codex Skill。它可以检查统计口径、从已有分析结果绘图，也可以在论文排版后复核图内字号。适用于非地图图件。

[安装](#安装) · [试用](#试用) · [运行示例](#运行示例) · [图注与数据](examples/README.md) · [版本记录](CHANGELOG.md) · [非商业许可](#许可)

## 六种图型

点击预览查看大图。[示例目录](examples/README.md)提供每张图的 PNG、SVG、PDF 和可编辑图注。所有示例使用模拟数据。

| 事件研究 | 系数与置信区间 |
|:---:|:---:|
| [![政策发生期、归一化基期和动态估计](examples/figures/event-study.png)](examples/figures/event-study.png) | [![四个行业的系数与区间端点](examples/figures/coefficients.png)](examples/figures/coefficients.png) |
| **双序列趋势** | **分组条形图** |
| [![两组就业份额在六年间的变化](examples/figures/trends.png)](examples/figures/trends.png) | [![四个行业在两种情景中的增加值份额](examples/figures/bars.png)](examples/figures/bars.png) |
| **散点与线性拟合** | **核密度** |
| [![数字投入与服务业份额的关系及均值置信带](examples/figures/scatter.png)](examples/figures/scatter.png) | [![两期工资分布使用同一带宽](examples/figures/density.png)](examples/figures/density.png) |

## 安装

1. 解压技能安装包，找到直接包含 `SKILL.md` 的 `chinese-econ-figures` 文件夹。若下载的是完整仓库，请使用 [skills/chinese-econ-figures](skills/chinese-econ-figures/)。
2. 将这个文件夹复制到下表中的一个位置，保留 `scripts`、`references` 和 `agents` 子目录。若已装过旧版，请先备份本地改动，避免同名副本并存。
3. 打开 Codex，在输入框中输入 `$`，选择 `chinese-econ-figures`。如果没有出现，先检查目录层级，再重启 Codex。

| 使用范围 | 安装后应能找到的文件 |
|---|---|
| 个人使用 | `~/.agents/skills/chinese-econ-figures/SKILL.md` |
| 单个项目 | `<项目根目录>/.agents/skills/chinese-econ-figures/SKILL.md` |

Windows 中可将 `~` 替换为用户主目录。目录查找规则见 [OpenAI 的 Skill 文档](https://developers.openai.com/codex/skills/)。只审查图注和统计口径时无需安装 R。

## 试用

**审查已有图件**

> $chinese-econ-figures 只审图，不改文件。第 −1 期是省略基期，第 −2 期因共线性被剔除。图上两期都画成了零并带零长度误差棒。图注和画法应怎样修改？

基期可以保留归一化零点，去掉误差棒。被剔除期没有独立估计值，应留空。两者都不能证明政策前效应精确为零。

**从估计结果出图**

在仓库根目录使用随附的 [CSV](examples/event_study.csv)，或在自己的项目中提供同样字段的文件。

> $chinese-econ-figures 用 examples/event_study.csv 绘制事件研究图。period 是相对期次，estimate 是估计值，lower 和 upper 是 95% 点态置信区间端点。第 −1 期是省略基期，政策发生在第 0 期。按 85 mm 宽绘制，只导出 event_study.pdf，并另给图注。

**用于 Word 稿件**

> $chinese-econ-figures 这张图在 Word 里宽 14 cm。请按这个宽度检查字号和清晰度，必要时重绘，只交付 PNG，图注另给可编辑文字。

**检查入稿后的可读性**

> $chinese-econ-figures 核对论文 PDF 第 3 页的图 2。原图宽 170 mm，入稿宽 85 mm。请结合绘图代码检查刻度、轴标题和图例的有效字号，低于下限就按成稿尺寸重绘。

## 运行示例

内置模板使用 R、ggplot2、systemfonts 和支持 Cairo 的图形设备。灰阶 PNG 优先使用 ragg，未安装时回退到 Cairo。先在 R 中安装缺少的包，并检查设备。

```r
install.packages(c("ggplot2", "systemfonts"))
install.packages("ragg")  # 可选，推荐用于灰阶 PNG
capabilities(c("cairo", "png"))
```

确认已安装可用的中文和西文字体。在仓库根目录的终端执行下列命令，无需准备真实数据。

```sh
Rscript --vanilla examples/render.R
```

Windows 可在仓库根目录用 PowerShell 运行以下命令。启动器会自动查找已安装的 R，并为本次调用处理不兼容的 `C.UTF-8` 设置，无需修改系统环境变量。

```powershell
.\skills\chinese-econ-figures\scripts\run-r.cmd --vanilla examples/render.R
```

[绘图脚本](examples/render.R)将六组文件写入 `build/figures/`，共 18 个文件。图题和图注放在图片之外。运行时可在命令末尾追加其他输出目录。重复运行会更新所选目录中的同名文件。

默认使用白底黑白灰，以线型、点形和填充明度区分系列。只有用户明确要求或目标期刊明确规定使用彩色时才保留彩色，并复核灰度打印效果。R 导出参数见[样式与导出](skills/chinese-econ-figures/references/r-and-latex.md#样式与导出)。

默认字体为 SimSun 和 Times New Roman。默认字体缺失时会提示替代结果，明确指定的字体不可用时会报错。仓库预览使用 Noto Serif CJK SC 和 Liberation Serif，未附带字体安装文件。详见[各系统配置和字体选择](skills/chinese-econ-figures/references/r-and-latex.md#环境检查)。

## 成稿检查

普通出图、Word 入稿和默认回归测试都不需要 LaTeX。Word 稿件按插图实际宽度验收，有成稿时再检查最终页面。见[入稿说明](skills/chinese-econ-figures/references/r-and-latex.md)。

按最终放置尺寸检查栅格内容，最低为 600 dpi。下表为本项目的默认字号，期刊另有明确规定时可覆盖。

| 文字 | 默认 | 下限 |
|---|---:|---:|
| 轴标题、面板标识 | 12 pt | 9 pt |
| 刻度、类别、图例、数据标注 | 10.5 pt | 8 pt |

原图宽 170 mm，刻度为 10.5 pt。直接缩至 85 mm 时刻度约为 5.25 pt。按 85 mm 重新绘制可以保留 10.5 pt 的刻度。见[按宽度重绘和复核成稿](skills/chinese-econ-figures/references/r-and-latex.md#字号与成稿复核)。

| 要检查的内容 | 所需工具 |
|---|---|
| 绘图设备的文字、边界与 PNG 像素 | 内置 R 脚本 |
| PDF 字体嵌入 | `pdffonts` |
| PDF 和排版成稿中可提取的实际字号 | Ghostscript 与 R 包 `xml2` |
| 可选的 LaTeX 示例测试（显式指定 `--latex`） | XeLaTeX、graphicx 和 xeCJK |

输出设备的字号记录和成稿实测结果分开报告。工具缺失、文字转曲或无法完整匹配时，需按图宽折算并目视检查。斜排文字、复杂数学符号、图例遮挡及最终页面仍须人工复核。

## 验证与反馈

已在 Linux 和 Windows 上验证绘图功能。macOS 尚未实测。查看[测试步骤与已验证版本](skills/chinese-econ-figures/references/validation.md)、[统计口径说明](skills/chinese-econ-figures/references/chart-methods.md)和[维护与发布](RELEASING.md)。

提交问题时请附操作系统、R 和 ggplot2 版本、实际字体、成稿宽度、复现命令和报错。请使用模拟数据，删除个人路径和未公开论文内容。

## 许可

本项目的原创代码、Skill 指令、文档、模拟数据、示例图件和图注统一采用 [PolyForm Noncommercial License 1.0.0](LICENSE)。[SPDX 标识符](https://spdx.org/licenses/PolyForm-Noncommercial-1.0.0.html)为 `PolyForm-Noncommercial-1.0.0`。

- 允许非商业用途。教育机构、公共研究机构等列明机构的使用也属于许可用途，不受资金来源或资助所附义务的影响。
- 在许可范围内可以修改和分发。分发全部或部分内容时，请随附许可证全文或其中列明的网址，并转交许可方提供的所有以 `Required Notice:` 开头的纯文本声明。
- 超出许可范围的商业使用需另行取得授权。第三方文献、依赖和字体仍适用各自的许可。

以上为摘要，具体条款以[许可证原文](LICENSE)为准。
