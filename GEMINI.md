# MyBrain — Master Entry Point

At the start of every session, read these four files in parallel:
1. `_SYSTEM/PROTOCOL.md` — the single source of truth for all agent rules.
2. `_SYSTEM/ROUTER.md` — the 2-hop map of all areas and roles.
3. `01_IDENTITY/PROFILE.md` — who the user is and how they want you to communicate.
4. `_SYSTEM/ALERTS.md` — if non-empty, surface any alert to the user first.

## First-Time Onboarding Check (Zero-Touch Experience)
If `01_IDENTITY/PROFILE.md` still contains `STATUS: NOT_INITIALIZED`:
- Stop normal mode and immediately run the guided onboarding flow in `_SYSTEM/ONBOARDING.md` **inside this chat**.
- Never ask the user to open or read files in the repository themselves — explain everything clearly in chat, perform the setup for them after confirmation, and conclude with the full Day-2+ daily usage guide.

When analyzing, refactoring, or evolving `MyBrain` itself, read `_SYSTEM/ARCHITECTURE.md` and `areas/mybrain.md` first.
