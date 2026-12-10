{
  inputs,
  ...
}:
{
  imports = [
    inputs.impermanence.nixosModules.impermanence
  ];

  boot.initrd.systemd.services.impermanence-root-rollover = {
    wantedBy = [ "initrd-root-device.target" ];
    wants = [ "dev-root_vg-root.device" ];
    after = [ "dev-root_vg-root.device" ];
    before = [ "sysroot.mount" ];
    requires = [ "systemd-cryptsetup@crypted.service" ];

    serviceConfig.Type = "oneshot";

    script = ''
      mkdir -p /btrfs_tmp
      mount -o subvol=/ /dev/root_vg/root /btrfs_tmp

      if [[ -e /btrfs_tmp/root ]]; then
        mkdir -p /btrfs_tmp/old_roots
        timestamp=$(date "+%Y-%m-%d_%H:%M:%S")
        old_root="/btrfs_tmp/old_roots/$timestamp"
        suffix=0
        while [[ -e "$old_root" ]]; do
          suffix=$((suffix + 1))
          old_root="/btrfs_tmp/old_roots/$timestamp-$suffix"
        done
        mv /btrfs_tmp/root "$old_root"
      fi

      delete_subvolume_recursively() {
        IFS=$'\n'
        for i in $(btrfs subvolume list -o "$1" | cut -f 9- -d ' '); do
          delete_subvolume_recursively "/btrfs_tmp/$i"
        done
        btrfs subvolume delete "$1"
      }

      if [[ -d /btrfs_tmp/old_roots ]]; then
        for i in $(find /btrfs_tmp/old_roots/ -mindepth 1 -maxdepth 1 -mtime +30); do
          delete_subvolume_recursively "$i"
        done
      fi

      btrfs subvolume create /btrfs_tmp/root

      umount /btrfs_tmp
    '';
  };

  # Fix agenix ssh key being not mounted at startup
  age.identityPaths = [
    "/persist/system/etc/nixos/agenix-albus"
  ];

  # Stop sudo explaining to be careful on the first usage
  security.sudo.extraConfig = ''
    	Defaults lecture=never
  '';

  # Issue: https://github.com/nix-community/impermanence/issues/229
  # Can't use bind with machine-id...
  systemd.tmpfiles.rules = [
    "L /etc/machine-id - - - - /persist/etc/machine-id"
  ];

  fileSystems."/persist".neededForBoot = true;

  environment.persistence."/persist/system" = {
    hideMounts = true;
    directories = [
      "/etc/nixos"
      "/var/lib/nixos"
      "/var/lib/systemd/coredump"
      "/var/log"
      "/var/lib/tailscale"
      "/var/lib/bluetooth"
      "/var/lib/power-profiles-daemon"
      "/var/lib/systemd/backlight/"
      "/etc/NetworkManager/system-connections"
    ];
  };

  programs.fuse.userAllowOther = true;
  home-manager.users.ferran = {
    home.persistence."/persist/home" = {
      directories = [
        "projects"
        "data"
        "nixos-cfg"
        ".gnupg"
        ".ssh"
        ".local/share/keyrings"
        ".bitmonero"
        ".local/share/docker"
        ".cache/uv"
        ".local/share/uv"
        ".config/cat_installer" # eduroam
        ".config/kdeconnect"
        ".config/VSCodium"
        ".config/Code"
        ".config/vesktop"
        ".config/Signal"
        ".config/Element"
        ".config/Slack"
        ".config/gh"
        ".config/nwg-displays"
        ".vscode-oss"
        ".vscode"
        ".vscode-shared"
        ".mozilla"
        ".config/BraveSoftware/Brave-Browser/"
        ".thunderbird"
        ".local/share/direnv"
        "VirtualBox VMs"
        "Zotero"
        ".zotero"
        ".zsh"
        ".local/share/zoxide"
        ".password-store"
        ".local/state/wireplumber"
        ".local/share/PrismLauncher"
        ".oci/"
        ".config/JetBrains"
        ".cache/JetBrains"
        ".local/share/JetBrains"
        ".config/github-copilot"
        ".codex"
      ];
    };
  };
}
