{ pkgs, lib, ... }:
{
  # ---------------------------------------------------------------
  # 首次安装的版本号，定稿后永远不要改
  # ---------------------------------------------------------------
  system.stateVersion = "26.11";

  # ---------------- 引导 ----------------
  boot.loader.systemd-boot.enable = true;
  boot.loader.efi.canTouchEfiVariables = true;

  # ---------------- 网络 / 时间 / 语言 ----------------
  networking.hostName = "nixvm";
  networking.networkmanager.enable = true;
  time.timeZone = "Asia/Shanghai";
  i18n.defaultLocale = "en_US.UTF-8";
  i18n.extraLocaleSettings = {
    LC_TIME = "zh_CN.UTF-8";
    LC_CTYPE = "zh_CN.UTF-8";
    LC_MESSAGES = "en_US.UTF-8";
  };

  # ---------------- 用户 ----------------
  users.users.fabler = {
    isNormalUser = true;
    extraGroups = [ "wheel" "networkmanager" ];
    initialPassword = "nixos";   # 首次登录后 passwd 改掉
  };
  security.sudo.wheelNeedsPassword = false;

  # ---------------- 远程管理（真机安装时要用） ----------------
  services.openssh.enable = true;
  services.getty.autologinUser = "root";

  nix.settings.experimental-features = [ "nix-command" "flakes" ];

  # ---------------- 只对 VM 生效的调参 ----------------
  # 写在这里的东西不会污染将来真机的配置
  virtualisation.vmVariant = {
    virtualisation = {
      memorySize = 8192;
      cores = 8;
      diskSize = 40960;          # 40 GiB
      qemu.options = [
        "-device" "virtio-vga-gl"   # 有 GL，niri/Plasma 才起得来
        "-display" "gtk,gl=on"
      ];
    };
  };

  # ---------------- 基础软件 ----------------
  environment.systemPackages = with pkgs; [
    vim git htop curl wget tree
  ];
}
