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
    # GTK 的 GL 控制台在 Wayland 下拿不到 DMABUF（QEMU 会断言崩溃），
    # 改用 SDL：它直接走 EGL/GLX，不经过 GTK 那层。
    qemu.options = [
      "-device" "virtio-vga-gl"
      "-display" "sdl,gl=on"
    ];
  };

  # ---------------------------------------------------------------
  # VM 的 GL 走软件渲染（llvmpipe）。
  #
  # 原因：virgl 给客户机的 OpenGL 版本低于 ghostty 要求的 4.3，
  # eglCreateContext 直接返回 EGL_BAD_MATCH，ghostty（以及所有
  # Qt Quick 这类要 GL 的客户端）启动即失败，而纯光栅的程序正常。
  # llvmpipe 提供完整的 OpenGL 4.6，什么都能跑，只是慢。
  #
  # 这台 VM 是用来验证配置的，不是拿来看性能的，所以这个取舍很划算。
  # 真机（hosts/fabler）有真显卡，不要这一行。
  # ---------------------------------------------------------------
  environment.sessionVariables.MESA_LOADER_DRIVER_OVERRIDE = "llvmpipe";
}
