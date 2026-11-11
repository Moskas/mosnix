{
  self,
  inputs,
  ...
}:

{
  flake.nixosConfigurations.kinu = inputs.nixpkgs.lib.nixosSystem {
    modules = [
      self.nixosModules.kinu
      self.nixosModules.common
    ];
  };
  flake.nixosModules.kinu =
    {
      lib,
      pkgs,
      modulesPath,
      ...
    }:
    {
      imports = [
        "${modulesPath}/profiles/minimal.nix"
      ];

      boot.loader.systemd-boot.enable = true;
      boot.loader.efi.canTouchEfiVariables = true;

      networking.hostName = "kinu";

      networking = {
        networkmanager.enable = true;
      };

      environment.systemPackages = with pkgs; [
        vim
      ];
      programs.nano.enable = false;
      # nix-index-database publishes no i686 index
      programs.nix-index-database.comma.enable = lib.mkForce false;

    };
}
