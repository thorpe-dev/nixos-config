# Edit this configuration file to define what should be installed on
# your system.  Help is available in the configuration.nix(5) man page
# and in the NixOS manual (accessible by running ‘nixos-help’).

{ pkgs, ... }:

let
  local = import ./local.nix;
in
{
  imports =
    [ # Include the results of the hardware scan.
      ./hardware-configuration.nix
      ./codex-node.nix
    ];

  # Bootloader.
  boot.loader.systemd-boot.enable = true;
  boot.loader.systemd-boot.configurationLimit = 10;
  boot.loader.efi.canTouchEfiVariables = true;

  # Use latest kernel.
  boot.kernelPackages = pkgs.linuxPackages_latest;

  networking.hostName = local.hostName or "nixos";
  # networking.wireless.enable = true;  # Enables wireless support via wpa_supplicant.

  # Configure network proxy if necessary
  # networking.proxy.default = "http://user:password@proxy:port/";
  # networking.proxy.noProxy = "127.0.0.1,localhost,internal.domain";

  # Enable networking
  networking.networkmanager = {
    enable = true;
    dispatcherScripts = [
      {
        source = pkgs.writeShellScript "tailscale-uplink-offload" ''
          if [ "$2" = up ] && [ -e "/sys/class/net/$1/device" ]; then
            ${pkgs.ethtool}/bin/ethtool -K "$1" rx-udp-gro-forwarding on rx-gro-list off
          fi
        '';
      }
    ];
  };

  # Disable sleep
  environment.etc."systemd/sleep.conf.d/90-disable-sleep.conf".text = ''
    [Sleep]
    AllowSuspend=no
    AllowHibernation=no
    AllowHybridSleep=no
    AllowSuspendThenHibernate=no
  '';

  # Apply updates from the configured stable channel during the local maintenance window.
  system.autoUpgrade = {
    enable = true;
    dates = "04:00";
    randomizedDelaySec = "30min";
    allowReboot = true;
    rebootWindow = {
      lower = "04:00";
      upper = "06:00";
    };
  };

  nix.settings = {
    auto-optimise-store = true;
    experimental-features = [ "nix-command" "flakes" ];
  };
  nix.gc = {
    automatic = true;
    dates = "weekly";
    options = "--delete-older-than 30d";
  };

  # Prefer compressed RAM before falling back to the disk swap partition.
  zramSwap = {
    enable = true;
    memoryPercent = 25;
    priority = 100;
  };

  services.smartd.enable = true;
  services.fwupd.enable = true;
  services.journald.settings.Journal = {
    Storage = "persistent";
    SystemMaxUse = "1G";
  };

  # Set your time zone.
  time.timeZone = local.timeZone;

  # Select internationalisation properties.
  i18n.defaultLocale = "en_US.UTF-8";

  i18n.extraLocaleSettings = {
    LC_ADDRESS = "en_US.UTF-8";
    LC_IDENTIFICATION = "en_US.UTF-8";
    LC_MEASUREMENT = "en_US.UTF-8";
    LC_MONETARY = "en_US.UTF-8";
    LC_NAME = "en_US.UTF-8";
    LC_NUMERIC = "en_US.UTF-8";
    LC_PAPER = "en_US.UTF-8";
    LC_TELEPHONE = "en_US.UTF-8";
    LC_TIME = "en_US.UTF-8";
  };

  # Configure keymap in X11
  services.xserver.xkb = {
    layout = "us";
    variant = "";
  };

  assertions = [
    {
      assertion = local.username != "codex-node";
      message = "Choose a different admin username in local.nix. codex-node is reserved for Codex remote control.";
    }
  ];

  users.users.${local.username} = {
    isNormalUser = true;
    description = local.fullName;
    extraGroups = [ "networkmanager" "wheel" ];
    packages = with pkgs; [];
  };

  security.sudo.extraRules = [
    {
      users = [ local.username ];
      commands = [ { command = "ALL"; options = [ "NOPASSWD" ]; } ];
    }
  ];

  # Allow unfree packages
  nixpkgs.config.allowUnfree = true;

  # List packages installed in system profile. To search, run:
  # $ nix search wget
  environment.systemPackages = with pkgs; [
    bubblewrap
    codex
    git
    neovim
    vim
    wget

    # Search and navigation
    fd
    fzf
    ripgrep
    tree

    # Diagnostics
    btop
    lsof
    ncdu
    pciutils
    smartmontools
    strace
    usbutils

    # Development
    curl
    jq
    nixfmt
    shellcheck
    tmux
    unzip
    yq-go
    zip
  ];

  # support ghostty and other terminals
  environment.enableAllTerminfo = true;

  # Rex installs its upstream Linux executable in ~/.local/bin.
  programs.nix-ld.enable = true;
  environment.localBinInPath = true;

  # Some programs need SUID wrappers, can be configured further or are
  # started in user sessions.
  # programs.mtr.enable = true;
  # programs.gnupg.agent = {
  #   enable = true;
  #   enableSSHSupport = true;
  # };

  # List services that you want to enable:

  # Enable the OpenSSH daemon.
  services.openssh = {
    enable = true;
    openFirewall = false;
    settings = {
      PermitRootLogin = "no";
      PubkeyAuthentication = true;
      PasswordAuthentication = false;
      KbdInteractiveAuthentication = false;
      ChallengeResponseAuthentication = false;
    };
  };

  services.tailscale = {
    enable = true;
    openFirewall = true;
    useRoutingFeatures = "server";
    extraSetFlags = [ "--advertise-exit-node" ];
  };

  networking.nftables.enable = true;
  # Limit connections to the host even when another module opens a global port.
  # Exit-node traffic uses the forward hook and bypasses this input chain.
  networking.nftables.tables.tailnet-input = {
    family = "inet";
    content = ''
      chain input {
        type filter hook input priority -10; policy accept;
        iifname "tailscale0" ct state established,related accept
        iifname "tailscale0" tcp dport 22 accept
        iifname "tailscale0" drop
      }
    '';
  };
  networking.firewall = {
    enable = true;
    interfaces.tailscale0.allowedTCPPorts = [ 22 ];
    checkReversePath = "loose";
  };

  systemd.services.tailscaled.environment.TS_DEBUG_FIREWALL_MODE = "nftables";

  # This value determines the NixOS release from which the default
  # settings for stateful data, like file locations and database versions
  # on your system were taken. It‘s perfectly fine and recommended to leave
  # this value at the release version of the first install of this system.
  # Before changing this value read the documentation for this option
  # (e.g. man configuration.nix or on https://nixos.org/nixos/options.html).
  system.stateVersion = "25.11"; # Did you read the comment?

}
