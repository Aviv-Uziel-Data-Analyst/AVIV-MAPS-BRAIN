# MyBrain — Operating Protocol (Single Source of Truth for All Agent Rules)

> Every agent rule lives **only here**. `CLAUDE.md`, `GEMINI.md`, `AGENTS.md` (both global and vault-root), and `ROUTER.md` only point here. To add or change a system rule, edit this file and nothing else.

## 0. First-Run Onboarding Check
- If `01_IDENTITY/PROFILE.md` still contains `STATUS: NOT_INITIALIZED`, run `_SYSTEM/ONBOARDING.md` before doing regular work.

## 1. How Every New Chat Starts (2-Hop Selective Loading)
1. Read `_SYSTEM/ROUTER.md`, this file (`_SYSTEM/PROTOCOL.md`), `01_IDENTITY/PROFILE.md`, and `_SYSTEM/ALERTS.md` in parallel. If `_SYSTEM/ALERTS.md` is non-empty, surface the alert at the top of your reply before doing anything else.
   - Exception: an isolated code-only bugfix in a workspace that has its own standalone rules.
2. Identify the **ONE** area relevant to the request and read `areas/<area>.md`, then read only the specific target files it points to. **Never load unrelated projects** into context.
3. If the task matches a role hat listed in `ROUTER.md`, follow its single canonical file.

## 2. Auto-Save Discipline (Without Being Asked)
- **End-of-turn memory check (every turn):** Before finishing every turn, decide whether the brain needs to change because of what you did or learned. If yes, add, update, or delete in the single canonical file without asking. If not, write nothing (never save small talk or trivial chatter).
  - **Add** what is new, **update** what changed, **delete** what is now wrong or obsolete (Git keeps the history). When deleting a file, also remove its links from `areas/<slug>.md` and `ROUTER.md`.
  - **Append-only logs** (`01_IDENTITY/DECISIONS_LOG.md`): never rewrite or delete past entries. If a decision changes, append a new dated line; the old line stays as history.
- **Where to save (1 home per fact):**
  1. **Strategic decision / pivot:** append 1 dated line to `01_IDENTITY/DECISIONS_LOG.md`.
  2. **Personal preference / communication rule:** update `01_IDENTITY/PROFILE.md` in place.
  3. **Project status / link / milestone / finding:** update `02_PROJECTS/<slug>/MEMORY.md`.
  4. **New research / doc / spec:** save inside `02_PROJECTS/<slug>/` (or `03_RESOURCES/<topic>/`) and add 1 link line in `areas/<slug>.md`.
  5. **Action waiting for the user personally:** append under `## Proposed by Agents` in `_SYSTEM/NEEDS_ME.md`.
  6. **Rule for all agents:** update this file (`_SYSTEM/PROTOCOL.md`).
- **One home per fact:** never duplicate facts, rules, or role definitions across files; update the single canonical note and link to it.
- **Every chat is disposable; `MyBrain` is permanent.**

## 3. Verified Closure & External Safety
- When you have **verified** a task in `_SYSTEM/NEEDS_ME.md` is done (clear evidence in files, git, or user confirmation), tick `[x]`, add the date + one-line proof, and move it under `## Done`. If unsure, leave it open.
- **NEVER** send messages, publish content, spend money/credits, or delete external resources without the user's explicit approval.

## 4. Auto-Onboarding Any New Project
Whenever the user mentions or starts a new project not yet in `_SYSTEM/ROUTER.md`:
1. Create `02_PROJECTS/<slug>/MEMORY.md` with: Goal, Code Path / Repo URL, Current State, Rules, Key Links.
2. Create `areas/<slug>.md` pointing to `MEMORY.md` and any related docs.
3. Add 1 row to `_SYSTEM/ROUTER.md`.
4. Run `python -X utf8 _SYSTEM/scripts/route_lint.py` to verify zero broken links.

## 5. Safe Git Sync & Security Hygiene
- Before pushing or syncing across machines, always use:
  `git pull --rebase --autostash origin main`
- **Hard security rule:** Never commit API keys, tokens, passwords, `.env` files, `keys.json`, or sensitive credentials into `MyBrain`.
- **Keep your personal brain repository Private** on GitHub.

## 6. Custom User Rules (Migrated Global Agent Rules)
- Global cross-project rules migrated from existing `~/.claude/CLAUDE.md`, `~/.gemini/GEMINI.md`, or `~/.codex/AGENTS.md` files (e.g., global coding standards, testing rules, tool conventions) live here.
- Personal identity, tone, language, and reply-style preferences live in `01_IDENTITY/PROFILE.md` instead.

