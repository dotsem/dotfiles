# dotfiles

Personal dotfiles repository managed via GNU Stow for Linux workstations

The primary daily driver environment utilizes the **Niri** scrollable-tiling Wayland compositor paired with the **Noctalia** desktop shell and the **Fish** interactive shell. Legacy configurations for **Hyprland** and **DankMaterialShell (DMS)** remain retained in-tree for compatibility and reference purposes for idk how long.

It also includes my wallpapers ([check them out](#wallpapers))

## Tech Stack & Architecture

### Core Daily Driver

- **Compositor**: [Niri](https://github.com/YaLTeR/niri) (dynamic scrollable-tiling Wayland compositor)
- **Desktop Shell & System UI**: [Noctalia](https://github.com/noctalia-dev/noctalia) (panels, app launcher, clipboard manager, control center, dynamic theme coordinator, and wallpaper daemon)
- **Interactive Shell**: [Fish Shell](https://fishshell.com/)
- **Terminal Emulator**: [Alacritty](https://alacritty.org/)
- **FastFetch**: (very important)

### Package Status & Deprecation Roadmap

| Package Directory | Lifecycle State | Target Description |
| :--- | :--- | :--- |
| `linux/niri` | **Active** | Primary scrollable Wayland compositor config and keybindings |
| `linux/noctalia` | **Active** | Primary desktop UI shell, launcher, and wallpaper management |
| `shared/fish` | **Active** | Interactive shell configuration, custom functions, and abbreviations |
| `shared/alacritty` | **Active** | Primary GPU-accelerated terminal configuration |
| `shared/zed`, `shared/nvim` | **Active** | Editor settings and preferences |
| `linux/wireplumber` | **Active** | PipeWire audio endpoints and channel configuration |
| `shared/wallpapers` | **Active** | Curated high-resolution wallpapers deployed to `~/Pictures/wallpapers` |
| `shared/fastfetch`, `shared/btop` | **Active** | System telemetry and hardware monitoring configurations |
| `linux/hypr` | **Legacy** | Hyprland compositor configurations, scripts, and monitor profiles |
| `linux/dms` | **Legacy** | DankMaterialShell plugins, hooks, and themes |
| `windows/leopardwm`, `windows/autohotkey` | **Active** | Niri keybinds on Windows: LeopardWM scrolling tiling plus AutoHotkey launch binds |
| `windows/yasb` | **Active** | Noctalia-style top bar with LeopardWM workspace pills |
| `macos/karabiner` | **Active** | Left Ctrl ↔ fn on the built-in keyboard. Stow with `./restow.sh shared macos` |
| `macos/omniwm` | **Active** | OmniWM (niri-style tiling) settings and Left-Option keybinds mirroring `linux/niri` |
| `macos/linearmouse` | **Active** | Fixed 3 lines per mouse wheel notch, no scroll or pointer acceleration (trackpad untouched) |
| `windows/wsl` | **Active** | `.wslconfig`: keeps the WSL distro running so new terminals start warm |
| `windows/alacritty` | **Active** | Windows overlay that imports `shared/alacritty` and opens WSL |
| `linux/i3`, `linux/waybar` | **Legacy** | Historical X11 and Wayland status bar configurations |

> **Legacy Notice**: Hyprland (`hypr`) and DankMaterialShell (`dms`) configurations are actively preserved alongside the current stack to allow fallback testing and configuration reference. No deprecation or removal date has been set.

## Getting Started

### Prerequisites

Ensure the required core packages and runtimes are present on the host system:

- CachyOS / Arch Linux base installation
- GNU Stow (`pacman -S stow`, or declared in nix-config on NixOS)
- Niri, Noctalia, and Fish
- Alacritty, Starship, Zoxide, FNM, Atuin, Eza
- PipeWire and WirePlumber

### Profiles

Packages are GNU Stow packages targeting `$HOME`, grouped by where they apply:

| Profile | Contents | Deployed on |
| :--- | :--- | :--- |
| `shared/` | fish, bash, git, nvim, zed, lf, btop, fastfetch, alacritty, claude, codex, t3, wallpapers | every Linux host, including WSL |
| `linux/` | niri, noctalia, gtk, wireplumber, legacy configs | Linux desktops |
| `windows/` | leopardwm, autohotkey, yasb, alacritty overlay, wsl | native Windows, through `install.ps1` |

On NixOS the `dotfiles-setup` service in [nix-config](https://github.com/dotsem/nix-config) clones this repo and stows the right profiles per host.

### Installation & Deployment

#### Linux / WSL

1. Clone repository to the standard dotfiles directory:
   ```bash
   git clone https://github.com/dotsem/dotfiles.git ~/.dotfiles
   cd ~/.dotfiles
   ```

2. Stow the packages you want, per profile:
   ```bash
   # shell and tools (also what WSL needs)
   stow -d shared -t ~ fish alacritty fastfetch btop

   # desktop: window management, audio, themes and wallpapers
   stow -d linux -t ~ niri noctalia wireplumber gtk fontconfig wallpapers
   ```

To unlink any package at any point:
```bash
stow -d <profile> -t ~ -D <package_name>
```

#### Windows

Native Windows runs LeopardWM, AutoHotkey v2, Yasb and Alacritty (`winget install AmN.yasb` for the bar); the shell is fish inside WSL (NixOS-WSL, host `weasel` in nix-config).

```powershell
git clone https://github.com/dotsem/dotfiles.git $HOME\.dotfiles
cd $HOME\.dotfiles
.\install.ps1 -WhatIf   # preview
.\install.ps1
```

`install.ps1` links `windows/*` plus the Windows-safe shared packages (alacritty, claude, fastfetch, zed) into your user folder; zed goes to `%APPDATA%\Zed`. Without Developer Mode it copies them instead; rerun it after pulling. Anything already in the way is renamed to `*.bak-<timestamp>`. `.wslconfig` is always copied, since WSL ignores a symlinked one; run `wsl --shutdown` after it changes.

It also runs `install-fonts.ps1`, which installs JetBrainsMono Nerd Font (Alacritty, Yasb), FiraCode Nerd Font and MesloLGS NF (Zed) for the current user, no admin needed. Downloads are pinned and checked against SHA-256 hashes; skip it with `-NoFonts`.

## Wallpapers

Things I collected across the years. Shout-out to discord & [wallhaven](https://wallhaven.cc/)

| Preview | Metadata & Description |
| :--- | :--- |
| <img src="shared/wallpapers/Pictures/wallpapers/wallhaven-je9wow_1920x1080.png" width="420" alt="Salisbury Cathedral from the Bishop's Grounds" /> | **Salisbury Cathedral from the Bishop's Grounds**<br>**Artist**: John Constable<br>**Resolution**: 1920x1080 |
| <img src="shared/wallpapers/Pictures/wallpapers/trying-to-find-the-window-class-of-this-pop-up-doesnt-v0-keoow5nnp9kh1.webp" width="420" alt="Autumn Lake & Mountain Cliff" /> | **Autumn Lake & Mountain Cliff**<br>**Theme**: Alpine lake reflection (Ayu dark palette)<br>**Resolution**: 5967x3978 (Ultra HD) |
| <img src="shared/wallpapers/Pictures/wallpapers/wallhaven-8g333k.png" width="420" alt="Renaissance Cloister Courtyard" /> | **Renaissance Cloister Courtyard**<br>**Style**: Classical architectural courtyard oil painting<br>**Resolution**: 4921x2768 (5K) |
| <img src="shared/wallpapers/Pictures/wallpapers/Cathedral.jpg" width="420" alt="Gothic Cathedral Facade" /> | **Gothic Cathedral Facade**<br>**Style**: Atmospheric Gothic cathedral architecture<br>**Resolution**: 3840x2304 (4K) |
| <img src="shared/wallpapers/Pictures/wallpapers/Bierstadt_-_Mount_Baker__Washington.jpg" width="420" alt="Mount Baker, Washington" /> | **Mount Baker, Washington**<br>**Artist**: Albert Bierstadt<br>**Resolution**: 2052x1440 |
| <img src="shared/wallpapers/Pictures/wallpapers/wallhaven-3qrdr6.jpg" width="420" alt="The Fortress of Sonnenstein above Pirna" /> | **The Fortress of Sonnenstein above Pirna**<br>**Artist**: Bernardo Bellotto<br>**Resolution**: 4421x2500 (4K) |
| <img src="shared/wallpapers/Pictures/wallpapers/wallhaven-wyv9qx.jpg" width="420" alt="Historic Harbor with Galleons" /> | **Historic Harbor with Galleons**<br>**Artist**: Darek Zabrocki<br>**Resolution**: 2560x1440 (QHD) |
| <img src="shared/wallpapers/Pictures/wallpapers/4vztk5m7p9651.jpg" width="420" alt="Sunlight Through Misty Autumn Forest" /> | **Sunlight Through Misty Autumn Forest**<br>**Style**: Autumn tree canopy with morning light rays<br>**Resolution**: 3840x2160 (4K UHD) |
| <img src="shared/wallpapers/Pictures/wallpapers/wp14588072-knocked-loose-desktop-wallpapers.jpg" width="420" alt="Knocked Loose - Deep Forest Neon Cross" /> | **Knocked Loose - Neon Cross**<br>**Album**: *You Won't Go Before You're Supposed To*<br>**Resolution**: 3000x1500<br> |
