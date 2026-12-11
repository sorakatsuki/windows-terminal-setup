# ============================================================
#  POWERSHELL PROFILE — Windows 11 Terminal Setup
# ============================================================

# ── Environment ─────────────────────────────────────────────
if (-not $env:EDITOR) { $env:EDITOR = 'code' }
if (-not $env:VISUAL) { $env:VISUAL = 'code' }
if (-not $env:PAGER)  { $env:PAGER  = 'bat --paging=always' }

# ── Prompt Theme (Starship with Oh My Posh fallback) ────────
if (Get-Command starship -ErrorAction SilentlyContinue) {
    Invoke-Expression (&starship init powershell)
} elseif (Get-Command oh-my-posh -ErrorAction SilentlyContinue) {
    $ompTheme = "$env:USERPROFILE\.oh-my-posh\themes\catppuccin_mocha.omp.json"
    if (Test-Path $ompTheme) {
        oh-my-posh init pwsh --config $ompTheme | Invoke-Expression
    } else {
        oh-my-posh init pwsh | Invoke-Expression
    }
}

# ── Imports ─────────────────────────────────────────────────
foreach ($module in @('Terminal-Icons', 'posh-git', 'PSFzf', 'z')) {
    if (Get-Module -ListAvailable -Name $module) {
        Import-Module $module
    }
}

