{ config, lib, pkgs, ... }:
{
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
    ghostty             # Mod+T 终端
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
}
