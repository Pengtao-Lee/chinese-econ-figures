# 维护与发布

仓库中供安装的内容位于 [skills/chinese-econ-figures](skills/chinese-econ-figures/)。维护时先更新这里，再生成安装包。以下命令均在仓库根目录执行，打包过程只写入本地 `dist/`。

## 1. 检查版本与授权

- 核对 `VERSION`、[版本记录](CHANGELOG.md)首条记录、技能元数据和两份 LICENSE。确认两份正文均与 [SPDX 收录的 PolyForm Noncommercial License 1.0.0](https://spdx.org/licenses/PolyForm-Noncommercial-1.0.0.html) 一致，Skill 的 `license` 字段及脚本文件头均使用 `PolyForm-Noncommercial-1.0.0`。发布日确定后，将“待发布”替换为实际日期。
- 查看版本差异。确认没有未公开数据、作者本地路径、凭据、字体安装文件或第三方论文原图。
- 若修改了示例，请同步更新[图注](examples/README.md)、预览和测试。新增发行文件时，将其加入[打包脚本](tools/package.py)的文件清单。

## 2. 复测

```sh
Rscript --vanilla skills/chinese-econ-figures/scripts/test_paper_figures.R
Rscript --vanilla examples/render.R
```

Windows 可将上述两条命令中的 `Rscript` 换成 `.\skills\chinese-econ-figures\scripts\run-r.cmd`。解压技能包后在技能目录使用 `.\scripts\run-r.cmd`。

默认复测和安装包验收都不需要 LaTeX。仅在明确需要验证 LaTeX 入稿示例时，给测试命令追加 `--latex`。检查终端中的“未执行”与警告。对照[验收方法](skills/chinese-econ-figures/references/validation.md)复核文字、坐标、灰度和面板。测试只在临时目录写图，第二条命令将示例写入 `build/figures/`。

如需更新仓库预览，先确认已安装 Noto Serif CJK SC、Liberation Serif 和 R 包 ragg。检查 PNG 的红、绿、蓝三通道逐像素相等，避免字体边缘混入彩色像素。在 R 控制台中运行以下命令。它会覆盖 `examples/figures/` 下同名的模拟图件。

```r
Sys.setenv(FIGURE_CJK_FONT_FAMILY = "Noto Serif CJK SC",
           FIGURE_LATIN_FONT_FAMILY = "Liberation Serif")
status <- system2("Rscript", c("--vanilla", "examples/render.R", "examples/figures"))
stopifnot(status == 0)
```

## 3. 生成和复核附件

使用 Python 3.9 或更高版本，无需安装第三方 Python 包。

```sh
python3 tools/package.py
```

在 Windows 上可使用 `py -3 tools/package.py`。脚本核对内部链接、示例格式、版本和许可证副本，只打包列出的文件。每次发布上传当次生成的两个 ZIP 和 `SHA256SUMS.txt`。按操作系统选择校验命令，在 `dist/` 中执行。

- Linux 使用 `sha256sum -c SHA256SUMS.txt`。
- macOS 使用 `shasum -a 256 -c SHA256SUMS.txt`。
- PowerShell 使用 `Get-FileHash -Algorithm SHA256 *.zip`，将结果与 `SHA256SUMS.txt` 对照。

将安装包解压到干净目录，确认外层只有 `chinese-econ-figures/`。在该目录内独立运行 `Rscript --vanilla scripts/test_paper_figures.R`。再从源码包解压后的根目录运行示例，检查 18 个文件是否齐全。

## 4. 准备 GitHub Release

仓库简介建议使用“中文经济学论文绘图与审稿 Skill，提供事件研究、系数图等六种 R 示例及成稿字号检查”。可用主题包括 `codex-skills`、`economics`、`ggplot2` 和 `event-study`。

发布时从确认过的提交创建与 VERSION 一致的标签。以下是首版说明，可复制到 Release 编辑器。

---

### 中文经济学论文绘图 v1.0.0

从回归结果和制图数据生成中文论文图件，核对事件研究基期、置信区间和成稿字号。仅审稿时可直接使用已有材料。

- 安装 Skill 请下载 `chinese-econ-figures-v1.0.0-skill.zip`，解压后将其中的文件夹复制到 `~/.agents/skills/`。
- 查看可运行的六种图型、模拟数据和图注，请下载 `chinese-econ-figures-v1.0.0-source.zip`，从根目录运行 `Rscript --vanilla examples/render.R`。
- 原创代码、Skill 指令、文档和示例统一采用 PolyForm Noncommercial License 1.0.0。许可范围及分发条件见压缩包内的 `LICENSE`。
- 两个附件的校验值见 `SHA256SUMS.txt`。

已在 Linux 上验证。Windows 和 macOS 提供配置说明，尚未实测。只要需要从最终 PDF 中读取字号，就需要 Ghostscript 和 R 包 xml2。具体要求见仓库 README。
