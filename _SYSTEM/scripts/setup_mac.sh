#!/usr/bin/env bash
# MyBrain 1-click setup & restore for macOS (and Linux). Safe to re-run any time.
# Usage:
#   Full setup (pointers + skills + optional 5-min macOS LaunchAgent sync):
#     bash "<BRAIN>/_SYSTEM/scripts/setup_mac.sh"
#   Dry run (report only, change nothing):
#     bash "<BRAIN>/_SYSTEM/scripts/setup_mac.sh" --check
#   Skip registering the 5-minute background sync LaunchAgent:
#     bash "<BRAIN>/_SYSTEM/scripts/setup_mac.sh" --no-sync-task
#   Replace existing non-MyBrain global instruction files (after migrating them into MyBrain; original snapshot is preserved):
#     bash "<BRAIN>/_SYSTEM/scripts/setup_mac.sh" --force
#   Restore your exact pre-MyBrain global instruction files & remove MyBrain wiring (keeps the MyBrain folder untouched):
#     bash "<BRAIN>/_SYSTEM/scripts/setup_mac.sh" --restore
set -euo pipefail

CHECK=0
NO_SYNC_TASK=0
FORCE=0
RESTORE=0
for arg in "$@"; do
  case "$arg" in
    --check) CHECK=1 ;;
    --no-sync-task) NO_SYNC_TASK=1 ;;
    --force) FORCE=1 ;;
    --restore) RESTORE=1 ;;
  esac
done

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
BRAIN="$(cd "$SCRIPT_DIR/../.." && pwd)"
SKILL_SRC="$BRAIN/_SYSTEM/skills"
ALERT_FILE="$BRAIN/_SYSTEM/ALERTS.md"
SYNC_SH="$SCRIPT_DIR/sync_brain.sh"
BACKUP_DIR="$HOME/.mybrain-backup/pre-mybrain"
MANIFEST="$BACKUP_DIR/manifest.txt"
PLIST="$HOME/Library/LaunchAgents/com.mybrain.autosync.plist"
CHANGES=0
ISSUES=0

save_pre_mybrain_snapshot() {
  [ -f "$MANIFEST" ] && return 0
  if [ "$CHECK" -eq 1 ]; then
    echo "  would change: save original pre-MyBrain snapshot in $BACKUP_DIR"
    CHANGES=$((CHANGES + 1))
    return 0
  fi
  mkdir -p "$BACKUP_DIR"
  {
    echo "# Saved before MyBrain setup on $(date '+%Y-%m-%d %H:%M:%S')"
    for PAIR in "gemini:gemini_GEMINI.md:$HOME/.gemini/GEMINI.md" \
                "claude:claude_CLAUDE.md:$HOME/.claude/CLAUDE.md" \
                "codex:codex_AGENTS.md:$HOME/.codex/AGENTS.md"; do
      KEY="${PAIR%%:*}"
      REST="${PAIR#*:}"
      BFILE="${REST%%:*}"
      TARGET="${REST#*:}"
      if [ -f "$TARGET" ]; then
        if grep -q "# Global Brain Pointer - MyBrain" "$TARGET" 2>/dev/null; then
          echo "$KEY=mybrain"
        else
          cp "$TARGET" "$BACKUP_DIR/$BFILE"
          echo "$KEY=existed"
        fi
      else
        echo "$KEY=absent"
      fi
    done
  } > "$MANIFEST"
  echo "  updated: saved original pre-MyBrain snapshot in $BACKUP_DIR"
  CHANGES=$((CHANGES + 1))
}

