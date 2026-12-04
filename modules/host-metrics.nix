{ config, ... }:
{
  age.secrets.clickstack-publisher-env.file = ../hosts/anubis/secrets/clickstack-publisher-env.age;

  services.opentelemetry-collector = {
    enable = true;
    configFile = ./host-metrics.yaml;
  };

  systemd.services.opentelemetry-collector = {
    wants = [ "network-online.target" ];
    after = [ "network-online.target" ];
    environment.HOST_NAME = config.networking.hostName;
    restartTriggers = [ config.age.secrets.clickstack-publisher-env.file ];
    serviceConfig.EnvironmentFile = config.age.secrets.clickstack-publisher-env.path;
  };
}
