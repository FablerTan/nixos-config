---
date: 2026-12-03
host: 通用
tags: [git, 提交, gh, 凭据]
---

# 新机器上 git commit 报「作者身份未知」

## 现象

`git commit` 直接失败：

```
作者身份未知
*** 请告诉我您是谁。
致命错误：无法自动探测邮件地址（得到 'fabler@fabler.(none)'）
```

但 `git push` 时凭据是好的，容易误以为是 GitHub 登录问题。

## 根因

两件独立的事：提交身份（`user.name` / `user.email`）与远端凭据（credential helper / gh token）。新系统没配过 global 身份，取到的是 `user@host.(none)` 这种无效默认值。

## 修法

从**本仓库历史提交**读出既有身份，不要猜：

```bash
git log -3 --format='%an <%ae>'      # 本仓库：fabler <fabler_2@163.com>
git config user.name 'fabler'        # 不加 --global，只作用于本仓库
git config user.email 'fabler_2@163.com'
```

推送凭据另算：本机 `credential.https://github.com.helper` 指向 `/nix/store/<hash>-gh-.../bin/.gh-wrapped`，是 DSH 运行时带入的绝对路径；换环境后可能失效。届时应装好 gh 再跑 `gh auth setup-git` 重建 helper。

## 验证

```bash
$ git commit -q -m '...' && git log -1 --format='%an <%ae>'
fabler <fabler_2@163.com>
$ git push origin main
   c980650..aecb9bc  main -> main
$ git ls-remote origin main
aecb9bc...  refs/heads/main
```

## 适用边界

- 本仓库只配仓库级身份，不动全局，避免影响其他项目。
- 若 GitHub 开启了邮箱隐私保护，提交会显示未关联邮箱；需要时改成 `<id>+<login>@users.noreply.github.com`。
- 推送成功不等于 CI 通过，也不等于远端分支保护允许 force push——回滚历史前先问。