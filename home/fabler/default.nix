{ config, lib, pkgs, osConfig, ... }:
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
  #
  # 客户机/真机要用的终端不一样（见 modules/desktop.nix 里的 options.my.terminal），
  # 所以在构建时把配置文件里的 @TERMINAL@ 换成该机器的值，而不是在仓库里
  # 维护两份 niri 配置。
  #
  # 用 replaceStrings 而不是 substituteAll：配置文件里本来就有
  # @DEFAULT_AUDIO_SINK@ 这类文字（wpctl 的写法），substituteAll 会把没给值
  # 的占位符当错误处理，replaceStrings 只换我们指定的那一个。
  xdg.configFile."niri/config.kdl" = {
    source = pkgs.writeText "niri-config.kdl" (
      lib.replaceStrings [ "@TERMINAL@" ] [ osConfig.my.terminal.command ]
        (builtins.readFile ../../config/niri/config.kdl)
    );
    force = true;
  };

  # fcitx5 的输入法组。**必须显式声明**：只装 addon 是不够的，
  # 没有这个文件时 fcitx5 的组里只有 keyboard-us，Ctrl+Space 切的是个空组，
  # 表现出来就是"打不出中文"，而 fcitx5 进程、环境变量一切正常。
  # （排查方法：fcitx5-remote -n，返回 keyboard-us 就说明没有中文引擎）
  #
  # 注意：这是只读软链，用 fcitx5-configtool 图形界面改会被下次激活覆盖；
  # 要加引擎就改这里。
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

  # 以后同样的方式加：
  #   xdg.configFile."ghostty/config".source = ../../config/ghostty/config;
}
