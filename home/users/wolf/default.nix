{
  imports = [
    ./programs
    ./themeing.nix
    ./options.nix
    ../../modules
  ];

  home = {
    username = "wolf";
    stateVersion = "23.11";
  };
}
