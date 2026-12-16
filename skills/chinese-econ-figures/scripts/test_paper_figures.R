# SPDX-License-Identifier: PolyForm-Noncommercial-1.0.0
# Direct Rscript calls may inherit a Unix locale that Windows R rejects.
if (.Platform$OS.type == "windows" && !l10n_info()[["UTF-8"]] &&
    any(toupper(Sys.getenv(c("LC_ALL", "LC_CTYPE", "LANG"))) %in% c("C.UTF-8", "C.UTF8"))) {
  invisible(Sys.setlocale("LC_CTYPE", ""))
}
# Rscript --vanilla scripts/test_paper_figures.R [--latex]
# 默认只测试图件。仅显式指定 --latex 时检查编译器并测试 LaTeX 入稿。
# 从技能目录读取随包示例。在独立进程和临时目录中执行，不安装依赖。
args <- commandArgs(FALSE)
script <- sub("^--file=", "", grep("^--file=", args, value = TRUE)[1L])
# 部分 Rscript 会把 --file 中的空格编码成 ~+~。
if (!file.exists(script)) script <- gsub("~+~", " ", script, fixed = TRUE)
skill_dir <- dirname(dirname(normalizePath(script, mustWork = TRUE)))

example_code <- function(file, language = "r") {
  lines <- readLines(file.path(skill_dir, "references", file), encoding = "UTF-8")
  starts <- which(lines == paste0("~~~", language))
  ends <- which(lines == "~~~")
  stopifnot(length(starts) > 0L)
  unlist(lapply(starts, function(i) lines[(i + 1L):(min(ends[ends > i]) - 1L)]))
}

expect_error <- function(expr, pattern) {
  msg <- tryCatch({ force(expr); NULL }, error = conditionMessage)
  if (is.null(msg) || !grepl(pattern, msg, fixed = TRUE)) {
    stop("预期报错含“", pattern, "”，实际为 ", if (is.null(msg)) "未报错" else msg)
  }
}

check_files <- function(paths) {
  stopifnot(all(file.exists(paths)), all(file.size(paths) > 0))
  for (path in paths) {
    ext <- tolower(tools::file_ext(path))
    if (ext == "pdf") stopifnot(identical(readBin(path, "raw", 5L), charToRaw("%PDF-")))
    if (ext == "svg") {
      header <- readLines(path, n = 5L, warn = FALSE, encoding = "UTF-8")
      stopifnot(any(grepl("<svg", header, fixed = TRUE)))
    }
    if (ext == "png") check_paper_png(path, c(1, 1))
  }
}

check_fonts <- function(paths) {
  tool <- Sys.which("pdffonts")
  if (!nzchar(tool)) return(message("[未执行] PDF 字体检查，未找到 pdffonts"))
  for (path in paths) {
    lines <- system2(tool, shQuote(path), stdout = TRUE, stderr = TRUE)
    rows <- grep("[[:space:]]+[0-9]+[[:space:]]+[0-9]+[[:space:]]*$", lines, value = TRUE)
    if (!is.null(attr(lines, "status")) || !length(rows) ||
        !all(grepl(" +yes +(yes|no) +(yes|no) +[0-9]+ +[0-9]+ *$", rows))) {
      stop("PDF 字体嵌入检查失败：", path, "\n", paste(lines, collapse = "\n"))
    }
  }
  message("[通过] 六个 PDF 样例中的字体均已嵌入")
}

# Cairo 版本不同，SVG 可能使用 rgb() 百分数或十六进制色值。
svg_has_colour <- function(path) {
  lines <- readLines(path, warn = FALSE, encoding = "UTF-8")
  text <- paste(lines, collapse = " ")
  tokens <- regmatches(text, gregexpr("rgb[(][^)]*[)]|#[0-9A-Fa-f]{6}\\b", text))[[1L]]
  stopifnot(length(tokens) > 0L)
  any(vapply(unique(tokens), function(token) {
    rgb <- if (startsWith(token, "#")) as.numeric(col2rgb(token)) else {
      as.numeric(strsplit(gsub("[rgb()% ]", "", token), ",", fixed = TRUE)[[1L]])
    }
    stopifnot(length(rgb) == 3L, all(is.finite(rgb)))
    length(unique(rgb)) > 1L
  }, logical(1)))
}

