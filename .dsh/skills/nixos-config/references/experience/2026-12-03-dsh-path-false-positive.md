---
date: 2026-12-03
host: 通用
tags: [dsh, path, 诊断, 误判]
---

# agent shell 里能跑的命令不等于系统装了它

## 现象

用户说「还没装 gh」，但 agent 的 bash 里 `command -v gh` 返回 `/nix/store/9rjcw2f0...-gh-2.106.0/bin/gh`，`gh --version` 也正常，容易误判为「已经装了」。

## 根因

DSH 运行时会把自带的工具目录注入 PATH：`/nix/store/<hash>-gh-.../bin`、`glab`、`git-minimal`、`nodejs-slim` 等。它们来自 DSH 的打包闭包，不属于 NixOS 配置。判断系统是否真的装了：`ls -l /run/current-system/sw/bin/<cmd>`（系统级）或 `/etc/profiles/per-user/<user>/bin/<cmd>`（home-manager 级）——本例两者都不存在。

## 修法

不要用 `command -v` 下结论。用这两条：

```bash
readlink -f /run/current-system/sw/bin/gh            # 系统包
readlink -f /etc/profiles/per-user/fabler/bin/gh     # home-manager 用户包
```

都不存在就说明配置里没有，按流程加进 `home/fabler/default.nix` 或 `modules/`。

## 验证

```bash
$ command -v gh
/nix/store/9rjcw2f0...-gh-2.106.0/bin/gh        # 误导
$ ls -l /run/current-system/sw/bin/gh
ls: 无法访问 ... 没有那个文件或目录              # 真相：系统没装
```

## 适用边界

- 只影响 agent 工具调用里的 shell；用户自己的终端 PATH 没有 DSH 那一段。
- 同样的陷阱适用于 `git`、`node`、`glab`、`ripgrep` 等 DSH 自带工具。