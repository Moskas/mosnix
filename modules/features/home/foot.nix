{
  flake.homeModules.foot =
    {
      pkgs,
      config,
      lib,
      ...
    }:
    let
      inherit (config.stylix) fonts;
      size = fonts.sizes.terminal;
    in
    {
      config = {
        # foot's default desktop-notifications.command calls notify-send from PATH
        home.packages = [ pkgs.libnotify ];

        programs.foot = {
          enable = true;
          # `foot --server` user service on graphical-session.target; launch with footclient
          server.enable = true;
          settings = {
            main = {
              # kitty's window_padding_width 5 is in points (~7px at 96 DPI), and kitty
              # centers the grid; foot otherwise leaves the leftover space bottom-right.
              pad = "7x7 center";
              # Explicit fallbacks so symbols fit the 0.5em Terminess cell instead of spilling
              # into the next one: the cell-fitted Unifont-JP first, then DejaVu Sans Mono
              # (0.602em advance) shrunk so its glyphs are exactly one cell wide.
              font = lib.mkForce (
                lib.concatStringsSep "," [
                  "${fonts.monospace.name}:size=${toString size}"
                  "Unifont\\-JP:size=${toString size}"
                  "DejaVu Sans Mono:size=${toString (size * 0.5 / 0.602)}"
                ]
              );
            };
            bell.system = "no";
            # kitty defaults
            scrollback.lines = 2000;
            mouse.hide-when-typing = "yes";
          };
        };
      };
    };
}
