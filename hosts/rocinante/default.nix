{ lib, pkgs, ... }:
{
  imports = [
    ./hardware-configuration.nix
    ../../modules/common.nix
    ../../modules/host-metrics.nix
    ../../modules/tailnet-access.nix
    ../../modules/syncthing.nix
    ../../modules/desktop.nix
    ../../modules/hyprland.nix
    ../../modules/theming.nix
    ../../modules/audio.nix
    ../../modules/apps.nix
    ../../modules/voxtype.nix
    ../../modules/bluetooth.nix
    ../../modules/docker.nix
    ../../modules/android.nix
    ../../modules/wifi.nix
  ];

  services.tailnet-access.configFile = ./tailnets.yaml;
  services.tailscale.enable = lib.mkForce false;
  networking.firewall.trustedInterfaces = lib.mkForce [ "lo" ];

  networking.hostName = "rocinante";
  networking.hosts."127.0.0.1" = [
    "sakyaresearch.test"
    "dzongpaliterature.test"
  ];

  # Allow Spotify Connect discovery on the local Wi-Fi network.
  networking.firewall.interfaces.wlan0.allowedUDPPorts = [ 5353 ];

  environment.systemPackages = with pkgs; [
    devenv
    proton-vpn
    transmission_4-gtk
  ];

  services.fwupd.enable = true;

  systemd.services.opentelemetry-collector = {
    wants = [ "hydrascale.service" ];
    after = [ "hydrascale.service" ];
  };

  services.syncthing.settings.devices."Anubis" = {
    id = "XKCUYNX-5YNGOCQ-K3DVKK4-2F23UOW-E2MEM53-URT5FFE-PFBHGHF-LLSQQAI";
  };

  services.syncthing.settings.folders = {
    "Documents" = {
      id = "d6pbp-k3jur";
      path = "/home/hschne/Documents";
      devices = [
        "Diskstation"
        "Anubis"
      ];
      type = "sendreceive";
    };
    "Pictures" = {
      id = "7epys-jcu7w";
      path = "/home/hschne/Pictures";
      devices = [
        "Diskstation"
        "Anubis"
      ];
      type = "sendreceive";
    };
    "Videos" = {
      id = "dxnw7-fqqfc";
      path = "/home/hschne/Videos";
      devices = [
        "Diskstation"
        "Anubis"
      ];
      type = "sendreceive";
    };
  };

  boot.loader.systemd-boot.enable = true;
  boot.loader.systemd-boot.configurationLimit = 3;
  boot.loader.efi.canTouchEfiVariables = true;

  boot.plymouth.enable = true;
  boot.plymouth.theme = "bgrt";
  boot.kernelParams = [
    "quiet"
    "splash"
  ];

  # Compressed RAM swap so heavy dev workloads (Android emulator) stop paging out to nvme.
  zramSwap.enable = true;

  # Radeon/WiFi firmware + AMD microcode.
  hardware.enableRedistributableFirmware = true;
  hardware.cpu.amd.updateMicrocode = true;

  system.nixos.label = "NixOS";

  # Console login only; SSH stays key-only. Change with `passwd`.
  users.users.hschne.initialPassword = "nixos";

  system.stateVersion = "25.11";
}
