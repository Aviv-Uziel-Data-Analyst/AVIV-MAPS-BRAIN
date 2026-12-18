"""Zero-LLM pre-scan for the brain-cleanup skill.

Collects the mechanical half of a brain audit so the model can spend its
attention on meaning (contradictions, staleness) instead of path-checking:

  1. Broken relative markdown links in EVERY .md file.
  2. Local absolute paths mentioned in notes that no longer exist on this machine.
  3. Files under 02_PROJECTS / 03_RESOURCES that no other note mentions.
  4. Project activity: last git commit touching each project vs. its ROUTER status.
  5. Open tasks in _SYSTEM/NEEDS_ME.md.
  6. Hygiene: accidental `.env` or secret-like pattern mentions in notes.
  7. Optional --watch terms (e.g. names of removed projects) and where they still appear.

Usage:
  python -X utf8 brain_scan.py [--root /path/to/MyBrain] [--scope <slug>] [--watch "old-name,legacy-tool"]

Read-only: prints a markdown report, never edits anything.
"""
from __future__ import annotations

import argparse
import os
import re
import subprocess
import sys
from collections import defaultdict
from pathlib import Path

SKIP_DIRS = {".git", ".obsidian", "node_modules", "__pycache__"}
TEXT_EXT = {".md", ".txt", ".json", ".csv", ".tsv", ".html", ".py", ".ps1", ".yaml", ".yml"}

LINK_RE = re.compile(r"\[[^\]]*\]\(([^)]+)\)")
BACKTICK_RE = re.compile(r"`([^`\n]+)`")
BARE_WIN_PATH_RE = re.compile(r"(?<![\w`])([A-Za-z]:\\[^\s`|<>\"'*(),]+)")
ENV_RE = re.compile(r"(?<![\w-])\.env\b")
SECRET_RE = re.compile(r"(?:sk-[A-Za-z0-9]{20,}|ghp_[A-Za-z0-9]{20,}|AIza[0-9A-Za-z\-_]{30,})")
MAX_ROWS = 40
RULE_DOCS = ("_SYSTEM/", "01_IDENTITY/", "areas/mybrain.md")


def find_root(arg: str | None) -> Path:
    for cand in (arg, os.environ.get("MYBRAIN")):
        if cand and (Path(cand) / "_SYSTEM" / "ROUTER.md").exists():
            return Path(cand).resolve()
    here = Path(__file__).resolve()
    for p in here.parents:
        if (p / "_SYSTEM" / "ROUTER.md").exists():
            return p
    sys.exit("Could not find the brain root (pass --root).")


def walk(root: Path):
    for dirpath, dirnames, filenames in os.walk(root):
        dirnames[:] = [d for d in dirnames if d not in SKIP_DIRS]
        for f in filenames:
            yield Path(dirpath) / f


def rel(root: Path, p: Path) -> str:
    return str(p.relative_to(root)).replace("\\", "/")


def in_scope(relpath: str, scope: str | None) -> bool:
    if not scope:
        return True
    return f"/{scope}/" in f"/{relpath}" or relpath == f"areas/{scope}.md"


