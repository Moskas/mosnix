{
  flake.nixosModules.commonWorkstation = {
    config = {
      # graphical-desktop enables it by default; its espeak/mbrola voices add ~650M
      services.speechd.enable = false;
    };
  };
}
