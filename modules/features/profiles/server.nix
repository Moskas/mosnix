{ self, ... }:
{
  # Shell essentials shared by every host; `terminal` adds the personal apps on top.
  flake.homeModules.base = {
    key = "moskas/base";

    imports = with self.homeModules; [
      moskasOptions
      atuin
      bat
      btop
      direnv
      diskwatch
      eza
      git
      jj
      ranger
      starship
      terminal-utils
      tmux
      zoxide
      zsh
    ];
  };

  # Headless hosts: `base` without the personal apps (mail, chat, feeds, AI tools).
  flake.nixosModules.server = {
    imports = with self.nixosModules; [
      moskasHomeManager
      common
      commonServer
    ];

    home-manager.users.moskas.imports = [ self.homeModules.base ];
  };
}
