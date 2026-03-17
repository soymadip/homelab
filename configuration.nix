{
  config,
  lib,
  pkgs,
  ...
}:

let
  user = "admin";
  hdd1Path = "/data/hdd";
in
{
  imports = [
    ./hardware-configuration.nix
  ];

  # Boot loader.
  boot = {
    loader = {
      systemd-boot = {
        enable = true;
        consoleMode = "auto";
        configurationLimit = 8;
      };

      efi.canTouchEfiVariables = true;
    };

    # Use latest kernel.
    kernelPackages = pkgs.linuxPackages_latest;
  };

  # Define your hostname.
  networking = {

    hostName = "homelab";

    firewall.enable = false;

    # Enable Network Manager.
    networkmanager = {
      enable = true;
    };

    # Static Interfaces
    interfaces.enp2s0.ipv4.addresses = [
      {
        address = "192.168.50.1";
        prefixLength = 24;
      }
    ];

  };

  # Set your time zone.
  time.timeZone = "Asia/Kolkata";

  services.displayManager.ly = {
    enable = true;
    x11Support = true;
    settings = {
      allow_empty_password = false;
      auth_fails = 4;
      clear_passwords = true;
      hide_version_string = true;
      numlock = true;
      save = true;
      text_in_center = true;
      vi_mode = true;
      vi_default_mode = "insert";
    };
  };

  services.xserver = {
    enable = true;
    desktopManager = {
      xfce = {
        enable = true;
        enableScreensaver = false;
        enableWaylandSession = false;
        enableXfwm = true;
      };
    };
  };

  # Enable sound.
  services.pipewire = {
    enable = true;
    pulse.enable = true;
  };

  hardware.graphics.enable = true;

  # Define a user account.
  users.users.${user} = {
    isNormalUser = true;
    shell = pkgs.zsh;
    extraGroups = [
      "wheel"
      "networkmanager"
      "docker"
      "forgejo"
      "docker"
      "video"
      "render"
    ];
  };

  programs.zsh = {
    enable = true;
    enableCompletion = true;
    enableBashCompletion = true;
    vteIntegration = true;
    autosuggestions.enable = true;
    syntaxHighlighting.enable = true;
    histSize = 10000;
    setOptions = [
      "HIST_IGNORE_DUPS"
      "SHARE_HISTORY"
      "EXTENDED_HISTORY"
      "HIST_FCNTL_LOCK"
      "VI"
      "INTERACTIVE_COMMENTS"
    ];
  };

  programs.neovim = {
    enable = true;
    viAlias = true;
    defaultEditor = true;
  };

  # List packages installed in system profile.
  environment.systemPackages = with pkgs; [
    gnumake
    gcc
    intel-vaapi-driver
    libva-utils
    intel-gpu-tools
    ripgrep
    usbutils
    bluez
    bluez-tools
    vim
    nixfmt
    statix
    git
    git-lfs
    wget
    curl
    btop
    yazi
    gparted
    docker-compose
    (catppuccin-gtk.override {
      variant = "macchiato";
      accents = [ "maroon" ];
    })
    catppuccin-cursors.mochaMaroon
    firefox
    vscode-fhs
    xfce4-clipman-plugin
  ];

  fonts.packages = with pkgs; [
    nerd-fonts.jetbrains-mono
  ];

  nix.settings.experimental-features = [
    "nix-command"
    "flakes"
  ];

  system.stateVersion = "25.11";

  nix.gc = {
    automatic = true;
    dates = "daily";
    options = "--delete-older-than 1d";
  };

  nixpkgs.config.allowUnfree = true;

  #--------------------------------- Desktop -------------------------------------

  #--------------------------------- Mounts --------------------------------
  # HDD1
  fileSystems."${hdd1Path}" = {
    device = "/dev/disk/by-uuid/d7fcafbd-b132-4302-b161-1d1a4fba5d97";
    fsType = "ext4";
    options = [
      "nofail"
      "noatime"
      "x-systemd.device-timeout=5s"
    ];
  };

  # Fix permissions
  ## Owner: rwx | Group: rwx | others: r-x
  systemd.tmpfiles.rules = [
    "d ${hdd1Path} 0775 ${user} users -"

    # Forgejo
    "d ${hdd1Path}/forgejo 0775 ${user} users -"
    "d ${hdd1Path}/forgejo/lfs 0775 ${user} users -"

    # Torrents
    "d ${hdd1Path}/torrents 0775 ${user} users -"
    "d ${hdd1Path}/torrents/.incomplete 0775 ${user} users -"

    # Media
    "d ${hdd1Path}/Media/shows 0775 ${user} users -"
    "d ${hdd1Path}/Media/movies 0775 ${user} users -"
    "d ${hdd1Path}/Media/music 0775 ${user} users -"

    # JellyFin
    "d /home/${user}/.config/jellyfin 0775 ${user} users -"

  ];

  #------------------------------- Services ---------------------------------------

  services.samba-wsdd.enable = true;
  services.samba = {
    enable = true;
    openFirewall = true;
    settings = {
      global = {
        workgroup = "WORKGROUP";
        "server string" = "homelab";
        "security" = "user";
        "map to guest" = "bad user";
      };

      hdd = {
        path = "${hdd1Path}";
        browseable = "yes";
        "read only" = "no";
        "guest ok" = "no";
        "create mask" = "0664";
        "directory mask" = "0775";
      };

      ${user} = {
        path = "/home/${user}";
        browseable = "yes";
        "force user" = user;
        "read only" = "no";
        "guest ok" = "no";
        "create mask" = "0664";
        "directory mask" = "0775";
      };
    };
  };

  services.syncthing = {
    enable = true;
    user = "${user}";
    dataDir = "/data/";
    guiAddress = "0.0.0.0:8384";
    settings = {
    };
  };

  services.openssh = {
    enable = true;
    settings = {
      PermitRootLogin = "no";
      PasswordAuthentication = true;
    };
  };

  services.forgejo = {
    enable = true;
    user = "${user}";
    repositoryRoot = "${hdd1Path}/forgejo/repos";
    lfs = {
      enable = true;
      contentDir = "${hdd1Path}/forgejo/lfs";
    };
    settings.server = {
      HTTP_ADDR = "0.0.0.0";
    };
  };

  services.transmission = {
    enable = true;
    openFirewall = true;
    openRPCPort = true;
    user = "${user}";

    settings = {
      download-dir = "${hdd1Path}/torrents";
      incomplete-dir = "${hdd1Path}/torrents/.incomplete";
      incomplete-dir-enabled = true;

      # Rpc
      rpc-enabled = true;
      rpc-bind-address = "0.0.0.0";
      rpc-port = 9091;
      rpc-authentication-required = true;
      rpc-username = "${user}";
      rpc-password = "sonaii";
      rpc-whitelist-enabled = false;

      # Seeding Limit
      speed-limit-up-enabled = true;
      speed-limit-up = 100;
      ratio-limit = 1;
      ratio-limit-enabled = true;
      idle-seeding-limit = 5;
      idle-seeding-limit-enabled = true;

    };
  };

  services.jellyfin = {
    enable = true;
    openFirewall = true;
    user = "${user}";
    configDir = "/home/${user}/.config/jellyfin";

    hardwareAcceleration = {
      enable = true;
      type = "vaapi";
      device = "/dev/dri/renderD128";
    };

    transcoding = {
      throttleTranscoding = true;
    };
  };

}
