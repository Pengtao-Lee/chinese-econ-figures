# SPDX-License-Identifier: PolyForm-Noncommercial-1.0.0
stopifnot(
  "缺少 R 包 ggplot2" = requireNamespace("ggplot2", quietly = TRUE),
  "缺少 R 包 systemfonts，无法核对字体" = requireNamespace("systemfonts", quietly = TRUE)
)

library(ggplot2)

paper_font <- function(requested, sample, alternatives = character()) {
  stopifnot(is.character(requested), length(requested) == 1L,
            !is.na(requested), nzchar(trimws(requested)))
  if (requested == "宋体") requested <- "SimSun"
  for (family in c(requested, alternatives)) {
    # 字体匹配器可能为不存在的名称返回其他字体，须核对实际族名及字形。
    face <- systemfonts::font_info(family = family)
    matched <- if (face$family == "宋体") "SimSun" else face$family
    if (tolower(matched) != tolower(family)) next
    glyphs <- systemfonts::glyph_info(strsplit(sample, "", fixed = TRUE)[[1]],
                                      path = face$path, index = face$index)
    if (any(glyphs$index == 0L)) next
    if (family != requested) {
      warning("字体 ", requested, " 不可用，改用 ", face$family,
              "。若稿件指定原字体，请安装后重新加载脚本。", call. = FALSE)
    }
    return(face$family)
  }
  stop("未找到可显示“", sample, "”的指定字体：",
       paste(c(requested, alternatives), collapse = "、"),
       "。请安装所需字体或指定可用的字体族名。", call. = FALSE)
}

paper_default_font <- function(setting, sample, candidates) {
  requested <- trimws(Sys.getenv(setting))
  if (nzchar(requested)) return(paper_font(requested, sample))
  paper_font(candidates[1], sample, candidates[-1])
}

paper_cjk_family <- paper_default_font(
  "FIGURE_CJK_FONT_FAMILY", "中文",
  c("SimSun", "Noto Serif CJK SC", "Source Han Serif SC", "Songti SC", "Noto Sans CJK SC")
)
paper_latin_family <- paper_default_font(
  "FIGURE_LATIN_FONT_FAMILY", "A0",
  c("Times New Roman", "Liberation Serif", "Noto Serif", "DejaVu Serif")
)
message("绘图字体：中文 ", paper_cjk_family, "，西文 ", paper_latin_family)

# 名称依次对应轴标题、刻度及类别、图例、数据标注和面板标识。
paper_sizes <- function(target = c(axis = 12, tick = 10.5, legend = 10.5, label = 10.5, tag = 12),
                        minimum = c(axis = 9, tick = 8, legend = 8, label = 8, tag = 9)) {
  roles <- c("axis", "tick", "legend", "label", "tag")
  valid <- function(x) is.numeric(x) && length(x) == length(roles) &&
    setequal(names(x), roles) && all(is.finite(x) & x > 0)
  stopifnot("字号须为五项具名的正数（pt）" = valid(target) && valid(minimum),
            "目标字号不能小于下限" = all(target[roles] >= minimum[roles]))
  list(target = target[roles], minimum = minimum[roles])
}

paper_type_theme <- function(pt) {
  theme(axis.title = element_text(size = pt[["axis"]]),
        axis.text = element_text(size = pt[["tick"]]),
        legend.text = element_text(size = pt[["legend"]]),
        strip.text = element_text(size = pt[["tag"]]),
        plot.tag = element_text(size = pt[["tag"]]))
}

paper_theme <- function(base_size = paper_sizes()$target[["tick"]], cjk_family = paper_cjk_family,
                        latin_family = paper_latin_family, sizes = paper_sizes()) {
  if (!missing(cjk_family)) cjk_family <- paper_font(cjk_family, "中文")
  if (!missing(latin_family)) latin_family <- paper_font(latin_family, "A0")
  pt <- sizes$target
  if (missing(sizes)) pt <- pt * (base_size / pt[["tick"]])
  theme_classic(base_size = base_size, base_family = latin_family) +
    paper_type_theme(pt) +
    theme(
      axis.text = element_text(colour = "black"),
      axis.title = element_text(family = cjk_family),
      strip.text = element_text(family = cjk_family),
      legend.position = "bottom",
      legend.text = element_text(family = cjk_family),
      legend.title = element_blank(),
      plot.title = element_blank(),
      plot.subtitle = element_blank(),
      plot.caption = element_blank()
    )
}

