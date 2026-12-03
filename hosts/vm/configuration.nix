{ config, lib, pkgs, ... }:
{
  imports = [
    ./hardware-configuration.nix
    ../../modules/base.nix
    ../../modules/desktop.nix
    ../../modules/input.nix
  ];

  networking.hostName = "nixvm";

  # virgl 的 GL 版本不够 ghostty，改用 CPU 绘制的 foot
  my.terminal = { command = "foot"; package = pkgs.foot; };

  # 无人值守，开机直接进桌面
  services.displayManager.autoLogin = { enable = true; user = "fabler"; };

  virtualisation.vmVariant.virtualisation = {
    memorySize = 8192;
    cores = 8;
    diskSize = 40960;   # 40 GiB
    # GTK 的 GL 后端在 Wayland 下拿不到 DMABUF（QEMU 会崩），SDL 不经过那层
    qemu.options = [ "-device" "virtio-vga-gl" "-display" "sdl,gl=on" ];
  };
}
