{
  description = "Moskas' Dendritic Flake";

  # Inputs are pinned by tack: edit .tack/pins.toml, relock with `tack update`
  outputs =
    { self, ... }@args:
    let
      pins = (import ./.tack) { overrides = args.tackOverrides or { }; };
      # flake-parts derives inputs' from self.inputs, which is empty without declared inputs
      inputs = pins // {
        self = self // {
          inputs = pins;
        };
      };
      inherit (inputs.nixpkgs) lib;
      inherit (lib.fileset) toList fileFilter;

      isNixModule = file: (file.hasExt "nix" && file.name != "flake.nix");

      importTree = path: toList (lib.fileset.difference (fileFilter isNixModule path) (path + "/.tack"));

      mkFlake = inputs.flake-parts.lib.mkFlake { inherit inputs; };
    in
    mkFlake {
      imports = importTree ./.;
      perSystem =
        { pkgs, ... }:
        {
          formatter = pkgs.nixfmt-tree;
        };
    };
}
