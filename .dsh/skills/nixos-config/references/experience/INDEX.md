# 经验索引

新条目追加到表格末尾，日期倒序或顺序都行，但必须与文件同步。

| 日期 | 现象 | 标签 | 文件 |
|---|---|---|---|
| 2026-12-03 | 技能建立时的基线：仓库 README 已积累 10 条坑，迁入本技能 | 基线 | [2026-12-03-baseline.md](2026-12-03-baseline.md) |
| 2026-12-03 | 沙箱里 nix eval 报 fetcher-locks Read-only file system | nix / 沙箱 | [2026-12-03-nix-sandbox-cache.md](2026-12-03-nix-sandbox-cache.md) |
| 2026-12-03 | agent shell 能跑 gh 不代表系统装了（DSH 注入 PATH） | dsh / 诊断 | [2026-12-03-dsh-path-false-positive.md](2026-12-03-dsh-path-false-positive.md) |
| 2026-12-03 | 沙箱 no_new_privs 阻止 sudo，agent 无法自行 switch | dsh / 沙箱 | [2026-12-03-sudo-blocked-in-sandbox.md](2026-12-03-sudo-blocked-in-sandbox.md) |
| 2026-12-03 | git commit 报「作者身份未知」，与 push 凭据是两件事 | git | [2026-12-03-git-identity-and-push.md](2026-12-03-git-identity-and-push.md) |
| 2026-12-03 | HM 走 NixOS 模块时没有 ~/.local/state/nix/profiles/home-manager | home-manager | [2026-12-03-hm-profile-location.md](2026-12-03-hm-profile-location.md) |

## 说明

- 表格里的「文件」用相对链接，便于在编辑器里直接跳。
- 只列本目录下的文件；`README.md` 里已有的历史坑不再重复建条目，统一由 `2026-12-03-baseline.md` 指向。
- 写新条目时**先更新表格再写文件**容易漏，建议反过来：文件写完立刻回来加行。