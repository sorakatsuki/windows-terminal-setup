<#
.SYNOPSIS
    Installs the CLI tools required by this Windows Terminal & PowerShell setup.

.PARAMETER PackageManager
    Package manager to use: Auto (default; prefers winget with scoop fallback), Winget, or Scoop.

.PARAMETER IncludeVSCode
    Also install Visual Studio Code (default $env:EDITOR / $env:VISUAL and Git editor).

.PARAMETER SkipCoreApps
    Skip core apps (Git, PowerShell 7, Windows Terminal).
#>
[CmdletBinding()]
param(
    [ValidateSet('Auto', 'Winget', 'Scoop')]
    [string]$PackageManager = 'Auto',

    [switch]$IncludeVSCode,

    [switch]$SkipCoreApps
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

function Ensure-ScoopBucket {
    param([Parameter(Mandatory)][string]$Bucket)
    $buckets = & scoop bucket list 2>&1 | Out-String
    if ($buckets -notmatch "(?m)^\s*$([regex]::Escape($Bucket))\b") {
        Write-Host "  Adding scoop bucket '$Bucket'..." -ForegroundColor Gray
        & scoop bucket add $Bucket 2>&1 | Out-Null
    }
}

function Install-ViaWinget {
    param([Parameter(Mandatory)][string]$WingetId)
    & winget install --id $WingetId --exact --source winget --accept-package-agreements --accept-source-agreements --silent 2>&1 | Out-Null
    # 0 = installed; -1978335189 = APPINSTALLER_CLI_ERROR_UPDATE_NOT_APPLICABLE (already installed/up to date)
    return ($LASTEXITCODE -eq 0 -or $LASTEXITCODE -eq -1978335189)
}

function Install-ViaScoop {
    param(
        [Parameter(Mandatory)][string]$ScoopPkg,
        [string]$ScoopBucket
    )
    if ($ScoopBucket) {
        Ensure-ScoopBucket -Bucket $ScoopBucket
    }
    & scoop install $ScoopPkg 2>&1 | Out-Null
    return ($LASTEXITCODE -eq 0)
}

$catalog = @(
    @{ Name = 'Git';              Command = 'git';        WingetId = 'Git.Git';                  ScoopPkg = 'git';              ScoopBucket = '';       Core = $true;  Optional = $false },
    @{ Name = 'PowerShell 7';     Command = 'pwsh';       WingetId = 'Microsoft.PowerShell';     ScoopPkg = 'pwsh';             ScoopBucket = '';       Core = $true;  Optional = $false },
    @{ Name = 'Windows Terminal'; Command = 'wt';         WingetId = 'Microsoft.WindowsTerminal'; ScoopPkg = 'windows-terminal'; ScoopBucket = 'extras'; Core = $true;  Optional = $false },
    @{ Name = 'Starship';         Command = 'starship';   WingetId = 'Starship.Starship';        ScoopPkg = 'starship';         ScoopBucket = '';       Core = $false; Optional = $false },
    @{ Name = 'Oh My Posh';       Command = 'oh-my-posh'; WingetId = 'JanDeDobbeleer.OhMyPosh';  ScoopPkg = 'oh-my-posh';       ScoopBucket = '';       Core = $false; Optional = $false },
    @{ Name = 'eza';              Command = 'eza';        WingetId = 'eza-community.eza';        ScoopPkg = 'eza';              ScoopBucket = '';       Core = $false; Optional = $false },
    @{ Name = 'bat';              Command = 'bat';        WingetId = 'sharkdp.bat';              ScoopPkg = 'bat';              ScoopBucket = '';       Core = $false; Optional = $false },
    @{ Name = 'fzf';              Command = 'fzf';        WingetId = 'junegunn.fzf';             ScoopPkg = 'fzf';              ScoopBucket = '';       Core = $false; Optional = $false },
    @{ Name = 'fd';               Command = 'fd';         WingetId = 'sharkdp.fd';               ScoopPkg = 'fd';               ScoopBucket = '';       Core = $false; Optional = $false },
    @{ Name = 'ripgrep';          Command = 'rg';         WingetId = 'BurntSushi.ripgrep.MSVC';  ScoopPkg = 'ripgrep';          ScoopBucket = '';       Core = $false; Optional = $false },
    @{ Name = 'delta';            Command = 'delta';      WingetId = 'dandavison.delta';         ScoopPkg = 'delta';            ScoopBucket = '';       Core = $false; Optional = $false },
    @{ Name = 'fastfetch';        Command = 'fastfetch';  WingetId = 'Fastfetch-cli.Fastfetch';  ScoopPkg = 'fastfetch';        ScoopBucket = '';       Core = $false; Optional = $false },
    @{ Name = 'fnm';              Command = 'fnm';        WingetId = 'Schniz.fnm';               ScoopPkg = 'fnm';              ScoopBucket = '';       Core = $false; Optional = $false },
    @{ Name = '7-Zip';            Command = '7z';         WingetId = '7zip.7zip';                ScoopPkg = '7zip';             ScoopBucket = '';       Core = $false; Optional = $false },
    @{ Name = 'VS Code';          Command = 'code';       WingetId = 'Microsoft.VisualStudioCode'; ScoopPkg = 'vscode';         ScoopBucket = 'extras'; Core = $false; Optional = $true  }
)

$hasWinget = [bool](Get-Command winget -ErrorAction SilentlyContinue)
$hasScoop  = [bool](Get-Command scoop  -ErrorAction SilentlyContinue)

if ($PackageManager -eq 'Winget' -and -not $hasWinget) {
    throw "winget was requested but is not available on PATH."
}
if ($PackageManager -eq 'Scoop' -and -not $hasScoop) {
    throw "scoop was requested but is not available on PATH."
}
if ($PackageManager -eq 'Auto' -and -not $hasWinget -and -not $hasScoop) {
    throw "Neither winget nor scoop was found. Install App Installer (winget) or Scoop first."
}

$targets = $catalog | Where-Object {
    (-not $_.Core -or -not $SkipCoreApps) -and
    (-not $_.Optional -or $IncludeVSCode)
}

$installed = @()
$skipped   = @()
$failed    = @()

Write-Host "`n==> Checking and installing CLI tools (Manager: $PackageManager)" -ForegroundColor Cyan

foreach ($tool in $targets) {
    if (Get-Command $tool.Command -ErrorAction SilentlyContinue) {
        Write-Host "  [ok] $($tool.Name) already installed" -ForegroundColor DarkGray
        $skipped += $tool.Name
        continue
    }

    Write-Host "  Installing $($tool.Name)..." -ForegroundColor Gray
    $ok = $false

    switch ($PackageManager) {
        'Winget' {
            $ok = Install-ViaWinget -WingetId $tool.WingetId
        }
        'Scoop' {
            $ok = Install-ViaScoop -ScoopPkg $tool.ScoopPkg -ScoopBucket $tool.ScoopBucket
        }
        'Auto' {
            if ($hasWinget) {
                $ok = Install-ViaWinget -WingetId $tool.WingetId
            }
            if (-not $ok -and $hasScoop) {
                Write-Host "  Retrying $($tool.Name) via scoop..." -ForegroundColor DarkYellow
                $ok = Install-ViaScoop -ScoopPkg $tool.ScoopPkg -ScoopBucket $tool.ScoopBucket
            }
        }
    }

    if ($ok) {
        Write-Host "  [installed] $($tool.Name)" -ForegroundColor Green
        $installed += $tool.Name
    } else {
        Write-Warning "Failed to install $($tool.Name) (winget: $($tool.WingetId), scoop: $($tool.ScoopPkg))."
        $failed += $tool.Name
    }
}

Update-SessionPath

Write-Host "`nTool install summary: $($installed.Count) installed, $($skipped.Count) already present, $($failed.Count) failed." -ForegroundColor Cyan
if ($failed.Count -gt 0) {
    Write-Warning "Failed tools: $($failed -join ', ')"
    exit 1
}
