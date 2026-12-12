{
  pkgs,
  outputs,
  meta,
  userInfo,
  inputs,
  lib,
  isLinux,
  isDarwin,
  ...
}:
{
  imports = [
    inputs.nur.modules.homeManager.default
  ];

  nixpkgs = {
    config = meta.nixpkgsConfig;
    overlays = builtins.attrValues outputs.overlays;
  };

  home.stateVersion = meta.stateVersion;
  home.enableNixpkgsReleaseCheck = false;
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
