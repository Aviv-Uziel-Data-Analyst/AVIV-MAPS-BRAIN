#!/usr/bin/env bash
# MyBrain 1-click setup for macOS (and Linux). Safe to re-run any time.
# Usage:
#   Full setup (pointers + skills + optional 5-min macOS LaunchAgent sync):
#     bash "<BRAIN>/_SYSTEM/scripts/setup_mac.sh"
#   Dry run (report only, change nothing):
#     bash "<BRAIN>/_SYSTEM/scripts/setup_mac.sh" --check
#   Skip registering the 5-minute background sync LaunchAgent:
#     bash "<BRAIN>/_SYSTEM/scripts/setup_mac.sh" --no-sync-task
#   Replace existing non-MyBrain global instruction files (after migrating them into MyBrain; backup is still created):
#     bash "<BRAIN>/_SYSTEM/scripts/setup_mac.sh" --force
set -euo pipefail

CHECK=0
NO_SYNC_TASK=0
FORCE=0
for arg in "$@"; do
  case "$arg" in
    --check) CHECK=1 ;;
    --no-sync-task) NO_SYNC_TASK=1 ;;
    --force) FORCE=1 ;;
  esac
done

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
BRAIN="$(cd "$SCRIPT_DIR/../.." && pwd)"
SKILL_SRC="$BRAIN/_SYSTEM/skills"
ALERT_FILE="$BRAIN/_SYSTEM/ALERTS.md"
SYNC_SH="$SCRIPT_DIR/sync_brain.sh"
CHANGES=0
ISSUES=0

echo "MyBrain setup at: $BRAIN"

# 0. Environment & path hygiene checks
case "$BRAIN" in
  *"/iCloud"*|*"/Mobile Documents/"*|*"/OneDrive"*|*"/Dropbox"*|*"/Google Drive"*|*"/Downloads"*)
    echo "  ! WARNING: Your brain folder is inside a cloud-synced or Downloads folder ($BRAIN)."
    echo "    Cloud sync folders can conflict with Git. Recommended path: $HOME/MyBrain"
    ;;
esac

if ! command -v git >/dev/null 2>&1; then
  echo "  ! Git is missing. Install on macOS with: xcode-select --install"
  ISSUES=$((ISSUES + 1))
else
  echo "  ok: git ($(git --version))"
fi

if ! command -v python3 >/dev/null 2>&1; then
  echo "  ! Python 3 is missing (needed for route_lint.py). Install via: xcode-select --install or brew install python"
  ISSUES=$((ISSUES + 1))
else
  echo "  ok: python3 ($(python3 --version))"
fi

# 1. Global pointer files for Antigravity (~/.gemini/GEMINI.md), Claude Code (~/.claude/CLAUDE.md), and Codex (~/.codex/AGENTS.md)
echo "Checking global AI agent pointers..."
GLOBAL_POINTER="# Global Brain Pointer - MyBrain

My single, model-agnostic local knowledge vault lives at $BRAIN.

At the start of every session, read these four files in parallel:
- $BRAIN/_SYSTEM/PROTOCOL.md - the ONLY source of rules for all agents. Follow all of it, every turn.
- $BRAIN/_SYSTEM/ROUTER.md - map of areas and roles.
- $BRAIN/01_IDENTITY/PROFILE.md - who I am and how I like to work.
- $BRAIN/_SYSTEM/ALERTS.md - if non-empty, show the alert first.

If $BRAIN/01_IDENTITY/PROFILE.md still contains STATUS: NOT_INITIALIZED, run $BRAIN/_SYSTEM/ONBOARDING.md first.
The only exception is an isolated code-only bugfix in a workspace with its own standalone rules.
If the conversation was compacted and PROTOCOL.md is no longer in context, read it again.
Never add rules to this file. Rules are added only in PROTOCOL.md."

for TARGET in "$HOME/.gemini/GEMINI.md" "$HOME/.claude/CLAUDE.md" "$HOME/.codex/AGENTS.md"; do
  if [ -f "$TARGET" ] && [ "$(cat "$TARGET")" = "$GLOBAL_POINTER" ]; then
    echo "  ok: $TARGET"
    continue
  fi
  if [ -f "$TARGET" ] && [ -s "$TARGET" ] && ! grep -q "# Global Brain Pointer - MyBrain" "$TARGET"; then
    if [ "$FORCE" -eq 0 ]; then
      echo "  ! SKIPPED $TARGET - existing custom instructions detected!"
      echo "    Migrate them into MyBrain first (style/preferences -> 01_IDENTITY/PROFILE.md, global agent rules -> _SYSTEM/PROTOCOL.md, project rules -> 02_PROJECTS/<slug>/MEMORY.md), then re-run with --force (a backup will still be saved)."
      ISSUES=$((ISSUES + 1))
      continue
    fi
  fi
  if [ "$CHECK" -eq 1 ]; then
    echo "  would change: write global pointer $TARGET"
    CHANGES=$((CHANGES + 1))
    continue
  fi
  mkdir -p "$(dirname "$TARGET")"
  if [ -f "$TARGET" ]; then
    cp "$TARGET" "${TARGET}.backup-$(date '+%Y%m%d-%H%M%S')"
  fi
  printf "%s\n" "$GLOBAL_POINTER" > "$TARGET"
  echo "  updated: $TARGET"
  CHANGES=$((CHANGES + 1))
