{ config, lib, pkgs, ... }:

{
  opts.kb-input.enable = true;

  boot.kernelParams = [
    "sysrq_always_enabled=1"
  ];

  boot.loader = {
    efi.canTouchEfiVariables = true;
    timeout = 3;
    systemd-boot.enable = lib.mkDefault true;
  };
  boot.kernel.sysctl = {
    # https://wiki.archlinux.org/title/Zram#Optimizing_swap_on_zram
    "vm.swappiness" = 180;
    "vm.watermark_boost_factor" = 0;
    "vm.watermark_scale_factor" = 125;
    "vm.page-cluster" = 0;
  };
  zramSwap.enable = true;

  # https://nixos.wiki/wiki/Accelerated_Video_Playback
  hardware.graphics.enable = true;

  environment.etc.hosts.mode = "0644";

  # Enable networking
  networking.networkmanager.enable = true;
  networking.networkmanager.plugins = [
    pkgs.networkmanager-openvpn
  ];

  # Enable the X11 windowing system.
  # You can disable this if you're only using the Wayland session.
  services.xserver.enable = false;

  # Enable the KDE Plasma Desktop Environment.
  services.displayManager.plasma-login-manager.enable = true;
  services.desktopManager.plasma6.enable = true;

  # Enable CUPS to print documents.
  services.printing.enable = true;

  # Enable sound with pipewire.
  services.pulseaudio.enable = false;
  security.rtkit.enable = true;
  services.pipewire = {
    enable = true;
    alsa.enable = true;
    alsa.support32Bit = true;
    pulse.enable = true;
    # If you want to use JACK applications, uncomment this
    #jack.enable = true;
  };

  services.flatpak.enable = true;

  hardware.bluetooth.enable = true;
  hardware.bluetooth.powerOnBoot = false;
  programs.kdeconnect.enable = true;
  programs.fish.enable = true;
  programs.git.enable = true;
  programs.git.lfs.enable = true;
  # https://nixos.wiki/wiki/Git
  programs.git.package = pkgs.git.override { withLibsecret = true; doInstallCheck = false; };
  programs.lazygit.enable = true;
  programs.neovim.enable = true;
  programs.wireshark.enable = true;
  programs.wireshark.package = pkgs.wireshark; # wireshark-cli by default
  programs.bat.enable = true;
  programs.htop.enable = true;
  programs.nix-ld.enable = true;
  programs.nix-ld.libraries = with pkgs; [
    stdenv.cc.cc.lib
    # Add other common libraries if needed (e.g., zlib, glib)
  ];
  # programs.steam.enable = true;

  # https://nixos.wiki/wiki/Docker
  virtualisation.docker.enable = true;
  virtualisation.docker.enableOnBoot = false;

  # https://github.com/flatpak/flatpak/issues/2861
  xdg.portal.extraPortals = [ pkgs.xdg-desktop-portal-gtk ];

  fonts.packages = with pkgs; [
    fantasque-sans-mono
    nerd-fonts.fantasque-sans-mono
    noto-fonts
    noto-fonts-color-emoji
    noto-fonts-cjk-sans
    noto-fonts-cjk-serif
    jetbrains-mono
   ];

  environment.systemPackages = with pkgs; [
    dust
    eza
    fastfetch
    fd
    helix
    micro
    openssl
    ripgrep
    starship
    tealdeer
    transcrypt
  ] ++ [
    efibootmgr
    ffmpeg
    file
    fq
    gnumake
    ijq
    jq
    ldns
    mediainfo
    powertop
    rbw
    restic
    rclone
    ripgrep-all
    rustscan
    unrar
    whois
    wireguard-tools
    yt-dlp
  ] ++ [
    bitwarden-desktop
    darkman
    host-spawn # for flatpaks
    jellyfin-mpv-shim
    kdePackages.filelight
    kdePackages.flatpak-kcm
    kdePackages.kate
    kdePackages.partitionmanager
    kdePackages.yakuake
    mission-center
    (mpv.override {
      scripts = with pkgs.mpvScripts; [
        mpris
        videoclip
      ];
    })
    nextcloud-client
    # lutris
    lxqt.pavucontrol-qt
    pinentry-all
    tela-circle-icon-theme
    typst
    virt-viewer
    waypipe
  ] ++ [
    # jetbrains.rust-rover
    # jetbrains.goland
    jetbrains.clion
    # jetbrains.idea
    jetbrains.pycharm
    jetbrains.webstorm
    android-studio
    rustup
    zed-editor
    package-version-server # for zed
    antigravity-cli
    antigravity-ide-fhs
    codex
    bubblewrap
    # codex-acp
    # github-copilot-cli
    # opencode
    # opencode-desktop
  ] ++ [
    # C
    gcc
    valgrind

    # Python
    python3
    poetry

    # Haskell
    cabal-install
    haskell-language-server
    # haskellPackages.hls-cabal-plugin
    haskellPackages.ghc
    haskellPackages.stack

    # Node
    nodejs_24
    pnpm
    bun

    # Nix
    nil
    nixd
    nixfmt

    # Gleam
    gleam
    beamMinimal28Packages.erlang

    # Racket
    racket

    # Ruby
    ruby

    # Java
    zulu

    # spacetimedb
  ] ++ [
    jujutsu
    lazyjj
    jjui
    # jj-fzf
    gg-jj
  ];
}