check_greyscale <- function(trend, final_mm) {
  original <- c("#D3491280", "grey60", NA_character_, "transparent")
  grey <- paper_grey_values(original)
  stopifnot(identical(grey[-1], original[-1]), col2rgb(grey[1], alpha = TRUE)[4, 1] == 128,
            length(unique(col2rgb(grey[1]))) == 1L)
  coloured <- trend + aes(colour = group) +
    scale_colour_manual(values = c("#D44C21", "#104FA3")) +
    annotate("rect", xmin = 2019, xmax = 2020, ymin = 10, ymax = 11, fill = "#57BD4280") +
    theme(axis.text = element_text(colour = "purple"))
  plain <- save_paper_figure(coloured, "palette/灰阶.svg", final_mm)
  kept <- save_paper_figure(coloured, "palette/彩色.svg", final_mm, grayscale = FALSE)
  stopifnot(!svg_has_colour(plain), svg_has_colour(kept))
  expect_error(save_paper_figure(coloured, "palette/灰阶.svg", final_mm, grayscale = NA), "grayscale")
  stopifnot(!svg_has_colour(plain))
  if (requireNamespace("patchwork", quietly = TRUE)) {
    pair <- patchwork::wrap_plots(coloured + labs(tag = "(a)"), trend + labs(tag = "(b)"), ncol = 1)
    both <- save_paper_figure(pair, "palette/组合.svg", c(width = 170, height = 206))
    stopifnot(!svg_has_colour(both), all(c("(a)", "(b)") %in% attr(both, "text_audit")$text))
    message("[通过] 组合图各面板、图例和编号")
  }
  message("[通过] 默认灰阶、透明度、保留彩色和参数校验")
}

check_sizes <- function(trend, event, plot, final_mm) {
  a <- check_paper_placement(trend, 170)
  stopifnot(all(a$pt[a$role == "axis"] == 12),
            all(a$pt[a$role %in% c("tick", "legend")] == 10.5),
            setequal(a$role, c("tick", "axis", "legend")),
            setequal(a$format, c("png", "svg", "pdf")))
  expect_error(check_paper_placement(trend, 85), "入稿字号不足")
  if (!is.null(paper_pdf_tool())) {
    stopifnot(all(a$source[a$format == "pdf"] == "pdf"))
    checked <- check_paper_proof(trend, trend[["pdf"]])
    stopifnot(max(abs(checked$effective_pt - checked$pt)) < 0.01)
  } else message("[未执行] PDF 文件实际字号检查，需要 Ghostscript 和 xml2")

  # 让主题、面板编号和毫米单位的数据标注同时低于下限。
  tiny <- plot + labs(tag = "(a)") +
    annotate("text", x = 2020, y = 14.6, label = "A", size = 1) +
    theme(axis.text = element_text(size = 5), axis.title = element_text(size = 7),
          legend.text = element_text(size = 5), plot.tag = element_text(size = 6))
  fixed <- save_paper_figure(tiny, "type/修复", final_mm)
  b <- attr(fixed, "text_audit")
  stopifnot(setequal(b$role, names(paper_sizes()$target)),
            all(abs(b$pt - paper_sizes()$target[b$role]) < 0.01))
  narrow <- save_paper_figure(event, "type/narrow", final_mm, final_width_mm = 85)
  stopifnot(attr(narrow, "width_mm") == 85, min(check_paper_placement(narrow, 85)$pt) == 10.5)
  check_paper_png(narrow[["png"]], c(2008, 1221))

  journal <- paper_sizes(c(axis = 9, tick = 7.5, legend = 7.5, label = 8, tag = 9),
                         c(axis = 8, tick = 7, legend = 7, label = 7, tag = 8))
  special <- save_paper_figure(plot, "type/journal.svg", final_mm, sizes = journal)
  stopifnot(min(attr(special, "text_audit")$pt) == 7.5)
  expect_error(paper_sizes(minimum = journal$minimum * 2), "目标字号")
  # 失败时不覆盖原图。
  old <- tools::md5sum(special)
  collision <- plot + annotate("text", x = c(2020, 2020), y = c(14, 14), label = c("ABC", "DEF"))
  expect_error(save_paper_figure(collision, "type/journal.svg", final_mm), "重叠")
  cut <- plot + annotate("text", x = 2023, y = 13, label = strrep("W", 40), hjust = 0)
  expect_error(save_paper_figure(cut, "type/journal.svg", final_mm), "超出画布")
  edge <- plot + annotate("text", x = 2018, y = 14, label = "WWWW", hjust = 1,
                          family = paper_latin_family)
  expect_error(save_paper_figure(edge, "type/journal.svg", final_mm), "面板裁切")
  stopifnot(identical(old, tools::md5sum(special)))
  message("[通过] 逐类字号、自动重绘、缩放下限、期刊覆盖、重叠裁切及原件保护")
  narrow
}

