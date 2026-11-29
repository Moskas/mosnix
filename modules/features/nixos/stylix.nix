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
        # Terminus has no CJK glyphs; K14 is a 14px Japanese dot font that keeps the fallback a
        # bitmap look. Listed after the primary font so it only covers missing glyphs.
        fonts = {
          packages = [ pkgs.k14 ];
          fontconfig = {
            defaultFonts = {
              monospace = lib.mkAfter [ "JF Dot K14" ];
              sansSerif = lib.mkAfter [ "JF Dot K14" ];
              serif = lib.mkAfter [ "JF Dot K14" ];
            };
            # The TTF only has a 14px embedded bitmap strike; any other size scales the outlines
            # and blurs. Pin it to 14px whatever size was requested (fcft/foot honours this).
            localConf = ''
              <match target="font">
                <test name="family"><string>JF Dot K14</string></test>
                <edit name="pixelsize" mode="assign"><double>14</double></edit>
                <edit name="antialias" mode="assign"><bool>false</bool></edit>
                <edit name="embeddedbitmap" mode="assign"><bool>true</bool></edit>
              </match>
            '';
          };
        };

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