def clean_win_path(s: str) -> str | None:
    s = s.strip().rstrip(".,;:)")
    if not re.match(r"^[A-Za-z]:\\", s):
        return None
    if any(ch in s for ch in "<>*{}$%") or "..." in s:
        return None
    return s


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--root")
    ap.add_argument("--scope", help="Only report findings inside one project slug / area")
    ap.add_argument("--watch", default="", help="Comma-separated terms that should no longer appear")
    args = ap.parse_args()

    root = find_root(args.root)
    on_windows = os.name == "nt"
    files = [p for p in walk(root)]
    text_files = [p for p in files if p.suffix.lower() in TEXT_EXT]
    md_files = [p for p in files if p.suffix.lower() == ".md"]

    texts: dict[Path, str] = {}
    for p in text_files:
        try:
            texts[p] = p.read_text(encoding="utf-8", errors="ignore")
        except OSError:
            pass

    out: list[str] = [f"# Brain pre-scan — `{root}`", ""]

    # 1. Broken relative links in every md file
    broken = []
    for p in md_files:
        r = rel(root, p)
        if not in_scope(r, args.scope):
            continue
        for target in LINK_RE.findall(texts.get(p, "")):
            t = target.strip().split(" ")[0]
            if t.startswith(("http://", "https://", "mailto:", "#", "file:")) or re.match(r"^[A-Za-z]:", t):
                continue
            t = t.split("#")[0].replace("%20", " ")
            if t and not (p.parent / t).exists():
                broken.append(f"- `{r}` -> `{target}`")
    out += ["## 1. Broken relative links", *(broken[:MAX_ROWS] or ["- none"]), ""]

    # 2. Dead absolute local paths (Windows)
    dead: dict[str, list[str]] = defaultdict(list)
    missing_drives: set[str] = set()
    if on_windows:
        for p, txt in texts.items():
            r = rel(root, p)
            if p.suffix.lower() != ".md" or not in_scope(r, args.scope):
                continue
            cands = set(BACKTICK_RE.findall(txt)) | {
                m.group(1) for m in BARE_WIN_PATH_RE.finditer(txt) if txt[m.end():m.end() + 1] not in "<{*"
            }
            for c in cands:
                path = clean_win_path(c)
                if not path:
                    continue
                drive = path[:3]
                if not Path(drive).exists():
                    missing_drives.add(drive[:2])
                    continue
                if not Path(path).exists():
                    dead[path].append(r)
    rows = [f"- `{k}` <- {', '.join(sorted(set(v))[:4])}" for k, v in sorted(dead.items())]
    out += ["## 2. Local paths that don't exist on this machine",
            *(rows[:MAX_ROWS] or ["- none" if on_windows else "- skipped (not Windows)"])]
    if missing_drives:
        out.append(f"- drives not mounted here (not checked): {', '.join(sorted(missing_drives))}")
    out.append("")

    # 3. Unreferenced files under 02_PROJECTS / 03_RESOURCES
    corpus = "\n".join(t for p, t in texts.items() if p.suffix.lower() == ".md")
    orphans = []
    for p in files:
        r = rel(root, p)
        if not r.startswith(("02_PROJECTS/", "03_RESOURCES/")) or not in_scope(r, args.scope):
            continue
        if p.name in ("MEMORY.md", "WORKSPACE.md", "SKILL.md", "README.md"):
            continue
        own = texts.get(p, "")
        others = corpus.replace(own, "") if own else corpus
        parts = Path(r).parts[2:-1]
        mentioned = p.name in others or any(part in others for part in parts)
        if not mentioned:
            orphans.append(f"- `{r}` ({p.stat().st_size // 1024} KB)")
    out += ["## 3. Files no note mentions (candidates to delete or link)", *(orphans[:MAX_ROWS] or ["- none"]), ""]

    # 4. Project activity vs ROUTER status
    router = (root / "_SYSTEM" / "ROUTER.md").read_text(encoding="utf-8", errors="ignore")
    status = {m.group(1): m.group(2).strip() for m in re.finditer(r"^\| `([^`]+)` \| ([^|]+) \|", router, re.M)}
    act = []
    projects_dir = root / "02_PROJECTS"
    if projects_dir.exists():
        for proj in sorted(projects_dir.iterdir()):
            if not proj.is_dir() or (args.scope and proj.name != args.scope):
                continue
            try:
                last = subprocess.run(
                    ["git", "-C", str(root), "log", "-1", "--format=%cs", "--", f"02_PROJECTS/{proj.name}"],
                    capture_output=True, text=True, timeout=20,
                ).stdout.strip() or "?"
            except Exception:
                last = "?"
            act.append(f"| `{proj.name}` | {status.get(proj.name, 'NOT IN ROUTER')} | {last} |")
    for slug in status:
        if not (projects_dir / slug).exists() and slug not in ("personal", "mybrain", "resources"):
            act.append(f"| `{slug}` | {status[slug]} | NO PROJECT FOLDER |")
    out += ["## 4. Project activity vs ROUTER status", "| project | ROUTER status | last commit |", "| --- | --- | --- |", *act, ""]

    # 5. Open NEEDS_ME tasks
    needs = root / "_SYSTEM" / "NEEDS_ME.md"
    open_tasks = [l.strip() for l in needs.read_text(encoding="utf-8", errors="ignore").splitlines()
                  if l.strip().startswith("- [ ]")] if needs.exists() else []
    out += ["## 5. Open tasks in NEEDS_ME (check each for proof it's done)",
            *([f"- {t[6:][:160]}" for t in open_tasks] or ["- none"]), ""]

    # 6. Hygiene
    env_hits, secret_hits = defaultdict(int), defaultdict(int)
    for p, txt in texts.items():
        r = rel(root, p)
        if not in_scope(r, args.scope) or "/scripts/" in f"/{r}":
            continue
        if p.suffix.lower() == ".md" and not r.startswith(RULE_DOCS):
            env_hits[r] += len(ENV_RE.findall(txt))
        secret_hits[r] += len(SECRET_RE.findall(txt))
    out += ["## 6. Hygiene",
            "- `.env` mentions outside system rules: "
            + (", ".join(f"`{k}`x{v}" for k, v in sorted(env_hits.items()) if v) or "none"),
            "- Possible API key / token patterns (NEVER commit secrets): "
            + (", ".join(f"`{k}`x{v}" for k, v in sorted(secret_hits.items()) if v) or "none"),
            ""]

    # 7. Watch terms
    terms = [t.strip() for t in args.watch.split(",") if t.strip()]
    if terms:
        out.append("## 7. Watch terms still present")
        for term in terms:
            hits = [rel(root, p) for p, t in texts.items()
                    if term.lower() in t.lower() and in_scope(rel(root, p), args.scope)
                    and not rel(root, p).endswith("DECISIONS_LOG.md")
                    and not rel(root, p).startswith("_SYSTEM/skills/")]
            out.append(f"- `{term}`: " + (", ".join(f"`{h}`" for h in sorted(hits)[:15]) or "none"))
        out.append("")

    print("\n".join(out))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
