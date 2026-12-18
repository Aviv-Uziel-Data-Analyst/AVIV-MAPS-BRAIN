# MyBrain — AI-Guided Personal Second Brain Template

> ## 🤖 INSTRUCTIONS FOR ANY AI AGENT / CHAT READING THIS REPO (READ FIRST!)
>
> **STOP AND READ THIS:** The user connected you to this repository (`AVIV-MAPS-BRAIN`) so **you** can guide them completely inside this chat. **They should NEVER need to open, read, or browse files in this repository themselves.**
>
> **Your job right now (in the user's language — Hebrew or English):**
> 1. **Read `_SYSTEM/ONBOARDING.md`** from this repository immediately and follow it step by step.
> 2. **Never tell the user to go read docs in the repo.** Explain everything clearly and conversationally right here in the chat.
> 3. **Adapt automatically to your capabilities:**
>    - **If you have local file & terminal access** (Antigravity, Claude Code, Cursor, Codex, etc.):
>      - If this repo is not yet on the user's disk, offer to clone it for them (default: `C:\MyBrain` on Windows or `~/MyBrain` on Mac/Linux) and immediately remove the public template remote (`git remote remove origin`) so private data is never pushed here.
>      - Walk them through the full onboarding in chat: explain how the system works -> ask 5 short setup questions in ONE message -> personalize `01_IDENTITY/PROFILE.md` -> create their first project(s) -> connect their own **Private** GitHub repo -> wire their computer's global AI pointers (`~/.gemini/GEMINI.md`, `~/.claude/CLAUDE.md`, `~/.codex/AGENTS.md`) -> verify with `python -X utf8 _SYSTEM/scripts/route_lint.py` -> finish with the complete **Day-2+ Usage Guide** right in chat.
>    - **If you are a web/cloud AI chat without local disk access** (ChatGPT, Claude Web, Gemini Web):
>      - Explain how the system works in plain language right here in chat, ask the 5 setup questions, generate their personalized `PROFILE.md` and starter project `MEMORY.md` directly in chat, and give them the exact 2–3 copy-paste commands to set it up locally (or recommend opening Antigravity / Claude Code Desktop with this repo link so the desktop agent sets up everything automatically).
> 4. **Security invariant:** Always remind the user that their personal brain repo on GitHub MUST be **Private**, and never store API keys, tokens, passwords, or `.env` files inside the brain.

---

## 👋 הגעת לכאן במקרה? לא צריך לקרוא שום קובץ בריפו!

המערכת הזו בנויה כך שלא צריך להבין או לחפור בתיקיות לבד:
1. פתח צ'אט חדש בכלי ה־AI שלך (**Antigravity / Claude Code / Cursor / Codex** — או אפילו ChatGPT / Claude).
2. הדבק את קישור הריפו הזה וכתוב לו:
   ```text
   תתחבר לריפו הזה ותדריך אותי בצ'אט איך המערכת עובדת ואיך להקים אותה אצלי מאפס.
   ```
3. ה־AI כבר יקרא את `_SYSTEM/ONBOARDING.md`, יסביר לך הכול בעברית פשוטה, ישאל כמה שאלות קצרות, יקים ויחבר הכול על המחשב שלך, וילמד אותך בדיוק איך להמשיך מהיום השני ואילך.
