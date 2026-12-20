# NixOS Configuration for X1 ThinkPad
# Maintained as part of nixcfg repository
# Release is pinned in flake.nix (nixpkgs input)

{ config, pkgs, lib, inputs, hostname, ... }:

{
  imports = [ 
    ./hardware-configuration.nix
    ../../modules/nixos/nfs.nix
    ../../modules/nixos/backup.nix
  ];

  # Bootloader configuration
  boot.loader.systemd-boot.enable = true;
  boot.loader.systemd-boot.configurationLimit = 5;
  boot.loader.systemd-boot.consoleMode = "max";
  boot.loader.efi.canTouchEfiVariables = true;

  # Plymouth boot splash
  boot.plymouth.enable = true;
  boot.plymouth.theme ="breeze";
  # The initrd runs systemd: the only option since NixOS 26.11, so no setting

  # Enable firmware updates
  services.fwupd.enable = true;

  # Enable flakes and optimise NIX store
  nix = {
    settings = {
      experimental-features = [ "nix-command" "flakes" ];
      auto-optimise-store = true;
      trusted-users = [ "root" "paul" ];
      max-jobs = "auto";
      cores = 0;  # 0 = use all cores per build job
    };
    gc = {
      automatic = true;
      dates = "weekly";
      options = "--delete-older-than 7d";
    };
    optimise = {
       automatic = true;
       dates = [ "weekly" ];
    };
  };

  # Networking configuration
  networking = {
    hostName = "x1";
    networkmanager.enable = true;
  };

  # Localization and timezone
  time.timeZone = "America/Vancouver";
  i18n.defaultLocale = "en_CA.UTF-8";

  # GNOME & GDM (these options live outside services.xserver since NixOS 25.11)
  services.displayManager.gdm.enable = true;
  services.displayManager.gdm.autoSuspend = false;
  services.desktopManager.gnome.enable = true;

  # X11 Configuration (Strictly X11 stuff only)
  services.xserver = {
    enable = true;
    xkb = {
      layout = "us";
      variant = "";
    };
  };

  # Fingerprint reader: Synaptics 06cb:00fc, supported by libfprint's built-in
  # synaptics driver, so no TOD (proprietary) driver is needed
  services.fprintd.enable = true;

  # Logitech mice and keyboards (Unifying/Bolt receivers, Bluetooth HID++):
  # Solaar in place of Logi Options+ on the Mac. Installs Solaar plus its udev
  # rules, so it runs without sudo; tray icon via the appindicator extension.
  programs.solaar.enable = true;   # also sets hardware.logitech.wireless.enable

  # Printing: Brother MFC-L3720CDW on Wi-Fi, driverless (IPP Everywhere/AirPrint).
  # Avahi finds it over mDNS; cups-browsed (on by default with Avahi) adds the queue.
  services.printing.enable = true;
  services.avahi = {
    enable = true;
    nssmdns4 = true;      # resolve *.local names
    openFirewall = true;  # UDP 5353 for mDNS
  };

  # Scanning: same printer, driverless network scanning (eSCL) for simple-scan
  hardware.sane = {
    enable = true;
    extraBackends = [ pkgs.sane-airscan ];
  };

  # GNOME Services
  services.gnome.gnome-keyring.enable = true;
  
  # Exclude GNOME packages
  environment.gnome.excludePackages = (with pkgs; [
    gnome-tour
  ]);

  # System fonts
  fonts.packages = with pkgs; [
    font-awesome
    fira fira-mono fira-code fira-code-symbols
    dejavu_fonts
    powerline-fonts
    noto-fonts noto-fonts-color-emoji
    material-icons
  ];

  # PipeWire audio system
  security.rtkit.enable = true;
  services.pulseaudio.enable = false;
  services.pipewire = {
    enable = true;
    alsa = {
      enable = true;
      support32Bit = true;
    };
    pulse.enable = true;
  };

  # User configuration
  users.users.paul = {
    isNormalUser = true;
    description = "paul";
    home = "/home/paul";
    extraGroups = [ "audio" "lp" "networkmanager" "wheel" "video" ];
    shell = pkgs.fish;    
  };
  
  # Sudo configuration
  security.sudo.wheelNeedsPassword = false;

  # Allow unfree packages
  nixpkgs.config = {
    allowUnfree = true;
  };

  # System wide environmental variables
  environment.variables = {
    EDITOR = "nano";
  };

  # Default system packages
  environment.systemPackages = with pkgs; [
    curl nano wget tree jq
    cowsay unzip vim
    inputs.claude-desktop.packages.${pkgs.stdenv.hostPlatform.system}.claude-desktop   # Claude Desktop via aaddrick/claude-desktop-debian
    inputs.antigravity-nix.packages.${pkgs.stdenv.hostPlatform.system}.google-antigravity   # Antigravity 2.x via jacopone/antigravity-nix

    fish oh-my-fish
    git git-cliff git-crypt
    gh               # GitHub CLI
    nodejs           # Node.js LTS (nodejs_24 on 26.11), with npm and npx
    cmake

    terraform kubectl kubernetes-helm eksctl
    
    iperf nmap openvpn nss dig
    
    bitwarden-desktop
    gnupg
  
    firefox google-chrome
    signal-desktop discord slack
    spotify          # official client (unfree; Spotify Connect discovery uses mDNS, already open via Avahi)
    teams-for-linux  # unofficial Teams client (Microsoft has none for Linux); runs under XWayland
                     # unless NIXOS_OZONE_WL=1 is set, which limits screen sharing
    thunderbird
    drawio
    
    gimp feh flameshot
    simple-scan
    
    libreoffice-qt
    hunspell hunspellDicts.en_CA
        
    dconf dconf2nix
    epiphany
    gnome-tweaks seahorse
    gnome-characters gnome-clocks gnome-logs gnome-maps gnome-music
    
    gnomeExtensions.appindicator   # tray icons (e.g. Claude Desktop)
    gnomeExtensions.autohide-battery
    gnomeExtensions.gnome-bedtime
    gnomeExtensions.blur-my-shell
    # gnomeExtensions.espresso
    gnomeExtensions.dash-to-dock
    gnomeExtensions.freon
    gnomeExtensions.grand-theft-focus
    gnomeExtensions.user-themes
    gnomeExtensions.user-avatar-in-quick-settings
    gnomeExtensions.just-perfection
    gnomeExtensions.transparent-top-bar
    gnomeExtensions.vitals
    gnomeExtensions.weather-oclock
    
    flat-remix-gnome
    
    pavucontrol
    ytdownloader

    (callPackage ./artcraft.nix { })   # ArtCraft Studio (wrapped AppImage, see artcraft.nix)
    (callPackage ./artcraft-launcher.nix { })   # ArtCraft Launcher for the Craft apps (wrapped AppImage)
    (callPackage ./craft-anything.nix { })   # Craft Anything app and CLI (wrapped AppImage, see craft-anything.nix)
    (callPackage ./yogurt.nix { })   # Yogurt meeting notes (wrapped AppImage, see yogurt.nix)
  ];

  # Enable specific programs
  programs = {
    fish.enable = true;
    dconf.enable = true;
    # Zoom through its module, not the bare package: the module builds it with
    # PipeWire audio and the GNOME desktop portal (Wayland screen sharing)
    zoom-us.enable = true;
    # Run AppImages directly (binfmt hands them to appimage-run): the Craft
    # apps the ArtCraft Launcher puts in ~/Applications need it on NixOS
    appimage = {
      enable = true;
      binfmt = true;
    };
  };

  # System version (important for NixOS upgrades - don't change after install)
  system.stateVersion = "23.05";
}