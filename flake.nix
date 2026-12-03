{
  description = "fabler 的 NixOS —— 最小可跑骨架";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.11";
  };

  outputs = { self, nixpkgs, ... }: {
    nixosConfigurations.vm = nixpkgs.lib.nixosSystem {
      system = "x86_64-linux";
      modules = [
        ./hosts/vm/configuration.nix
        ./hosts/vm/hardware-configuration.nix
      ];
    };
  };
}
