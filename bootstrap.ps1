<#
.SYNOPSIS
    Zero-dependency bootstrapper for Windows Terminal & PowerShell 7 Setup.

.DESCRIPTION
    Safe to run on a fresh Windows 11 machine (with or without Git / PowerShell 7):
      irm https://raw.githubusercontent.com/sorakatsuki/windows-terminal-setup/main/bootstrap.ps1 | iex

.PARAMETER InstallDir
    Target directory for the setup repository. Defaults to $env:WT_SETUP_DIR or "$HOME\windows-terminal-setup".

.PARAMETER Branch
    Repository branch to download/clone. Defaults to "main".

.PARAMETER InstallArgs
    Optional arguments forwarded to install.ps1 (e.g. '-InstallGitConfig', '-IncludeVSCode').
#>
[CmdletBinding()]
param(
    [string]$InstallDir = $(if ($env:WT_SETUP_DIR) { $env:WT_SETUP_DIR } else { Join-Path $HOME 'windows-terminal-setup' }),
    [string]$Branch = 'main',
    [string[]]$InstallArgs = @()
)

$ErrorActionPreference = 'Stop'
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12

$RepoSlug = 'sorakatsuki/windows-terminal-setup'
$RepoUrl  = "https://github.com/$RepoSlug.git"
$ZipUrl   = "https://github.com/$RepoSlug/archive/refs/heads/$Branch.zip"

function Install-RepoZip {
    param(
        [Parameter(Mandatory)][string]$TargetDir,
        [Parameter(Mandatory)][string]$ArchiveUrl,
        [Parameter(Mandatory)][string]$BranchName
    )

    $tempRoot = Join-Path ([System.IO.Path]::GetTempPath()) ("wt-setup-" + [guid]::NewGuid().ToString('N'))
    $zipPath  = Join-Path $tempRoot 'repo.zip'
    $extract  = Join-Path $tempRoot 'extracted'

    try {
        New-Item -ItemType Directory -Path $extract -Force | Out-Null
        Write-Host "Downloading $ArchiveUrl..." -ForegroundColor Cyan
        Invoke-WebRequest -Uri $ArchiveUrl -OutFile $zipPath -UseBasicParsing
        Expand-Archive -Path $zipPath -DestinationPath $extract -Force

        $innerDir = Join-Path $extract "windows-terminal-setup-$BranchName"
        if (-not (Test-Path $innerDir)) {
            $firstDir = Get-ChildItem -Path $extract -Directory | Select-Object -First 1
            if (-not $firstDir) {
                throw "Downloaded archive did not contain the expected repository directory."
            }
            $innerDir = $firstDir.FullName
        }

        if (-not (Test-Path $TargetDir)) {
            New-Item -ItemType Directory -Path $TargetDir -Force | Out-Null
        }

        Copy-Item -Path (Join-Path $innerDir '*') -Destination $TargetDir -Recurse -Force
    } finally {
        if (Test-Path $tempRoot) {
            Remove-Item -Path $tempRoot -Recurse -Force -ErrorAction SilentlyContinue
        }
    }
}

Write-Host "`n==> Preparing Windows Terminal setup in $InstallDir" -ForegroundColor Cyan

$gitCmd = Get-Command git -ErrorAction SilentlyContinue
if ($gitCmd) {
    if (Test-Path (Join-Path $InstallDir '.git')) {
        Write-Host "Updating existing repository..." -ForegroundColor Gray
        try {
            & $gitCmd.Source -C $InstallDir pull --ff-only
            if ($LASTEXITCODE -ne 0) {
                Write-Warning "git pull did not fast-forward; continuing with existing files in $InstallDir."
            }
        } catch {
            Write-Warning "Could not update repository ($_); continuing with existing files in $InstallDir."
        }
    } elseif (Test-Path $InstallDir) {
        $hasItems = @(Get-ChildItem -Path $InstallDir -Force -ErrorAction SilentlyContinue).Count -gt 0
        if (-not $hasItems) {
            & $gitCmd.Source clone --branch $Branch --depth 1 $RepoUrl $InstallDir
            if ($LASTEXITCODE -ne 0) {
                throw "git clone failed with exit code $LASTEXITCODE."
            }
        } else {
            Install-RepoZip -TargetDir $InstallDir -ArchiveUrl $ZipUrl -BranchName $Branch
        }
    } else {
        & $gitCmd.Source clone --branch $Branch --depth 1 $RepoUrl $InstallDir
        if ($LASTEXITCODE -ne 0) {
            throw "git clone failed with exit code $LASTEXITCODE."
        }
    }
} else {
    Install-RepoZip -TargetDir $InstallDir -ArchiveUrl $ZipUrl -BranchName $Branch
}

$installScript = Join-Path $InstallDir 'install.ps1'
if (-not (Test-Path $installScript)) {
    throw "Installer script not found at $installScript."
}

$pwshCmd = Get-Command pwsh -ErrorAction SilentlyContinue
$shellExe = if ($pwshCmd) { $pwshCmd.Source } else { 'powershell.exe' }

Write-Host "`n==> Running install.ps1 via $shellExe" -ForegroundColor Cyan
$childArgs = @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', $installScript) + $InstallArgs
& $shellExe @childArgs

if ($LASTEXITCODE -ne 0) {
    throw "install.ps1 exited with code $LASTEXITCODE."
}

Write-Host "`nSetup complete! Restart Windows Terminal to apply your new theme, font, and PowerShell profile." -ForegroundColor Green
