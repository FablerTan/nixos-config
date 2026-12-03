#!/usr/bin/env bash
# 求值校验：不下载、不构建，几秒内暴露 99% 的配置错误。
# 用法：bash .dsh/skills/nixos-config/scripts/verify.sh [host...]
set -euo pipefail

cd "$(git rev-parse --show-toplevel)"

err=$(mktemp)
trap 'rm -f "$err"' EXIT

# agent 沙箱通常只允许写工作区，nix 会因 ~/.cache/nix 只读而失败。
# 检测到这种错误就换到临时缓存目录重试，不改变正常环境下的行为。
cache_fallback="${TMPDIR:-/tmp}/nixos-config-nix-cache"
nix_eval() {
  local out
  if out=$(nix eval "$@" 2>"$err"); then
    printf '%s' "$out"
    return 0
  fi
  if grep -q 'Read-only file system' "$err"; then
    mkdir -p "$cache_fallback"
    if out=$(XDG_CACHE_HOME="$cache_fallback" nix eval "$@" 2>"$err"); then
      printf '%s' "$out"
      return 0
    fi
  fi
  cat "$err" >&2
  return 1
}

if [ "$#" -gt 0 ]; then
  hosts=("$@")
else
  listing=$(nix_eval --raw .#nixosConfigurations \
    --apply 'cs: builtins.concatStringsSep "\n" (builtins.attrNames cs)') || {
    echo '无法读取 .#nixosConfigurations：检查 flake.nix 是否能求值。' >&2
    exit 2
  }
  mapfile -t hosts <<< "$listing"
fi

if [ "${#hosts[@]}" -eq 0 ]; then
  echo '没有找到任何 host。' >&2
  exit 2
fi

fail=0
for h in "${hosts[@]}"; do
  printf '== %s: ' "$h"
  if drv=$(nix_eval --raw ".#nixosConfigurations.$h.config.system.build.toplevel.drvPath"); then
    printf 'OK  %s\n' "$(basename "$drv")"
  else
    printf 'FAIL\n'
    fail=1
  fi
done

if [ -n "$(git status --porcelain)" ]; then
  echo
  echo '注意：工作区有未提交改动。flake 只认已追踪文件，新文件必须先 git add。'
  git status --short
fi

exit "$fail"