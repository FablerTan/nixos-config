{ config, lib, pkgs, ... }:
{
  imports = [
    ./hardware-configuration.nix
    ../../modules/base.nix
    ../../modules/desktop.nix
    ../../modules/input.nix
  ];

  networking.hostName = "nixvm";

  # 这台机器无人值守，开机直接进桌面，省得每次输密码
  services.displayManager.autoLogin = {
    enable = true;
    user = "fabler";
  };

  # ---------------------------------------------------------------
  # 只对 VM 生效的调参（写在这一层不会污染真机配置）
  # ---------------------------------------------------------------
  virtualisation.vmVariant.virtualisation = {
    memorySize = 8192;
    cores = 8;
    diskSize = 40960;   # 40 GiB
    qemu.options = [
      "-device" "virtio-vga-gl"    # 有 GL，niri/ghostty 才起得来
      "-display" "gtk,gl=on"
    ];
  };
}
