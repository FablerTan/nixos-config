# 最小可跑的 NixOS 骨架

**用途**：先在 Arch 上把 NixOS 的配置构建成一台 VM 看效果，再拿去装真机。

## 目录

```
flake.nix                          入口：钉住 nixpkgs 版本，声明有哪台机器
hosts/vm/configuration.nix         这台机器的声明（软件、服务、用户）
hosts/vm/hardware-configuration.nix 这台机器的硬件事实（磁盘、驱动、内核模块）
flake.lock                         版本锁 —— 由 nix 自动生成，必须提交进 git
```

将来加真机时，只多一个 `hosts/fabler/` 目录，共用同样的 `modules/`。

## 第一步：装 Nix（只在这一步需要联网）

```bash
curl -fsSL https://install.determinate.systems/nix | sh -s -- install
```

不冲突：它只管 `/nix`，你的 Arch 和 pacman 完全不动。撤销：
`sudo /nix/nix-installer uninstall`。

## 第二步：生成版本锁

```bash
cd ~/workspace/nixos-config
git init && git add -A && git commit -m "init"
nix flake lock
```

## 第三步：构建并启动 VM

```bash
nix build .#nixosConfigurations.vm.config.system.build.vm
./result/bin/run-nixos-vm
```

第一次会下载几十 GB 的闭包；之后改配置重启只要几秒，因为包都缓存了。

## 三个必踩的坑

1. **flake 只认 git 已追踪的文件。** 新建或改过的文件如果没 `git add`，
   nix 根本看不见，改了配置却没生效就是这个原因。
2. **往配置里加文件之后要 `git add`**，不只是保存。
3. **图形加速**：`virtio-vga-gl` 依赖宿主的 `virglrenderer`，已经装了。
   如果 VM 里桌面起不来，先临时去掉这两行 qemu.options，确认是图形问题还是配置问题。

## 下一步该往里加什么

| 想加的东西 | 大概长什么样 |
|---|---|
| 桌面环境 | `services.desktopManager.plasma6.enable` 或 `programs.niri.enable = true` |
| NVIDIA 驱动 | `hardware.nvidia.open = true` + `services.xserver.videoDrivers` |
| 中文输入法 | `i18n.inputMethod.enable = "fcitx5"` |
| Steam / 游戏 | `programs.steam.enable = true` + `hardware.graphics.enable32Bit` |
| 密钥 | agenix，按 age 公钥加密，VM 和真机各一份 |
| 分区声明化 | disko，把 ESP 大小、swap 都写进配置 |

## 装真机时的完整流程

```bash
nix run github:nix-community/nixos-anywhere -- \
  --flake .#fabler --target-host root@<IP>
```

前提：`hosts/fabler/` 已存在，且里面的 hardware-configuration.nix 与真机一致。
**这会抹掉整块盘。**
