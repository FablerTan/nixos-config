{ config, lib, pkgs, ... }:
{
  home.username = "fabler";
  home.homeDirectory = "/home/fabler";

  # 和 system.stateVersion 同理：首次使用 home-manager 的版本，之后不要改
  home.stateVersion = "26.11";

  home.packages = with pkgs; [
    ripgrep fd jq btop
  ];

  # ---------------------------------------------------------------
  # 以后要纳入仓库的用户级配置放这里，例如：
  #
  #   xdg.configFile."ghostty/config".source = ../../config/ghostty/config;
  #   xdg.configFile."niri/config.kdl".source = ../../config/niri/config.kdl;
  #
  # 现在还没写，因为你的字体/主题/快捷键还没定稿。
  # ---------------------------------------------------------------
}
