---
name: nixos-config
description: 维护 fabler 的 NixOS flake 配置（/home/fabler/nixos-config）时使用：安装或移除软件、改系统/桌面/输入法设置、排查 nixos-rebuild 与 home-manager 报错、升级 flake 输入。强制所有软件经 nix 声明、可从配置文件重建，用户环境交给 home-manager，并把每次踩坑经验回写进本技能的 references/experience/。
whenToUse: 用户要装/删软件、改 NixOS 或 home-manager 配置、修重建或激活失败、升级 nixpkgs、问某段配置该落到哪个文件，以及需要查 nix 官方文档时。
---

# NixOS 配置技能

仓库根目录：`/home/fabler/nixos-config`（以下路径都相对它）。工作前先 `pwd` 确认；不在仓库里时仍以该目录为操作对象。

## 五条铁律

1. **一切软件走 nix 声明。** 系统级进 `modules/` 或 `hosts/<机器>/` 的 `environment.systemPackages`（或 `programs.*` / `services.*`），用户级进 `home/fabler/default.nix` 的 `home.packages` / `programs.*` / `xdg.configFile`。
   禁止：`nix profile install`、`nix-env -i`、`pacman`/`apt`、`curl | sh`、手动解压到 `/opt`、`pip install --user`、`npm i -g`（唯一历史遗留是 `~/.npm-global` 里的 dsh，见 experience/INDEX.md）。临时试用只用 `nix shell nixpkgs#foo`，不留痕、不写进配置。
2. **每一个生效的改动都必须落在 git 追踪的文件里。** 不手改 `/etc/nixos`、`/etc`、`~/.config`；改了就等于下次重建时消失。判断标准：`git diff` 里能看见 = 可重建。
3. **用户环境归 home-manager，系统归 NixOS 模块。** 只有该用户用的命令行工具、点文件、用户级 systemd 服务 → `home/`；硬件、驱动、系统服务、登录管理器 → `modules/` 或 `hosts/`。拿不准时看 `references/repo-map.md` 的三条分派规则。
4. **改完先求值，再构建，最后才 switch。** `nix eval` 几秒抓 99% 错误；`nixos-rebuild switch` 会真的改系统，必须先让用户确认。
5. **新建文件先 `git add`。** flake 只看得见 git 已追踪的文件，否则报 `path ... does not exist` 而 `ls` 明明有。
6. **判断「系统是否真装了某命令」看 profile，不看 `command -v`。** agent 的 PATH 里有 DSH 自带的 gh/git/node 等，必须查 `/run/current-system/sw/bin/<cmd>` 或 `/etc/profiles/per-user/fabler/bin/<cmd>`。

## 装软件：先做这个判断

| 情况 | 落点 |
|---|---|
| 系统服务、驱动、桌面会话、内核模块 | `modules/<主题>.nix`，由 host 文件 import |
| 只给 fabler 用的 CLI 工具、桌面应用、点文件 | `home/fabler/default.nix` |
| 只有某台机器成立（硬件、显卡、自动登录） | `hosts/<机器>/configuration.nix` |
| 需要覆盖包参数 / 打补丁 / 用 unstable | 新建 `modules/overlay.nix`，在 `flake.nix` 的 `nixpkgs.overlays` 里注册 |
| 包不在 nixpkgs | 优先找 flake（加 input）；否则写 derivation，写在 `pkgs/` 并在 overlay 里调用 |

能选用户级就选用户级：只影响用户闭包、不用 sudo、回滚面小。系统级只在装服务、驱动或全局配置时用。两者最终都由 `nixos-rebuild switch` 一起落地，不要分别手动激活。

## 标准流程

1. **查**：`nix search nixpkgs <名字>`（或 search.nixos.org）确认属性名；选项查 `references/docs.md` 里的 options 站点，别凭记忆拼选项名。
2. **改**：最小 diff，注释用中文写「为什么」，不写「是什么」。
3. **`git add <改动的文件>`**（新文件必须；不要 `git add -A`，别把用户无关改动一起收进暂存区）。
4. **求值**：`bash .dsh/skills/nixos-config/scripts/verify.sh`。若 nix 报 `Read-only file system`（agent 沙箱只允许写工作区），脚本会自动改用临时缓存目录，无需手动处理。
5. **构建**：agent 沙箱里 sudo 会被 no_new_privs 拒绝，改用不需要 root 的 `nix build --no-link .#nixosConfigurations.fabler.config.system.build.toplevel`；VM 用 `.#nixosConfigurations.vm.config.system.build.vm`。
6. **切换**：把 `sudo nixos-rebuild switch --flake .#fabler`（VM 用 `.#vm`）交给用户执行，说明构建已通过、只差激活。
7. **验证**：跑 `references/workflow.md` 里对应的检查命令，看到真实输出才算完成。
8. **回写**：按下方协议写经验。没有新坑就跳过，不要硬写。

## 回写协议（每次收尾必做）

触发：任何一次报错被解决、行为与预期不符、选项/版本变更、发现新的验证命令或文档入口。

1. 在 `references/experience/` 新建 `YYYY-MM-DD-<kebab-slug>.md`，用 `references/experience/_TEMPLATE.md` 的五段式：现象 / 根因 / 修法 / 验证 / 适用边界。
2. 在 `references/experience/INDEX.md` 表格末尾加一行（日期、现象一句话、文件链接）。
3. 如果结论对以后普遍成立，同时往 `references/troubleshooting.md` 的症状表加一行。
4. `git add` 新文件。回写只写**已验证**的内容：贴出验证命令与关键输出，没验证的标注「待验证」。不写密码、私钥、token、内网地址。
5. 回复用户时说明写了哪个文件；同一天同一主题追加到原文件，不要新建重复条目。

回写是本技能的硬要求：没有回写的排障视为没做完。

## 已知地雷（详细版看 troubleshooting.md）

- flake 不认未 `git add` 的文件；`/boot` 会满，`configurationLimit` 别删。
- home-manager 激活失败是静默的：`~/.config` 有同名文件被 clobber 会导致**全部**用户配置不落地。查 `ls ~/.local/state/nix/profiles/`。
- `home.sessionPath` 在 NixOS 上不生效，已在 `modules/base.nix` 用 `environment.extraInit` 修。
- 同一个 `.nix` 里同时有 `options` 和普通配置时，后者必须包进 `config = { ... };`。
- NVIDIA 模块绝不能进 VM；niri 配置改动必须 `niri validate -c config/niri/config.kdl`。

## 参考资源

| 需要做什么 | 读哪个文件 |
|---|---|
| 认清目录结构、模块职责、三条分派规则 | `references/repo-map.md` |
| 具体任务的命令模板（装包/删包/改配置/升级/回滚/查选项） | `references/workflow.md` |
| 按症状排查（含本仓库已踩过的全部坑） | `references/troubleshooting.md` |
| 官方与社区文档地址、离线文档命令 | `references/docs.md` |
| 回写格式、索引、模板 | `references/experience/README.md` |
| 历次经验条目 | `references/experience/INDEX.md` |

## 边界

- 不动 `/etc/nixos`，不手工分区，不执行 `nixos-install`（装机流程在 `docs/real-install.md`，改动前必须由用户明确要求）。
- 不擅自 `flake update`：升级 nixpkgs 是独立动作，先告知会拉新闭包、可能破坏当前可用系统，得到同意再执行。
- 涉及 `sudo`、删除包、清理 store、回滚时，先说清后果。