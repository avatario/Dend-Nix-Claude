# Old system → tempest: comparison list

Old = anna-s-h/dotfiles `main` (home-manager; hosts **solanum** = old desktop, **gor** = Steam Deck).
New = this repo (dendritic; host **tempest** = Minisforum MS-S1 MAX).

Status: ✅ already in tempest · 🟡 partly / different · ❌ missing (to decide)

(The tables show tempest BEFORE the import; see "Implemented" at the end for what changed.)

## Desktop and session

| Area | Old (solanum / gor) | New (tempest) | Status |
|---|---|---|---|
| Compositor | Hyprland from flake input (hyprlang config) | Hyprland 0.55.4 from nixpkgs, wrapped, Lua config | 🟡 |
| Bar / widgets | quickshell (`qs ipc` binds) | binds still call `qs ipc`, quickshell **not installed** | ❌ |
| Launcher | rofi | fuzzel | ✅ (replaced) |
| Idle / lock | hypridle | hypridle + hyprlock (10 min lock, 15 min screens off) | ✅ |
| Login | sddm (solanum), Jovian autostart (gor) | greetd + tuigreet | ✅ (replaced) |
| SteamOS mode | gor: Jovian, Steam autostart, desktopSession hyprland, decky-loader | Steam + gamescopeSession only | ❌ |
| Portals | gtk, xdgOpenUsePortal | hyprland + gtk | 🟡 (xdgOpenUsePortal missing) |
| GTK / Qt theme | gor: catppuccin-mocha GTK, qt=gtk | Rosé Pine Moon palette, GTK settings.ini | 🟡 |
| Colours | custom-mirage palette module | Rosé Pine Moon `colors` module | 🟡 (different palette) |
| Cursor | rose-pine-hyprcursor | rose-pine-hyprcursor + rose-pine-cursor | ✅ |
| Fonts | noto, cjk, font-awesome, source-han, open-sans, MesloLGS Nerd (mono) | noto, cjk, emoji, JetBrainsMono Nerd, symbols | 🟡 |
| Wayland env | NIXOS_OZONE_WL=1 | not set | ❌ |
| Removable media | udiskie, udisks2, gvfs | gvfs (via nas) | 🟡 |

## Shell and terminal

| Area | Old | New | Status |
|---|---|---|---|
| Terminal | foot + wezterm | foot | 🟡 (wezterm dropped) |
| Shell | zsh, autosuggest, highlight | zsh wrapper, p10k, fzf-tab, autosuggest, highlight | ✅ |
| History | zsh history **off** (size 0), atuin only | zsh history in XDG state **and** atuin | 🟡 (behaviour differs) |
| Aliases | grep/egrep/fgrep, `mount \| column -t`, top=btop, `gs`=git fetch+status | eza/bat/grep/nh aliases | 🟡 (mount, top, gs missing) |
| direnv / atuin / zoxide | direnv, atuin | direnv, atuin, zoxide | ✅ |
| File manager | yazi | yazi | ✅ |
| Editor | nixvim | nvim feature | ✅ |
| Git | sshCommand `~/keys/git-ssh`, defaultBranch main | not configured | ❌ |
| Rebuild helper | nh (gor) | nh in core (clean 14d / keep 5) | ✅ |

## Apps

| Area | Old | New | Status |
|---|---|---|---|
| Browser | Firefox + 11 addons + userChrome | Zen (no addons/policies) | 🟡 |
| Password manager | pass (store in dotfiles/private/passwords, clip 60 s) + keepassxc (+ browser addon) | none | ❌ |
| Notes | obsidian | obsidian (used in binds, not installed as a package) | 🟡 |
| Music | mpd (pipewire, `~/music/maintained`), mpd-mpris, rmpc (big config), spotdl | playerctl only | ❌ |
| Photos | digikam | none | ❌ |
| Video | mpv, vlc, obs-studio | none | ❌ |
| Chat | vesktop | none | ❌ |
| Creative | gimp3, krita, inkscape, aseprite, blender, blockbench, material-maker (custom pkg) | none | ❌ |
| Game dev | godot_4, ldtk, vscodium | none | ❌ |
| Gaming | steam (extest), protonup-qt, r2modman, prismlauncher + glfw3-minecraft, satisfactorymodmanager | steam, proton-ge, gamemode, gamescope, mangohud | 🟡 |
| Emulators | dolphin-emu, cemu, retroarch + tic80, waydroid | none | ❌ |
| Tools | btop, ripgrep, qbittorrent, filelight, qalculate-qt, antimicrox, cachix, devenv | btop (in binds), fastfetch, bat, eza, fzf | 🟡 |

## Hardware and network

