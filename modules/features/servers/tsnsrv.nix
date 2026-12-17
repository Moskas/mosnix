{ inputs, ... }:
{
  # Per-service Tailscale identities: each entry below registers its own tailnet
  # node (flat MagicDNS name, e.g. vault.taila32e5.ts.net) with its own
  # auto-renewed TLS cert, proxying to a service bound on laffey's localhost.
  # No inbound firewall ports are needed - tsnsrv nodes dial out over tailscale.
  flake.nixosModules.tsnsrvProxy =
    { config, ... }:
    {
      imports = [ inputs.tsnsrv.nixosModules.default ];
      config = {
        services.tsnsrv = {
          enable = true;
          defaults = {
            authKeyPath = config.sops.secrets.tsnsrv_authkey.path;
            # Keep stable node identities / tailnet IPs across restarts.
            ephemeral = false;
          };
          services = {
            atuin.toURL = "http://127.0.0.1:8888";
            cache.toURL = "http://127.0.0.1:5000";
            dashboard.toURL = "http://127.0.0.1:8080";
            deluge.toURL = "http://127.0.0.1:8112";
            git.toURL = "http://127.0.0.1:3000";
            grocy.toURL = "http://127.0.0.1:80";
            immich.toURL = "http://127.0.0.1:2283";
            jelly.toURL = "http://127.0.0.1:8096";
            jellystat.toURL = "http://127.0.0.1:3010";
            linkding.toURL = "http://127.0.0.1:9090";
            n8n.toURL = "http://127.0.0.1:5678";
            redlib.toURL = "http://127.0.0.1:3080";
            searx.toURL = "http://127.0.0.1:8192";
            slskd.toURL = "http://127.0.0.1:5030";
            vault.toURL = "http://127.0.0.1:8222";
          };
        };
      };
    };
}