# 在现有图形上追加，保留模板设置的坐标轴字体等样式。
paper_legend <- function(position = "bottom") {
  corners <- list("top-right" = c(1, 1), "top-left" = c(0, 1),
                  "bottom-right" = c(1, 0), "bottom-left" = c(0, 0))
  choices <- c("bottom", "top", "left", "right", "none", names(corners))
  stopifnot("图例位置无效" = is.character(position) && length(position) == 1L &&
              position %in% choices)
  anchor <- corners[[position]]
  if (is.null(anchor)) return(theme(legend.position = position))
  at <- 0.02 + 0.96 * anchor
  if ("legend.position.inside" %in% names(formals(ggplot2::theme))) {
    return(theme(legend.position = "inside", legend.position.inside = at,
                 legend.justification.inside = anchor))
  }
  theme(legend.position = at, legend.justification = anchor)
}

check_paper_png <- function(path, min_px) {
  # PNG 的 IHDR 按大端序记录宽度和高度，不必解码整张图片。
  header <- readBin(path, "raw", n = 24L)
  if (length(header) != 24L ||
      !identical(header[1:8], as.raw(c(137, 80, 78, 71, 13, 10, 26, 10))) ||
      !identical(header[13:16], charToRaw("IHDR"))) {
    stop("无法读取 PNG 尺寸：", path, call. = FALSE)
  }
  actual <- readBin(header[17:24], "integer", n = 2L, size = 4L, endian = "big")
  if (any(actual < min_px)) {
    stop("PNG 分辨率不足：实际 ", paste(actual, collapse = " × "),
         " 像素，至少需要 ", paste(min_px, collapse = " × "), " 像素。", call. = FALSE)
  }
}

report_paper_fonts <- function(path) {
  tool <- Sys.which("pdffonts")
  if (!nzchar(tool)) {
    warning("未找到 pdffonts，需手动核对 PDF 字体和嵌入状态。", call. = FALSE)
    return(invisible(NULL))
  }
  lines <- tryCatch(system2(tool, shQuote(path), stdout = TRUE, stderr = TRUE),
                    error = function(e) NULL)
  if (length(lines) < 3L || !is.null(attr(lines, "status"))) {
    warning("无法获取 PDF 字体列表，请手动核对：", path, call. = FALSE)
  } else {
    message(basename(path), " 的字体及嵌入状态（emb）：\n", paste(lines, collapse = "\n"))
  }
}

# 在实际输出设备上读取 grid 的文字对象。主题中的相对字号此时已换算成 pt。
paper_text_role <- function(path) {
  if (grepl("::[xy]lab-|::axis.title", path)) return("axis")
  if (grepl("::axis-", path)) return("tick")
  if (grepl("::guide-box|::guide.label", path)) return("legend")
  if (grepl("::tag[.]|::strip-|::plot.tag", path)) return("tag")
  "label"
}

