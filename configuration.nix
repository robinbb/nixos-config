# Edit this configuration file to define what should be installed on
# your system. Help is available in the configuration.nix(5) man page, on
# https://search.nixos.org/options and in the NixOS manual (`nixos-help`).

{ config, lib, pkgs, ... }:

{
  imports =
    [
      ./hardware-configuration.nix
    ];

  hardware.enableAllFirmware = true;

  # bluez 5.87 regression: the remote endpoint cache is loaded incorrectly, so A2DP
  # may fail on reconnection. Upstream fix, released in 5.88. Remove at bluez >= 5.88.
  # https://github.com/bluez/bluez/issues/2321
  hardware.bluetooth.package = pkgs.bluez.overrideAttrs (old: {
    patches = (old.patches or [ ]) ++ [
      (pkgs.fetchpatch {
        name = "bluez-a2dp-fix-remote-sep-cache.patch";
        url = "https://github.com/bluez/bluez/commit/b7d71e5067856b0daf2f1f73b3fc95483236610e.patch";
        hash = "sha256-fx3PQNcIwHitVp2kPE9QUFeFqV3N7cDLeLagN5iNSFk=";
      })
    ];
  });

  # The Bose NC 700 sometimes refuse A2DP while they are also connected to a phone,
  # and BlueZ does not retry, which leaves only the headset profiles. This makes
  # PipeWire request A2DP once more, about 2 s after a partial connection.
  # Side effect: it also tries to connect them when WirePlumber starts (login).
  services.pipewire.wireplumber.extraConfig."51-bose-nc700-a2dp" = {
    "monitor.bluez.rules" = [
      {
        matches = [ { "device.name" = "bluez_card.4C_87_5D_9E_F2_16"; } ];
        actions.update-props."bluez5.auto-connect" = [ "a2dp_sink" ];
      }
    ];
  };

  swapDevices =
    [ { device = "/dev/disk/by-partuuid/6c04262a-f6f3-4b6e-b83d-db414aa26d00"; priority = 10; }
      { device = "/dev/disk/by-partuuid/f8413d07-bc37-4b96-ba0f-d616dc6a1b1f"; priority = 10; }
    ];

  fileSystems."/boot0" =
    { device = "/dev/disk/by-partuuid/25e414d5-0c58-4a94-9a59-1e91f4273369";
      fsType = "vfat";
      options = [ "fmask=0022" "dmask=0022" ];
    };

  fileSystems."/boot1" =
    { device = "/dev/disk/by-partuuid/a1ac031e-beba-45ae-a4bb-6a03bd29e972";
      fsType = "vfat";
      options = [ "fmask=0022" "dmask=0022" ];
    };

  fileSystems."/mnt/sda1" = {
    device = "/dev/disk/by-uuid/6ee2a668-9af9-40fb-96fd-e94bcd667f1d";
    fsType = "ext4";
    options = [ "noatime" "discard" "user" ];
  };

  boot.loader.grub = {
    enable = true;
    configurationLimit = 5;  # To conserve disk space.
    zfsSupport = true;
    efiSupport = true;
    efiInstallAsRemovable = true;
    mirroredBoots = [
      { devices = [ "nodev"]; path = "/boot0"; }
      { devices = [ "nodev"]; path = "/boot1"; }
    ];
  };

  # Mitigation for "Copy Fail" (CVE-2026-31431), and more.
  boot.blacklistedKernelModules = [ "algif_aead" "esp4" "esp6" "rxrpc" ];
  # algif_aead is frequently built-in (CONFIG_CRYPTO_USER_API_AEAD=y), so
  # blacklistedKernelModules is unreliable. Kernel cmdline always works.
  boot.kernelParams = [
    "initcall_blacklist=algif_aead_init"
    "zswap.enabled=1"
    "zfs.zfs_arc_max=17179869184"
  ];
  boot.zswap.enable = true;
  boot.zswap.maxPoolPercent = 20;

  boot.zfs.forceImportRoot = false;

  networking.hostName = "tux1"; # Must match what's in flake.nix
  networking.hostId = "00112233"; # Required for ZFS

  # Pick only one of the below networking options.
  # networking.wireless.enable = true;  # Enables wireless support via wpa_supplicant.
  # networking.networkmanager.enable = true;  # Easiest to use and most distros use this by default.

  # Set your time zone.
  time.timeZone = "America/Vancouver";

  # Select internationalisation properties.
  i18n.defaultLocale = "en_CA.UTF-8";
  console = {
    keyMap = "dvorak";
    # font = "Lat2-Terminus16";
    # useXkbConfig = true; # use xkb.options in tty.
  };

  services.protonmail-bridge = {
    enable = true;
    path = [ pkgs.gnome-keyring ];
  };
  # Bridge resets its vault after three failed starts, so space them out.
  systemd.user.services.protonmail-bridge.serviceConfig.RestartSec = 60;

  services.fstrim.enable = true;

  # Enable the X11 windowing system.
  services.xserver.enable = true;

  # Enable the GNOME Desktop Environment.
  services.displayManager.gdm.enable = true;
  services.desktopManager.gnome.enable = true;

  # Configure keymap in X11
  # services.xserver.xkb.layout = "us";
  # services.xserver.xkb.options = "eurosign:e,caps:escape";

  # Enable CUPS to print documents.
  services.printing.enable = true;

  # Enable sound.
  # services.pulseaudio.enable = true;
  # OR
  # services.pipewire = {
  #   enable = true;
  #   pulse.enable = true;
  # };

  # Enable touchpad support (enabled default in most desktopManager).
  # services.libinput.enable = true;

  users.defaultUserShell = pkgs.zsh;
  users.users.anon = {
    isNormalUser = true;
    description = "Anon";
    extraGroups = [ "networkmanager" "wheel" "docker" ];
    packages = with pkgs; [
      brave
      claude-code
      diffstat
      discord
      direnv
      gh
      # logseq
      markdownlint-cli2
      obsidian
      qbittorrent
      signal-desktop
      syncthing
      trayscale
      unrar
      vlc
      vscode
      wl-clipboard
    ];
  };

  programs = {
    git.enable = true;
    mosh.enable = true;
    zsh.enable = true;
  };

  programs.ssh.enableAskPassword = false;

  programs.neovim = {
    enable = true;
    defaultEditor = true;
  };

  # List packages installed in system profile.
  # You can use https://search.nixos.org/ to find more packages (and options).
  environment.systemPackages = with pkgs; [
    bat
    htop
    isync  # For mbsync
    jq
    libsecret
    lsof
    notmuch
    nushell
    ripgrep
    ruby
    tmux
    tree
    usbutils
    vim
    yadm
    zoxide
  ];

  # Some programs need SUID wrappers, can be configured further or are
  # started in user sessions.
  # programs.mtr.enable = true;
  # programs.gnupg.agent = {
  #   enable = true;
  #   enableSSHSupport = true;
  # };

  services.jellyfin = {
    enable = true;
    openFirewall = true;
  };

  # Enable the OpenSSH daemon.
  services.openssh.enable = true;

  services.tailscale.enable = true;

  services.flatpak.enable = true;

  # Allow unfree packages
  nixpkgs.config.allowUnfree = true;

  nix.settings.experimental-features = [ "nix-command" "flakes" ];

  virtualisation.docker.enable = true;

  # Open ports in the firewall.

  # networking.firewall.allowedTCPPorts = [ 8081 ];

  # networking.firewall.allowedUDPPorts = [ ... ];
  # Or disable the firewall altogether.
  # networking.firewall.enable = false;

  # This option defines the first version of NixOS you have installed on this particular machine,
  # and is used to maintain compatibility with application data (e.g. databases) created on older NixOS versions.
  #
  # Most users should NEVER change this value after the initial install, for any reason,
  # even if you've upgraded your system to a new NixOS release.
  #
  # This value does NOT affect the Nixpkgs version your packages and OS are pulled from,
  # so changing it will NOT upgrade your system - see https://nixos.org/manual/nixos/stable/#sec-upgrading for how
  # to actually do that.
  #
  # This value being lower than the current NixOS release does NOT mean your system is
  # out of date, out of support, or vulnerable.
  #
  # Do NOT change this value unless you have manually inspected all the changes it would make to your configuration,
  # and migrated your data accordingly.
  #
  # For more information, see `man configuration.nix` or https://nixos.org/manual/nixos/stable/options#opt-system.stateVersion .
  system.stateVersion = "25.05"; # Did you read the comment?

}

