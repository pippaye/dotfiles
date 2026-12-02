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
      kitty
      pkgs.my-pkgs.gnome-terminal
      gparted
    ]
    ++ lib.optionals isLinux [
      firefox
      google-chrome
    ];
}
