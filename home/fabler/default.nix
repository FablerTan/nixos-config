{ config, lib, pkgs, osConfig, inputs, ... }:
{
  imports = [ inputs.deepseek-harness.homeModules.default ];
 
  home.username = "fabler";
  home.homeDirectory = "/home/fabler";
  home.stateVersion = "26.11";   # 同 system.stateVersion：定下后不要改

  # nodejs_24 是 DSH 的运行环境（engines 要求 ^24.22.3，nixpkgs 正好 24.22.3）
  home.packages = with pkgs; [ 
    ripgrep fd jq btop nodejs_24 gh
    inputs.deepseek-harness.packages.${pkgs.system}.dsh
  ];
  # gh：GitHub CLI。之前终端里能跑只是 DSH 运行时把它临时塞进了 PATH，
  # 系统闭包里并没有，所以普通终端会 command not found。
  # 登录凭据存在 ~/.config/gh（含 token），属敏感数据，不进配置也不入库。

  # DSH 用 npm 装到用户目录，不放进系统闭包：它更新频繁，锁进 Nix store 就得
  # 天天改 hash。Nix store 里的 npm 前缀是只读的，所以必须把前缀指到 home 下，
  # 再把 bin 加进 PATH。之后 `npm install -g @deepseek-ai/dsh` 就能用。
  home.sessionPath = [ "$HOME/.npm-global/bin" ];
  home.file.".npmrc" = {
    text = "prefix=${config.home.homeDirectory}/.npm-global\n";
    force = true;
  };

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

  programs.dsh = {
    # 如果之前没有启用 CLI，这里可以不启用，桌面版独立于 CLI
    # enable = true; 

    desktop.enable = true; # 启用官方桌面应用
  
    # 可选：明确指定使用官方桌面版
    desktop.package = pkgs.dsh.dsh-desktop-official;
  
    # 可选：为桌面版配置一个专门的 profile
    # desktop.profile = "nix-desktop";
    # profiles.desktop = {
    #   bundles = [ pkgs.dsh.bundles.notification ];
    #   mode = "managed";
    # };
  };
}
