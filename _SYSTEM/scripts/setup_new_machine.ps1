# MyBrain 1-click setup for Windows (safe to re-run any time).
# Usage:
#   Full setup (pointers + skill link + silent 5-min Git sync):
#     powershell -ExecutionPolicy Bypass -File <BRAIN>\_SYSTEM\scripts\setup_new_machine.ps1
#   Report only (dry run, changes nothing):
#     powershell -ExecutionPolicy Bypass -File <BRAIN>\_SYSTEM\scripts\setup_new_machine.ps1 -Check
#   Skip registering the 5-minute sync scheduled task:
#     powershell -ExecutionPolicy Bypass -File <BRAIN>\_SYSTEM\scripts\setup_new_machine.ps1 -NoSyncTask
# Keep this file ASCII-only for Windows PowerShell 5.1 compatibility.
param([switch]$Check, [switch]$NoSyncTask)

$ErrorActionPreference = "Stop"
$scripts   = $PSScriptRoot
$brain     = (Resolve-Path (Join-Path $scripts "..\..")).Path
$skillSrc  = Join-Path $brain "_SYSTEM\skills"
$alertFile = Join-Path $brain "_SYSTEM\ALERTS.md"
$utf8      = [System.Text.UTF8Encoding]::new($false)
$changes   = New-Object System.Collections.ArrayList
$issues    = New-Object System.Collections.ArrayList

function Write-Step([string]$text) { Write-Host $text }
function Add-Issue([string]$text) { [void]$issues.Add($text); Write-Step "  ! $text" }

function Invoke-Change([string]$what, [scriptblock]$action) {
    if ($Check) { Write-Host "  would change: $what"; [void]$changes.Add($what); return }
    try { & $action; Write-Step "  updated: $what"; [void]$changes.Add($what) }
    catch { Add-Issue "$what failed: $($_.Exception.Message)" }
}

Write-Step "MyBrain setup at: $brain"

# 1. Global pointer files for Antigravity (~/.gemini/GEMINI.md), Claude Code (~/.claude/CLAUDE.md), and Codex (~/.codex/AGENTS.md)
Write-Step "Checking global AI agent pointers..."
$globalPointer = @"
# Global Brain Pointer - MyBrain

My single, model-agnostic local knowledge vault lives at $brain.

At the start of every session, read these four files in parallel:
- $brain\_SYSTEM\PROTOCOL.md - the ONLY source of rules for all agents. Follow all of it, every turn.
- $brain\_SYSTEM\ROUTER.md - map of areas and roles.
- $brain\01_IDENTITY\PROFILE.md - who I am and how I like to work.
- $brain\_SYSTEM\ALERTS.md - if non-empty, show the alert first.

If $brain\01_IDENTITY\PROFILE.md still contains STATUS: NOT_INITIALIZED, run $brain\_SYSTEM\ONBOARDING.md first.
The only exception is an isolated code-only bugfix in a workspace with its own standalone rules.
If the conversation was compacted and PROTOCOL.md is no longer in context, read it again.
Never add rules to this file. Rules are added only in PROTOCOL.md.
"@

$pointerTargets = @(
    (Join-Path $env:USERPROFILE ".gemini\GEMINI.md"),
    (Join-Path $env:USERPROFILE ".claude\CLAUDE.md"),
    (Join-Path $env:USERPROFILE ".codex\AGENTS.md")
)
foreach ($target in $pointerTargets) {
    $exists = Test-Path $target
    if ($exists -and (([System.IO.File]::ReadAllText($target) -replace "`r", "").TrimEnd() -ceq ($globalPointer -replace "`r", "").TrimEnd())) {
        Write-Step "  ok: $target"
        continue
    }
    Invoke-Change "write global pointer $target (existing file backed up if present)" {
        New-Item -ItemType Directory -Force -Path (Split-Path $target -Parent) | Out-Null
        if ($exists) { Copy-Item $target "$target.backup-$(Get-Date -Format 'yyyyMMdd-HHmmss')" }
        [System.IO.File]::WriteAllText($target, $globalPointer, $utf8)
    }
}

# 2. Link brain-owned skills into ~/.claude/skills and ~/.agents/skills (Claude Code + Codex)
Write-Step "Checking brain skills..."
$skillTargetDirs = @(
    (Join-Path $env:USERPROFILE ".claude\skills"),
    (Join-Path $env:USERPROFILE ".agents\skills")
)
if (Test-Path $skillSrc) {
    foreach ($userSkills in $skillTargetDirs) {
        foreach ($skill in Get-ChildItem $skillSrc -Directory) {
            $link = Join-Path $userSkills $skill.Name
            $item = Get-Item $link -Force -ErrorAction SilentlyContinue
            if ($item -and $item.LinkType -and (@($item.Target)[0] -eq $skill.FullName)) {
                Write-Step "  ok: skill $($skill.Name) in $userSkills"
                continue
            }
            if ($item -and -not $item.LinkType) {
                Add-Issue "skill '$($skill.Name)' already exists as a real folder in $userSkills; left untouched"
                continue
            }
            Invoke-Change "link skill $($skill.Name) into $userSkills" {
                New-Item -ItemType Directory -Force -Path $userSkills | Out-Null
                if ($item) { [System.IO.Directory]::Delete($link) }
                New-Item -ItemType Junction -Path $link -Target $skill.FullName | Out-Null
            }
        }
    }
}

# 3. Ensure local ALERTS.md exists
if (-not (Test-Path $alertFile)) {
    Invoke-Change "create local _SYSTEM\ALERTS.md" {
        [System.IO.File]::WriteAllText($alertFile, "", $utf8)
    }
}

# 4. Optional: Silent 5-minute Git auto-sync scheduled task
if (-not $NoSyncTask) {
    Write-Step "Checking silent 5-minute Git sync task..."
    $vbsArgs = "//B //Nologo `"$(Join-Path $scripts 'sync_brain_silent.vbs')`""
    $task = Get-ScheduledTask -TaskName "MyBrainAutoSync" -ErrorAction SilentlyContinue
    $taskOk = $task -and $task.Actions[0].Execute -eq "wscript.exe" -and $task.Actions[0].Arguments -eq $vbsArgs -and $task.Triggers[0].Repetition.Interval -eq "PT5M" -and $task.State -ne "Disabled"
    if ($taskOk) {
        Write-Step "  ok: MyBrainAutoSync every 5 minutes"
    } else {
        Invoke-Change "register scheduled task MyBrainAutoSync (every 5 minutes)" {
            $action = New-ScheduledTaskAction -Execute "wscript.exe" -Argument $vbsArgs
            $trigger = New-ScheduledTaskTrigger -Once -At (Get-Date).AddMinutes(1) -RepetitionInterval (New-TimeSpan -Minutes 5) -RepetitionDuration (New-TimeSpan -Days 3650)
            $settings = New-ScheduledTaskSettingsSet -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries -StartWhenAvailable -ExecutionTimeLimit (New-TimeSpan -Minutes 3)
            Register-ScheduledTask -TaskName "MyBrainAutoSync" -Action $action -Trigger $trigger -Settings $settings -Force | Out-Null
        }
    }
}

# 5. Run route_lint.py if Python is installed
if (Get-Command python -ErrorAction SilentlyContinue) {
    Write-Step "Running route_lint.py..."
    & python -X utf8 (Join-Path $scripts "route_lint.py")
} else {
    Write-Step "  note: Python not found in PATH; install Python 3 to run route_lint.py and brain_scan.py."
}

Write-Step "DONE: $($changes.Count) change(s), $($issues.Count) issue(s)."
