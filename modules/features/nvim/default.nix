{ inputs, moduleWithSystem, ... }: {
  # NEW: input declared here (flake-file)
  flake-file.inputs.nixvim.url = "github:nix-community/nixvim";
  perSystem = { system, ... }:
    let
      nvim = inputs.nixvim.lib.evalNixvim {
        inherit system;
        modules = [
          ./_config
        ];
      };
    in {
      packages.nvim = nvim.config.build.package;
      checks.nvim = nvim.config.build.test;
    };

  flake.nixosModules.nvim = moduleWithSystem ({ self', ... }: {
    environment.systemPackages = [
      self'.packages.nvim
    ];

    environment.variables = {
      EDITOR = "nvim";
      VISUAL = "nvim";
    };
  });
}
