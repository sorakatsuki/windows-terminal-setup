# ============================================================
#  LOCAL POWERSHELL OVERRIDES (NOT TRACKED IN GIT)
# ============================================================
# Copy this file to:
#   $HOME\Documents\PowerShell\profile.local.ps1
#
# Use it for private environment variables, API keys, custom
# paths, and machine-specific aliases you do not want to commit.

# Custom development directory used by the `dev` function
# $env:DEV_DIR = "$HOME\projects"

# Custom SSH private key path loaded by Start-SshAgent
# $env:SSH_KEY_PATH = "$env:USERPROFILE\.ssh\id_ed25519"

# Private environment variables / credentials (keep out of Git!)
# [Environment]::SetEnvironmentVariable("MY_SERVICE_KEY", "<paste-value>", "Process")

# Machine-specific aliases or functions
# function work { Set-Location "D:\workspace" }
