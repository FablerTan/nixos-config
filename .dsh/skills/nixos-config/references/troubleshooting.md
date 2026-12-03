# 排障手册

先定位层级，再动手：**求值期**（`nix eval` 就报）→ **构建期**（`nix build` 报）→ **激活期**（switch 时报）→ **运行时**（系统起来了但行为不对）。层级不同，看的东西完全不同。

## 症状速查

| 症状 | 根因 | 处理 |
|---|---|---|
| `path ... does not exist`，但 `ls` 看得见 | flake 只认 git 已追踪文件 | `git add` 该文件后重试 |
| `attribute 'xxx' missing` / `option ... does not exist` | 选项名拼错或不在该版本 | 去 search.nixos.org/options 查确切名字 |
| `unsupported attribute 'environment'` | 同文件里有 `options`，其余配置没包进 `config` | 把普通配置整体放进 `config = { ... };` |
| 构建报 unfree / license 错误 | 未允许非自由包 | 已全局 `allowUnfree`；个别包用 `allowUnfreePredicate` 或 `meta.license` 处理 |
| `hash mismatch` | 固定输出的 hash 变了（上游更新或写错） | 确认来源可信后按提示更新 `hash`，或改用 `fetchFromGitHub` + `lib.fakeHash` 先跑一次取真值 |
| `infinite recursion encountered` | `config` 引用自身导致循环，常见于 overlay 里 `pkgs` 与 `nixpkgs.overlays` 互引 | 用 `final: prev:` 并避免在 overlay 内读 `config` |
| home-manager 报 `would be clobbered` 并整次退出 | `~/.config` 已有同名文件且未声明 `force` | 加 `force = true`；或用 `home-manager.backupFileExtension` 兜底（已配 `hm-bak`） |
| 桌面正常但新装命令 `command not found`，HM 的包全没生效 | 激活失败是静默的 | 本仓库查 `/etc/profiles/per-user/fabler`（系统代管）；standalone 才查 `~/.local/state/nix/profiles/home-manager`。见 [experience/2026-12-03-hm-profile-location.md](experience/2026-12-03-hm-profile-location.md) |
| `~/.npm-global/bin` 不在 PATH | `home.sessionPath` 在 NixOS 上不生效 | 已用 `environment.extraInit` source HM 的 `hm-session-vars.sh`；不要删那段 |
| 启动卡在文字最后一帧，进不了桌面 | niri 配置解析失败（用了已删除的 action） | `niri validate -c ~/.config/niri/config.kdl`；tty 下 `Ctrl+Alt+F2` |
| niri 起不来且无任何输出 | tty 后端会跳过软件渲染器，全局 `MESA_LOADER_DRIVER_OVERRIDE=llvmpipe` 是毒药 | 别用软件渲染兜底；VM 换 CPU 绘制的 foot，真机用 ghostty |
| ghostty 报 `failed to create EGL context err=error.BadMatch` | VM 的 virgl 只有 GL 4.2，ghostty 要 4.3 | VM 里用 `my.terminal` 指到 foot |
| VM 里 niri 黑屏/退出 | 误 import 了 `modules/nvidia.nix` | VM 的 host 文件不 import 它 |
| 中文输入没有引擎，`fcitx5-remote -n` 返回 `keyboard-us` | 只装 addon 不会自动进输入法组 | 声明 `~/.config/fcitx5/profile`（已在 `home/fabler/default.nix`） |
| fcitx5 引擎正常但切换键没反应 | niri/合成器不转发按键给 `zwp_input_method_v2` | 用 `fcitx5-remote -o`/`-t` 验证引擎；在 niri 配置加 `Ctrl+Space { spawn-sh "fcitx5-remote -t"; }` |
| 中文显示成方块 | 缺 CJK 字体 | `fonts.packages` 里要有 `noto-fonts-cjk-sans` |
| `/boot` 满、引导菜单进不去 | systemd-boot 每代存一份 kernel+initrd | 保留 `configurationLimit = 10`；`nix-collect-garbage --delete-older-than 14d` |
| `nixos-rebuild` 卡在 `copying path` / flake 输入超时 | 连不上 github 或 cache | 见 `docs/real-install.md` 3.1；nix-daemon 不继承 shell 代理，要 `systemctl set-environment` |
| 下载慢 | 未用镜像 | 可加 `nix.settings.substituters`（USTC/交大），属优化项 |
| `git commit` 报「作者身份未知」 | 新系统没配 user.name/email | 从 `git log` 取历史身份，仓库级 `git config`；与 push 凭据无关 |
| `sudo` 报 `no new privileges` 标志阻止 | DSH 沙箱用 no_new_privs 启动命令 | agent 改用 `nix build`；`switch` 命令交用户执行 |
| 用户说没装某命令，agent 却 `command -v` 得到 `/nix/store/...` | 那是 DSH 运行时注入的 PATH，不是系统包 | 查 `/run/current-system/sw/bin/<cmd>`、`/etc/profiles/per-user/fabler/bin/<cmd>` |
| `nix eval` 报 `opening lock file .../.cache/nix/... Read-only file system` | agent 沙箱只允许写工作区 | `XDG_CACHE_HOME=/tmp/nix-cache nix eval ...`；`scripts/verify.sh` 已自动降级 |
| `error: experimental Nix feature 'nix-command' is disabled` | 新机器没开 flake | 已在 `modules/base.nix` 开；临时用 `--extra-experimental-features 'nix-command flakes'` |

## 定位顺序（别跳步）

1. `bash .dsh/skills/nixos-config/scripts/verify.sh` —— 求值错误在这里暴露，不需要下载。
2. 求值过了再 `nixos-rebuild build`，区分是求值错还是构建错。
3. 构建过了但激活失败，看 switch 输出的最后 30 行 + `journalctl -b -p err`。
4. 全都过了但行为不对，才是运行时问题：查 `readlink -f` 确认文件归属、`systemctl --user status`、程序自己的日志。

## 回滚前先留证据

回滚会盖掉现场。先 `cp -r ~/.config/<程序> /tmp/` 或截图错误输出，再 `sudo nixos-rebuild switch --rollback`。回滚后把根因写进 `experience/`。

## 新增条目

每条新坑在解决并**验证**后，往上面的表加一行，并在 `experience/` 写详细条目。一行说不清就只写症状 + 指向经验文件。