<#
.SYNOPSIS
    Installs PowerShell 7 modules required by the PowerShell profile.

.PARAMETER Force
    Re-install or update modules even if already present.

.PARAMETER CurrentHostOnly
    Install modules in the current PowerShell host instead of re-launching under pwsh.
#>
[CmdletBinding()]
param(
    [switch]$Force,
    [switch]$CurrentHostOnly
)

$ErrorActionPreference = 'Stop'

function Update-SessionPath {
    $machinePath = [Environment]::GetEnvironmentVariable('Path', 'Machine')
    $userPath = [Environment]::GetEnvironmentVariable('Path', 'User')
    $combined = @($env:PATH, $machinePath, $userPath) -join ';'
    $seen = [System.Collections.Generic.HashSet[string]]::new([System.StringComparer]::OrdinalIgnoreCase)
    $cleanEntries = foreach ($entry in ($combined -split ';')) {
        $trimmed = $entry.Trim()
        if ($trimmed -and $seen.Add($trimmed)) {
            $trimmed
        }
    }
    $env:PATH = $cleanEntries -join ';'
}

if (($PSVersionTable.PSEdition -eq 'Desktop') -and (-not $CurrentHostOnly)) {
    Update-SessionPath
    $pwshCmd = Get-Command pwsh -ErrorAction SilentlyContinue
    if ($pwshCmd) {
        Write-Host "`n==> Delegating module installation to PowerShell 7 (pwsh)" -ForegroundColor Cyan
        $forwardArgs = @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', $PSCommandPath, '-CurrentHostOnly')
        if ($Force) { $forwardArgs += '-Force' }
        & $pwshCmd.Source @forwardArgs
        exit $LASTEXITCODE
    }

    Write-Warning "PowerShell 7 (pwsh) not found on PATH; installing modules into the current Windows PowerShell host."
}

Write-Host "`n==> Installing PowerShell modules for CurrentUser" -ForegroundColor Cyan
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12

if (-not (Get-PackageProvider -Name NuGet -ListAvailable -ErrorAction SilentlyContinue)) {
    Write-Host "  Installing NuGet package provider..." -ForegroundColor Gray
    Install-PackageProvider -Name NuGet -MinimumVersion 2.8.5.201 -Scope CurrentUser -Force | Out-Null
}

$modules = @(
    'Terminal-Icons',
    'posh-git',
    'PSFzf',
    'z',
    'CompletionPredictor',
    'PSReadLine'
)

$failed = @()

foreach ($mod in $modules) {
    try {
        $existing = Get-Module -ListAvailable -Name $mod | Sort-Object Version -Descending | Select-Object -First 1
        $needsUpgrade = ($mod -eq 'PSReadLine') -and $existing -and ($existing.Version -lt [version]'2.2.6')

        if ($existing -and (-not $Force) -and (-not $needsUpgrade)) {
            Write-Host "  [ok] $mod ($($existing.Version)) already installed" -ForegroundColor DarkGray
            continue
        }

        Write-Host "  Installing $mod..." -ForegroundColor Gray
        Install-Module -Name $mod -Scope CurrentUser -Repository PSGallery -Force -AllowClobber
        Write-Host "  [installed] $mod" -ForegroundColor Green
    } catch {
        Write-Warning "Failed to install module '$mod': $_"
        $failed += $mod
    }
}

if ($failed.Count -gt 0) {
    Write-Warning "Failed modules: $($failed -join ', ')"
    exit 1
}
