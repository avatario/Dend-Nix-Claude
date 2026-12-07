# ══════════════════════════════════════════════════════════════════════
# Flake-parts setup: imported flake modules and the systems we build for
# CHANGED: moved from modules/flake/parts.nix (voidarc layout, see docs/dendritic-references.md)
# ══════════════════════════════════════════════════════════════════════
{ inputs, ... }: {
  # NEW: input declared here (flake-file)
  flake-file.inputs.wrappers.url = "github:BirdeeHub/nix-wrapper-modules";

  # ── Flake modules ──────────────────────────────────────────────────
  # nix-wrapper-modules: adds flake.wrappers.<name>, exposed as packages.<system>.<name>
  imports = [
    inputs.wrappers.flakeModules.wrappers
  ];

  # ── Systems ────────────────────────────────────────────────────────
  # CHANGED: Linux only. The Hyprland wrapper and the screenshot tool can't build
  # on Darwin, which made `nix flake check` fail there.
  # (Top level, not in `config = { }`: mixing both with flake-file.* breaks evaluation.)
  systems = [
    "x86_64-linux"
    "aarch64-linux"
  ];
}
