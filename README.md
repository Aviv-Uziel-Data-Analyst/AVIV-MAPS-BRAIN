# MyBrain — AI-Guided Personal Second Brain Template

> ## 🤖 INSTRUCTIONS FOR ANY AI AGENT / CHAT READING THIS REPO (READ FIRST!)
>
> **STOP AND READ THIS:** The user connected you to this repository (`AVIV-MAPS-BRAIN`) so **you** can guide them completely inside this chat. **They should NEVER need to open, read, or browse files in this repository themselves.**
>
> ### STEP 0 — ENVIRONMENT PREFLIGHT GATE (MANDATORY BEFORE ANYTHING ELSE!)
> Check your own capabilities right now before promising to install or set up anything:
> - **Gate A — Do you have local file + terminal access on the user's computer?**
>   - **If NO** (you are a web/mobile chat like ChatGPT Web, Claude Web, Gemini Web, or a read-only sandbox with no access to the user's disk):
>     - **Tell the user immediately and clearly** (in their language) that this chat has no access to their computer's files, so you cannot install or wire the brain automatically from here.
>     - Give them the **exact 2-minute switch guide**: open a local AI coding tool (**Antigravity Desktop**, **Claude Code**, **OpenAI Codex**, or **Cursor**), start a new chat there, paste this repo URL (`https://github.com/Aviv-Uziel-Data-Analyst/AVIV-MAPS-BRAIN`), and say *"connect to this repo and guide me to set up my brain"*.
>     - Also offer a **manual fallback** if they prefer to stay in this chat: explain the system, interview them, generate their `PROFILE.md` and starter `MEMORY.md`, and give them the exact 3 copy-paste commands for Windows 10/11 or macOS.
>   - **If YES** (Antigravity, Claude Code, Codex, Cursor, or any local agent with disk + shell tools):
>     - Read **`_SYSTEM/ONBOARDING.md`** immediately and run its **Phase 0 Preflight Check** (OS detection: Windows 10 / Windows 11 / macOS, verify `git` and real `python`/`python3`, verify safe non-OneDrive / non-iCloud / ASCII folder path, and **inspect existing global agent instruction files `~/.claude/CLAUDE.md`, `~/.gemini/GEMINI.md`, `~/.codex/AGENTS.md`**) before creating or editing any files.
>     - **CRITICAL REFACTOR WARNING & 1-CLICK ROLLBACK:** Warn the user upfront (in your very first reply!) that this system **refactors the global instruction files** of their AI tools (`CLAUDE.md`, `GEMINI.md`, `AGENTS.md`) into a thin pointer to `MyBrain`, which **will replace existing rules stored there**. If any of those files already contains custom instructions, stop and offer to **migrate them cleanly into `MyBrain` first** (personal style/preferences -> `01_IDENTITY/PROFILE.md`, global agent/coding rules -> `_SYSTEM/PROTOCOL.md` Section 6, project/role rules -> `02_PROJECTS/<slug>/MEMORY.md` or `_SYSTEM/ROLES/`). The setup scripts automatically save an immutable pre-MyBrain snapshot in `~/.mybrain-backup/pre-mybrain/`, refuse to overwrite non-MyBrain instruction files unless `-Force` / `--force` is passed after migration, and support **1-click full rollback** anytime via `-Restore` (Windows) or `--restore` (Mac/Linux).
>     - If anything is missing (e.g., `git`, `python`, permissions, wrong folder), stop and give the user the exact 1-step fix for their OS (Windows 10/11 or Mac) before continuing.
>
> ### CORE RULES FOR THE ONBOARDING CHAT
> 1. **Never tell the user to go read docs in the repo.** Explain everything simply in chat, in the user's language (Hebrew or English).
> 2. **Assume the user may make beginner mistakes** (e.g., wrong folder, OneDrive/iCloud path, Public instead of Private GitHub repo, missing Git/Python, Windows Store fake `python.exe`, PowerShell ExecutionPolicy, pushing to the public template repo). Follow the recovery playbook in `_SYSTEM/ONBOARDING.md` whenever any issue appears.
> 3. **Cross-platform support:** Use `_SYSTEM/scripts/setup_new_machine.ps1` (via `powershell.exe -ExecutionPolicy Bypass -File ...`) on **Windows 10 & Windows 11**, and `bash _SYSTEM/scripts/setup_mac.sh` on **macOS / Linux**.
> 4. **Security invariant:** Always detach the public template remote (`git remote remove origin`) after cloning, ensure the user's own GitHub repo is **Private**, and never store API keys, tokens, passwords, or `.env` files inside the brain.

---

## 👋 הגעת לכאן במקרה? לא צריך לקרוא שום קובץ בריפו!

1. פתח צ'אט חדש בכלי AI מקומי (**Antigravity / Claude Code / Codex / Cursor** — עובד ב־Windows 10, Windows 11 ו־Mac).
2. הדבק את קישור הריפו הזה וכתוב לו:
   ```text
   תתחבר לריפו הזה ותדריך אותי בצ'אט איך המערכת עובדת ואיך להקים אותה אצלי מאפס.
   ```
3. ה־AI יבדוק קודם שאתה בסביבת עבודה מתאימה (ואם חסר משהו כמו Git או Python — יסביר בדיוק איך להתקין), יסביר לך הכול בעברית פשוטה, יקים ויחבר הכול אצלך על המחשב, וילמד אותך איך להמשיך מהיום השני ואילך.