paper_text_boxes <- function(g, vp, role, sizes) {
  depth <- if (vp == "ROOT") 0L else grid::downViewport(sub("^ROOT::", "", vp), strict = TRUE)
  on.exit(if (depth > 0L) grid::upViewport(depth))
  n <- length(g$label)
  clip_panel <- role == "label" && isTRUE(grid::current.viewport()$clip)
  if (clip_panel) {
    ends <- grid::unit(c(0, 1), "npc")
    bounds <- grid::deviceLoc(ends, ends, valueOnly = TRUE)
    xlim <- range(bounds$x) * 72
    ylim <- range(bounds$y) * 72
  }
  take <- function(x, i) if (length(x) <= 1L) x else x[(i - 1L) %% length(x) + 1L]
  rows <- lapply(seq_len(n), function(i) {
    t <- g
    for (key in c("label", "x", "y", "rot", "hjust", "vjust")) t[[key]] <- take(g[[key]], i)
    for (key in names(g$gp)) t$gp[[key]] <- take(g$gp[[key]], i)
    text <- as.character(t$label)
    if (!length(text) || is.na(text) || !nzchar(trimws(text))) return(NULL)
    pt <- t$gp$fontsize
    if (!length(pt) || !is.finite(pt)) stop("无法核实文字字号：", text, call. = FALSE)
    corner <- function(x, y) unlist(grid::deviceLoc(grid::grobX(t, x), grid::grobY(t, y),
                                                   valueOnly = TRUE), use.names = FALSE) * 72
    a <- corner(180, 270)
    b <- corner(0, 90)
    clipped <- clip_panel && (a[1] < xlim[1] - 0.5 || b[1] > xlim[2] + 0.5 ||
                              a[2] < ylim[1] - 0.5 || b[2] > ylim[2] + 0.5)
    data.frame(role = role, text = text, pt = pt, min_pt = sizes$minimum[[role]],
               left = a[1], bottom = a[2], right = b[1], top = b[2],
               straight = t$rot %% 90 == 0, clipped = clipped, stringsAsFactors = FALSE)
  })
  do.call(rbind, rows)
}

paper_rendered_text <- function(sizes) {
  listing <- grid::grid.ls(viewports = TRUE, print = FALSE)
  rows <- lapply(which(listing$type == "grobListing"), function(i) {
    path <- paste(listing$gPath[i], listing$name[i], sep = "::")
    g <- grid::grid.get(path, strict = TRUE)
    if (inherits(g, "text")) paper_text_boxes(g, listing$vpPath[i], paper_text_role(path), sizes)
  })
  audit <- do.call(rbind, rows)
  if (!NROW(audit)) stop("未能识别图中文字，无法自动验收字号。", call. = FALSE)
  audit
}

check_paper_layout <- function(audit) {
  # 单位为设备物理点，允许少量字形度量误差。斜排文字还须目视检查。
  page <- grDevices::dev.size("in") * 72
  a <- audit[audit$straight, ]
  cut <- which(a$left < -0.5 | a$bottom < -0.5 | a$right > page[1] + 0.5 | a$top > page[2] + 0.5)
  if (length(cut)) stop("文字超出画布：", a$text[cut[1]], "。请加宽图件或调整边距。", call. = FALSE)
  if (any(a$clipped)) stop("标注超出面板裁切范围：", a$text[which(a$clipped)[1]],
                           "。请移动标注或留出坐标边距。", call. = FALSE)
  a <- a[order(a$left), ]
  for (i in seq_len(nrow(a))) {
    j <- which(seq_len(nrow(a)) > i & a$left < a$right[i] - 1 &
               a$bottom < a$top[i] - 1 & a$top > a$bottom[i] + 1)
    if (length(j)) stop("文字可能重叠：“", a$text[i], "”与“", a$text[j[1]],
                        "”。请减少刻度、换行、调整位置或分面后重绘。", call. = FALSE)
  }
  if (any(!audit$straight)) warning("斜排标签需另行目视检查重叠和裁切。", call. = FALSE)
}

