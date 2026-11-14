{
  # Udev rules and the Vial configurator for QMK and Vial keyboards (e.g. the corne)
  flake.nixosModules.keyboards =
    { pkgs, ... }:
    {
      config = {
        # Installs qmk-udev-rules for flashing; the qmk CLI is left out (~1.7 GiB of toolchains),
        # use `nix shell nixpkgs#qmk` when needed
        hardware.keyboard.qmk.enable = true;

        services.udev.packages = with pkgs; [
          vial
        ];

        environment.systemPackages = with pkgs; [
          vial
        ];
      };
    };
}
