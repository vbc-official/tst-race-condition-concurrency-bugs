<#
.SYNOPSIS
PowerShell runner for standalone skill repository tst-race-condition-concurrency-bugs.
#>
[CmdletBinding()]
param(
    [ValidateSet('Info', 'Checklist', 'Template', 'Validate', 'InstallLocal')]
    [string]$Mode = 'Info',
    [string]$Path = '',
    [string]$TargetDir = '.agents/skills/tst-race-condition-concurrency-bugs'
)

$ErrorActionPreference = 'Stop'
$SkillId = '114'
$SkillSlug = 'tst-race-condition-concurrency-bugs'
$RepoUrl = 'https://github.com/vbc-official/tst-race-condition-concurrency-bugs.git'

$RequiredInputs = @(
    @{ Field = 'Shared Resource'; Detail = 'State, DB row, cache key, file, or UI store mutated concurrently.' },
    @{ Field = 'Concurrency Model'; Detail = 'Event loop async/await, worker threads, multi-process workers, or DB isolation level.' },
    @{ Field = 'Observed Anomaly'; Detail = 'Duplicate records, negative balance, deadlock error, or stale overwrite.' },
    @{ Field = 'Runtime Tools'; Detail = 'Go `-race`, ThreadSanitizer, Postgres `pg_stat_activity`, or parallel test harness.' }
)
$Checklist = @(
    'Timeline diagram or explanation of the exact interleaving bug.',
    'Parallel stress test reproducing the race before the fix and passing consistently after.',
    'Atomic DB/lock/cancellation fix with canonical lock ordering.',
    'Verification that no external I/O occurs inside critical lock sections.'
)

switch ($Mode) {
    'Info' {
        [PSCustomObject]@{
            Id = $SkillId
            Slug = $SkillSlug
            Title = 'Diagnosing and Fixing Race Conditions, Deadlocks, and Async Ordering Bugs'
            Category = 'Testing, Debugging & Quality'
            RequiredInputs = $RequiredInputs.Count
            ChecklistItems = $Checklist.Count
            CloneCommand = "git clone $RepoUrl $TargetDir"
        } | Format-List
    }
    'Checklist' {
        for ($i = 0; $i -lt $Checklist.Count; $i++) {
            Write-Output ("{0}. [ ] {1}" -f ($i + 1), $Checklist[$i])
        }
    }
    'Template' {
        $outPath = if ($Path) { $Path } else { "$SkillSlug-input.json" }
        $tpl = [ordered]@{}
        foreach ($item in $RequiredInputs) { $tpl[$item.Field] = '' }
        $tpl | ConvertTo-Json -Depth 4 | Set-Content -Path $outPath -Encoding UTF8
        Write-Output "Created template at $outPath"
    }
    'Validate' {
        if (-not $Path -or -not (Test-Path $Path)) { throw "Provide an existing JSON file via -Path." }
        $payload = Get-Content -Path $Path -Raw -Encoding UTF8 | ConvertFrom-Json
        $missing = @()
        $present = @()
        foreach ($item in $RequiredInputs) {
            $f = $item.Field
            $val = $payload.$f
            if ($null -eq $val -or [string]::IsNullOrWhiteSpace([string]$val)) { $missing += $f } else { $present += $f }
        }
        [PSCustomObject]@{ Skill = $SkillSlug; Ready = ($missing.Count -eq 0); Present = $present; Missing = $missing } | ConvertTo-Json -Depth 4
        if ($missing.Count -gt 0) { exit 2 }
    }
    'InstallLocal' {
        git clone $RepoUrl $TargetDir
    }
}
