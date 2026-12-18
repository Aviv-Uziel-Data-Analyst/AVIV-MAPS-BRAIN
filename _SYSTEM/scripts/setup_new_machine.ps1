# MyBrain 1-click setup & restore for Windows 10 & Windows 11 (safe to re-run any time).
# Usage:
#   Full setup (pointers + skills + silent 5-min Git sync):
#     powershell.exe -ExecutionPolicy Bypass -File "<BRAIN>\_SYSTEM\scripts\setup_new_machine.ps1"
#   Report only (dry run, changes nothing):
#     powershell.exe -ExecutionPolicy Bypass -File "<BRAIN>\_SYSTEM\scripts\setup_new_machine.ps1" -Check
#   Skip registering the 5-minute sync scheduled task:
#     powershell.exe -ExecutionPolicy Bypass -File "<BRAIN>\_SYSTEM\scripts\setup_new_machine.ps1" -NoSyncTask
#   Replace existing non-MyBrain global instruction files (after migrating them into MyBrain; original snapshot is preserved):
#     powershell.exe -ExecutionPolicy Bypass -File "<BRAIN>\_SYSTEM\scripts\setup_new_machine.ps1" -Force
#   Restore your exact pre-MyBrain global instruction files & remove MyBrain wiring (keeps the MyBrain folder untouched):
#     powershell.exe -ExecutionPolicy Bypass -File "<BRAIN>\_SYSTEM\scripts\setup_new_machine.ps1" -Restore
# Keep this file ASCII-only for Windows PowerShell 5.1 compatibility.
param([switch]$Check, [switch]$NoSyncTask, [switch]$Force, [switch]$Restore)

$ErrorActionPreference = "Stop"
$scripts    = $PSScriptRoot
$brain      = (Resolve-Path (Join-Path $scripts "..\..")).Path
$skillSrc   = Join-Path $brain "_SYSTEM\skills"
$alertFile  = Join-Path $brain "_SYSTEM\ALERTS.md"
$backupDir  = Join-Path $env:USERPROFILE ".mybrain-backup\pre-mybrain"
$manifest   = Join-Path $backupDir "manifest.txt"
$utf8       = [System.Text.UTF8Encoding]::new($false)
$changes    = New-Object System.Collections.ArrayList
$issues     = New-Object System.Collections.ArrayList

$pointerSpecs = @(
    @{ Key = "gemini"; File = "gemini_GEMINI.md"; Target = (Join-Path $env:USERPROFILE ".gemini\GEMINI.md") }
    @{ Key = "claude"; File = "claude_CLAUDE.md"; Target = (Join-Path $env:USERPROFILE ".claude\CLAUDE.md") }
    @{ Key = "codex";  File = "codex_AGENTS.md";  Target = (Join-Path $env:USERPROFILE ".codex\AGENTS.md")  }
)
$skillTargetDirs = @(
    (Join-Path $env:USERPROFILE ".claude\skills"),
    (Join-Path $env:USERPROFILE ".agents\skills")
)

function Write-Step([string]$text) { Write-Host $text }
function Add-Issue([string]$text) { [void]$issues.Add($text); Write-Step "  ! $text" }

function Invoke-Change([string]$what, [scriptblock]$action) {
    if ($Check) { Write-Host "  would change: $what"; [void]$changes.Add($what); return }
    try { & $action; Write-Step "  updated: $what"; [void]$changes.Add($what) }
    catch { Add-Issue "$what failed: $($_.Exception.Message)" }
}

function Save-PreMyBrainSnapshot {
    # Saves the user's original global instruction files ONCE before MyBrain ever modifies them
    if (Test-Path $manifest) { return }
    Invoke-Change "save original pre-MyBrain snapshot in $backupDir" {
        New-Item -ItemType Directory -Force -Path $backupDir | Out-Null
        $lines = New-Object System.Collections.ArrayList
        [void]$lines.Add("# Saved before MyBrain setup on $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')")
        foreach ($spec in $pointerSpecs) {
            if (Test-Path $spec.Target) {
                $raw = [System.IO.File]::ReadAllText($spec.Target)
                if ($raw -match "# Global Brain Pointer - MyBrain") {
                    [void]$lines.Add("$($spec.Key)=mybrain")
                } else {
                    Copy-Item $spec.Target (Join-Path $backupDir $spec.File) -Force
                    [void]$lines.Add("$($spec.Key)=existed")
                }
            } else {
                [void]$lines.Add("$($spec.Key)=absent")
            }
        }
        [System.IO.File]::WriteAllText($manifest, (($lines -join "`r`n") + "`r`n"), $utf8)
    }
}

