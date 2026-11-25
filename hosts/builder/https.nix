{ config, pkgs, ... }:
let
  vars = import ../../vars;
  domain = "nix-builder.${vars.domain}";
  auth = vars.private.cache;
  tunnelConfig = pkgs.writeText "nix-builder-tunnel.json" (builtins.toJSON {
    ingress = [
      {
        hostname = domain;
        service = "https://localhost:443";
        originRequest.originServerName = domain;
      }
      { service = "http_status:404"; }
    ];
  });
in
{
  secrix.services = {
    caddy.secrets.builder-cloudflare-dns.encrypted.file = ./secrets/cloudflare-dns.env.age;
    cloudflared-nix-builder.secrets.builder-tunnel-token = {
      encrypted.file = ./secrets/cloudflare-tunnel-token.age;
      decrypted.user = "root";
    };
  };
  services.caddy = {
    enable = true;
    package = pkgs.callPackage ../../pkgs/caddy-cloudflare.nix { };
    virtualHosts.${domain}.extraConfig = ''
      tls {
        dns cloudflare {env.CF_API_TOKEN}
        resolvers 1.1.1.1 1.0.0.1
      }
      basic_auth {
        ${auth.username} ${auth.passwordHash}
      }
      reverse_proxy 127.0.0.1:5000
    '';
  };
  systemd.services.caddy.serviceConfig.EnvironmentFile =
    config.secrix.services.caddy.secrets.builder-cloudflare-dns.decrypted.path;

  # Declare ingress locally; the tunnel token authenticates the connector.
  systemd.services.cloudflared-nix-builder = {
    description = "Cloudflare Tunnel for the Nix binary cache";
    wantedBy = [ "multi-user.target" ];
    wants = [ "network-online.target" "caddy.service" ];
    after = [ "network-online.target" "caddy.service" ];
    serviceConfig = {
      DynamicUser = true;
      LoadCredential = "tunnel-token:${config.secrix.services.cloudflared-nix-builder.secrets.builder-tunnel-token.decrypted.path}";
      ExecStart = "${pkgs.cloudflared}/bin/cloudflared tunnel --config ${tunnelConfig} --no-autoupdate run --token-file %d/tunnel-token";
      Restart = "on-failure";
      RestartSec = "10s";
      NoNewPrivileges = true;
      ProtectSystem = "strict";
      ProtectHome = true;
      PrivateTmp = true;
    };
  };
  # Tunnel connections are outbound; only Caddy and SSH accept inbound traffic.
  networking.firewall.allowedTCPPorts = [ 80 443 ];
  networking.firewall.allowedUDPPorts = [ 443 ];
}
