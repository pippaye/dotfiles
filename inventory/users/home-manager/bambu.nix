{ pkgs, ... }:
{
  hmProfiles.dev.tier = "full";
  home.packages = with pkgs; [
    my-pkgs.lazydc
  ];
}
