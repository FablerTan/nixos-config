---
date: 2026-12-03
host: fabler
tags: [home-manager, profile, 诊断]
---

# home-manager 以 NixOS 模块方式接入时，没有 ~/.local/state/nix/profiles/home-manager

## 现象

排障表里原本写「`ls ~/.local/state/nix/profiles/` 为空 = HM 没激活」，但本仓库该目录根本不存在，即使 HM 完全正常。

## 根因

这条判据只适用于 **standalone** 模式的 home-manager。本仓库把 HM 作为 NixOS 模块接入（`home-manager.nixosModules.home-manager` + `useGlobalPkgs` / `useUserPackages`），用户环境由系统代管，profile 落在 `/etc/profiles/per-user/fabler`，并随 system generation 一起构建。

## 修法

判据改成查系统代管的那个 profile：

```bash
readlink -f /etc/profiles/per-user/fabler          # 非空且指向 /nix/store/...-user-environment
ls -l /etc/profiles/per-user/fabler/bin/<刚加的包>   # 指向 /nix/store/...-home-manager-path/bin/...
```

## 验证

```bash
$ ls -l /etc/profiles/per-user/fabler/bin/gh
gh -> /nix/store/gjkx...-home-manager-path/bin/gh
$ ls ~/.local/state/nix/profiles/home-manager
ls: 无法访问 ... 没有那个文件或目录      # 正常，standalone 才有
```

## 适用边界

- 换成 standalone HM（`home-manager switch`）时，目录才会出现，届时两条判据都成立。
- 判断「某个点文件是否被 HM 管」仍看 `readlink -f` 是否落在 `/nix/store`。