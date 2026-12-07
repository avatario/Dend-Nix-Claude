# ══════════════════════════════════════════════════════════════════════
# Feature: emulation — emulators and Android apps from the old build
# CHANGED: moved from modules/features/apps/emulation.nix (voidarc layout, see docs/dendritic-references.md)
# NEW (decision Q3 "emulators")
# ══════════════════════════════════════════════════════════════════════
{ ... }: {
  flake.nixosModules.emulation = { pkgs, ... }: {
    # ── State kept across reboots (tmpfs root) ── NEW: per-feature persistence
    persist.directories = [
      "/var/lib/waydroid" # Android image and containers
    ];
    environment.systemPackages = with pkgs; [
      dolphin-emu                                    # GameCube / Wii
      cemu                                           # Wii U
      (retroarch.withCores (cores: [ cores.tic80 ])) # old: retroarch + libretro.tic80
    ];

    # ── Waydroid (Android in a container; `waydroid init` once) ──
    virtualisation.waydroid.enable = true;
  };
}
