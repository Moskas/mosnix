{ inputs, ... }:
{
  flake.nixosModules.bootvine = {
    imports = [ inputs.bootvine.nixosModules.default ];
    config = {
      services.bootvine.enable = true;
    };
  };
}
