# ══════════════════════════════════════════════════════════════════════
# System: persist — options every feature uses to list its own state
# NEW (2026-12-06, per-feature persistence as in megadots): a feature says what must
# survive a reboot next to the thing that creates it, e.g. in features/llm:
#   persist.directories = [ "/var/lib/fastflowlm" ];
# CHANGED 2026-12-07: no home entries. /home is its own btrfs subvolume (hosts/<h>/disks.nix),
# so everything in it is kept; persist.* is only for the tmpfs root.
# Imported by core, so the options exist on every host. They only take effect on hosts
# that also import `preservation` (tmpfs root); elsewhere they are ignored.
# Entries use preservation's format: a path, or { directory = …; mode = …; user = …; }.
# ══════════════════════════════════════════════════════════════════════
{ ... }: {
  flake.nixosModules.persist = { lib, ... }:
    let
      inherit (lib) mkOption types;
      entries = description: mkOption {
        type = types.listOf (types.either types.str types.attrs);
        default = [ ];
        inherit description;
      };
    in {
      options.persist = {
        root = mkOption {
          type = types.str;
          default = "/persist";
          description = "Where persisted state lives (a real filesystem).";
        };
        directories = entries "System directories to keep (absolute paths).";
        files = entries "System files to keep (absolute paths).";
      };
    };
}
