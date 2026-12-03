{ config, lib, pkgs, ... }:
{
  imports = [
    ./hardware-configuration.nix
    ../../modules/base.nix
    ../../modules/desktop.nix
    ../../modules/input.nix
  ];

  networking.hostName = "nixvm";

  # VM 的 GPU 是 virgl，OpenGL 版本低于 ghostty 要求的 4.3，所以用 foot
  # （CPU 绘制，不依赖 GL）。真机用 ghostty，见 hosts/fabler。
  my.terminal = {
    command = "foot";
    package = pkgs.foot;
  };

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
    # GTK 的 GL 控制台在 Wayland 下拿不到 DMABUF（QEMU 会断言崩溃），
    # 改用 SDL：它直接走 EGL/GLX，不经过 GTK 那层。
    qemu.options = [
      "-device" "virtio-vga-gl"
      "-display" "sdl,gl=on"
    ];
  };

}
