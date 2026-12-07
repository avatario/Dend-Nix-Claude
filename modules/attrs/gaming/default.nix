# ══════════════════════════════════════════════════════════════════════
# Feature: gaming — Steam and friends (NEW, backlog "steam")
# CHANGED: moved from modules/features/gaming/default.nix (voidarc layout, see docs/dendritic-references.md)
# Works on the Radeon 8060S through Proton/RADV. The firewall is on, so the
# Steam options below open only the ports Steam needs.
# CHANGED (decision Q3 "gaming extras"): old build's extest + mod managers and
# Minecraft launcher. SteamOS / Jovian: skipped for now (decision Q1).
# ══════════════════════════════════════════════════════════════════════
{ ... }: {
  # NEW: unfree allow-list (modules/flake/unfree.nix): Steam (the client is unfree; proton-ge-bin is BSD)
  unfree.packages = [ "steam" "steam-unwrapped" "steam-original" "steam-run" ];

  flake.nixosModules.gaming = { pkgs, ... }: {

    # ── Steam ──
    programs.steam = {
      enable = true;
      remotePlay.openFirewall = true;               # Steam Remote Play / Link
      localNetworkGameTransfers.openFirewall = true; # copy games between PCs on the LAN
      gamescopeSession.enable = true;               # "Steam (gamescope)" big-picture session
      extraCompatPackages = [ pkgs.proton-ge-bin ]; # GE-Proton as an extra compatibility tool
      extest.enable = true;                         # NEW (old build): Steam Input works on Wayland
    };

    # ── Performance helpers ──
    programs.gamemode.enable = true; # `gamemoderun %command%` in launch options
    programs.gamescope.enable = true;

    environment.systemPackages = with pkgs; [
      mangohud
      # ── NEW: from the old solanum home.packages ──
      protonup-qt             # manage extra Proton builds
      r2modman                # Thunderstore mod manager
      satisfactorymodmanager
      prismlauncher           # Minecraft
      glfw3-minecraft         # native Wayland GLFW for Minecraft (Prism: Settings → Use system GLFW)
    ];
  };
}
