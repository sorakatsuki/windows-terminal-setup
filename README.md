# Windows Terminal & PowerShell 7 Setup

A portable, Catppuccin Mocha–themed Windows 11 terminal setup with **Windows Terminal**, **PowerShell 7**, **Starship** (and **Oh My Posh** fallback), modern CLI tools (`eza`, `bat`, `fzf`, `fd`, `ripgrep`, `delta`, `fastfetch`), and automated install scripts.

---

## Quick Start (1 Command)

### Fresh Windows 11 (no Git or PowerShell 7 needed)

Open **PowerShell** (or **Windows Terminal**) and run:

```powershell
irm https://raw.githubusercontent.com/sorakatsuki/windows-terminal-setup/main/bootstrap.ps1 | iex
```

This downloads the repo to `$HOME\windows-terminal-setup`, installs all required CLI tools, **MesloLGM Nerd Font**, and PowerShell 7 modules, backs up any existing configs, deploys the new ones, and runs a health check. **Restart Windows Terminal** when it finishes.

### Already Have Git?

```powershell
git clone https://github.com/sorakatsuki/windows-terminal-setup.git "$HOME\windows-terminal-setup"
powershell -ExecutionPolicy Bypass -File "$HOME\windows-terminal-setup\install.ps1"
```

### Optional Next Steps (After Restarting Windows Terminal)

- **Apply the included Git + `delta` config** (not applied by default so your existing `~/.gitconfig` is untouched):
  ```powershell
  cd "$HOME\windows-terminal-setup"
  .\install.ps1 -SkipPackages -SkipFonts -SkipModules -InstallGitConfig
  git config --global user.name "Your Name"
  git config --global user.email "you@example.com"
  ```
- **Also install VS Code** (the default `$env:EDITOR` / `$env:VISUAL`):
  ```powershell
  .\install.ps1 -IncludeVSCode
  ```
- **Add private tokens or local aliases**: Edit `$HOME\Documents\PowerShell\profile.local.ps1` (created automatically on first install and ignored by Git).

---

## Installer Options (`install.ps1`)

| Flag | Description |
| :--- | :--- |
| `-PackageManager <Auto\|Winget\|Scoop>` | Package manager for CLI tools (`Auto` prefers `winget` with `scoop` fallback) |
| `-SkipPackages` | Skip running `scripts\install-tools.ps1` |
| `-SkipFonts` | Skip running `scripts\install-fonts.ps1` |
| `-SkipModules` | Skip running `scripts\install-modules.ps1` |
| `-SkipVerify` | Skip running `scripts\verify-setup.ps1` at the end |
| `-IncludeVSCode` | Also install Visual Studio Code (`Microsoft.VisualStudioCode`) |
| `-InstallGitConfig` | Back up `~/.gitconfig` and copy `git/.gitconfig.template` |
| `-Force` | Overwrite destination files, fonts, and modules even if already present |

## Standalone Scripts

Each phase under `scripts\` can also be run on its own:

```powershell
# 1. Install all required CLI tools (add -IncludeVSCode if you want VS Code too)
.\scripts\install-tools.ps1

# 2. Install MesloLGM Nerd Font (uses oh-my-posh or downloads directly from Nerd Fonts)
.\scripts\install-fonts.ps1

# 3. Install PowerShell 7 modules (auto-delegates to pwsh if invoked from Windows PowerShell)
.\scripts\install-modules.ps1

# 4. Verify tools, fonts, modules, and deployed config files (read-only)
.\scripts\verify-setup.ps1
```

---

## What's Included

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

### Required Tools

| Tool | Role | Winget ID | Scoop Package |
| :--- | :--- | :--- | :--- |
| **Git** | Version control & bundled user-space `ssh-agent` | `Git.Git` | `git` |
| **PowerShell 7** | Primary shell (`pwsh`) | `Microsoft.PowerShell` | `pwsh` |
| **Windows Terminal** | Terminal emulator (`wt`) | `Microsoft.WindowsTerminal` | `windows-terminal` (`extras`) |
| **Starship** | Primary prompt | `Starship.Starship` | `starship` |
| **Oh My Posh** | Fallback prompt & Nerd Font installer | `JanDeDobbeleer.OhMyPosh` | `oh-my-posh` |
| **eza** | Modern `ls` / tree (`ls`, `ll`, `lt`, `lta`) | `eza-community.eza` | `eza` |
| **bat** | Syntax-highlighted `cat` / `$env:PAGER` | `sharkdp.bat` | `bat` |
| **fzf** | Fuzzy finder (`PSFzf` `Ctrl+F` / `Ctrl+R`) | `junegunn.fzf` | `fzf` |
| **fd** | Fast file finder (`ff`) | `sharkdp.fd` | `fd` |
| **ripgrep** | Fast text search (`rg` / `ripgrep`) | `BurntSushi.ripgrep.MSVC` | `ripgrep` |
| **delta** | Side-by-side Git pager | `dandavison.delta` | `delta` |
| **fastfetch** | Startup system info banner | `Fastfetch-cli.Fastfetch` | `fastfetch` |
| **fnm** | Fast Node.js version manager | `Schniz.fnm` | `fnm` |
| **7-Zip** | Archive extraction for `.7z` in `extract` | `7zip.7zip` | `7zip` |
| **VS Code** *(optional)* | Default `$env:EDITOR` / `$env:VISUAL` (`-IncludeVSCode`) | `Microsoft.VisualStudioCode` | `vscode` (`extras`) |

---

## Repository Structure

```text
windows-terminal-setup/
├── bootstrap.ps1                            # One-line bootstrapper (irm ... | iex)
├── install.ps1                              # End-to-end installer & backup script
├── scripts/
│   ├── install-tools.ps1                    # Install CLI tools via winget (with scoop fallback)
│   ├── install-fonts.ps1                    # Install MesloLGM Nerd Font
│   ├── install-modules.ps1                  # Install PowerShell 7 modules
│   └── verify-setup.ps1                     # Read-only health check for tools, fonts, modules, configs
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
