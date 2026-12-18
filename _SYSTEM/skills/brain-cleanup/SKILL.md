---
name: brain-cleanup
description: Full audit and cleanup of your MyBrain vault. Scans every area for contradictions with DECISIONS_LOG, stale or dead material, duplicates, broken links and paths, hygiene issues, and completed tasks, reports them, and after your approval fixes them cleanly and verifies the result. Use whenever the user asks to clean, scan, audit, tidy, or check contradictions in their brain ("ניקוי מוח", "תסרוק את המוח", "brain cleanup", /brain-cleanup).
---

# Brain Cleanup (`MyBrain` audit -> approval -> fix -> verify)

Your brain is your long-term memory, read by every AI session at startup. Stale or contradictory notes are worse than missing ones because agents act on them confidently. This skill audits the vault in phases and stops for your approval before deleting or rewriting anything.

**Brain root:** Resolve `<brain>` dynamically (the vault folder containing `_SYSTEM/ROUTER.md`).
**Scope:** Whole brain by default. If the user names one area or project, pass `--scope <slug>` to audit only that area plus its system pointers (`ROUTER.md`, `areas/<slug>.md`).

## Phase 0: Load the Truth
Read in parallel: `<brain>/_SYSTEM/ROUTER.md`, `01_IDENTITY/PROFILE.md`, `_SYSTEM/ALERTS.md`, `_SYSTEM/PROTOCOL.md`, `_SYSTEM/ARCHITECTURE.md`, `01_IDENTITY/DECISIONS_LOG.md`, and `_SYSTEM/NEEDS_ME.md`. If `ALERTS.md` is non-empty, surface it first.

`DECISIONS_LOG.md` is the chronological timeline of truth. A later decision always overrides older text elsewhere. Never edit or delete lines in `DECISIONS_LOG.md`.

## Phase 1: Mechanical Pre-Scan (Zero-LLM)
Run from `<brain>`:
```bash
python -X utf8 _SYSTEM/scripts/route_lint.py
python -X utf8 _SYSTEM/skills/brain-cleanup/scripts/brain_scan.py [--scope <slug>] [--watch "<removed names>"]
```
For `--watch`, pass names of removed, renamed, or replaced projects/tools found in `DECISIONS_LOG.md` so leftovers surface immediately.

## Phase 2: Read-Only Audit
Split the vault into 2–4 balanced groups (or audit directly if small) using the audit brief in `references/briefs.md`:
- System & core: `_SYSTEM/`, `01_IDENTITY/`, `00_INBOX/`, `areas/`, `03_RESOURCES/`
- Active projects grouped by size

Skim long raw files (transcripts, CSVs, JSON dumps) rather than reading them line by line. External code repos are read-only during the audit.

## Phase 3: Report and Ask Approval
Present a concise report matching the user's language and style from `01_IDENTITY/PROFILE.md`:
- Group findings by area.
- Put **HIGH** findings first (clear contradictions, dead files, broken links, security/hygiene issues) — one line each: what is wrong and where.
- List open questions that only the user can answer.
- Ask what to clean: **all / a specific area / HIGH only**. Wait for explicit approval before editing or deleting.

## Phase 4: Apply Cleanup
After approval, apply the approved changes (in parallel by disjoint file ownership if using subagents, using the cleanup brief in `references/briefs.md`):
- **Dead material:** delete it (Git history is the archive).
- **Stale text:** update to match current truth from `DECISIONS_LOG.md`.
- **Duplicates:** keep one canonical home and replace duplicates with a one-line link.
- **NEEDS_ME:** tick `[x]` only on verified completed tasks, add date + proof, and move under `## Done`.
- **Unknowns:** never invent facts; remove or neutralize wrong claims and flag open questions.
- **Removing a whole project:** delete `02_PROJECTS/<slug>/`, `areas/<slug>.md`, and its row in `ROUTER.md`, then grep for stale references.

## Phase 5: Verify
- Re-run `python -X utf8 _SYSTEM/scripts/route_lint.py` and `brain_scan.py` to confirm zero broken links or orphan files.
- Summarize what was deleted, updated, or intentionally left untouched.
