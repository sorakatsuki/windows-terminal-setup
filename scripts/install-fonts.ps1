<#
.SYNOPSIS
    Installs MesloLGM Nerd Font for Windows Terminal, Starship, Oh My Posh, and Terminal-Icons.

.PARAMETER Force
    Re-install even if MesloLGM Nerd Font files are already detected.
#>
[CmdletBinding()]
param(
    [switch]$Force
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

function Test-MesloFontInstalled {
    $fontDirs = @(
        "$env:LOCALAPPDATA\Microsoft\Windows\Fonts",
        "C:\Windows\Fonts"
    )
    foreach ($dir in $fontDirs) {
        if ((Test-Path $dir) -and (Get-ChildItem -Path $dir -Filter 'MesloLGMNerdFont*.ttf' -ErrorAction SilentlyContinue)) {
            return $true
        }
    }
    return $false
}

Write-Host "`n==> Checking MesloLGM Nerd Font" -ForegroundColor Cyan

if ((Test-MesloFontInstalled) -and (-not $Force)) {
    Write-Host "  [ok] MesloLGM Nerd Font is already installed" -ForegroundColor DarkGray
    exit 0
}

Update-SessionPath

if (Get-Command oh-my-posh -ErrorAction SilentlyContinue) {
    Write-Host "  Installing Meslo Nerd Font via oh-my-posh..." -ForegroundColor Gray
    try {
        & oh-my-posh font install Meslo
        if (Test-MesloFontInstalled) {
            Write-Host "  [installed] MesloLGM Nerd Font via oh-my-posh" -ForegroundColor Green
            exit 0
        }
    } catch {
        Write-Warning "oh-my-posh font install failed: $_. Falling back to direct Nerd Fonts download."
    }
}

Write-Host "  Downloading Meslo.zip from Nerd Fonts releases..." -ForegroundColor Gray
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12

$tempRoot = Join-Path ([System.IO.Path]::GetTempPath()) ("nerd-fonts-meslo-" + [guid]::NewGuid().ToString('N'))
$zipPath = Join-Path $tempRoot 'Meslo.zip'
$extractDir = Join-Path $tempRoot 'extracted'
$userFontsDir = Join-Path $env:LOCALAPPDATA 'Microsoft\Windows\Fonts'
$regPath = 'HKCU:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Fonts'

try {
    New-Item -ItemType Directory -Path $extractDir -Force | Out-Null
    New-Item -ItemType Directory -Path $userFontsDir -Force | Out-Null
    if (-not (Test-Path $regPath)) {
        New-Item -Path $regPath -Force | Out-Null
    }

    Invoke-WebRequest -Uri 'https://github.com/ryanoasis/nerd-fonts/releases/latest/download/Meslo.zip' -OutFile $zipPath -UseBasicParsing
    Expand-Archive -Path $zipPath -DestinationPath $extractDir -Force

    $fontFiles = Get-ChildItem -Path $extractDir -Filter 'MesloLGMNerdFont*.ttf' -Recurse
    if (-not $fontFiles) {
        throw "No MesloLGMNerdFont*.ttf files found inside Meslo.zip."
    }

    foreach ($font in $fontFiles) {
        $destFile = Join-Path $userFontsDir $font.Name
        Copy-Item -Path $font.FullName -Destination $destFile -Force
        $regName = "$($font.BaseName) (TrueType)"
        Set-ItemProperty -Path $regPath -Name $regName -Value $destFile
    }

    Write-Host "  [installed] $($fontFiles.Count) MesloLGM Nerd Font files into $userFontsDir" -ForegroundColor Green
} finally {
    if (Test-Path $tempRoot) {
        Remove-Item -Path $tempRoot -Recurse -Force -ErrorAction SilentlyContinue
    }
}
