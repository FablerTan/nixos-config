{ config, lib, pkgs, ... }:
{
  # ===============================================================
  # 只在 hosts/fabler 里 import。
  # VM 里没有 NVIDIA 设备，import 了会让 niri 起不来（没有 EGL 设备）。
  # ===============================================================

  services.xserver.videoDrivers = [ "nvidia" ];

  hardware.nvidia = {
    # Ada 架构（4070）支持开源内核模块，和闭源用户态驱动配合
    open = true;

    # niri / Wayland 必需。开了它 nvidia_drm.modeset=1 会自动加上
    modesetting.enable = true;

    nvidiaSettings = true;

    # 台式机不要开：开了挂起后容易黑屏
    powerManagement.enable = false;
  };
}
