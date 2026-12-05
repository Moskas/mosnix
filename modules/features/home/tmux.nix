{
  flake.homeModules.tmux =
    { lib, pkgs, ... }:
    let
      resurrectScripts = "${pkgs.tmuxPlugins.resurrect}/share/tmux-plugins/resurrect/scripts";

      # Session N in `list-sessions` order (alphabetical, same as choose-tree)
      sessionIndexBinds = lib.concatMapStrings (n: ''
        bind -T session ${toString n} run-shell -b \
          'tmux switch-client -t "$(tmux list-sessions -F "#{session_name}" | sed -n ${toString n}p)"'
      '') (lib.range 1 9);
    in
    {
      config = {
        home.packages = [
          (pkgs.writeShellScriptBin "bat-stat" ''
            for battery in /sys/class/power_supply/BAT*; do
              [ -d "$battery" ] || continue

              capacity=$(cat "$battery/capacity")
              status=$(cat "$battery/status")

              case "$status" in
                "Charging")
                  symbol="󱟠"
                  ;;
                "Discharging")
                  symbol="󱟞"
                  ;;
                "Full")
                  symbol="󰁹"
                  ;;
                "Unknown")
                  symbol="󰂑"
                  ;;
                "Not charging")
                  symbol="󱟢"
                  ;;
                *)
                  symbol="󰂑"
                  ;;
              esac

              printf "%s %s%%  " "$symbol" "$capacity"
            done
          '')
        ];
        programs.tmux = {
          enable = true;
          mouse = true;
          secureSocket = true;
          clock24 = true;
          keyMode = "emacs";
          baseIndex = 1;
          shortcut = "Space";
          terminal = "tmux-256color";
          historyLimit = 50000;
          escapeTime = 0;
          focusEvents = true;
          aggressiveResize = true;
          shell = "${pkgs.zsh}/bin/zsh";
          # After stylix's base16 `source-file` so these styles override the theme.
          extraConfig = lib.mkAfter ''
            set -as terminal-features ',xterm-kitty:RGB:extkeys,foot*:RGB:extkeys,*256col*:RGB'
            set -s extended-keys on
            set -s set-clipboard on
            set -g allow-passthrough on

            set -g renumber-windows on
            set -g detach-on-destroy off
            set -g display-time 2000
            set -g set-titles off
            # Window names: directory while at the shell, otherwise the running command
            set -g allow-rename off
            set -g automatic-rename on
            set -g automatic-rename-format '#{?#{==:#{pane_current_command},zsh},#{b:pane_current_path},#{pane_current_command}}'

            set -g pane-border-style fg=brightblack
            set -g pane-active-border-style fg=green
            set -g message-style bg=default,fg=yellow
            set -g message-command-style bg=default,fg=yellow
            # Replace the remaining hex colours from stylix's base16 theme with ANSI ones
            set -g mode-style fg=black,bg=yellow
            set -g display-panes-colour brightblack
            set -g display-panes-active-colour green
            set -g clock-mode-colour blue

            set -g status-interval 5
            set -g status-justify left
            set -g status-style bg=default,fg=white
            set -g status-left-length 40
            set -g status-right-length 100

            # Session pill: green, yellow while prefix is armed, magenta in the session/window
            # tables, blue in copy mode
            set -g status-left '#[fg=black,bold,bg=#{?client_prefix,yellow,#{?#{!=:#{client_key_table},root},magenta,#{?pane_in_mode,blue,green}}}] #S #[default] '

            set -g window-status-style fg=brightblack,bg=default
            set -g window-status-current-style fg=green,bg=default,bold
            set -g window-status-activity-style fg=yellow,bg=default
            set -g window-status-bell-style fg=red,bg=default,bold
            set -g window-status-separator ""
            set -g window-status-format ' #I #W#{?window_zoomed_flag, 󰁌,}#{?window_bell_flag, 󰂞,} '
            set -g window-status-current-format ' #I #W#{?window_zoomed_flag, 󰁌,} '

            set -g status-right '#{?pane_synchronized,#[fg=red]SYNC  #[default],}#[fg=blue]󰒋 #h  #[fg=cyan]#(bat-stat)#[fg=magenta]  %a %d %b #[fg=yellow]  %H:%M '

            bind c new-window -c '#{pane_current_path}'
            bind V split-window -h -c '#{pane_current_path}'
            bind S split-window -v -c '#{pane_current_path}'
            bind - select-layout even-vertical
            bind | select-layout even-horizontal
            bind y set synchronize-panes
            bind N new-session
            bind r source-file ~/.config/tmux/tmux.conf\; display 'Config reloaded'
            unbind '%'
            unbind '"'
            bind -n C-S-j previous-window
            bind -n C-S-k next-window

            # Session table, mirroring Doom's `SPC TAB` workspace map: prefix Tab <key>
            bind Tab switch-client -T session
            bind -T session Tab choose-tree -Zs
            bind -T session . choose-tree -Zs
            bind -T session n new-session -c '#{pane_current_path}'
            bind -T session N command-prompt -p 'New session:' \
              "new-session -s '%%' -c '#{pane_current_path}'"
            bind -T session r command-prompt -I '#S' -p 'Rename session:' "rename-session -- '%%'"
            bind -T session d confirm-before -p 'Kill session #S? (y/n)' kill-session
            bind -T session x confirm-before -p 'Kill all other sessions? (y/n)' 'kill-session -a'
            bind -T session ` switch-client -l
            bind -r -T session [ switch-client -p
            bind -r -T session ] switch-client -n
            bind -T session s run-shell ${resurrectScripts}/save.sh
            bind -T session l run-shell ${resurrectScripts}/restore.sh
            ${sessionIndexBinds}

            # Pane table, mirroring Doom's `SPC w` window map: prefix w <key>
            # (replaces the default prefix w window picker; prefix s / prefix Tab Tab remain)
            bind w switch-client -T window
            bind -T window h select-pane -L
            bind -T window j select-pane -D
            bind -T window k select-pane -U
            bind -T window l select-pane -R
            # Focus follows the moved pane, as in Doom (-d here, select-pane after rotate)
            bind -T window H swap-pane -d -t '{left-of}'
            bind -T window J swap-pane -d -t '{down-of}'
            bind -T window K swap-pane -d -t '{up-of}'
            bind -T window L swap-pane -d -t '{right-of}'
            bind -T window w select-pane -t :.+
            bind -T window p last-pane
            bind -T window v split-window -h -c '#{pane_current_path}'
            bind -T window s split-window -v -c '#{pane_current_path}'
            bind -T window d kill-pane
            bind -T window c kill-pane
            bind -T window o resize-pane -Z
            bind -T window m resize-pane -Z
            bind -T window = select-layout -E
            bind -T window x swap-pane -D
            bind -T window r rotate-window -D \; select-pane -t :.+
            bind -T window R rotate-window -U \; select-pane -t :.-
            bind -T window T break-pane
            bind -r -T window < resize-pane -L 3
            bind -r -T window > resize-pane -R 3
            bind -r -T window - resize-pane -D 2
            bind -r -T window + resize-pane -U 2

            # Continuum hooks its autosave into status-right, so it must load after it's set
            set -g @continuum-restore 'on'
            set -g @continuum-save-interval '10'
            run-shell ${pkgs.tmuxPlugins.continuum.rtp}
          '';
          plugins = with pkgs; [
            {
              plugin = tmuxPlugins.resurrect;
              # Only the session/window/pane layout is restored; programs and scrollback are not
              extraConfig = ''
                set -g @resurrect-dir '$HOME/.local/share/tmux/resurrect'
                set -g @resurrect-processes 'false'
              '';
            }
            {
              plugin = tmuxPlugins.better-mouse-mode;
              # Fullscreen TUIs without mouse reporting get arrow keys, like the terminal does
              extraConfig = ''
                set -g @emulate-scroll-for-no-mouse-alternate-buffer 'on'
              '';
            }
            tmuxPlugins.tilish
            tmuxPlugins.tmux-fzf
            tmuxPlugins.yank
            tmuxPlugins.extrakto
          ];
        };
      };
    };
}
