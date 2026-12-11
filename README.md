# Windows Terminal & PowerShell 7 Setup

A portable, Catppuccin Mocha–themed Windows 11 terminal environment featuring **Windows Terminal**, **PowerShell 7**, **Starship** (with an **Oh My Posh** fallback), modern CLI replacements (`eza`, `bat`, `fzf`, `fd`, `ripgrep`, `delta`, `fastfetch`), and an idempotent installer.

Machine-specific profiles, personal info, credentials, and SSH keys are excluded and kept in untracked local override files.

## Repository Structure

```text
windows-terminal-setup/
├── install.ps1                              # Idempotent installer & backup script
├── git/
│   └── .gitconfig.template                  # Generalized Git + delta configuration
├── powershell/
│   ├── Microsoft.PowerShell_profile.ps1     # Portable PowerShell 7 profile
│   ├── powershell.config.json               # RemoteSigned execution policy
│   └── profile.local.example.ps1            # Template for private local overrides
├── prompt/
│   ├── starship.toml                        # Primary PowerShell prompt theme
│   └── themes/
│       └── catppuccin_mocha.omp.json        # Oh My Posh fallback theme
└── windows-terminal/
    └── settings.json                        # Catppuccin Mocha + MesloLGM Nerd Font settings
```

## Quick Start

```powershell
git clone https://github.com/sorakatsuki/windows-terminal-setup.git
cd windows-terminal-setup
.\install.ps1
```

If scripts are blocked on a fresh machine, run:

```powershell
pwsh -ExecutionPolicy Bypass -File .\install.ps1
```

### Installer Flags

| Flag | Description |
| :--- | :--- |
| `-SkipPackages` | Skip installing CLI tools (`winget`) and Nerd Fonts |
| `-SkipModules` | Skip installing PowerShell modules |
| `-InstallGitConfig` | Back up `~/.gitconfig` and copy `git/.gitconfig.template` |
| `-Force` | Overwrite destination files even if contents are identical |

## Included Highlights

### Windows Terminal (`windows-terminal/settings.json`)
- **Theme**: Catppuccin Mocha color scheme, acrylic background (`opacity: 92`), bar cursor, hidden scrollbar, Atlas rendering engine.
- **Font**: `MesloLGM Nerd Font` (size `11`).
- **Profiles**: Portable defaults for **PowerShell 7**, **Command Prompt**, and **Windows PowerShell** (WSL and Visual Studio profiles are auto-detected locally by Windows Terminal).
- **Keybindings**:
  - `Ctrl+C` / `Ctrl+V`: Copy / Paste
  - `Ctrl+T` / `Ctrl+W`: New Tab / Close Tab
  - `Ctrl+Tab` / `Ctrl+Shift+Tab`: Next / Previous Tab
  - `Ctrl+Shift+F`: Find text
  - `Alt+Shift+D`: Duplicate pane
  - `Alt+Arrow`: Move pane focus
  - `Alt+Shift+Left` / `Alt+Shift+Right`: Resize pane

### PowerShell Profile (`powershell/Microsoft.PowerShell_profile.ps1`)
- **Prompt**: Initializes **Starship** (`~/.config/starship.toml`), falling back to **Oh My Posh** (`~/.oh-my-posh/themes/catppuccin_mocha.omp.json`).
- **Modules**: Safely loads `Terminal-Icons`, `posh-git`, `PSFzf`, `z`, and `PSReadLine` (with `HistoryAndPlugin` `ListView` predictions, Catppuccin Mocha syntax colors, and smart quote insertion).
- **PSFzf**: `Ctrl+F` fuzzy file finder, `Ctrl+R` fuzzy command history search.
- **CLI & Utility Functions**:
  - Files & search: `ls`, `ll`, `lt`, `lta` (`eza`), `cat` (`bat`), `ff` (`fd`), `ripgrep` (`rg`)
  - Git shortcuts: `gs`, `ga`, `gc`, `gca`, `gp`, `gpl`, `gco`, `gcb`, `gb`, `gl`, `gd`, `gds`, `grb`, `gst`, `gstp`
  - Navigation: `..`, `...`, `....`, `~`, `desk`, `docs`, `dl`, `dev` (honors `$env:DEV_DIR`)
  - System helpers: `which`, `reload`, `ep`, `myip`, `localip`, `emptybin`, `mkcd`, `sysinfo`, `extract`, `check`, `here`, `path`, `tail`
- **Completions**: Native argument completers for `winget`, `dotnet`, and `npm`.
- **User-Space SSH Agent**: Starts Git for Windows' `ssh-agent.exe` without requiring the Windows OpenSSH service and loads `$env:SSH_KEY_PATH` (defaulting to `~/.ssh/id_ed25519`) if present.
- **Node (`fnm`)**: Safe `fnm env` loader that strips stray PATH quotes.

### Git Template (`git/.gitconfig.template`)
Configures `delta` side-by-side diffs with line numbers, `diff3` merge conflicts, `main` default branch, performance filesystem flags (`fscache`, `fsmonitor`), and aliases (`lg`, `undo`, `unstage`).

After passing `-InstallGitConfig`, set your identity:

```powershell
git config --global user.name "Your Name"
git config --global user.email "you@example.com"
```

## Keeping Secrets & Machine Config Out of Git

The PowerShell profile automatically sources `profile.local.ps1` from your PowerShell profile directory (`$HOME\Documents\PowerShell\profile.local.ps1`). Put private API tokens, `$env:DEV_DIR`, `$env:SSH_KEY_PATH`, and machine-specific aliases there—`*.local.ps1` and `.gitconfig` are ignored by `.gitignore`.
