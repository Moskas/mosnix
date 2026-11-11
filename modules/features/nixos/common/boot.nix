{
  flake.nixosModules.common =
    {
      config,
      pkgs,
      lib,
      ...
    }:
    {
      config = {
        boot = {
          kernelPackages = lib.mkDefault pkgs.linuxPackages_xanmod_latest;
          loader = {
            systemd-boot = {
              enable = lib.mkDefault true;
            };
            efi.canTouchEfiVariables = true;
          };
        };
        environment.systemPackages = [ config.boot.kernelPackages.cpupower ];
      };
    };
}
