{ inputs, ... }:
{
  # Nachtalb's fork: extra GraphQL and scrape backends for when Reddit refuses anonymous JSON.
  # Its flake only builds x86_64-linux.
  flake.nixosModules.redlib =
    { lib, pkgs, ... }:
    {
      config = {
        # Reached via the tsnsrv `redlib` node (redlib.taila32e5.ts.net)
        services.redlib = {
          enable = true;
          # The fork leaves out meta.mainProgram, which the module's getExe needs
          package = lib.addMetaAttrs {
            mainProgram = "redlib";
          } inputs.redlib.packages.${pkgs.stdenv.hostPlatform.system}.default;
          address = "127.0.0.1";
          port = 3080;
          settings = {
            REDLIB_DEFAULT_THEME = "system";
            REDLIB_DEFAULT_POST_SORT = "new";
            REDLIB_DEFAULT_USE_HLS = "on";
            REDLIB_DEFAULT_DISABLE_VISIT_REDDIT_CONFIRMATION = "on";
            REDLIB_ENABLE_RSS = "on";
            REDLIB_FULL_URL = "https://redlib.taila32e5.ts.net";
            REDLIB_ROBOTS_DISABLE_INDEXING = "on";
          };
        };
      };
    };
}