# 只调整文字图层，点形大小、线宽等保持原值。ggplot2 的文字单位可能为毫米。
paper_build <- function(plot, sizes, repair = character(), custom = FALSE) {
  if (inherits(plot, "patchwork")) return(patchwork::patchworkGrob(plot))
  if (!inherits(plot, "ggplot")) return(plot)
  if (custom) plot <- plot + paper_type_theme(sizes$target)
  keys <- list(axis = c("axis.title", "axis.title.x", "axis.title.y", "axis.title.x.top",
                       "axis.title.x.bottom", "axis.title.y.left", "axis.title.y.right"),
               tick = c("axis.text", "axis.text.x", "axis.text.y", "axis.text.x.top",
                        "axis.text.x.bottom", "axis.text.y.left", "axis.text.y.right"),
               legend = "legend.text", tag = c("plot.tag", "strip.text", "strip.text.x", "strip.text.y"))
  for (role in intersect(repair, names(keys))) {
    names_to_fix <- keys[[role]]
    names_to_fix <- names_to_fix[!vapply(names_to_fix, function(key)
      inherits(plot$theme[[key]], "element_blank"), logical(1))]
    values <- lapply(names_to_fix, function(key) element_text(size = sizes$target[[role]]))
    plot <- plot + do.call(theme, setNames(values, names_to_fix))
  }
  built <- ggplot_build(plot)
  for (i in seq_along(built$data)) {
    layer <- built$plot$layers[[i]]
    if (!inherits(layer$geom, c("GeomText", "GeomLabel")) || !nrow(built$data[[i]])) next
    unit <- layer$geom_params$size.unit
    if (is.null(unit)) unit <- "mm"
    multiplier <- c(pt = 1, mm = ggplot2::.pt, cm = 10 * ggplot2::.pt,
                    "in" = 72.27, pc = 12)[[unit]]
    pts <- built$data[[i]]$size * multiplier
    use_default <- is.null(layer$aes_params$size) && is.null(layer$computed_mapping$size)
    fix <- (use_default | ("label" %in% repair & pts < sizes$minimum[["label"]]))
    built$data[[i]]$size[which(fix)] <- sizes$target[["label"]] / multiplier
  }
  ggplot_gtable(built)
}

# 根据放置宽度在插图前复核。缩小过多时应从原图对象重新排版。
check_paper_placement <- function(files, width_mm) {
  a <- attr(files, "text_audit")
  stopifnot("请传入 save_paper_figure 的完整返回值" = is.data.frame(a),
            is.numeric(width_mm), length(width_mm) == 1L, is.finite(width_mm), width_mm > 0)
  a$effective_pt <- a$effective_pt * width_mm / attr(files, "width_mm")
  bad <- which(a$effective_pt + 0.01 < a$min_pt)
  if (length(bad)) {
    i <- bad[1]
    stop(sprintf("入稿字号不足：“%s”仅 %.2f pt，下限 %.2f pt。请按 %.2f mm 宽度重绘。",
                 a$text[i], a$effective_pt[i], a$min_pt[i], width_mm), call. = FALSE)
  }
  invisible(a)
}

# 对照实际 PDF 字符流与绘图时的标签顺序。只在指定页、指定图内验收，
# 避免将正文、脚注或其他图片误判为本图文字。
paper_pdf_tool <- function() {
  candidates <- c("gs", "gswin64c", "gswin32c")
  if (.Platform$OS.type == "windows") candidates <- c(candidates, "mgs")
  tools <- Sys.which(candidates)
  if (!any(nzchar(tools)) || !requireNamespace("xml2", quietly = TRUE)) return(NULL)
  unname(tools[nzchar(tools)][1L])
}

paper_pdf_sizes <- function(audit, pdf, page = 1L, occurrence = NULL) {
  tool <- paper_pdf_tool()
  if (is.null(tool)) stop("未核验 PDF 实际字号。需要 Ghostscript 和 R 包 xml2。", call. = FALSE)
  valid <- function(i) is.numeric(i) && length(i) == 1L && is.finite(i) && i >= 1 && i == floor(i)
  stopifnot(valid(page), is.null(occurrence) || valid(occurrence))
  out <- tempfile(fileext = ".xml")
  on.exit(unlink(out), add = TRUE)
  args <- c("-q", "-dSAFER", "-dBATCH", "-dNOPAUSE", "-sDEVICE=txtwrite", "-dTextFormat=0",
            paste0("-dFirstPage=", page), paste0("-dLastPage=", page),
            shQuote(paste0("-sOutputFile=", gsub("%", "%%", out, fixed = TRUE))),
            "-f", shQuote(normalizePath(pdf, winslash = "/", mustWork = TRUE)))
  log <- system2(tool, args, stdout = TRUE, stderr = TRUE)
  if (!is.null(attr(log, "status")) || !file.exists(out) || !file.size(out)) {
    stop("PDF 文字提取失败，请核对页码与文件。", call. = FALSE)
  }
  doc <- xml2::read_xml(out, options = "NONET")
  glyphs <- xml2::xml_find_all(doc, "//span/char")
  clean <- function(x) gsub("[[:space:]]+", "", enc2utf8(x))
  chars <- clean(xml2::xml_attr(glyphs, "c"))
  pts <- as.numeric(xml2::xml_attr(xml2::xml_find_first(glyphs, ".."), "size"))
  labels <- clean(audit$text)
  hits <- gregexpr(paste0(labels, collapse = ""), paste0(chars, collapse = ""), fixed = TRUE)[[1L]]
  if (hits[1L] < 0L || anyNA(pts) || any(!is.finite(pts))) {
    stop("未匹配完整图内文字。请检查页码、裁切、转曲、缺字或文字顺序。", call. = FALSE)
  }
  if (is.null(occurrence)) {
    if (length(hits) != 1L) stop("本页有多个匹配，请用 occurrence 指定第几个。", call. = FALSE)
    occurrence <- 1L
  }
  if (occurrence > length(hits)) stop("指定的图片序号不存在。", call. = FALSE)
  idx <- rep(seq_along(labels), nchar(labels))
  actual <- rep(pts, nchar(chars))[hits[occurrence] - 1L + seq_along(idx)]
  audit$effective_pt <- as.numeric(tapply(actual, idx, min))
  audit$source <- "pdf"
  audit
}

