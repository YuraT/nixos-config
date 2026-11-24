{ config, lib, pkgs, ... }:
{
  networking.hostName = "nix-builder";
  networking.networkmanager.enable = true;
  boot.loader.systemd-boot.enable = true;
  boot.loader.efi.canTouchEfiVariables = true;
  boot.loader.systemd-boot.configurationLimit = 5;
  boot.kernelPackages = pkgs.linuxKernel.packages.linux_6_12;
  services.qemuGuest.enable = true;
  security.sudo.wheelNeedsPassword = false;
  programs.git.enable = true;
  environment.systemPackages = [ pkgs.transcrypt ];
  system.stateVersion = "24.11";

  # Bound memory pressure on the initial 4 vCPU / 8 GiB VM.
  nix.settings.max-jobs = 1;
  nix.settings.cores = 4;
  nix.settings.extra-substituters = lib.mkForce [ ];
  zramSwap.enable = true;
  nix.gc = {
    automatic = true;
    dates = "weekly";
    options = "--delete-older-than 14d";
  };
  nix.optimise.automatic = true;

  # Only serve on the LAN IPv4 address, including on this dual-stack VM.
  services.nix-serve = {
    enable = true;
    package = pkgs.nix-serve-ng;
    bindAddress = "10.17.1.100";
    openFirewall = true;
    secretKeyFile = "/var/lib/nix-cache/cache-key.sec";
  };

  users.groups.woodpecker = { };
  users.users.woodpecker = {
    isSystemUser = true;
    group = "woodpecker";
    home = "/var/lib/woodpecker";
  };
  services.woodpecker-agents.agents.nix = {
    enable = true;
    environment = {
      WOODPECKER_BACKEND = "local";
      WOODPECKER_SERVER = "woodpecker.cazzzer.com:9000";
      WOODPECKER_MAX_WORKFLOWS = "1";
      WOODPECKER_AGENT_LABELS = "repo=CaZzzer/nix-conf,!nix-builder=true";
      WOODPECKER_BACKEND_LOCAL_TEMP_DIR = "/var/lib/woodpecker/workspaces";
    };
    # Root-owned, mode 0600; may also override server/TLS settings above.
    environmentFile = [ "/var/lib/woodpecker/agent.env" ];
    path = with pkgs; [
      bash coreutils findutils git git-lfs openssh openssl python3 transcrypt
      woodpecker-plugin-git config.nix.package
    ];
  };
  systemd.services.woodpecker-agent-nix.serviceConfig = {
    DynamicUser = lib.mkForce false;
    User = "woodpecker";
    Group = "woodpecker";
    StateDirectory = "woodpecker";
    ReadWritePaths = [ "/var/lib/nix-ci" ];
  };
  systemd.services.woodpecker-agent-nix.unitConfig.ConditionPathExists =
    "/var/lib/woodpecker/agent.env";
  systemd.tmpfiles.rules = [
    "d /var/lib/woodpecker/workspaces 0700 woodpecker woodpecker -"
    "d /var/lib/nix-ci 0750 woodpecker woodpecker -"
    "d /var/lib/nix-cache 0700 root root -"
  ];
}
