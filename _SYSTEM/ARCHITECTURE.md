# MyBrain — Architecture & Design Rationale

> **Purpose:** Single source of truth explaining *why* `MyBrain` is built the way it is, how every piece connects across AI models and tools, what invariants must never break, and how any AI agent should evolve `MyBrain` safely.

---

## 1. Core Thesis & Design Principles
- **The Problem:** Context, decisions, project state, and personal preferences usually stay trapped inside scattered cloud chat histories — forcing you to repeat yourself every time you open a new chat, switch models, or move to another computer.
- **Core Principle:** **Every chat is disposable; `MyBrain` is permanent.**
- **Hard Design Constraints:**
  1. **Local-First & Plain Markdown:** Zero vendor lock-in, zero database, zero RAG/vector server needed. Any AI agent that can read and edit local files works out of the box.
  2. **Model- & Tool-Agnostic:** Works identically across Antigravity Desktop, Claude Code, Codex, Cursor, or any desktop agent that reads local files.
  3. **Human-Readable Visual Layer:** Browse and edit directly in Obsidian (Hebrew RTL plugin `obsidian-rtl` pre-configured in `.obsidian/`).
  4. **Private Git Backup & Portability:** Synced to your own **Private** GitHub repository so every machine stays up to date and Git history serves as a complete archive.
  5. **Simplicity First:** Plain files + crisp rules + lightweight zero-LLM scripts deliver 95% of the value with zero fragile daemons or complex hook pipelines.

---

## 2. Information Architecture (2-Hop Selective Loading)
```text
MyBrain/
├── README.md                           <- Human quick-start guide
├── AGENTS.md / CLAUDE.md / GEMINI.md   <- Vault-root entrypoints (byte-identical)
├── _SYSTEM/                            <- Operating system layer (routing, rules, scripts)
│   ├── ONBOARDING.md                   <- Guided first-run setup flow
│   ├── PROTOCOL.md                     <- The ONLY home for agent rules
│   ├── ROUTER.md                       <- Hop 1: ~30-line master map of ALL areas & roles
│   ├── ARCHITECTURE.md                 <- THIS FILE: blueprint & invariants
│   ├── NEEDS_ME.md                     <- Personal action queue
│   ├── ALERTS.md                       <- Local-only sync/lint alerts (gitignored, empty when clean)
│   ├── ROLES/                          <- Cross-project global role hats ONLY
│   ├── skills/brain-cleanup/           <- Periodic audit & cleanup skill
│   └── scripts/                        <- Zero-LLM deterministic scripts (lint, sync, setup)
├── areas/                              <- Hop 2: thin per-domain routers (<area>.md)
├── 00_INBOX/                           <- Raw capture & idea parking lot (IDEAS.md)
├── 01_IDENTITY/                        <- Personal core (PROFILE.md, append-only DECISIONS_LOG.md)
├── 02_PROJECTS/                        <- One unified folder per project (<slug>/MEMORY.md + subfiles)
├── 03_RESOURCES/                       <- Cross-project research, guides, transcripts
└── .obsidian/                          <- Clean Obsidian config + obsidian-rtl plugin
```

### Why 2-Hop Selective Loading (`ROUTER.md` -> `areas/<slug>.md` -> Target Files)?
- Dumping your whole knowledge base into every chat wastes tokens and degrades reasoning.
- **Hop 1:** Every chat reads `_SYSTEM/ROUTER.md`, `_SYSTEM/PROTOCOL.md`, `01_IDENTITY/PROFILE.md`, and `_SYSTEM/ALERTS.md`.
- **Hop 2:** The agent loads **ONLY** the single `areas/<slug>.md` relevant to the current task, and from there reads only the exact files needed.

---

