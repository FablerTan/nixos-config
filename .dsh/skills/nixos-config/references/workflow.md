# 任务模板与命令

所有命令在仓库根目录执行。`#fabler` 换 `#vm` 即作用于虚拟机；不确定时先跑 VM。

## 0. 前置检查

```bash
pwd                                   # 必须是 /home/fabler/nixos-config
git status --short                    # 有没有未提交改动，避免和用户改动打架
nixos-version; nix --version
```

## 1. 查包与查选项

```bash
nix search nixpkgs <关键字>            # 属性名 + 描述，权威
nix eval --raw nixpkgs#<包名>.version  # 确认版本
nix eval --raw nixpkgs#<包名>.meta.mainProgram   # 确认命令名
```

- 包：<https://search.nixos.org/packages>（可切 unstable 频道）。
- 选项：<https://search.nixos.org/options> 或 <https://mynixos.com/nixos/options>；home-manager 选项看 <https://nix-community.github.io/home-manager/options.xhtml>。
- 选项名不确定时**不要猜**：搜到确切名字再写，否则 rebuild 报 `The option ... does not exist`。

## 2. 装系统级软件

改 `modules/`（两台都要）或 `hosts/<机器>/configuration.nix`（单机）：

```nix
environment.systemPackages = with pkgs; [
  <包名>
];
```

优先用 `programs.<name>.enable = true;` / `services.<name>.enable = true;`，它会顺带配好 systemd 单元、配置文件和补全，比只装包完整。

## 3. 装用户级软件（默认选择）

改 `home/fabler/default.nix`：

```nix
home.packages = with pkgs; [
  <包名>
];
```

```bash
home-manager switch --flake .#fabler   # 只重建用户环境，快；在 NixOS 上需已装配 HM 模块
```

本仓库把 HM 装进了系统模块，所以**推荐统一用** `sudo nixos-rebuild switch --flake .#fabler`，一次同时落地系统和用户环境，避免两边版本错位。

GUI 应用的桌面入口由 HM 自动装好；若它需要系统级服务（如 pipewire、bluetooth），服务要在系统模块里开，HM 只装客户端。

## 4. 删除软件

从对应的包列表删掉那一行 → `verify.sh` → 重建。不要用 `nix profile remove` 之类的命令，包列表才是唯一事实来源。

删包后旧闭包仍在 store 里，占空间但不影响正确性；需要释放再跑 GC（见第 9 节）。

## 5. 临时试用（不进配置）

```bash
nix shell nixpkgs#<包名>              # 当前 shell 临时可用
nix run nixpkgs#<包名> -- --version
```

确认好用再写进配置。`nix shell` 的包重启即消失，**不能**当作已安装。

## 6. 改点文件

写在 `home/fabler/default.nix` 的 `xdg.configFile` 或 `home.file`：

```nix
xdg.configFile."<程序>/config" = {
  text = ''
    ...
  '';
  force = true;   # 程序会自生成同名文件时必须加
};
```

已经手工改过 `~/.config/<程序>/...` 时，先把它备份出来再声明，注意 HM 会覆盖它（`hm-bak` 只是兜底，不是版本控制）。

## 7. 升级与更新 input

```bash
nix flake update                      # 更新全部 input，写死进 flake.lock
nix flake update nixpkgs              # 只更新 nixpkgs
sudo nixos-rebuild switch --flake .#fabler
```

升级前告知用户：会拉大量新闭包、可能引入回归。升级后至少验证：能进桌面、网络、声音、`nvidia-smi`（真机）。出问题用第 8 节回滚。

## 8. 构建、切换、回滚

| 目的 | 命令 | 影响 |
|---|---|---|
| 只求值 | `bash .dsh/skills/nixos-config/scripts/verify.sh` | 无，秒级 |
| 构建不切换 | `sudo nixos-rebuild build --flake .#fabler` | 只下载/编译到 `./result` |
| 激活但重启后失效 | `sudo nixos-rebuild test --flake .#fabler` | 改当前运行态，不建新引导项 |
| 下次启动生效 | `sudo nixos-rebuild boot --flake .#fabler` | 建引导项，不重启 |
| 立即生效（默认收尾） | `sudo nixos-rebuild switch --flake .#fabler` | 建引导项 + 激活 |
| 回滚到上一个 generation | `sudo nixos-rebuild switch --rollback` | 系统与用户环境一起回退 |
| 开机选旧代 | systemd-boot 菜单 → `NixOS (previous)` | 图形层挂了时的救命通道 |

图形层起不来：`Ctrl+Alt+F2` 进 tty，密码登录后 `journalctl -b -1 -p err`、`niri validate -c ~/.config/niri/config.kdl`，修不了就 `--rollback`。

## 9. 清理空间

```bash
nix path-info -Sh /run/current-system     # 当前系统闭包大小
sudo nix-collect-garbage --delete-older-than 14d   # 与配置里的 GC 策略一致
sudo nix-collect-garbage -d               # 删掉所有旧 generation，会失去回滚点，先问用户
```

`/boot` 快满时先看 `ls /boot/loader/entries | wc -l` 和 `boot.loader.systemd-boot.configurationLimit`，不要直接删 `/boot` 里的文件。

## 9.5 提交与推送

本仓库历史身份是 `fabler <fabler_2@163.com>`，新机器上先设仓库级配置（别用 `--global`）：

```bash
git config user.name 'fabler'
git config user.email 'fabler_2@163.com'
git add <改动的文件>
git commit -m '<类型>：<一句话>'      # 沿用「配置：/文档：/技能：」前缀
git push origin main
git ls-remote origin main            # 确认真的是远端 HEAD
```

推送凭据由 gh 的 credential helper 提供（`gh auth setup-git`）；`gh auth status` 能过就说明 token 还在。

## 10. 诊断命令

```bash
systemctl --failed                    # 失败单元
journalctl -b -p err --no-pager       # 本次启动的错误
journalctl --user -b -p warning       # 用户级（HM 服务）
nix log .#nixosConfigurations.fabler.config.system.build.toplevel   # 构建失败日志
nix why-depends /run/current-system <包路径>   # 谁把某个包拖进来的
ls ~/.local/state/nix/profiles/       # HM 是否真的激活成功（空 = 没落地）
ls -l ~/.config/<程序>                # 是否是指向 /nix/store 的软链（是 = 被 HM 管）
```

判断「这个文件是否被 HM 管」：`readlink -f` 落在 `/nix/store` 就是；落在 `$HOME` 里的是程序自己生成的，重建后可能被覆盖。