{ self, inputs, ... }:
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
      tansu
      starship
      terminal-utils
      tmux
      zoxide
      zsh
    ];
  };

  # Headless hosts: `base` without the personal apps (mail, chat, feeds, AI tools).
  flake.nixosModules.server =
    { pkgs, ... }:
    {
      imports = with self.nixosModules; [
        moskasHomeManager
        common
        commonServer
      ];

      home-manager.users.moskas = {
        imports = [ self.homeModules.base ];
        # Without the bundled preview tools (ffmpeg, poppler): 58 MiB instead of 366 MiB
        programs.tansu.package = inputs.tansu.packages.${pkgs.stdenv.hostPlatform.system}.tansu-unwrapped;
      };
    };
}
