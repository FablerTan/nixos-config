{ config, lib, pkgs, ... }:
{
  # 有 options 的文件，其余配置必须包在 config 里（否则报 unsupported attribute）

  # 终端按机器区分：VM 的 virgl 给不到 ghostty 要的 GL 4.3，真机可以。
  # 详见 README 第 7 条坑。
  options.my.terminal = {
    command = lib.mkOption { type = lib.types.str; };
    package = lib.mkOption { type = lib.types.package; };
  };

  config = {
    programs.niri = {
      enable = true;
      useNautilus = false;  # 开着会拖进几百 MB 的 Nautilus，niri 用不到
    };

    services.displayManager.gdm.enable = true;

    # useNautilus 关掉后文件选择器走 gtk，得把这个实现装上
    xdg.portal.extraPortals = [ pkgs.xdg-desktop-portal-gtk ];

    environment.systemPackages = with pkgs; [
      config.my.terminal.package  # Mod+T
      fuzzel              # Mod+D 启动器
      firefox             # Mod+B 浏览器
      xwayland-satellite  # X11 程序的桥
      swaybg              # 壁纸
      swaylock            # 锁屏
      wl-clipboard        # wl-copy / wl-paste
      grim                # 截图
      slurp               # 区域选择
      brightnessctl
      playerctl
    ];
  };
}
