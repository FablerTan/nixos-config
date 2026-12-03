{ config, lib, pkgs, ... }:
{
  imports = [
    ./hardware-configuration.nix
    ../../modules/base.nix
    ../../modules/desktop.nix
    ../../modules/input.nix
    ../../modules/nvidia.nix
  ];

  networking.hostName = "fabler";

  # 真机有 RTX 4070（OpenGL 4.6），ghostty 正常。
  my.terminal = {
    command = "ghostty";
    package = pkgs.ghostty;
  };

  # ESP 只有 1022M，而每代 kernel+initrd（含 NVIDIA）约 70–90MB。
  # 不限制代数，几个月后就会把 /boot 写满、连回滚菜单都进不去。
  boot.loader.systemd-boot.configurationLimit = 10;

  environment.systemPackages = with pkgs; [
    pciutils usbutils lm_sensors
  ];

  nix.settings.extra-substituters = [
    "https://deepseek-harness-nix.cachix.org"
  ];
  nix.settings.extra-trusted-public-keys = [
    "deepseek-harness-nix.cachix.org-1:5NrkwLN9veNMhiINtU5ZeV4isXFhFsOwn6Ms7J1M+TA="
  ];
}
