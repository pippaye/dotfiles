{ pkgs, ... }:
{
  hmProfiles.shell.neovimPackage = pkgs.my-pkgs.nvim;

  home.packages = with pkgs; [
    lazygit
    devenv
    deploy-rs
    lazydocker
    imagemagick
    mozjpeg
    pngquant
    oxipng
    libwebp
    libavif
    glow
    ast-grep
    gh
    tmux
    texliveFull
    typst
  ];
}