check_paper_proof <- function(files, pdf, page = 1L, occurrence = NULL) {
  a <- attr(files, "text_audit")
  stopifnot("请传入含 PDF 的完整导出返回值" = is.data.frame(a) && "pdf" %in% a$format)
  a <- paper_pdf_sizes(a[a$format == "pdf", ], pdf, page, occurrence)
  bad <- which(a$effective_pt + 0.01 < a$min_pt)
  if (length(bad)) {
    i <- bad[1]
    stop(sprintf("第 %d 页入稿字号不足：“%s”仅 %.2f pt，下限 %.2f pt。请按实际尺寸重绘并在稿件中重新排版。",
                 page, a$text[i], a$effective_pt[i], a$min_pt[i]), call. = FALSE)
  }
  message(sprintf("第 %d 页已核验，图内最小字号 %.2f pt。", page, min(a$effective_pt)))
  invisible(a)
}

# 导出时处理已展开的图形对象，使图层、图例、文字在三个设备上使用相同的灰阶。
# 保留原有透明度、缺失值和矢量结构，不更改调用方的图。
paper_grey_values <- function(colours) {
  if (!length(colours)) return(colours)
  if (inherits(colours, "GridPattern")) {
    if (is.null(colours$colours)) stop("请将自定义平铺图案改为灰阶填充或线型。", call. = FALSE)
    colours$colours <- paper_grey_values(colours$colours)
    return(colours)
  }
  if (is.list(colours)) {
    colours[] <- lapply(colours, paper_grey_values)
    return(colours)
  }
  rgba <- grDevices::col2rgb(colours, alpha = TRUE)
  chromatic <- rgba[1, ] != rgba[2, ] | rgba[2, ] != rgba[3, ]
  if (!any(chromatic)) return(colours)
  y <- round(c(0.299, 0.587, 0.114) %*% rgba[1:3, chromatic, drop = FALSE])
  colours[chromatic] <- grDevices::rgb(y, y, y, rgba[4, chromatic], maxColorValue = 255)
  colours
}

paper_grey_grob <- function(g) {
  for (key in c("col", "fill")) {
    value <- g$gp[[key]]
    if (!length(value)) next
    g$gp[[key]] <- paper_grey_values(value)
  }
  if (inherits(g, "rastergrob")) {
    pixels <- as.raster(g$raster)
    pixels[] <- paper_grey_values(as.vector(pixels))
    g$raster <- pixels
  }
  for (i in seq_along(g$children)) g$children[[i]] <- paper_grey_grob(g$children[[i]])
  g
}

