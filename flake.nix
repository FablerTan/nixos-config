{
  description = "fabler 的 NixOS 配置";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.11";

    # 用户级配置（~/.config 里的东西）交给 home-manager 管，
    # 它的版本必须和 nixpkgs 对齐，所以 follows 而不是各锁各的。
    home-manager = {
      url = "github:nix-community/home-manager/release-26.11";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    deepseek-harness = {
      url = "github:Moraxyc/deepseek-harness.nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs = { self, nixpkgs, home-manager, ... }@inputs:
    let
      system = "x86_64-linux";

      # 一台机器 = hosts/<名字>/ + 同样的 modules/，差别只在 import 了哪些模块
      mkHost = host: nixpkgs.lib.nixosSystem {
        inherit system;
        modules = [
          ./hosts/${host}/configuration.nix
          ./hosts/${host}/hardware-configuration.nix

          { nixpkgs.overlays = [ inputs.deepseek-harness.overlays.default ]; }  

          home-manager.nixosModules.home-manager
          {
            home-manager.useGlobalPkgs = true;
            home-manager.useUserPackages = true;
            # 万一 ~/.config 下已经有同名文件（比如程序自己生成的），
            # 改名为 *.hm-bak 而不是让整个激活失败——激活失败会连带
            # 所有包和所有配置文件都不落地，症状非常隐蔽。
            home-manager.backupFileExtension = "hm-bak";

            home-manager.extraSpecialArgs = { inherit inputs; };

            home-manager.users.fabler = import ./home/fabler;
          }
        ];
      };
    in
    {
      nixosConfigurations = {
        vm = mkHost "vm";
        fabler = mkHost "fabler";
      };
    };
}
