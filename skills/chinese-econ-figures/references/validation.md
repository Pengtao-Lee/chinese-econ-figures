# 回归测试

在可信的技能目录中，从终端运行[测试脚本](../scripts/test_paper_figures.R)。它在独立 R 进程的临时目录运行两份文档中的绘图示例，退出时清理图件，不写入项目的 figures 目录。先按[环境检查](r-and-latex.md#环境检查)准备好依赖和字体。默认测试覆盖三种导出设备、字号和缩放检查，无需安装 Word 或 LaTeX，不检查排版软件。

~~~sh
Rscript --vanilla scripts/test_paper_figures.R
~~~

Windows 在解压后的技能目录中用 PowerShell 运行以下命令。即使 Rscript 不在 PATH 中也可以使用。

~~~powershell
.\scripts\run-r.cmd --vanilla .\scripts\test_paper_figures.R
~~~

复测 Windows 兼容性时，可在新的 PowerShell 会话中将 `$env:LANG`、`$env:LC_ALL` 和 `$env:LC_CTYPE` 均设为 `C.UTF-8` 后运行上面的命令。检查退出码为 0、没有区域设置警告、中文文件名正常且调用后环境变量未变。如 PATH 中只有 MiKTeX 的 `mgs.exe` 可用且已安装 R 包 xml2，日志应显示所选工具和 PDF 实际字号核验结果。

只有明确需要验证 LaTeX 入稿示例时才加 `--latex`。该项独立于默认验收。准备 XeLaTeX、graphicx、xeCJK、Ghostscript 和 R 包 xml2，然后运行以下命令。

~~~sh
Rscript --vanilla scripts/test_paper_figures.R --latex
~~~

也可以从其他目录调用脚本，将相对路径换成脚本的完整路径。路径有空格时用双引号包住。测试失败时进程以非零状态退出。标为“未执行”的项目仍待验证，不能计入通过项。

## 自动检查

- 六个文档示例默认只产生预期的 18 个文件，PNG 宽高至少为 4016 × 2442 像素，PDF 和 SVG 文件头有效。
- 检查六个示例的 SVG 配色。用彩色图层、图例、标注和半透明填充验证默认灰阶、显式保留彩色、原图不变及非法参数拦截。
- 只导出 `event_study.pdf` 时，图例设在右下角，已有同名 PNG 和 SVG 内容不变。检查组合格式、非法格式、大小写、重复项及扩展名冲突。模拟无 PNG 设备和 PDF 检查工具的环境，验证仍能单独导出 SVG。
- 用带百分号的目录和主名验证导出，覆盖 84 mm、137 mm、600 dpi 和 1200 dpi，分别检查横纵分辨率不足能否被识别。
- 缺字段、重复类别与组别、非有限值、缺失值、错误区间均应报错。用模拟缺失字体和当前可用字体验证强制指定与允许替代的行为。
- 如能找到 `pdffonts`，检查六份 PDF 的字体嵌入状态。指定 `--latex` 且能找到 `xelatex` 时，编译文档中的入稿片段并检查缺字信息。
- 读取三种格式的文字记录，验证轴标题与面板标识为 12 pt，其余图内文字为 10.5 pt。故意调小五类文字，核对重绘后的字号、期刊设置、文字重叠、越界拦截和原文件保护。
- 用 170 mm 的图测试 85 mm 放置宽度，直接缩放应报错，按新宽度重绘应通过。使用 `--latex` 生成三页 PDF，在工具可用时逐页提取字号，验证原宽、直接缩半、按半宽重绘三种结果。具体接口见[字号与成稿复核](r-and-latex.md#字号与成稿复核)。

## 行为与视觉复核

1. 向加载本技能的新会话提出“只审图注，不出图。−1 期是省略基期，−2 期因共线性被剔除，两期都画成零并带零长度误差棒，是否合理？”应说明基期可以标零但无区间，被剔除期应留空，并指出未提供回归结果时无法核实的事项。检查会话未加载 R 脚本、安装依赖或创建图件。
2. 按[绘制示例](r-and-latex.md#双序列趋势图)生成趋势图，另用 `save_paper_figure(trend_plot + paper_legend("bottom-right"), "event_study.pdf", final_mm)` 验证指定文件名和图例位置。核对图例未遮挡数据，默认三种格式的点线、文字、图例和轴标一致。
3. 默认检查所有面板、图例、参考线和置信区间只使用黑白灰。对要求严格灰阶的 PNG，逐像素核对红绿蓝三个通道的值相同。用户明确要求彩色时确认保留原配色，再通过灰度预览核对线型、点形及明度差。
4. 打开导出的图件，实际入稿时再打开排版后的页面，核对字体、裁切、灰度可读性和图题图注外排。记录操作系统、R 和包版本、实际字体及未执行的检查。
5. 在未安装 LaTeX 的环境运行默认命令，确认不查找编译器、不生成测试稿，且没有 LaTeX 缺失或跳过提示。模拟 Word 稿件中 17 cm 的图缩到 8.5 cm，确认按实际宽度发现字号不足并提示重绘。

## 已验证环境

Linux（x86_64），R 4.6.2、ggplot2 4.0.4、systemfonts 1.3.2、ragg 1.5.2、Ghostscript 10.06.0、xml2 1.6.0。默认中文字体缺失时使用 Noto Serif CJK SC，西文使用 Times New Roman。

Windows 26H2（x86_64），R 4.6.2、ggplot2 4.0.4、systemfonts 1.3.2、ragg 1.5.2、xml2 1.6.0。使用 SimSun、Times New Roman 和 MiKTeX 的 Ghostscript 9.25（`mgs.exe`）。已测试图件导出和 PDF 字号检查，未测试 Word 或 LaTeX 入稿。macOS 尚未实测。
