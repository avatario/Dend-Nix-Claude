# ══════════════════════════════════════════════════════════════════════
# Feature: zen — Zen browser (NEW, backlog "firefox: consider switching to zen")
# Chosen 2026-12-06. Not in nixpkgs: comes from the zen-browser flake input
# (run `nix flake lock` once after pulling this change).
# CHANGED (decision Q7): your old Firefox add-ons are force-installed by policy
# (fetched from addons.mozilla.org on first start, kept up to date by Zen), and
# KeePassXC-Browser can reach KeePassXC (native-messaging host).
# Dropped: Plasma Integration (KDE only), Firefox Translations (built in), userChrome.
# ══════════════════════════════════════════════════════════════════════
{ moduleWithSystem, ... }: {
  # NEW: input declared here (flake-file). Repackaged upstream binaries, so it can
  # follow our nixpkgs without losing anything.
  flake-file.inputs.zen-browser = {
    url = "github:0xc000022070/zen-browser-flake";
    inputs.nixpkgs.follows = "nixpkgs";
  };
  flake.nixosModules.zen = moduleWithSystem ({ inputs', ... }: { pkgs, ... }:
    let
      # ── Add-ons: extension ID → addons.mozilla.org name (IDs checked on AMO 2026-12-06) ──
      addons = {
        "uBlock0@raymondhill.net" = "ublock-origin";
        "addon@darkreader.org" = "darkreader";
        "sponsorBlocker@ajay.app" = "sponsorblock";
        "keepassxc-browser@keepassxc.org" = "keepassxc-browser";
        "{73a6fe31-595d-460b-a920-fcc0f8843232}" = "noscript";
        "jid1-BoFifL9Vbdl2zQ@jetpack" = "decentraleyes";
        "{c2c003ee-bd69-42a2-b0e9-6f34222cb046}" = "auto-tab-discard";
        "Tab-Session-Manager@sienori" = "tab-session-manager";
        "{cb31ec5d-c49a-4e5a-b240-16c767444f62}" = "indie-wiki-buddy";
      };

      zen = inputs'.zen-browser.packages.default.override { # the "beta" (stable) channel
        extraPolicies = {
          ExtensionSettings = builtins.mapAttrs (_: name: {
            install_url = "https://addons.mozilla.org/firefox/downloads/latest/${name}/latest.xpi";
            installation_mode = "force_installed";
          }) addons;
          DisableTelemetry = true;
        };
        nativeMessagingHosts = [ pkgs.keepassxc ]; # KeePassXC-Browser ↔ KeePassXC
      };
    in {
      environment.systemPackages = [ zen ];

      # ── Default browser for apps and terminals ──
      environment.sessionVariables.BROWSER = "${zen}/bin/zen-beta";
    });
}