check_latex <- function(original, narrow) {
  tool <- Sys.which("xelatex")
  if (!nzchar(tool)) return(message("[未执行] LaTeX 编译，未找到 xelatex"))
  doc <- c("\\documentclass{article}", "\\usepackage{graphicx,xeCJK}",
           paste0("\\setCJKmainfont{", paper_cjk_family, "}"),
           "\\setlength{\\textwidth}{17cm}", "\\setlength{\\oddsidemargin}{-0.5cm}",
           "\\renewcommand{\\figurename}{图}", "\\begin{document}",
           example_code("r-and-latex.md", "latex"),
           "\\clearpage", "\\noindent\\includegraphics[width=85mm]{figures/政策动态效应.pdf}",
           "\\clearpage", "\\noindent\\includegraphics[width=85mm]{type/narrow.pdf}",
           "\\end{document}")
  writeLines(enc2utf8(doc), "check.tex", useBytes = TRUE)
  version <- system2(tool, "--version", stdout = TRUE, stderr = TRUE)
  opts <- c(if (any(grepl("MiKTeX", version))) "--disable-installer",
            "-no-shell-escape", "-interaction=nonstopmode", "-halt-on-error", "check.tex")
  log <- system2(tool, opts, stdout = TRUE, stderr = TRUE)
  if (!is.null(attr(log, "status")) || any(grepl("Missing character:", log, fixed = TRUE))) {
    stop("LaTeX 编译或字形检查失败：\n", paste(tail(log, 24), collapse = "\n"))
  }
  check_files("check.pdf")
  message("[通过] XeLaTeX 编译入稿示例")
  if (is.null(paper_pdf_tool())) return(message("[未执行] 成稿字号，需 Ghostscript 和 xml2"))
  check_paper_proof(original, "check.pdf", page = 1)
  expect_error(check_paper_proof(original, "check.pdf", page = 2), "入稿字号不足")
  check_paper_proof(narrow, "check.pdf", page = 3)
  message("[通过] 成稿原宽与 85 mm 重绘合格，直接缩半被拦截")
}

