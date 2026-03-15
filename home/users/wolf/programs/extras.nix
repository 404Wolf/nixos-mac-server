{pkgs, ...}: {
  home.packages = with pkgs; [
    # System Utilities
    curl
    bat
    wget
    uv
    tree
    dhcpcd
    util-linux
    exfat
    sshfs
    openssl
    yubikey-agent
    yubikey-manager
    cmake
    htop
    cloudflared
    speedtest-cli
    cpulimit
    usbutils
    pciutils
    monolith
    sops
    killall
    lsof
    traceroute
    dig
    binsider
    just
    trash-cli

    # Networking & File Management
    rclone
    xdg-utils
    magic-wormhole

    # Development & Programming Tools
    claude-code
    gcc
    hyperfine
    ast-grep
    cargo
    delve
    gdb
    pkg-config
    gnumake
    nodejs_24
    deno
    bun
    sd
    mise
    go
    (python3.withPackages (
      pyPkgs:
        with pyPkgs; [
          numpy
          pandas
          pytest
          pip
        ]
    ))
    typst
    lazygit
    delta
    texliveFull
    pandoc

    # Text Processing & File Manipulation
    ripgrep
    jq
    fzf
    fd
    perlPackages.FileMimeInfo
    pdftk
    unzip
    zip
    dtrx

    # Monitoring & Analysis
    tokei
    nix-tree
    entr
    nmap
    obsidian-export

    # Productivity & Documentation
    tldr
    wrappedNvim

    # Security & Password Management
    rbw
    gpgme
  ];
}
