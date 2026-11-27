{
  # tansu reads its colors from the terminal palette by default, so stylix's base16
  # scheme applies without a [theme] section.
  flake.homeModules.tansu =
    {
      config,
      pkgs,
      lib,
      inputs,
      ...
    }:
    let
      portal = pkgs.xdg-desktop-portal-termfilechooser;
      # termfilechooser's ranger wrapper works with tansu as is; only its hardcoded
      # program changes. --replace-fail breaks the build if upstream renames it.
      chooserWrapper = pkgs.runCommand "tansu-wrapper.sh" { } ''
        substitute ${portal}/share/xdg-desktop-portal-termfilechooser/ranger-wrapper.sh $out \
          --replace-fail 'cmd="ranger"' 'cmd="${lib.getExe config.programs.tansu.package}"'
        chmod +x $out
      '';
      # Copies music to or from laffey, mapping ~/Music/<rel> to laffey:/media/music/<rel>.
      # Never deletes: files missing on one side are left alone on the other.
      musicSync = pkgs.writeShellApplication {
        name = "tansu-music-sync";
        runtimeInputs = [
          pkgs.rsync
          pkgs.openssh
        ];
        text = ''
          music="$HOME/Music"
          remote="laffey:/media/music"
          rsync=(rsync -ah --mkpath --info=progress2)

          case "$TANSU_DIR/" in
            "$music"/*) rel="''${TANSU_DIR#"$music"}" ;;
            *) rel="" ;;
          esac

          case "$1" in
            push)
              mapfile -t paths <<< "$TANSU_SELECTION"
              "''${rsync[@]}" -- "''${paths[@]}" "$remote$rel/"
              ;;
            pull)
              if [ -z "$rel" ] && [ "$TANSU_DIR" != "$music" ]; then
                echo "pull only works inside $music" >&2
                exit 1
              fi
              "''${rsync[@]}" -- "$remote$rel/" "$TANSU_DIR/"
              ;;
          esac
        '';
      };
    in
    {
      imports = [ inputs.tansu.homeManagerModules.default ];

      config = {
        # Open rules match on `file --mime-type`; the tansu wrapper doesn't bundle it
        home.packages = [ pkgs.file ];

        # Referenced by the niri and sway portal configs
        xdg.configFile."xdg-desktop-portal-termfilechooser/tansu-wrapper.sh".source = chooserWrapper;

        # So xdg-open on a directory opens tansu in foot at that location
        xdg.desktopEntries.tansu = {
          name = "tansu";
          genericName = "File Manager";
          comment = "Launches the tansu file manager";
          icon = "utilities-terminal";
          exec = "footclient --app-id tansu tansu %f";
          terminal = false;
          categories = [
            "ConsoleOnly"
            "System"
            "FileTools"
            "FileManager"
          ];
          mimeType = [ "inode/directory" ];
        };

        programs.tansu = {
          enable = true;
          settings = {
            update_title = true;

            commands = {
              edit = {
                run = "shell $EDITOR %s";
                description = "Edit the selection";
              };
              e = "edit";
              set_wallpaper = {
                run =
                  ''shell -s noctalia msg wallpaper-set "$TANSU_SELECTED" && ''
                  + ''${lib.getExe' pkgs.libnotify "notify-send"} -i "$TANSU_SELECTED" 'Wallpaper set' %f'';
                description = "Set the selection as the noctalia wallpaper";
              };
              music_push = {
                run = "shell -b ${lib.getExe musicSync} push";
                description = "Copy the selection to the same place under laffey:/media/music";
              };
              music_pull = {
                run = "shell -b ${lib.getExe musicSync} pull";
                description = "Copy this directory's counterpart on laffey into it";
              };
            };

            keys.W = "set_wallpaper";

            # Unmatched files go to xdg-open
            open = [
              {
                mime = "image/*";
                run = "shell -f swayimg -- %s";
              }
              {
                mime = "text/*";
                run = "shell emacs -nw -- %s";
              }
              {
                name = [
                  "*.pdf"
                  "*.djvu"
                  "*.epub"
                ];
                run = "shell -f zathura -- %s";
              }
              {
                mime = "video/*";
                run = "shell -f mpv -- %s";
              }
            ];
          };
        };
      };
    };
}
