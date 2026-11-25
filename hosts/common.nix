{ config, pkgs, ... }:
let
  vars = import ../vars;
  auth = vars.private.cache;
in
{
  # Allow unfree packages
  nixpkgs.config.allowUnfree = true;

  # Set your time zone.
  time.timeZone = "America/Los_Angeles";

  # Select internationalisation properties.
  i18n.defaultLocale  = "en_US.UTF-8";
  i18n.extraLocaleSettings = {
    LC_ADDRESS        = "en_US.UTF-8";
    LC_IDENTIFICATION = "en_US.UTF-8";
    LC_MEASUREMENT    = "en_US.UTF-8";
    LC_MONETARY       = "en_US.UTF-8";
    LC_NAME           = "en_US.UTF-8";
    LC_NUMERIC        = "en_US.UTF-8";
    LC_PAPER          = "en_US.UTF-8";
    LC_TELEPHONE      = "en_US.UTF-8";
    LC_TIME           = "en_US.UTF-8";
  };

  nix.settings.experimental-features = [ "nix-command" "flakes" ];
  nix.settings.extra-substituters = [ "https://nix-builder.${vars.domain}" ];
  nix.settings.netrc-file = "/etc/nix/netrc";
  environment.etc."nix/netrc" = {
    mode = "0600";
    text = ''
      machine nix-builder.${vars.domain}
      login ${auth.username}
      password ${auth.password}
    '';
  };
  nix.settings.extra-trusted-public-keys = [
    "nix-builder:PhxOkUyF2KD9ALkSC6saB2zoPp1o6hMOOpgp5/gngKI="
  ];
  nix.settings.connect-timeout = 5;

  environment.etc."current-system-packages".text =
    let
      packages = builtins.map (p: "${p.name}") config.environment.systemPackages;
      sortedUnique = builtins.sort builtins.lessThan (pkgs.lib.lists.unique packages);
      formatted = builtins.concatStringsSep "\n" sortedUnique;
    in
      formatted;

  services.openssh.enable = true;
  services.openssh.settings.PasswordAuthentication = false;
  services.openssh.settings.KbdInteractiveAuthentication = false;

  programs.fish.enable = true;
  programs.git.enable = true;

  programs.bat.enable = true;
  programs.htop.enable = true;
  programs.neovim.enable = true;

  environment.systemPackages = with pkgs; [
    dua
    dust
    eza
    fastfetch
    fd
    micro
    openssl
    ripgrep
    starship
    tealdeer
    transcrypt
  ];
}
