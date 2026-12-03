{ config, lib, pkgs, ... }:
{
  # ===============================================================
  # 首次安装的版本号。定稿后永远不要改，升级系统也不要动它。
  # 它不是"当前版本"，而是数据迁移的基线。
  # ===============================================================
  system.stateVersion = "26.11";

  # ---------------- 引导 ----------------
  boot.loader.systemd-boot.enable = true;
  boot.loader.efi.canTouchEfiVariables = true;

  # ---------------- 网络 / 时间 / 语言 ----------------
  networking.networkmanager.enable = true;
  time.timeZone = "Asia/Shanghai";
  i18n.defaultLocale = "en_US.UTF-8";
  i18n.extraLocaleSettings = {
    LC_TIME = "zh_CN.UTF-8";
    LC_CTYPE = "zh_CN.UTF-8";
    LC_MESSAGES = "zh_CN.UTF-8";
  };

  # ---------------- 用户 ----------------
  users.users.fabler = {
    isNormalUser = true;
    extraGroups = [ "wheel" "networkmanager" ];
    initialPassword = "nixos";   # 首次登录后执行 passwd 改掉
  };
  security.sudo.wheelNeedsPassword = false;

  # ---------------- Nix ----------------
  nix.settings.experimental-features = [ "nix-command" "flakes" ];
  nix.gc = {
    automatic = true;
    dates = "weekly";
    options = "--delete-older-than 14d";
  };
  nixpkgs.config.allowUnfree = true;   # Steam / NVIDIA 驱动都需要

  # ---------------- 环境变量 ----------------
  # home-manager 把 home.sessionPath 写进 /etc/profiles/per-user/<user>/
  # etc/profile.d/hm-session-vars.sh，但 NixOS 的 /etc/profile 不会去 source
  # 它（只有它自己的 set-environment）。于是 ~/.npm-global/bin 这类目录在
  # 所有 shell 里都缺失，npm 全局装的命令（dsh）会 command not found。
  # extraInit 会被拼进 set-environment，图形会话和 tty 都继承，一次修好。
  environment.extraInit = ''
    if [ -n "''${USER:-}" ] && [ -r "/etc/profiles/per-user/''${USER}/etc/profile.d/hm-session-vars.sh" ]; then
      . "/etc/profiles/per-user/''${USER}/etc/profile.d/hm-session-vars.sh"
    fi
  '';

  # ---------------- 图形 / 音频 / 外设 ----------------
  # 这一行是 Wayland 合成器的前提：没有 EGL/Vulkan，niri 会直接退出
  hardware.graphics.enable = true;
  services.pipewire.enable = true;     # 音频，含 ALSA/PulseAudio 兼容层
  hardware.bluetooth.enable = true;
  security.polkit.enable = true;       # 图形界面内的提权授权

  # ---------------- 远程 / 维护 ----------------
  services.openssh.enable = true;

  environment.systemPackages = with pkgs; [
    vim git htop curl wget tree
  ];
}
