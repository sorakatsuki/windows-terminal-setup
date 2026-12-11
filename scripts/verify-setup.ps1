<#
.SYNOPSIS
    Read-only health check for tools, fonts, PowerShell modules, and deployed config files.
#>
[CmdletBinding()]
param()

$ErrorActionPreference = 'Stop'

$requiredMissing = 0

function Write-CheckResult {
    param(
        [Parameter(Mandatory)][string]$Status,
        [Parameter(Mandatory)][string]$Label,
        [string]$Detail = ''
    )
    $color = switch ($Status) {
        'OK'   { 'Green' }
        'MISS' { 'Red' }
        'OPT'  { 'DarkYellow' }
        'INFO' { 'Cyan' }
        default { 'Gray' }
    }
    $suffix = if ($Detail) { " ($Detail)" } else { '' }
    Write-Host ("  [{0,-4}] {1}{2}" -f $Status, $Label, $suffix) -ForegroundColor $color
}

function Get-WindowsTerminalSettingsTarget {
    $candidates = @(
        "$env:LOCALAPPDATA\Packages\Microsoft.WindowsTerminal_8wekyb3d8bbwe\LocalState\settings.json",
        "$env:LOCALAPPDATA\Packages\Microsoft.WindowsTerminalPreview_8wekyb3d8bbwe\LocalState\settings.json",
        "$env:LOCALAPPDATA\Microsoft\Windows Terminal\settings.json"
    )
    foreach ($candidate in $candidates) {
        if (Test-Path $candidate) {
            return $candidate
        }
    }
    return $candidates[0]
}

# ── 1. CLI Tools ────────────────────────────────────────────
Write-Host "`n==> CLI Tools" -ForegroundColor Cyan
$requiredTools = @(
    @{ Name = 'Git';              Command = 'git' },
    @{ Name = 'PowerShell 7';     Command = 'pwsh' },
    @{ Name = 'Windows Terminal'; Command = 'wt' },
    @{ Name = 'Starship';         Command = 'starship' },
    @{ Name = 'Oh My Posh';       Command = 'oh-my-posh' },
    @{ Name = 'eza';              Command = 'eza' },
    @{ Name = 'bat';              Command = 'bat' },
    @{ Name = 'fzf';              Command = 'fzf' },
    @{ Name = 'fd';               Command = 'fd' },
    @{ Name = 'ripgrep';          Command = 'rg' },
    @{ Name = 'delta';            Command = 'delta' },
    @{ Name = 'fastfetch';        Command = 'fastfetch' },
    @{ Name = 'fnm';              Command = 'fnm' },
    @{ Name = '7-Zip';            Command = '7z' }
)

foreach ($tool in $requiredTools) {
    $cmd = Get-Command $tool.Command -ErrorAction SilentlyContinue
    if ($cmd) {
        Write-CheckResult -Status 'OK' -Label $tool.Name -Detail $cmd.Source
    } else {
        Write-CheckResult -Status 'MISS' -Label $tool.Name -Detail "command '$($tool.Command)' not on PATH"
        $requiredMissing++
    }
}

$vscodeCmd = Get-Command code -ErrorAction SilentlyContinue
if ($vscodeCmd) {
    Write-CheckResult -Status 'OK' -Label 'VS Code (optional)' -Detail $vscodeCmd.Source
} else {
    Write-CheckResult -Status 'OPT' -Label 'VS Code (optional)' -Detail "not on PATH; install with -IncludeVSCode if desired"
}

# ── 2. Nerd Font ────────────────────────────────────────────
Write-Host "`n==> Nerd Font" -ForegroundColor Cyan
$fontMatches = @()
foreach ($dir in @("$env:LOCALAPPDATA\Microsoft\Windows\Fonts", "C:\Windows\Fonts")) {
    if (Test-Path $dir) {
        $fontMatches += Get-ChildItem -Path $dir -Filter 'MesloLGMNerdFont*.ttf' -ErrorAction SilentlyContinue
    }
}
if ($fontMatches.Count -gt 0) {
    Write-CheckResult -Status 'OK' -Label 'MesloLGM Nerd Font' -Detail "$($fontMatches.Count) font files found"
} else {
    Write-CheckResult -Status 'MISS' -Label 'MesloLGM Nerd Font' -Detail 'run .\scripts\install-fonts.ps1'
    $requiredMissing++
}

