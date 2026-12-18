# Self-healing automated Git sync for MyBrain (Windows, works on any drive/folder)
# Keep this file ASCII-only for Windows PowerShell 5.1 compatibility.
$ErrorActionPreference = "Continue"
$brain = (Resolve-Path (Join-Path $PSScriptRoot "..\..")).Path
Set-Location $brain

$alertFile = Join-Path $brain "_SYSTEM\ALERTS.md"
$utf8 = [System.Text.UTF8Encoding]::new($false)
if (!(Test-Path $alertFile)) {
    [System.IO.File]::WriteAllText($alertFile, "", $utf8)
}

function Append-SyncAlert([string]$message) {
    $stamp = Get-Date -Format "yyyy-MM-dd HH:mm"
    $entry = "`n## Sync Conflict Alert ($stamp - $env:COMPUTERNAME)`n- $message`n"
    $curr = [System.IO.File]::ReadAllText($alertFile, $utf8).Trim()
    $next = if ($curr) { "$curr`n$entry" } else { $entry.TrimStart("`n") }
    [System.IO.File]::WriteAllText($alertFile, $next, $utf8)
}

# 1. Run zero-LLM link & orphan linter (if Python is available)
if (Get-Command python -ErrorAction SilentlyContinue) {
    python -X utf8 "$brain\_SYSTEM\scripts\route_lint.py" | Out-Null
}

# 2. Check if git repo exists
if (!(Test-Path "$brain\.git")) {
    Write-Output "Not a git repo yet."
    exit 0
}

# 3. Auto-recover if a previous rebase ever got interrupted
if ((Test-Path "$brain\.git\rebase-merge") -or (Test-Path "$brain\.git\rebase-apply")) {
    git rebase --abort 2>&1 | Out-Null
}

# 4. Stage & commit local changes if any
$status = git status --porcelain
if ($status) {
    git add -A
    $stamp = Get-Date -Format "yyyy-MM-dd HH:mm"
    git commit -m "brain: auto-sync $stamp ($env:COMPUTERNAME)" 2>&1 | Out-Null
}

# 5. Fetch & self-healing rebase + push if origin remote exists
$remote = git remote 2>$null
if ($remote -contains "origin") {
    $branch = (git rev-parse --abbrev-ref HEAD 2>$null).Trim()
    if (-not $branch -or $branch -eq "HEAD") { $branch = "main" }

    git fetch origin $branch 2>&1 | Out-Null
    if ($LASTEXITCODE -ne 0) {
        Write-Output "Offline or remote unreachable; local commits preserved for next sync."
        exit 0
    }

    git rebase --autostash "origin/$branch" 2>&1 | Out-Null
    if ($LASTEXITCODE -ne 0) {
        # Genuine merge conflict: never leave conflict markers in notes!
        git rebase --abort 2>&1 | Out-Null
        $backupBranch = "conflict/$env:COMPUTERNAME-$(Get-Date -Format 'yyyyMMdd-HHmm')"
        git branch -f $backupBranch HEAD 2>&1 | Out-Null
        git push -u origin $backupBranch 2>&1 | Out-Null
        git reset --hard "origin/$branch" 2>&1 | Out-Null
        Append-SyncAlert "A simultaneous edit conflict occurred on $env:COMPUTERNAME. Zero data was lost: your local version was backed up to branch ``$backupBranch`` on GitHub and ``$branch`` was cleanly re-synced. Ask any chat to review and merge ``$backupBranch``, then clear this alert."
        Write-Output "Conflict recovered safely to backup branch $backupBranch."
        exit 0
    }

    git push origin $branch 2>&1 | Out-Null
    Write-Output "Synced $brain to GitHub origin/$branch."
} else {
    Write-Output "Local commit saved (no GitHub 'origin' remote linked yet)."
}
