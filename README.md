# fabler 的 NixOS 配置

先在 Arch 上用 Nix 构建一台 VM 看效果，真机等 VM 验过再装。

## 目录

```
flake.nix                     入口：钉住 nixpkgs / home-manager，声明有哪几台机器
modules/
  base.nix                    两机共用：引导、时区、用户、Nix 设置、图形/音频
  desktop.nix                 niri + GDM + 终端/启动器/portal
  input.nix                   fcitx5 + 中文字体
  nvidia.nix                  显卡驱动（只有真机 import）
hosts/
  vm/                         虚拟机：自动登录 + VM 调参
  fabler/                     真机：configurationLimit + NVIDIA
home/
  fabler/default.nix          home-manager：~/.config 里的东西
flake.lock                    版本锁，nix 生成，必须提交
```

判断某个配置写在哪，只有两条规则：

1. **换一台机器还成立吗？** 成立就进 `modules/`
2. **是这台机器独有的硬件事实吗？** 是就进 `hosts/<机器>/`

## 验证（不下载、不构建，几秒出结果）

```bash
nix eval .#nixosConfigurations.vm.config.system.build.toplevel.drvPath
```

这一条能抓出 99% 的配置错误：选项名拼错、类型不对、模块冲突。

## VM

```bash
nix build .#nixosConfigurations.vm.config.system.build.vm
./run-vm.sh
```

`run-vm.sh` 只是给 QEMU 补两个环境变量：Nix 编译的 QEMU 在 Arch 上
找不到显卡驱动（它去 NixOS 的 `/run/opengl-driver` 找），不补就会在
libepoxy 里断言崩溃。换成 NixOS 后可以直接跑
`./result/bin/run-nixvm-vm`。

第一次会下载几十 GB 的闭包，之后改配置重启只要几秒（包都缓存了）。

进桌面后先确认三件事：GDM 自动登录 → niri 起来 → `Mod+T` 打开 ghostty。

## 真机

**第 0 步是生成硬件文件**，`hosts/fabler/hardware-configuration.nix` 现在是占位：

```bash
# 在 live ISO 里
sudo nixos-generate-config --root /mnt
# 把生成的 /mnt/etc/nixos/hardware-configuration.nix 拷回仓库，覆盖占位文件
git add -A && git commit -m "fabler: 真实 hardware-configuration"
```

然后：

```bash
nix run github:nix-community/nixos-anywhere -- \
  --flake .#fabler --target-host root@<IP>
```

**这会抹掉整块盘。**

## 四个必踩的坑

1. **flake 只认 git 已追踪的文件。** 新建文件后不 `git add`，nix 会报 `path does not exist`，而 `ls` 明明能看到。
2. **`autoLogin` 只能写进 host 文件。** 它是全局选项，写进 `modules/` 会让真机也免密登录。
3. **NVIDIA 绝不能进 VM 的 import。** VM 没有那块卡，配了会让 niri 黑屏退出。
4. **`/boot` 会满。** ESP 只有 1022M，`configurationLimit = 10` 是保命的，删掉它迟早进不去回滚菜单。

## 下一步可以加什么

| 想加的东西 | 落点 |
|---|---|
| ghostty / niri 的配置文件 | `home/fabler/default.nix` 的 `xdg.configFile` |
| Steam、gamemode、gamescope | 新建 `modules/gaming.nix`，只在真机 import |
| waybar、主题、字体替换 | 纯用户级配置，不影响系统构建 |
| 密钥管理（agenix） | 等真有需要加密的东西 |
| 分区声明化（disko） | 等第二次装真机 |
