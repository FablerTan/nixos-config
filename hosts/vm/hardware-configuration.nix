# ================================================================
# VM 专用的硬件事实。真机上必须用 nixos-generate-config 重新生成。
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
