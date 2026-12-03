# 文档索引

出问题先查文档再猜。所有链接在 2026-12 验证可访问。

## 核心

| 用途 | 地址 |
|---|---|
| 本机 Nix 2.35 对应的官方手册入口（用户给的 2.34 手册，语言/命令参考同构） | <https://nix.dev/manual/nix/2.34/> |
| Nix 语言（语法、`builtins`、惰性求值、`import`/`with`） | <https://nix.dev/manual/nix/2.34/language/> |
| `nix` 新命令参考：flake、build、eval、develop、store | <https://nix.dev/manual/nix/2.34/command-ref/new-cli/nix3-flake> |
| nix.dev 教程与最佳实践总入口 | <https://nix.dev/> |
| 钉版本、flake.lock 的含义 | <https://nix.dev/reference/pinning-nixpkgs> |

## NixOS

| 用途 | 地址 |
|---|---|
| NixOS 手册（配置项、模块系统、重建、回滚） | <https://nixos.org/manual/nixos/stable/> |
| NixOS 选项搜索（写配置前必查） | <https://search.nixos.org/options> |
| nixpkgs 手册（打包、overlay、`callPackage`） | <https://nixos.org/manual/nixpkgs/stable/> |
| 包搜索（属性名、版本、频道） | <https://search.nixos.org/packages> |
| 跨版本选项对照、按机器看配置 | <https://mynixos.com/> |
| nixpkgs 源码（读某个包的 `default.nix`） | <https://github.com/NixOS/nixpkgs> |

## Home Manager

| 用途 | 地址 |
|---|---|
| HM 手册（`home.packages`、`xdg.configFile`、`programs.*`） | <https://nix-community.github.io/home-manager/> |
| HM 选项全表（`force`、`home.file`、`sessionPath` 都在这里） | <https://nix-community.github.io/home-manager/options.xhtml> |
| HM 源码与 release notes（升级前看 breaking changes） | <https://github.com/nix-community/home-manager> |

## 辅助

| 用途 | 地址 |
|---|---|
| Nix 函数签名搜索（`lib.*`、`pkgs.*` 用法） | <https://noogle.dev/> |
| 社区 wiki（内容旧、偶有失效，仅作线索，以官方手册为准） | <https://nixos.wiki/> |

## 离线文档（无网时）

```bash
man configuration.nix        # 本机所有 NixOS 选项，和当前版本严格一致
man home-configuration.nix   # 本机所有 HM 选项
nixos-help                   # 打开本地 NixOS 手册
nix <子命令> --help          # 新 CLI 每个子命令的权威参数
nix repl nixpkgs             # 交互式求值，:t 看类型、看 meta
```

## 用文档的正确姿势

1. 选项/包名 —— 只信 `man configuration.nix`、options 站点、`nix search`；博客和 wiki 可能对应旧版本。
2. 语言层报错 —— 查 Nix 语言手册，注意 `''` 与 `"` 的转义差异、`with` 遮蔽。
3. 升级后的破坏性变更 —— 先看 nixpkgs release notes 和 HM release notes，再 `nix flake update`。
4. 文档与实测冲突时以实测为准，并把结论回写进 `experience/`（注明版本）。