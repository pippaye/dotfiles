{
  lib,
  isDarwin,
  ...
}:
{
  programs.zathura = {
    enable = true;
    # macOS GUI managed by impure/brew; HM still deploys zathurarc
    package = lib.mkIf isDarwin null;
    options = {
      selection-clipboard = "clipboard";
      synctex = true;
      synctex-editor-command = "code --goto %{input}:%{line}";
    };
  };
}
