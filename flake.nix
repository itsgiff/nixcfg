{
  description = "Unified Nix configurations for x1 (NixOS) and macbook (macOS)";

  inputs = {
    # Release 26.11 (from 26.05 in Dec 2026); home-manager and nix-darwin track the same release
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.11";

    home-manager = {
      url = "github:nix-community/home-manager/release-26.11";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    nix-darwin = {
      url = "github:nix-darwin/nix-darwin/nix-darwin-26.11";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    claude-code-nix = {
      url = "github:sadjow/claude-code-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Claude Code plugins (modules/ai/claude-code.nix), loaded with --plugin-dir.
    # Plain sources, pinned in flake.lock; fullUpdate moves them.
    claude-plugins-official = {
      url = "github:anthropics/claude-plugins-official";
      flake = false;
    };
    knowledge-work-plugins = {
      url = "github:anthropics/knowledge-work-plugins";
      flake = false;
    };
    superpowers = {
      url = "github:obra/superpowers";
      flake = false;
    };
    # OpenAI's Codex plugin for Claude Code; the plugin itself is plugins/codex
    codex-plugin-cc = {
      url = "github:openai/codex-plugin-cc";
      flake = false;
    };

    # Skills for Claude Code and Codex (modules/ai/skills.nix)
    emilkowalski-skills = {
      url = "github:emilkowalski/skills";
      flake = false;
    };
    founder-skill = {
      url = "github:Jakeschincariol/founder-skill";
      flake = false;
    };
    # The skills CLI's repo; only its find-skills skill is linked
    vercel-skills = {
      url = "github:vercel-labs/skills";
      flake = false;
    };
    # Nix reference skills; only home-manager, nix-darwin and nix-language are linked
    nix-skills = {
      url = "github:olafkfreund/nix-skills";
      flake = false;
    };
    # Matt Pocock's skills; only grilling, handoff and writing-for-agents are linked
    mattpocock-skills = {
      url = "github:mattpocock/skills";
      flake = false;
    };
    # OpenAI's skills catalog; only security-best-practices is linked
    openai-skills = {
      url = "github:openai/skills";
      flake = false;
    };

    # ChatGPT desktop app (with Codex) for Linux: wraps OpenAI's official .deb
    # (x1 only). No nixpkgs follows: it builds against the nixos-unstable it
    # pins and tests with.
    codex-desktop = {
      url = "github:ilysenko/codex-desktop-linux";
    };

    # Claude Desktop for Linux: repackages Anthropic's official .deb (x1 only)
    claude-desktop = {
      url = "github:aaddrick/claude-desktop-debian";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Google Antigravity 2.x (the agent app) for Linux: wraps Google's official
    # tarball in an FHS env; a bot bumps it several times a week (x1 only)
    antigravity-nix = {
      url = "github:jacopone/antigravity-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

  };

  outputs = { self, nixpkgs, home-manager, nix-darwin, ... }@inputs:
    let
      x1System = "x86_64-linux";
      macSystem = "aarch64-darwin";
    in {
      nixosConfigurations.x1 = nixpkgs.lib.nixosSystem {
        system = x1System;
        specialArgs = { inherit inputs; hostname = "x1"; };
        modules = [
          ./hosts/x1/configuration.nix
          { nixpkgs.config.allowUnfree = true; }
          home-manager.nixosModules.home-manager
          {
            home-manager.useGlobalPkgs = true;
            home-manager.useUserPackages = true;
            # Rename a conflicting unmanaged file to <name>.hm-bak instead of failing the switch
            home-manager.backupFileExtension = "hm-bak";
            home-manager.extraSpecialArgs = { inherit inputs; hostname = "x1"; };
            home-manager.users.paul = ./users/paul/home.nix;
          }
        ];
      };

      darwinConfigurations.macbook = nix-darwin.lib.darwinSystem {
        system = macSystem;
        specialArgs = { inherit inputs; hostname = "macbook"; };
        modules = [
          ./hosts/macbook/configuration.nix
          { nixpkgs.config.allowUnfree = true; }
          home-manager.darwinModules.home-manager
          {
            home-manager.useGlobalPkgs = true;
            home-manager.useUserPackages = true;
            # Rename a conflicting unmanaged file to <name>.hm-bak instead of failing the switch
            home-manager.backupFileExtension = "hm-bak";
            home-manager.extraSpecialArgs = { inherit inputs; hostname = "macbook"; };
            home-manager.users.paul = ./users/paul/home.nix;
          }
        ];
      };
    };
}
