{
  paths,
  pkgs,
  userInfo,
  inputs,
  lib,
  isLinux,
  isDarwin,
  ...
}:
let
  inherit (paths) sharedProfiles;
in
{
  imports = [
    "${sharedProfiles}/nix-settings/nixpkgs.nix"
    inputs.nur.modules.homeManager.default
  ];
  home.stateVersion = import "${sharedProfiles}/nix-settings/state-version.nix";
  home.packages = with pkgs; [
    home-manager
  ];
  home.username = userInfo.username;
  # TODO 不定义这个选项会有影响吗
  home.homeDirectory = lib.mkDefault (
    if isLinux then
      "/home/${userInfo.username}"
    else if isDarwin then
      "/Users/${userInfo.username}"
    else
      throw "profiles/hm/core/base.nix: Unsupported platform"
  );
  home.sessionPath = [
    "$HOME/.local/bin"
  ];
  home.sessionVariables = {
    EDITOR = lib.mkDefault "nvim";
    VISUAL = lib.mkDefault "nvim";
    # XDG Base Directory Specification
    XDG_BIN_HOME = lib.mkDefault "$HOME/.local/bin";
    XDG_DATA_HOME = lib.mkDefault "$HOME/.local/share";
    XDG_CONFIG_HOME = lib.mkDefault "$HOME/.config";
    XDG_CACHE_HOME = lib.mkDefault "$HOME/.cache";
    XDG_STATE_HOME = lib.mkDefault "$HOME/.local/state";
  };
}