# ── 3. PowerShell Modules ───────────────────────────────────
Write-Host "`n==> PowerShell 7 Modules" -ForegroundColor Cyan
$modules = @('Terminal-Icons', 'posh-git', 'PSFzf', 'z', 'CompletionPredictor', 'PSReadLine')

$installedMap = @{}
$pwshCmd = Get-Command pwsh -ErrorAction SilentlyContinue
if ($pwshCmd) {
    $modJson = & $pwshCmd.Source -NoProfile -Command "Get-Module -ListAvailable | Select-Object Name, @{N='Version';E={`$_.Version.ToString()}} | ConvertTo-Json -Compress" 2>$null
    if ($modJson) {
        $parsed = $modJson | ConvertFrom-Json
        foreach ($entry in $parsed) {
            if (-not $installedMap.ContainsKey($entry.Name)) {
                $installedMap[$entry.Name] = $entry.Version
            }
        }
    }
} else {
    foreach ($entry in (Get-Module -ListAvailable)) {
        if (-not $installedMap.ContainsKey($entry.Name)) {
            $installedMap[$entry.Name] = $entry.Version.ToString()
        }
    }
}

foreach ($mod in $modules) {
    if ($installedMap.ContainsKey($mod)) {
        Write-CheckResult -Status 'OK' -Label $mod -Detail "v$($installedMap[$mod])"
    } else {
        Write-CheckResult -Status 'MISS' -Label $mod -Detail 'run .\scripts\install-modules.ps1'
        $requiredMissing++
    }
}

# ── 4. Deployed Configuration Files ─────────────────────────
Write-Host "`n==> Configuration Files" -ForegroundColor Cyan
$wtPath = Get-WindowsTerminalSettingsTarget
$configTargets = @(
    @{ Name = 'Windows Terminal settings'; Path = $wtPath },
    @{ Name = 'PowerShell 7 profile';      Path = (Join-Path $HOME 'Documents\PowerShell\Microsoft.PowerShell_profile.ps1') },
    @{ Name = 'PowerShell config';         Path = (Join-Path $HOME 'Documents\PowerShell\powershell.config.json') },
    @{ Name = 'Starship config';           Path = (Join-Path $HOME '.config\starship.toml') },
    @{ Name = 'Oh My Posh theme';          Path = (Join-Path $HOME '.oh-my-posh\themes\catppuccin_mocha.omp.json') }
)

foreach ($cfg in $configTargets) {
    if (Test-Path $cfg.Path) {
        Write-CheckResult -Status 'OK' -Label $cfg.Name -Detail $cfg.Path
    } else {
        Write-CheckResult -Status 'MISS' -Label $cfg.Name -Detail "missing at $($cfg.Path)"
        $requiredMissing++
    }
}

$localOverride = Join-Path $HOME 'Documents\PowerShell\profile.local.ps1'
if (Test-Path $localOverride) {
    Write-CheckResult -Status 'INFO' -Label 'Local profile overrides' -Detail $localOverride
} else {
    Write-CheckResult -Status 'OPT' -Label 'Local profile overrides' -Detail 'optional; created on install'
}

$gitConfig = Join-Path $HOME '.gitconfig'
if (Test-Path $gitConfig) {
    Write-CheckResult -Status 'INFO' -Label 'Global Git config' -Detail $gitConfig
} else {
    Write-CheckResult -Status 'OPT' -Label 'Global Git config' -Detail 'optional; pass -InstallGitConfig to install.ps1'
}

# ── Summary ─────────────────────────────────────────────────
Write-Host ""
if ($requiredMissing -eq 0) {
    Write-Host "All required tools, fonts, modules, and config files are present." -ForegroundColor Green
    exit 0
} else {
    Write-Host "$requiredMissing required item(s) missing. Run .\install.ps1 (or the individual scripts under .\scripts\) to install them." -ForegroundColor Yellow
    exit 1
}
