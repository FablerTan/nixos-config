# ================================================================
# 这一份是 VM 用的占位版本。
# 真机上必须用 nixos-generate-config 重新生成，不要复制本文件！
#
#   sudo nixos-generate-config --root /mnt
#
# 它会读你真实的磁盘 UUID、GPU 总线号、内核模块。
# ================================================================
{ lib, modulesPath, ... }:
{
  imports = [ (modulesPath + "/profiles/qemu-guest.nix") ];

  fileSystems."/" = {
    device = "/dev/disk/by-label/nixos";
    fsType = "ext4";
  };

  boot.initrd.availableKernelModules = [
    "ata_piix" "uhci_hcd" "virtio_pci" "sr_mod" "virtio_blk" "virtio_net"
  ];

  nixpkgs.hostPlatform = lib.mkDefault "x86_64-linux";
}
