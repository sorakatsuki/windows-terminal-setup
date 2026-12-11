<#
.SYNOPSIS
    Installs and configures the Windows Terminal, PowerShell 7, prompt, and Git setup.

.PARAMETER SkipPackages
    Skip installing CLI tools and Nerd Fonts via winget / oh-my-posh.

.PARAMETER SkipModules
    Skip installing PowerShell modules (Terminal-Icons, posh-git, PSFzf, z, etc.).

.PARAMETER InstallGitConfig
    Copy git\.gitconfig.template to $HOME\.gitconfig (backing up any existing file).

.PARAMETER Force
    Overwrite existing target files even if their contents are identical.
#>
[CmdletBinding()]
param(
    [switch]$SkipPackages,
    [switch]$SkipModules,
    [switch]$InstallGitConfig,
    [switch]$Force
)

$ErrorActionPreference = 'Stop'
$RepoRoot = $PSScriptRoot

function Write-Step {
    param([string]$Message)
    Write-Host "`n==> $Message" -ForegroundColor Cyan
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

# ── 1. CLI Packages & Fonts ─────────────────────────────────
if (-not $SkipPackages) {
    Write-Step "Installing CLI tools via winget"
    if (Get-Command winget -ErrorAction SilentlyContinue) {
        $packages = @(
            'Microsoft.PowerShell',
            'Microsoft.WindowsTerminal',
            'Starship.Starship',
            'JanDeDobbeleer.OhMyPosh',
            'eza-community.eza',
            'sharkdp.bat',
            'junegunn.fzf',
            'sharkdp.fd',
            'BurntSushi.ripgrep.MSVC',
            'dandavison.delta',
            'Fastfetch-cli.Fastfetch',
            'Schniz.fnm'
        )

        foreach ($pkg in $packages) {
            Write-Host "  Installing $pkg..." -ForegroundColor Gray
            & winget install --id $pkg --exact --accept-package-agreements --accept-source-agreements --silent 2>&1 | Out-Null
            if ($LASTEXITCODE -eq 0) {
                Write-Host "  [ok] $pkg" -ForegroundColor Green
            } else {
                Write-Host "  [skip/note] $pkg exited with code $LASTEXITCODE (may already be installed)" -ForegroundColor DarkYellow
            }
        }
    } else {
        Write-Warning "winget not found. Install CLI tools manually (see README.md)."
    }

    Write-Step "Installing Meslo Nerd Font"
    if (Get-Command oh-my-posh -ErrorAction SilentlyContinue) {
        try {
            & oh-my-posh font install Meslo
        } catch {
            Write-Warning "Could not auto-install Meslo Nerd Font. Download MesloLGM Nerd Font from https://www.nerdfonts.com/font-downloads"
        }
    } else {
        Write-Host "  Install 'MesloLGM Nerd Font' from https://www.nerdfonts.com/font-downloads (or run 'oh-my-posh font install Meslo')." -ForegroundColor Yellow
    }
}

# ── 2. PowerShell Modules ───────────────────────────────────
if (-not $SkipModules) {
    Write-Step "Installing PowerShell modules for CurrentUser"
    $modules = @(
        'Terminal-Icons',
        'posh-git',
        'PSFzf',
        'z',
        'CompletionPredictor',
        'PSReadLine'
    )

    foreach ($mod in $modules) {
        try {
            if (Get-Module -ListAvailable -Name $mod) {
                Write-Host "  [ok] $mod already installed" -ForegroundColor DarkGray
            } else {
                Write-Host "  Installing $mod..." -ForegroundColor Gray
                Install-Module -Name $mod -Scope CurrentUser -Force -AllowClobber
                Write-Host "  [installed] $mod" -ForegroundColor Green
            }
        } catch {
            Write-Warning "Failed to install module '$mod': $_"
        }
    }
}

# ── 3. Deploy Configuration Files ───────────────────────────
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

# ── 4. Optional Git Config ──────────────────────────────────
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

Write-Step "Done! Restart Windows Terminal to apply all changes."
