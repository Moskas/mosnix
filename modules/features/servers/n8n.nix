{
  # n8n 3.x is only shipped as an image, so it runs from upstream's images under podman
  # instead of the nixpkgs package and module.
  flake.nixosModules.n8n =
    { config, ... }:
    let
      version = "3.6.6";
      dataDir = "/var/lib/n8n-container";
      # Where the old services.n8n (DynamicUser) kept its data
      legacyDir = "/var/lib/private/n8n/.n8n";
      # The images run as uid 1000 (`node`, `runner`); --userns=host keeps it 1000 on the
      # host instead of the per-start range laffey's userns=auto default would pick.
      uid = "1000";
      extraOptions = [
        "--network=host"
        "--userns=host"
      ];
    in
    {
      config = {
        sops = {
          secrets = {
            # Shared secret between n8n's task broker and its runners
            n8n_runners_auth_token = {
              mode = "0400";
            };
            # OPENAI_API_KEY=..., read by workflows via $env
            n8n_env = {
              mode = "0400";
            };
          };
          # podman reads env files as root on the host, so the secrets can stay root-only
          templates."n8n-runners.env".content = ''
            N8N_RUNNERS_AUTH_TOKEN=${config.sops.placeholder.n8n_runners_auth_token}
          '';
        };

        virtualisation.podman.enable = true;
        virtualisation.oci-containers.containers = {
          n8n = {
            image = "docker.io/n8nio/n8n:${version}@sha256:fa684c10c77035ade488097fb854fbe172685c4274471f10226b28ee46a6c2ec";
            inherit extraOptions;
            volumes = [ "${dataDir}:/home/node/.n8n" ];
            environmentFiles = [
              config.sops.secrets.n8n_env.path
              config.sops.templates."n8n-runners.env".path
            ];
            environment = {
              # Do not set N8N_ENCRYPTION_KEY: the existing one lives in the data dir's
              # config file and replacing it orphans every stored credential.
              GENERIC_TIMEZONE = config.time.timeZone;
              N8N_DIAGNOSTICS_ENABLED = "false";
              N8N_VERSION_NOTIFICATIONS_ENABLED = "false";

              # Runners live in the n8n-runners container
              N8N_RUNNERS_MODE = "external";
              N8N_RUNNERS_BROKER_LISTEN_ADDRESS = "127.0.0.1";
              N8N_RUNNERS_BROKER_PORT = "5679";
              N8N_RUNNERS_TASK_REQUEST_TIMEOUT = "120";

              N8N_MCP_ENABLED = "true";
              N8N_MCP_SERVER_MODE = "sse";
              # Workflows call internal services (slide-renderer, etc.) and read $env
              N8N_SSRF_PROTECTION_ENABLED = "false";
              N8N_BLOCK_ENV_ACCESS_IN_NODE = "false";

              # Reached only via the tsnsrv `n8n` node; bind localhost and emit
              # correct external URLs (WEBHOOK_URL is baked into every webhook node).
              N8N_LISTEN_ADDRESS = "127.0.0.1";
              N8N_PORT = "5678";
              N8N_HOST = "n8n.taila32e5.ts.net";
              N8N_PROTOCOL = "https";
              N8N_EDITOR_BASE_URL = "https://n8n.taila32e5.ts.net/";
              WEBHOOK_URL = "https://n8n.taila32e5.ts.net/";
              N8N_PROXY_HOPS = "1";
            };
          };

          # JavaScript and Python runners; health checks listen on 5680-5682
          n8n-runners = {
            image = "docker.io/n8nio/runners:${version}@sha256:4dd30d1b26f4239f719c1d8f4ef9ae5a7d7b70ff69564c9b1ebdd70845c30d38";
            inherit extraOptions;
            dependsOn = [ "n8n" ];
            environmentFiles = [ config.sops.templates."n8n-runners.env".path ];
            environment = {
              GENERIC_TIMEZONE = config.time.timeZone;
              N8N_RUNNERS_TASK_BROKER_URI = "http://127.0.0.1:5679";
            };
          };
        };

        systemd.tmpfiles.settings.n8n.${dataDir}.d = {
          user = uid;
          group = uid;
          mode = "0700";
        };

        # One-time copy of the old services.n8n data. The original stays in place as a
        # rollback copy; delete it once 3.x runs fine.
        systemd.services.podman-n8n.preStart = ''
          if [ ! -e ${dataDir}/config ] && [ -d ${legacyDir} ]; then
            echo "Copying n8n data from ${legacyDir}"
            cp -a ${legacyDir}/. ${dataDir}/
            chown -R ${uid}:${uid} ${dataDir}
          fi
        '';
      };
    };

}