# ── PSReadLine Configuration ────────────────────────────────
if (Get-Module -ListAvailable -Name PSReadLine) {
    Import-Module PSReadLine

    try {
        Set-PSReadLineOption -PredictionSource HistoryAndPlugin
        Set-PSReadLineOption -PredictionViewStyle ListView      # Show list instead of inline
        Set-PSReadLineOption -EditMode Windows
        Set-PSReadLineOption -BellStyle None
        Set-PSReadLineOption -Colors @{
            Command          = '#89B4FA'
            Parameter        = '#94E2D5'
            String           = '#A6E3A1'
            Operator         = '#F38BA8'
            Variable         = '#CBA6F7'
            Comment          = '#6C7086'
            InlinePrediction = '#6C7086'
            ListPrediction   = '#6C7086'
        }
    } catch {}

    # Key bindings
    Set-PSReadLineKeyHandler -Key Tab             -Function MenuComplete
    Set-PSReadLineKeyHandler -Key UpArrow         -Function HistorySearchBackward
    Set-PSReadLineKeyHandler -Key DownArrow       -Function HistorySearchForward
    Set-PSReadLineKeyHandler -Key Ctrl+d          -Function DeleteCharOrExit
    Set-PSReadLineKeyHandler -Key Ctrl+LeftArrow  -Function BackwardWord
    Set-PSReadLineKeyHandler -Key Ctrl+RightArrow -Function ForwardWord
    Set-PSReadLineKeyHandler -Key Ctrl+Backspace  -Function BackwardKillWord
    Set-PSReadLineKeyHandler -Key Ctrl+z          -Function Undo
    Set-PSReadLineKeyHandler -Key Alt+d           -Function KillWord

    # Smart quotes/brackets
    Set-PSReadLineKeyHandler -Key '"', "'" `
        -BriefDescription SmartInsertQuote `
        -LongDescription "Insert matching quotes" `
        -ScriptBlock {
            param($key, $arg)
            $line = $null
            $cursor = $null
            [Microsoft.PowerShell.PSConsoleReadLine]::GetBufferState([ref]$line, [ref]$cursor)
            if ($line.Length -gt $cursor -and $line[$cursor] -eq $key.KeyChar) {
                [Microsoft.PowerShell.PSConsoleReadLine]::SetCursorPosition($cursor + 1)
            } else {
                [Microsoft.PowerShell.PSConsoleReadLine]::Insert("$($key.KeyChar)" * 2)
                [Microsoft.PowerShell.PSConsoleReadLine]::SetCursorPosition($cursor + 1)
            }
        }
}

# ── PSFzf Configuration ─────────────────────────────────────
if (Get-Command Set-PsFzfOption -ErrorAction SilentlyContinue) {
    Set-PsFzfOption -PSReadlineChordProvider 'Ctrl+f'       # Fuzzy find files
    Set-PsFzfOption -PSReadlineChordReverseHistory 'Ctrl+r' # Fuzzy history search
}

# ── Aliases & Functions ─────────────────────────────────────

# Better ls with eza
if (Get-Command eza -ErrorAction SilentlyContinue) {
    function ll  { eza -la --icons --git --group-directories-first @args }
    function ls  { eza --icons --group-directories-first @args }
    function lt  { eza --tree --icons --level=2 @args }
    function lta { eza --tree --icons --level=3 --all @args }
}

# Better cat
if (Get-Command bat -ErrorAction SilentlyContinue) {
    function cat { bat @args }
}

# Git shortcuts
function gs   { git status }
function ga   { git add @args }
function gc   { git commit -m @args }
function gca  { git commit --amend @args }
function gp   { git push @args }
function gpl  { git pull @args }
function gco  { git checkout @args }
function gcb  { git checkout -b @args }
function gb   { git branch @args }
function gl   { git log --oneline --graph --decorate --all @args }
function gd   { git diff @args }
function gds  { git diff --staged @args }
function grb  { git rebase @args }
function gst  { git stash @args }
function gstp { git stash pop }

# Navigation
function ..   { Set-Location .. }
function ...  { Set-Location ../.. }
function .... { Set-Location ../../.. }
function ~    { Set-Location $HOME }

# Quick access
function desk { Set-Location "$HOME\Desktop" }
function docs { Set-Location "$HOME\Documents" }
function dl   { Set-Location "$HOME\Downloads" }
function dev  {
    $target = if ($env:DEV_DIR) { $env:DEV_DIR } else { "$HOME\dev" }
    Set-Location $target
}

# System
function which  { Get-Command @args | Select-Object -ExpandProperty Source }
function reload { . $PROFILE }
function ep     { & $env:EDITOR $PROFILE }

# Get public IP
function myip   { (Invoke-RestMethod https://api.ipify.org?format=json).ip }

# Get local IPs
function localip {
    Get-NetIPAddress -AddressFamily IPv4 |
        Where-Object { $_.InterfaceAlias -notlike "*Loopback*" } |
        Select-Object InterfaceAlias, IPAddress |
        Format-Table -AutoSize
}

# Empty recycle bin
function emptybin { Clear-RecycleBin -Force }

# Create dir and cd into it
function mkcd {
    param([string]$path)
    New-Item -ItemType Directory -Path $path -Force | Out-Null
    Set-Location $path
}

# Find files by name
function ff {
    param([string]$name)
    fd $name
}

# Grep with ripgrep
function ripgrep { rg @args }

# Quick system info
function sysinfo {
    $os   = (Get-CimInstance Win32_OperatingSystem)
    $cpu  = (Get-CimInstance Win32_Processor).Name
    $ram  = [math]::Round($os.TotalVisibleMemorySize / 1MB, 1)
    $free = [math]::Round($os.FreePhysicalMemory / 1MB, 1)
    Write-Host ""
    Write-Host "  OS:  $($os.Caption)" -ForegroundColor Cyan
    Write-Host "  CPU: $cpu" -ForegroundColor Yellow
    Write-Host "  RAM: $free GB free / $ram GB total" -ForegroundColor Green
    Write-Host ""
}

# Extract any archive type
function extract {
    param([string]$file)
    switch ([System.IO.Path]::GetExtension($file)) {
        ".zip"    { Expand-Archive $file -DestinationPath . }
        ".tar.gz" { tar -xzvf $file }
        ".tar"    { tar -xvf $file }
        ".7z"     { 7z x $file }
        default   { Write-Host "Unknown archive type" -ForegroundColor Red }
    }
}

# HTTP status check
function check {
    param([string]$url)
    $r = Invoke-WebRequest -Uri $url -Method Head -UseBasicParsing
    Write-Host "$($r.StatusCode) - $url" -ForegroundColor $(if ($r.StatusCode -eq 200) { 'Green' } else { 'Red' })
}

# Open current folder in Explorer
function here { explorer . }

# Show PATH entries one per line
function path { $env:PATH -split ';' | Where-Object { $_ } | Sort-Object }

# Tail a file (like Unix tail -f)
function tail {
    param([string]$file, [int]$lines = 20)
    Get-Content $file -Tail $lines -Wait
}

# ── Completions ─────────────────────────────────────────────

# winget completions
if (Get-Command winget -ErrorAction SilentlyContinue) {
    Register-ArgumentCompleter -Native -CommandName winget -ScriptBlock {
        param($wordToComplete, $commandAst, $cursorPosition)
        [Console]::InputEncoding = [Console]::OutputEncoding = $OutputEncoding = [System.Text.Utf8Encoding]::new()
        $Local:word = $wordToComplete.Replace('"', '""')
        $Local:ast = $commandAst.ToString().Replace('"', '""')
        winget complete --word="$Local:word" --commandline "$Local:ast" --position $cursorPosition |
            ForEach-Object {
                [System.Management.Automation.CompletionResult]::new($_, $_, 'ParameterValue', $_)
            }
    }
}

# dotnet completions
if (Get-Command dotnet -ErrorAction SilentlyContinue) {
    Register-ArgumentCompleter -Native -CommandName dotnet -ScriptBlock {
        param($commandName, $wordToComplete, $cursorPosition)
        dotnet complete --position $cursorPosition "$wordToComplete" |
            ForEach-Object {
                [System.Management.Automation.CompletionResult]::new($_, $_, 'ParameterValue', $_)
            }
    }
}

# npm completions
if (Get-Command npm -ErrorAction SilentlyContinue) {
    Register-ArgumentCompleter -Native -CommandName npm -ScriptBlock {
        param($wordToComplete, $commandAst, $cursorPosition)
        $completions = npm completion -- $wordToComplete 2>$null
        $completions | ForEach-Object {
            [System.Management.Automation.CompletionResult]::new($_, $_, 'ParameterValue', $_)
        }
    }
}

# ── Startup System Dashboard ────────────────────────────────
if (Get-Command fastfetch -ErrorAction SilentlyContinue) {
    fastfetch
} else {
    Write-Host ""
    Write-Host "  PowerShell $($PSVersionTable.PSVersion)  •  $(Get-Date -Format 'dddd, MMMM d')" -ForegroundColor DarkGray
    Write-Host ""
}

# ── SSH Agent (user-space, no Windows service required) ─────
# Uses Git for Windows' ssh-agent.exe — works even when the
# OpenSSH Agent Windows service is disabled (error 1058).
function Start-SshAgent {
    try {
        # Locate Git's bundled ssh-agent (doesn't need the Windows service)
        $gitBin = Split-Path (Get-Command git -ErrorAction Stop).Source
        $gitSsh = Join-Path $gitBin "..\usr\bin\ssh-agent.exe"
        if (-not (Test-Path $gitSsh)) { $gitSsh = "ssh-agent" }

        # Load previously saved agent environment
        $agentEnvFile = "$env:USERPROFILE\.ssh\agent.env"
        if (Test-Path $agentEnvFile) {
            Get-Content $agentEnvFile | Where-Object { $_ -match "^(SSH_AUTH_SOCK|SSH_AGENT_PID)=" } |
                ForEach-Object {
                    $parts = $_ -split "=", 2
                    [System.Environment]::SetEnvironmentVariable($parts[0], $parts[1], "Process")
                }
        }

        # Check if a live agent process is already running
        $agentAlive = $env:SSH_AGENT_PID -and (Get-Process -Id ([int]$env:SSH_AGENT_PID) -ErrorAction SilentlyContinue)
        if (-not $agentAlive) {
            # Spawn a fresh user-space agent
            $output = & $gitSsh 2>&1
            $output | Where-Object { $_ -match "^(SSH_AUTH_SOCK|SSH_AGENT_PID)=([^;]+)" } |
                ForEach-Object {
                    $k = ($_ -split "=", 2)[0]
                    $v = (($_ -split "=", 2)[1] -split ";")[0]
                    [System.Environment]::SetEnvironmentVariable($k, $v, "Process")
                    "$k=$v"
                } | Set-Content $agentEnvFile -ErrorAction SilentlyContinue
        }

        # Add key silently if not already loaded
        $key = if ($env:SSH_KEY_PATH) { $env:SSH_KEY_PATH } else { "$env:USERPROFILE\.ssh\id_ed25519" }
        if ((Test-Path $key) -and ((& ssh-add -l 2>&1) -notmatch "SHA256")) {
            & ssh-add $key 2>&1 | Out-Null
        }
    } catch {
        # Silently skip if git or ssh-agent unavailable
    }
}
Start-SshAgent

# ── fnm (Node version manager) ──────────────────────────────
# Safe wrapper: fnm env output can contain a stray " in $env:PATH
# if any PATH entry was added with surrounding quotes. We sanitize it.
if (Get-Command fnm -ErrorAction SilentlyContinue) {
    try {
        fnm env --use-on-cd --shell powershell 2>&1 | ForEach-Object {
            # Skip lines that set PATH (we handle PATH separately below)
            if ($_ -notmatch '^\$env:PATH\s*=') {
                try { Invoke-Expression $_ } catch {}
            }
        }
        # Apply PATH from fnm separately, stripping any stray surrounding quotes
        $fnmPath = fnm env --shell powershell 2>&1 |
            Where-Object { $_ -match '^\$env:PATH\s*=' } |
            Select-Object -First 1
        if ($fnmPath) {
            $pathVal = ($fnmPath -replace '^\$env:PATH\s*=\s*"', '') -replace '""\s*$', '' -replace '""', ''
            $env:PATH = $pathVal
        }
    } catch {}
}

# ── Local Overrides (untracked, machine-specific) ───────────
$localProfile = Join-Path (Split-Path $PROFILE -Parent) 'profile.local.ps1'
if (Test-Path $localProfile) {
    . $localProfile
}
