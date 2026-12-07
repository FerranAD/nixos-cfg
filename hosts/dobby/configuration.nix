{
  pkgs,
  ...
}:
{
  imports = [
    ./hardware-configuration.nix
    ./disko.nix
    ./agenix.nix

    ../../modules/nixos/backups/backups-client-dobby.nix
    ../../modules/nixos/network/dobby-network.nix
    ../../modules/nixos/tailscale/exit-node.nix
    ../../modules/nixos/users/server-users.nix
    ../../modules/nixos/boot/dobby-boot.nix
    ../../modules/nixos/home-assistant.nix
    ../../modules/nixos/libretranslate.nix
    ../../modules/nixos/nix-settings.nix
    ../../modules/nixos/stirling-pdf.nix
    ../../modules/nixos/proxy/dobby.nix
    ../../modules/nixos/adguardhome.nix
    ../../modules/nixos/tokendrain.nix
    ../../modules/nixos/intel-arc.nix
    ../../modules/nixos/paperless.nix
    ../../modules/nixos/homepage.nix
    ../../modules/nixos/beszel-agent.nix
    ../../modules/nixos/beszel-hub.nix
    ../../modules/nixos/freemarg.nix
    ../../modules/nixos/openssh.nix
    ../../modules/nixos/trilium.nix
    ../../modules/nixos/shiori.nix
    ../../modules/nixos/immich.nix
    ../../modules/nixos/ollama.nix
    ../../modules/nixos/onwatch.nix
    ../../modules/nixos/nixarr.nix
    ../../modules/nixos/newt.nix
    ../../modules/nixos/matrix-whatsapp.nix
    ../../modules/nixos/mautrix-signal.nix
    ../../modules/nixos/lingarr.nix
    ../../modules/nixos/locale.nix
  ];

  virtualisation.containers.enable = true;
  virtualisation.docker.enable = true;
  virtualisation.oci-containers.backend = "docker";

  boot.kernelModules = [ "tun" ];
  users.users.ferran.extraGroups = [ "kvm" ];

  services.glances.enable = true;

  services.tailscale.extraSetFlags = [
    "--accept-dns=false"
  ];

  environment.systemPackages = with pkgs; [
    nvtopPackages.intel
    intel-gpu-tools
    codex
  ];

  system.stateVersion = "24.05";
}
