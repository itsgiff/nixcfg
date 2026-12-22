# ~/.nixcfg/modules/darwin/homebrew.nix
# Homebrew integration for macOS
{ config, pkgs, lib, ... }:

{
  # Put Homebrew on PATH for every shell: after the Nix profiles (order 1000),
  # before macOS's /usr/local/bin:/usr/bin:... (order 1200).
  environment.systemPath = lib.mkOrder 1100 [
    "${config.homebrew.prefix}/bin"
    "${config.homebrew.prefix}/sbin"
  ];

  # Enable Homebrew
  homebrew = {
    enable = true;
    onActivation = {
      # No automatic brew update/upgrade during nixSwitch: upgrades happen
      # only when run on purpose (brewup), so a switch never changes app versions.
      autoUpdate = false;
      upgrade = false;
      # "check": never removes anything. If Homebrew has a package that isn't
      # declared below, nixSwitch stops and lists it so you can decide.
      cleanup = "check";
    };
    
    # Global Homebrew settings
    global = {
      brewfile = true;
    };
    
    # Homebrew taps - need to be installed manually 
    taps = [
       "hashicorp/tap"   # terraform (removed from homebrew-core, Nov 2026)
       "msitarzewski/brew-browser"
     # "homebrew/bundle"
     # "homebrew/cask"
     ];
    
    # Command line tools to install through Homebrew
    brews = [
      "aws-iam-authenticator"
      "awscli"
      "bat"
      "cmake"
      "coreutils"
      "docker-compose"
      "dockutil"
      "eksctl"
      "eza"
      "fastfetch"
      "fd"
      "findutils"
      "fnm"
      "fzf"
      "gawk"
      "gh"
      "git-delta"
      "git-flow"
      "git-lfs"
      "helm"
      "httpie"
      "jq"
      "keychain"
      "kubernetes-cli"   # provides kubectl (Homebrew's real name for it)
      "m-cli"
      "mas"
      "moreutils"
      "neovim"
      "ninja"
      "nmap"
      "nut"
      "openconnect"
      "openjpeg"
      "p7zip"
      "pandoc"
      "pnpm"
      "rclone"
      "ripgrep"
      "rsync"
      "rustup"
      "shellcheck"
      "snappy"
      "speedtest-cli"
      "tcpdump"
      "telnet"
      "hashicorp/tap/terraform"   # HashiCorp's official tap
      "trash"
      "tree"
      "vim"
      "watch"
      "yq"
    ];
    
    # GUI macOS applications to install through Homebrew Cask
    casks = [
      # Add macOS apps that aren't available in nixpkgs
      "adobe-acrobat-reader"    # Adobe's own PDF reader (updates itself). No Linux build; the x1 opens PDFs in Papers
      "alfred"
      "antigravity"
      "appcleaner"
      "artcraft"                # ArtCraft Studio; the x1 wraps the same app (hosts/x1/artcraft.nix)
      "artcraft-launcher"
      "azure-cli"               # moved from formula to cask upstream (Nov 2026)
      "etcher"
      "bartender"
      "bitwarden"
      "brew-browser"
      "chatgpt"
      "clarify"                 # Clarify CRM; records calls without a bot (Apple silicon, updates itself). The x1 has the web app (hosts/x1/home.nix)
      "claude"
      "craft-anything"          # Craft Anything, with craft-anything-cli; the x1 wraps the same app (hosts/x1/craft-anything.nix)
      "deckcraft"
      "discord"
      "drawio"
      "firefox"
      "geekbench"
      "google-chrome"
      "gcloud-cli"
      "google-drive"
      "google-gemini"           # Google's Gemini app (Apple silicon, macOS 15+; updates itself)
      "granola"
      "handbrake-app"
      "jamie"
      "logi-options+"
      "macfuse"
      "microsoft-auto-update"   # installed alongside microsoft-office
      "microsoft-office"
      "microsoft-teams"
      "notion"
      "obs"
      "omnigraffle"
      "onyx"
      "pdfcraft"
      "photocraft"
      "perplexity"
      "plex"
      "remarkable"
      "signal"
      "slack"
      "spotify"
      "the-unarchiver"
      "vlc"
      "realvnc-connect-viewer"
      "whatsapp"
      "wifiman"
      "wordcraft"
      "zoom"
    ];
    
    # Mac App Store applications to install through mas
    masApps = {
      # Format: "AppName" = App Store ID;
      # "Bitwarden" = 1352778147; # moved to casks
      "G App Launcher" = 1543803459;
      # "HP Smart" = 1474276998;
      # "Keynote" = 409183694;
      "Menu World Time" = 1446377255;
      "WireGuard" = 1451685025;   # declared so Homebrew cleanup can't remove it
      # "Numbers" = 409203825;
      # "Pages" = 409201541;
      # "reMarkable" = 1276493162;
      # "Slack" = 803453959;
      # "Tailscale" = 1475387142;
      # "Windows App" = 1295203466;
    };
  };
}