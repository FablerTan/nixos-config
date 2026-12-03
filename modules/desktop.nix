{ config, lib, pkgs, ... }:
{
  # 这个文件既有 options 又有普通配置，所以下面所有配置项都必须包在
  # config = { ... } 里——NixOS 模块不允许顶层 options 和 environment/
  # programs 这类配置属性混着平铺，否则报 unsupported attribute。

  # ---------------- 每台机器可选的终端 ----------------
  # 为什么做成选项而不是写死：终端是少数"换台机器就该换"的东西。
  # VM 的 GPU 是 virgl，OpenGL 版本低于 ghostty 要求的 4.3，ghostty 会
  # 在 eglCreateContext 阶段就 EGL_BAD_MATCH 崩掉；真机的 RTX 4070 是
  # OpenGL 4.6，ghostty 完全正常。所以 VM 用 foot（CPU 绘制，不挑 GL），
  # 真机用 ghostty。具体值写在 hosts/*/configuration.nix 里。
  options.my.terminal = {
    command = lib.mkOption {
      type = lib.types.str;
      description = "Mod+T 打开的终端命令名";
    };
    package = lib.mkOption {
      type = lib.types.package;
      description = "上面那个命令对应的包，装进 systemPackages";
    };
  };

  config = {
    # ---------------- 合成器 ----------------
    programs.niri = {
      enable = true;
      # 文件选择器走 GTK portal。开着这项会把 Nautilus 拖进闭包（几百 MB），
      # 而 niri 用不到它。
      useNautilus = false;
    };

    # niri 模块已经自动做了这些：注册 niri 会话、把 niri 设为默认会话、
    # 开 gnome-keyring、写 xdg-desktop-portal 的 niri 配置。

    # ---------------- 登录界面 ----------------
    # 自动登录不在这里配：那是"每台机器"的选择，写在 hosts/*/configuration.nix
    services.displayManager.gdm.enable = true;

    # useNautilus 关掉后，文件选择器指向 gtk，得把这个实现装上，
    # 否则打开"另存为"会失败。
    xdg.portal.extraPortals = [ pkgs.xdg-desktop-portal-gtk ];

    # ---------------- 桌面里至少要能用的东西 ----------------
    environment.systemPackages = with pkgs; [
      config.my.terminal.package  # Mod+T 终端（每台机器不同，见上面的选项）
      fuzzel              # Mod+D 启动器
      xwayland-satellite  # X11 程序（Steam/Proton、部分 Electron）的桥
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
