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
  #
  # force = true：niri 在没有配置文件时会自己生成一份默认配置放在这个路径。
  # 那样 home-manager 激活时会因为"文件已存在"整个失败。这份文件本来就归我们管，
  # 直接允许覆盖。
  xdg.configFile."niri/config.kdl" = {
    source = ../../config/niri/config.kdl;
    force = true;
  };

  # 以后同样的方式加：
  #   xdg.configFile."ghostty/config".source = ../../config/ghostty/config;
}
