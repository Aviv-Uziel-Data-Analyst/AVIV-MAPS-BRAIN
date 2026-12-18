# MyBrain — Master Router (2-Hop Map)

> Every session (Antigravity, Claude Code, Codex, Cursor, ChatGPT): read ONLY the relevant area router below before loading project files. Never load unrelated areas into context.

## Who
User profile & working preferences: [PROFILE.md](../01_IDENTITY/PROFILE.md).

## Areas (Hop 1 -> Hop 2)
| Area | Status | Scope | Router |
| :--- | :--- | :--- | :--- |
| `personal` | Always-On | Identity, goals, preferences, decisions log, raw ideas (`00_INBOX/IDEAS.md`) | [areas/personal.md](../areas/personal.md) |
| `mybrain` | System | Meta-system: architecture blueprint, onboarding guide, lint/sync/setup scripts, cross-tool wiring | [areas/mybrain.md](../areas/mybrain.md) |
| `example-project` | Template | Example project showing how a project folder and memory file are structured (replace during onboarding) | [areas/example-project.md](../areas/example-project.md) |
| `resources` | Reference | Cross-project research, guides, transcripts, and reusable references | [areas/resources.md](../areas/resources.md) |

## Roles (Hats — Single Source of Truth, Zero Duplication)
- **Global / Cross-Project Hats (`_SYSTEM/ROLES/`):** see [ROLES/README.md](ROLES/README.md) to add reusable specialist personas (e.g., Business Advisor, Code Reviewer, Copywriter).
- **Project-Specific Hats:** keep inside `02_PROJECTS/<slug>/roles/` (never duplicate them here).

## Rules
All agent rules live only in [PROTOCOL.md](PROTOCOL.md). Read it at the start of every session; never add rules here.

## Pointers
- First-time guided setup: [ONBOARDING.md](ONBOARDING.md)
- Architecture & design rationale (read when evolving `MyBrain` itself): [ARCHITECTURE.md](ARCHITECTURE.md)
- Personal action queue: [NEEDS_ME.md](NEEDS_ME.md)
- Maintenance scripts (zero-LLM): `route_lint.py` (link check) · `sync_brain.ps1` (safe GitHub sync, Windows) · `setup_new_machine.ps1` (1-click setup, Windows)
- Full brain audit & cleanup skill: `brain-cleanup` in `_SYSTEM/skills/brain-cleanup/`