| Area | Old | New | Status |
|---|---|---|---|
| GPU | nvidia | AMD gfx1151 + NPU + ROCm/LLM stack | ✅ (new hardware) |
| Keyboard | keymap module, QMK/VIA/Vial udev rules | keyboard feature exists, **not imported**; no QMK udev | ❌ |
| Controllers | hardware.steam-hardware, antimicrox | steam enabled (steam-hardware comes with it) | 🟡 |
| Headset dongle | btd700ctl flake (`rev = "main"`), `echo '4\nq\n' \| nix run` to connect | `btd700` feature: Rust CLI (`btd700 connect`, std only, own flake in `_rs/`), auto-connect on plug-in/login, PipeWire sink daemon, uaccess udev | ✅ (done) |
| Network debug | wireshark | none | ❌ |
| NAS | 4 CIFS automounts on 10.0.0.68 + DadNAS 10.0.0.12 under /mnt/NAS | `nas` feature: one share at /mnt/nas, unset | 🟡 |
| IPFS | kubo (disabled) | none | — (skip) |
| Remote builds | gor → 192.168.1.50 | none | — (tempest is the fast box) |

## Decisions (grilling, 2026-12-06)

| # | Topic | Decision |
|---|---|---|
| Q1 | SteamOS / Jovian | Skip for now (current Steam + gamescope stays) |
| Q2 | Password manager | Both: pass (store `$XDG_DATA_HOME/dotfiles/private/passwords`, clip 60 s, Wayland clipboard) and keepassxc |
| Q3 | Apps | All groups: media + desktop tools, creative (incl. material-maker port), game dev + gaming extras, emulators + peripherals (QMK/VIA/Vial udev, antimicrox, wireshark, waydroid) |
| Q4 | Shell history | atuin only (zsh writes no history file), like before |
| Q5 | Notifications / widgets | Port the 6 quickshell QML files, recoloured from the colors module; dead `qs ipc` binds → fuzzel (menu/search) and cliphist (clipboard) |
| Q6 | NAS | Old mounts as they were: //10.0.0.68/{Webscrape,Media,Backups,Sync} + DadNAS //10.0.0.12 under /mnt/NAS, root-only credential files on /persist |
| Q7 | Zen add-ons | Force-install by policy (all except Plasma Integration and Firefox Translations); no userChrome |
| Q8 | Mono font | MesloLGS Nerd Font everywhere + font-awesome, Source Han Sans/Serif, Open Sans |
| Q9 | Palette | Port custom-mirage into the colors module |
| Q10 | Music library | On the NAS: mpd reads /mnt/NAS/Media/music; mpd-mpris + rmpc with the old config |

Carried over without a question (obvious ports): obsidian package, digikam, git (defaultBranch main,
sshCommand `~/keys/git-ssh`, ~/keys preserved), aliases mount / top / gs, NIXOS_OZONE_WL=1,
portal xdgOpenUsePortal, udiskie + udisks2, spotdl.
Already done: BTD 700 / HDB 630 (`features/btd700`).

## Implemented (2026-12-06, after "go")

| Decision | Where |
|---|---|
| Q2 passwords | `features/passwords` (pass-wayland, keepassxc, gpg-agent + pinentry-qt, `pass-pick` on SUPER+B); KeePassXC autostarts on the SUPER+P workspace; store git-ignored |
| Q3 apps | `attrs/{desktop-apps,creative,game-dev,emulation,peripherals}`, gaming extras in `attrs/gaming` |
| Q4 history | `features/zsh`: no history file, atuin only; old aliases back |
| Q5 quickshell | `features/quickshell` (your 6 QML files + generated `Palette.qml`, in /etc/xdg/quickshell/default); clipboard = cliphist + fuzzel; menu / search = fuzzel; notifications bind removed |
| Q6 NAS | `system/nas` (any number of shares) + the 5 old mounts in `hosts/tempest/nas.nix` |
| Q7 Zen | `features/zen`: 9 add-ons force-installed by policy, KeePassXC native host |
| Q8 font | MesloLGS Nerd Font in theme, foot, fuzzel, hyprlock (+ font-awesome, Source Han, Open Sans) |
| Q9 palette | `system/systemTheme/colors.nix` = custom-mirage (common / ansi / syntax / other / accent); all users updated |
| Q10 music | `features/music`: mpd user service → /mnt/NAS/media/music, mpd-mpris, rmpc with `rmpc.ron` |
| desktop | `system/desktop`: SDDM removed; imports greetd, theme, quickshell, foot, fuzzel, yazi, zen, userDirs |
| other | git in core; NIXOS_OZONE_WL; xdgOpenUsePortal; udiskie service; preservation for all new app state (now listed in each feature: `persist.*`) |
| layout (2026-12-06) | voidarc layout: `features/` apps, `attrs/` bundles, `system/` base modules, `hosts/<host>/<host>Configuration.nix` split by concern; unfree allow-list; inputs in features (flake-file); treefmt + host-build checks |
| passwords on tmpfs root | `system/preservation/password-files.nix`: `set-password <user>`, switch refused while `/persist/passwords/<user>` is missing |

Differences from the old build, on purpose:
- VIA / Vial udev: logged-in user only (uaccess), not world-writable `0666` hidraw.
- material-maker: from nixpkgs (the custom package is gone).
- Blender: prebuilt (no Cycles HIP); `pkgs.pkgsRocm.blender` adds GPU rendering but builds from source.
- DadNAS `//10.0.0.12` has no share name, so it cannot mount until one is added (it never could).