save_paper_figure <- function(plot, stem, size_mm, dpi = 600, output_dir = NULL,
                              formats = NULL, final_width_mm = NULL, sizes = paper_sizes(),
                              grayscale = TRUE) {
  if (!is.logical(grayscale) || length(grayscale) != 1L || is.na(grayscale)) {
    stop("grayscale 须为 TRUE 或 FALSE。", call. = FALSE)
  }
  # 先为自动色标选择拉开明度的灰阶，避免等亮度的分类色转换后难以分辨。
  if (grayscale && inherits(plot, "ggplot") && !inherits(plot, "patchwork") &&
      utils::packageVersion("ggplot2") >= "4.0.0") {
    plot <- plot + theme(
      palette.colour.discrete = function(n) grey.colors(n, 0.08, 0.60, gamma = 1),
      palette.fill.discrete = function(n) grey.colors(n, 0.22, 0.80, gamma = 1),
      palette.colour.continuous = c("grey75", "black"),
      palette.fill.continuous = c("grey95", "grey15")
    )
  }
  custom <- !missing(sizes)
  sizes <- paper_sizes(sizes$target, sizes$minimum)
  stopifnot(
    "文件主名须为单个非空字符串" =
      is.character(stem) && length(stem) == 1 && !is.na(stem) && nzchar(trimws(stem)),
    is.numeric(dpi), length(dpi) == 1, is.finite(dpi), dpi >= 600,
    is.numeric(size_mm), !anyDuplicated(names(size_mm)),
    all(c("width", "height") %in% names(size_mm)),
    all(is.finite(size_mm)), all(size_mm > 0)
  )
  if (!is.null(final_width_mm)) {
    stopifnot(is.numeric(final_width_mm), length(final_width_mm) == 1L,
              is.finite(final_width_mm), final_width_mm > 0)
    size_mm <- size_mm * (final_width_mm / size_mm[["width"]])
  }
  # 保留 ggsave 原有的 50 英寸画布保护，防止将像素数误填为毫米。
  stopifnot("画布过大，请确认传入的是毫米" = all(size_mm[c("width", "height")] < 50 * 25.4))
  name <- basename(stem)
  supported <- c("png", "svg", "pdf")
  stopifnot("扩展名前必须有文件主名" = !tolower(name) %in% paste0(".", supported))
  suffix <- tools::file_ext(name)
  ext <- tolower(suffix)
  has_ext <- ext %in% supported
  if (is.null(formats)) formats <- if (has_ext) ext else supported
  use_agg <- grayscale && "png" %in% formats && requireNamespace("ragg", quietly = TRUE)
  stopifnot("formats 需要至少一种格式" = is.character(formats) && length(formats) > 0L)
  formats <- unique(tolower(trimws(formats)))
  stopifnot("formats 仅支持 png、svg 和 pdf" = all(formats %in% supported),
            "扩展名与 formats 冲突" = !has_ext || ext %in% formats,
            "当前 R 缺少 Cairo 图形支持" = (use_agg && length(formats) == 1L) || capabilities("cairo"),
            "当前 R 缺少 PNG 图形设备" = !"png" %in% formats || use_agg || capabilities("png"))
  if (grayscale && "png" %in% formats && !use_agg) {
    message("灰阶 PNG 使用 Cairo。严格要求文字边缘无彩色像素时，建议安装 ragg 并复核成图。")
  }
  if (is.null(output_dir)) {
    output_dir <- if (stem == name) "figures" else dirname(stem)
  }
  if (has_ext) name <- tools::file_path_sans_ext(name)
  stopifnot("文件主名不能为空" = nzchar(trimws(name)) && !name %in% c(".", ".."))
  stopifnot(
    "输出目录须为单个非空字符串" =
      is.character(output_dir) && length(output_dir) == 1 &&
      !is.na(output_dir) && nzchar(trimws(output_dir))
  )
  if (!dir.exists(output_dir)) dir.create(output_dir, recursive = TRUE)
  absolute_dir <- normalizePath(output_dir, winslash = "/", mustWork = TRUE)
  target <- file.path(absolute_dir, name)
  extensions <- formats
  if (has_ext) extensions[formats == ext] <- suffix
  paths <- setNames(paste0(target, ".", extensions), formats)
  size_px <- ceiling(size_mm[c("width", "height")] / 25.4 * dpi)

  # 仅在设备入口转义页码格式符，目录检查和返回路径均保留原文。
  device_path <- function(filename) gsub("%", "%%", filename, fixed = TRUE)
  devices <- list(
    # 绕开 ggsave 的像素到英寸往返换算，防止浮点截断丢失 1 像素。
    png = function(filename, width, height, bg) {
      # 部分系统的 Cairo 字体次像素抗锯齿会在黑字边缘产生彩色像素。
      if (use_agg) {
        ragg::agg_png(device_path(filename), units = "px", res = dpi, background = bg,
                      width = size_px[["width"]], height = size_px[["height"]])
      } else {
        grDevices::png(device_path(filename), type = "cairo", units = "px", res = dpi,
                       antialias = if (grayscale) "gray" else "default",
                       width = size_px[["width"]], height = size_px[["height"]], bg = bg)
      }
    },
    svg = function(filename, ...) grDevices::svg(device_path(filename), ...),
    pdf = function(filename, ...) {
      grDevices::cairo_pdf(device_path(filename), ..., fallback_resolution = dpi)
    }
  )
  # 在暂存目录中渲染，验收未通过时保留已有成品。
  staging <- tempfile(".paper-", tmpdir = absolute_dir)
  stopifnot(dir.create(staging))
  on.exit(unlink(staging, recursive = TRUE), add = TRUE)
  staged <- setNames(file.path(staging, paste0("figure.", formats)), formats)
  render <- function(format, repair) {
    devices[[format]](staged[[format]], width = size_mm[["width"]] / 25.4,
                      height = size_mm[["height"]] / 25.4, bg = "white")
    device <- dev.cur()
    on.exit(dev.off(device))
    grid::grid.newpage()
    g <- grid::grid.force(paper_build(plot, sizes, repair, custom))
    if (grayscale) g <- paper_grey_grob(g)
    grid::grid.draw(g)
    a <- paper_rendered_text(sizes)
    small <- unique(a$role[a$pt + 1e-6 < a$min_pt])
    if (!length(small)) check_paper_layout(a)
    a$format <- format
    a
  }
  repair <- character()
  for (attempt in 1:2) {
    audit <- do.call(rbind, lapply(formats, render, repair = repair))
    audit$source <- "device"
    audit$effective_pt <- audit$pt
    if ("pdf" %in% formats) {
      idx <- audit$format == "pdf"
      measured <- tryCatch(paper_pdf_sizes(audit[idx, ], staged[["pdf"]]),
        error = function(e) {
          warning("仅核对了绘图设备字号，PDF 文件需人工复核。", conditionMessage(e), call. = FALSE)
          NULL
        })
      if (!is.null(measured)) {
        audit$effective_pt[idx] <- measured$effective_pt
        audit$source[idx] <- "pdf"
      }
    }
    bad <- which(audit$pt + 1e-6 < audit$min_pt | audit$effective_pt + 0.01 < audit$min_pt)
    if (!length(bad)) break
    i <- bad[1]
    why <- sprintf("字号不足：“%s” %.2f pt，下限 %.2f pt。", audit$text[i], audit$effective_pt[i], audit$min_pt[i])
    if (attempt == 2L) stop(why, "重绘仍未通过，请调整对应文字图层。", call. = FALSE)
    repair <- unique(audit$role[bad])
    message(why, "按目标字号重新排版：", paste(repair, collapse = "、"))
  }
  if ("png" %in% formats) check_paper_png(staged[["png"]], size_px)
  if (!all(file.copy(staged, paths, overwrite = TRUE))) stop("写入交付目录失败。")
  if ("pdf" %in% formats) report_paper_fonts(paths[["pdf"]])
  attr(paths, "text_audit") <- audit
  attr(paths, "width_mm") <- size_mm[["width"]]
  message(sprintf("成稿宽 %.2f mm，图内最小字号 %.2f pt。", size_mm[["width"]], min(audit$effective_pt)))
  invisible(paths)
}

