# ══════════════════════════════════════════════════════════════════════
# Feature: gameDev — game development tools from the old build
# CHANGED: moved from modules/features/apps/game-dev.nix (voidarc layout, see docs/dendritic-references.md)
# NEW (decision Q3 "game dev")
# ══════════════════════════════════════════════════════════════════════
{ ... }: {
  flake.nixosModules.gameDev = { pkgs, ... }: {
    environment.systemPackages = with pkgs; [
      godot_4   # engine
      ldtk      # 2D level editor
      vscodium  # editor
    ];
  };
}
