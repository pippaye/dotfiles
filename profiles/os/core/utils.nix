{
  pkgs,
  lib,
  isLinux,
  ...
}:
{
  environment.systemPackages =
    with pkgs;
    [
      # Compression
      zip
      unzip
      gnutar

      # Development
      git
      just

      # File management
      rsync
      file
      tree
      fd

      # Hardware
      pciutils
      usbutils
      smartmontools

      # Monitoring
      btop
      lsof
      ncdu

      # Networking
      wget
      curl
      tcpdump
      dig
      nmap
      mtr
      iperf3

      # Security
      sops
      age
      openssl

      # Terminal
      zellij
      zsh
      vim
      less
      bash
      tmux

      # Text processing
      ripgrep
      jq
      yq-go
    ]
    ++ lib.optionals isLinux [
      # Diagnostics (Linux)
      strace
      # ltrace
      perf
      sysstat

      # Networking (Linux)
      iproute2
      ethtool
    ];
}
