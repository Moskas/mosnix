_: {
  flake.homeModules.claude =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      # Every subdirectory of ./claude/skills is a skill; linked one by one so
      # ~/.claude/skills stays writable for skills synced from claude.ai
      skillsDir = ./claude/skills;
      skills = lib.mapAttrs (name: _: skillsDir + "/${name}") (
        lib.filterAttrs (_: type: type == "directory") (builtins.readDir skillsDir)
      );

      # Shared LLM knowledge base, a jj/git clone kept outside the store so it stays editable
      kbPath = "${config.home.homeDirectory}/Documents/llmkb";
      kbRemote = "ssh://forgejo@laffey.taila32e5.ts.net/Moskas/llmkb.git";

      # KB skills can't be listed at eval time, so they're linked at activation and
      # session start; names already taken (flake or claude.ai skills) are left alone
      linkKbSkills = pkgs.writeShellScript "llmkb-link-skills" ''
        kb=${lib.escapeShellArg kbPath}
        dir=${lib.escapeShellArg config.programs.claude-code.configDir}/skills
        [ -d "$kb/skills" ] || exit 0
        mkdir -p "$dir"
        for link in "$dir"/*; do
          [ -L "$link" ] && [ ! -e "$link" ] || continue
          case "$(readlink "$link")" in "$kb"/skills/*) rm "$link" ;; esac
        done
        for skill in "$kb"/skills/*/; do
          skill=''${skill%/}
          name=''${skill##*/}
          [ -f "$skill/SKILL.md" ] || continue
          if [ -e "$dir/$name" ] || [ -L "$dir/$name" ]; then
            [ "$(readlink "$dir/$name")" = "$skill" ] \
              || echo "llmkb: skill '$name' already exists in $dir, not linked" >&2
          else
            ln -s "$skill" "$dir/$name"
          fi
        done
      '';

      # stdout becomes session context; stays silent unless there is something to report
      kbSessionStart = pkgs.writeShellScript "llmkb-session-start" ''
        kb=${lib.escapeShellArg kbPath}
        if [ ! -d "$kb" ]; then
          echo "The shared knowledge base is not cloned at $kb."
          exit 0
        fi
        ${linkKbSkills}
        shopt -s nullglob
        handoffs=("$kb"/handoffs/active/*.md)
        if (( ''${#handoffs[@]} )); then
          echo "Active handoffs in the shared knowledge base ($kb/handoffs/active/):"
          for handoff in "''${handoffs[@]}"; do echo "- ''${handoff##*/}"; done
        fi
      '';
    in
    {
      config = {
        programs.claude-code = {
          enable = true;
          package = pkgs.llm-agents.claude-code;
          context = builtins.readFile ./claude/context.md + ''

            ## Shared knowledge base

            A personal knowledge base is cloned at `${kbPath}`. Before using it, read
            `${kbPath}/AGENTS.md` and follow its rules.

            - Consult it at the start of a task when preferences, project context, infrastructure,
              machines, existing procedures or an active handoff may be relevant. Use its indexes; do
              not load every file.
            - Record in it durable discoveries and significant decisions that will matter in future
              sessions, as described in its `AGENTS.md`.
            - Use its `handoffs/` directory to pass unfinished work to another session or computer.
            - Do not commit or push changes to it unless I ask.
          '';
          inherit skills;
          settings = {
            advisorModel = "opus";
            includeCoAuthoredBy = false;
            enabledPlugins = {
              "rust-analyzer-lsp@claude-plugins-official" = true;
            };
            effortLevel = "medium";
            theme = "dark-ansi";
            permissions = {
              additionalDirectories = [ kbPath ];
              allow = [
                "Bash(git diff:*)"
                "Edit"
              ];
              ask = [
                "Bash(git push:*)"
              ];
            };
            hooks.SessionStart = [
              {
                hooks = [
                  {
                    type = "command";
                    command = "${kbSessionStart}";
                  }
                ];
              }
            ];
          };
        };

        # Clone only when missing, never touch an existing clone; syncing stays manual.
        # A failure (offline, no key) only warns so activation still succeeds.
        home.activation.llmkb = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
          if [ ! -e ${lib.escapeShellArg kbPath} ]; then
            run mkdir -p ${lib.escapeShellArg (dirOf kbPath)}
            if ! run env \
              PATH=${
                lib.makeBinPath [
                  pkgs.git
                  pkgs.openssh
                ]
              }:"$PATH" \
              GIT_SSH_COMMAND="ssh -o BatchMode=yes -o StrictHostKeyChecking=accept-new" \
              ${lib.getExe config.programs.jujutsu.package} git clone --colocate \
              ${kbRemote} ${lib.escapeShellArg kbPath}; then
              warnEcho "Could not clone the LLM knowledge base into ${kbPath}; clone it manually"
            fi
          fi
          run ${linkKbSkills}
        '';

        # TODO Decide if it's needed at all
        # if so add check for desktop env before adding
        # home.packages = with pkgs.llm-agents; [ claude-desktop ];
      };
    };
}
