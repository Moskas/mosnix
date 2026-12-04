{
  flake.nixosModules.linkding =
    {
      config,
      pkgs,
      ...
    }:
    let
      monoFont = config.moskas.fonts.mono;
      fontDir = "${monoFont.package}/share/fonts/truetype/NerdFonts/Terminess";
      fontSize = config.moskas.fonts.sizes.desktop;
      px = size: "${toString size}px";

      themeCss = pkgs.writeText "linkding-theme-stylix.css" (
        with config.lib.stylix.colors.withHashtag;
        let
          mix =
            color: pct: base:
            "color-mix(in srgb, ${color} ${toString pct}%, ${base})";
          alpha = color: pct: mix color pct "transparent";
        in
        ''
          /* linkding's own dark theme; everything below overrides its variables */
          @import "theme-linkding-dark.css";

          /* Installed copy first: web fonts lose the embedded bitmaps and render blurry at 1x */
          @font-face {
            font-family: "${monoFont.name}";
            font-weight: 400;
            font-display: swap;
            src:
              local("${monoFont.name}"),
              local("TerminessNF"),
              url("fonts/mono-regular.ttf") format("truetype");
          }

          @font-face {
            font-family: "${monoFont.name}";
            font-weight: 700;
            font-display: swap;
            src:
              local("${monoFont.name} Bold"),
              local("TerminessNF-Bold"),
              url("fonts/mono-bold.ttf") format("truetype");
          }

          :root {
            color-scheme: dark;

            /* Light-to-dark scale in upstream; a few rules use it directly */
            --gray-50: ${base07};
            --gray-100: ${base07};
            --gray-200: ${base06};
            --gray-300: ${base05};
            --gray-400: ${base04};
            --gray-500: ${base03};
            --gray-600: ${base02};
            --gray-700: ${base02};
            --gray-800: ${base01};
            --gray-900: ${base00};

            /* Translucent overlays upstream, tinted with the foreground instead */
            --contrast-5: ${alpha base05 5};
            --contrast-10: ${alpha base05 10};
            --contrast-20: ${alpha base05 20};
            --contrast-30: ${alpha base05 30};
            --contrast-40: ${alpha base05 40};
            --contrast-50: ${alpha base05 50};
            --contrast-60: ${alpha base05 60};
            --contrast-70: ${alpha base05 70};
            --contrast-80: ${alpha base05 80};
            --contrast-90: ${alpha base05 90};

            --primary-color: ${base0A};
            --primary-color-highlight: ${mix base0A 85 base07};
            --primary-color-shade: ${alpha base0A 40};

            --alternative-color: ${base0C};
            --alternative-color-dark: ${mix base0C 85 base07};

            --success-color: ${base0B};
            --success-color-highlight: ${mix base0B 85 base07};
            --success-color-shade: ${alpha base0B 10};

            --warning-color: ${base09};
            --warning-color-highlight: ${mix base09 85 base07};
            --warning-color-shade: ${alpha base09 10};

            --error-color: ${base08};
            --error-color-highlight: ${mix base08 85 base07};
            --error-color-shade: ${alpha base08 10};

            --body-color: ${base00};
            --body-color-contrast: ${base01};

            --text-color: ${base05};
            --secondary-text-color: ${base04};
            --tertiary-text-color: ${base03};
            --contrast-text-color: ${base00};
            --primary-text-color: ${base0A};

            --link-color: var(--primary-text-color);
            --secondary-link-color: ${alpha base0A 80};
            --icon-color: ${base05};

            --border-color: ${base02};
            --secondary-border-color: ${base01};

            --focus-outline: 2px solid ${base0A};

            --input-bg-color: ${base01};
            --input-disabled-bg-color: ${base02};
            --checkbox-bg-color: ${base01};
            --checkbox-icon-color: ${base00};
            --switch-bg-color: ${base01};

            --btn-bg-color: ${base01};
            --btn-hover-bg-color: ${base02};

            --modal-overlay-bg-color: ${alpha base00 70};
            --modal-container-bg-color: ${base01};
            --modal-container-border-color: ${base02};

            --menu-bg-color: ${base01};
            --menu-border-color: ${base02};
            --menu-item-hover-bg-color: ${base02};

            --bulk-actions-bg-color: ${base01};

            --base-font-family: "${monoFont.name}", monospace;
            --mono-font-family: "${monoFont.name}", monospace;
            --body-font-family: var(--base-font-family);

            /* Upstream sizes are rem-based off a 20px root; pin them to the bitmap size */
            --font-size: ${px fontSize};
            --font-size-sm: ${px fontSize};
            --font-size-lg: ${px (fontSize + 4)};
            --font-size-xl: ${px (fontSize + 6)};

            --border-radius: 0;
            --border-radius-lg: 0;
          }
        ''
      );

      # The module serves /static straight from the package, so the theme is swapped in there.
      # Both variants get the stylix theme, so the profile's light/dark/auto setting is moot.
      package = pkgs.symlinkJoin {
        inherit (pkgs.linkding) name version meta;
        paths = [ pkgs.linkding ];
        # Keeps python, dependencies and uwsgiWithPython that the module reads
        inherit (pkgs.linkding) passthru;
        postBuild =
          let
            static = "${pkgs.linkding.passthru.python.sitePackages}/bookmarks/static";
          in
          ''
            # uwsgi's static-map refuses files whose real path is outside the mapped directory,
            # so the static tree must hold real copies rather than symlinks into other paths
            rm -r $out/${static}
            cp -rL ${pkgs.linkding}/${static} $out/${static}
            chmod -R u+w $out/${static}
            cd $out/${static}

            mv theme-light.css theme-linkding-light.css
            # theme-dark.css imports theme-light.css by name; point it at the renamed original
            sed 's/"theme-light\.css"/"theme-linkding-light.css"/' theme-dark.css \
              > theme-linkding-dark.css
            cp ${themeCss} theme-dark.css
            cp ${themeCss} theme-light.css

            mkdir fonts
            cp ${fontDir}/TerminessNerdFont-Regular.ttf fonts/mono-regular.ttf
            cp ${fontDir}/TerminessNerdFont-Bold.ttf fonts/mono-bold.ttf
          '';
      };
    in
    {
      config = {
        # SQLite in /var/lib/linkding; listens on 127.0.0.1:9090 (the module defaults), reached
        # only via the tsnsrv `linkding` node. Create the first user with
        # `sudo linkding-manage createsuperuser`.
        services.linkding = {
          enable = true;
          inherit package;
          settings = {
            # tsnsrv terminates TLS, so Django sees plain HTTP and would reject the https Origin
            # of every form POST (login included) as a CSRF failure
            LD_CSRF_TRUSTED_ORIGINS = "https://linkding.taila32e5.ts.net";
          };
        };
      };
    };
}
