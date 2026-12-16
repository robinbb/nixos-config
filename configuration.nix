{
  config,
  pkgs,
  nixpkgs-unstable,
  ...
}:

let
  # nixpkgs-unstable is the flake input of the same name (see flake.nix).
  unstable = import nixpkgs-unstable {
    inherit (pkgs.stdenv.hostPlatform) system;
    config.allowUnfreePredicate = pkg: builtins.elem (pkgs.lib.getName pkg) [ "claude-code" ];
  };
in
{
  imports = [
    ./hardware-configuration.nix
    ./cachix.nix
    ./ssh.nix
  ];

  hardware.enableRedistributableFirmware = true;
  hardware.cpu.intel.updateMicrocode = true;

  boot.loader.grub.enable = true;
  boot.loader.grub.devices = [ "/dev/disk/by-id/wwn-0x55cd2e414c8915df" ];
  boot.loader.grub.configurationLimit = 10;

  # Empty /tmp at each boot. Between boots, systemd also deletes files in
  # /tmp that have not been touched for 10 days.
  boot.tmp.cleanOnBoot = true;

  networking.hostId = "00112233";
  boot.supportedFilesystems = [ "zfs" ];
  boot.zfs.requestEncryptionCredentials = true;
  boot.zfs.forceImportRoot = false;
  services.zfs.autoScrub.enable = true; # monthly integrity check of the pool
  services.smartd.enable = true; # watches the SSD's health and logs warnings

  networking.hostName = "think-p300";

  networking.useDHCP = false;
  networking.interfaces.eno1.useDHCP = true;

  environment.systemPackages =
    with pkgs;
    [
      # Unused UI packages:
      #
      # brave
      # discord
      # signal-desktop
      # slack
      # vlc
      # zoom-us
      bat
      cachix
      git
      gnupg
      hledger
      htop
      hugo
      neovim
      nushell
      ripgrep
      ruby
      smartmontools
      syncthing
      tmux
      unzip
      vim
      wget
      zip
    ]
    ++ [ unstable.claude-code ];

  console.earlySetup = true;
  console.useXkbConfig = true; # console keymap from the xkb settings below
  services.xserver.xkb.layout = "us";
  services.xserver.xkb.variant = "dvorak";

  services.tailscale.enable = true;

  # Run robinbb's existing Syncthing instance as a service. Devices and
  # folders stay managed in its web interface (http://127.0.0.1:8384).
  services.syncthing = {
    enable = true;
    user = "robinbb";
    group = "users";
    dataDir = "/home/robinbb";
    configDir = "/home/robinbb/.local/state/syncthing";
    overrideDevices = false;
    overrideFolders = false;
    openDefaultPorts = true; # TCP/UDP 22000 for transfers, UDP 21027 for discovery
  };

  # The synced folders live in their own dataset, whose quota keeps
  # Syncthing from filling the pool that / and /home share. NixOS does not
  # manage ZFS properties, so the quota was set by hand:
  #
  #   zfs create -o mountpoint=legacy -o quota=80G zroot/root/sync
  #
  # Syncthing starts only once the dataset is mounted, so that it never
  # sees an empty ~/Sync.
  fileSystems."/home/robinbb/Sync" = {
    device = "zroot/root/sync";
    fsType = "zfs";
  };
  systemd.services.syncthing.unitConfig.RequiresMountsFor = [ "/home/robinbb/Sync" ];

  programs.firefox.enable = true;
  programs.direnv.enable = true; # with nix-direnv, which this enables too

  # nh wraps nixos-rebuild: `nh os switch` shows the package changes and
  # asks before switching. NH_FLAKE points it at this repository.
  programs.nh = {
    enable = true;
    flake = "/etc/nixos";
  };
  programs.zsh = {
    enable = true;
    autosuggestions.enable = true;
    syntaxHighlighting.enable = true;
  };

  services.xserver.enable = true;
  services.xserver.desktopManager.xfce.enable = true;
  services.xserver.displayManager.lightdm.enable = true;

  services.pipewire = {
    enable = true;
    pulse.enable = true;
  };

  services.xrdp.enable = true;
  services.xrdp.defaultWindowManager = "xfce4-session";
  # Remote desktop is reachable only through Tailscale.
  networking.firewall.interfaces.tailscale0.allowedTCPPorts = [ 3389 ];

  users.users.robinbb = {
    isNormalUser = true;
    extraGroups = [
      "wheel"
      "audio"
    ];
    shell = pkgs.zsh;
    openssh.authorizedKeys.keys = [
      "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIKgqUmPrZwBkOtlDgkft1yVL0YoDKdTr6lWvsoNUP6yA"
    ];
  };

  # The NixOS release with which this system's stateful data was first set
  # up; it is not the release that the system runs. Do not change it when
  # upgrading. (The system was installed with 20.03; this value has been
  # 20.09 since January 2021.) See `man configuration.nix`.
  system.stateVersion = "20.09";

  # This system is built from a flake (see flake.nix), so channels are not
  # used. NIX_PATH resolves <nixpkgs> to the system's pinned nixpkgs, and the
  # nix-channel command is removed.
  nix.channel.enable = false;

  # The nix command and flakes, for every user and for root (sudo, nh, the
  # daemon), so that no command needs --extra-experimental-features.
  nix.settings.experimental-features = [
    "nix-command"
    "flakes"
  ];

  # Only administrators may use the Nix daemon or run sudo.
  nix.settings.allowed-users = [ "@wheel" ];
  security.sudo.execWheelOnly = true;
}
