#!/usr/bin/env bash
# 在 Arch 宿主机上启动 NixOS VM。只做三件事，细节见 README「VM」一节：
#   1. 补两个 EGL 环境变量（Nix 版 QEMU 在 Arch 上找不到显卡驱动，不补会崩）
#   2. SHARED_DIR → 客户机 /tmp/shared（只读，塞脚本用）
#   3. -serial   → 客户机 ttyS0，接到 vm-serial.sock（能当 shell 用）
set -euo pipefail
cd "$(dirname "$(readlink -f "$0")")"

mkdir -p vm-shared
rm -f vm-serial.sock

exec env \
  LD_LIBRARY_PATH=/usr/lib \
  __EGL_VENDOR_LIBRARY_FILENAMES=/usr/share/glvnd/egl_vendor.d/10_nvidia.json \
  SHARED_DIR="$PWD/vm-shared" \
  ./result/bin/run-nixvm-vm \
  -serial "unix:$PWD/vm-serial.sock,server=on,wait=off" \
  "$@"