done

# 2. Link brain-owned skills into ~/.claude/skills and ~/.agents/skills
echo "Checking brain skills..."
if [ -d "$SKILL_SRC" ]; then
  for SKILL_DIR in "$SKILL_SRC"/*/; do
    [ -d "$SKILL_DIR" ] || continue
    SKILL_NAME="$(basename "$SKILL_DIR")"
    SKILL_TARGET="${SKILL_DIR%/}"
    for USER_SKILLS in "$HOME/.claude/skills" "$HOME/.agents/skills"; do
      LINK="$USER_SKILLS/$SKILL_NAME"
      if [ -L "$LINK" ] && [ "$(readlink "$LINK")" = "$SKILL_TARGET" ]; then
        echo "  ok: skill $SKILL_NAME in $USER_SKILLS"
        continue
      fi
      if [ -e "$LINK" ] && [ ! -L "$LINK" ]; then
        echo "  ! skill '$SKILL_NAME' already exists as a real folder in $USER_SKILLS; left untouched"
        ISSUES=$((ISSUES + 1))
        continue
      fi
      if [ "$CHECK" -eq 1 ]; then
        echo "  would change: link skill $SKILL_NAME into $USER_SKILLS"
        CHANGES=$((CHANGES + 1))
        continue
      fi
      mkdir -p "$USER_SKILLS"
      ln -sfn "$SKILL_TARGET" "$LINK"
      echo "  updated: linked skill $SKILL_NAME into $USER_SKILLS"
      CHANGES=$((CHANGES + 1))
    done
  done
fi

# 3. Ensure local ALERTS.md exists & sync script is executable
if [ ! -f "$ALERT_FILE" ]; then
  if [ "$CHECK" -eq 1 ]; then
    echo "  would change: create $ALERT_FILE"
  else
    : > "$ALERT_FILE"
    echo "  updated: created $ALERT_FILE"
  fi
  CHANGES=$((CHANGES + 1))
fi

if [ "$CHECK" -eq 0 ] && [ -f "$SYNC_SH" ]; then
  chmod +x "$SYNC_SH" "$SCRIPT_DIR/setup_mac.sh" 2>/dev/null || true
fi

# 4. Optional: Silent 5-minute Git auto-sync via macOS LaunchAgent
if [ "$NO_SYNC_TASK" -eq 0 ] && [ "$(uname -s)" = "Darwin" ]; then
  echo "Checking macOS 5-minute LaunchAgent sync..."
  PLIST="$HOME/Library/LaunchAgents/com.mybrain.autosync.plist"
  PLIST_CONTENT="<?xml version=\"1.0\" encoding=\"UTF-8\"?>
<!DOCTYPE plist PUBLIC \"-//Apple//DTD PLIST 1.0//EN\" \"http://www.apple.com/DTDs/PropertyList-1.0.dtd\">
<plist version=\"1.0\">
<dict>
  <key>Label</key>
  <string>com.mybrain.autosync</string>
  <key>ProgramArguments</key>
  <array>
    <string>/bin/bash</string>
    <string>$SYNC_SH</string>
  </array>
  <key>StartInterval</key>
  <integer>300</integer>
  <key>RunAtLoad</key>
  <true/>
  <key>StandardOutPath</key>
  <string>/tmp/mybrain-sync.log</string>
  <key>StandardErrorPath</key>
  <string>/tmp/mybrain-sync.err</string>
</dict>
</plist>"
  if [ -f "$PLIST" ] && [ "$(cat "$PLIST")" = "$PLIST_CONTENT" ]; then
    echo "  ok: macOS LaunchAgent com.mybrain.autosync"
  elif [ "$CHECK" -eq 1 ]; then
    echo "  would change: install LaunchAgent $PLIST"
    CHANGES=$((CHANGES + 1))
  else
    mkdir -p "$HOME/Library/LaunchAgents"
    printf "%s\n" "$PLIST_CONTENT" > "$PLIST"
    launchctl unload "$PLIST" >/dev/null 2>&1 || true
    launchctl load "$PLIST" >/dev/null 2>&1 || true
    echo "  updated: installed LaunchAgent com.mybrain.autosync (every 5 minutes)"
    CHANGES=$((CHANGES + 1))
  fi
fi

# 5. Run route_lint.py if Python 3 is installed
if command -v python3 >/dev/null 2>&1; then
  echo "Running route_lint.py..."
  python3 -X utf8 "$SCRIPT_DIR/route_lint.py"
fi

echo "DONE: $CHANGES change(s), $ISSUES issue(s)."