# --- RESTORE MODE: revert global pointers, skill links, and LaunchAgent to exact pre-MyBrain state ---
if [ "$RESTORE" -eq 1 ]; then
  echo "MyBrain RESTORE mode (reverts global AI wiring; leaves $BRAIN untouched)"
  if [ ! -f "$MANIFEST" ]; then
    echo "  note: no snapshot found at $MANIFEST; will only remove active MyBrain pointer files."
  fi

  for PAIR in "gemini:gemini_GEMINI.md:$HOME/.gemini/GEMINI.md" \
              "claude:claude_CLAUDE.md:$HOME/.claude/CLAUDE.md" \
              "codex:codex_AGENTS.md:$HOME/.codex/AGENTS.md"; do
    KEY="${PAIR%%:*}"
    REST="${PAIR#*:}"
    BFILE="${REST%%:*}"
    TARGET="${REST#*:}"
    PREV=""
    if [ -f "$MANIFEST" ]; then
      PREV="$(grep "^${KEY}=" "$MANIFEST" 2>/dev/null | head -n 1 | cut -d= -f2 || true)"
    fi
    if [ "$PREV" = "existed" ] && [ -f "$BACKUP_DIR/$BFILE" ]; then
      if [ "$CHECK" -eq 1 ]; then
        echo "  would restore: $TARGET from $BACKUP_DIR/$BFILE"
      else
        mkdir -p "$(dirname "$TARGET")"
        cp "$BACKUP_DIR/$BFILE" "$TARGET"
        echo "  restored: $TARGET from $BACKUP_DIR/$BFILE"
      fi
      CHANGES=$((CHANGES + 1))
    elif [ -f "$TARGET" ]; then
      if grep -q "# Global Brain Pointer - MyBrain" "$TARGET" 2>/dev/null; then
        if [ "$CHECK" -eq 1 ]; then
          echo "  would remove: MyBrain pointer $TARGET"
        else
          rm -f "$TARGET"
          echo "  removed: MyBrain pointer $TARGET"
        fi
        CHANGES=$((CHANGES + 1))
      else
        echo "  kept: $TARGET (does not contain a MyBrain pointer)"
      fi
    else
      echo "  ok: $TARGET already absent"
    fi
  done

  if [ -d "$SKILL_SRC" ]; then
    for SKILL_DIR in "$SKILL_SRC"/*/; do
      [ -d "$SKILL_DIR" ] || continue
      SKILL_NAME="$(basename "$SKILL_DIR")"
      SKILL_TARGET="${SKILL_DIR%/}"
      for USER_SKILLS in "$HOME/.claude/skills" "$HOME/.agents/skills"; do
        LINK="$USER_SKILLS/$SKILL_NAME"
        if [ -L "$LINK" ] && [ "$(readlink "$LINK")" = "$SKILL_TARGET" ]; then
          if [ "$CHECK" -eq 1 ]; then
            echo "  would unlink: $LINK"
          else
            rm -f "$LINK"
            echo "  unlinked: $LINK"
          fi
          CHANGES=$((CHANGES + 1))
        fi
      done
    done
  fi

  if [ -f "$PLIST" ]; then
    if [ "$CHECK" -eq 1 ]; then
      echo "  would remove: LaunchAgent $PLIST"
    else
      launchctl unload "$PLIST" >/dev/null 2>&1 || true
      rm -f "$PLIST"
      echo "  removed: LaunchAgent $PLIST"
    fi
    CHANGES=$((CHANGES + 1))
  fi

  echo "RESTORE DONE: $CHANGES change(s), $ISSUES issue(s). Your notes in $BRAIN were NOT deleted."
  exit 0
fi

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

save_pre_mybrain_snapshot

for TARGET in "$HOME/.gemini/GEMINI.md" "$HOME/.claude/CLAUDE.md" "$HOME/.codex/AGENTS.md"; do
  if [ -f "$TARGET" ] && [ "$(cat "$TARGET")" = "$GLOBAL_POINTER" ]; then
    echo "  ok: $TARGET"
    continue
  fi
  if [ -f "$TARGET" ] && [ -s "$TARGET" ] && ! grep -q "# Global Brain Pointer - MyBrain" "$TARGET"; then
    if [ "$FORCE" -eq 0 ]; then
      echo "  ! SKIPPED $TARGET - existing custom instructions detected! Original snapshot saved in $BACKUP_DIR."
      echo "    Migrate them into MyBrain first (style/preferences -> 01_IDENTITY/PROFILE.md, global agent rules -> _SYSTEM/PROTOCOL.md, project rules -> 02_PROJECTS/<slug>/MEMORY.md), then re-run with --force (you can always revert later with --restore)."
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
  echo "  updated: $TARGET (original preserved in $BACKUP_DIR)"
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
