{
  flake.nixosModules.jellystat =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    {
      config = {
        sops.secrets.jellystat_jwt_secret = {
          mode = "0400";
        };
        services.jellystat = {
          enable = true;
          # The packaged bin/jellystat cds into share/jellystat, overriding the module's
          # WorkingDirectory, but the sync/backup workers are spawned with paths relative to
          # backend/ (./tasks/*.js) and die with MODULE_NOT_FOUND. Re-wrap it to start there.
          package = pkgs.symlinkJoin {
            inherit (pkgs.jellystat) name version meta;
            paths = [ pkgs.jellystat ];
            # Keeps the original wrapper (and its nodejs), changing only the cd target
            postBuild = ''
              cp --remove-destination ${lib.getExe pkgs.jellystat} $out/bin/jellystat
              substituteInPlace $out/bin/jellystat \
                --replace-fail "cd '${pkgs.jellystat}/share/jellystat'" \
                  "cd '${pkgs.jellystat}/share/jellystat/backend'"
            '';
          };
          # Uses a local PostgreSQL database over the Unix socket (peer auth), so there is no
          # database password to manage
          database.createLocally = true;
          secretFiles.JWT_SECRET = config.sops.secrets.jellystat_jwt_secret.path;
          settings = {
            # Reached only via the tsnsrv `jellystat` node; 3000 (the default) is Forgejo
            JS_LISTEN_IP = "127.0.0.1";
            JS_PORT = 3010;
          };
        };
      };
    };
}
