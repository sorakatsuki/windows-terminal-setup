<#
.SYNOPSIS
    Installs tools, fonts, PowerShell modules, and configuration files for this Windows Terminal setup.

.PARAMETER PackageManager
    Package manager for CLI tools: Auto (default; winget with scoop fallback), Winget, or Scoop.

.PARAMETER SkipPackages
    Skip installing CLI tools via scripts\install-tools.ps1.

.PARAMETER SkipFonts
    Skip installing MesloLGM Nerd Font via scripts\install-fonts.ps1.

.PARAMETER SkipModules
    Skip installing PowerShell modules via scripts\install-modules.ps1.

.PARAMETER SkipVerify
    Skip running scripts\verify-setup.ps1 at the end.

.PARAMETER IncludeVSCode
    Also install Visual Studio Code (default editor configured in the profile and Git template).

.PARAMETER InstallGitConfig
    Copy git\.gitconfig.template to $HOME\.gitconfig (backing up any existing file).

.PARAMETER Force
    Overwrite existing target files, fonts, and modules even if already present.
#>
[CmdletBinding()]
param(
    [ValidateSet('Auto', 'Winget', 'Scoop')]
    [string]$PackageManager = 'Auto',

    [switch]$SkipPackages,
    [switch]$SkipFonts,
    [switch]$SkipModules,
    [switch]$SkipVerify,
    [switch]$IncludeVSCode,
    [switch]$InstallGitConfig,
    [switch]$Force
)

$ErrorActionPreference = 'Stop'
$RepoRoot = $PSScriptRoot

function Write-Step {
    param([string]$Message)
    Write-Host "`n==> $Message" -ForegroundColor Cyan
}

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

function Backup-AndCopy {
    param(
        [Parameter(Mandatory)][string]$Source,
        [Parameter(Mandatory)][string]$Destination
    )

    if (-not (Test-Path $Source)) {
        throw "Source file not found: $Source"
    }

    $destDir = Split-Path -Parent $Destination
    if (-not (Test-Path $destDir)) {
        New-Item -ItemType Directory -Path $destDir -Force | Out-Null
    }

    if (Test-Path $Destination) {
        $srcHash = (Get-FileHash -Path $Source -Algorithm SHA256).Hash
        $dstHash = (Get-FileHash -Path $Destination -Algorithm SHA256).Hash
        if (($srcHash -eq $dstHash) -and (-not $Force)) {
            Write-Host "  [ok] Already up to date: $Destination" -ForegroundColor DarkGray
            return
        }

        $timestamp = Get-Date -Format 'yyyyMMdd_HHmmss'
        $backupPath = "$Destination.bak_$timestamp"
        Copy-Item -Path $Destination -Destination $backupPath -Force
        Write-Host "  [backup] $Destination -> $backupPath" -ForegroundColor Yellow
    }

    Copy-Item -Path $Source -Destination $Destination -Force
    Write-Host "  [copied] $Destination" -ForegroundColor Green
}

function Get-WindowsTerminalSettingsPath {
    $candidates = @(
        "$env:LOCALAPPDATA\Packages\Microsoft.WindowsTerminal_8wekyb3d8bbwe\LocalState\settings.json",
        "$env:LOCALAPPDATA\Packages\Microsoft.WindowsTerminalPreview_8wekyb3d8bbwe\LocalState\settings.json",
        "$env:LOCALAPPDATA\Microsoft\Windows Terminal\settings.json"
    )

    foreach ($candidate in $candidates) {
        if (Test-Path (Split-Path -Parent $candidate)) {
            return $candidate
        }
    }

    return $null
}

# ── 1. CLI Tools ────────────────────────────────────────────
if (-not $SkipPackages) {
    $toolArgs = @{ PackageManager = $PackageManager }
    if ($IncludeVSCode) { $toolArgs['IncludeVSCode'] = $true }
    & (Join-Path $RepoRoot 'scripts\install-tools.ps1') @toolArgs
    Update-SessionPath
}

# ── 2. Nerd Font ────────────────────────────────────────────
if (-not $SkipPackages -and -not $SkipFonts) {
    $fontArgs = @{}
    if ($Force) { $fontArgs['Force'] = $true }
    & (Join-Path $RepoRoot 'scripts\install-fonts.ps1') @fontArgs
}

# ── 3. PowerShell Modules ───────────────────────────────────
if (-not $SkipModules) {
    $modArgs = @{}
    if ($Force) { $modArgs['Force'] = $true }
    & (Join-Path $RepoRoot 'scripts\install-modules.ps1') @modArgs
}

# ── 4. Deploy Configuration Files ───────────────────────────
Write-Step "Deploying configuration files"

$wtSettingsTarget = Get-WindowsTerminalSettingsPath
if ($wtSettingsTarget) {
    Backup-AndCopy `
        -Source (Join-Path $RepoRoot 'windows-terminal\settings.json') `
        -Destination $wtSettingsTarget
} else {
    Write-Warning "Windows Terminal directory not found under LocalAppData. Launch Windows Terminal once, then re-run install.ps1."
}

$psDir = Join-Path $HOME 'Documents\PowerShell'
Backup-AndCopy `
    -Source (Join-Path $RepoRoot 'powershell\Microsoft.PowerShell_profile.ps1') `
    -Destination (Join-Path $psDir 'Microsoft.PowerShell_profile.ps1')

Backup-AndCopy `
    -Source (Join-Path $RepoRoot 'powershell\powershell.config.json') `
    -Destination (Join-Path $psDir 'powershell.config.json')

$localProfileTarget = Join-Path $psDir 'profile.local.ps1'
if (-not (Test-Path $localProfileTarget)) {
    Copy-Item -Path (Join-Path $RepoRoot 'powershell\profile.local.example.ps1') -Destination $localProfileTarget
    Write-Host "  [created] $localProfileTarget (edit this for private env vars and local overrides)" -ForegroundColor Green
} else {
    Write-Host "  [kept] Existing local overrides at $localProfileTarget" -ForegroundColor DarkGray
}

Backup-AndCopy `
    -Source (Join-Path $RepoRoot 'prompt\starship.toml') `
    -Destination (Join-Path $HOME '.config\starship.toml')

Backup-AndCopy `
    -Source (Join-Path $RepoRoot 'prompt\themes\catppuccin_mocha.omp.json') `
    -Destination (Join-Path $HOME '.oh-my-posh\themes\catppuccin_mocha.omp.json')

# ── 5. Optional Git Config ──────────────────────────────────
if ($InstallGitConfig) {
    Write-Step "Installing Git config template"
    $gitTarget = Join-Path $HOME '.gitconfig'
    Backup-AndCopy `
        -Source (Join-Path $RepoRoot 'git\.gitconfig.template') `
        -Destination $gitTarget

    Write-Host ""
    Write-Host "  IMPORTANT: Set your Git identity before committing:" -ForegroundColor Yellow
    Write-Host '    git config --global user.name "Your Name"' -ForegroundColor White
    Write-Host '    git config --global user.email "you@example.com"' -ForegroundColor White
}

# ── 6. Verify Setup ─────────────────────────────────────────
if (-not $SkipVerify) {
    Write-Step "Verifying installation"
    try {
        & (Join-Path $RepoRoot 'scripts\verify-setup.ps1')
    } catch {
        Write-Warning "Verification reported issues (a new terminal session may be required for updated PATH entries): $_"
    }
}

Write-Step "Done! Restart Windows Terminal to apply all changes."
