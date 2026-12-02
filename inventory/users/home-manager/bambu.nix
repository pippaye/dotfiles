{ pkgs, paths, ... }:
{
  imports = [
    "${paths.hmProfiles}/dev"
  ];
  home.packages = with pkgs; [
    my-pkgs.lazydc
  ];
}
