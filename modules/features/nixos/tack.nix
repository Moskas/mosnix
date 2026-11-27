{
  flake.nixosModules.tack = {
    config = {
      programs.tack = {
        enable = true;
      };
    };
  };
}
