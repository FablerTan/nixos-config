{ config, lib, pkgs, ... }:
{
  home.username = "fabler";
  home.homeDirectory = "/home/fabler";

  # 和 system.stateVersion 同理：首次使用 home-manager 的版本，之后不要改
  home.stateVersion = "26.11";

  home.packages = with pkgs; [
    ripgrep fd jq btop
  ];

  # 用户级配置文件放这里，从仓库的 config/ 目录链接进 ~/.config
  xdg.configFile."niri/config.kdl".source = ../../config/niri/config.kdl;

  # 以后同样的方式加：
  #   xdg.configFile."ghostty/config".source = ../../config/ghostty/config;
}
