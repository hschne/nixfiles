{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.services.tailnet-access;
  hydrascale = pkgs.stdenvNoCC.mkDerivation rec {
    pname = "hydrascale";
    version = "1.8.2";
    src = pkgs.fetchurl {
      url = "https://github.com/Crank-Git/Hydrascale/releases/download/v${version}/hydrascale_${version}_linux_amd64.tar.gz";
      sha256 = "5220a3028c680eb144d9e06b860e72806906c521e9fc2ba4c237c811c57277d0";
    };
    sourceRoot = ".";
    installPhase = ''
      install -Dm755 hydrascale "$out/bin/hydrascale"
    '';
    meta.platforms = [ "x86_64-linux" ];
  };
in
{
  options.services.tailnet-access.configFile = lib.mkOption {
    type = lib.types.nullOr lib.types.path;
    default = null;
    description = "Hydrascale configuration for the additional tailnets on this host.";
  };

  config = lib.mkIf (cfg.configFile != null) {
    boot.kernel.sysctl."net.ipv4.ip_forward" = 1;
    services.resolved.enable = true;
    environment.systemPackages = [
      hydrascale
      pkgs.tailscale
    ];
    environment.etc."hydrascale/config.yaml".source = cfg.configFile;

    systemd.services.hydrascale = {
      description = "Additional tailnet access";
      wantedBy = [ "multi-user.target" ];
      wants = [
        "network-online.target"
        "systemd-resolved.service"
      ];
      after = [
        "network-online.target"
        "systemd-resolved.service"
        "docker.service"
      ];
      path = with pkgs; [
        tailscale
        iproute2
        iptables
        util-linux
        iputils
        systemd
        procps
      ];
      restartTriggers = [ cfg.configFile ];
      serviceConfig = {
        StateDirectory = "hydrascale";
        StateDirectoryMode = "0700";
        WorkingDirectory = "/var/lib/hydrascale";
        ExecStart = "${hydrascale}/bin/hydrascale serve --config /etc/hydrascale/config.yaml";
        Restart = "on-failure";
      };
    };
  };
}