## 3. Structural Laws (Invariants)
1. **One Unified Folder Per Project:** Every logical project gets ONE folder under `02_PROJECTS/<slug>/` (with its `MEMORY.md` and optional subfolders) and ONE area router `areas/<slug>.md`.
2. **One Home Per Fact (Zero Duplication):** Never duplicate rules, facts, or role definitions. Update the single canonical note and link to it.
3. **Single Source of Truth for Rules:** Every agent rule lives ONLY in `_SYSTEM/PROTOCOL.md`. Global pointers (`~/.gemini/GEMINI.md`, `~/.claude/CLAUDE.md`), vault-root entrypoints, and `ROUTER.md` only point to it.
4. **Append-Only Decisions Log:** `01_IDENTITY/DECISIONS_LOG.md` is strictly append-only. Newer dated decisions override older ones; never rewrite or erase history.
5. **Code Repos Stay Outside the Vault:** `MyBrain` holds memory, specs, decisions, and research — never full application source repositories. Reference code paths and Git URLs inside each project's `MEMORY.md`.
6. **Zero Secrets:** Never store API keys, `.env` files, tokens, or passwords inside `MyBrain`.

---

## 4. Cross-Tool Wiring (How Every AI App Connects)
1. **When a chat opens ANY project folder on your computer:**
   - Antigravity reads `~/.gemini/GEMINI.md`.
   - Claude Code reads `~/.claude/CLAUDE.md`.
   - OpenAI Codex reads `~/.codex/AGENTS.md`.
   - All three files contain a short global pointer pointing to your local `MyBrain` path (`PROTOCOL.md`, `ROUTER.md`, `PROFILE.md`, `ALERTS.md`).
2. **When a chat opens the `MyBrain` folder directly:**
   - Vault-root `AGENTS.md`, `CLAUDE.md`, and `GEMINI.md` direct the agent straight to `_SYSTEM/PROTOCOL.md` and `_SYSTEM/ROUTER.md`.

---

## 5. Zero-LLM Maintenance Scripts (`_SYSTEM/scripts/`)
| Script | Platform | Purpose |
| :--- | :--- | :--- |
| [route_lint.py](scripts/route_lint.py) | Windows / Mac / Linux | Checks zero broken links in `ROUTER.md` and `areas/*.md`, verifies every project has `MEMORY.md` + area router, and catches orphan project notes. Updates `_SYSTEM/ALERTS.md`. |
| [setup_new_machine.ps1](scripts/setup_new_machine.ps1) | Windows 10 & 11 | One-click setup: runs path/Git/Python preflight checks, writes `~/.gemini/GEMINI.md`, `~/.claude/CLAUDE.md`, and `~/.codex/AGENTS.md`, links `brain-cleanup` skill, and optionally registers a 5-minute silent sync task. |
| [sync_brain.ps1](scripts/sync_brain.ps1) | Windows 10 & 11 | Self-healing Git sync: runs `route_lint.py`, auto-commits, rebases onto `origin/main`, and safely backs up simultaneous edit conflicts to `conflict/<pc>-<timestamp>` without data loss. |
| [sync_brain_silent.vbs](scripts/sync_brain_silent.vbs) | Windows 10 & 11 | Runs `sync_brain.ps1` silently with no popup window. |
| [setup_mac.sh](scripts/setup_mac.sh) | macOS & Linux | One-click setup: runs path/Git/Python3 preflight checks, writes global pointers for Antigravity + Claude Code + Codex, links `brain-cleanup` skill, and installs a 5-minute macOS LaunchAgent sync. |
| [sync_brain.sh](scripts/sync_brain.sh) | macOS & Linux | Self-healing Git sync equivalent of `sync_brain.ps1` for macOS and Linux. |

---

## 6. Protocol for Evolving `MyBrain`
Whenever modifying `MyBrain`'s own structure:
1. Read `_SYSTEM/ARCHITECTURE.md`, `_SYSTEM/ROUTER.md`, and `_SYSTEM/PROTOCOL.md` first.
2. Preserve 2-hop selective loading, zero duplication, and simplicity first.
3. Run `python -X utf8 _SYSTEM/scripts/route_lint.py` and confirm `OK: 0 broken links, 0 orphan project notes, 2-hop router intact.`.
