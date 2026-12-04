{
  config,
  lib,
  pkgs,
  ...
}:
let
  network = import ../network.nix;
  routes = pkgs.runCommand "anubis-traefik-routes" { } ''
    mkdir -p "$out"
    ${lib.concatStringsSep "\n" (
      lib.mapAttrsToList (
        name: file: "cp ${file} \"$out\"/${lib.escapeShellArg "${name}.toml"}"
      ) config.anubis.traefik.routes
    )}
  '';
  compose = "${pkgs.docker-compose}/bin/docker-compose -f ${./config}/docker-compose.yaml";
  docker = "${config.virtualisation.docker.package}/bin/docker";
in
{
  options.anubis.traefik.routes = lib.mkOption {
    type = lib.types.attrsOf lib.types.path;
    description = "Service-owned Traefik routes keyed by filename stem.";
  };

  config = {
    networking.firewall.interfaces.${network.lanInterface}.allowedTCPPorts = [ 443 ];

    systemd.tmpfiles.rules = [ "d /var/lib/traefik 0700 root root -" ];

    systemd.services.anubis-proxy-network = {
      description = "Anubis shared Docker proxy network";
      requires = [ "docker.service" ];
      after = [ "docker.service" ];
      script = ''
        ${docker} network inspect anubis-proxy >/dev/null 2>&1 || ${docker} network create anubis-proxy
      '';
      serviceConfig = {
        Type = "oneshot";
        RemainAfterExit = true;
      };
    };

    systemd.services.traefik = {
      description = "Anubis HTTPS proxy";
      wantedBy = [ "multi-user.target" ];
      requires = [ "anubis-proxy-network.service" ];
      wants = [
        "network-online.target"
        "tailscale-online.target"
      ];
      after = [
        "anubis-proxy-network.service"
        "network-online.target"
        "tailscale-online.target"
      ];
      environment = {
        LAN_ADDRESS = network.lanAddress;
        TAILSCALE_ADDRESS = network.tailscaleAddress;
        TRAEFIK_ROUTES = routes;
        CLOUDFLARE_TOKEN_FILE = config.age.secrets.traefik-cloudflare-token.path;
      };
      restartTriggers = [ config.age.secrets.traefik-cloudflare-token.file ];
      serviceConfig = {
        Type = "oneshot";
        RemainAfterExit = true;
        ExecStart = "${compose} up -d --force-recreate --wait";
        ExecStopPost = "${compose} stop";
      };
    };
  };
}
