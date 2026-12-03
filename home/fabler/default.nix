{ config, lib, pkgs, osConfig, ... }:
{
  home.username = "fabler";
  home.homeDirectory = "/home/fabler";
  home.stateVersion = "26.11";   # 同 system.stateVersion：定下后不要改

  home.packages = with pkgs; [ ripgrep fd jq btop ];

  # niri 配置。force = true 是必须的（niri 会自己生成同名文件，见 README 第 5 条坑）。
  # @TERMINAL@ 在构建时换成该机器的终端（README 第 7 条坑）。
  xdg.configFile."niri/config.kdl" = {
    source = pkgs.writeText "niri-config.kdl" (
      lib.replaceStrings [ "@TERMINAL@" ] [ osConfig.my.terminal.command ]
        (builtins.readFile ../../config/niri/config.kdl)
    );
    force = true;
  };

  # fcitx5 的输入法组。只装 addon 不会自动进组，缺了这个文件就没有中文引擎
  # （README 第 8 条坑）。这是只读软链，加引擎改这里，别用图形界面。
  xdg.configFile."fcitx5/profile" = {
    force = true;
    text = ''
      [Groups/0]
      Name=Default
      Default Layout=us
      DefaultIM=pinyin

      [Groups/0/Items/0]
      Name=keyboard-us
      Layout=

      [Groups/0/Items/1]
      Name=pinyin
      Layout=

      [GroupOrder]
      0=Default
    '';
  };
}
