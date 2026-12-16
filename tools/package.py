# SPDX-License-Identifier: PolyForm-Noncommercial-1.0.0
"""Build the local skill and source archives using Python 3.9+ (stdlib only)."""
from hashlib import sha256
from pathlib import Path
import os
import re
import struct
import tempfile
import zipfile
from xml.etree import ElementTree

ROOT = Path(__file__).resolve().parents[1]
NAME = "chinese-econ-figures"
SKILL = ROOT / "skills" / NAME
DIST = ROOT / "dist"
LICENSE_ID = "PolyForm-Noncommercial-1.0.0"
# SHA-256 of the SPDX license-list-data text file with LF line endings.
LICENSE_SHA256 = "ffcca38841adb694b6f380647e15f17c446a4d1656fed51a1e2041d064c94cc8"
SKILL_FILES = (
    "SKILL.md", "LICENSE", "agents/openai.yaml",
    "references/chart-methods.md", "references/figure-templates.md",
    "references/r-and-latex.md", "references/validation.md",
    "scripts/paper_figures.R", "scripts/test_paper_figures.R", "scripts/run-r.cmd",
)
REPO_FILES = (
    ".gitattributes", ".gitignore", "CHANGELOG.md", "LICENSE", "README.md",
    "RELEASING.md", "VERSION", "tools/package.py", "examples/README.md",
    "examples/render.R", "examples/event_study.csv",
)
STEMS = ("event-study", "trends", "bars", "scatter", "density", "coefficients")


def check_file(path):
    if not path.is_file() or path.is_symlink() or path.resolve() != path:
        raise ValueError(f"Missing or linked release file: {path}")
    data = path.read_bytes()
    if not data:
        raise ValueError(f"Empty release file: {path}")
    if path.suffix == ".png":
        if data[:8] != b"\x89PNG\r\n\x1a\n" or struct.unpack(">II", data[16:24]) != (4016, 2442):
            raise ValueError(f"Unexpected preview dimensions: {path}")
    elif path.suffix == ".pdf":
        if not data.startswith(b"%PDF-") or b"%%EOF" not in data[-1024:]:
            raise ValueError(f"Invalid PDF: {path}")
    elif path.suffix == ".svg":
        if not ElementTree.fromstring(data).tag.endswith("}svg"):
            raise ValueError(f"Invalid SVG: {path}")
    else:
        data.decode("utf-8")


def check_links(paths):
    for p in paths:
        if p.suffix != ".md":
            continue
        for ref in re.findall(r"\]\(([^)]+)\)", p.read_text(encoding="utf-8")):
            if ref.startswith(("https://", "http://")):
                continue
            filename, _, anchor = ref.partition("#")
            target = (p.parent / filename).resolve() if filename else p
            if target not in paths and not any(target in x.parents for x in paths):
                raise ValueError(f"{p.name}: missing {ref}")
            if anchor:
                text = target.read_text(encoding="utf-8")
                if not re.search(r"^#+ " + re.escape(anchor) + "$", text, re.M):
                    raise ValueError(f"{p.name}: missing heading for {ref}")


def archive(path, base, prefix, paths):
    with zipfile.ZipFile(path, "w") as z:
        for f in sorted(paths):
            entry = zipfile.ZipInfo(prefix + "/" + f.relative_to(base).as_posix())
            entry.create_system = 3
            entry.external_attr = 0o100644 << 16
            z.writestr(entry, f.read_bytes(), compress_type=zipfile.ZIP_DEFLATED)
    with zipfile.ZipFile(path) as z:
        if z.testzip() or len(z.namelist()) != len(paths):
            raise ValueError(f"Archive validation failed: {path}")
    return sha256(path.read_bytes()).hexdigest() + "  " + path.name


def main():
    version = (ROOT / "VERSION").read_text(encoding="utf-8").strip()
    if not re.fullmatch(r"\d+\.\d+\.\d+(?:-[a-z0-9.-]+)?", version):
        raise ValueError("Check VERSION")
    if not (ROOT / "CHANGELOG.md").read_text(encoding="utf-8").startswith("# 版本记录\n\n## " + version + " "):
        raise ValueError("Update the first CHANGELOG entry to match VERSION")
    skill = {SKILL / name for name in SKILL_FILES}
    source = skill | {ROOT / name for name in REPO_FILES}
    source |= {ROOT / "examples" / "figures" / f"{stem}.{ext}"
               for stem in STEMS for ext in ("png", "svg", "pdf")}
    for path in source:
        check_file(path)
    for folder in (ROOT, SKILL):
        license_text = (folder / "LICENSE").read_bytes().replace(b"\r\n", b"\n")
        if sha256(license_text).hexdigest() != LICENSE_SHA256:
            raise ValueError(f"Expected {LICENSE_ID} in {folder / 'LICENSE'}")
    metadata = (SKILL / "SKILL.md").read_text(encoding="utf-8").split("---", 2)
    if len(metadata) != 3 or metadata[0] or [
        line for line in metadata[1].splitlines() if line.startswith("license:")
    ] != [f"license: {LICENSE_ID}"]:
        raise ValueError(f"Expected license: {LICENSE_ID} in SKILL.md")
    for path in source:
        if path.suffix in (".R", ".py", ".cmd"):
            comment = "@rem" if path.suffix == ".cmd" else "#"
            if not path.read_text(encoding="utf-8").startswith(f"{comment} SPDX-License-Identifier: {LICENSE_ID}\n"):
                raise ValueError(f"Check SPDX license identifier in {path}")
    check_links(skill)
    check_links(source)
    release = f"{NAME}-v{version}"
    DIST.mkdir(exist_ok=True)
    with tempfile.TemporaryDirectory(dir=DIST) as tmp:
        folder = Path(tmp)
        lines = [
            archive(folder / f"{release}-skill.zip", SKILL, NAME, skill),
            archive(folder / f"{release}-source.zip", ROOT, release, source),
        ]
        (folder / "SHA256SUMS.txt").write_bytes(("\n".join(lines) + "\n").encode("ascii"))
        for item in folder.iterdir():
            os.replace(item, DIST / item.name)
    print("\n".join(lines))


if __name__ == "__main__":
    main()
