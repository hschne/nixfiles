{ config, pkgs, ... }:
let
  compose = "${pkgs.docker-compose}/bin/docker-compose -f ${./config}/docker-compose.yaml";
  secret = config.age.secrets.clickstack-env;
in
{
  systemd.tmpfiles.rules = [
    "d /var/lib/clickstack 0700 root root -"
    "d /var/lib/clickstack/clickhouse 0700 root root -"
    "d /var/lib/clickstack/mongodb 0700 root root -"
  ];

  systemd.services.clickstack = {
    description = "ClickStack observability";
    wantedBy = [ "multi-user.target" ];
    requires = [ "anubis-proxy-network.service" ];
    after = [
      "anubis-proxy-network.service"
      "systemd-tmpfiles-setup.service"
    ];
    environment.COMPOSE_ENV_FILES = secret.path;
    restartTriggers = [ secret.file ];
    serviceConfig = {
      Type = "oneshot";
      RemainAfterExit = true;
      TimeoutStartSec = "15min";
      ExecStart = "${compose} up -d --force-recreate --wait --wait-timeout 180";
      ExecStopPost = "${compose} stop";
    };
  };
}
