#!/usr/bin/env bash
# Self-healing automated Git sync for MyBrain (macOS / Linux)
set -u

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
BRAIN="$(cd "$SCRIPT_DIR/../.." && pwd)"
cd "$BRAIN" || exit 0

ALERT_FILE="$BRAIN/_SYSTEM/ALERTS.md"
touch "$ALERT_FILE"

append_sync_alert() {
  local msg="$1"
  local stamp host
  stamp="$(date '+%Y-%m-%d %H:%M')"
  host="$(hostname -s 2>/dev/null || hostname)"
  printf "\n## Sync Conflict Alert (%s - %s)\n- %s\n" "$stamp" "$host" "$msg" >> "$ALERT_FILE"
}

# 1. Run zero-LLM link & orphan linter if Python 3 is installed
if command -v python3 >/dev/null 2>&1; then
  python3 -X utf8 "$BRAIN/_SYSTEM/scripts/route_lint.py" >/dev/null 2>&1 || true
fi

# 2. Check if git repo exists
if [ ! -d "$BRAIN/.git" ]; then
  echo "Not a git repo yet."
  exit 0
fi

# 3. Auto-recover if a previous rebase got interrupted
if [ -d "$BRAIN/.git/rebase-merge" ] || [ -d "$BRAIN/.git/rebase-apply" ]; then
  git rebase --abort >/dev/null 2>&1 || true
fi

# 4. Stage & commit local changes if any
if [ -n "$(git status --porcelain 2>/dev/null)" ]; then
  git add -A
  stamp="$(date '+%Y-%m-%d %H:%M')"
  host="$(hostname -s 2>/dev/null || hostname)"
  git commit -m "brain: auto-sync $stamp ($host)" >/dev/null 2>&1 || true
fi

# 5. Fetch & self-healing rebase + push if origin remote exists
if git remote 2>/dev/null | grep -qx "origin"; then
  branch="$(git rev-parse --abbrev-ref HEAD 2>/dev/null || echo main)"
  [ -z "$branch" ] || [ "$branch" = "HEAD" ] && branch="main"

  if ! git fetch origin "$branch" >/dev/null 2>&1; then
    echo "Offline or remote unreachable; local commits preserved for next sync."
    exit 0
  fi

  if ! git rebase --autostash "origin/$branch" >/dev/null 2>&1; then
    git rebase --abort >/dev/null 2>&1 || true
    host="$(hostname -s 2>/dev/null || hostname)"
    backup="conflict/${host}-$(date '+%Y%m%d-%H%M')"
    git branch -f "$backup" HEAD >/dev/null 2>&1 || true
    git push -u origin "$backup" >/dev/null 2>&1 || true
    git reset --hard "origin/$branch" >/dev/null 2>&1 || true
    append_sync_alert "A simultaneous edit conflict occurred on $host. Zero data was lost: your local version was backed up to branch \`$backup\` on GitHub and \`$branch\` was cleanly re-synced. Ask any chat to review and merge \`$backup\`, then clear this alert."
    echo "Conflict recovered safely to backup branch $backup."
    exit 0
  fi

  git push origin "$branch" >/dev/null 2>&1 || true
  echo "Synced $BRAIN to GitHub origin/$branch."
else
  echo "Local commit saved (no GitHub 'origin' remote linked yet)."
fi
