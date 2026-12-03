# 仓库地图与分派规则

## 目录职责

| 路径 | 管什么 | 什么时候改 |
|---|---|---|
| `flake.nix` | 钉版本、声明机器、装配 home-manager、overlay | 加 input、加机器、改 HM 装配方式 |
| `flake.lock` | 所有 input 的精确版本 | 只由 `nix flake update` 改，必须提交 |
| `modules/base.nix` | 两机共用：引导、网络、时区、用户、Nix 设置、图形/音频底座 | 两台机器都该生效的系统设置 |
| `modules/desktop.nix` | niri、GDM、终端（每机器选项）、桌面包 | 桌面环境与图形应用 |
| `modules/input.nix` | fcitx5、中文字体、ozone 变量 | 输入法、字体 |
| `modules/nvidia.nix` | NVIDIA 驱动 | 只有真机 import |
| `hosts/<机器>/configuration.nix` | 机器身份：hostName、import 列表、机器专属包与内核/引导参数 | 只在这台机器成立的配置 |
| `hosts/<机器>/hardware-configuration.nix` | 磁盘 UUID、CPU 微码、内核模块 | 装机时生成，之后基本不动 |
| `home/fabler/default.nix` | home-manager：用户包、`~/.config` 点文件、用户级 programs | 该用户的环境 |
| `config/niri/config.kdl` | niri 配置本体（含 `@TERMINAL@` 占位符） | 窗口管理快捷键/布局 |
| `docs/real-install.md` | 真机装机流程 | 装机时才动 |
| `.dsh/skills/nixos-config/` | 本技能：规则、流程、经验库 | 每次排障后回写 |

## 三条分派规则（README 原文）

1. **换一台机器还成立吗？** 成立 → `modules/`。
2. **是这台机器独有的硬件事实吗？** 是 → `hosts/<机器>/`。
3. **同一份配置文件只差一个值？** 在 `modules/` 开选项，配置文件写占位符，构建时替换。范例：`options.my.terminal` + niri 的 `@TERMINAL@`。

## 现有模式，照抄即可

**带 options 的模块**（`modules/desktop.nix`）：文件顶层出现 `options` 后，其余配置必须放进 `config = { ... };`，否则报 `unsupported attribute 'environment'`。

```nix
{ config, lib, pkgs, ... }:
{
  options.my.terminal = {
    command = lib.mkOption { type = lib.types.str; };
    package = lib.mkOption { type = lib.types.package; };
  };
  config = {
    environment.systemPackages = [ config.my.terminal.package ];
  };
}
```

**点文件**（`home/fabler/default.nix`）：

```nix
xdg.configFile."niri/config.kdl" = {
  source = pkgs.writeText "niri-config.kdl" (...);
  force = true;   # 程序会自己生成同名文件时必须加
};
```

- 纯文本生成用 `text = ''...'';`，要 `pkgs.writeText`/替换占位符时用 `source`。
- `force = true` 让 HM 覆盖程序自生成的文件；不加会因为 `would be clobbered` 整次激活失败。
- 用户级软件的配置优先用 `programs.<name>.enable`（如 `programs.git`、`programs.foot`），比自己写 `xdg.configFile` 稳。

**按机器区分的值**：在 `modules/` 声明 option，在各 `hosts/<机器>/configuration.nix` 赋值（`my.terminal = { ... };`），不要在模块里写 `if hostname == ...`。

**flake 新增 input**：

```nix
inputs.foo = {
  url = "github:owner/repo";
  inputs.nixpkgs.follows = "nixpkgs";   # 避免拉第二份 nixpkgs
};
```
然后在 `mkHost` 的 modules 里加 overlay 或 `home-manager.extraSpecialArgs`。

## 当前环境事实

- NixOS 26.11（Zokor），nix 2.35.6，flake + `nix-command` 已开。
- 两台机器：`fabler`（真机，RTX 4070，ghostty）、`vm`（QEMU/virgl，foot，自动登录）。
- `home-manager.useGlobalPkgs = true`、`useUserPackages = true`；`backupFileExtension = "hm-bak"`。
- `nixpkgs.config.allowUnfree = true`；GC 每周清 14 天前。
- 额外 substituter：`deepseek-harness-nix.cachix.org`（只对真机配了）。
- 用户 `fabler` 在 `wheel`、`networkmanager` 组，sudo 免密。

## 版本号纪律

`system.stateVersion` 与 `home.stateVersion` 是**数据迁移基线**，定稿后永不修改，升级系统也不动。它们不代表当前版本。