{
  inputs,
  pkgs,
  nurPkgs,
  config,
  ...
}:
let
  unstable = import inputs.nixpkgs-unstable {
    system = pkgs.stdenv.hostPlatform.system;
    config = config.nixpkgs.config;
  };
  chatgpt = inputs.llm-agents.packages.${pkgs.stdenv.hostPlatform.system}.chatgpt;
  chatgptWithGtkSchemas = pkgs.symlinkJoin {
    name = "chatgpt-with-gtk-schemas";
    paths = [ chatgpt ];
    nativeBuildInputs = [ pkgs.makeWrapper ];
    postBuild = ''
      rm "$out/bin/chatgpt"
      makeWrapper "${chatgpt}/bin/chatgpt" "$out/bin/chatgpt" \
        --prefix XDG_DATA_DIRS : "${pkgs.gtk3}/share/gsettings-schemas/${pkgs.gtk3.name}"
    '';
  };
in
{
  imports = [
    inputs.home-manager.nixosModules.default

    ./hardware-configuration.nix
    ./agenix.nix
    ./disko.nix

    ../../modules/nixos/backups/backups-client-albus.nix
    ../../modules/nixos/network/albus-network.nix
    ../../modules/nixos/users/albus-users.nix
    ../../modules/nixos/tailscale/client.nix
    ../../modules/nixos/boot/albus-boot.nix
    ../../modules/nixos/power-settings.nix
    ../../modules/nixos/nix-settings.nix
    ../../modules/nixos/openssh.nix
    ../../modules/impermanence.nix
    ../../modules/nixos/nvidia.nix
    ../../modules/nixos/locale.nix
    ../../modules/nixos/docker.nix
    ../../modules/nixos/dnie.nix
    ../../modules/nixos/yubikey

    #Desktop
    ../../modules/nixos/desktop/file-manager.nix
    ../../modules/nixos/desktop/xdg-portal.nix
    ../../modules/nixos/desktop/hyprland.nix
    ../../modules/nixos/desktop/audio.nix
    ../../modules/nixos/desktop/sddm.nix
    ../../modules/catppuccin.nix
  ];

  environment.systemPackages = with pkgs; [
    wget
    git
    gnumake
    agenix-rekey
    hyprmon
    nixos-anywhere
    chatgptWithGtkSchemas
    # texliveFull
    signal-desktop
    onlyoffice-desktopeditors
    htop
    file
    uv
    zip
    unzip
    wallfacer
    unstable.codex
    bubblewrap
    element-desktop
    # jetbrains.pycharm
    vlc
    brave
    nh
    nodejs
    python314
  ];

  programs.wireshark.enable = true;
  programs.nh.enable = true;
  programs.java.enable = true;
  programs.kdeconnect.enable = true;

  # Reinstall the theme once so Firefox activates it even if it is already disabled.
  programs.firefox.policies.Extensions =
    let
      theme = pkgs.fetchurl {
        name = "catppuccin-mocha-lavender.xpi";
        url = "https://addons.mozilla.org/firefox/downloads/file/3990315/catppuccin_mocha_lavender_git-2.0.xpi";
        hash = "sha256-cCkrC4ZSy6tAjRXSYdxRUPaQ+1u6+W9OcxclbH2beTM=";
      };
    in
    {
      Uninstall = [ "{8446b178-c865-4f5c-8ccc-1d7887811ae3}" ];
      Install = [ "file://${theme}" ];
    };

  home-manager = {
    extraSpecialArgs = {
      inherit inputs nurPkgs;
    };
    useGlobalPkgs = true;
    users = {
      "ferran" = import ./home.nix;
    };
  };

  virtualisation.virtualbox.host.enable = true;

  hardware = {
    bluetooth.enable = true;
    uinput.enable = true;
  };

  services.printing.enable = true;
  services.gvfs.enable = true;

  programs.zsh.enable = true;
  programs.zsh.setOptions = [
    "EXTENDED_HISTORY"
    "APPEND_HISTORY"
    # "EMACS"
  ];

  programs.gnupg.agent = {
    enable = true;
    enableSSHSupport = true;
  };

  system.stateVersion = "25.11";
}