# --- RESTORE MODE: revert global pointers, skill links, and sync task to exact pre-MyBrain state ---
if ($Restore) {
    Write-Step "MyBrain RESTORE mode (reverts global AI wiring; leaves $brain untouched)"
    $state = @{}
    if (Test-Path $manifest) {
        foreach ($line in Get-Content $manifest) {
            if ($line -match "^(gemini|claude|codex)=(.+)$") { $state[$Matches[1]] = $Matches[2].Trim() }
        }
    } else {
        Write-Step "  note: no snapshot found at $manifest; will only remove active MyBrain pointer files."
    }

    foreach ($spec in $pointerSpecs) {
        $prev = $state[$spec.Key]
        $snapFile = Join-Path $backupDir $spec.File
        if ($prev -eq "existed" -and (Test-Path $snapFile)) {
            Invoke-Change "restore original $($spec.Target) from $snapFile" {
                New-Item -ItemType Directory -Force -Path (Split-Path $spec.Target -Parent) | Out-Null
                Copy-Item $snapFile $spec.Target -Force
            }
        } elseif (Test-Path $spec.Target) {
            $cur = [System.IO.File]::ReadAllText($spec.Target)
            if ($cur -match "# Global Brain Pointer - MyBrain") {
                Invoke-Change "remove MyBrain pointer $($spec.Target)" { Remove-Item $spec.Target -Force }
            } else {
                Write-Step "  kept: $($spec.Target) (does not contain a MyBrain pointer)"
            }
        } else {
            Write-Step "  ok: $($spec.Target) already absent"
        }
    }

    if (Test-Path $skillSrc) {
        foreach ($userSkills in $skillTargetDirs) {
            foreach ($skill in Get-ChildItem $skillSrc -Directory) {
                $link = Join-Path $userSkills $skill.Name
                $item = Get-Item $link -Force -ErrorAction SilentlyContinue
                if ($item -and $item.LinkType -and (@($item.Target)[0] -eq $skill.FullName)) {
                    Invoke-Change "unlink skill $($skill.Name) from $userSkills" { [System.IO.Directory]::Delete($link) }
                }
            }
        }
    }

    $task = Get-ScheduledTask -TaskName "MyBrainAutoSync" -ErrorAction SilentlyContinue
    if ($task) {
        Invoke-Change "remove scheduled task MyBrainAutoSync" { Unregister-ScheduledTask -TaskName "MyBrainAutoSync" -Confirm:$false }
    }

    Write-Step "RESTORE DONE: $($changes.Count) change(s), $($issues.Count) issue(s). Your notes in $brain were NOT deleted."
    exit 0
}

function Test-RealPython {
    $cmd = Get-Command python -ErrorAction SilentlyContinue | Select-Object -First 1
    if (-not $cmd) { return $false }
    # Windows 10/11 ships a fake python.exe Microsoft Store stub; verify it actually runs Python
    try {
        $out = & $cmd.Source -c "print(1)" 2>$null
        return ("$out".Trim() -eq "1")
    } catch { return $false }
}

Write-Step "MyBrain setup at: $brain (Windows $([Environment]::OSVersion.Version.Major).$([Environment]::OSVersion.Version.Minor) build $([Environment]::OSVersion.Version.Build))"

# 0. Environment & path hygiene checks (Windows 10 & 11)
if ($brain -match "OneDrive|Dropbox|Google Drive|\\Downloads(\\|$)|\\Desktop(\\|$)|\\Temp(\\|$)") {
    Write-Step "  ! WARNING: '$brain' looks like a cloud-synced or temporary folder. Cloud sync can corrupt .git; recommended path is C:\MyBrain"
}
if ([regex]::IsMatch($brain, "[^\x00-\x7F]")) {
    Write-Step "  ! WARNING: '$brain' contains non-ASCII characters. Some Windows CLI tools mishandle non-ASCII paths; recommended path is C:\MyBrain"
}

if (Get-Command git -ErrorAction SilentlyContinue) {
    Write-Step "  ok: git ($((git --version) -join ' '))"
} else {
    Add-Issue "Git is missing. Install via 'winget install --id Git.Git -e' or download from https://git-scm.com/download/win"
}

$hasPython = Test-RealPython
if ($hasPython) {
    Write-Step "  ok: python ($((python --version 2>&1) -join ' '))"
} else {
    Add-Issue "Python 3 is missing (or only Windows Store stub is present). Install via 'winget install --id Python.Python.3.13 -e' or https://www.python.org/downloads/"
}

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

Save-PreMyBrainSnapshot

foreach ($spec in $pointerSpecs) {
    $target = $spec.Target
    $exists = Test-Path $target
    $current = if ($exists) { [System.IO.File]::ReadAllText($target) } else { "" }
    if ($exists -and (($current -replace "`r", "").TrimEnd() -ceq ($globalPointer -replace "`r", "").TrimEnd())) {
        Write-Step "  ok: $target"
        continue
    }
    $hasCustomRules = $exists -and ($current.Trim().Length -gt 0) -and ($current -notmatch "# Global Brain Pointer - MyBrain")
    if ($hasCustomRules -and -not $Force) {
        Add-Issue "SKIPPED $target - existing custom instructions detected! Original snapshot saved in $backupDir. Migrate them into MyBrain first (style/preferences -> 01_IDENTITY\PROFILE.md, global agent rules -> _SYSTEM\PROTOCOL.md, project rules -> 02_PROJECTS\<slug>\MEMORY.md), then re-run with -Force (you can always revert later with -Restore)."
        continue
    }
    Invoke-Change "write global pointer $target (original preserved in $backupDir)" {
        New-Item -ItemType Directory -Force -Path (Split-Path $target -Parent) | Out-Null
        if ($exists) { Copy-Item $target "$target.backup-$(Get-Date -Format 'yyyyMMdd-HHmmss')" }
        [System.IO.File]::WriteAllText($target, $globalPointer, $utf8)
    }
}

# 2. Link brain-owned skills into ~/.claude/skills and ~/.agents/skills (Claude Code + Codex)
Write-Step "Checking brain skills..."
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

# 4. Optional: Silent 5-minute Git auto-sync scheduled task (Windows 10 & 11, no admin required)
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

# 5. Run route_lint.py if real Python 3 is installed
if ($hasPython) {
    Write-Step "Running route_lint.py..."
    & python -X utf8 (Join-Path $scripts "route_lint.py")
} else {
    Write-Step "  note: install Python 3 to run route_lint.py and brain_scan.py."
}

Write-Step "DONE: $($changes.Count) change(s), $($issues.Count) issue(s)."
