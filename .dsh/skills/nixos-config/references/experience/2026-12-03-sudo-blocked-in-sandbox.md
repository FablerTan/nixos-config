---
date: 2026-12-03
host: 通用
tags: [dsh, 沙箱, sudo, nixos-rebuild]
---

# agent 沙箱里 sudo 被 no_new_privs 阻止，无法自行 switch

## 现象

在 DSH 会话里执行 `sudo nixos-rebuild build --flake .#fabler` 直接失败：

```
sudo: 已设置“no new privileges”标志，它阻止 sudo 以 root 身份运行。
```

## 根因

文件沙箱用 bwrap 启动命令并设置 no_new_privs，setuid 的 sudo 无法提权。这与 NixOS 配置无关，`sudo` 在用户终端里是正常的。

## 修法

1. 验证构建不需要 root：`nix build --no-link .#nixosConfigurations.fabler.config.system.build.toplevel`（store 写入走 daemon）。
2. `switch` 这一步交回用户：给出完整命令，让用户在终端执行。
3. 若用户明确要求 agent 代跑，用一次性的 `danger-full-access` 提权并说明原因；仍失败就只能是用户手动执行。

## 验证

```bash
$ sudo true
sudo: 已设置“no new privileges”标志...   # 确认是被沙箱拦
$ nix build --no-link .#nixosConfigurations.fabler.config.system.build.toplevel
/nix/store/4brnnp78...-nixos-system-fabler-26.11.20261202.ddb397f   # 构建可行
```

## 适用边界

- 所有需要 root 的步骤：`nixos-rebuild`、`systemctl`、改 `/etc`、`nix-collect-garbage`。
- 只读现状的查询（`gh auth status`、`ls /nix/store`）不受影响。