{ config, lib, pkgs, ... }:
{
  networking.hostName = "nix-builder";
  networking.networkmanager.enable = true;
  networking.networkmanager.settings.main.hostname-mode = "none";
  networking.networkmanager.ensureProfiles.profiles.builder = {
    connection = {
      id = "Wired connection 1";
      uuid = "23130196-a004-3673-96ee-c53ff9f93334";
      type = "ethernet";
      interface-name = "enp6s18";
    };
    ipv4 = { method = "auto"; dhcp-hostname = "nix-builder"; dhcp-client-id = "mac"; };
    ipv6 = {
      method = "auto";
      dhcp-duid = "00:03:00:01:bc:24:11:09:b1:62";
      dhcp-hostname = "nix-builder";
      addr-gen-mode = "eui64";
      token = "::20:1";
      ip6-privacy = 0;
    };
  };
  secrix.hostPubKey = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIGH9PrjExsi7rjDsnbk2Z7KUH3RJw29FuNHoEEOG/Sg/";
  secrix.services = {
    nix-serve.secrets.cache-key = {
      encrypted.file = ./secrets/cache-key.age;
      decrypted.user = "root";
    };
    woodpecker-agent-nix = {
      secretsDirName = "nix-builder-ci-secrets";
      secretsServiceName = "nix-builder-ci-secrets";
      secrets = {
        woodpecker-agent-env.encrypted.file = ./secrets/woodpecker-agent.env.age;
        transcrypt-password.encrypted.file = ./secrets/transcrypt-password.age;
      };
    };
  };
  imports = [ ./https.nix ];
  boot.loader.systemd-boot.enable = true;
  boot.loader.efi.canTouchEfiVariables = true;
  boot.loader.systemd-boot.configurationLimit = 5;
  boot.kernelPackages = pkgs.linuxKernel.packages.linux_6_12;
  services.qemuGuest.enable = true;
  security.sudo.wheelNeedsPassword = false;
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

  # HTTPS is terminated by Caddy; the raw cache is loopback-only.
  services.nix-serve = {
    enable = true;
    package = pkgs.nix-serve-ng;
    bindAddress = "127.0.0.1";
    secretKeyFile = config.secrix.services.nix-serve.secrets.cache-key.decrypted.path;
  };
  # Lix (used by nix-serve-ng) needs HOME even for a DynamicUser service.
  systemd.services.nix-serve.environment.HOME = "/var/empty";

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
      WOODPECKER_SERVER = "woodpecker-grpc.cazzzer.com";
      WOODPECKER_GRPC_SECURE = "true";
      WOODPECKER_GRPC_SKIP_VERIFY = "false";
      WOODPECKER_MAX_WORKFLOWS = "1";
      WOODPECKER_AGENT_LABELS = "repo=CaZzzer/nix-conf,!nix-builder=true";
      WOODPECKER_BACKEND_LOCAL_TEMP_DIR = "/var/lib/woodpecker/workspaces";
    };
    # Root-owned, mode 0600; may also override server/TLS settings above.
    environmentFile = [ config.secrix.services.woodpecker-agent-nix.secrets.woodpecker-agent-env.decrypted.path ];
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
  systemd.tmpfiles.rules = [
    "d /var/lib/woodpecker/workspaces 0700 woodpecker woodpecker -"
    "d /var/lib/nix-ci 0750 woodpecker woodpecker -"
  ];
}
