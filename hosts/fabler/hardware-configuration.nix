# ================================================================
# ⚠️ 占位文件，不能用来装系统 ⚠️
#
# 这里没有真实磁盘的 UUID，装完会找不到根分区。
# 装真机之前，必须在 live ISO 里执行：
#
#   sudo nixos-generate-config --root /mnt
#   cp /mnt/etc/nixos/hardware-configuration.nix \
#      ~/workspace/nixos-config/hosts/fabler/hardware-configuration.nix
#
# 然后 git add / commit，再开始安装。
# 留着本文件只是为了让 flake 能求值、让你在 Arch 上提前发现配置错误。
# ================================================================
{ lib, modulesPath, ... }:
{
  imports = [ (modulesPath + "/installer/scan/not-detected.nix") ];

  boot.initrd.availableKernelModules = [
    "nvme" "xhci_pci" "ahci" "usbhid" "sd_mod"
  ];

  fileSystems."/" = {
    device = "/dev/disk/by-label/nixos";
    fsType = "ext4";
  };

  fileSystems."/boot" = {
    device = "/dev/disk/by-label/ESP";
    fsType = "vfat";
    options = [ "fmask=0077" "dmask=0077" ];
  };

  swapDevices = [ ];

  nixpkgs.hostPlatform = lib.mkDefault "x86_64-linux";
}
