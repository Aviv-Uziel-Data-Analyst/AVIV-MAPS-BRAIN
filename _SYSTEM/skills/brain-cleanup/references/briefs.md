# Subagent Briefs for `brain-cleanup`

Fill in the `{...}` placeholders. Keep each brief self-contained: a fresh subagent knows nothing about this conversation.

---

## Audit Brief (Phase 2 — Read-Only)

```text
READ-ONLY audit. Do not edit, create, or delete any file.

{BRAIN} is the user's personal knowledge vault (plain Markdown, Git-backed). Today is {DATE}.
Find CONTRADICTIONS and things that are CLEARLY NO LONGER RELEVANT.

Your scope (read fully): {FILE LIST / FOLDERS}, matching areas/<slug>.md routers, and rows in _SYSTEM/ROUTER.md.
Skim only (structure, size, whether referenced): {RAW MATERIAL: transcripts, CSVs, JSON dumps}.

Truth timeline: {BRAIN}/01_IDENTITY/DECISIONS_LOG.md (append-only; never flag it).
Key decisions for your area: {3-8 dated decisions}. Later decisions override older text.
Watch terms (removed/renamed): {WATCH TERMS}.
Pre-scan leads (verify before trusting): {LINES FROM brain_scan.py}.

Look for:
- Contradictions between files, or between older and newer decisions/statuses/tools.
- Clearly stale items: finished plans, past "tomorrow/next" notes, dead local paths, broken links, tasks already completed.
- Duplication: the same fact or workflow maintained in two places (rule: one home per fact).
- Hygiene: accidental `.env` or secret/key leaks in git-synced notes.

Report (under ~800 words): grouped by file; each item = file:line -> issue -> conflicting file:line (if any) -> suggested fix (delete / update / merge / pointer). Mark HIGH (clear contradiction or clearly dead) or LOW (judgment call). List facts only the user can confirm as open questions.
```

---

## Cleanup Brief (Phase 4 — Writes Files)

```text
You are the cleanup agent for {AREA}.
User approved: {WHAT WAS APPROVED + ANSWERS TO OPEN QUESTIONS}.
Findings to implement: {AUDIT FINDINGS FOR THIS AREA}.

Your files ONLY: {FOLDERS + areas/<slug>.md}. Do NOT edit _SYSTEM/*, ROUTER.md, 01_IDENTITY/*, 00_INBOX/*, NEEDS_ME.md, other projects, or external code repos (reading them to verify facts is fine).

Rules:
- Dead or superseded -> delete the file (Git history is the archive). Move any still-valid unique piece to its canonical home first.
- Stale text -> rewrite to current truth per DECISIONS_LOG.md.
- Duplicates -> keep one home, replace copies with a one-line link.
- Never invent facts. Remove/neutralize unverified claims and list them as open questions.
- Update areas/*.md so no link points to a deleted file. Report any references found outside your scope.
- Match the vault's language and style preferences from 01_IDENTITY/PROFILE.md.

Final report (under 300 words): files deleted; files rewritten (one line each); suggested ROUTER row updates; out-of-scope references to fix; remaining open questions.
```
