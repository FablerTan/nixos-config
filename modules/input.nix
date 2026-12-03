{ config, lib, pkgs, ... }:
{
  # 模块会自动设好 GTK_IM_MODULE / QT_IM_MODULE / XMODIFIERS
  i18n.inputMethod = {
    enable = true;
    type = "fcitx5";
    fcitx5.addons = [ pkgs.qt6Packages.fcitx5-chinese-addons ];  # pinyin
  };

  fonts.packages = with pkgs; [
    noto-fonts
    noto-fonts-cjk-sans        # 没有它中文全是方块
    noto-fonts-color-emoji
    nerd-fonts.jetbrains-mono  # 终端图标
  ];

  # Electron / Chromium 系只有看到这个变量才走原生 Wayland
  environment.sessionVariables.NIXOS_OZONE_WL = "1";
}