check_figure_data <- function(data, fields, numeric_fields) {
  stopifnot("制图数据必须是非空数据框" = is.data.frame(data) && nrow(data) > 0)
  missing_fields <- setdiff(fields, names(data))
  if (length(missing_fields)) {
    stop("制图数据缺少字段：", paste(missing_fields, collapse = "、"), call. = FALSE)
  }
  for (field in fields) {
    if (anyNA(data[[field]])) stop("字段存在缺失值：", field, call. = FALSE)
  }
  for (field in numeric_fields) {
    values <- data[[field]]
    if (!is.numeric(values) || any(!is.finite(values))) {
      stop("字段需要有限数值：", field, call. = FALSE)
    }
  }
}

paper_categories <- function(values) {
  if (is.factor(values)) return(droplevels(values))
  factor(values, levels = unique(values))
}

paper_bars <- function(data, value_label, horizontal = FALSE, category_label = NULL) {
  check_figure_data(data, c("category", "value"), "value")
  if (!"group" %in% names(data)) data$group <- rep("数值", nrow(data))
  stopifnot(
    "组别字段存在缺失值" = !anyNA(data$group),
    "每个类别和组别只能有一个数值" = !anyDuplicated(data[c("category", "group")])
  )
  data$category <- paper_categories(data$category)
  data$group <- paper_categories(data$group)

  if (horizontal) {
    data$category <- factor(data$category, levels = rev(levels(data$category)))
  }
  plot <- ggplot(data, aes(category, value, fill = group)) +
    geom_col(position = position_dodge2(preserve = "single", reverse = horizontal), width = 0.75,
             colour = "black", linewidth = 0.25, show.legend = nlevels(data$group) > 1) +
    scale_fill_grey(start = 0.25, end = 0.8) +
    labs(x = category_label, y = value_label) +
    paper_theme()

  if (horizontal) {
    return(plot + coord_flip() + theme(axis.text.y = element_text(family = paper_cjk_family)))
  }
  plot + theme(axis.text.x = element_text(family = paper_cjk_family))
}

