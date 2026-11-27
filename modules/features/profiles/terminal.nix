{ self, ... }:
{
  # `base` plus the personal CLI apps for hosts used interactively. Add a feature
  # by importing its module here (or in `base` to include servers); hosts that
  # want something extra import it directly.
  flake.homeModules.terminal = {
    # Stable key so `graphical` (which imports this) and a NixOS host that
    # also pulls `terminal` in don't apply the feature modules twice.
    key = "moskas/terminal";

    imports = with self.homeModules; [
      base
      claude
      concord
      email
      nyaa
      shinbun
    ];
  };

  flake.nixosModules.terminal = {
    imports = [
      self.nixosModules.moskasHomeManager
      self.nixosModules.common
      self.nixosModules.tack
    ];

    home-manager.users.moskas.imports = [ self.homeModules.terminal ];
  };
}
