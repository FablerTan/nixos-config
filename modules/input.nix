{ config, lib, pkgs, ... }:
{
  # ---------------- 中文输入法 ----------------
  i18n.inputMethod = {
    enable = true;
    type = "fcitx5";
    fcitx5.addons = with pkgs; [
      fcitx5-rime                          # 中州韵，词库和模糊音都在这里配
      qt6Packages.fcitx5-chinese-addons    # 拼音；26.11 起它只在 qt6Packages 里
    ];
  };
  # 模块会自动设好 GTK_IM_MODULE / QT_IM_MODULE / XMODIFIERS，不用手写

  # ---------------- 字体 ----------------
  fonts.packages = with pkgs; [
    noto-fonts
    noto-fonts-cjk-sans        # 中文不出方块就靠它
    noto-fonts-color-emoji
    nerd-fonts.jetbrains-mono  # 终端图标
  ];

  # Electron / Chromium 系应用只有看到这个变量才会走原生 Wayland
  environment.sessionVariables.NIXOS_OZONE_WL = "1";
}
