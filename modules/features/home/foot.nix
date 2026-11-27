{
  flake.homeModules.foot =
    { pkgs, ... }:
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
