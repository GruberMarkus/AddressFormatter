# Tests whether configured submodules have updates available from their origin branches.

[CmdletBinding()]
param (
    [switch]$NoTerminal
)

$ErrorActionPreference = 'Stop'

$repoRoot = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path
$submoduleEntries = @(& git -C $repoRoot config --file .gitmodules --get-regexp '^submodule\..*\.path$')
if ($LASTEXITCODE -eq 1) {
    exit 0
}
if ($LASTEXITCODE -ne 0) {
    throw 'Unable to read submodule paths from .gitmodules.'
}

$updatesFound = $false
foreach ($entry in $submoduleEntries) {
    $parts = $entry -split '\s+', 2
    $section = $parts[0] -replace '\.path$', ''
    $relativePath = $parts[1]
    $branch = & git -C $repoRoot config --file .gitmodules --get "$section.branch"
    if ($LASTEXITCODE -ne 0 -or -not $branch) {
        Write-Warning "Skipping '$relativePath': no branch is configured in .gitmodules."
        continue
    }

    $submodulePath = Join-Path $repoRoot $relativePath
    & git -C $submodulePath rev-parse --is-inside-work-tree *> $null
    if ($LASTEXITCODE -ne 0) {
        Write-Warning "Skipping '$relativePath': submodule is not initialized."
        continue
    }

    & git -C $submodulePath fetch --quiet origin $branch
    if ($LASTEXITCODE -ne 0) {
        Write-Warning "Could not check '$relativePath' for updates."
        $continueWithoutCheck = Read-Host 'Continue the commit without checking this submodule? [y/N]'
        if ($continueWithoutCheck -notmatch '^(?i)y(es)?$') {
            Write-Error 'Commit cancelled.'
            exit 1
        }
        continue
    }

    $available = & git -C $submodulePath rev-list --count 'HEAD..FETCH_HEAD'
    if ($LASTEXITCODE -ne 0) {
        throw "Unable to compare the checked-out and remote commits for '$relativePath'."
    }
    $available = [int]$available
    if ($available -gt 0) {
        $updatesFound = $true
        Write-Host "'$relativePath' has $available commit(s) available on origin/$branch."
    }
}

if ($updatesFound) {
    $continue = Read-Host 'Continue committing without updating the submodule? [y/N]'
    if ($continue -notmatch '^(?i)y(es)?$') {
        Write-Host 'Commit cancelled. Update the submodule, stage its new pointer, and commit again.'
        exit 1
    }
}

if ($updatesFound) {
    if ($NoTerminal -and $env:OS -eq 'Windows_NT' -and [Environment]::UserInteractive) {
        Add-Type -AssemblyName System.Windows.Forms
        $choice = [System.Windows.Forms.MessageBox]::Show(
            'Updated submodules are available. Cancel commit?',
            'AddressFormatter',
            [System.Windows.Forms.MessageBoxButtons]::YesNo,
            [System.Windows.Forms.MessageBoxIcon]::Question,
            [System.Windows.Forms.MessageBoxDefaultButton]::Button2
        )
        $cancelCommit = $choice -eq [System.Windows.Forms.DialogResult]::Yes
    } elseif ($NoTerminal) {
        Write-Warning 'Submodules were not updated because no interactive terminal or desktop is available.'
        $cancelCommit = $true
    } else {
        $continue = Read-Host 'Updated submodules are available. Cancel commit? [y/N]'
        $cancelCommit = $continue -match '^(?i:y(?:es)?)$'
    }

    if ($cancelCommit) {
        exit 1
    }
} else {
    Write-Host 'Submodules are up to date; no prompt is needed.'
}