---
date: 2026-12-03
host: 通用
tags: [nix, 沙箱, dsh, cache, verify]
---

# nix eval 在 agent 沙箱里报 fetcher-locks Read-only file system

## 现象

在 DSH 的 workspace-write 沙箱里执行 `nix eval .#nixosConfigurations...` 失败：

```
error: opening lock file "/home/fabler/.cache/nix/fetcher-locks/9f8c....lock": Read-only file system
```

看起来像 flake 或仓库的问题，其实与配置无关。

## 根因

沙箱只允许写工作区（`/home/fabler/nixos-config`），而 nix 的 fetcher 锁和 git 缓存默认放在 `$XDG_CACHE_HOME/nix`（即 `~/.cache/nix`）。写不进去就整条求值失败。`~/.cache` 不在工作区内，所以任何依赖缓存写入的 nix 子命令都会中招。

## 修法

把缓存目录指到可写位置即可，不必关沙箱：

```bash
XDG_CACHE_HOME=/tmp/nixos-config-nix-cache nix eval --raw .#nixosConfigurations --apply 'cs: builtins.concatStringsSep "\n" (builtins.attrNames cs)'
```

`scripts/verify.sh` 已内置：先正常跑，命中 `Read-only file system` 就用 `${TMPDIR:-/tmp}/nixos-config-nix-cache` 重试，对普通终端无副作用。

## 验证

```bash
$ XDG_CACHE_HOME=/tmp/nixos-skill-cache nix eval --raw .#nixosConfigurations.vm.config.system.build.toplevel.drvPath
/nix/store/744n...-nixos-system-nixvm-26.11.20261202.ddb397f.drv
$ bash .dsh/skills/nixos-config/scripts/verify.sh
== fabler: OK  9dmh...-nixos-system-fabler-...drv
== vm: OK  744n...-nixos-system-nixvm-...drv
```

## 适用边界

- 仅发生在受沙箱限制的 agent 工具调用里；用户自己的终端直接跑 `nix eval` 不受影响。
- 换缓存目录会重新下载 flake 输入的元数据，第一次偏慢，之后复用。
- 不要把 `XDG_CACHE_HOME` 永久写进 shell 配置：正常环境用 `~/.cache/nix` 更省空间。