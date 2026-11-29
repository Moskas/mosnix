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

      unifontJp = "${pkgs.unifont}/share/fonts/opentype/unifont/unifont_jp.otf";

      # Unifont-JP draws some East Asian "ambiguous width" symbols (★, ①) 16px wide, but
      # terminals give them one 8px cell, so they overlap the next character. Drop every mapping
      # whose glyph is wider than its cells (2 for wide/fullwidth, 1 otherwise) so those fall
      # back to a font that fits.
      unifontJpCell =
        pkgs.runCommand "unifont-jp-cell-${pkgs.unifont.version}"
          { nativeBuildInputs = [ (pkgs.python3.withPackages (p: [ p.fonttools ])) ]; }
          ''
            mkdir -p $out/share/fonts/opentype
            python3 - ${unifontJp} $out/share/fonts/opentype/unifont_jp.otf <<'EOF'
            import sys
            import unicodedata
            from fontTools.ttLib import TTFont
            font = TTFont(sys.argv[1])
            cell = font["head"].unitsPerEm // 2
            hmtx = font["hmtx"]
            def fits(c, g):
                cells = 2 if unicodedata.east_asian_width(chr(c)) in ("W", "F") else 1
                return hmtx[g][0] <= cell * cells
            for table in font["cmap"].tables:
                table.cmap = {c: g for c, g in table.cmap.items() if fits(c, g)}
            font.save(sys.argv[2])
            EOF
          '';
    in
    {
      imports = [ self.nixosModules.moskasOptions ];

      config = {
        # Terminus has no CJK glyphs; Unifont-JP is drawn on a 16px grid, so at 12pt it matches
        # Terminess and stays sharp. Listed after the primary font so it only covers missing
        # glyphs. The stock file is rejected so only the cell-fitted copy can match.
        fonts = {
          packages = [ unifontJpCell ];
          fontconfig = {
            defaultFonts = {
              monospace = lib.mkAfter [ "Unifont-JP" ];
              sansSerif = lib.mkAfter [ "Unifont-JP" ];
              serif = lib.mkAfter [ "Unifont-JP" ];
            };
            localConf = ''
              <selectfont>
                <rejectfont><glob>${unifontJp}</glob></rejectfont>
              </selectfont>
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
