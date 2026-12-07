# ══════════════════════════════════════════════════════════════════════
# tempest: identity, users' passwords, nh
# CHANGED: was system.nix / tempestHostConfig. Split by concern (Bad3r, vix): every
# file in this folder adds to the same module `tempestConfiguration` (flake-parts merges
# same-named modules): monitors.nix, nas.nix, music.nix, persist.nix.
# ══════════════════════════════════════════════════════════════════════
{ ... }: {
  flake.nixosModules.tempestConfiguration = { pkgs, ... }: {
    imports = [
      ./_hardware-configuration.nix
      # regenerate on the machine with:
      # nixos-generate-config --no-filesystems --show-hardware-config > _hardware-configuration.nix
    ];

    # ── Identity ──
    networking.hostName = "tempest";
    time.timeZone = "America/New_York";
    system.stateVersion = "26.05";
    fileSystems."/nix".neededForBoot = true;

    environment.systemPackages = with pkgs; [ git ];

    # ── Users' passwords ── CHANGED: module passwordFiles (system/preservation/password-files.nix)
    # Hashes live in /persist/passwords/<user>. Make them with `set-password <user>`
    # (installer: `nix run .#set-password -- <user> /mnt`). A switch is refused while one is missing.
    passwordFiles.users = [ "solanum" "sheogorath" ];

    # ── Keyboard / mouse remapping ── NEW 2026-12-07 (system/drivers/keyboard.nix)
    # Unplugged devices are fine. Set false to turn a part off:
    keyboard = {
      enable = true;  # all of kanata / keyd / OpenRGB
      corne = true;   # Corne v4 (kanata)
      dell = true;    # Dell USB keyboard (kanata)
      razer = true;   # Razer mouse side buttons (keyd)
      openrgb = true;
    };

    # ── nh: where this repo lives ── NEW (nh itself is in core)
    programs.nh.flake = "/home/solanum/dotfiles";
  };
}
