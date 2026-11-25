rec {
  domain = "cazzzer.com";
  ldomain = "l.${domain}";
  sysdomain = "sys.${domain}";

  # Transcrypt-managed values shared across hosts and modules.
  private = import ./private.nix;
}
