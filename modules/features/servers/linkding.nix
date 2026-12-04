{
  flake.nixosModules.linkding = {
    config = {
      # SQLite in /var/lib/linkding; listens on 127.0.0.1:9090 (the module defaults), reached
      # only via the tsnsrv `linkding` node. Create the first user with
      # `sudo linkding-manage createsuperuser`.
      services.linkding = {
        enable = true;
        settings = {
          # tsnsrv terminates TLS, so Django sees plain HTTP and would reject the https Origin
          # of every form POST (login included) as a CSRF failure
          LD_CSRF_TRUSTED_ORIGINS = "https://linkding.taila32e5.ts.net";
        };
      };
    };
  };
}
