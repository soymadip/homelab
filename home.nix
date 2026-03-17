{ config, pkgs, ... }:

{
  home = {
    username = "admin";
    homeDirectory = "/home/admin";
    stateVersion = "25.11";
  };

  # Enable Zsh
  programs.zsh = {
    enable = true;
    shellAliases = {
      sbld = "sudo nixos-rebuild switch";
      snv = "sudoedit ";
      lf = "yazi ";
    };
  };

  programs.starship.enable = true;

}
