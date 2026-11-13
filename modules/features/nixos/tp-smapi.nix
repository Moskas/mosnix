{
  flake.nixosModules.tp-smapi =
    { config, pkgs, ... }:
    {
      boot = {
        kernelModules = [ "tp_smapi" ];
        extraModulePackages = [ config.boot.kernelPackages.tp_smapi ];

        # tp_smapi installs its .ko files manually, so they lack the kmodigest .ko.cer
        # certificates the kernel module aggregator now expects
        kernelPackages = pkgs.linuxPackages_xanmod_latest.extend (
          _: prev: {
            tp_smapi = prev.tp_smapi.overrideAttrs (old: {
              nativeBuildInputs = old.nativeBuildInputs ++ [ pkgs.buildPackages.kmodigest ];
              postInstall = (old.postInstall or "") + ''
                for module in "$out"/lib/modules/*/kernel/drivers/firmware/*.ko; do
                  kmodigest "$module"
                done
              '';
            });
          }
        );
      };
    };
}
