{ config, pkgs, ... }:
let
  synapse = config.services.matrix-synapse;
  bridge = config.systemd.services.mautrix-signal;
  domain = synapse.settings.server_name;
in
{
  age.secrets."mautrix-signal.env".rekeyFile = ../../secrets/mautrix-signal.env.age;

  services.postgresql = {
    ensureDatabases = [ "mautrix-signal" ];
    ensureUsers = [
      {
        name = "mautrix-signal";
        ensureDBOwnership = true;
      }
    ];
  };

  # Dobby's existing template1 has a collation version mismatch.
  systemd.services.postgresql-setup.preStart = ''
    psql -d postgres -v ON_ERROR_STOP=1 <<'SQL'
      SELECT $$CREATE DATABASE "mautrix-signal" TEMPLATE template0 ENCODING 'UTF8' LC_COLLATE 'C' LC_CTYPE 'C'$$
      WHERE NOT EXISTS (SELECT FROM pg_database WHERE datname = 'mautrix-signal')
      \gexec
    SQL
  '';

  services.mautrix-signal = {
    enable = true;
    package = pkgs.mautrix-signal.override { withGoolm = true; };
    registerToSynapse = true;
    environmentFile = config.age.secrets."mautrix-signal.env".path;
    serviceDependencies = [
      synapse.serviceUnit
      "postgresql.target"
    ];
    settings = {
      homeserver.address = "http://127.0.0.1:8008";
      appservice = {
        hostname = "127.0.0.1";
        address = "http://127.0.0.1:29328";
      };
      database = {
        type = "postgres";
        uri = "postgresql:///mautrix-signal?host=/run/postgresql";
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
      backfill = {
        enabled = true;
        max_initial_messages = 1000;
      };
    };
  };

  systemd.services.matrix-synapse = {
    requires = [ "mautrix-signal-registration.service" ];
    after = [ "mautrix-signal-registration.service" ];
  };

  # Generate registration before Synapse reads its appservice files.
  systemd.services.mautrix-signal-registration = {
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
}
