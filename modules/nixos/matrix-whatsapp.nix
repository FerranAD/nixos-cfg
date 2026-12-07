{ config, pkgs, ... }:
let
  domain = "matrix.aranferran.com";
  ntfyDomain = "ntfy.aranferran.com";
  tailnetClients = "ClientIP(`100.64.0.0/10`) || ClientIP(`fd7a:115c:a1e0::/48`)";
  port = 8008;
  synapse = config.services.matrix-synapse;
  bridge = config.systemd.services.mautrix-whatsapp;
in
{
  services.postgresql = {
    ensureDatabases = [
      "matrix-synapse"
      "mautrix-whatsapp"
    ];
    ensureUsers = [
      {
        name = "matrix-synapse";
        ensureDBOwnership = true;
      }
      {
        name = "mautrix-whatsapp";
        ensureDBOwnership = true;
      }
    ];
  };

  # Use template0 for fresh service databases, with C collation for Synapse.
  systemd.services.postgresql-setup.preStart = ''
    psql -d postgres -v ON_ERROR_STOP=1 <<'SQL'
      SELECT $$CREATE DATABASE "matrix-synapse" TEMPLATE template0 ENCODING 'UTF8' LC_COLLATE 'C' LC_CTYPE 'C'$$
      WHERE NOT EXISTS (SELECT FROM pg_database WHERE datname = 'matrix-synapse')
      \gexec
      SELECT $$CREATE DATABASE "mautrix-whatsapp" TEMPLATE template0 ENCODING 'UTF8' LC_COLLATE 'C' LC_CTYPE 'C'$$
      WHERE NOT EXISTS (SELECT FROM pg_database WHERE datname = 'mautrix-whatsapp')
      \gexec
    SQL
  '';

  age.secrets."synapse-registration.yaml" = {
    rekeyFile = ../../secrets/synapse-registration.yaml.age;
    owner = "matrix-synapse";
  };
  age.secrets."mautrix-whatsapp.env".rekeyFile = ../../secrets/mautrix-whatsapp.env.age;

  services.matrix-synapse = {
    enable = true;
    extraConfigFiles = [ config.age.secrets."synapse-registration.yaml".path ];
    settings = {
      server_name = domain;
      public_baseurl = "https://${domain}/";
      enable_registration = false;
      federation_domain_whitelist = [ ];
      url_preview_enabled = false;
      # Synapse reaches the local Matrix push gateway through Traefik.
      ip_range_whitelist = [ "127.0.0.1/32" ];
      listeners = [
        {
          inherit port;
          bind_addresses = [ "127.0.0.1" ];
          type = "http";
          tls = false;
          x_forwarded = true;
          resources = [ { names = [ "client" ]; } ];
        }
      ];
    };
  };

  services.mautrix-whatsapp = {
    enable = true;
    package = pkgs.mautrix-whatsapp.override { withGoolm = true; };
    registerToSynapse = true;
    environmentFile = config.age.secrets."mautrix-whatsapp.env".path;
    serviceDependencies = [
      synapse.serviceUnit
      "postgresql.target"
    ];
    settings = {
      homeserver = {
        address = "http://127.0.0.1:${toString port}";
        domain = domain;
      };
      appservice = {
        hostname = "127.0.0.1";
        address = "http://127.0.0.1:29318";
      };
      database = {
        type = "postgres";
        uri = "postgresql:///mautrix-whatsapp?host=/run/postgresql";
      };
      bridge = {
        permissions."@ferran:${domain}" = "admin";
        relay.enabled = false;
      };
      provisioning.shared_secret = "disable";
      encryption = {
        allow = true;
        default = true;
        require = true;
        pickle_key = "$ENCRYPTION_PICKLE_KEY";
      };
      network.displayname_template = ''{{or .FullName .BusinessName .PushName .Phone .RedactedPhone "Unknown user"}}'';
      network.history_sync = {
        request_full_sync = true;
        max_initial_conversations = -1;
      };
      backfill = {
        enabled = true;
        max_initial_messages = 1000;
      };
    };
  };

  systemd.services.matrix-synapse = {
    requires = [ "mautrix-whatsapp-registration.service" ];
    after = [ "mautrix-whatsapp-registration.service" ];
  };

  # The native bridge module normally generates registration after Synapse starts.
  systemd.services.mautrix-whatsapp-registration = {
    script = bridge.preStart;
    serviceConfig = {
      inherit (bridge.serviceConfig)
        User
        Group
        StateDirectory
        EnvironmentFile
        ;
      Type = "oneshot";
      RemainAfterExit = true;
    };
  };

  networking.hosts."127.0.0.1" = [ ntfyDomain ];

  services.ntfy-sh = {
    enable = true;
    settings = {
      base-url = "https://${ntfyDomain}";
      listen-http = "127.0.0.1:2586";
      behind-proxy = true;
      auth-default-access = "deny-all";
      auth-access = [ "*:up*:rw" ];
    };
  };

  services.traefik.dynamicConfigOptions.http = {
    routers.matrix = {
      entryPoints = [ "websecure" ];
      rule = "Host(`${domain}`) && (${tailnetClients})";
      service = "matrix";
      tls.certResolver = "letsencrypt";
    };
    services.matrix.loadBalancer.servers = [ { url = "http://127.0.0.1:${toString port}"; } ];
    routers.ntfy = {
      entryPoints = [ "websecure" ];
      rule = "Host(`${ntfyDomain}`) && (${tailnetClients} || ClientIP(`127.0.0.1`))";
      service = "ntfy";
      tls.certResolver = "letsencrypt";
    };
    services.ntfy.loadBalancer.servers = [
      { url = "http://${config.services.ntfy-sh.settings.listen-http}"; }
    ];
  };
}