run_tests <- function() {
  temp <- tempfile("paper-figures-")
  stopifnot(dir.create(temp))
  previous <- setwd(temp)
  on.exit({setwd(previous); unlink(temp, recursive = TRUE)}, add = TRUE)
  message(R.version.string, " / ", R.version$platform)
  for (pkg in c("ggplot2", "systemfonts")) message(pkg, " ", as.character(packageVersion(pkg)))

  # 运行文档里的真实模板，防止另写一套测试数据掩盖示例错误。
  for (file in c("figure-templates.md", "r-and-latex.md")) {
    code <- parse(text = example_code(file), encoding = "UTF-8")
    invisible(capture.output(eval(code, envir = environment())))
  }
  stems <- c("分情景行业增加值份额", "数字投入与服务业份额", "分时期工资核密度",
             "分行业系数与置信区间", "两组就业份额趋势", "政策动态效应")
  expected <- as.vector(outer(stems, c("png", "svg", "pdf"), paste, sep = "."))
  stopifnot(setequal(list.files("figures"), expected))
  check_files(file.path("figures", expected))
  for (path in file.path("figures", paste0(stems, ".png"))) check_paper_png(path, c(4016, 2442))
  stopifnot(identical(names(trend_files), c("png", "svg", "pdf")),
            identical(trend_plot$theme$legend.position, "bottom"))
  message("[通过] 默认六图、三格式共 18 个文件")
  check_fonts(file.path("figures", paste0(stems, ".pdf")))
  if (.Platform$OS.type == "windows" && requireNamespace("xml2", quietly = TRUE)) {
    paths <- Sys.which(c("gs", "gswin64c", "gswin32c", "mgs"))
    if (any(nzchar(paths))) {
      stopifnot(identical(paper_pdf_tool(), unname(paths[nzchar(paths)][1L])))
      message("PDF 字号检查工具：", basename(paper_pdf_tool()))
    }
  }
  stopifnot(!any(vapply(file.path("figures", paste0(stems, ".svg")), svg_has_colour, logical(1))))
  check_greyscale(trend_plot, final_mm)

  # 预置两份未选文件，既验证不覆盖，也验证不会重复追加 .pdf。
  dir.create("selected")
  for (file in c("selected/event_study.png", "selected/event_study.svg")) writeLines("keep", file)
  right <- trend_plot + paper_legend("bottom-right")
  loc <- right$theme$legend.position.inside
  if (is.null(loc)) loc <- right$theme$legend.position
  stopifnot(isTRUE(all.equal(as.numeric(loc), c(0.98, 0.02))))
  chosen <- save_paper_figure(right, "selected/event_study.pdf", final_mm)
  stopifnot(identical(names(chosen), "pdf"),
            identical(chosen[["pdf"]], normalizePath("selected/event_study.pdf", winslash = "/")),
            setequal(list.files("selected"), paste0("event_study.", c("png", "svg", "pdf"))),
            identical(readLines("selected/event_study.png"), "keep"),
            identical(readLines("selected/event_study.svg"), "keep"))
  check_files(chosen)
  pair <- save_paper_figure(event_plot, "估计.v2", final_mm, 600, "pair",
                            formats = c("SVG", "pdf", "svg"))
  stopifnot(identical(names(pair), c("svg", "pdf")),
            setequal(list.files("pair"), c("估计.v2.svg", "估计.v2.pdf")))
  check_files(pair)
  expect_error(save_paper_figure(right, "bad.pdf", final_mm, formats = "png"), "冲突")
  expect_error(save_paper_figure(right, "bad", final_mm, formats = "jpg"), "仅支持")
  expect_error(save_paper_figure(right, "bad", final_mm, formats = character()), "至少一种")
  expect_error(save_paper_figure(right, ".pdf", final_mm), "文件主名")
  stopifnot(setequal(list.files("figures"), expected))
  message("[通过] 右下角图例、单格式、组合格式、未选文件保护及格式冲突")

  # 在局部环境中模拟无 PNG 设备，并让不应触发的 PDF 检查立即失败。
  svg_only <- save_paper_figure
  environment(svg_only) <- list2env(list(
    capabilities = function(what) identical(what, "cairo"),
    requireNamespace = function(package, ...) {
      if (package == "ragg") return(FALSE)
      base::requireNamespace(package, ...)
    },
    report_paper_fonts = function(...) stop("SVG 导出误调用了 PDF 检查")
  ), parent = environment(save_paper_figure))
  svg <- svg_only(right, "single/政策.SVG", final_mm)
  check_files(svg)
  expect_error(svg_only(right, "single/政策.png", final_mm), "PNG 图形设备")
  stopifnot(identical(list.files("single"), "政策.SVG"))
  message("[通过] 仅导出 SVG 时无需 PNG 设备或 PDF 工具")

  odd <- save_paper_figure(event_plot, "政策效应与95%置信区间", c(height = 53, width = 84),
                           600, "测试 100%/路径%03d")
  check_files(odd)
  stopifnot(identical(basename(odd), paste0("政策效应与95%置信区间.", names(odd))))
  check_paper_png(odd[["png"]], c(1985, 1252))
  expect_error(check_paper_png(odd[["png"]], c(1986, 1252)), "分辨率不足")
  expect_error(check_paper_png(odd[["png"]], c(1985, 1253)), "分辨率不足")
  for (dpi in c(600, 1200)) {
    one <- save_paper_figure(event_plot, paste0("图", dpi), c(width = 137, height = 84),
                             dpi, "only-png", formats = "png")
    stopifnot(identical(names(one), "png"))
    check_paper_png(one[["png"]], if (dpi == 600) c(3237, 1985) else c(6473, 3969))
  }
  stopifnot(setequal(list.files("only-png"), c("图600.png", "图1200.png")))
  expect_error(save_paper_figure(right, "bad", final_mm, 599), "dpi")
  message("[通过] 百分号路径、84/137 mm、横纵像素下限与 1200 dpi")

  expect_error(paper_scatter(data.frame(x = 1), "甲", "乙"), "缺少字段")
  expect_error(paper_bars(rbind(bar_data, bar_data[1, ]), "份额"), "只能有一个数值")
  expect_error(paper_density(transform(density_data, value = Inf), "工资"), "有限数值")
  expect_error(paper_scatter(transform(scatter_data, y = NA_real_), "甲", "乙"), "缺失值")
  expect_error(paper_coefficients(transform(coefficient_data, lower = 1)), "区间上下界")
  absent <- "MissingFamilyForChineseEconFiguresTest"
  expect_error(paper_theme(cjk_family = absent), absent)
  expect_error(paper_theme(latin_family = absent), absent)
  warned <- FALSE
  fallback <- withCallingHandlers(paper_font(absent, "中文", paper_cjk_family),
    warning = function(w) {
      warned <<- grepl(absent, conditionMessage(w), fixed = TRUE)
      invokeRestart("muffleWarning")
    })
  stopifnot(warned, identical(fallback, paper_cjk_family))
  message("[通过] 异常数据、缺失字体、备用字体提示")
  narrow <- check_sizes(trend_files, event_plot, trend_plot, final_mm)
  if ("--latex" %in% commandArgs(TRUE)) check_latex(event_files, narrow)
}
run_tests()