paper_scatter <- function(data, x_label, y_label, fit = FALSE, level = 0.95) {
  check_figure_data(data, c("x", "y"), c("x", "y"))
  plot <- ggplot(data, aes(x, y)) +
    geom_point(shape = 1, size = 1.6, stroke = 0.35) +
    labs(x = x_label, y = y_label) +
    paper_theme()

  if (fit) {
    stopifnot(
      "线性拟合需要至少三个观测与两个不同的横轴值" =
        nrow(data) >= 3 && length(unique(data$x)) >= 2,
      length(level) == 1, is.finite(level), level > 0, level < 1
    )
    plot <- plot + geom_smooth(method = "lm", formula = y ~ x, level = level,
                               colour = "black", fill = "grey80", linewidth = 0.45)
  }
  plot
}

paper_density <- function(data, value_label, bandwidth = NULL) {
  check_figure_data(data, c("value", "group"), "value")
  data$group <- paper_categories(data$group)
  stopifnot("各组至少需要两个观测" = all(table(data$group) >= 2))
  if (is.null(bandwidth)) bandwidth <- stats::bw.nrd0(data$value)
  stopifnot("核密度带宽需为正数" = length(bandwidth) == 1 &&
              is.finite(bandwidth) && bandwidth > 0)

  ggplot(data, aes(value, linetype = group)) +
    geom_density(bw = bandwidth, linewidth = 0.5, key_glyph = "path") +
    labs(x = value_label, y = "密度") +
    paper_theme()
}

paper_coefficients <- function(data, estimate_label = "估计系数", reference = 0) {
  check_figure_data(data, c("term", "estimate", "lower", "upper"),
                    c("estimate", "lower", "upper"))
  stopifnot(
    "每个项目只能有一组系数和区间" = !anyDuplicated(data$term),
    "区间上下界必须包含对应的点估计" =
      all(data$lower <= data$estimate & data$estimate <= data$upper),
    length(reference) == 1, is.finite(reference)
  )
  data$term <- paper_categories(data$term)
  data$term <- factor(data$term, levels = rev(levels(data$term)))

  ggplot(data, aes(estimate, term)) +
    geom_vline(xintercept = reference, linetype = "dashed", colour = "grey45") +
    geom_errorbar(aes(xmin = lower, xmax = upper), orientation = "y",
                  width = 0.16, linewidth = 0.4) +
    geom_point(size = 1.8) +
    expand_limits(x = reference) +
    labs(x = estimate_label, y = NULL) +
    paper_theme() +
    theme(axis.text.y = element_text(family = paper_cjk_family))
}
