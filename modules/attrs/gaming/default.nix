# ══════════════════════════════════════════════════════════════════════
# Feature: gaming — Steam and friends (NEW, backlog "steam")
# CHANGED: moved from modules/features/gaming/default.nix (voidarc layout, see docs/dendritic-references.md)
# Works on the Radeon 8060S through Proton/RADV. The firewall is on, so the
# Steam options below open only the ports Steam needs.
# CHANGED (decision Q3 "gaming extras"): old build's extest + mod managers and
# Minecraft launcher. SteamOS / Jovian: skipped for now (decision Q1).
#
# CHANGED 2026-12-07 ("FSR 4 and 4.1 not visible in Cyberpunk"):
#   • GE-Proton comes from nixos-unstable (11-14; 26.05 has 11-1, from before the
#     RDNA3 FSR 4.1 support). Pick it per game: Properties → Compatibility → GE-Proton.
#     Proton-CachyOS is there too (also unstable); it does the FSR 4 upgrade by itself.
#   • PROTON_FSR4_UPGRADE=1 for every Proton game: games with FSR 3.1 (Cyberpunk)
#     get AMD's FSR 4 DLL (4.1.x), on RDNA3/3.5 too (the old PROTON_FSR4_RDNA3_UPGRADE
#     is obsolete). The game menu may still say "FSR 3"; check with the watermark:
#       PROTON_FSR4_INDICATOR=1 %command%
#     Force a model per game if needed: FSR4_MODEL=int8 %command%
#   • Gaming tuning ("apply any and all gaming optimizations"), all below:
#     sched_ext scx_lavd (the SteamOS/CachyOS gaming scheduler), ntsync for Proton,
#     gamemode renice + soft-realtime, big Mesa shader cache, SteamOS sysctls
#     (split-lock mitigation off), preempt=full, protontricks.
# ══════════════════════════════════════════════════════════════════════
{ moduleWithSystem, ... }: {
  # NEW: unfree allow-list (modules/flake/unfree.nix): Steam (the client is unfree; proton-ge-bin is BSD)
  unfree.packages = [ "steam" "steam-unwrapped" "steam-original" "steam-run" ];

  flake.nixosModules.gaming = moduleWithSystem ({ pkgs-unstable, ... }: { pkgs, ... }: {

    # ── Steam ──
    programs.steam = {
      enable = true;
      remotePlay.openFirewall = true;               # Steam Remote Play / Link
      localNetworkGameTransfers.openFirewall = true; # copy games between PCs on the LAN
      gamescopeSession.enable = true;               # "Steam (gamescope)" big-picture session
      # extra compatibility tools, both from nixos-unstable (see top)
      extraCompatPackages = [
        pkgs-unstable.proton-ge-bin      # "GE-Proton…"
        pkgs-unstable.proton-cachyos-bin # "Proton-CachyOS": FSR 4 upgrade on by itself
      ];
      extest.enable = true;                         # NEW (old build): Steam Input works on Wayland
      protontricks.enable = true;                   # winetricks for a game's prefix
    };

    # ── Performance helpers ──
    # `gamemoderun %command%` in launch options: higher priority, soft real-time,
    # no screensaver while playing (CPU governor: tuned already runs performance)
    programs.gamemode = {
      enable = true;
      enableRenice = true;
      settings.general = {
        renice = 10;
        softrealtime = "auto";
        inhibit_screensaver = 1;
      };
    };
    users.groups.gamemode.members = [ "solanum" ];
    programs.gamescope.enable = true;

    # sched_ext scheduler for latency under load (games + shader compiles + LLMs);
    # falls back to the normal scheduler by itself if it ever stops
    services.scx = {
      enable = true;
      scheduler = "scx_lavd";
    };

    # ntsync: Windows sync primitives in the kernel; GE-Proton uses /dev/ntsync
    boot.kernelModules = [ "ntsync" ];
    services.udev.extraRules = ''
      KERNEL=="ntsync", MODE="0666", TAG+="uaccess"
    '';

    boot.kernelParams = [ "preempt=full" ]; # lowest input/frame latency
    boot.kernel.sysctl = {
      "kernel.split_lock_mitigate" = 0; # SteamOS: split-lock slowdown hurts some games
    };

    environment.sessionVariables = {
      # FSR 3.1 games → FSR 4 (Proton downloads amdxcffx64.dll into the game's prefix)
      PROTON_FSR4_UPGRADE = "1";
      PROTON_USE_NTSYNC = "1";
      # Mesa's shader cache (native + DXVK/VKD3D pipelines): default 1 GB is too small
      MESA_SHADER_CACHE_MAX_SIZE = "16G";
    };

    environment.systemPackages = with pkgs; [
      mangohud
      vulkan-tools            # vulkaninfo (gpu-mem uses it too)
      # ── NEW: from the old solanum home.packages ──
      protonup-qt             # manage extra Proton builds
      r2modman                # Thunderstore mod manager
      satisfactorymodmanager
      prismlauncher           # Minecraft
      glfw3-minecraft         # native Wayland GLFW for Minecraft (Prism: Settings → Use system GLFW)
    ];
  });
}
