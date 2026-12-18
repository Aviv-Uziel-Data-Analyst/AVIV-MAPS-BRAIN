"""Zero-LLM integrity linter for MyBrain.
Checks:
1. Every markdown link in _SYSTEM/ROUTER.md and areas/*.md points to an existing file.
2. Every project directory under 02_PROJECTS/ has a MEMORY.md and an areas/<slug>.md router.
3. Every areas/*.md file is referenced in _SYSTEM/ROUTER.md.
4. No unlinked (orphan) top-level .md files inside 02_PROJECTS/<slug>/ that are missing from areas/<slug>.md, MEMORY.md, or WORKSPACE.md.
5. Updates only the LINT section of _SYSTEM/ALERTS.md (preserving any sticky SYNC conflict alerts); keeps _SYSTEM/ALERTS.md empty (0 bytes) when healthy.
Exit code 0 = clean, 1 = errors found.
"""
import datetime
import re
import sys
from pathlib import Path

BRAIN = Path(__file__).resolve().parents[2]
ROUTER = BRAIN / "_SYSTEM" / "ROUTER.md"
AREAS_DIR = BRAIN / "areas"
PROJECTS_DIR = BRAIN / "02_PROJECTS"
ALERT_FILE = BRAIN / "_SYSTEM" / "ALERTS.md"

LINK_RE = re.compile(r"\[[^\]]+\]\(([^)]+)\)")
LINT_START = "<!-- LINT_START -->"
LINT_END = "<!-- LINT_END -->"

errors = []
warnings = []


def extract_local_links(md_path: Path):
    if not md_path.exists():
        return []
    txt = md_path.read_text(encoding="utf-8", errors="ignore")
    resolved_list = []
    for target in LINK_RE.findall(txt):
        if target.startswith(("http://", "https://", "mailto:", "#")):
            continue
        clean = target.split("#")[0].strip()
        if not clean:
            continue
        resolved_list.append((target, (md_path.parent / clean).resolve()))
    return resolved_list


def check_links(md_path: Path):
    for target, resolved in extract_local_links(md_path):
        if not resolved.exists():
            errors.append(f"BROKEN LINK in {md_path.relative_to(BRAIN)} -> {target}")


if ROUTER.exists():
    check_links(ROUTER)
else:
    errors.append("MISSING _SYSTEM/ROUTER.md")

router_txt = ROUTER.read_text(encoding="utf-8", errors="ignore") if ROUTER.exists() else ""

if AREAS_DIR.exists():
    for area_file in sorted(AREAS_DIR.glob("*.md")):
        check_links(area_file)
        if f"areas/{area_file.name}" not in router_txt:
            warnings.append(f"UNROUTED AREA: areas/{area_file.name} not listed in _SYSTEM/ROUTER.md")

if PROJECTS_DIR.exists():
    for proj in sorted(PROJECTS_DIR.iterdir()):
        if not proj.is_dir():
            continue
        mem = proj / "MEMORY.md"
        ws = proj / "WORKSPACE.md"
        area = AREAS_DIR / f"{proj.name}.md"
        if not mem.exists():
            errors.append(f"MISSING MEMORY.md in 02_PROJECTS/{proj.name}")
        if not area.exists():
            warnings.append(f"MISSING AREA ROUTER: areas/{proj.name}.md for project {proj.name}")

        linked = set()
        for src in (area, mem, ws):
            for _, resolved in extract_local_links(src):
                linked.add(resolved)

        for md in sorted(proj.glob("*.md")):
            if md.name in ("MEMORY.md", "WORKSPACE.md"):
                continue
            if md.resolve() not in linked:
                warnings.append(
                    f"ORPHAN FILE: {md.relative_to(BRAIN)} is not linked from areas/{proj.name}.md or MEMORY.md"
                )

print(f"MyBrain lint checked {BRAIN}")
if warnings:
    print("WARNINGS:")
    for w in warnings:
        print("  !", w)
if errors:
    print("ERRORS:")
    for e in errors:
        print("  X", e)

# Preserve any sticky non-lint alerts (e.g., SYNC conflict alerts) in _SYSTEM/ALERTS.md
existing = ALERT_FILE.read_text(encoding="utf-8", errors="ignore") if ALERT_FILE.exists() else ""
existing_without_lint = re.sub(
    rf"{re.escape(LINT_START)}.*?{re.escape(LINT_END)}\s*",
    "",
    existing,
    flags=re.DOTALL,
).strip()

lint_block = ""
if errors or warnings:
    stamp = datetime.datetime.now().strftime("%Y-%m-%d %H:%M")
    lines = [LINT_START, f"## Lint Alert ({stamp})"]
    lines.extend(f"- ERROR: {e}" for e in errors)
    lines.extend(f"- WARN: {w}" for w in warnings)
    lines.append(LINT_END)
    lint_block = "\n".join(lines)

parts = [p for p in (existing_without_lint, lint_block) if p]
ALERT_FILE.write_text(("\n\n".join(parts) + "\n") if parts else "", encoding="utf-8")

if errors:
    sys.exit(1)

if warnings:
    print(f"WARN: 0 broken links, {len(warnings)} warning(s) logged to _SYSTEM/ALERTS.md.")
else:
    print("OK: 0 broken links, 0 orphan project notes, 2-hop router intact.")
