{ self, ... }:
{
  flake.nixosModules.stylixConfig =
    {
      pkgs,
      config,
      lib,
      options,
      ...
    }:
    let
      monoFont = config.moskas.fonts.mono;
    in
    {
      imports = [ self.nixosModules.moskasOptions ];

      config = {
        # home-manager dropped programs.wayprompt but stylix's target still defines it, which
        # trips the removed-option assertion. Drop once stylix removes the target.
        home-manager = lib.optionalAttrs (options ? home-manager) {
          sharedModules = [ { stylix.targets.wayprompt.enable = false; } ];
        };

        stylix = {
          enable = true;
          autoEnable = true;
          image = null;
          targets.gtksourceview.enable = false;

          base16Scheme = "${pkgs.base16-schemes}/share/themes/${config.moskas.colorscheme}.yaml";

          polarity = "dark";

          fonts = {
            monospace = monoFont;
            serif = monoFont;
            sansSerif = monoFont;
            emoji = {
              package = pkgs.noto-fonts-monochrome-emoji;
              name = "Noto Fonts Monochrome Emoji";
            };

            sizes = {
              desktop = config.moskas.fonts.sizes.desktop;
              terminal = config.moskas.fonts.sizes.terminal;
              popups = config.moskas.fonts.sizes.popups;
              applications = config.moskas.fonts.sizes.applications;
            };
          };

          cursor = {
            size = 16;
            package = pkgs.phinger-cursors;
            name = "phinger-cursors-light";
          };

          icons = {
            enable = true;
            package = pkgs.papirus-icon-theme;
            dark = "Papirus-Dark";
            light = "Papirus-Light";
          };
        };
      };
    };
}
